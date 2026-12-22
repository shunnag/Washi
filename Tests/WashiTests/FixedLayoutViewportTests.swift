import AppKit
import XCTest
@testable import Washi
@testable import WashiCore

/// 固定レイアウト項目を置く箱の寸法。選び方と既定の寸法は 1 つで、壊れた値と巨大な値の
/// 扱いは使う側ごとに決まっている(Washi-6ui)。
@MainActor
final class FixedLayoutViewportTests: XCTestCase {
    private struct Case {
        let name: String
        /// SVG のルートに書く寸法
        let attributes: String
        /// 連続スクロールで幅に合わせて並べる章の寸法
        let scroll: CGSize
        /// ラスタライザの viewport
        let raster: CGSize
        /// リーダーの viewport
        let reader: CGSize
    }

    private static let cases = [
        Case(name: "declared", attributes: #"viewBox="0 0 800 600""#,
             scroll: CGSize(width: 800, height: 600), raster: CGSize(width: 800, height: 600),
             reader: CGSize(width: 800, height: 600)),
        Case(name: "undeclared", attributes: "",
             scroll: CGSize(width: 1200, height: 1600), raster: CGSize(width: 1200, height: 1600),
             reader: CGSize(width: 1200, height: 1600)),
        // 正の有限でない辺があれば、宣言が無いのと同じ(WashiCore が寸法として認めない)
        Case(name: "infinite", attributes: #"viewBox="0 0 inf 600""#,
             scroll: CGSize(width: 1200, height: 1600), raster: CGSize(width: 1200, height: 1600),
             reader: CGSize(width: 1200, height: 1600)),
        Case(name: "not a number", attributes: #"width="800" height="nan""#,
             scroll: CGSize(width: 1200, height: 1600), raster: CGSize(width: 1200, height: 1600),
             reader: CGSize(width: 1200, height: 1600)),
        Case(name: "negative", attributes: #"width="-5" height="600""#,
             scroll: CGSize(width: 1200, height: 1600), raster: CGSize(width: 1200, height: 1600),
             reader: CGSize(width: 1200, height: 1600)),
        // 1 未満の辺は、箱の寸法に使う側だけがその辺を既定に戻す。比だけを使うリーダーはそのまま
        Case(name: "below one", attributes: #"width="0.5" height="700""#,
             scroll: CGSize(width: 1200, height: 700), raster: CGSize(width: 1200, height: 700),
             reader: CGSize(width: 0.5, height: 700)),
        // 上限があるのは、寸法ぶんの画像を確保するラスタライザだけ
        Case(name: "huge", attributes: #"viewBox="0 0 9000 700""#,
             scroll: CGSize(width: 9000, height: 700), raster: CGSize(width: 5000, height: 700),
             reader: CGSize(width: 9000, height: 700)),
    ]

    private func makeBook(properties: String) throws -> EPUBPublication {
        let items = Self.cases.indices
        let opf = """
            <?xml version="1.0" encoding="UTF-8"?>
            <package xmlns="http://www.idpf.org/2007/opf" version="3.0" unique-identifier="uid">
              <metadata xmlns:dc="http://purl.org/dc/elements/1.1/">
                <dc:identifier id="uid">urn:uuid:fixed-layout-viewport</dc:identifier>
                <dc:title>Viewport</dc:title><dc:language>ja</dc:language>
              </metadata>
              <manifest>\(items.map {
                  "<item id=\"c\($0)\" href=\"c\($0).svg\" media-type=\"image/svg+xml\"/>"
              }.joined())</manifest>
              <spine>\(items.map {
                  "<itemref idref=\"c\($0)\" properties=\"\(properties)\"/>"
              }.joined())</spine>
            </package>
            """
        return try EPUBFixtures.publication([
            ("mimetype", Data("application/epub+zip".utf8)),
            ("META-INF/container.xml", Data(EPUBFixtures.containerXML.utf8)),
            ("OEBPS/package.opf", Data(opf.utf8)),
        ] + items.map {
            ("OEBPS/c\($0).svg", Data((
                "<svg xmlns=\"http://www.w3.org/2000/svg\" \(Self.cases[$0].attributes)>"
                    + "<rect width=\"40\" height=\"40\"/></svg>").utf8))
        }, name: "washi-fixed-layout-viewport")
    }

    func testContinuousScrollReplacesBrokenSides() throws {
        let book = try makeBook(
            properties: "rendition:layout-pre-paginated rendition:flow-scrolled-continuous")
        let json = EPUBScrollDocument.options(
            #"{"width":400,"height":600}"#, publication: book, index: 0,
            handler: EPUBSchemeHandler(publication: book))
        let options = try XCTUnwrap(
            JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any])
        let items = try XCTUnwrap(options["continuousItems"] as? [[String: Any]])
        XCTAssertEqual(items.count, Self.cases.count)
        for (item, expected) in zip(items, Self.cases) {
            XCTAssertEqual(item["width"] as? Double, expected.scroll.width, expected.name)
            XCTAssertEqual(item["height"] as? Double, expected.scroll.height, expected.name)
        }
    }

    func testRasterizerReplacesBrokenSidesAndLimitsHugeOnes() async throws {
        let rasterizer = EPUBPageRasterizer(
            publication: try makeBook(properties: "rendition:layout-pre-paginated"))
        defer { rasterizer.invalidate() }
        for (index, expected) in Self.cases.enumerated() {
            do {
                _ = try await rasterizer.renderPage(atSpineIndex: index, maxPixelSize: 1_000)
            } catch {
                return try failOrSkipIfWebKitUnavailable()
            }
            let webView = try XCTUnwrap(rasterizer.webView)
            XCTAssertEqual(webView.frame.width / webView.pageZoom, expected.raster.width,
                           accuracy: 0.01, expected.name)
            XCTAssertEqual(webView.frame.height / webView.pageZoom, expected.raster.height,
                           accuracy: 0.01, expected.name)
        }
    }

    /// リーダーは大きい寸法も抑えずに使う(contentFrame へ収める倍率だけを求める)。
    func testReaderKeepsTheDeclaredSize() throws {
        let book = try makeBook(properties: "rendition:layout-pre-paginated")
        var cache = EPUBReaderView.FixedLayoutViewportCache()
        for (index, expected) in Self.cases.enumerated() {
            for _ in 0..<2 {
                let viewport = cache.viewport(
                    forSpineIndex: index, available: CGSize(width: 640, height: 480),
                    publication: book)
                XCTAssertEqual(viewport, expected.reader, expected.name)
            }
        }
    }

    /// 1 項目だけの固定レイアウトの本。SVG のルートに `attributes` を書く
    private func makePage(_ attributes: String) throws -> EPUBPublication {
        var entries = EPUBFixtures.singleSpineEntries(bodyHTML: "")
        entries = try EPUBFixtures.replacing(
            entries, in: "OEBPS/package.opf", of: "application/xhtml+xml", with: "image/svg+xml")
        entries = try EPUBFixtures.replacing(
            entries, in: "OEBPS/package.opf", of: "<itemref idref=\"c\"/>",
            with: "<itemref idref=\"c\" properties=\"rendition:layout-pre-paginated\"/>")
        let index = try XCTUnwrap(entries.firstIndex { $0.name == "OEBPS/text/c.xhtml" })
        entries[index].data = Data((
            "<svg xmlns=\"http://www.w3.org/2000/svg\" \(attributes)>"
                + "<rect width=\"40\" height=\"40\"/></svg>").utf8)
        return try EPUBFixtures.publication(entries, name: "washi-fixed-layout-page")
    }

    /// 640x480 のリーダーで開き、WebView へ当てた矩形と倍率を返す(読み込みは始めない)
    private func layout(of attributes: String) throws -> (frame: CGRect, zoom: CGFloat) {
        let view = EPUBReaderView(frame: NSRect(x: 0, y: 0, width: 640, height: 480))
        defer { view.unload() }
        view.spineLoadHandler = { _ in try? makeNavigationTokenForTest() }
        view.load(publication: try makePage(attributes))
        let layout = try XCTUnwrap(view.fixedItemLayout(), attributes)
        let webView = try XCTUnwrap(view.webView)
        view.applyWebViewLayout(layout.frame, zoom: layout.zoom)
        XCTAssertEqual(webView.frame, layout.frame, attributes)
        XCTAssertEqual(webView.pageZoom, layout.zoom, attributes)
        return layout
    }

    /// 使えない寸法でも、有限の矩形へ既定の寸法で収める。無限大は以前、NaN の矩形になって
    /// AppKit がプロセスを止めていた(Washi-6ui)。
    func testReaderLaysOutPagesWithUnusableSizes() throws {
        let fallback = try layout(of: "")
        XCTAssertEqual(fallback.frame, CGRect(x: 140, y: 0, width: 360, height: 480))
        XCTAssertEqual(fallback.zoom, 0.3)
        for attributes in [
            #"width="nan" height="600""#, #"width="600" height="nan""#,
            #"width="0" height="0""#, #"width="0" height="600""#,
            #"width="-5" height="600""#, #"width="-inf" height="-inf""#,
            // 有限で正でも、倍率が無限大になるほど小さい
            #"viewBox="0 0 1e-320 1e-320""#,
            #"viewBox="0 0 inf 600""#, #"viewBox="0 0 600 inf""#, #"viewBox="0 0 inf inf""#,
            #"width="inf" height="inf""#, #"viewBox="0 0 1e999 1e999""#,
        ] {
            let layout = try layout(of: attributes)
            XCTAssertEqual(layout.frame, fallback.frame, attributes)
            XCTAssertEqual(layout.zoom, fallback.zoom, attributes)
        }
    }

    /// 正の有限の寸法は、1 未満でも巨大でも宣言の比のまま収める(値は修正前の実測)。
    func testReaderFitsUsableSizesByTheirDeclaredRatio() throws {
        for (attributes, frame, zoom) in [
            (#"viewBox="0 0 800 600""#, CGRect(x: 0, y: 0, width: 640, height: 480), 0.8),
            (#"viewBox="0 0 0.707 1""#,
             CGRect(x: 150.32000000000002, y: 0, width: 339.35999999999996, height: 480), 480),
            (#"viewBox="0 0 1e9 1e9""#,
             CGRect(x: 80.00000000000003, y: 2.842170943040401e-14,
                    width: 479.99999999999994, height: 479.99999999999994), 4.8e-07),
            (#"viewBox="0 0 1e300 1e300""#, CGRect(x: 80, y: 0, width: 480, height: 480), 4.8e-298),
            (#"viewBox="0 0 1e300 1""#,
             CGRect(x: 0, y: 240, width: 640, height: 6.4e-298), 6.4e-298),
        ] as [(String, CGRect, CGFloat)] {
            let layout = try layout(of: attributes)
            XCTAssertEqual(layout.frame, frame, attributes)
            XCTAssertEqual(layout.zoom, zoom, attributes)
        }
    }

    /// 実 WebKit: 無限大の寸法のページも、読み込みが完了して既定の寸法で表示される。
    func testPageWithInfiniteSizeIsShown() async throws {
        let view = EPUBReaderView(frame: NSRect(x: 0, y: 0, width: 640, height: 480))
        let window = makeOffscreenWindow(containing: view)
        let spy = ReaderObservationSpy()
        view.delegate = spy
        defer { closeReader(view, in: window, teardown: .cancelPageCensus, clearsDelegate: true) }
        view.load(publication: try makePage(#"viewBox="0 0 inf inf""#))
        let web = try view.firstWebView()
        try await waitUntilShown(web, spy, after: 0)
        XCTAssertEqual(web.frame, CGRect(x: 140, y: 0, width: 360, height: 480))
        XCTAssertTrue(spy.failures.isEmpty)
    }

    func testDeclaredSizePrefersTheDeviceSizeOnlyWhenAsked() {
        func info(_ size: CGSize?, deviceSized: Bool) -> FixedLayoutPageInfo {
            FixedLayoutPageInfo(
                spineIndex: 0, viewportSize: size, viewportIsDeviceSized: deviceSized,
                simpleImagePath: nil, pageSpread: nil)
        }
        let device = CGSize(width: 640, height: 480), size = CGSize(width: 800, height: 600)
        let fallback = CGSize(width: 1200, height: 1600)
        XCTAssertEqual(FixedLayoutViewport.declared(nil, deviceSize: device), fallback)
        XCTAssertEqual(FixedLayoutViewport.declared(
            info(size, deviceSized: false), deviceSize: device), size)
        XCTAssertEqual(FixedLayoutViewport.declared(
            info(nil, deviceSized: false), deviceSize: device), fallback)
        XCTAssertEqual(FixedLayoutViewport.declared(
            info(nil, deviceSized: true), deviceSize: device), device)
        XCTAssertEqual(FixedLayoutViewport.declared(
            info(size, deviceSized: true), deviceSize: nil), fallback)
    }

    func testSanitizedSizeTreatsEachSideAlone() {
        for broken in [CGFloat.nan, .infinity, -.infinity, 0, -1, 0.999] {
            XCTAssertEqual(
                FixedLayoutViewport.sanitized(CGSize(width: broken, height: 700)),
                CGSize(width: 1200, height: 700), "\(broken)")
            XCTAssertEqual(
                FixedLayoutViewport.sanitized(CGSize(width: 700, height: broken), maxDimension: 5000),
                CGSize(width: 700, height: 1600), "\(broken)")
        }
        let huge = CGSize(width: 1e9, height: 1)
        XCTAssertEqual(FixedLayoutViewport.sanitized(huge), huge)
        XCTAssertEqual(FixedLayoutViewport.sanitized(huge, maxDimension: 5000),
                       CGSize(width: 5000, height: 1))
    }
}
