import XCTest
@testable import WashiCore

/// cooViewer-oxr.36: 省略されたページ進行方向の優先順位を検証する。
final class EffectiveReadingDirectionTests: XCTestCase {
    func testDeclaredDirectionHasHighestPriority() throws {
        let publication = try makePublication(
            spineDirection: "rtl",
            metadataExtra: #"<meta name="primary-writing-mode" content="horizontal-lr"/>"#,
            chapterHead: "<style>html { writing-mode: vertical-rl }</style>",
            language: "he")

        XCTAssertEqual(publication.readingDirection, .rtl)
        XCTAssertEqual(publication.effectiveReadingDirection, .rtl)
        XCTAssertEqual(publication.effectiveReadingDirectionSource, .declared)
    }

    func testPrimaryWritingModeMetaDeterminesDirection() throws {
        let rightToLeft = try makePublication(
            metadataExtra: #"<meta name="primary-writing-mode" content="vertical-rl"/>"#)
        XCTAssertEqual(rightToLeft.effectiveReadingDirection, .rtl)
        XCTAssertEqual(
            rightToLeft.effectiveReadingDirectionSource,
            .primaryWritingModeMeta)

        let leftToRight = try makePublication(
            metadataExtra: #"<meta name="primary-writing-mode" content="horizontal-lr"/>"#,
            language: "he")
        XCTAssertEqual(leftToRight.effectiveReadingDirection, .ltr)
        XCTAssertEqual(
            leftToRight.effectiveReadingDirectionSource,
            .primaryWritingModeMeta)
    }

    func testInlineStyleVerticalWritingSelectsRTL() throws {
        let publication = try makePublication(
            chapterHead: "<style>html {-epub-writing-mode: vertical-rl}</style>")

        XCTAssertEqual(publication.effectiveReadingDirection, .rtl)
        XCTAssertEqual(publication.effectiveReadingDirectionSource, .verticalWritingCSS)
    }

    func testLinkedStylesheetVerticalWritingSelectsRTL() throws {
        let publication = try makePublication(
            chapterHead: #"<link rel="stylesheet" href="../style.css"/>"#,
            stylesheet: "body { writing-mode: vertical-rl }")

        XCTAssertEqual(publication.effectiveReadingDirection, .rtl)
        XCTAssertEqual(publication.effectiveReadingDirectionSource, .verticalWritingCSS)
    }

    func testRootStyleAttributeVerticalWritingSelectsRTL() throws {
        let publication = try makePublication(
            htmlAttributes: #"style="-webkit-writing-mode: tb-rl""#)

        XCTAssertEqual(publication.effectiveReadingDirection, .rtl)
        XCTAssertEqual(publication.effectiveReadingDirectionSource, .verticalWritingCSS)
    }

    func testRTLLanguageSelectsRTL() throws {
        let publication = try makePublication(language: "he-IL")

        XCTAssertEqual(publication.effectiveReadingDirection, .rtl)
        XCTAssertEqual(publication.effectiveReadingDirectionSource, .rtlLanguage)
    }

    func testMissingDirectionSignalsFallBackToLTR() throws {
        let publication = try makePublication(language: nil)

        XCTAssertEqual(publication.readingDirection, .byDefault)
        XCTAssertEqual(publication.effectiveReadingDirection, .ltr)
        XCTAssertEqual(publication.effectiveReadingDirectionSource, .fallback)
    }

    /// Washi-6ui: 冒頭の章が同じスタイルシートを使うとき、縦書きの宣言が無いものは
    /// 1 度しか読まない。まだ見ていないものは後の章でも調べる。
    func testSharedStylesheetIsReadOnce() throws {
        let horizontal = "body { writing-mode: horizontal-tb }"
        let shared = "<link rel=\"stylesheet\" href=\"../a.css\"/>"
        let (book, reader) = try makeChapters(
            heads: [shared, shared + shared, "<link rel=\"stylesheet\" href=\"../b/../a.css\"/>"],
            stylesheets: ["a.css": horizontal])
        XCTAssertEqual(book.effectiveReadingDirectionSource, .fallback)
        XCTAssertEqual(reader.readCount(for: "OEBPS/a.css"), 1)

        let (vertical, verticalReader) = try makeChapters(
            heads: [shared, shared + "<link rel=\"stylesheet\" href=\"../b.css\"/>"],
            stylesheets: ["a.css": horizontal, "b.css": "html { writing-mode: vertical-rl }"])
        XCTAssertEqual(vertical.effectiveReadingDirection, .rtl)
        XCTAssertEqual(vertical.effectiveReadingDirectionSource, .verticalWritingCSS)
        XCTAssertEqual(verticalReader.readCount(for: "OEBPS/a.css"), 1)
        XCTAssertEqual(verticalReader.readCount(for: "OEBPS/b.css"), 1)
    }

    /// Washi-6ui: 読めなかったスタイルシートは、調べ終えたものとして扱わない。
    func testUnreadableStylesheetIsTriedAgainForTheNextChapter() throws {
        let shared = "<link rel=\"stylesheet\" href=\"../a.css\"/>"
        let (book, reader) = try makeChapters(
            heads: [shared, shared], stylesheets: ["a.css": "html { writing-mode: vertical-rl }"])
        reader.failNextReads(of: "OEBPS/a.css")
        XCTAssertEqual(book.effectiveReadingDirectionSource, .verticalWritingCSS)
        XCTAssertEqual(reader.readCount(for: "OEBPS/a.css"), 2)
    }

    /// 章ごとの head と、OEBPS 直下のスタイルシートを持つ、方向の宣言が無い本
    private func makeChapters(
        heads: [String], stylesheets: [String: String]
    ) throws -> (EPUBPublication, ReadCountingReader) {
        let manifest = heads.indices.map {
            "<item id=\"c\($0)\" href=\"text/c\($0).xhtml\" media-type=\"application/xhtml+xml\"/>"
        }.joined()
        let spine = heads.indices.map { "<itemref idref=\"c\($0)\"/>" }.joined()
        let opf = """
            <package xmlns="http://www.idpf.org/2007/opf" version="3.0" unique-identifier="uid">
              <metadata xmlns:dc="http://purl.org/dc/elements/1.1/">
                <dc:identifier id="uid">identifier</dc:identifier>
                <dc:title>Shared stylesheet</dc:title><dc:language>en</dc:language>
              </metadata>
              <manifest>\(manifest)</manifest><spine>\(spine)</spine>
            </package>
            """
        var entries: [(name: String, data: Data)] = [
            ("mimetype", Data("application/epub+zip".utf8)),
            ("META-INF/container.xml", Data(EPUBFixtures.containerXML.utf8)),
            ("OEBPS/package.opf", Data(opf.utf8)),
        ]
        for (index, head) in heads.enumerated() {
            let xhtml = "<html xmlns=\"http://www.w3.org/1999/xhtml\"><head>\(head)</head>"
                + "<body><p>Text</p></body></html>"
            entries.append(("OEBPS/text/c\(index).xhtml", Data(xhtml.utf8)))
        }
        for (name, css) in stylesheets { entries.append(("OEBPS/\(name)", Data(css.utf8))) }
        let reader = try ReadCountingReader(entries: entries)
        let book = try EPUBPublication(
            url: URL(fileURLWithPath: "/tmp/shared-stylesheet.epub"), reader: reader)
        return (book, reader)
    }

    /// Washi-1mg: 取消済みの CSS 読み取りが返す既定値を出版物に残さない。
    func testReadingDirectionRecomputesAfterCancelledCSSRead() async throws {
        var entries = EPUBFixtures.singleSpineEntries(bodyHTML: "<p>本文</p>")
        let chapterIndex = try XCTUnwrap(entries.firstIndex {
            $0.name == "OEBPS/text/c.xhtml"
        })
        entries[chapterIndex].data = Data("""
            <html xmlns="http://www.w3.org/1999/xhtml">
              <head><style>html{writing-mode:vertical-rl}</style></head>
              <body><p>本文</p></body>
            </html>
            """.utf8)
        let publication = try EPUBFixtures.publication(entries, method: 8)
        XCTAssertEqual(publication.readingDirection, .byDefault)

        let task = Task.detached {
            withUnsafeCurrentTask { $0?.cancel() }
            XCTAssertTrue(Task.isCancelled)
            return (publication.effectiveReadingDirection,
                    publication.effectiveReadingDirectionSource)
        }
        let cancelled = await task.value
        XCTAssertEqual(cancelled.0, .ltr)
        XCTAssertEqual(cancelled.1, .fallback)

        XCTAssertFalse(Task.isCancelled)
        XCTAssertEqual(publication.effectiveReadingDirection, .rtl)
        XCTAssertEqual(publication.effectiveReadingDirectionSource, .verticalWritingCSS)
    }

    private func makePublication(
        spineDirection: String? = nil,
        metadataExtra: String = "",
        chapterHead: String = "",
        htmlAttributes: String = "",
        language: String? = "en",
        stylesheet: String? = nil
    ) throws -> EPUBPublication {
        let directionAttribute = spineDirection.map {
            #" page-progression-direction="\#($0)""#
        } ?? ""
        let languageElement = language.map { "<dc:language>\($0)</dc:language>" } ?? ""
        let stylesheetManifest = stylesheet.map { _ in
            #"<item id="style" href="style.css" media-type="text/css"/>"#
        } ?? ""
        let opf = """
        <package xmlns="http://www.idpf.org/2007/opf" version="3.0"
                 unique-identifier="uid">
          <metadata xmlns:dc="http://purl.org/dc/elements/1.1/">
            <dc:identifier id="uid">identifier</dc:identifier>
            <dc:title>Direction fixture</dc:title>
            \(languageElement)
            \(metadataExtra)
          </metadata>
          <manifest>
            <item id="chapter" href="text/chapter.xhtml"
                  media-type="application/xhtml+xml"/>
            \(stylesheetManifest)
          </manifest>
          <spine\(directionAttribute)><itemref idref="chapter"/></spine>
        </package>
        """
        let chapter = """
        <html xmlns="http://www.w3.org/1999/xhtml" \(htmlAttributes)>
          <head><title>Chapter</title>\(chapterHead)</head>
          <body><p>Text</p></body>
        </html>
        """
        var entries: [(name: String, data: Data)] = [
            ("mimetype", Data("application/epub+zip".utf8)),
            ("META-INF/container.xml", Data(EPUBFixtures.containerXML.utf8)),
            ("OEBPS/package.opf", Data(opf.utf8)),
            ("OEBPS/text/chapter.xhtml", Data(chapter.utf8)),
        ]
        if let stylesheet {
            entries.append(("OEBPS/style.css", Data(stylesheet.utf8)))
        }
        return try EPUBPublication(
            data: ZipBuilder.build(entries),
            displayURL: URL(fileURLWithPath: "/tmp/effective-direction.epub"))
    }
}
