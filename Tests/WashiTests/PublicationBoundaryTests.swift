import XCTest
@testable import WashiCore

final class PublicationBoundaryTests: XCTestCase {
    func testPrologOpenerRequiresSeparateTerminator() {
        // 引用が閉じていない見かけ上の宣言はコメント・処理命令の一部。
        // 後続の不完全な実体宣言をガードが拒否したことまで確認する。
        for (opener, end) in [("<!-->", "-->"), ("<!--->", "-->"), ("<?>", "?>")] {
            let xml = "\(opener)<!DOCTYPE '\(end)<!DOCTYPE r [<!ENTITY missingValue>]><r/>"
            XCTAssertThrowsError(try WashiXML.document(from: Data(xml.utf8)), opener) {
                XCTAssertEqual($0 as? EPUBError, .malformed("内部 DTD に危険な実体宣言がある"), opener)
            }
        }
    }

    func testPathSegmentsAfterSlashWithCombiningOrFormatScalar() {
        for scalar in ["\u{0301}", "\u{200D}", "\u{FE0F}"] {
            let leaf = scalar + "x"
            XCTAssertTrue(ContainerPath.isSafeContainerPath("dir/" + leaf))
            for prefix in ["./", "../", "a//", "a/../"] {
                XCTAssertFalse(ContainerPath.isSafeContainerPath(prefix + leaf), (prefix + leaf).debugDescription)
            }
        }
    }

    func testZeroWidthSpaceSurvivesExtractionAndSearch() throws {
        let book = try EPUBFixtures.singleSpine(bodyHTML: "<p>&#x200B;東京&#x200B;都&#x200B;</p>")
        let needle = "東京\u{200B}都"
        XCTAssertEqual(try book.extractText(forSpineIndex: 0), "\u{200B}" + needle + "\u{200B}")
        XCTAssertEqual(book.search(needle).first?.utf16Range, 1..<5)
        XCTAssertTrue(book.search("東京 都").isEmpty)
    }
}
