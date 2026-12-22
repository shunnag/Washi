import Foundation
import XCTest
@testable import WashiCore

/// XMLElement のテキスト抽出(目次の文字列・画像ページの判定)。
final class XMLElementTextTests: XCTestCase {
    private func root(_ xml: String) throws -> XMLElement {
        try XCTUnwrap(try WashiXML.document(from: Data(xml.utf8)).rootElement())
    }

    /// Washi-6ui: 見えない本文の規則。DOM を作る前の走査と DOM の判定は、同じ要素を
    /// 見えないものとして扱う。
    func testHiddenContentRuleIsSharedByTheScanAndTheDOM() throws {
        let svg = "xmlns=\"http://www.w3.org/2000/svg\""
        for (body, isVisible) in [
            ("<p>本文</p>", true),
            ("<script>s</script><STYLE>t</STYLE>", false),
            ("<title>題</title>", true),
            ("<desc>説明</desc>", true),
            ("<svg \(svg)><title>題</title><g><DESC>説明</DESC></g></svg>", false),
            ("<svg \(svg)><text>図</text></svg>", true),
            ("<p hidden=\"\">本文</p>", false),
            ("<div hidden=\"hidden\"><p><span>本文</span></p></div>", false),
            ("<p style=\"display:none\">本文</p>", false),
            ("<p style=\"color:red; DISPLAY : NONE !important ;margin:0\">本文</p>", false),
            ("<div style=\"display:none\"><p style=\"display:block\">本文</p></div>", false),
            ("<p style=\"display:none-such\">本文</p>", true),
            ("<p style=\"--display:none\">本文</p>", true),
            ("<p style=\"\">本文</p>", true),
        ] {
            let xml = "<html><body>\(body)</body></html>"
            let content = try XCTUnwrap(try root(xml).firstDescendant(localName: "body"))
            XCTAssertEqual(content.hasVisibleText, isVisible, body)
            XCTAssertEqual(try WashiXML.rejectsSingleImageDocument(Data(xml.utf8)), isVisible, body)
        }
    }

    /// Washi-6ui: 空白の判定は、以前の「全文をつなぎ、空白で区切って残りを見る」式と
    /// 同じ答えになる。空白かどうかが食い違いやすい文字を 1 つずつ確かめる。
    func testVisibleTextTreatsWhitespaceAsTheJoinedTextDid() throws {
        func joinedText(_ element: XMLElement) -> String {
            (element.children ?? []).map { node in
                if let child = node as? XMLElement { return joinedText(child) }
                return node.kind == .text ? (node.stringValue ?? "") : ""
            }.joined()
        }
        let scalars: [UInt32] = [
            0x09, 0x0A, 0x0D, 0x20, 0x85, 0xA0, 0xAD, 0x0301, 0x1680, 0x180E, 0x2000, 0x200A,
            0x200B, 0x200D, 0x2028, 0x2029, 0x202F, 0x205F, 0x2060, 0x3000, 0x3042, 0xFEFF,
            0x1F600,
        ]
        for scalar in scalars {
            let reference = "&#x\(String(scalar, radix: 16));"
            for body in [reference, " \(reference)", "\r\n\(reference)", " <b> </b>\(reference)<i/>",
                         "<b>\(reference)</b>", "<!--本文--> <b/>\(reference)"] {
                let element = try root("<body>\(body)</body>")
                let words = joinedText(element).components(separatedBy: .whitespacesAndNewlines)
                XCTAssertEqual(element.hasVisibleText, words.contains { !$0.isEmpty }, body)
            }
        }
        XCTAssertFalse(try root("<body/>").hasVisibleText)
        XCTAssertFalse(try root("<body> <p> </p> </body>").hasVisibleText)
        XCTAssertTrue(try root("<body> <p> </p> <p><![CDATA[a]]></p></body>").hasVisibleText)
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
