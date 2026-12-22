import Foundation
import XCTest
@testable import Washi
@testable import WashiCore

/// cooViewer-oxr.46 C44: 自炊層に多い梱包ミスからの救済。
/// いずれも従来は notAnEPUB / resourceNotFound で開けなかった。
final class ContainerRescueTests: XCTestCase {
    private func entries(prefix: String = "",
                         opfName: String = "OEBPS/package.opf",
                         cssHref: String = "style.css",
                         cssName: String = "OEBPS/style.css")
        -> [(name: String, data: Data)] {
        let container = """
            <?xml version="1.0"?>
            <container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container">
              <rootfiles><rootfile full-path="OEBPS/package.opf"
                media-type="application/oebps-package+xml"/></rootfiles>
            </container>
            """
        let opf = """
            <?xml version="1.0" encoding="UTF-8"?>
            <package xmlns="http://www.idpf.org/2007/opf" version="3.0" unique-identifier="uid">
              <metadata xmlns:dc="http://purl.org/dc/elements/1.1/">
                <dc:identifier id="uid">urn:uuid:rescue</dc:identifier>
                <dc:title>救済</dc:title><dc:language>ja</dc:language>
                <meta property="dcterms:modified">2026-09-09T00:00:00Z</meta>
              </metadata>
              <manifest>
                <item id="c" href="text/c.xhtml" media-type="application/xhtml+xml"/>
                <item id="s" href="\(cssHref)" media-type="text/css"/>
              </manifest>
              <spine><itemref idref="c"/></spine>
            </package>
            """
        let xhtml = "<?xml version=\"1.0\" encoding=\"UTF-8\"?>"
            + "<html xmlns=\"http://www.w3.org/1999/xhtml\"><body><p>本文</p></body></html>"
        _ = opfName
        return [
            ("\(prefix)mimetype", Data("application/epub+zip".utf8)),
            ("\(prefix)META-INF/container.xml", Data(container.utf8)),
            ("\(prefix)OEBPS/package.opf", Data(opf.utf8)),
            ("\(prefix)OEBPS/text/c.xhtml", Data(xhtml.utf8)),
            ("\(prefix)\(cssName)", Data("body{color:#000}".utf8)),
        ]
    }

    /// フォルダごと圧縮(OS の既定操作)で全エントリが 1 段深くなった本
    func testFolderCompressedRootPrefixIsDetected() throws {
        let data = ZipBuilder.build(entries(prefix: "わたしの本/"), method: 8)
        let book = try EPUBPublication(
            data: data, displayURL: URL(fileURLWithPath: "/tmp/rescue-prefix.epub"))
        XCTAssertEqual(book.readingOrder.count, 1)
        XCTAssertNoThrow(try book.resource(at: "OEBPS/text/c.xhtml"))
    }

    /// OPF の href と実体で大文字小文字が食い違う本(一意に定まる場合だけ救う)
    func testCaseMismatchedHrefResolvesWhenUnique() throws {
        let data = ZipBuilder.build(
            entries(cssHref: "Style.CSS", cssName: "OEBPS/style.css"), method: 8)
        let book = try EPUBPublication(
            data: data, displayURL: URL(fileURLWithPath: "/tmp/rescue-case.epub"))
        let css = try book.resource(at: "OEBPS/Style.CSS")
        XCTAssertEqual(String(data: css.data, encoding: .utf8), "body{color:#000}")
    }

    /// Washi-6ui: 名前の大文字小文字が違う META-INF の任意ファイルも、ルート接頭辞の
    /// 有無によらず見つかる(暗号化の宣言を見落とさない)。
    func testCaseMismatchedEncryptionDeclarationIsFound() throws {
        let encryption = """
            <?xml version="1.0"?>
            <encryption xmlns="urn:oasis:names:tc:opendocument:xmlns:container"
                xmlns:enc="http://www.w3.org/2001/04/xmlenc#">
              <enc:EncryptedData>
                <enc:EncryptionMethod Algorithm="urn:example:unknown"/>
                <enc:CipherData><enc:CipherReference URI="OEBPS/style.css"/></enc:CipherData>
              </enc:EncryptedData>
            </encryption>
            """
        for prefix in ["", "Book/"] {
            for name in ["META-INF/encryption.xml", "meta-inf/Encryption.xml"] {
                let book = try EPUBPublication(
                    data: ZipBuilder.build(
                        entries(prefix: prefix) + [(prefix + name, Data(encryption.utf8))]),
                    displayURL: URL(fileURLWithPath: "/tmp/rescue-encryption.epub"))
                XCTAssertEqual(book.encryption.unknownEncryptedResources,
                               ["OEBPS/style.css": "urn:example:unknown"], prefix + name)
            }
        }
    }

    /// Washi-6ui: 本を開く間、全パスの列挙は 1 度で済む(接頭辞の検出と小文字の索引が
    /// 同じ一覧を使う。フォルダの本ではディレクトリの走査なので重い)。
    func testOpeningListsTheContainerOnce() throws {
        for prefix in ["", "わたしの本/"] {
            let reader = ListingCountingReader(base: ZipContainerReader(
                archive: try ZipArchive(data: ZipBuilder.build(entries(prefix: prefix)))))
            let book = try EPUBPublication(
                url: URL(fileURLWithPath: "/tmp/rescue-listing.epub"), reader: reader)
            XCTAssertNoThrow(try book.resource(at: "OEBPS/text/c.xhtml"))
            XCTAssertThrowsError(try book.resource(at: "OEBPS/missing.xhtml"))
            XCTAssertEqual(reader.listingCount, 1, prefix)
        }
    }

    /// Washi-6ui: 展開前に調べる大きさは、読み取りと同じエントリのもの。
    /// どの救済を通っても読み取ったバイト数と一致し、読めないパスでは nil になる。
    func testDeclaredSizeFollowsTheSameResolutionAsRead() throws {
        func book(prefix: String, extra: [(name: String, data: Data)] = []) throws -> EPUBPublication {
            try EPUBPublication(
                data: ZipBuilder.build(entries(prefix: prefix) + extra, method: 8),
                displayURL: URL(fileURLWithPath: "/tmp/rescue-declared-size.epub"))
        }
        for (label, prefix, path) in [
            ("完全一致", "", "OEBPS/style.css"),
            ("大文字小文字", "", "oebps/STYLE.css"),
            ("ルート接頭辞", "わたしの本/", "OEBPS/style.css"),
            ("ルート接頭辞と大文字小文字", "Book/", "oebps/STYLE.css"),
            ("先頭の ./", "./", "OEBPS/style.css"),
        ] {
            let publication = try book(prefix: prefix)
            let data = try publication.resource(at: path).data
            XCTAssertEqual(data, Data("body{color:#000}".utf8), label)
            XCTAssertEqual(publication.declaredResourceSize(at: path), UInt64(data.count), label)
        }

        // 大文字小文字だけが違う候補が複数あれば、読み取りも大きさもどれも選ばない
        let ambiguous = try book(prefix: "", extra: [
            ("OEBPS/twin.txt", Data("a".utf8)), ("OEBPS/TWIN.txt", Data("bb".utf8)),
        ])
        XCTAssertThrowsError(try ambiguous.resource(at: "OEBPS/Twin.txt"))
        XCTAssertNil(ambiguous.declaredResourceSize(at: "OEBPS/Twin.txt"))
        XCTAssertNil(ambiguous.declaredResourceSize(at: "OEBPS/missing.txt"))
    }

    /// Washi-6ui: 読み取りが拒否する名前のエントリは、大きさも答えない。
    /// 宣言サイズを持たないフォルダは常に nil。
    func testDeclaredSizeIsNilWhereReadIsRefusedOrHasNoDeclaration() throws {
        let reader = ZipContainerReader(archive: try ZipArchive(data: ZipBuilder.build([
            ("../escape.txt", Data("escape".utf8)), ("/rooted.txt", Data("rooted".utf8)),
            ("folder/", Data()),
        ])))
        for path in ["../escape.txt", "/rooted.txt", "folder/", ""] {
            XCTAssertNil(reader.declaredSize(path), path)
            XCTAssertThrowsError(try reader.read(path), path)
        }
        XCTAssertEqual(reader.declaredSize("rooted.txt"), 6)

        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("washi-declared-size-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        for entry in entries() {
            let url = root.appendingPathComponent(entry.name)
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try entry.data.write(to: url)
        }
        let folder = try EPUBPublication(url: root)
        XCTAssertNoThrow(try folder.resource(at: "OEBPS/style.css"))
        XCTAssertNil(folder.declaredResourceSize(at: "OEBPS/style.css"))
    }

    /// 旧 Windows ツールの \ 区切り(/ を含まない名前だけ直す)
    func testBackslashSeparatorsAreNormalized() throws {
        var raw = entries()
        raw = raw.map { ($0.name.replacingOccurrences(of: "/", with: "\\"), $0.data) }
        let data = ZipBuilder.build(raw, method: 8)
        let book = try EPUBPublication(
            data: data, displayURL: URL(fileURLWithPath: "/tmp/rescue-backslash.epub"))
        XCTAssertEqual(book.readingOrder.count, 1)
        XCTAssertNoThrow(try book.resource(at: "OEBPS/text/c.xhtml"))
    }

    /// 末尾にゴミが付いた ZIP(Python/Info-ZIP は開ける)
    func testTrailingGarbageAfterEndOfCentralDirectoryIsTolerated() throws {
        var data = ZipBuilder.build(entries(), method: 8)
        data.append(Data(repeating: 0x5A, count: 512))
        let book = try EPUBPublication(
            data: data, displayURL: URL(fileURLWithPath: "/tmp/rescue-garbage.epub"))
        XCTAssertEqual(book.readingOrder.count, 1)
        XCTAssertNoThrow(try book.resource(at: "OEBPS/text/c.xhtml"))
    }

    /// 正しい本は救済経路を通らずそのまま開ける(退行防止)
    func testWellFormedBookStillOpens() throws {
        let data = ZipBuilder.build(entries(), method: 8)
        let book = try EPUBPublication(
            data: data, displayURL: URL(fileURLWithPath: "/tmp/rescue-ok.epub"))
        XCTAssertEqual(book.readingOrder.count, 1)
        XCTAssertNoThrow(try book.resource(at: "OEBPS/style.css"))
    }
}

private final class ListingCountingReader: ContainerReader, @unchecked Sendable {
    private let base: ZipContainerReader
    private let lock = NSLock()
    private var count = 0

    init(base: ZipContainerReader) { self.base = base }

    var listingCount: Int {
        lock.lock()
        defer { lock.unlock() }
        return count
    }
    var allPaths: [String] {
        lock.lock()
        count += 1
        lock.unlock()
        return base.allPaths
    }
    func exists(_ path: String) -> Bool { base.exists(path) }
    func read(_ path: String) throws -> Data { try base.read(path) }
}
