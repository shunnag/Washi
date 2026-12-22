import Darwin
import Foundation

/// OCF 抽象コンテナ(仕様 EPUB 3.3 OCF §3)。
/// ZIP(.epub)と展開済みフォルダの両方を同じ読み取り API で扱う。
/// パスは「/ 区切り・ルート相対・デコード済み」の正規形。
protocol ContainerReader: Sendable {
    func exists(_ path: String) -> Bool
    func read(_ path: String) throws -> Data
    /// コンテナ内の全ファイルパス(ディレクトリ除く)
    var allPaths: [String] { get }
    /// 展開せずに分かる、`read` が返すはずのバイト数。宣言サイズを持たない
    /// コンテナ(フォルダなど)・読めないパスでは nil
    func declaredSize(_ path: String) -> UInt64?
}

extension ContainerReader {
    func declaredSize(_ path: String) -> UInt64? { nil }
}

/// ZIP(.epub ファイル)のコンテナ
struct ZipContainerReader: ContainerReader {
    let archive: ZipArchive
    /// Washi-bgz: 先頭の "/" と "./" だけが余分な梱包ミスのエントリ名を、剥がした
    /// 安全な名前で列挙・読み取りするための別名(剥がした名前 → 実際の名前)。
    /// 1.26 まではルート接頭辞の救済で開けていた。".." を含む名前や、同じ名前の
    /// エントリが既にある(大文字小文字の違いだけのものを含む。大小文字の救済で
    /// 実在のエントリへ届く経路を奪わない)・別名どうしが衝突する場合は作らない。
    private let prefixedAliases: [String: String]

    init(archive: ZipArchive) {
        self.archive = archive
        // Washi-3r1: 先に候補だけを集め、候補が無い通常の本では全エントリ名の
        // 小文字集合を作らない(open ごとの余分な小文字化を避ける)。
        var candidates: [(stripped: String, name: String)] = []
        for entry in archive.entries
        where !entry.isDirectory && !ContainerPath.isSafeContainerPath(entry.name) {
            guard let stripped = Self.strippingLeadingRootMarkers(entry.name),
                  ContainerPath.isSafeContainerPath(stripped) else { continue }
            candidates.append((stripped: stripped, name: entry.name))
        }
        guard !candidates.isEmpty else {
            self.prefixedAliases = [:]
            return
        }
        var aliases: [String: String] = [:]
        var ambiguous: Set<String> = []
        let safeLowercasedNames = Set(archive.entries.lazy
            .filter { ContainerPath.isSafeContainerPath($0.name) }
            .map { $0.name.lowercased() })
        for candidate in candidates
        where !safeLowercasedNames.contains(candidate.stripped.lowercased()) {
            if aliases.updateValue(candidate.name, forKey: candidate.stripped) != nil {
                ambiguous.insert(candidate.stripped)
            }
        }
        for name in ambiguous { aliases[name] = nil }
        self.prefixedAliases = aliases
    }

    /// 先頭に続く "/" と "./" を剥がす。何も剥がせない・空になる場合は nil。
    static func strippingLeadingRootMarkers(_ name: String) -> String? {
        var rest = Substring(name)
        while true {
            if rest.hasPrefix("/") { rest = rest.dropFirst() }
            else if rest.hasPrefix("./") { rest = rest.dropFirst(2) }
            else { break }
        }
        guard rest.count < name.count, !rest.isEmpty else { return nil }
        return String(rest)
    }

    var allPaths: [String] {
        archive.entries.filter {
            !$0.isDirectory && ContainerPath.isSafeContainerPath($0.name)
        }.map(\.name) + prefixedAliases.keys
    }

    func exists(_ path: String) -> Bool {
        ContainerPath.isSafeContainerPath(path) && entryName(for: path) != nil
    }

    /// 中央ディレクトリの宣言サイズ。`read` と同じパスの検査と名前の解決を通す
    func declaredSize(_ path: String) -> UInt64? {
        guard ContainerPath.isSafeContainerPath(path), let name = entryName(for: path)
        else { return nil }
        return archive.info(for: name)?.uncompressedSize
    }

    /// 安全なコンテナパスに対応する実際のエントリ名(別名を含む)
    private func entryName(for path: String) -> String? {
        if archive.contains(path) { return path }
        return prefixedAliases[path]
    }

    func read(_ path: String) throws -> Data {
        guard ContainerPath.isSafeContainerPath(path) else {
            throw EPUBError.resourceNotFound(path)
        }
        do {
            return try archive.data(forEntry: entryName(for: path) ?? path)
        } catch ZipError.entryNotFound {
            throw EPUBError.resourceNotFound(path)
        } catch let error as ZipError {
            // cooViewer-oxr.17: ZIP 実装の詳細型を ContainerReader 境界から
            // 漏らさず、呼び出し側がパスと英語の理由を一緒に報告できる形へ写す。
            throw EPUBError.containerReadFailed(
                path: path,
                reason: error.errorDescription ?? "Unknown ZIP read failure")
        }
    }
}

/// 展開済みフォルダのコンテナ(開発時・解凍済み配布物向け)
struct FolderContainerReader: ContainerReader {
    let rootURL: URL
    let readStrategy: EPUBReadStrategy
    init(rootURL: URL, readStrategy: EPUBReadStrategy = .mappedIfSafe) {
        self.rootURL = rootURL
        self.readStrategy = readStrategy
    }

    private var resolvedRoot: URL {
        rootURL.standardizedFileURL.resolvingSymlinksInPath()
    }

    var allPaths: [String] {
        let root = resolvedRoot
        guard let enumerator = FileManager.default.enumerator(
            at: root,
            includingPropertiesForKeys: [.isRegularFileKey, .isSymbolicLinkKey],
            options: [.skipsHiddenFiles]) else { return [] }
        var paths: [String] = []
        let prefix = root.path.hasSuffix("/") ? root.path : root.path + "/"
        for case let url as URL in enumerator {
            // シンボリックリンクは列挙しない(コンテナ外の実体を「コンテナ内
            // リソース」として晒さない。read 側の実体検証と対)
            guard let values = try? url.resourceValues(
                forKeys: [.isRegularFileKey, .isSymbolicLinkKey]),
                values.isSymbolicLink != true, values.isRegularFile == true
            else { continue }
            let full = url.standardizedFileURL.path
            if full.utf8.starts(with: prefix.utf8) {
                // Washi-gc0: read 側で拒否する名前は列挙しない(列挙 = 読み取り可能)。
                let path = String(decoding: full.utf8.dropFirst(prefix.utf8.count), as: UTF8.self)
                if ContainerPath.isSafeContainerPath(path) { paths.append(path) }
            }
        }
        return paths.sorted()
    }

    /// 現在のルートを1回解決し、その内側で確認した実体を同じ操作に使う。
    private func memberURL(_ path: String) -> URL? {
        guard ContainerPath.isSafeContainerPath(path) else { return nil }
        let root = resolvedRoot
        let url = root.appendingPathComponent(path).standardizedFileURL.resolvingSymlinksInPath()
        let rootPath = root.path
        let memberPath = url.path
        let prefix = rootPath.hasSuffix("/") ? rootPath : rootPath + "/"
        return memberPath == rootPath || memberPath.utf8.starts(with: prefix.utf8) ? url : nil
    }

    func exists(_ path: String) -> Bool {
        guard let url = memberURL(path) else { return false }
        var isDirectory: ObjCBool = false
        return FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory)
            && !isDirectory.boolValue
    }

    func read(_ path: String) throws -> Data {
        guard let url = memberURL(path) else {
            throw EPUBError.resourceNotFound(path)
        }
        do {
            return try Data(contentsOf: url, options: readStrategy.dataOptions)
        } catch let error as NSError {
            if error.domain == NSCocoaErrorDomain,
               error.code == NSFileReadNoSuchFileError || error.code == NSFileNoSuchFileError {
                throw EPUBError.resourceNotFound(path)
            }
            if let code = ContainerIOFailure.posixErrorCode(from: error),
               [EACCES, EISDIR, ELOOP].contains(code) {
                throw ContainerIOFailure.error(path: path, code: code)
            }
            throw error
        }
    }
}

/// 任意メタデータの破損と、再 open で回復できる OS の I/O 失敗を区別する。
enum ContainerIOFailure {
    static let reasonPrefix = "I/O error "

    static func error(path: String, code: Int32) -> EPUBError {
        .containerReadFailed(
            path: path,
            reason: "\(reasonPrefix)\(code): \(String(cString: strerror(code)))")
    }

    static func isIOFailure(_ error: EPUBError) -> Bool {
        guard case .containerReadFailed(_, let reason) = error else { return false }
        return reason.hasPrefix(reasonPrefix)
    }

    static func posixErrorCode(from error: NSError) -> Int32? {
        if error.domain == NSPOSIXErrorDomain { return Int32(error.code) }
        guard let underlying = error.userInfo[NSUnderlyingErrorKey] as? NSError else { return nil }
        return posixErrorCode(from: underlying)
    }
}

/// 任意メタデータの欠落・破損には寛容でも、OS の I/O 失敗は空の成功結果にしない。
/// 再 open で回復できるよう、Foundation/POSIX の元の error、または識別可能な
/// EPUBError の I/O 失敗を呼出側へ渡す。
func optionalContainerData(_ reader: any ContainerReader, at path: String) throws -> Data? {
    do { return try reader.read(path) }
    catch let error as EPUBError where ContainerIOFailure.isIOFailure(error) { throw error }
    catch is EPUBError { return nil }
}

/// cooViewer-oxr.46 C44: 自炊層に多い梱包ミスを、厳密な解決が外れたときだけ
/// 救済する包み。ルート接頭辞(フォルダごと圧縮)・大文字小文字違いの一意一致を
/// 扱う。正しい本では最初の完全一致で抜け、小文字索引も最初の不一致まで作らない。
struct RescuingContainerReader: ContainerReader {
    /// 小文字索引を最初の厳密解決の失敗時まで遅延構築する。
    private final class LazyCaseInsensitiveIndex: @unchecked Sendable {
        private let lock = NSLock()
        private let base: any ContainerReader
        private var cached: [String: String]?

        init(base: any ContainerReader) { self.base = base }

        var table: [String: String] {
            lock.lock()
            if let cached { lock.unlock(); return cached }
            lock.unlock()
            let built = Self.build(from: base.allPaths)
            lock.lock()
            if let existing = cached { lock.unlock(); return existing }
            cached = built
            lock.unlock()
            return built
        }

        private static func build(from paths: [String]) -> [String: String] {
            // OPF の href は大文字小文字が食い違うことがある。一意に定まる場合だけ
            // 救済し、複数候補があるときは曖昧なので手を出さない。
            var table: [String: String] = [:]
            table.reserveCapacity(paths.count)
            var ambiguous: Set<String> = []
            for path in paths {
                let key = path.lowercased()
                if ambiguous.contains(key) { continue }
                if table.updateValue(path, forKey: key) != nil {
                    table[key] = nil
                    ambiguous.insert(key)
                }
            }
            return table
        }
    }

    private let base: any ContainerReader
    /// 全エントリが共有する余分な先頭ディレクトリ("book/" 等。無ければ空)
    private let rootPrefix: String
    /// 小文字化したパス → 実際のパス(一意に定まるものだけ。初回の救済時に構築)
    private let lazyCaseInsensitiveIndex: LazyCaseInsensitiveIndex

    init(base: any ContainerReader) {
        self.base = base
        // フォルダごと ZIP 圧縮すると全エントリが "書名/" の下に入る。
        // container.xml がそのまま見つかる通常の本では全一覧の列挙を省く。
        var prefix = ""
        if !base.exists("META-INF/container.xml") {
            let marker = "/META-INF/container.xml"
            let candidates = base.allPaths.filter { $0.hasSuffix(marker) }
            if candidates.count == 1, let only = candidates.first {
                prefix = String(only.dropLast(marker.count - 1))
            }
        }
        self.rootPrefix = prefix
        self.lazyCaseInsensitiveIndex = LazyCaseInsensitiveIndex(base: base)
    }

    var allPaths: [String] {
        guard !rootPrefix.isEmpty else { return base.allPaths }
        return base.allPaths.compactMap {
            $0.hasPrefix(rootPrefix) ? String($0.dropFirst(rootPrefix.count)) : nil
        }
    }

    /// 厳密な解決に失敗したときだけ試す候補(順に評価する)
    private func resolve(_ path: String) -> String? {
        if base.exists(path) { return path }
        if !rootPrefix.isEmpty, base.exists(rootPrefix + path) {
            return rootPrefix + path
        }
        let table = lazyCaseInsensitiveIndex.table
        if let match = table[path.lowercased()] { return match }
        if !rootPrefix.isEmpty,
           let match = table[(rootPrefix + path).lowercased()] {
            return match
        }
        return nil
    }

    func exists(_ path: String) -> Bool { resolve(path) != nil }

    /// 大きさを調べるパスと読むパスが食い違わないよう、`read` と同じ解決を使う
    /// (完全一致で抜けるので、通常の本では小文字索引を起こさない)
    func declaredSize(_ path: String) -> UInt64? {
        resolve(path).flatMap { base.declaredSize($0) }
    }

    func read(_ path: String) throws -> Data {
        guard let resolved = resolve(path) else {
            throw EPUBError.resourceNotFound(path)
        }
        return try base.read(resolved)
    }
}
