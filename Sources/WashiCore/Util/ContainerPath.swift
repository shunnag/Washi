import Foundation

/// OCF 抽象コンテナ内のパス操作。
/// コンテナ内パスの正規形は「/ 区切り・先頭にスラッシュなし・パーセント
/// デコード済み」で、ZIP エントリ名と直接比較できる。
/// href(URI 参照)から解決するときは、フラグメントとクエリを取り除き、
/// `../` 成分を畳み込む。
///
/// Path arithmetic within an OCF abstract container.
/// A container-internal path is canonical when it is "/-separated, has no
/// leading slash, and is percent-decoded" (a form that can be compared directly
/// against ZIP entry names).
/// When resolving from an href (a URI reference), the fragment and query are
/// stripped and `../` segments are collapsed.
public enum ContainerPath {
    /// 相対 href を `base`(デコード済みの正規形のコンテナ内ファイルパス)を
    /// 基準に解決する。パーセントデコードするのは href だけ。コンテナルートより
    /// 上への移動はルートで止め、正規形のコンテナ内パスを返す。絶対 URL
    /// (http: など)では nil を返す。
    ///
    /// Resolves a relative href against `base` (an already-decoded canonical
    /// file path inside the container). Only the href is percent-decoded.
    /// Returns the canonical container-internal path, clamping traversal above
    /// the container root. Returns nil for absolute URLs (http:, etc.).
    public static func resolve(base: String, href: String) -> String? {
        // フラグメント・クエリを除去
        var reference = href
        if let hash = reference.firstIndex(of: "#") {
            reference = String(reference[..<hash])
        }
        if let query = reference.firstIndex(of: "?") {
            reference = String(reference[..<query])
        }
        guard !reference.isEmpty else { return sanitize(base) }
        // スキームのコロンは最初のセグメントにだけ現れる。後続セグメントの
        // コロンまで弾くと、正当なファイル名を外部 URL と誤認する
        let firstSegment = reference.prefix { $0 != "/" }
        if firstSegment.contains(":") { return nil }
        let decoded = reference.removingPercentEncoding ?? reference

        let joined: String
        if decoded.hasPrefix("/") {
            // ルート相対(仕様外だが実在する)はコンテナルートからの絶対とみなす
            joined = String(decoded.dropFirst())
        } else {
            let baseDir = directory(of: sanitize(base))
            joined = baseDir.isEmpty ? decoded : baseDir + "/" + decoded
        }
        return collapse(joined)
    }

    /// パスを正規化する(パーセントデコードと `../` の畳み込み)。
    /// 親への移動がコンテナルートを超える場合は、ルートで止める。
    ///
    /// Normalizes a path (percent-decode plus `../` collapse), clamping excess
    /// parent segments at the container root.
    public static func normalize(_ path: String) -> String {
        let decoded = path.removingPercentEncoding ?? path
        return collapse(decoded) ?? ""
    }

    /// デコード済みのパスを正規化する(畳み込みのみ)。コンテナ内パスの正規形は
    /// すでにデコード済みなので、これを使って二重デコードを避ける。
    /// 二重デコードすると、名前に `%` を含むファイルを正しく扱えなくなる。
    ///
    /// Normalizes an already-decoded path (collapse only). A container-internal
    /// path is canonical in its already-decoded form, so use this to avoid a
    /// double decode, which would corrupt files whose names contain a `%`.
    public static func sanitize(_ path: String) -> String {
        collapse(path) ?? ""
    }

    /// コンテナの読み取り・列挙でそのまま使えるパスか。正規化で別名に
    /// 畳まれる成分や、ログ・ファイルシステムへ危険な制御文字を拒否する。
    /// Washi-gc0: 拒否するのは一般カテゴリ Cc だけ。`CharacterSet.controlCharacters`
    /// は Cf(ZWNJ・ZWJ・ソフトハイフン等)も含み、ペルシア語・インド系文字・絵文字の
    /// 正当なファイル名まで読めなくなる。
    static func isSafeContainerPath(_ path: String) -> Bool {
        let utf8 = path.utf8
        guard !utf8.isEmpty, utf8.first != UInt8(ascii: "/") else { return false }
        var segmentLength = 0
        var dotCount = 0
        var sawC2 = false
        for byte in utf8 {
            if byte < 0x20 || byte == 0x7F { return false }
            if sawC2 {
                if byte >= 0x80 && byte <= 0x9F { return false }
                sawC2 = false
            } else if byte == 0xC2 {
                sawC2 = true
            }
            if byte == UInt8(ascii: "/") {
                if segmentLength == 0 || (dotCount == segmentLength && segmentLength <= 2) {
                    return false
                }
                segmentLength = 0
                dotCount = 0
            } else {
                segmentLength += 1
                if byte == UInt8(ascii: ".") { dotCount += 1 }
            }
        }
        return segmentLength > 0 && !(dotCount == segmentLength && segmentLength <= 2)
    }

    /// Unicode の一般カテゴリ Cc(C0・DEL・C1)の制御文字か。
    static func isControlCharacter(_ scalar: Unicode.Scalar) -> Bool {
        let v = scalar.value
        return v <= 0x1F || (v >= 0x7F && v <= 0x9F)
    }

    static func directory(of path: String) -> String {
        guard let slash = path.lastIndex(of: "/") else { return "" }
        return String(path[..<slash])
    }

    /// "a/./b/../c" → "a/c"。
    private static func collapse(_ path: String) -> String? {
        // 通常の正規パスは先頭・末尾の "/"、空成分、"." / ".." を含まないため
        // 分割と結合を行わずそのまま返す。
        if isAlreadyCollapsed(path) { return path }
        var stack: [Substring] = []
        for component in path.split(separator: "/") {
            switch component {
            case ".":
                continue
            case "..":
                // cooViewer-oxr.18: WHATWG URL の dot-segment 解決と同様に、
                // ルートより上への .. は捨ててルートに留める。
                if !stack.isEmpty { stack.removeLast() }
            default:
                stack.append(component)
            }
        }
        return stack.joined(separator: "/")
    }

    private static func isAlreadyCollapsed(_ path: String) -> Bool {
        let utf8 = path.utf8
        guard !utf8.isEmpty else { return true }
        var segmentLength = 0
        var dotCount = 0
        for byte in utf8 {
            if byte == UInt8(ascii: "/") {
                if segmentLength == 0 || (dotCount == segmentLength && segmentLength <= 2) {
                    return false
                }
                segmentLength = 0
                dotCount = 0
            } else {
                segmentLength += 1
                if byte == UInt8(ascii: ".") { dotCount += 1 }
            }
        }
        return segmentLength > 0 && !(dotCount == segmentLength && segmentLength <= 2)
    }
}
