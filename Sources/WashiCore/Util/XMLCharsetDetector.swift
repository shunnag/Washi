import CoreFoundation
import Foundation

// cooViewer-oxr.12/90: XML 宣言と HTML meta の判定を解析層と表示層で共有し、
// 日本語の旧来 EPUB では Shift_JIS 系を CP932 として復号する。
package enum XMLCharsetDetector {
    private static let scanByteCount = 1024
    // 呼び出しごとの正規表現コンパイルを避ける(WashiXML・スキームハンドラの全文書で通る)。
    private static let xmlEncodingRegex = try! NSRegularExpression(
        pattern: #"(?is)<\?xml\b[^?]*?\bencoding\s*=\s*[\"']\s*([A-Za-z0-9._:-]+)\s*[\"']"#)
    private static let metaTagRegex = try! NSRegularExpression(
        pattern: #"(?is)<meta\b[^>]*>"#)
    private static let httpEquivCharsetRegex = try! NSRegularExpression(
        pattern: #"(?i)\bcharset\s*=\s*[\"']?\s*([A-Za-z0-9._:-]+)"#)
    private static let charsetAttributeRegex = try! NSRegularExpression(
        pattern: #"(?is)(?:^|\s)charset\s*=\s*(?:\"([^\"]*)\"|'([^']*)'|([^\s\"'=<>`]+))"#)
    private static let httpEquivAttributeRegex = try! NSRegularExpression(
        pattern: #"(?is)(?:^|\s)http-equiv\s*=\s*(?:\"([^\"]*)\"|'([^']*)'|([^\s\"'=<>`]+))"#)
    private static let contentAttributeRegex = try! NSRegularExpression(
        pattern: #"(?is)(?:^|\s)content\s*=\s*(?:\"([^\"]*)\"|'([^']*)'|([^\s\"'=<>`]+))"#)

    /// cooViewer-oxr.12: XML 宣言、meta charset、http-equiv の順に宣言名を探す。
    package static func declaredCharsetName(
        in data: Data,
        includesHTMLMeta: Bool = true
    ) -> String? {
        guard let source = String(
            data: data.prefix(scanByteCount), encoding: .isoLatin1)
        else { return nil }

        if let charset = firstCapture(xmlEncodingRegex, in: source) {
            return charset
        }
        guard includesHTMLMeta else { return nil }

        let range = NSRange(source.startIndex..<source.endIndex, in: source)
        let matches = metaTagRegex.matches(in: source, range: range)
        guard !matches.isEmpty else { return nil }
        let tags = matches.compactMap { match in
            Range(match.range, in: source).map { String(source[$0]) }
        }

        // cooViewer-oxr.12: 直接 charset は http-equiv より優先する。
        for tag in tags {
            if let charset = attribute(charsetAttributeRegex, in: tag),
               isValidCharsetName(charset)
            {
                return charset
            }
        }
        for tag in tags {
            guard attribute(httpEquivAttributeRegex, in: tag)?
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .caseInsensitiveCompare("Content-Type") == .orderedSame,
                let content = attribute(contentAttributeRegex, in: tag),
                let charset = firstCapture(httpEquivCharsetRegex, in: content)
            else { continue }
            return charset
        }
        return nil
    }

    /// cooViewer-oxr.12/90: 宣言名を Foundation の復号用 encoding へ写す。
    package static func declaredEncoding(in data: Data) -> String.Encoding? {
        guard let name = declaredCharsetName(in: data) else { return nil }
        return encoding(forCharsetName: name)
    }

    /// cooViewer-oxr.90: JIS X 0208 の厳密な shiftJIS ではなく、
    /// NEC/IBM 拡張文字を含む CP932 対応の DOS Japanese を選ぶ。
    package static func encoding(forCharsetName name: String) -> String.Encoding? {
        let normalized = name.trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        switch normalized {
        case "shift_jis", "shift-jis", "sjis", "ms_kanji", "ms-kanji",
             "csshiftjis", "windows-31j", "ms932", "cp932":
            let value = CFStringConvertEncodingToNSStringEncoding(
                CFStringEncoding(CFStringEncodings.dosJapanese.rawValue))
            return String.Encoding(rawValue: value)
        case "euc-jp", "euc_jp", "eucjp":
            return .japaneseEUC
        default:
            let value = CFStringConvertIANACharSetNameToEncoding(name as CFString)
            guard value != kCFStringEncodingInvalidId else { return nil }
            return String.Encoding(rawValue:
                CFStringConvertEncodingToNSStringEncoding(value))
        }
    }

    private static func firstCapture(_ expression: NSRegularExpression,
                                     in source: String) -> String? {
        guard let match = expression.firstMatch(
                in: source,
                range: NSRange(source.startIndex..<source.endIndex, in: source)),
              match.numberOfRanges > 1,
              let range = Range(match.range(at: 1), in: source)
        else { return nil }
        return String(source[range])
    }

    private static func attribute(_ expression: NSRegularExpression,
                                  in tag: String) -> String? {
        guard let match = expression.firstMatch(
                in: tag,
                range: NSRange(tag.startIndex..<tag.endIndex, in: tag))
        else { return nil }
        for index in 1..<match.numberOfRanges
        where match.range(at: index).location != NSNotFound {
            guard let range = Range(match.range(at: index), in: tag) else { continue }
            return String(tag[range])
        }
        return nil
    }

    private static func isValidCharsetName(_ name: String) -> Bool {
        !name.isEmpty && name.utf8.allSatisfy { byte in
            (0x41...0x5A).contains(byte) || (0x61...0x7A).contains(byte)
                || (0x30...0x39).contains(byte)
                || byte == 0x2E || byte == 0x5F || byte == 0x3A || byte == 0x2D
        }
    }
}
