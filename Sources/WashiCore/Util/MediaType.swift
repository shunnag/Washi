import Foundation

/// EPUB 向けのメディアタイプ定数と、拡張子に基づく推測。
/// マニフェストの宣言を優先し、宣言のないリソース(補助ファイルなど)を
/// 配信するときだけ、拡張子による推測へフォールバックする。
///
/// Media-type constants for EPUB, plus extension-based inference.
/// Trusts the manifest declaration first; falls back to guessing from the
/// extension only when serving a resource that has no declaration (auxiliary
/// files and the like).
public enum EPUBMediaType {
    public static let xhtml = "application/xhtml+xml"
    public static let ncx = "application/x-dtbncx+xml"
    public static let opf = "application/oebps-package+xml"
    public static let epub = "application/epub+zip"
    public static let svg = "image/svg+xml"
    public static let css = "text/css"
    public static let javascript = "application/javascript"
    public static let smil = "application/smil+xml"

    /// コア画像タイプ(EPUB 3.3 のコアメディアタイプ)。
    ///
    /// Core image types (EPUB 3.3 core media types).
    public static let coreImageTypes: Set<String> = [
        "image/jpeg", "image/png", "image/gif", "image/webp", svg,
    ]

    static let byExtension: [String: String] = [
        "xhtml": xhtml, "html": xhtml, "htm": xhtml,
        "css": css,
        "js": javascript, "mjs": javascript,
        "svg": svg,
        "png": "image/png", "jpg": "image/jpeg", "jpeg": "image/jpeg",
        "gif": "image/gif", "webp": "image/webp", "avif": "image/avif",
        "otf": "font/otf", "ttf": "font/ttf",
        "woff": "font/woff", "woff2": "font/woff2",
        "mp3": "audio/mpeg", "m4a": "audio/mp4", "aac": "audio/mp4",
        "ogg": "audio/ogg", "opus": "audio/ogg", "wav": "audio/wav",
        "mp4": "video/mp4", "m4v": "video/mp4", "webm": "video/webm",
        "smil": smil, "ncx": ncx, "opf": opf,
        "xml": "application/xml", "json": "application/json",
        "txt": "text/plain",
    ]

    /// ファイルの拡張子からメディアタイプを推測する(不明な拡張子は
    /// octet-stream へフォールバックする)。
    ///
    /// Infers the media type from the file extension (unknown extensions fall back to octet-stream).
    public static func guessed(fromPath path: String) -> String {
        let ext = (path as NSString).pathExtension.lowercased()
        return byExtension[ext] ?? "application/octet-stream"
    }

    /// マニフェスト宣言のメディアタイプを比較用に正規化する(`;charset=…` 等の
    /// パラメータを落とし、前後の空白を除いて小文字化する)。
    package static func normalized(_ mediaType: String) -> String {
        mediaType.split(separator: ";", maxSplits: 1,
                        omittingEmptySubsequences: false).first.map {
            String($0).trimmingCharacters(in: .whitespacesAndNewlines)
                .lowercased()
        } ?? ""
    }

    /// `normalized` と同じだが、`;` で区切った空の部分を飛ばして最初の型を採る。
    /// `;image/png` のような壊れた宣言でも、ラッパーの `<img>` に載せれば WebKit が中身から
    /// 画像と判断して表示できるので、Washi の読み込み可否とラッパーの要否だけで使う(Washi-6ui)。
    /// 配信する Content-Type や Core の fallback 解決は `normalized` のまま変えない。
    package static func normalizedSkippingEmptyParts(_ mediaType: String) -> String {
        mediaType.split(separator: ";", maxSplits: 1).first.map {
            String($0).trimmingCharacters(in: .whitespacesAndNewlines)
                .lowercased()
        } ?? ""
    }

    /// spine の文書として描けるメディアタイプか(XHTML とコア画像タイプ)。Core の
    /// fallback 解決と Washi の読み込み可否が、対応形式の一覧を共有する(Washi-6ui)。
    package static func isRenderableSpineMediaType(_ mediaType: String) -> Bool {
        let type = normalized(mediaType)
        return type == xhtml || coreImageTypes.contains(type)
    }

    /// メディアタイプがフォントかどうか(難読化対象の判定などに使う)。
    ///
    /// Whether the media type is a font (used, for example, to decide obfuscation targets).
    public static func isFont(_ mediaType: String) -> Bool {
        mediaType.hasPrefix("font/")
            || mediaType == "application/font-woff"
            || mediaType == "application/vnd.ms-opentype"
            || mediaType == "application/x-font-ttf"
            || mediaType == "application/x-font-otf"
            || mediaType == "application/x-font-truetype"
            || mediaType == "application/x-font-opentype"
    }

    /// ブラウザが解釈する文書のメディアタイプかどうか(charset を付けるかの
    /// 判定に使う)。
    ///
    /// Whether the media type is a document the browser should interpret (decides whether to attach a charset).
    public static func isTextual(_ mediaType: String) -> Bool {
        mediaType.hasPrefix("text/")
            || mediaType.hasSuffix("+xml")
            || mediaType == javascript
            || mediaType == "application/xml"
            || mediaType == "application/json"
    }
}
