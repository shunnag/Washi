import Foundation

/// spine の 1 項目を読む順序で表したエントリ(マニフェストとパスを解決済み)。
///
/// A reading-order entry for one spine item (manifest- and path-resolved).
public struct ReadingOrderItem: Sendable {
    /// readingOrder 配列内のインデックス(Washi でいう「spine index」。
    /// linear="no" の項目も含む)。
    ///
    /// Index within the readingOrder array (what Washi calls the "spine index"; includes linear="no" items).
    public let spineIndex: Int
    public let itemRef: SpineItemRef
    public let item: ManifestItem
    /// コンテナ内の正規形のパス。
    ///
    /// Canonical path within the container.
    public let containerPath: String
    /// フォールバック連鎖をたどって最初に見つかる、実在する描画可能な
    /// マニフェスト項目。利用可能なフォールバックが不要、または存在しない場合は
    /// ``item`` と同じ。
    ///
    /// The first renderable, existing manifest item reached through the
    /// fallback chain. This equals ``item`` when no usable fallback is needed
    /// or available.
    public let resolvedItem: ManifestItem
    /// ``resolvedItem`` の正規形のパス。描画と本文抽出にはこのパスを使い、
    /// 宣言された spine の識別には引き続き ``containerPath`` を使う。
    ///
    /// Canonical path of ``resolvedItem``. Rendering and content extraction
    /// should use this path while preserving ``containerPath`` as the declared
    /// spine identity.
    public let resolvedContainerPath: String
}

/// EPUB 1 冊を扱う窓口。
/// 開くときに OCF → パッケージ文書 → ナビゲーション → encryption.xml の順に
/// 解析し、変更されない出版物メタデータ(`Sendable`)を公開する。
/// リソースの読み取りと、同期制御された抽出本文キャッシュはスレッドセーフ。
///
/// A facade for a single EPUB book.
/// On open it parses OCF → package document → navigation → encryption.xml,
/// then exposes immutable publication metadata (`Sendable`). Resource reads
/// and the synchronized extracted-text cache are thread-safe.
public final class EPUBPublication: Sendable {
    public let url: URL
    let container: OCFContainer
    public let package: EPUBPackage
    public let navigation: EPUBNavigation
    public let encryption: EPUBEncryptionInfo
    public let readingOrder: [ReadingOrderItem]
    /// コンテナ内パス → マニフェスト項目(メディアタイプ解決用)
    let manifestByPath: [String: ManifestItem]
    /// マニフェスト項目の id → コンテナ内パス。href の解決(パーセントデコードと
    /// `..` の畳み込み)は項目ごとに一度だけ行い、以後はここを引く。id は解析時に
    /// 一意になっている。解決できない href(絶対 URL)の項目は載せない(Washi-6ui)。
    let containerPathByManifestID: [String: String]
    /// cooViewer-oxr.8: 目次解決を呼び出しごとの spine 線形走査にしない。
    package let spineIndexByContainerPath: [String: Int]
    /// 各項目の宣言パスと表示用パスだけの索引(文書順の先勝ち)。上の索引は先の項目の
    /// 代替文書が後の項目自身のパスを取ることがあるので、表示中のリンクの行き先は
    /// こちらで決める(Washi-6ui)。
    let spineIndexByOwnContainerPath: [String: Int]
    let indexedTOC: [IndexedTOCEntry]
    /// 本文の UTF-8 データを最大 32 MiB、件数は spine 全体を収める枠で FIFO 保持する。
    let extractedTextCache: ExtractedTextCache
    let effectiveReadingDirectionCache = EffectiveReadingDirectionCache()
    let singleImageItemCache = SingleImageItemCache()
    let fixedLayoutInfoCache: FixedLayoutInfoCache

    // MARK: - 初期化

    /// 呼び出し元のスレッド外で EPUB を開き、解析済みの出版物を返す。
    ///
    /// Opens an EPUB off the calling thread and returns the parsed publication.
    ///
    /// 大きな本の解析(ZIP 展開・XML 解析)は CPU 負荷が高いため、
    /// `.userInitiated` 優先度の detached task で実行し、メインアクターから
    /// 呼び出しても応答性を保つ。UI コードでは同期イニシャライザよりこちらを推奨。
    ///
    /// Parsing a large book (unzip, XML) is CPU-bound; this runs it at
    /// `.userInitiated` priority on a detached task so callers on the main
    /// actor stay responsive. Prefer this over the synchronous initializer in
    /// UI code.
    ///
    /// - Parameters:
    ///   - url: `.epub` ファイルまたは展開済みの EPUB ディレクトリ。
    ///     a `.epub` file or an unpacked EPUB directory.
    ///   - readStrategy: ディスクからのバイト列の読み込み方
    ///     (``EPUBReadStrategy`` を参照。`.alwaysCopy` は状態が変わりやすい
    ///     ファイルや信頼できないファイルのメモリマップを避ける)。
    ///     how the bytes are read from disk (see
    ///     ``EPUBReadStrategy``; `.alwaysCopy` avoids memory-mapping for
    ///     volatile or untrusted files).
    public static func open(url: URL,
                            readStrategy: EPUBReadStrategy = .mappedIfSafe)
        async throws -> EPUBPublication {
        try await Task.detached(priority: .userInitiated) {
            try EPUBPublication(url: url, readStrategy: readStrategy)
        }.value
    }

    /// `.epub` ファイルまたは展開済みの EPUB ディレクトリを開く。
    /// `readStrategy` でバイト列の読み込み方を指定する(``EPUBReadStrategy`` を参照)。
    ///
    /// Opens a `.epub` file or an already-unpacked EPUB directory.
    /// `readStrategy` controls how the bytes are read (see ``EPUBReadStrategy``).
    public convenience init(url: URL,
                            readStrategy: EPUBReadStrategy = .mappedIfSafe) throws {
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path,
                                             isDirectory: &isDirectory) else {
            throw EPUBError.notAnEPUB(url.path)
        }
        if isDirectory.boolValue {
            try self.init(url: url, reader: FolderContainerReader(
                rootURL: url, readStrategy: readStrategy))
        } else {
            let archive: ZipArchive
            do {
                archive = try ZipArchive(url: url, readStrategy: readStrategy)
            } catch let error as ZipError {
                throw EPUBError.notAnEPUB(
                    "Unable to read ZIP: \(error.localizedDescription)")
            }
            try self.init(url: url, reader: ZipContainerReader(archive: archive))
        }
    }

    /// メモリ内の `.epub` データから開く(アーカイブ内に入っている EPUB など)。
    ///
    /// Opens from in-memory `.epub` data (e.g. an EPUB nested inside an archive).
    public convenience init(data: Data, displayURL: URL) throws {
        let archive: ZipArchive
        do {
            archive = try ZipArchive(data: data)
        } catch {
            throw EPUBError.notAnEPUB(
                "Unable to read ZIP: \(error.localizedDescription)")
        }
        try self.init(url: displayURL, reader: ZipContainerReader(archive: archive))
    }

    init(url: URL, reader baseReader: any ContainerReader) throws {
        self.url = url
        // cooViewer-oxr.46 C44: 自炊層の梱包ミス(フォルダごと圧縮・大文字小文字
        // 違い)を、厳密な解決が外れたときだけ救済する。
        let reader: any ContainerReader = RescuingContainerReader(base: baseReader)
        let container = try OCFContainer(reader: reader)
        self.container = container

        // 複数 rootfile は先頭(デフォルトレンディション)を採用(OCF §3.5.2.1)
        guard let packagePath = container.packageDocumentPaths.first,
              reader.exists(packagePath) else {
            throw EPUBError.malformed("Package document not found")
        }
        // cooViewer-oxr.46 C46: iBooks / Kobo の display-options.xml による
        // 固定レイアウト表明はパッケージ文書の外にあるので、ここで読んで渡す。
        let package = try PackageDocumentParser.parse(
            data: reader.read(packagePath), at: packagePath,
            legacyFixedLayoutHint: try Self.displayOptionsDeclareFixedLayout(reader: reader))
        self.package = package

        // encryption.xml(なければ空)
        let encryptionPath = "META-INF/encryption.xml"
        if reader.exists(encryptionPath),
           let data = try optionalContainerData(reader, at: encryptionPath) {
            self.encryption = (try? EPUBEncryptionInfo.parse(data: data)) ?? .empty
        } else {
            self.encryption = .empty
        }

        // 読書順: spine → manifest → コンテナ内パス
        var readingOrder: [ReadingOrderItem] = []
        readingOrder.reserveCapacity(package.spine.itemRefs.count)
        var manifestByPath: [String: ManifestItem] = [:]
        manifestByPath.reserveCapacity(package.manifest.count)
        var containerPathByManifestID: [String: String] = [:]
        containerPathByManifestID.reserveCapacity(package.manifest.count)
        for item in package.manifest {
            if let path = ContainerPath.resolve(base: packagePath, href: item.href) {
                manifestByPath[path] = item
                containerPathByManifestID[item.id] = path
            }
        }
        for itemRef in package.spine.itemRefs {
            guard let item = package.manifestByID[itemRef.idref],
                  let path = containerPathByManifestID[item.id]
            else { continue }
            // cooViewer-oxr.16: 宣言項目が非描画形式または欠落なら、fallback
            // 連鎖のうち描画可能かつ実在する最初の項目を表示用に採用する。
            let resolved = Self.resolvedSpineResource(
                for: item, package: package,
                containerPathByManifestID: containerPathByManifestID,
                reader: reader) ?? (item: item, path: path)
            readingOrder.append(ReadingOrderItem(
                spineIndex: readingOrder.count,
                itemRef: itemRef, item: item, containerPath: path,
                resolvedItem: resolved.item,
                resolvedContainerPath: resolved.path))
        }
        guard !readingOrder.isEmpty else {
            throw EPUBError.malformed("Spine is empty")
        }
        self.readingOrder = readingOrder
        self.fixedLayoutInfoCache = FixedLayoutInfoCache(entryLimit: readingOrder.count)
        self.manifestByPath = manifestByPath
        self.containerPathByManifestID = containerPathByManifestID

        var spineIndexByContainerPath: [String: Int] = [:]
        spineIndexByContainerPath.reserveCapacity(readingOrder.count)
        var spineIndexByOwnContainerPath: [String: Int] = [:]
        spineIndexByOwnContainerPath.reserveCapacity(readingOrder.count)
        for entry in readingOrder {
            if spineIndexByOwnContainerPath[entry.containerPath] == nil {
                spineIndexByOwnContainerPath[entry.containerPath] = entry.spineIndex
            }
            if spineIndexByOwnContainerPath[entry.resolvedContainerPath] == nil {
                spineIndexByOwnContainerPath[entry.resolvedContainerPath] = entry.spineIndex
            }
            if spineIndexByContainerPath[entry.containerPath] == nil {
                spineIndexByContainerPath[entry.containerPath] = entry.spineIndex
            }
            if entry.resolvedContainerPath != entry.containerPath,
               spineIndexByContainerPath[entry.resolvedContainerPath] == nil {
                spineIndexByContainerPath[entry.resolvedContainerPath] = entry.spineIndex
            }
            // fallback 宣言を持たない通常の項目では連鎖配列・Set を確保しない。
            guard entry.item.fallback != nil else { continue }
            // 描画可能な宣言項目でも、代替文書を指す目次・内部リンクを同じ
            // spine へ対応付ける。連鎖が重なる場合は従来の文書順の先勝ちを守る。
            for fallbackItem in Self.fallbackChain(for: entry.item, package: package) {
                if let path = containerPathByManifestID[fallbackItem.id],
                   spineIndexByContainerPath[path] == nil {
                    spineIndexByContainerPath[path] = entry.spineIndex
                }
            }
        }
        self.spineIndexByContainerPath = spineIndexByContainerPath
        self.spineIndexByOwnContainerPath = spineIndexByOwnContainerPath

        // cooViewer-oxr.9: EPUB 3 nav を優先し、toc が空なら NCX で補完する。
        var navigation = EPUBNavigation()
        if let navItem = package.navItem,
           let navPath = containerPathByManifestID[navItem.id],
           reader.exists(navPath),
           let data = try optionalContainerData(reader, at: navPath),
           let parsed = try? NavigationDocumentParser.parse(data: data, at: navPath) {
            navigation = parsed
        }
        if navigation.toc.isEmpty {
            let declaredNCX = package.spine.tocItemID
                .flatMap { package.manifestByID[$0] }
            let ncxItem = declaredNCX ?? package.manifest.first {
                $0.mediaType.lowercased() == "application/x-dtbncx+xml"
            }
            if let ncxItem,
               let ncxPath = containerPathByManifestID[ncxItem.id],
               reader.exists(ncxPath),
               let data = try optionalContainerData(reader, at: ncxPath),
               let ncx = try? NCXParser.parse(data: data, at: ncxPath) {
                if navigation.basePath.isEmpty {
                    navigation = ncx
                } else {
                    // cooViewer-oxr.9: nav と NCX の配置先が異なっても、単一の
                    // navigation.basePath から両方を正しく解決できる形へ直す。
                    navigation.toc = Self.rootRelativeNavigationItems(
                        ncx.toc, sourceBasePath: ncx.basePath)
                    if navigation.pageList.isEmpty {
                        navigation.pageList = Self.rootRelativeNavigationItems(
                            ncx.pageList, sourceBasePath: ncx.basePath)
                    }
                }
            }
        }
        self.navigation = navigation
        self.indexedTOC = Self.indexTOC(
            navigation.toc, basePath: navigation.basePath,
            spineIndexByContainerPath: spineIndexByContainerPath)
        // 全項目の順走査で次に必要な本文を件数だけで追い出さない。
        // 空章の管理件数は有限のまま、保持本文の安全上限は引き続き 32 MiB とする。
        self.extractedTextCache = ExtractedTextCache(
            byteLimit: 32 * 1024 * 1024, entryLimit: max(512, readingOrder.count))
    }

    /// META-INF の display-options.xml(Apple / Kobo)が固定レイアウトを表明して
    /// いるか。`<option name="fixed-layout">true</option>` の形。
    private static func displayOptionsDeclareFixedLayout(
        reader: any ContainerReader) throws -> Bool {
        let paths = ["META-INF/com.apple.ibooks.display-options.xml",
                     "META-INF/com.kobobooks.display-options.xml"]
        for path in paths where reader.exists(path) {
            guard let data = try optionalContainerData(reader, at: path),
                  let document = try? WashiXML.document(from: data),
                  let root = document.rootElement() else { continue }
            if optionSaysFixedLayout(root) { return true }
        }
        return false
    }

    private static func optionSaysFixedLayout(_ element: XMLElement) -> Bool {
        if element.name?.lowercased() == "option",
           element.attr("name")?.lowercased() == "fixed-layout",
           (element.stringValue ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
               .lowercased() == "true" {
            return true
        }
        for child in element.children ?? [] {
            if let child = child as? XMLElement, optionSaysFixedLayout(child) {
                return true
            }
        }
        return false
    }

    /// マニフェストのフォールバック連鎖(指定した項目自身から始め、循環があれば
    /// そこで打ち切る。EPUB RS 3.3 §5.4)。
    ///
    /// The manifest fallback chain (starting with the item itself; cycles are
    /// broken there. EPUB RS 3.3 §5.4).
    public func fallbackChain(for item: ManifestItem) -> [ManifestItem] {
        Self.fallbackChain(for: item, package: package)
    }

    // 初期化中の索引構築も、公開 API と同じ循環・欠落時の打ち切り規則を使う。
    private static func fallbackChain(
        for item: ManifestItem, package: EPUBPackage
    ) -> [ManifestItem] {
        var chain: [ManifestItem] = []
        _ = firstInFallbackChain(of: item, package: package) { member -> Bool? in
            chain.append(member)
            return nil
        }
        return chain
    }

    /// フォールバック連鎖を先頭からたどり、`visit` が最初に返した値で打ち切る。
    /// 循環と、存在しない id への参照は連鎖の終わりとして扱う。大半の項目は
    /// fallback を持たないので、その場合は Set を作らない(Washi-6ui)。
    private static func firstInFallbackChain<Value>(
        of item: ManifestItem, package: EPUBPackage,
        visit: (ManifestItem) -> Value?
    ) -> Value? {
        if let value = visit(item) { return value }
        guard item.fallback != nil else { return nil }
        var seen: Set<String> = [item.id]
        var current = item
        while let fallbackID = current.fallback,
              let next = package.manifestByID[fallbackID],
              seen.insert(fallbackID).inserted {
            if let value = visit(next) { return value }
            current = next
        }
        return nil
    }

    /// cooViewer-oxr.16: 循環を打ち切りつつ、実在性も含めて fallback を解決する。
    /// spine 表示に使える Core Media Type と XHTML だけを終端候補にし、未知形式は
    /// 連鎖をさらに辿る。
    private static func resolvedSpineResource(
        for item: ManifestItem, package: EPUBPackage,
        containerPathByManifestID: [String: String],
        reader: any ContainerReader
    ) -> (item: ManifestItem, path: String)? {
        firstInFallbackChain(of: item, package: package) {
            candidate -> (item: ManifestItem, path: String)? in
            guard let path = containerPathByManifestID[candidate.id],
                  EPUBMediaType.isRenderableSpineMediaType(candidate.mediaType),
                  reader.exists(path) else { return nil }
            return (candidate, path)
        }
    }

    // MARK: - 基本情報

    public var metadata: EPUBMetadata { package.metadata }
    public var isFixedLayout: Bool { package.isFixedLayout }

    /// コンテナ内の、ディレクトリを除く読み取り可能な全リソースのパス。順序は不定。
    /// 索引作成、抽出ツール、本の同梱内容の監査に使える。各リソースは ``resource(at:)``
    /// で読める。`..` 成分・絶対パス・空の成分・制御文字を含み、読み取り側でも
    /// 拒否される生の ZIP エントリ名は列挙しない。先頭の `/` や `./` だけが余分な
    /// エントリは、それを除いた名前で列挙し、その名前で読める。ただし、その名前
    /// (大文字小文字の違いを除く)のエントリが既にある場合や、複数のエントリが
    /// 同じ名前になる場合は列挙しない。
    ///
    /// Every readable non-directory resource path in the container, in no particular
    /// order. Useful for indexing, extraction tools, or auditing what a book
    /// ships. Read individual resources with ``resource(at:)``. Raw ZIP entry
    /// names that are also rejected when read are omitted: parent or empty path
    /// components, absolute paths, and names containing control characters.
    /// Entries whose only problem is a leading `/` or `./` are listed, and read,
    /// under the name without that prefix, unless another entry already has that
    /// name (ignoring case) or several entries reduce to the same name.
    public var resourcePaths: [String] { container.reader.allPaths }
    public var readingDirection: PageProgressionDirection {
        package.readingDirection
    }

    // MARK: - DRM

    /// spine のコンテンツ文書が未知のアルゴリズムで暗号化されている場合に true。
    /// Washi では開けない、本来の DRM による保護を表す。未知の暗号化を使うのが
    /// フォントなどの補助リソースだけなら、本は開ける(そのフォントなしで描画を
    /// 続ける。EPUB 3.3 OCF §4.4.2 で認められている)。
    ///
    /// True when a spine content document is encrypted with an unknown
    /// algorithm — genuine DRM protection that Washi cannot open.
    /// If only auxiliary resources (fonts, etc.) use unknown encryption the
    /// book is still openable (rendering continues without that font;
    /// permitted by EPUB 3.3 OCF §4.4.2).
    public var isDRMProtected: Bool {
        guard !encryption.unknownEncryptedResources.isEmpty else { return false }
        let spinePaths = Set(readingOrder.map(\.containerPath))
        return encryption.unknownEncryptedResources.keys
            .contains { spinePaths.contains($0) }
    }

    /// META-INF 内の特徴的なファイルから推定した DRM 方式。
    /// DRM で保護されていなければ nil。
    ///
    /// Best-guess DRM scheme (detected from fingerprint files under META-INF); nil when not DRM-protected.
    public var drmSchemeName: String? {
        // 「DRM 保護がなければ nil」の契約を全分岐で守る。再梱包された非暗号化
        // EPUB に META-INF/sinf.xml や license.lcpl が残っていても DRM と報告
        // しない(cooViewer-2hp)。Adobe ADEPT は既に isDRMProtected で判定して
        // いたので、その判定を先頭へ上げて LCP / FairPlay も共有する。
        guard isDRMProtected else { return nil }
        let reader = container.reader
        if reader.exists("META-INF/license.lcpl") { return "Readium LCP" }
        if reader.exists("META-INF/sinf.xml") { return "Apple FairPlay" }
        if reader.exists("META-INF/rights.xml") { return "Adobe ADEPT" }
        return "Unknown DRM"
    }

    // MARK: - リソース

    /// コンテナ内パスでリソースを読み取り、フォントの難読化は透過的に解除する。
    /// 未知の暗号化が施されたリソースでは drmProtected を投げる。
    /// ZIP 展開中に呼び出し元 Task の取消しを検出すると `CancellationError` を投げる。
    ///
    /// Reads a resource by its container path, transparently reversing font
    /// obfuscation. Throws drmProtected for a resource under unknown encryption.
    /// Throws `CancellationError` if cancellation of the calling task is detected during ZIP decompression.
    public func resource(at containerPath: String) throws -> (data: Data, mediaType: String) {
        // コンテナ内パスはデコード済みが正規形。二重デコードしない(sanitize)
        let path = ContainerPath.sanitize(containerPath)
        if let algorithm = encryption.unknownEncryptedResources[path] {
            throw EPUBError.drmProtected(scheme: algorithm)
        }
        var data = try container.reader.read(path)
        if let algorithm = encryption.obfuscatedResources[path] {
            data = deobfuscatedFont(data, algorithm: algorithm)
        }
        let mediaType = manifestByPath[path]?.mediaType
            ?? EPUBMediaType.guessed(fromPath: path)
        return (data, mediaType)
    }

    /// 難読化解除に使う識別子の選択。IDPF は unique-identifier そのもの。
    /// Adobe は「UUID 形の dc:identifier」を鍵にするツールが実在するため、
    /// unique-identifier が UUID 形でなければ他の識別子から UUID 形を探す
    /// (readium-js #153 の実運用知見)
    /// 難読化を解いたうえで、結果がフォントとして読めることを確かめる。
    /// encryption.xml の宣言は無条件には信じられない: Sigil や calibre の
    /// 編集で dc:identifier が差し替わった本、難読化していないのに宣言だけ
    /// 残った本があり、そのまま XOR するとフォントが壊れて WebKit が黙って
    /// 代替フォントへ落ちる(縦書き専用フォントや外字で字形が消える)。
    /// 宣言された識別子群を順に試し、どれも通らなければ素のデータを見る。
    /// 見つからなければ従来どおり最初の候補の結果を返す(cooViewer-oxr.46 C47)。
    private func deobfuscatedFont(
        _ data: Data, algorithm: EPUBEncryptionInfo.ObfuscationAlgorithm) -> Data {
        var fallback: Data?
        for identifier in obfuscationIdentifierCandidates(for: algorithm) {
            let candidate = FontDeobfuscator.deobfuscate(
                data, algorithm: algorithm, uniqueIdentifier: identifier)
            if FontDeobfuscator.looksLikeFont(candidate) { return candidate }
            if fallback == nil { fallback = candidate }
        }
        // 宣言だけ残っていて実際には難読化されていない本の救済。
        if FontDeobfuscator.looksLikeFont(data) { return data }
        return fallback ?? data
    }

    /// 難読化解除に使う識別子の候補(先頭が従来の選択)。
    private func obfuscationIdentifierCandidates(
        for algorithm: EPUBEncryptionInfo.ObfuscationAlgorithm) -> [String] {
        var candidates: [String] = []
        if let primary = obfuscationIdentifier(for: algorithm) {
            candidates.append(primary)
        }
        for identifier in metadata.identifiers.map(\.value)
        where !candidates.contains(identifier) {
            candidates.append(identifier)
        }
        return candidates
    }

    private func obfuscationIdentifier(
        for algorithm: EPUBEncryptionInfo.ObfuscationAlgorithm) -> String? {
        switch algorithm {
        case .idpf:
            return metadata.uniqueIdentifier
        case .adobe:
            if let uid = metadata.uniqueIdentifier,
               FontDeobfuscator.adobeKey(uniqueIdentifier: uid) != nil {
                return uid
            }
            return metadata.identifiers.map(\.value)
                .first { FontDeobfuscator.adobeKey(uniqueIdentifier: $0) != nil }
                ?? metadata.uniqueIdentifier
        }
    }

    /// 基準パスと相対 href からリソースを読み取る(ナビゲーション項目の解決など)。
    /// ZIP 展開中に呼び出し元 Task の取消しを検出すると `CancellationError` を投げる。
    ///
    /// Reads a resource from a base path plus a relative href (e.g. resolving navigation items).
    /// Throws `CancellationError` if cancellation of the calling task is detected during ZIP decompression.
    public func resource(relativeTo basePath: String,
                         href: String) throws -> (data: Data, mediaType: String) {
        guard let path = ContainerPath.resolve(base: basePath, href: href) else {
            throw EPUBError.resourceNotFound(href)
        }
        return try resource(at: path)
    }

    /// 基準パスからの相対 href を、コンテナ内パスへ解決する。
    ///
    /// Resolves an href (relative to a base path) into a container path.
    public func containerPath(forHref href: String,
                              relativeTo basePath: String) -> String? {
        ContainerPath.resolve(base: basePath, href: href)
    }

    /// コンテナ内パスが存在するかを確認する。
    ///
    /// Checks whether a container path exists.
    public func resourceExists(at containerPath: String) -> Bool {
        container.reader.exists(ContainerPath.sanitize(containerPath))
    }
}
