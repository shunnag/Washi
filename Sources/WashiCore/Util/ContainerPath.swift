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
        // URI 構文の区切りは、後続する文字の書記素境界に依存しない。
        let reference = href.unicodeScalars.prefix { $0 != "#" && $0 != "?" }
        guard !reference.isEmpty else { return sanitize(base) }
        guard !reference.prefix(while: { $0 != "/" }).contains(":") else { return nil }
        let text = String(reference)
        let decoded = text.removingPercentEncoding ?? text

        let joined: String
        if decoded.utf8.first == UInt8(ascii: "/") {
            joined = String(decoded.unicodeScalars.dropFirst())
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
        guard let slash = path.utf8.lastIndex(of: UInt8(ascii: "/")) else { return "" }
        return String(decoding: path.utf8[..<slash], as: UTF8.self)
    }

    /// "a/./b/../c" → "a/c"。
    private static func collapse(_ path: String) -> String? {
        // 通常の正規パスは先頭・末尾の "/"、空成分、"." / ".." を含まないため
        // 分割と結合を行わずそのまま返す。
        if isAlreadyCollapsed(path) { return path }
        let slash = UInt8(ascii: "/")
        let dot = UInt8(ascii: ".")
        var stack: [String.UTF8View.SubSequence] = []
        for component in path.utf8.split(separator: slash) {
            if component.count <= 2, component.allSatisfy({ $0 == dot }) {
                if component.count == 2, !stack.isEmpty { stack.removeLast() }
            } else {
                stack.append(component)
            }
        }
        return String(decoding: Array(stack.joined(separator: [slash])), as: UTF8.self)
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
