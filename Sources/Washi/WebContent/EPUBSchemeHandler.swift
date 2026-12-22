import Foundation
import WebKit

/// EPUB コンテナ内のリソースを WKWebView に配信するカスタムスキームハンドラ。
/// URL の形式: washi-epub://<インスタンス ID>/<コンテナ内パス>
/// コンテナ内パスはパーセント符号化する。
///
/// Custom scheme handler that serves resources inside an EPUB container to a WKWebView.
/// URL form: washi-epub://<instance ID>/<container path (percent-encoded)>
///
/// このハンドラ単体で構成されるのは応答 CSP だけで、`washi-epub` 以外の遷移拒否、
/// `WKContentRuleList`、隔離された content world、著者スクリプトの硬化は含まない。
/// 通常は `EPUBReaderView` を使う。自前の WKWebView に接続する場合は、これらの層も
/// ホストが個別に構成する必要がある。
///
/// Only the response CSP is configured by this handler alone. It does not include
/// navigation refusal, `WKContentRuleList`, an isolated content world, or scripted
/// content hardening. Use `EPUBReaderView` for the complete setup; a custom web view
/// requires the host to provide those layers separately.
///
/// 実運用の経験に基づく設計上の判断:
///
/// Design decisions (grounded in real-world operational experience):
///
/// - 応答はすべてメインスレッドで行う(WKURLSchemeTask の要件)。展開だけを
///   バックグラウンドで実行し、応答前には必ずタスクがまだ有効かを確かめる
///   (停止後に応答すると NSInternalInconsistencyException でクラッシュする)。
///   All responses happen on the main thread (a WKURLSchemeTask requirement). Only the
///   extraction runs in the background, and before responding we always verify the task
///   is still alive (responding after a stop crashes with NSInternalInconsistencyException).
/// - MIME 型は manifest の宣言に基づき明示する(スキームハンドラの応答では
///   内容から型を推測しない。XHTML が XML として解析されるのは
///   application/xhtml+xml で配信した場合だけ)。
///   The MIME type is stated explicitly from the manifest declaration (scheme-handler
///   responses do no sniffing; XHTML is only XML-parsed when served as application/xhtml+xml).
/// - CSP ヘッダで外部読み込みとスクリプトへの防御を重ねる(本は信頼しない)。
///   The CSP header gives defense-in-depth against external loads and scripts (the book is untrusted).
/// - audio/video には Range 要求が来るため、206 の部分応答に対応する。
///   audio/video receive Range requests, so 206 partial responses are supported.
@MainActor
public final class EPUBSchemeHandler: NSObject, WKURLSchemeHandler {
    public static let scheme = "washi-epub"
    private static let imageWrapperQueryName = "washi-wrap"
    /// 既定は 32 MiB。テストではインスタンスごとに小さい予算で境界条件を検証する。
    var rangeResourceCacheByteLimit = 32 * 1024 * 1024

    let publication: EPUBPublication
    /// この Web ビューインスタンスのホスト名(本ごとに一意 = オリジン分離)
    let instanceID: String
    /// scripted コンテンツを許可するか(CSP の script-src に反映)
    let allowsScripts: Bool

    // 本文と衝突しない、ビューごとに生成した連続スクロール用の文書。
    var scrollDocumentPath: String { "__washi-scroll-\(instanceID).xhtml" }
    var scrollDocumentURL: URL? { url(forContainerPath: scrollDocumentPath) }

    private var liveTasks: [ObjectIdentifier: Task<Void, Never>] = [:]
    /// contentType は応答ヘッダへそのまま載せる値
    private typealias ResourcePayload = (data: Data, mediaType: String, contentType: String)
    // Washi-1mg: detached は外側の取消しを継がないため、stop で両方を止める。
    private var extractionTasks: [ObjectIdentifier: Task<ResourcePayload?, Never>] = [:]
    private enum ExtractionKind {
        case document, media

        static func forPath(_ path: String) -> ExtractionKind {
            let mediaType = EPUBMediaType.normalized(EPUBMediaType.guessed(fromPath: path))
            return EPUBMediaType.isTextual(mediaType) ? .document : .media
        }
    }
    // Washi-1mg: 画像・CSS 等を並行して読みつつ、最大 512 MiB の展開が要求数だけ
    // 同時確保されないよう 4 本に絞る。枠は取消要求時でなく背景処理の終了時に返す。
    /// Washi-1mg: 構成時に設定し、要求の処理中は変更しない。
    var extractionLimit = 4
    /// 文書を優先し、メディアだけで全枠を占有させない。戻らない展開は打ち切る。
    var extractionTimeout: Duration = .seconds(30)
    /// テスト用: 展開枠を確保した直後の停止を同期で再現する。
    var extractionWillStartForTest: (() -> Void)?
    private var activeExtractionCount = 0
    private var activeMediaExtractionCount = 0
    private var extractionWaiters: [
        (id: ObjectIdentifier, kind: ExtractionKind,
         continuation: CheckedContinuation<Bool, Never>)
    ] = []

    /// 直近に Range 要求で展開したリソース(1件)。audio/video のシークは同じ
    /// ファイルへ Range 要求を繰り返すが、各要求ごとに publication.resource(at:) が
    /// エントリ全体を再 inflate + CRC していた(cooViewer-ebm)。展開結果を1件だけ
    /// 保持し、同一パスの後続 Range は再展開せず slice して返す。非 Range
    /// (XHTML/画像)は再要求されないので載せず、メディアと thrash させない。
    /// @MainActor なのでロック不要
    private(set) var cachedRangeResource: (path: String, data: Data, mediaType: String)?
    private var rangeResourceCacheGeneration: UInt = 0

    public init(publication: EPUBPublication, allowsScripts: Bool = false) {
        self.publication = publication
        self.instanceID = UUID().uuidString.lowercased()
        self.allowsScripts = allowsScripts
    }

    /// 抽出本文キャッシュと同様に、予算を超える単一リソースは保持しない。
    /// 大きなメディアも応答自体は妨げず、要求ごとに展開して必要範囲を返す。
    func cacheRangeResource(path: String, data: Data, mediaType: String) {
        guard data.count <= rangeResourceCacheByteLimit else { return }
        cachedRangeResource = (path, data, mediaType)
    }

    /// 保持中の展開データを破棄する。処理中の応答は継続するが、破棄前に始めた
    /// 展開が完了しても再保持しないよう世代を進める。
    func clearRangeResourceCache() {
        cachedRangeResource = nil
        rangeResourceCacheGeneration &+= 1
    }

    /// 直前に渡した連続表示の群の章。URL の組み立ては章ごとに URLComponents を往復し、
    /// 表示側は setup と再ページ割りのたびに群の全章を渡し直すので、群が同じ間は使い回す。
    /// 寸法は表示位置と予算で、実在性はフォルダの本に章が置かれると変わるので含めない(Washi-6ui)
    private var scrollItemCache: (range: Range<Int>, items: [EPUBScrollDocument.Item])?

    func scrollItems(in range: Range<Int>, of publication: EPUBPublication) -> [EPUBScrollDocument.Item] {
        // URL はこの handler の本のもの。別の本を渡されたら覚えず、使い回さない
        guard publication === self.publication else {
            return EPUBScrollDocument.items(in: range, of: publication, handler: self)
        }
        if let cached = scrollItemCache, cached.range == range { return cached.items }
        let items = EPUBScrollDocument.items(in: range, of: publication, handler: self)
        scrollItemCache = (range, items)
        return items
    }

    /// コンテナ内パスを、この本の URL に変換する。
    ///
    /// Container path → this book's URL.
    public func url(forContainerPath path: String) -> URL? {
        var components = URLComponents()
        components.scheme = Self.scheme
        components.host = instanceID
        components.path = "/" + path
        return components.url
    }

    /// 読書順の項目を WebKit で開く URL。ラスタ画像 spine には単一画像の
    /// ページレイアウトを適用できる合成 XHTML を使う。
    func url(forReadingOrderItem entry: ReadingOrderItem) -> URL? {
        guard var components = url(forContainerPath: entry.resolvedContainerPath)
            .flatMap({ URLComponents(url: $0, resolvingAgainstBaseURL: false) })
        else { return nil }
        guard Self.requiresImageWrapper(entry.resolvedItem.mediaType) else {
            return components.url
        }
        // cooViewer-oxr.15: 生画像を main resource として読む代わりに、
        // ReaderScripts の既存 image-page CSS 経路へ載せる予約 URL を発行する。
        components.queryItems = [URLQueryItem(
            name: Self.imageWrapperQueryName, value: "1")]
        return components.url
    }

    /// URL をコンテナ内パスに変換する(この本に属さなければ nil)。
    /// host 名が一致しても、port または userinfo がある URL は WebKit が
    /// 別 origin として扱うため nil を返す。
    ///
    /// URL → container path (nil if it does not belong to this book).
    /// Returns nil for a URL with a port or userinfo even when its host matches,
    /// because WebKit treats it as a different origin.
    public func containerPath(for url: URL) -> String? {
        guard url.scheme?.lowercased() == Self.scheme,
              url.host()?.lowercased() == instanceID,
              url.port == nil, url.user() == nil else { return nil }
        let path = url.path(percentEncoded: false)
        return path.hasPrefix("/") ? String(path.dropFirst()) : path
    }

    // MARK: - WKURLSchemeHandler

    public func webView(_ webView: WKWebView, start urlSchemeTask: any WKURLSchemeTask) {
        let id = ObjectIdentifier(urlSchemeTask)
        guard let url = urlSchemeTask.request.url,
              let path = containerPath(for: url) else {
            urlSchemeTask.didFailWithError(URLError(.badURL))
            return
        }
        let rangeHeader = urlSchemeTask.request.value(forHTTPHeaderField: "Range")
        let publication = self.publication
        let cacheGeneration = rangeResourceCacheGeneration
        liveTasks[id] = Task { [weak self] in
            if let self, path == self.scrollDocumentPath {
                guard self.liveTasks[id] != nil else { return }
                self.liveTasks[id] = nil
                let data = EPUBScrollDocument.containerData
                self.reply(to: urlSchemeTask, url: url, data: data,
                           contentType: Self.contentType(for: EPUBMediaType.xhtml, data: data),
                           rangeHeader: nil)
                return
            }
            if Self.isImageWrapperURL(url),
               let entry = Self.imageWrapperEntry(forPath: path, in: publication),
               let resourceURL = self?.url(forContainerPath: path),
               let wrapper = Self.imageWrapperData(
                   imageURL: resourceURL, title: entry.resolvedItem.id)
            {
                guard let self, self.liveTasks[id] != nil else { return }
                self.liveTasks[id] = nil
                self.reply(to: urlSchemeTask, url: url, data: wrapper,
                           contentType: Self.contentType(for: EPUBMediaType.xhtml, data: wrapper),
                           rangeHeader: nil)
                return
            }
            // 直近 Range リソースの命中(メディアのシーク連打)は再展開せず即応答
            if let self, let cached = self.cachedRangeResource, cached.path == path {
                guard self.liveTasks[id] != nil else { return }  // stop 済み
                self.liveTasks[id] = nil
                self.reply(to: urlSchemeTask, url: url, data: cached.data,
                           contentType: Self.contentType(for: cached.mediaType, data: cached.data),
                           rangeHeader: rangeHeader)
                return
            }
            let kind = ExtractionKind.forPath(path)
            guard let self, await self.acquireExtractionSlot(for: id, kind: kind) else { return }
            self.extractionWillStartForTest?()
            // 待機中に stop された場合は、予約された枠を返して展開を始めない。
            guard self.liveTasks[id] != nil, !Task.isCancelled else {
                self.releaseExtractionSlot(for: kind)
                return
            }
            // Washi-1mg: CSS も同じ背景処理で補い、Range キャッシュには適用済みの
            // データを保持する。命中時の再走査・再複製とメインスレッドの占有を避ける。
            let extraction = Task.detached(priority: .userInitiated) {
                () -> ResourcePayload? in
                guard !Task.isCancelled,
                      let resource = try? publication.resource(at: path),
                      !Task.isCancelled else { return nil }
                let mediaType = resource.mediaType
                var data = resource.data
                // ヘッダ検証で octet-stream になる制御文字付き宣言も、従来どおり補わない。
                if EPUBMediaType.normalized(mediaType) == EPUBMediaType.css,
                   !Self.hasHeaderUnsafeBytes(mediaType) {
                    data = EPUBPrefixedCSS.polyfilledStylesheet(data)
                }
                guard !Task.isCancelled else { return nil }
                // 文字コードの判定は本文全体を読むことがあるので、応答する
                // メインスレッドではなくここで済ませる(Washi-6ui)
                return (data, mediaType, Self.contentType(for: mediaType, data: data))
            }
            self.extractionTasks[id] = extraction
            var payload: ResourcePayload?
            let completed = await TimeoutRace.run({
                payload = await extraction.value
            }, timeout: self.extractionTimeout)
            if !completed {
                // Washi-s76: 期限切れは要求をすぐ失敗させて次の読み込みへ進めるが、
                // 枠は stop と同じく detached 実処理の終了まで返さない。取消しに
                // 即応しない展開が枠の外で走り、同時展開の上限を崩さないようにする。
                extraction.cancel()
                if !Task.isCancelled, self.liveTasks[id] != nil {
                    self.liveTasks[id] = nil
                    urlSchemeTask.didFailWithError(URLError(.timedOut))
                }
                _ = await extraction.value
                self.extractionTasks[id] = nil
                self.releaseExtractionSlot(for: kind)
                return
            }
            self.extractionTasks[id] = nil
            self.releaseExtractionSlot(for: kind)
            guard self.liveTasks[id] != nil else { return }  // stop 済み
            self.liveTasks[id] = nil
            guard let payload else {
                urlSchemeTask.didFailWithError(URLError(.fileDoesNotExist))
                return
            }
            // Range 要求(メディアのシーク)は同一ファイルへ繰り返し来るので、
            // 展開結果を1件だけ保持する(cooViewer-ebm)。非 Range は載せない
            if rangeHeader != nil,
               self.rangeResourceCacheGeneration == cacheGeneration {
                self.cacheRangeResource(path: path, data: payload.data,
                                        mediaType: payload.mediaType)
            }
            self.reply(to: urlSchemeTask, url: url,
                       data: payload.data, contentType: payload.contentType,
                       rangeHeader: rangeHeader)
        }
    }

    public func webView(_ webView: WKWebView, stop urlSchemeTask: any WKURLSchemeTask) {
        let id = ObjectIdentifier(urlSchemeTask)
        liveTasks[id]?.cancel()
        extractionTasks[id]?.cancel()
        liveTasks[id] = nil  // 以後この task へは決して応答しない
        if let index = extractionWaiters.firstIndex(where: { $0.id == id }) {
            extractionWaiters.remove(at: index).continuation.resume(returning: false)
        }
    }

    private func acquireExtractionSlot(for id: ObjectIdentifier,
                                       kind: ExtractionKind) async -> Bool {
        guard liveTasks[id] != nil, !Task.isCancelled else { return false }
        if canStartExtraction(kind) {
            reserveExtractionSlot(kind)
            return true
        }
        return await withCheckedContinuation { continuation in
            extractionWaiters.append((id, kind, continuation))
        }
    }

    private func canStartExtraction(_ kind: ExtractionKind) -> Bool {
        switch kind {
        case .document:
            return activeExtractionCount < extractionLimit
        case .media:
            return activeExtractionCount < extractionLimit
                && activeMediaExtractionCount < max(1, extractionLimit - 1)
        }
    }

    private func reserveExtractionSlot(_ kind: ExtractionKind) {
        activeExtractionCount += 1
        if kind == .media { activeMediaExtractionCount += 1 }
    }

    private func releaseExtractionSlot(for kind: ExtractionKind) {
        activeExtractionCount -= 1
        if kind == .media { activeMediaExtractionCount -= 1 }
        // 文書を先に再開し、メディアの待ちだけで全枠を占有させない。
        if let index = extractionWaiters.firstIndex(where: { canStartExtraction($0.kind) }) {
            let waiter = extractionWaiters.remove(at: index)
            reserveExtractionSlot(waiter.kind)
            waiter.continuation.resume(returning: true)
        }
    }

    /// ヘッダに載せられない制御文字を含むか。背景の展開処理からも呼ぶ(Washi-6ui)。
    nonisolated private static func hasHeaderUnsafeBytes(_ value: String) -> Bool {
        value.utf8.contains { $0 < 0x20 || $0 == 0x7f }
    }

    /// 応答の Content-Type。背景の展開処理からも呼ぶ(Washi-6ui)。
    nonisolated static func contentType(for mediaType: String, data: Data) -> String {
        // Washi-hyt: 制御文字でヘッダが捨てられ、WebKit の型推測へ戻るのを防ぐ。
        guard !hasHeaderUnsafeBytes(mediaType) else {
            return "application/octet-stream"
        }
        let type = EPUBMediaType.normalized(mediaType)
        let parts = type.split(separator: "/", omittingEmptySubsequences: false)
        guard parts.count == 2, parts.allSatisfy({ part in
            !part.isEmpty && part.utf8.allSatisfy { byte in
                switch byte {
                case 0x30...0x39, 0x61...0x7a: return true
                default: return "!#$%&'*+-.^_`|~".utf8.contains(byte)
                }
            }
        }) else { return "application/octet-stream" }
        // Washi-hyt: 宣言 charset を落として WebKit に推測させないよう、
        // charset を補わない経路では元のパラメータを保つ。
        let parameters = mediaType.firstIndex(of: ";").map {
            mediaType[$0...].trimmingCharacters(in: .whitespacesAndNewlines)
        } ?? ""
        let contentType = type + parameters
        guard EPUBMediaType.isTextual(type) else { return contentType }
        let isXML = type == "application/xml" || type.hasSuffix("+xml")
        if isXML, let charset = XMLCharsetDetector.declaredCharsetName(
            in: data, includesHTMLMeta: false)
        {
            return "\(type); charset=\(charset)"
        }

        guard type == "text/html" || type == EPUBMediaType.xhtml,
              let charset = XMLCharsetDetector.declaredCharsetName(in: data)
        else { return contentType }
        // cooViewer-oxr.12: UTF-8 として正しい本文では古い meta 宣言を採用せず、
        // WebKit が誤った Shift_JIS 等で再解釈しないよう明示的に UTF-8 を返す。
        // 本文全体の String を確保せず、生バイトの UTF-8 妥当性だけを検査する。
        if isValidUTF8(data) {
            return "\(type); charset=utf-8"
        }
        return "\(type); charset=\(charset)"
    }

    /// RFC 3629 に従うゼロ確保の UTF-8 バイト列妥当性検査。
    nonisolated private static func isValidUTF8(_ data: Data) -> Bool {
        data.withUnsafeBytes { raw in
            let bytes = raw.bindMemory(to: UInt8.self)
            var i = 0
            let count = bytes.count
            while i < count {
                let b0 = bytes[i]
                if b0 < 0x80 {
                    i += 1
                } else if b0 >= 0xC2 && b0 <= 0xDF {
                    guard i + 1 < count, (bytes[i + 1] & 0xC0) == 0x80 else { return false }
                    i += 2
                } else if b0 >= 0xE0 && b0 <= 0xEF {
                    guard i + 2 < count else { return false }
                    let b1 = bytes[i + 1], b2 = bytes[i + 2]
                    guard (b1 & 0xC0) == 0x80, (b2 & 0xC0) == 0x80 else { return false }
                    if b0 == 0xE0 && b1 < 0xA0 { return false } // 冗長符号
                    if b0 == 0xED && b1 >= 0xA0 { return false } // サロゲート領域
                    i += 3
                } else if b0 >= 0xF0 && b0 <= 0xF4 {
                    guard i + 3 < count else { return false }
                    let b1 = bytes[i + 1], b2 = bytes[i + 2], b3 = bytes[i + 3]
                    guard (b1 & 0xC0) == 0x80, (b2 & 0xC0) == 0x80, (b3 & 0xC0) == 0x80 else {
                        return false
                    }
                    if b0 == 0xF0 && b1 < 0x90 { return false } // 冗長符号
                    if b0 == 0xF4 && b1 >= 0x90 { return false } // U+10FFFF 超
                    i += 4
                } else {
                    return false
                }
            }
            return true
        }
    }

    private static func imageWrapperEntry(forPath path: String,
                                          in publication: EPUBPublication) -> ReadingOrderItem? {
        if let index = publication.spineIndexByContainerPath[path] {
            let entry = publication.readingOrder[index]
            if entry.resolvedContainerPath == path
                && requiresImageWrapper(entry.resolvedItem.mediaType) {
                return entry
            }
        }
        return publication.readingOrder.first {
            $0.resolvedContainerPath == path && requiresImageWrapper($0.resolvedItem.mediaType)
        }
    }

    private static let cspAllowingScripts =
        contentSecurityPolicy(scriptSource: "'self' 'unsafe-inline'")
    private static let cspDisallowingScripts = contentSecurityPolicy(scriptSource: "'none'")

    // 本のスクリプトを許すかどうかで変わるのは script-src だけ。
    // cooViewer-oxr.46 C50: frame-src は 'self'。'none' だと同じ
    // コンテナ内の iframe(EPUB 3.3 が認める非スクリプトのものを
    // 含む)まで空枠になる。外部への埋め込みは default-src 'self' と
    // オリジン分離(ホスト名が本ごとの UUID)で塞がったまま。
    private static func contentSecurityPolicy(scriptSource: String) -> String {
        "default-src 'self'; img-src 'self' data:; media-src 'self' data:; "
            + "style-src 'self' 'unsafe-inline'; font-src 'self' data:; "
            + "script-src \(scriptSource); connect-src 'none'; frame-src 'self'"
    }

    static func isImageWrapperURL(_ url: URL) -> Bool {
        URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?
            .contains { $0.name == imageWrapperQueryName && $0.value == "1" }
            ?? false
    }

    static func requiresImageWrapper(_ value: String) -> Bool {
        let mediaType = EPUBMediaType.normalizedSkippingEmptyParts(value)
        // SVG は外部 CSS・画像・フォントを参照するコンテンツ文書なので、
        // 画像モードに制限する <img> へ包まず main resource として配信する。
        return mediaType.hasPrefix("image/") && mediaType != EPUBMediaType.svg
    }

    static func imageWrapperData(imageURL: URL, title: String) -> Data? {
        func escaped(_ source: String) -> String {
            source
                .replacingOccurrences(of: "&", with: "&amp;")
                .replacingOccurrences(of: "\"", with: "&quot;")
                .replacingOccurrences(of: "<", with: "&lt;")
                .replacingOccurrences(of: ">", with: "&gt;")
        }
        // cooViewer-oxr.15: body を画像 1 枚だけに保ち、既存の image-page
        // 判定と中央寄せ CSS をそのまま再利用する。
        // roll は自然寸法をそのまま使うため、ブラウザ既定の余白と行の隙間を除く。
        let document = """
            <?xml version="1.0" encoding="UTF-8"?>
            <!DOCTYPE html>
            <html xmlns="http://www.w3.org/1999/xhtml">
              <head><title>\(escaped(title))</title>
                <style>html, body { margin: 0; padding: 0; } img { display: block; }</style>
              </head>
              <body><img src="\(escaped(imageURL.absoluteString))" alt=""/></body>
            </html>
            """
        return document.data(using: .utf8)
    }

    private func reply(to task: any WKURLSchemeTask, url: URL,
                       data: Data, contentType: String, rangeHeader: String?) {
        // cooViewer-oxr.46 C30: Cache-Control を付けない。非 HTTP スキームの
        // サブリソースへ WebKit が与える無期限鮮度を no-store が打ち消しており、
        // 章送り・census 全項目・サムネイルのたびに同じ CSS/フォントを再 inflate
        // していた。ホスト名は本ごとの UUID なので別の本と取り違えることはなく、
        // データストアは nonPersistent なのでディスクにも残らない。
        var headers: [String: String] = [
            "Content-Security-Policy": allowsScripts
                ? Self.cspAllowingScripts : Self.cspDisallowingScripts,
            "Content-Type": contentType,
            "Accept-Ranges": "bytes",
        ]
        var statusCode = 200
        var body = data
        // Range 要求(audio/video のシーク)には 206 で応える
        if let rangeHeader, rangeHeader.hasPrefix("bytes="),
           let range = Self.parseRange(rangeHeader, total: data.count) {
            let base = data.startIndex
            statusCode = 206
            body = data.subdata(in: (base + range.lowerBound)..<(base + range.upperBound))
            headers["Content-Range"] =
                "bytes \(range.lowerBound)-\(range.upperBound - 1)/\(data.count)"
        }
        headers["Content-Length"] = String(body.count)
        guard let response = HTTPURLResponse(
            url: url, statusCode: statusCode, httpVersion: "HTTP/1.1",
            headerFields: headers) else {
            task.didFailWithError(URLError(.cannotParseResponse))
            return
        }
        task.didReceive(response)
        task.didReceive(body)
        task.didFinish()
    }

    /// "bytes=a-b" / "bytes=a-" / "bytes=-suffix" の単一レンジのみ対応
    static func parseRange(_ header: String, total: Int) -> Range<Int>? {
        guard total > 0 else { return nil }
        let spec = header.dropFirst("bytes=".count)
        guard !spec.contains(",") else { return nil }  // 複数レンジは全体応答へ
        let parts = spec.split(separator: "-", maxSplits: 1,
                               omittingEmptySubsequences: false)
        guard parts.count == 2 else { return nil }
        if parts[0].isEmpty {
            // 末尾 suffix 形式
            guard let suffix = Int(parts[1]), suffix > 0 else { return nil }
            let start = max(0, total - suffix)
            return start..<total
        }
        guard let start = Int(parts[0]), start >= 0, start < total else { return nil }
        let end: Int
        if parts[1].isEmpty {
            end = total - 1
        } else {
            // RFC 7233 の byte-range-spec は数値の終端を必須とする。
            // 不正値を 0 とみなさず Range 自体を無視する。
            guard let parsedEnd = Int(parts[1]), parsedEnd >= 0 else { return nil }
            end = min(parsedEnd, total - 1)
        }
        guard end >= start else { return nil }
        return start..<(end + 1)
    }
}
