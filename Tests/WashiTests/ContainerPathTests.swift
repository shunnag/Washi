import XCTest
@testable import Washi
@testable import WashiCore

/// コンテナ内パス解決の検証
final class ContainerPathTests: XCTestCase {
    func testResolveDoesNotDecodeCanonicalBaseAgain() {
        let base = "OEBPS/literal%20folder/ch%2F1.xhtml"
        XCTAssertEqual(ContainerPath.resolve(base: base, href: "#section"), base)
        XCTAssertEqual(ContainerPath.resolve(base: base, href: "?view=1"), base)
        XCTAssertEqual(ContainerPath.resolve(base: base, href: "image%2520.png"),
                       "OEBPS/literal%20folder/image%20.png")
    }

    func testPublicationResolvesResourcesUnderLiteralPercentDirectory() throws {
        var entries = EPUBFixtures.singleSpineEntries(bodyHTML: "<p>Percent folder text.</p>")
        for index in entries.indices {
            if entries[index].name == "META-INF/container.xml" {
                entries[index].data = Data(String(decoding: entries[index].data, as: UTF8.self)
                    .replacingOccurrences(of: "OEBPS/package.opf", with:
                        "OEBPS/literal%2520folder/package.opf").utf8)
            } else if entries[index].name.hasPrefix("OEBPS/") {
                entries[index].name = entries[index].name.replacingOccurrences(
                    of: "OEBPS/", with: "OEBPS/literal%20folder/")
            }
        }
        let publication = try EPUBFixtures.publication(entries, name: "percent-folder")
        XCTAssertEqual(try publication.extractText(forSpineIndex: 0), "Percent folder text.")
    }

    func testStructuralSeparatorsPreserveUnicodeFilenames() {
        let title = "\u{3099}草稿.xhtml"
        let path = "Text/" + title
        XCTAssertEqual(ContainerPath.directory(of: path), "Text")
        XCTAssertEqual(ContainerPath.normalize("Text//" + title), path)
        XCTAssertEqual(ContainerPath.resolve(base: path, href: "index.xhtml"), "Text/index.xhtml")
        XCTAssertEqual(ContainerPath.resolve(base: "content.opf", href: "/" + title), title)
    }

    func testResolveRelativeHref() {
        XCTAssertEqual(
            ContainerPath.resolve(base: "OEBPS/package.opf", href: "text/ch1.xhtml"),
            "OEBPS/text/ch1.xhtml")
        XCTAssertEqual(
            ContainerPath.resolve(base: "OEBPS/text/ch1.xhtml", href: "../images/a.png"),
            "OEBPS/images/a.png")
        XCTAssertEqual(
            ContainerPath.resolve(base: "package.opf", href: "ch1.xhtml"),
            "ch1.xhtml")
    }

    func testResolveStripsFragmentAndQuery() {
        XCTAssertEqual(
            ContainerPath.resolve(base: "OEBPS/nav.xhtml", href: "ch1.xhtml#sec2"),
            "OEBPS/ch1.xhtml")
        XCTAssertEqual(
            ContainerPath.resolve(base: "OEBPS/nav.xhtml", href: "ch1.xhtml?x=1"),
            "OEBPS/ch1.xhtml")
        // フラグメントのみは基準文書自身を指す
        XCTAssertEqual(
            ContainerPath.resolve(base: "OEBPS/nav.xhtml", href: "#toc"),
            "OEBPS/nav.xhtml")
    }

    /// cooViewer-oxr.18: root より上の .. は WHATWG URL と同じく
    /// container root へ clamp し、外部 URL だけを拒否する。
    func testResolveClampsAboveRootAndRejectsAbsoluteURL() {
        XCTAssertEqual(
            ContainerPath.resolve(base: "a.opf", href: "../outside.xhtml"),
            "outside.xhtml")
        XCTAssertEqual(
            ContainerPath.resolve(base: "OEBPS/a.opf", href: "../../outside.xhtml"),
            "outside.xhtml")
        XCTAssertNil(ContainerPath.resolve(base: "OEBPS/a.opf",
                                           href: "http://example.com/x"))
    }

    /// 後続セグメントのコロンはファイル名として許し、先頭セグメントの
    /// URL スキームだけを外部参照として拒否する
    func testColonOnlyIndicatesSchemeInFirstSegment() {
        XCTAssertEqual(
            ContainerPath.resolve(base: "OEBPS/package.opf",
                                  href: "images/12:34.png"),
            "OEBPS/images/12:34.png")
        XCTAssertNil(ContainerPath.resolve(base: "OEBPS/package.opf",
                                           href: "http://example.com/x"))
    }

    func testPercentDecoding() {
        XCTAssertEqual(
            ContainerPath.resolve(base: "OEBPS/package.opf", href: "%E7%9B%AE%E6%AC%A1.xhtml"),
            "OEBPS/目次.xhtml")
    }

    func testDotSegmentAndRootRelative() {
        XCTAssertEqual(
            ContainerPath.resolve(base: "OEBPS/package.opf", href: "./ch1.xhtml"),
            "OEBPS/ch1.xhtml")
        // 仕様外のルート相対はコンテナルート基準で解決する(寛容)
        XCTAssertEqual(
            ContainerPath.resolve(base: "OEBPS/package.opf", href: "/images/a.png"),
            "images/a.png")
    }

    func testSafeContainerPathRejectsAliasesAndControlCharacters() {
        for path in ["mimetype", "OEBPS/日本語/章.xhtml", "images/12:34.png"] {
            XCTAssertTrue(ContainerPath.isSafeContainerPath(path), path)
        }
        for path in [
            "", "/absolute.txt", "../escape.txt", "a/../escape.txt", "./dot.txt",
            "a/./dot.txt", "a//slash.txt", "a/", "nul\u{0}name", "line\nbreak.txt",
            "del\u{7F}name", "c1\u{85}name", "bell\u{7}.txt",
        ] {
            XCTAssertFalse(ContainerPath.isSafeContainerPath(path), path)
        }
    }

    /// Washi-gc0: 書式文字(Cf)は正当なファイル名に現れるので拒否しない。
    func testSafeContainerPathAcceptsFormatCharacters() {
        for path in [
            "OEBPS/\u{0645}\u{06CC}\u{200C}\u{062E}\u{0648}\u{0627}\u{0647}\u{0645}.xhtml",
            "img/\u{1F469}\u{200D}\u{1F4BB}.png", "text/soft\u{AD}hyphen.xhtml",
            "\u{FEFF}bom.css", "text/\u{200B}zwsp.xhtml",
        ] {
            XCTAssertTrue(ContainerPath.isSafeContainerPath(path), path)
        }
    }
}
