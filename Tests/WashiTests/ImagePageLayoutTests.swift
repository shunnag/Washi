import AppKit
import WebKit
import XCTest
@testable import Washi

@MainActor
final class ImagePageLayoutTests: XCTestCase {
    // cooViewer-oxr.3 / ミラー issue #1: SVG の高さ潰れ・歪み・再計算待ちを再現する。
    func testSVGWrapperFollowsViewport() async throws {
        try await checkLayout(body: svgBody(preserveAspectRatio: "xMidYMid meet"), isSVG: true)
    }

    func testImageFollowsViewport() async throws {
        try await checkLayout(body: "<img src=\"../images/page.png\"/>", isSVG: false)
    }

    /// cooViewer-oxr.15: spine 直下のラスター画像を合成 XHTML wrapper で配信し、
    /// 既存の image-page 配置へ到達させる。
    func testImageSpineWrapperIsDetectedAsImagePage() async throws {
        let harness = try ReaderScriptHarness(entries: Self.imageSpineEntries())
        defer { harness.close() }
        try await harness.load()
        let decoded: Bool = try await harness.evaluate("""
            const image = document.querySelector('img');
            await image.decode();
            return image.naturalWidth === 12 && image.naturalHeight === 18;
            """)
        XCTAssertTrue(decoded)
        let setup = try await harness.setup()
        XCTAssertEqual(setup["imagePage"], 1)
        XCTAssertEqual(setup["pageCount"], 1)
        XCTAssertEqual(setup["pagesPerScreen"], 1)
        try await assertImageRect(harness, width: 640, height: 400)
    }

    /// Washi-6ui: 先頭が `;` の壊れた宣言でも、ラスター画像の spine はこれまでどおり
    /// 表示できる。応答の型は octet-stream になるが、ラッパーの `<img>` なら WebKit が
    /// 中身から画像と判断する。
    func testImageSpineWithEmptyLeadingMediaTypeIsDisplayed() async throws {
        let entries = try EPUBFixtures.replacing(
            Self.imageSpineEntries(), in: "OEBPS/package.opf",
            of: "media-type=\"image/png\"", with: "media-type=\";image/png\"")
        let view = EPUBReaderView(frame: NSRect(x: 0, y: 0, width: 640, height: 400))
        let delegate = ReaderObservationSpy()
        view.delegate = delegate
        let window = makeOffscreenWindow(containing: view)
        defer { closeReader(view, in: window, teardown: .unload) }
        view.load(publication: try EPUBFixtures.publication(entries, name: "washi-empty-type"))
        XCTAssertTrue(delegate.failures.isEmpty, "\(delegate.failures)")
        let web = try view.firstWebView()
        try await waitUntilShown(web, delegate, after: 0)
        let sizes = await view.callWashiReturning("""
            return Array.from(document.images, (image) => [image.naturalWidth, image.naturalHeight]);
            """) as? [[Int]]
        XCTAssertEqual(sizes, [[12, 18]])
        XCTAssertTrue(delegate.failures.isEmpty)
    }

    func testSVGWithNonePreservesAspectRatio() async throws {
        try await checkLayout(body: svgBody(preserveAspectRatio: "none"), isSVG: true)
    }

    private func svgBody(preserveAspectRatio: String) -> String {
        """
        <div class="main">
          <svg xmlns="http://www.w3.org/2000/svg" width="100%" height="100%"
               viewBox="0 0 1200 1800" preserveAspectRatio="\(preserveAspectRatio)">
            <image href="../images/page.png" width="1200" height="1800"
                   preserveAspectRatio="\(preserveAspectRatio)"/>
          </svg>
        </div>
        """
    }

    private func checkLayout(body: String, isSVG: Bool) async throws {
        let harness = try ReaderScriptHarness(entries: EPUBFixtures.imagePageEntries(bodyHTML: body))
        defer { harness.close() }
        try await harness.load()
        if !isSVG {
            let decoded: Bool = try await harness.evaluate("""
                const img = document.querySelector('img');
                await img.decode();
                return img.naturalWidth === 12 && img.naturalHeight === 18;
                """)
            XCTAssertTrue(decoded)
        }
        let setup = try await harness.setup()
        XCTAssertEqual(setup["imagePage"], 1)
        XCTAssertEqual(setup["pageCount"], 1)
        XCTAssertEqual(setup["pagesPerScreen"], 1)
        if isSVG {
            let meets: Bool = try await harness.evaluate("""
                return document.querySelector('svg').getAttribute('preserveAspectRatio') === 'xMidYMid meet'
                    && document.querySelector('svg image').getAttribute('preserveAspectRatio') === 'xMidYMid meet';
                """)
            XCTAssertTrue(meets)
        }
        try await assertImageRect(harness, width: 640, height: 400)

        // cooViewer-oxr.3: setup/repaginate を一切呼ばず、WebView の箱だけを変える。
        for size in [NSSize(width: 500, height: 700), NSSize(width: 240, height: 700)] {
            harness.window.setContentSize(size)
            harness.webView.setFrameSize(size)
            harness.webView.layoutSubtreeIfNeeded()
            try await assertImageRect(harness, width: size.width, height: size.height)
        }
    }

    private func assertImageRect(_ harness: ReaderScriptHarness, width: Double, height: Double,
                                 file: StaticString = #filePath, line: UInt = #line) async throws {
        let rect: [String: Double] = try await harness.evaluate("""
            // cooViewer-oxr.3: 非表示 WKWebView のフレーム反映を有限時間だけ待つ。
            const deadline = Date.now() + 2000;
            while ((innerWidth !== \(width) || innerHeight !== \(height)) && Date.now() < deadline) {
                await new Promise(resolve => setTimeout(resolve, 20));
            }
            const r = document.querySelector('svg, img').getBoundingClientRect();
            return {x:r.x,y:r.y,width:r.width,height:r.height,vw:innerWidth,vh:innerHeight};
            """)
        let x = try XCTUnwrap(rect["x"]), y = try XCTUnwrap(rect["y"])
        let w = try XCTUnwrap(rect["width"]), h = try XCTUnwrap(rect["height"])
        XCTAssertEqual(rect["vw"], width, file: file, line: line)
        XCTAssertEqual(rect["vh"], height, file: file, line: line)
        XCTAssertGreaterThan(w, 0, file: file, line: line)
        XCTAssertGreaterThan(h, 0, file: file, line: line)
        XCTAssertGreaterThanOrEqual(x, -1, file: file, line: line)
        XCTAssertGreaterThanOrEqual(y, -1, file: file, line: line)
        XCTAssertLessThanOrEqual(x + w, width + 1, file: file, line: line)
        XCTAssertLessThanOrEqual(y + h, height + 1, file: file, line: line)
        XCTAssertEqual(w / h, 2.0 / 3.0, accuracy: (2.0 / 3.0) * 0.02, file: file, line: line)
        XCTAssertEqual(h, min(height, width * 1.5), accuracy: 1, file: file, line: line)
        XCTAssertEqual(x + w / 2, width / 2, accuracy: 1, file: file, line: line)
        XCTAssertEqual(y + h / 2, height / 2, accuracy: 1, file: file, line: line)
    }

    // cooViewer-oxr.6: Core と共有する入力で、可視本文と隠された代替文を区別する。
    func testVisibleTextDetectionAgreesWithCoreFixtures() async throws {
        for fixture in EPUBFixtures.imagePageDetectionCases {
            let harness = try ReaderScriptHarness(entries:
                EPUBFixtures.imagePageEntries(bodyHTML: fixture.body))
            defer { harness.close() }
            try await harness.load()
            let setup = try await harness.setup()
            XCTAssertEqual(setup["imagePage"], fixture.expected ? 1 : 0, fixture.name)
            if fixture.expected {
                // cooViewer-oxr.6: CSS 適用で隠し段落が再表示され、次回の判定が変わらないこと。
                let again = try await harness.setup()
                XCTAssertEqual(again["imagePage"], 1, fixture.name)
            }
        }
    }

    func testDetectionIgnoresStylesheetHiddenText() async throws {
        let harness = try ReaderScriptHarness(entries: EPUBFixtures.imagePageEntries(bodyHTML:
            "<style>.alt { display:none }</style><div class=\"alt\"><p>代替文</p></div>"
                + "<img src=\"../images/page.png\"/>"))
        defer { harness.close() }
        try await harness.load()
        let setup = try await harness.setup()
        XCTAssertEqual(setup["imagePage"], 1)
    }

    // cooViewer-oxr.3: 未ロード時の属性比率と、一度だけ登録した load 後の自然寸法。
    func testPendingImageUpdatesRatioOnLoad() async throws {
        let harness = try ReaderScriptHarness(entries: EPUBFixtures.imagePageEntries(bodyHTML:
            "<img src=\"../images/page.png\" width=\"40\" height=\"10\"/>"))
        defer { harness.close() }
        try await harness.load()
        let fallback: Double = try await harness.evaluate("""
            const img = document.querySelector('img');
            // cooViewer-oxr.3: 通信時間に依存せず、未完了から完了への遷移を再現する。
            Object.defineProperties(img, {
                complete: {configurable:true, value:false},
                naturalWidth: {configurable:true, value:0},
                naturalHeight: {configurable:true, value:0}
            });
            __washi.setup({width:640,height:400,spread:false,fixedLayout:false,userCSS:''});
            return Number(img.style.getPropertyValue('--washi-ratio'));
            """)
        XCTAssertEqual(fallback, 4)
        let loaded: Double = try await harness.evaluate("""
            const img = document.querySelector('img');
            Object.defineProperties(img, {
                complete: {configurable:true, value:true},
                naturalWidth: {configurable:true, value:12},
                naturalHeight: {configurable:true, value:18}
            });
            img.dispatchEvent(new Event('load'));
            return Number(img.style.getPropertyValue('--washi-ratio'));
            """)
        XCTAssertEqual(loaded, 2.0 / 3.0, accuracy: 0.0001)
    }

    private static func imageSpineEntries() -> [(name: String, data: Data)] {
        let image = EPUBFixtures.imagePageEntries(bodyHTML: "")
            .first { $0.name == "OEBPS/images/page.png" }!.data
        let opf = """
            <?xml version="1.0" encoding="UTF-8"?>
            <package xmlns="http://www.idpf.org/2007/opf" version="3.0"
                     unique-identifier="uid">
              <metadata xmlns:dc="http://purl.org/dc/elements/1.1/">
                <dc:identifier id="uid">urn:uuid:image-spine-wrapper</dc:identifier>
                <dc:title>Image spine wrapper</dc:title><dc:language>en</dc:language>
              </metadata>
              <manifest><item id="page" href="images/page.png"
                media-type="image/png"/></manifest>
              <spine><itemref idref="page"/></spine>
            </package>
            """
        return [
            ("mimetype", Data("application/epub+zip".utf8)),
            ("META-INF/container.xml", Data(EPUBFixtures.containerXML.utf8)),
            ("OEBPS/package.opf", Data(opf.utf8)),
            ("OEBPS/images/page.png", image),
        ]
    }
}
