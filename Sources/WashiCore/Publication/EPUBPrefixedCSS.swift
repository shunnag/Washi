import Foundation

/// cooViewer-oxr.46 C42: WebKit に別名の無い `-epub-` 接頭辞 CSS を、配信時に
/// 標準プロパティで補う。
///
/// cooViewer-oxr.46 C42: Supplements `-epub-` prefixed CSS that WebKit does not
/// recognize as aliases with standard properties when serving it.
///
/// WebKit は `-epub-writing-mode` などの多くを標準プロパティの別名として解釈
/// するが、次の 6 つは解釈しない(macOS 26 / WebKit で実測)。とくに
/// `-epub-text-combine-horizontal: all` は日本語縦書きの縦中横そのもので、
/// 電書協テンプレート系の本で広く使われている。
///
/// WebKit interprets many properties, such as `-epub-writing-mode`, as aliases
/// of standard properties, but not the following six (verified by measurement
/// on macOS 26 / WebKit). In particular, `-epub-text-combine-horizontal: all`
/// is the tate-chu-yoko used in Japanese vertical writing and is widespread
/// in books based on EBPAJ templates.
///
/// 元の宣言は残したまま標準プロパティの宣言を後ろへ足すだけなので、WebKit が
/// 将来 `-epub-` を解釈するようになっても結果は変わらない(同じ値になる)。
///
/// The original declarations stay in place; only standard-property
/// declarations are appended. If WebKit gains support for `-epub-` in the
/// future, the result will remain the same because the values are identical.
public enum EPUBPrefixedCSS {
    // Washi-1mg: Range/抽出本文キャッシュと同じ 32 MiB を入力予算にする。
    // 通常の CSS には十分な余裕を取り、巨大な宣言での文字列・配列の多重複製を防ぐ。
    static let stylesheetByteLimit = 32 * 1024 * 1024

    /// 補う対象(`-epub-` 名 → 標準名)。WebKit が解釈するものは入れない。
    static let unsupported: [(prefixed: String, standard: String)] = [
        ("-epub-text-combine-horizontal", "text-combine-upright"),
        ("-epub-line-break", "line-break"),
        ("-epub-text-align-last", "text-align-last"),
        ("-epub-text-emphasis-position", "text-emphasis-position"),
        ("-epub-text-underline-position", "text-underline-position"),
        ("-epub-ruby-position", "ruby-position"),
    ]
    private static let unsupportedMap: [String: String] =
        Dictionary(uniqueKeysWithValues: unsupported.map { ($0.prefixed, $0.standard) })

    /// スタイルシート本文に標準プロパティの宣言を補う。
    /// コメント・文字列・関数・カスタムプロパティの中身はそのまま保つ。
    ///
    /// Supplements a stylesheet with standard-property declarations.
    /// Preserves the contents of comments, strings, functions, and custom properties.
    public static func polyfilled(_ css: String) -> String {
        let input = Array(css.utf8)
        let properties = unsupportedMap
        var output: [UInt8] = []
        var unchangedStart = 0
        var index = 0
        var startsStatement = true
        var groups: [UInt8] = []

        while index < input.count {
            let next = skippingTrivia(input, from: index)
            if next != index { index = next; continue }
            let byte = input[index]
            if byte == 0x22 || byte == 0x27 {
                index = skippingString(input, from: index)
                startsStatement = false
                continue
            }
            if byte == 0x5c { // エスケープされた区切り文字は CSS の構造ではない。
                index += min(2, input.count - index)
                startsStatement = false
                continue
            }
            // 対象 6 プロパティとカスタムプロパティ(--)はいずれも '-' で始まる。
            if groups.isEmpty, startsStatement, byte == 0x2d {
                var nameEnd = index
                while nameEnd < input.count, isNameByte(input[nameEnd]) { nameEnd += 1 }
                let name = String(decoding: input[index..<nameEnd], as: UTF8.self).lowercased()
                let colon = skippingTrivia(input, from: nameEnd)
                if colon < input.count, input[colon] == 0x3a,
                   properties[name] != nil || name.hasPrefix("--") {
                    let custom = name.hasPrefix("--")
                    let end = endOfValue(input, from: colon + 1, custom: custom)
                    // 最上位の波括弧は入れ子規則の始まりで、対象 6 プロパティの
                    // 値ではない。そうしたセレクタには手を付けない。
                    if custom || end == input.count || input[end] != 0x7b {
                        if let standard = properties[name] {
                            let value = String(decoding: input[(colon + 1)..<end], as: UTF8.self)
                                .trimmingCharacters(in: .whitespacesAndNewlines)
                            if !value.isEmpty {
                                output.append(contentsOf: input[unchangedStart..<end])
                                output.append(contentsOf: "; \(standard): \(value)".utf8)
                                unchangedStart = end
                            }
                        }
                        index = end
                        startsStatement = false
                        continue
                    }
                }
            }
            switch byte {
            case 0x28: groups.append(0x29) // (
            case 0x5b: groups.append(0x5d) // [
            case 0x29, 0x5d:
                if groups.last == byte { groups.removeLast() }
            default: break
            }
            startsStatement = groups.isEmpty && (byte == 0x7b || byte == 0x7d || byte == 0x3b)
            index += 1
        }
        guard unchangedStart != 0 else { return css }
        output.append(contentsOf: input[unchangedStart...])
        return String(decoding: output, as: UTF8.self)
    }

    /// テキスト種別が CSS のときだけ通す入口。
    /// 入力が 32 MiB (32 × 1024 × 1024 バイト)を超える場合は、補完せずそのまま返す。
    ///
    /// An entry point to use only when the text type is CSS.
    /// Inputs larger than 32 MiB (32 × 1024 × 1024 bytes) are returned unchanged without polyfilling.
    public static func polyfilledStylesheet(_ data: Data) -> Data {
        guard data.count <= stylesheetByteLimit,
              containsASCIIEpubPrefix(data),
              let text = String(data: data, encoding: .utf8) else { return data }
        let converted = polyfilled(text)
        return converted == text ? data : Data(converted.utf8)
    }

    /// UTF-8 バイト列から ASCII 大文字小文字無視で "-epub-" を直接探す(無い CSS は String 化しない)。
    private static func containsASCIIEpubPrefix(_ data: Data) -> Bool {
        data.withUnsafeBytes { raw in
            let bytes = raw.bindMemory(to: UInt8.self)
            guard bytes.count >= 6 else { return false }
            let limit = bytes.count - 6
            var i = 0
            while i <= limit {
                if bytes[i] == 0x2d,
                   (bytes[i + 1] | 0x20) == 0x65, // e
                   (bytes[i + 2] | 0x20) == 0x70, // p
                   (bytes[i + 3] | 0x20) == 0x75, // u
                   (bytes[i + 4] | 0x20) == 0x62, // b
                   bytes[i + 5] == 0x2d {
                    return true
                }
                i += 1
            }
            return false
        }
    }

    private static func skippingTrivia(_ input: [UInt8], from start: Int) -> Int {
        var index = start
        while index < input.count {
            switch input[index] {
            case 0x09, 0x0a, 0x0c, 0x0d, 0x20:
                index += 1
            case 0x2f where index + 1 < input.count && input[index + 1] == 0x2a:
                index += 2
                while index + 1 < input.count,
                      !(input[index] == 0x2a && input[index + 1] == 0x2f) { index += 1 }
                index = min(input.count, index + 2)
            default:
                return index
            }
        }
        return index
    }

    private static func skippingString(_ input: [UInt8], from start: Int) -> Int {
        let quote = input[start]
        var index = start + 1
        while index < input.count {
            let byte = input[index]
            index += 1
            if byte == quote { break }
            if byte == 0x5c, index < input.count { index += 1 }
        }
        return index
    }

    private static func endOfValue(_ input: [UInt8], from start: Int, custom: Bool) -> Int {
        var index = start
        var groups: [UInt8] = []
        while index < input.count {
            let next = skippingTrivia(input, from: index)
            if next != index { index = next; continue }
            let byte = input[index]
            if byte == 0x22 || byte == 0x27 {
                index = skippingString(input, from: index)
                continue
            }
            if byte == 0x5c {
                index += min(2, input.count - index)
                continue
            }
            if groups.isEmpty && (byte == 0x3b || byte == 0x7d || (!custom && byte == 0x7b)) {
                return index
            }
            switch byte {
            case 0x28: groups.append(0x29)
            case 0x5b: groups.append(0x5d)
            case 0x7b: groups.append(0x7d)
            case 0x29, 0x5d, 0x7d:
                if groups.last == byte { groups.removeLast() }
            default: break
            }
            index += 1
        }
        return index
    }

    private static func isNameByte(_ byte: UInt8) -> Bool {
        (0x41...0x5a).contains(byte) || (0x61...0x7a).contains(byte)
            || (0x30...0x39).contains(byte) || byte == 0x2d || byte == 0x5f || byte >= 0x80
    }
}
