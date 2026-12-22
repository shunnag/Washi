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
        /// リーダーの viewport。壊れた値の扱いは決めていないので、その項目は nil
        let reader: CGSize?
    }

    private static let cases = [
        Case(name: "declared", attributes: #"viewBox="0 0 800 600""#,
             scroll: CGSize(width: 800, height: 600), raster: CGSize(width: 800, height: 600),
             reader: CGSize(width: 800, height: 600)),
        Case(name: "undeclared", attributes: "",
             scroll: CGSize(width: 1200, height: 1600), raster: CGSize(width: 1200, height: 1600),
             reader: CGSize(width: 1200, height: 1600)),
        // 壊れた辺だけを既定に戻し、もう一方の辺は宣言のまま使う
        Case(name: "infinite", attributes: #"viewBox="0 0 inf 600""#,
             scroll: CGSize(width: 1200, height: 600), raster: CGSize(width: 1200, height: 600),
             reader: nil),
        Case(name: "not a number", attributes: #"width="800" height="nan""#,
             scroll: CGSize(width: 800, height: 1600), raster: CGSize(width: 800, height: 1600),
             reader: nil),
        Case(name: "below one", attributes: #"width="-5" height="0.5""#,
             scroll: CGSize(width: 1200, height: 1600), raster: CGSize(width: 1200, height: 1600),
             reader: nil),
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
            guard let reader = expected.reader else { continue }
            for _ in 0..<2 {
                let viewport = cache.viewport(
                    forSpineIndex: index, available: CGSize(width: 640, height: 480),
                    publication: book)
                XCTAssertEqual(viewport, reader, expected.name)
            }
        }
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
