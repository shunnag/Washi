import Foundation
import zlib

/// ZIP(OCF)コンテナの読み取り中に発生するエラー。
///
/// An error raised while reading a ZIP (OCF) container.
public enum ZipError: Error, Sendable, Equatable, LocalizedError {
    /// ZIP ファイルではない(中央ディレクトリ終端レコードが見つからなかった)。
    ///
    /// Not a ZIP file (no end-of-central-directory record was found).
    case notAZipFile
    /// アーカイブが途中で切れているか、構造が壊れている。文字列はその箇所を示す。
    ///
    /// The archive is truncated or structurally broken. The string names where.
    case truncated(String)
    /// エントリが store(0)または deflate(8)以外の圧縮方式を使っている。
    ///
    /// The entry uses a compression method other than store (0) or deflate (8).
    case unsupportedCompressionMethod(UInt16, entry: String)
    /// ZIP レベルで暗号化されたエントリ(EPUB の DRM とは別物で、仕様に適合する
    /// EPUB では使われない)。
    ///
    /// A ZIP-level encrypted entry (distinct from EPUB DRM; not used by valid
    /// EPUBs).
    case encryptedEntryUnsupported(String)
    /// 複数ボリュームにまたがる分割アーカイブは未対応。
    ///
    /// Multi-volume (spanned) archives are not supported.
    case multiDiskUnsupported
    /// 指定されたエントリが存在しない。
    ///
    /// The named entry does not exist.
    case entryNotFound(String)
    /// 展開したデータのサイズ検証または CRC-32 検証に失敗した。
    ///
    /// The inflated data failed its size or CRC-32 check.
    case corruptEntry(String)
    /// 宣言された展開後サイズが `ZipArchive.maxEntrySize` を超えている。
    /// 1032:1 の比率検査だけでは、実際に圧縮率が高い deflate ストリーム
    /// (ゼロの連続など)による巨大なメモリ確保を防げないため、絶対上限で保護する。
    /// `declaredSize` はアーカイブが宣言したサイズ。
    ///
    /// The declared uncompressed size exceeds `ZipArchive.maxEntrySize`.
    /// The 1032:1 ratio check alone cannot stop a genuine high-ratio deflate
    /// stream (e.g. zeros) from forcing a huge allocation, so an absolute cap
    /// guards it. `declaredSize` is the size the archive claimed.
    case entryTooLarge(String, declaredSize: UInt64)

    public var errorDescription: String? {
        switch self {
        case .notAZipFile:
            return "Not a ZIP/EPUB file."
        case .truncated(let detail):
            return "Truncated or broken ZIP: \(Self.displayEntryName(detail))"
        case .unsupportedCompressionMethod(let method, let entry):
            return "Unsupported compression method \(method) in entry: \(Self.displayEntryName(entry))"
        case .encryptedEntryUnsupported(let entry):
            return "ZIP-level encrypted entry is not supported: \(Self.displayEntryName(entry))"
        case .multiDiskUnsupported:
            return "Multi-volume ZIP archives are not supported."
        case .entryNotFound(let entry):
            return "Entry not found: \(Self.displayEntryName(entry))"
        case .corruptEntry(let entry):
            return "Corrupt entry (size or CRC mismatch): \(Self.displayEntryName(entry))"
        case .entryTooLarge(let entry, let size):
            return "Entry exceeds the size limit (\(size) bytes declared): \(Self.displayEntryName(entry))"
        }
    }

    /// 公開エラーを alert・ログへ安全に出せる長さと文字集合に制限する。
    private static func displayEntryName(_ name: String) -> String {
        var scalars = String.UnicodeScalarView()
        // Washi-gc0: 正当な名前の ZWJ 等(Cf)は残し、Cc と行区切りだけを除く。
        for scalar in name.unicodeScalars
        where !ContainerPath.isControlCharacter(scalar)
            && scalar.value != 0x2028 && scalar.value != 0x2029 {
            scalars.append(scalar)
        }
        return String(scalars.prefix(128))
    }
}

/// ZIP アーカイブ内の 1 エントリのメタデータ。
///
/// Metadata for a single entry within a ZIP archive.
public struct ZipEntryInfo: Sendable, Hashable {
    public let name: String
    public let isDirectory: Bool
    public let compressedSize: UInt64
    public let uncompressedSize: UInt64
    /// 圧縮方式(0 = store / 8 = deflate)。
    ///
    /// Compression method (0 = store / 8 = deflate).
    public let method: UInt16
    let crc32: UInt32
    let localHeaderOffset: UInt64
    /// 汎用フラグ(bit0=暗号化, bit11=UTF-8 名)
    let flags: UInt16
}

/// EPUB(OCF ZIP)コンテナ向けの読み取り専用 ZIP リーダー。
/// 依存ゼロの方針を守るため XADMaster などは使わず、Foundation + OS 標準の zlib(libz)
/// だけで実装する。対応範囲は実際の EPUB で使われる store/deflate、zip64、
/// UTF-8 のファイル名(非 UTF-8 の名前は Shift_JIS へフォールバック)。
/// ZIP 暗号化と分割アーカイブは未対応で、明示的なエラーを返す。
///
/// A read-only ZIP reader for EPUB (OCF ZIP) containers.
/// To honor the zero-dependency policy it avoids XADMaster and the like,
/// building only on Foundation + the OS-provided zlib (libz). Its scope matches what EPUBs
/// actually use: store/deflate, zip64, and UTF-8 names (non-UTF-8 names fall
/// back to Shift_JIS). ZIP encryption and multi-volume archives are
/// unsupported (they raise an explicit error).
///
/// ファイル全体を `Data`(mappedIfSafe)として保持し、初期化時には中央
/// ディレクトリだけを解析する。以後の読み取りはすべて不変データに対する
/// 純粋関数なので、スレッドセーフ(Sendable)。エントリ名をパス操作に使う
/// ことはないため、zip-slip の懸念はない。
///
/// The whole file is held as `Data` (mappedIfSafe), and init parses only the
/// central directory. Every subsequent read is a pure function over that
/// immutable data, so it is thread-safe (Sendable). Entry names are never used
/// for any path operation (no zip-slip concern).
public final class ZipArchive: Sendable {
    /// Washi-yy2: 未終端チャンクまでの展開バイト数を通知する試験用。
    /// 設定した読取りのタスク内だけに適用する。
    @TaskLocal static var inflationChunkObserver: (@Sendable (Int) -> Void)?

    /// 1 エントリの展開後サイズに対する既定の上限(512 MB)。画像・音声・動画を
    /// 含む実在の EPUB でも、これを超える単一ファイルはなく、十分余裕のある値。
    ///
    /// Default upper bound for a single entry's inflated size (512 MB). This is
    /// comfortably wide for real-world EPUBs, where no single file exceeds it
    /// even with images, audio, and video included.
    public static let defaultMaxEntrySize = 512 << 20

    private let data: Data
    public let entries: [ZipEntryInfo]
    /// 正確な名前 → entries 添字(OCF はケースセンシティブ。重複名は拒否する)
    private let index: [String: Int]
    /// 1 エントリの展開後サイズ上限(超えると entryTooLarge)
    private let maxEntrySize: Int

    public convenience init(url: URL,
                            maxEntrySize: Int = ZipArchive.defaultMaxEntrySize,
                            readStrategy: EPUBReadStrategy = .mappedIfSafe) throws {
        let data = try Data(contentsOf: url, options: readStrategy.dataOptions)
        try self.init(data: data, maxEntrySize: maxEntrySize)
    }

    public init(data: Data,
                maxEntrySize: Int = ZipArchive.defaultMaxEntrySize) throws {
        self.data = data
        self.maxEntrySize = maxEntrySize
        let (entries, index) = try data.withUnsafeBytes { (raw: UnsafeRawBufferPointer) -> ([ZipEntryInfo], [String: Int]) in
            let reader = ByteView(bytes: raw)
            let eocd = try Self.locateEndOfCentralDirectory(reader)
            // 偽装 zip64 対策: 中央ディレクトリエントリは最低 46 バイトなので、
            // ファイルサイズから見て不可能な件数は不正(巨大 reserveCapacity で
            // 落とされない)
            guard eocd.entryCount <= UInt64(reader.count / 46) else {
                throw ZipError.truncated("entry count")
            }
            let expectedCount = Int(eocd.entryCount)
            var entries: [ZipEntryInfo] = []
            entries.reserveCapacity(expectedCount)
            var index: [String: Int] = [:]
            index.reserveCapacity(expectedCount)
            var offset = eocd.centralDirectoryOffset
            for _ in 0..<eocd.entryCount {
                let (entry, next) = try Self.parseCentralDirectoryEntry(reader, at: offset)
                // 同名エントリは読む実装によって内容が変わるため、安全側で
                // 曖昧なアーカイブ全体を拒否する。
                guard index[entry.name] == nil else {
                    throw ZipError.truncated("duplicate entry: \(entry.name)")
                }
                index[entry.name] = entries.count
                entries.append(entry)
                offset = next
            }
            return (entries, index)
        }
        self.entries = entries
        self.index = index
    }

    public func contains(_ name: String) -> Bool { index[name] != nil }

    public func info(for name: String) -> ZipEntryInfo? {
        index[name].map { entries[$0] }
    }

    /// エントリを展開して返す。store は該当スライスをコピーし、deflate は終端
    /// マーカーまで復号する。結果は必ず CRC-32 で検証するので、潜在的な破損が
    /// EPUB の解析失敗として表面化する前に、確実に検出できる。
    ///
    /// Inflates the entry and returns it. Store copies the slice; deflate is
    /// decoded through its end marker. The result is always verified against its CRC-32, so
    /// silent corruption is caught reliably before it surfaces as an EPUB parse
    /// failure.
    public func data(forEntry name: String) throws -> Data {
        guard let info = info(for: name) else { throw ZipError.entryNotFound(name) }
        if info.isDirectory { return Data() }
        guard info.flags & 0x0001 == 0 else {
            throw ZipError.encryptedEntryUnsupported(name)
        }

        // ローカルヘッダの名前長/拡張長は中央ディレクトリと異なることがあるため
        // 必ずローカルヘッダを読み直してデータ開始位置を求める。
        // 偽装 zip64 の巨大値は Int 変換・加算でトラップさせず不正として弾く
        return try data.withUnsafeBytes { (rawArchive: UnsafeRawBufferPointer) -> Data in
            let reader = ByteView(bytes: rawArchive)
            guard let lho = Int(exactly: info.localHeaderOffset),
                  let compressedSize = Int(exactly: info.compressedSize),
                  let uncompressedSize = Int(exactly: info.uncompressedSize),
                  lho <= reader.count, compressedSize <= reader.count else {
                throw ZipError.truncated("entry sizes: \(name)")
            }
            // 宣言サイズの絶対上限。比率検査(deflate 1032:1)だけでは
            // ゼロ埋め等の正規高圧縮データで巨大確保を強制できる
            guard uncompressedSize <= maxEntrySize else {
                throw ZipError.entryTooLarge(name, declaredSize: info.uncompressedSize)
            }
            guard try reader.u32(at: lho) == 0x0403_4B50 else {
                throw ZipError.truncated("local header: \(name)")
            }
            let nameLength = Int(try reader.u16(at: lho + 26))
            let extraLength = Int(try reader.u16(at: lho + 28))
            let dataStart = lho + 30 + nameLength + extraLength
            guard dataStart >= 0, compressedSize >= 0,
                  dataStart <= reader.count - compressedSize else {
                throw ZipError.truncated("slice")
            }

            switch info.method {
            case 0:
                guard compressedSize == uncompressedSize else {
                    throw ZipError.corruptEntry(name)
                }
                let raw = reader.copyData(at: dataStart, count: compressedSize)
                guard CRC32.checksum(raw) == info.crc32 else {
                    throw ZipError.corruptEntry(name)
                }
                return raw
            case 8:
                // zip 爆弾対策: deflate の理論最大圧縮率は 1032:1。それを超える
                // 宣言サイズは不正(攻撃者制御の中央ディレクトリ値で巨大確保しない。
                // compressedSize はファイルサイズ以下を検証済みなので乗算は溢れない)
                guard uncompressedSize <= compressedSize * 1032 + 1024 else {
                    throw ZipError.corruptEntry(name)
                }
                // 圧縮スライスを複製せずアーカイブ領域から直接展開し、出力窓ごとに
                // CRC-32 も並列走査なしで同時に計算する。
                let slice = UnsafeRawBufferPointer(
                    rebasing: rawArchive[dataStart..<(dataStart + compressedSize)])
                let (raw, crc) = try Self.inflate(
                    slice, uncompressedSize: uncompressedSize, entryName: name)
                guard crc == info.crc32 else {
                    throw ZipError.corruptEntry(name)
                }
                return raw
            default:
                throw ZipError.unsupportedCompressionMethod(info.method, entry: name)
            }
        }
    }

    // MARK: - 中央ディレクトリの解析

    private struct EndOfCentralDirectory {
        var entryCount: UInt64
        var centralDirectoryOffset: Int
    }

    private static func locateEndOfCentralDirectory(
        _ reader: ByteView) throws -> EndOfCentralDirectory {
        // EOCD(22 バイト固定 + コメント最大 65535)を末尾から後方走査
        let minEOCD = 22
        guard reader.count >= minEOCD else { throw ZipError.notAZipFile }
        let scanStart = max(0, reader.count - minEOCD - 0xFFFF)
        var eocdOffset = -1
        // 末尾にゴミが付いた ZIP(自炊層で実在。Python/Info-ZIP は開ける)では
        // コメント長がファイル末尾と一致しないので、整合する候補を優先しつつ、
        // 無ければ「中央ディレクトリが自分より前に収まる」候補を採る
        // (cooViewer-oxr.46 C44)。
        var relaxedOffset = -1
        var pos = reader.count - minEOCD
        while pos >= scanStart {
            if (try? reader.u32(at: pos)) == 0x0605_4B50 {
                // コメント長がファイル末尾と整合する位置だけを EOCD と認める
                // (コメント内に偶然シグネチャが現れる場合の誤認を防ぐ)
                if let commentLength = try? reader.u16(at: pos + 20),
                   pos + minEOCD + Int(commentLength) == reader.count {
                    eocdOffset = pos
                    break
                }
                if relaxedOffset < 0,
                   let cdSize = try? reader.u32(at: pos + 12),
                   let cdStart = try? reader.u32(at: pos + 16),
                   let entries = try? reader.u16(at: pos + 8),
                   entries > 0 || cdSize == 0,
                   Int(cdStart) + Int(cdSize) <= pos,
                   (try? reader.u32(at: Int(cdStart))) == 0x0201_4B50 {
                    relaxedOffset = pos
                }
            }
            pos -= 1
        }
        if eocdOffset < 0 { eocdOffset = relaxedOffset }
        guard eocdOffset >= 0 else { throw ZipError.notAZipFile }

        let diskNumber = try reader.u16(at: eocdOffset + 4)
        let cdDisk = try reader.u16(at: eocdOffset + 6)
        var entryCount = UInt64(try reader.u16(at: eocdOffset + 10))
        var cdOffset = UInt64(try reader.u32(at: eocdOffset + 16))

        let needsZip64 = entryCount == 0xFFFF || cdOffset == 0xFFFF_FFFF
            || diskNumber == 0xFFFF || cdDisk == 0xFFFF
        if needsZip64 {
            // zip64 EOCD locator は EOCD の直前 20 バイト
            let locator = eocdOffset - 20
            guard locator >= 0, try reader.u32(at: locator) == 0x0706_4B50 else {
                throw ZipError.truncated("zip64 locator")
            }
            // 攻撃者制御の 64bit オフセットを Int(...) で変換するとオーバー
            // フローでトラップ(SIGTRAP)する。data(forEntry:) と同じく
            // Int(exactly:) + 範囲検査で不正値は例外として弾く(zip64 EOCD は
            // 56 バイトぶん読むので末尾まで在ることを要求する)
            guard let zip64Offset = Int(exactly: try reader.u64(at: locator + 8)),
                  zip64Offset >= 0, zip64Offset <= reader.count - 56 else {
                throw ZipError.truncated("zip64 EOCD offset")
            }
            guard try reader.u32(at: zip64Offset) == 0x0606_4B50 else {
                throw ZipError.truncated("zip64 EOCD")
            }
            let zDisk = try reader.u32(at: zip64Offset + 16)
            let zCDDisk = try reader.u32(at: zip64Offset + 20)
            guard zDisk == 0, zCDDisk == 0 else { throw ZipError.multiDiskUnsupported }
            entryCount = try reader.u64(at: zip64Offset + 32)
            cdOffset = try reader.u64(at: zip64Offset + 48)
        } else {
            guard diskNumber == 0, cdDisk == 0 else { throw ZipError.multiDiskUnsupported }
        }
        guard cdOffset < UInt64(reader.count) else {
            throw ZipError.truncated("central directory offset")
        }
        return EndOfCentralDirectory(entryCount: entryCount,
                                     centralDirectoryOffset: Int(cdOffset))
    }

    private static func parseCentralDirectoryEntry(
        _ reader: ByteView, at offset: Int) throws -> (ZipEntryInfo, next: Int) {
        guard try reader.u32(at: offset) == 0x0201_4B50 else {
            throw ZipError.truncated("central directory entry")
        }
        let flags = try reader.u16(at: offset + 8)
        let method = try reader.u16(at: offset + 10)
        let crc = try reader.u32(at: offset + 16)
        var compressedSize = UInt64(try reader.u32(at: offset + 20))
        var uncompressedSize = UInt64(try reader.u32(at: offset + 24))
        let nameLength = Int(try reader.u16(at: offset + 28))
        let extraLength = Int(try reader.u16(at: offset + 30))
        let commentLength = Int(try reader.u16(at: offset + 32))
        var diskStart = UInt64(try reader.u16(at: offset + 34))
        var localOffset = UInt64(try reader.u32(at: offset + 42))

        let nameData = try reader.slice(at: offset + 46, count: nameLength)
        // OCF 仕様はエントリ名 UTF-8 を要求するが、実在ファイルには CP932 名の
        // 不正 ZIP もあるため Shift_JIS → Latin-1 の順でフォールバックする
        var name: String
        if flags & 0x0800 != 0 {
            name = String(data: nameData, encoding: .utf8)
                ?? String(data: nameData, encoding: .isoLatin1) ?? ""
        } else {
            name = String(data: nameData, encoding: .utf8)
                ?? String(data: nameData, encoding: .shiftJIS)
                ?? String(data: nameData, encoding: .isoLatin1) ?? ""
        }

        // zip64 拡張フィールド(id 0x0001): 0xFFFFFFFF / 0xFFFF のフィールドだけが
        // 宣言順(usize, csize, offset, disk)に 64/32bit 値で並ぶ
        var extraOffset = offset + 46 + nameLength
        let extraEnd = extraOffset + extraLength
        while extraOffset + 4 <= extraEnd {
            let fieldID = try reader.u16(at: extraOffset)
            let fieldSize = Int(try reader.u16(at: extraOffset + 2))
            if fieldID == 0x0001 {
                var p = extraOffset + 4
                let fieldEnd = min(p + fieldSize, extraEnd)
                if uncompressedSize == 0xFFFF_FFFF, p + 8 <= fieldEnd {
                    uncompressedSize = try reader.u64(at: p); p += 8
                }
                if compressedSize == 0xFFFF_FFFF, p + 8 <= fieldEnd {
                    compressedSize = try reader.u64(at: p); p += 8
                }
                if localOffset == 0xFFFF_FFFF, p + 8 <= fieldEnd {
                    localOffset = try reader.u64(at: p); p += 8
                }
                if diskStart == 0xFFFF, p + 4 <= fieldEnd {
                    diskStart = UInt64(try reader.u32(at: p)); p += 4
                }
            }
            // cooViewer-oxr.46 C44: Info-ZIP Unicode Path Extra Field。
            // 正規の UTF-8 名を持つので、CRC が一致するなら推測復号より優先する
            // (version 1 / CRC32(見出しの生名) / UTF-8 名)。
            if fieldID == 0x7075, fieldSize >= 5 {
                let fieldEnd = min(extraOffset + 4 + fieldSize, extraEnd)
                if let version = try? reader.u8(at: extraOffset + 4), version == 1,
                   let nameCRC = try? reader.u32(at: extraOffset + 5),
                   nameCRC == CRC32.checksum(nameData),
                   let unicodeData = try? reader.slice(
                       at: extraOffset + 9, count: max(0, fieldEnd - (extraOffset + 9))),
                   let unicodeName = String(data: unicodeData, encoding: .utf8),
                   !unicodeName.isEmpty {
                    name = unicodeName
                }
            }
            extraOffset += 4 + fieldSize
        }
        guard diskStart == 0 else { throw ZipError.multiDiskUnsupported }

        // cooViewer-oxr.46 C44: 旧 Windows ツールは区切りに \\ を使うことがある。
        // ZIP 仕様の区切りは / だけなので、/ を 1 つも含まない名前に限って直す
        // (名前に \\ を含む正規のエントリを壊さない)。
        if name.contains("\\") && !name.contains("/") {
            name = name.replacingOccurrences(of: "\\", with: "/")
        }

        let entry = ZipEntryInfo(
            name: name,
            isDirectory: name.hasSuffix("/"),
            compressedSize: compressedSize,
            uncompressedSize: uncompressedSize,
            method: method,
            crc32: crc,
            localHeaderOffset: localOffset,
            flags: flags
        )
        return (entry, offset + 46 + nameLength + extraLength + commentLength)
    }

    // MARK: - deflate 展開

    /// raw deflate を終端まで検証し、出力が宣言サイズと完全に一致することを要求する。
    /// 余分な出力は 1 バイトの余裕で検出し、未終端も拒否する。最初は最大 4 MiB だけ
    /// 確保し、実際の出力に応じて宣言サイズ + 1 まで幾何級数的に拡張する。
    /// 最終バッファへ最大 64 KiB ずつ直接書き込み、その間に取消し確認と CRC-32 を
    /// 同時に進める。未初期化領域が外へ漏れないよう、終端で厳密な長さだけが
    /// 確定した後にのみ Data へ所有権を移す。
    private static func inflate(_ rawSource: UnsafeRawBufferPointer,
                                uncompressedSize: Int,
                                entryName: String) throws -> (Data, UInt32) {
        guard !rawSource.isEmpty,
              let source = rawSource.bindMemory(to: UInt8.self).baseAddress else {
            throw ZipError.corruptEntry(entryName)
        }
        let (outputLimit, overflow) = uncompressedSize.addingReportingOverflow(1)
        guard !overflow else { throw ZipError.corruptEntry(entryName) }
        var stream = z_stream()
        guard inflateInit2_(&stream, -15, ZLIB_VERSION,
                            Int32(MemoryLayout<z_stream>.size)) == Z_OK else {
            throw ZipError.corruptEntry(entryName)
        }
        defer { inflateEnd(&stream) }
        // 空のエントリにも 1 バイトを渡し、偽装された出力を検出する。
        var capacity = min(max(uncompressedSize, 1), 4 << 20)
        guard var buffer = malloc(capacity) else {
            throw ZipError.corruptEntry(entryName)
        }
        var transferred = false
        defer { if !transferred { free(buffer) } }
        var outputCount = 0
        var inputOffset = 0
        var crc = zlib.crc32(0, nil, 0)
        while true {
            // Washi-1mg: 出力窓の間で取消しを確認し、破損エラーへ変換せず伝える。
            if Task.isCancelled { throw CancellationError() }
            if outputCount == capacity {
                // 加算も倍増も宣言サイズ + 1 を超えないようにする。
                let nextCapacity = capacity + min(capacity, outputLimit - capacity)
                guard let grown = realloc(buffer, nextCapacity) else {
                    throw ZipError.corruptEntry(entryName)
                }
                buffer = grown
                capacity = nextCapacity
            }
            if stream.avail_in == 0, inputOffset < rawSource.count {
                let count = min(rawSource.count - inputOffset, Int(UInt32.max))
                stream.next_in = UnsafeMutablePointer(mutating: source.advanced(by: inputOffset))
                stream.avail_in = uInt(count)
                inputOffset += count
            }
            let previousInputSize = stream.avail_in
            let windowSize = min(capacity - outputCount, 64 * 1024)
            let outPtr = buffer.assumingMemoryBound(to: UInt8.self).advanced(by: outputCount)
            stream.next_out = outPtr
            stream.avail_out = uInt(windowSize)
            let status = zlib.inflate(&stream, Z_NO_FLUSH)
            stream.next_out = nil
            let produced = windowSize - Int(stream.avail_out)
            if produced > 0 {
                crc = zlib.crc32(crc, outPtr, uInt(produced))
                outputCount += produced
            }
            guard outputCount <= uncompressedSize else {
                throw ZipError.corruptEntry(entryName)
            }
            if status == Z_STREAM_END {
                guard outputCount == uncompressedSize else {
                    throw ZipError.corruptEntry(entryName)
                }
                if outputCount == 0 {
                    return (Data(), UInt32(crc))
                }
                // 超過予約分がある場合は実サイズに縮めてから所有権を Data へ渡す。
                if capacity > outputCount, let shrunk = realloc(buffer, outputCount) {
                    buffer = shrunk
                }
                transferred = true
                return (Data(bytesNoCopy: buffer, count: outputCount, deallocator: .free),
                        UInt32(crc))
            }
            // Z_BUF_ERROR も進捗がなければ拒否する。他のエラーもすべて破損扱いにする。
            guard status == Z_OK || status == Z_BUF_ERROR,
                  produced > 0 || stream.avail_in < previousInputSize else {
                throw ZipError.corruptEntry(entryName)
            }
            inflationChunkObserver?(outputCount)
        }
    }
}

/// リトルエンディアン固定の境界チェック付きバイト読み取り(生バッファ直接参照)。
struct ByteView {
    let bytes: UnsafeRawBufferPointer
    var count: Int { bytes.count }

    func u8(at offset: Int) throws -> UInt8 {
        guard offset >= 0, offset + 1 <= count else { throw ZipError.truncated("u8") }
        return bytes[offset]
    }

    func u16(at offset: Int) throws -> UInt16 {
        guard offset >= 0, offset + 2 <= count else { throw ZipError.truncated("u16") }
        return UInt16(bytes[offset]) | (UInt16(bytes[offset + 1]) << 8)
    }

    func u32(at offset: Int) throws -> UInt32 {
        guard offset >= 0, offset + 4 <= count else { throw ZipError.truncated("u32") }
        return UInt32(bytes[offset])
            | (UInt32(bytes[offset + 1]) << 8)
            | (UInt32(bytes[offset + 2]) << 16)
            | (UInt32(bytes[offset + 3]) << 24)
    }

    func u64(at offset: Int) throws -> UInt64 {
        guard offset >= 0, offset + 8 <= count else { throw ZipError.truncated("u64") }
        let lo = UInt64(bytes[offset])
            | (UInt64(bytes[offset + 1]) << 8)
            | (UInt64(bytes[offset + 2]) << 16)
            | (UInt64(bytes[offset + 3]) << 24)
        let hi = UInt64(bytes[offset + 4])
            | (UInt64(bytes[offset + 5]) << 8)
            | (UInt64(bytes[offset + 6]) << 16)
            | (UInt64(bytes[offset + 7]) << 24)
        return lo | (hi << 32)
    }

    func slice(at offset: Int, count sliceCount: Int) throws -> Data {
        guard offset >= 0, sliceCount >= 0, offset <= count - sliceCount else {
            throw ZipError.truncated("slice")
        }
        return copyData(at: offset, count: sliceCount)
    }

    func copyData(at offset: Int, count sliceCount: Int) -> Data {
        guard sliceCount > 0, let base = bytes.baseAddress else { return Data() }
        return Data(bytes: base.advanced(by: offset), count: sliceCount)
    }
}
