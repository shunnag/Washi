import Foundation
import XCTest
@testable import WashiCore

/// XMLElement のテキスト抽出(目次の文字列・画像ページの判定)。
final class XMLElementTextTests: XCTestCase {
    private func root(_ xml: String) throws -> XMLElement {
        try XCTUnwrap(try WashiXML.document(from: Data(xml.utf8)).rootElement())
    }

    /// Washi-6ui: 目次の文字列は本文抽出と同じ規則で読まない要素を除く。
    /// svg・math だけの要素名は、名前空間または祖先の要素名でその中と分かるときだけ除く。
    func testReadableTextSkipsTheSameElementsAsTheBodyText() throws {
        let svg = "xmlns=\"http://www.w3.org/2000/svg\""
        let math = "xmlns=\"http://www.w3.org/1998/Math/MathML\""
        for (body, expected) in [
            ("<ruby>漢<rp>(</rp><rt>かん</rt><rp>)</rp></ruby>字", "漢字"),
            ("a<script>s</script><STYLE>t</STYLE>b", "ab"),
            ("a<title>題</title><desc>説明</desc><annotation>注</annotation>", "a題説明注"),
            ("a<svg \(svg)><title>題</title><g><desc>説明</desc><text>図</text></g></svg>", "a図"),
            ("a<svg><title>題</title><text>図</text></svg>", "a図"),
            ("a<s:title xmlns:s=\"http://www.w3.org/2000/svg\">題</s:title>b", "ab"),
            ("a<math \(math)><mi>x</mi><annotation>注</annotation>"
                + "<annotation-xml><mi>y</mi></annotation-xml></math>", "ax"),
            ("a<math><annotation>注</annotation><title>題</title></math>", "a題"),
        ] {
            let label = try root("<span>\(body)</span>")
            XCTAssertEqual(label.readableText, expected, body)
        }
    }
}
