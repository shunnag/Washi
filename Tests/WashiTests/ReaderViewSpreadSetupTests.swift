import AppKit
import WebKit
import XCTest
@testable import Washi

// setup JSON の見開き判定と、項目ごとの見開き余白の反映

@MainActor
final class ReaderViewSpreadSetupTests: XCTestCase {
    private func makePublication(
        spread: RenditionSpread, itemProperties: String
    ) throws -> EPUBPublication {
        var entries = EPUBFixtures.reflowSpreadEntries(
            renditionSpread: spread,
            bodyHTML: "<p>\(String(repeating: "本文。", count: 200))</p>")
        entries = try EPUBFixtures.replacing(
            entries, in: "OEBPS/package.opf",
            of: #"<itemref idref="c"/>"#,
            with: #"<itemref idref="c" properties="\#(itemProperties)"/>"#)
        return try EPUBFixtures.publication(entries, name: "washi-reader-item-spread")
    }

    private func makeSpreadTransitionPublication() throws -> EPUBPublication {
        var entries = EPUBFixtures.reflowSpreadEntries(
            renditionSpread: .both,
            bodyHTML: "<p>first</p>")
        entries = try EPUBFixtures.replacing(
            entries, in: "OEBPS/package.opf",
            of: #"<manifest><item id="c" href="text/c.xhtml" media-type="application/xhtml+xml"/></manifest>"#,
            with: #"<manifest><item id="c" href="text/c.xhtml" media-type="application/xhtml+xml"/><item id="c2" href="text/c2.xhtml" media-type="application/xhtml+xml"/></manifest>"#)
        entries = try EPUBFixtures.replacing(
            entries, in: "OEBPS/package.opf",
            of: #"<spine><itemref idref="c"/></spine>"#,
            with: #"<spine><itemref idref="c"/><itemref idref="c2" properties="rendition:spread-none"/></spine>"#)
        entries.append((
            "OEBPS/text/c2.xhtml",
            Data("<html xmlns=\"http://www.w3.org/1999/xhtml\"><body>second</body></html>".utf8)))
        return try EPUBFixtures.publication(entries, name: "washi-reader-spread-transition")
    }

    private func setupOptions(of view: EPUBReaderView) throws -> [String: Any] {
        let data = try XCTUnwrap(view.setupOptionsJSON().data(using: .utf8))
        return try XCTUnwrap(
            JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    /// cooViewer-oxr.27: Swift API の既定値と setup JSON の opt-in 配線を検証する。
    func testSetupOptionsPassesTapDeferralPreference() throws {
        var settings = EPUBReaderSettings()
        XCTAssertFalse(settings.defersTapsForDoubleClick)

        let view = EPUBReaderView(
            frame: NSRect(x: 0, y: 0, width: 640, height: 400))
        view.settings = settings
        var options = try setupOptions(of: view)
        XCTAssertEqual(options["deferTaps"] as? Bool, false)
        XCTAssertNil(options["doubleClickDelayMS"])

        settings.defersTapsForDoubleClick = true
        view.settings = settings
        options = try setupOptions(of: view)
        XCTAssertEqual(options["deferTaps"] as? Bool, true)
        XCTAssertGreaterThan(options["doubleClickDelayMS"] as? Double ?? 0, 0)
    }

    /// spreadInsets 適用後の狭い実幅ではなく、基準余白の幅でライブ側も
    /// census と同じ見開き判定をする
    func testSetupSpreadMatchesScreenMetricsAcrossMismatchWindow() throws {
        var settings = EPUBReaderSettings()
        settings.insets = EPUBReaderInsets(
            top: 24, left: 56, bottom: 24, right: 56)
        settings.spreadInsets = EPUBReaderInsets(
            top: 24, left: 100, bottom: 24, right: 100)

        let view = EPUBReaderView(
            frame: NSRect(x: 0, y: 0, width: 812, height: 900))
        view.settings = settings
        for width in [CGFloat(812), 850, 899] {
            view.frame.size.width = width
            let options = try setupOptions(of: view)
            let liveSpread = try XCTUnwrap(options["spread"] as? Bool)
            let metrics = EPUBScreenMetrics(
                viewportSize: view.bounds.size, settings: settings)
            XCTAssertEqual(liveSpread, metrics.pagesPerScreen == 2,
                           "viewport width: \(width)")
        }
    }

    func testSetupSpreadHonorsPublicationRenditionSpread() throws {
        let bothView = EPUBReaderView(
            frame: NSRect(x: 0, y: 0, width: 640, height: 900))
        bothView.load(publication: try EPUBFixtures.reflowSpread(.both))
        XCTAssertEqual(try setupOptions(of: bothView)["spread"] as? Bool, true)

        let noneView = EPUBReaderView(
            frame: NSRect(x: 0, y: 0, width: 1_200, height: 900))
        noneView.load(publication: try EPUBFixtures.reflowSpread(.none))
        XCTAssertEqual(try setupOptions(of: noneView)["spread"] as? Bool, false)
    }

    /// cooViewer-oxr.51: 文書既定が見開きでも、現在 itemref の override が
    /// ライブ setup を単ページへ切り替える。
    func testSetupSpreadHonorsCurrentItemOverride() throws {
        let view = EPUBReaderView(
            frame: NSRect(x: 0, y: 0, width: 1_200, height: 900))
        view.load(publication: try makePublication(
            spread: .both, itemProperties: "rendition:spread-none"))

        XCTAssertEqual(try setupOptions(of: view)["spread"] as? Bool, false)
        XCTAssertEqual(view.plannedPagesPerScreen, 1)
    }

    /// Washi-6ui: 余白・本文領域・計画ページ数が、項目ごとの spread と flow を含む画面計画と
    /// 一致する(判定だけを切り出した経路が screenMetrics(for:spineIndex:) からずれない)
    func testActiveInsetsAndContentFrameFollowScreenMetrics() throws {
        let overrides = [
            "", "rendition:spread-none", "rendition:spread-both", "rendition:spread-landscape",
            "rendition:flow-scrolled-doc", "rendition:flow-scrolled-continuous",
            "rendition:spread-both rendition:flow-scrolled-doc", "rendition:flow-paginated",
        ]
        let view = EPUBReaderView(frame: NSRect(x: 0, y: 0, width: 800, height: 600))
        defer { view.unload() }
        var settings = EPUBReaderSettings()
        settings.insets = EPUBReaderInsets(top: 11, left: 31, bottom: 13, right: 37)
        settings.spreadInsets = EPUBReaderInsets(top: 17, left: 91, bottom: 19, right: 97)
        var planned: Set<Int> = []
        for flow in ["auto", "scrolled-doc"] {
            view.load(publication: try scrollPublication(
                flow: flow, modes: overrides.map { _ in "horizontal-tb" }, overrides: overrides))
            for columnMode in [EPUBColumnMode.auto, .single, .double] {
                settings.columnMode = columnMode
                view.settings = settings
                for size in [NSSize(width: 600, height: 900), NSSize(width: 800, height: 1_000),
                             NSSize(width: 1_200, height: 700)] {
                    view.setFrameSize(size)
                    for index in overrides.indices {
                        view.currentSpineIndex = index
                        let metrics = view.screenMetrics(for: view.settings, spineIndex: index)
                        let context = "\(flow) \(columnMode) \(size) \(overrides[index])"
                        XCTAssertEqual(view.plannedPagesPerScreen, metrics.pagesPerScreen, context)
                        XCTAssertEqual(view.activeInsets,
                                       metrics.pagesPerScreen == 2
                                           ? settings.spreadInsets : settings.insets, context)
                        XCTAssertEqual(view.contentFrame.size, metrics.contentSize, context)
                        planned.insert(metrics.pagesPerScreen)
                    }
                }
            }
        }
        XCTAssertEqual(planned, [1, 2])
    }

    /// Washi-6ui: 表示と census・サムネイルは setup の辞書を別々に組み立てる。ページ割りに
    /// 効く値が片方だけ変わると、実測したページ数と表示がずれるので、同じであることを
    /// 確かめる(余白の内側に組むリフロー項目。全面に置く項目は寸法が意図して違う)
    func testReaderAndMetricsSendTheSamePaginationOptions() throws {
        let keys: [EPUBScriptSetupOptionKey] = [
            .width, .height, .gap, .spread, .gutter, .flow, .fontScale, .defaultFontCSS,
        ]
        func subset(_ json: String) throws -> NSDictionary {
            let options = try XCTUnwrap(
                JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any])
            return NSDictionary(dictionary: try Dictionary(uniqueKeysWithValues: keys.map {
                ($0.rawValue, try XCTUnwrap(options[$0], "\($0)"))
            }))
        }
        let overrides = ["", "rendition:spread-none", "rendition:spread-both",
                         "rendition:flow-scrolled-doc"]
        let view = EPUBReaderView(frame: NSRect(x: 0, y: 0, width: 800, height: 600))
        defer { view.unload() }
        view.load(publication: try scrollPublication(
            flow: "paginated", modes: overrides.map { _ in "horizontal-tb" }, overrides: overrides))
        var custom = EPUBReaderSettings()
        custom.fontScale = 1.1
        custom.pageGap = 31.5
        custom.insets = EPUBReaderInsets(top: 12.3, left: 40, bottom: 9.9, right: 44)
        custom.spreadInsets = EPUBReaderInsets(top: 20, left: 80.5, bottom: 20, right: 90)
        custom.defaultFontFamily = "Hiragino Mincho ProN"
        custom.lineHeightScale = 1.6
        var spreads: Set<Bool> = []
        for settings in [EPUBReaderSettings(), custom] {
            for columnMode in [EPUBColumnMode.auto, .single, .double] {
                view.settings = settings
                view.settings.columnMode = columnMode
                for size in [NSSize(width: 700, height: 900), NSSize(width: 1_280.5, height: 720.25)] {
                    view.setFrameSize(size)
                    for index in overrides.indices {
                        view.currentSpineIndex = index
                        let shown = try subset(view.setupOptionsJSON())
                        let measured = try subset(view.currentScreenMetrics.censusOptionsJSON)
                        XCTAssertEqual(shown, measured, "\(columnMode) \(size) \(overrides[index])")
                        spreads.insert(try XCTUnwrap(shown["spread"] as? Bool))
                    }
                }
            }
        }
        XCTAssertEqual(spreads, [true, false])
    }

    /// cooViewer-oxr.51: 単ページ override の spine を直接開く場合、旧項目の
    /// 見開き余白を WebView の初期フレームへ残さない。
    func testSpineTransitionUpdatesFrameForItemSpreadInsets() throws {
        var settings = EPUBReaderSettings()
        settings.insets = EPUBReaderInsets(
            top: 20, left: 20, bottom: 20, right: 20)
        settings.spreadInsets = EPUBReaderInsets(
            top: 20, left: 100, bottom: 20, right: 100)
        let publication = try makeSpreadTransitionPublication()
        let view = EPUBReaderView(
            frame: NSRect(x: 0, y: 0, width: 1_200, height: 900))
        view.settings = settings

        view.load(
            publication: publication,
            at: EPUBLocator(spineIndex: 1, progression: 0, idref: "c2"))

        let webView = try view.firstWebView()
        XCTAssertEqual(webView.frame.width, 1_160)
        XCTAssertEqual(try setupOptions(of: view)["spread"] as? Bool, false)
    }
}
