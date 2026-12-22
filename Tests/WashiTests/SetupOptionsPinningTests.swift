import AppKit
import CryptoKit
import WebKit
import XCTest
@testable import Washi
@testable import WashiCore

/// Washi-6ui: 画面計画の整理で 1 バイトも変えてはならない文字列を固定する。
///
/// census の鍵(cacheKey)はホストがページ数と一緒に永続化するので、鍵が変わると
/// 保存済みの実測値がすべて無効になる。項目ごとの setup JSON と注入 CSS は
/// ページ割りの入力なので、同じく変えない。期待値は整理前のコードで書き出した
/// もので、SetupOptionsPinningFixtures.swift にある。大きいものは SHA-256 で持つ。
///
/// 期待値を意図して変えるとき(paginationVersion を上げるときなど)は、
/// WASHI_RECORD_SETUP_PINS=<出力先> を付けてこのクラスを実行し、書き出された
/// ファイルで SetupOptionsPinningFixtures.swift を置き換える。
@MainActor
final class SetupOptionsPinningTests: XCTestCase {
    private struct Pin {
        let name: String
        let value: String
        /// 全文ではなく SHA-256 を期待値にするか
        var digested = false

        var stored: String { digested ? SetupOptionsPinningTests.digest(value) : value }
    }

    // MARK: - 設定と画面の組み合わせ

    /// 数値は 2 進で割り切れるものだけを使う(小数の書式の違いで全部が一度に落ちて、
    /// 原因が分からなくなるのを避ける)。割り切れない値は numberPins() で別に固定する
    private static var variants: [(name: String, settings: EPUBReaderSettings)] {
        var typography = EPUBReaderSettings()
        typography.fontScale = 1.25
        typography.insets = EPUBReaderInsets(top: 40, left: 48, bottom: 36, right: 44)
        typography.spreadInsets = EPUBReaderInsets(top: 32, left: 72, bottom: 28, right: 68)
        typography.pageGap = 32
        typography.defaultFontFamily = "Hiragino Mincho ProN"
        typography.fontFamilyOverride = "Quote\" Back\\slash\n改行"
        typography.lineHeightScale = 1.5
        typography.letterSpacingEm = 0.125
        typography.paragraphSpacingEm = 0.5
        typography.hidesRuby = true
        typography.hidesFootnoteAsides = true
        typography.userCSS = "p { text-indent: 1em; } /* 利用者 </style> */"

        var readable = EPUBReaderSettings()
        readable.insets = .zero
        readable.forcesReadableColors = true
        readable.invertsGlyphImagesInDark = false
        readable.allowsScriptedContent = true
        readable.fontScale = 0.75

        var colored = EPUBReaderSettings()
        colored.backgroundColor = EPUBRGBAColor(r: 1, g: 0.5, b: 0.25)
        colored.textColorCSS = "#123456"
        colored.pageGap = 0

        return [("default", EPUBReaderSettings()), ("typography", typography),
                ("readable", readable), ("colored", colored)]
    }

    private static let viewports = [
        CGSize(width: 800, height: 600), CGSize(width: 1440, height: 900),
        CGSize(width: 700, height: 1000), CGSize(width: 1023.5, height: 767.25),
    ]
    private static let columnModes: [EPUBColumnMode] = [.auto, .single, .double]
    private static let spreads: [RenditionSpread] = [.auto, .none, .landscape, .both]
    private static let flows: [RenditionFlow] = [
        .auto, .paginated, .scrolledDoc, .scrolledContinuous,
    ]

    private static func describe(_ metrics: EPUBScreenMetrics) -> String {
        "\(metrics.contentSize.width)x\(metrics.contentSize.height)"
            + " pages=\(metrics.pagesPerScreen) spread=\(metrics.spread)"
            + " gap=\(metrics.gap) gutter=\(metrics.gutter)"
    }

    // MARK: - 期待値の対象

    /// ホストが永続化する鍵と、画面計画の寸法。
    private static func metricsPins() -> [Pin] {
        var pins: [Pin] = []
        for variant in variants {
            // 全組み合わせは 1 つの要約にまとめる
            var matrix = ""
            for viewport in viewports {
                for columnMode in columnModes {
                    var settings = variant.settings
                    settings.columnMode = columnMode
                    for spread in spreads {
                        let base = EPUBScreenMetrics(
                            viewportSize: viewport, settings: settings, renditionSpread: spread)
                        for flow in flows {
                            let metrics = base.applyingRenditionFlow(flow)
                            matrix += describe(metrics) + "\n" + metrics.cacheKey + "\n"
                                + metrics.themedOptionsJSON(isDark: false) + "\n"
                                + metrics.themedOptionsJSON(isDark: true) + "\n"
                            // 項目の spread を当て直しても、最初から渡したときと同じ計画になる
                            let reapplied = EPUBScreenMetrics(
                                viewportSize: viewport, settings: settings)
                                .applyingRenditionFlow(flow).applyingRenditionSpread(spread)
                            XCTAssertEqual(reapplied, metrics)
                        }
                    }
                }
            }
            pins.append(Pin(name: "metrics/\(variant.name)/matrix", value: matrix, digested: true))

            // 食い違いの場所が分かるよう、代表の鍵は全文で持つ
            for (label, viewport, columnMode, flow) in [
                ("single", viewports[0], EPUBColumnMode.single, RenditionFlow.auto),
                ("double", viewports[1], EPUBColumnMode.double, RenditionFlow.paginated),
                ("fraction", viewports[3], EPUBColumnMode.auto, RenditionFlow.auto),
                ("scrolled", viewports[2], EPUBColumnMode.double, RenditionFlow.scrolledDoc),
                ("continuous", viewports[1], EPUBColumnMode.auto, RenditionFlow.scrolledContinuous),
            ] {
                var settings = variant.settings
                settings.columnMode = columnMode
                let metrics = EPUBScreenMetrics(viewportSize: viewport, settings: settings)
                    .applyingRenditionFlow(flow)
                XCTAssertEqual(metrics.cacheKey, metrics.censusOptionsJSON)
                pins.append(Pin(name: "metrics/\(variant.name)/\(label)/size", value: describe(metrics)))
                pins.append(Pin(name: "metrics/\(variant.name)/\(label)/key", value: metrics.cacheKey))
            }
        }
        return pins
    }

    /// 基底 JSON から項目ごとの setup を導く計画。
    private static func planPins() -> [Pin] {
        var pins: [Pin] = []
        for variant in variants {
            var matrix = ""
            for viewport in viewports {
                for columnMode in columnModes {
                    var settings = variant.settings
                    settings.columnMode = columnMode
                    let base = EPUBScreenMetrics(viewportSize: viewport, settings: settings)
                    for json in [base.cacheKey, base.themedOptionsJSON(isDark: true)] {
                        for spread in spreads {
                            for flow in flows {
                                for fullViewport in [false, true] {
                                    let plan = EPUBScreenMetrics.setupPlan(
                                        optionsJSON: json, applying: spread, flow: flow,
                                        fullViewport: fullViewport)
                                    matrix += "\(plan.contentSize.width)x\(plan.contentSize.height)\n"
                                        + plan.optionsJSON + "\n"
                                        + EPUBPaginationCensus.setupJSON(
                                            omittingPrintPageMarkers: plan.optionsJSON) + "\n"
                                }
                            }
                        }
                    }
                }
            }
            pins.append(Pin(name: "plan/\(variant.name)/matrix", value: matrix, digested: true))
        }
        // _washiMetrics の無い旧形式と壊れた JSON の扱いも固定する
        for (label, json) in [
            ("legacy", #"{"engine":4,"height":500,"spread":true,"width":600}"#),
            ("malformed", "not json"),
        ] {
            for flow in [RenditionFlow.auto, .scrolledDoc] {
                let plan = EPUBScreenMetrics.setupPlan(
                    optionsJSON: json, applying: .both, flow: flow)
                pins.append(Pin(
                    name: "plan/\(label)/\(flow.rawValue)",
                    value: "\(plan.contentSize.width)x\(plan.contentSize.height) " + plan.optionsJSON))
            }
        }
        return pins
    }

    /// 鍵に入る小数の書式。文字の倍率はピンチとスライダーの連続値(0.5 〜 3.0)なので、
    /// ホストが保存した鍵のほとんどは 2 進で割り切れない小数を含む。直列化の実装
    /// (JSONSerialization は 1.1 を 1.1000000000000001 と書き、JSONEncoder は 1.1 と書く)や
    /// 数値の書式を変えると、保存済みの実測値がすべて無効になる。
    private static func numberPins() -> [Pin] {
        var slider = EPUBReaderSettings()
        slider.fontScale = 1.1
        var margins = EPUBReaderSettings()
        margins.insets = EPUBReaderInsets(top: 12.3, left: 20.7, bottom: 0.1, right: 33.3)
        var everything = slider
        everything.insets = margins.insets
        everything.spreadInsets = EPUBReaderInsets(top: 5.55, left: 61.9, bottom: 7.77, right: 48.2)
        everything.pageGap = 18.6
        everything.lineHeightScale = 1.7
        everything.letterSpacingEm = 0.05
        var pins: [Pin] = []
        for (name, settings) in [("scale", slider), ("insets", margins), ("all", everything)] {
            for (label, viewport, columnMode) in [
                ("single", viewports[0], EPUBColumnMode.single),
                ("double", CGSize(width: 1280.4, height: 799.9), EPUBColumnMode.double),
            ] {
                var settings = settings
                settings.columnMode = columnMode
                let metrics = EPUBScreenMetrics(viewportSize: viewport, settings: settings)
                XCTAssertEqual(metrics.cacheKey, metrics.censusOptionsJSON)
                let prefix = "number/\(name)/\(label)"
                pins.append(Pin(name: prefix + "/size", value: describe(metrics)))
                pins.append(Pin(name: prefix + "/key", value: metrics.cacheKey))
                pins.append(Pin(name: prefix + "/themed",
                                value: metrics.themedOptionsJSON(isDark: true), digested: true))
                // 基底 JSON を読み直して書く経路も、同じ書式を保つ
                let plan = EPUBScreenMetrics.setupPlan(
                    optionsJSON: metrics.cacheKey, applying: .auto)
                pins.append(Pin(
                    name: prefix + "/plan",
                    value: "\(plan.contentSize.width)x\(plan.contentSize.height) "
                        + plan.optionsJSON))
            }
        }
        // スライダーの全域を 0.01 刻みで通す
        var sweep = ""
        for step in 50...300 {
            var settings = EPUBReaderSettings()
            settings.fontScale = Double(step) / 100
            sweep += EPUBScreenMetrics(viewportSize: viewports[1], settings: settings).cacheKey + "\n"
        }
        pins.append(Pin(name: "number/scale/sweep", value: sweep, digested: true))
        return pins
    }

    /// 広さの無い画面。ウインドウに載る前や極端に小さい窓で現れ、内容寸法は 1 に丸める。
    /// optionsJSON の "{}" への退避は、直列化が例外ではなく失敗を返したときだけのもので、
    /// 有限の設定からは起きない(非有限の値は NSJSONSerialization が例外にする)。
    /// ここでは "{}" を受け取った側の計画だけを固定する。
    private static func degeneratePins() -> [Pin] {
        var pins: [Pin] = []
        let typography = variants[1]
        XCTAssertEqual(typography.name, "typography")
        for (label, viewport) in [
            ("zero", CGSize.zero),
            ("inside-insets", CGSize(width: 60, height: 50)),
            ("subpixel", CGSize(width: 0.5, height: 0.25)),
            ("no-height", CGSize(width: 1440, height: 0)),
        ] {
            for columnMode in columnModes {
                var settings = typography.settings
                settings.columnMode = columnMode
                let metrics = EPUBScreenMetrics(viewportSize: viewport, settings: settings)
                let prefix = "degenerate/\(label)/\(columnMode)"
                pins.append(Pin(name: prefix + "/size", value: describe(metrics)))
                pins.append(Pin(name: prefix + "/key", value: metrics.cacheKey))
                for fullViewport in [false, true] {
                    let plan = EPUBScreenMetrics.setupPlan(
                        optionsJSON: metrics.cacheKey, applying: .both, fullViewport: fullViewport)
                    pins.append(Pin(
                        name: prefix + "/plan" + (fullViewport ? "-full" : ""),
                        value: "\(plan.contentSize.width)x\(plan.contentSize.height) "
                            + plan.optionsJSON,
                        digested: true))
                }
            }
        }
        for flow in [RenditionFlow.auto, .scrolledDoc] {
            let plan = EPUBScreenMetrics.setupPlan(optionsJSON: "{}", applying: .both, flow: flow)
            pins.append(Pin(
                name: "plan/empty/\(flow.rawValue)",
                value: "\(plan.contentSize.width)x\(plan.contentSize.height) " + plan.optionsJSON))
        }
        return pins
    }

    /// 注入する CSS。
    private static func cssPins() -> [Pin] {
        var pins: [Pin] = []
        for variant in variants {
            let settings = variant.settings
            let full = variant.name == "default"
            pins.append(Pin(name: "css/\(variant.name)/layout", value: settings.layoutAffectingCSS()))
            pins.append(Pin(name: "css/\(variant.name)/font", value: settings.defaultFontCSS()))
            for isDark in [false, true] {
                for contrast in [false, true] {
                    for differentiates in [false, true] {
                        let css = settings.composedUserCSS(
                            isDark: isDark, increaseContrast: contrast,
                            differentiateWithoutColor: differentiates)
                        let colors = settings.effectiveColors(
                            isDark: isDark, increaseContrast: contrast)
                        let name = "css/\(variant.name)/\(isDark ? "dark" : "light")"
                            + (contrast ? "+contrast" : "") + (differentiates ? "+differentiate" : "")
                        pins.append(Pin(
                            name: name,
                            value: "\(colors.background) \(colors.text ?? "-")\n" + css,
                            digested: !(full && !contrast && !differentiates)))
                    }
                }
            }
        }
        return pins
    }

    // MARK: - 項目ごとの setup

    /// 各 spine 項目の役割。番号は itemBook() の並びと一致する。
    private enum Item: Int, CaseIterable {
        case vertical, imageOnly, horizontalSpreadNone, fixedLayout, scrolledDoc
        case imageSpine, spreadBoth
        // 1 つの連続スクロールの群。表示できない章の setup は失敗し、census が
        // そこで打ち切られるので、HTML の章は最後に置く
        case continuousChapter, continuousFixed, continuousMissing, continuousHTML
    }

    /// setup の作り方が分かれる項目を 1 冊に並べる。
    private static func itemBook(rightToLeft: Bool = false) throws -> EPUBPublication {
        let xhtml = "application/xhtml+xml"
        let items: [(href: String, type: String, properties: String)] = [
            ("text/c0.xhtml", xhtml, ""),
            ("text/c1.xhtml", xhtml, ""),
            ("text/c2.xhtml", xhtml, "rendition:spread-none"),
            ("text/c3.xhtml", xhtml, "rendition:layout-pre-paginated"),
            ("text/c4.xhtml", xhtml, "rendition:flow-scrolled-doc"),
            ("images/page.png", "image/png", ""),
            ("text/c6.xhtml", xhtml, "rendition:spread-both"),
            ("text/c7.xhtml", xhtml, "rendition:flow-scrolled-continuous"),
            ("text/c8.xhtml", xhtml,
             "rendition:flow-scrolled-continuous rendition:layout-pre-paginated"),
            ("text/missing.xhtml", xhtml, "rendition:flow-scrolled-continuous"),
            ("text/c10.html", "text/html", "rendition:flow-scrolled-continuous"),
        ]
        let manifest = items.enumerated().map {
            "<item id=\"c\($0.offset)\" href=\"\($0.element.href)\" media-type=\"\($0.element.type)\"/>"
        }.joined()
        let spine = items.enumerated().map {
            "<itemref idref=\"c\($0.offset)\" properties=\"\($0.element.properties)\"/>"
        }.joined()
        let opf = """
            <?xml version="1.0" encoding="UTF-8"?>
            <package xmlns="http://www.idpf.org/2007/opf" version="3.0" unique-identifier="uid">
              <metadata xmlns:dc="http://purl.org/dc/elements/1.1/">
                <dc:identifier id="uid">urn:uuid:setup-options-pinning</dc:identifier>
                <dc:title>Setup options</dc:title><dc:language>ja</dc:language>
                <meta property="dcterms:modified">2026-12-22T00:00:00Z</meta>
              </metadata>
              <manifest>\(manifest)</manifest>
              <spine\(rightToLeft ? " page-progression-direction=\"rtl\"" : "")>\(spine)</spine>
            </package>
            """
        func page(_ body: String, writingMode: String = "horizontal-tb") -> Data {
            Data(("<html xmlns=\"http://www.w3.org/1999/xhtml\"><head><title>t</title>"
                + "<meta name=\"viewport\" content=\"width=400, height=1280\"/>"
                + "<style>html{writing-mode:\(writingMode)}</style></head>"
                + "<body>\(body)</body></html>").utf8)
        }
        let text = "<p>" + String(repeating: "本文。", count: 40) + "</p>"
        return try EPUBFixtures.publication([
            ("mimetype", Data("application/epub+zip".utf8)),
            ("META-INF/container.xml", Data(EPUBFixtures.containerXML.utf8)),
            ("OEBPS/package.opf", Data(opf.utf8)),
            ("OEBPS/text/c0.xhtml", page(text, writingMode: "vertical-rl")),
            ("OEBPS/text/c1.xhtml", page("<img src=\"../images/page.png\"/>")),
            ("OEBPS/text/c2.xhtml", page(text)),
            ("OEBPS/text/c3.xhtml", page(text)),
            ("OEBPS/text/c4.xhtml", page(text)),
            ("OEBPS/images/page.png", EPUBFixtures.tinyPNG),
            ("OEBPS/text/c6.xhtml", page(text)),
            ("OEBPS/text/c7.xhtml", page(text)),
            ("OEBPS/text/c8.xhtml", page(text)),
            ("OEBPS/text/c10.html", page(text)),
        ], name: "washi-setup-options-pinning")
    }

    /// 本ごとの UUID のホスト名と文書の世代印だけを置き換える
    private static func normalized(_ json: String) -> String {
        json.replacingOccurrences(
            of: "washi-epub:\\\\/\\\\/[0-9a-f-]{36}\\\\/", with: "washi-epub:\\\\/\\\\/HOST\\\\/",
            options: .regularExpression)
            .replacingOccurrences(
                of: "\"documentToken\":\"g[0-9]+\"", with: "\"documentToken\":\"TOKEN\"",
                options: .regularExpression)
    }

    /// 項目ごとの setup を固定する設定。basic の userCSS は、実 WebKit の試験で
    /// 他のテストの残した WebView の setup と見分ける印を兼ねる。
    private static let marker = "setup-options-pin"
    private static var itemVariants: [(name: String, settings: EPUBReaderSettings)] {
        var basic = EPUBReaderSettings()
        basic.userCSS = "/* \(marker) */"
        return [("basic", basic)] + variants.filter { $0.name != "default" }
    }

    /// 縦長の画面に 1 ページずつ置く設定。
    private static var portraitVariant: (name: String, settings: EPUBReaderSettings) {
        var settings = itemVariants[0].settings
        settings.columnMode = .single
        return ("portrait", settings)
    }

    private static func itemMetrics(_ settings: EPUBReaderSettings, for book: EPUBPublication,
                                    viewport: CGSize = viewports[1]) -> EPUBScreenMetrics {
        // EPUBScreenAtlas.screenPlan / thumbnail と EPUBReaderView.censusScreenMetrics の基底
        EPUBScreenMetrics(viewportSize: viewport, settings: settings)
            .applyingRenditionSpread(book.metadata.rendition.spread)
            .applyingRenditionFlow(book.metadata.rendition.flow)
    }

    /// census(EPUBPaginationCensus.measureItem)とサムネイル
    /// (EPUBScreenThumbnailRenderer.render)が項目ごとに作る setup JSON。
    /// 合成の順序をここに写しているので、実際に WebKit へ送る文字列との一致は
    /// testCensusAndThumbnailsSendPinnedSetupToWebKit が確かめる。
    private static func offscreenPins() throws -> [Pin] {
        let portrait = portraitVariant
        return try offscreenPins(itemBook(), itemVariants, viewport: viewports[1])
            + offscreenPins(itemBook(), [portrait], viewport: viewports[2])
            + offscreenPins(itemBook(rightToLeft: true),
                            [("rtl", itemVariants[0].settings)], viewport: viewports[1])
    }

    private static func offscreenPins(
        _ book: EPUBPublication, _ variants: [(name: String, settings: EPUBReaderSettings)],
        viewport: CGSize
    ) throws -> [Pin] {
        let handler = EPUBSchemeHandler(publication: book)
        XCTAssertEqual(book.readingOrder.count, Item.allCases.count)
        var pins: [Pin] = []
        for variant in variants {
            let metrics = itemMetrics(variant.settings, for: book, viewport: viewport)
            let full = variant.name == "basic"
            for index in book.readingOrder.indices {
                let entry = book.readingOrder[index]
                let flow = book.renderingFlow(at: index)
                func plan(_ json: String) -> (optionsJSON: String, contentSize: CGSize) {
                    EPUBScreenMetrics.setupPlan(
                        optionsJSON: json,
                        applying: book.package.effectiveSpread(for: entry.itemRef), flow: flow,
                        fullViewport: EPUBScreenMetrics.fillsViewport(book, spineIndex: index))
                }
                // 固定レイアウト(スクロールしないもの)は setup を呼ばない
                if index == Item.fixedLayout.rawValue { continue }
                let census = plan(metrics.censusOptionsJSON)
                let censusJSON = EPUBPaginationCensus.setupJSON(
                    omittingPrintPageMarkers: EPUBScrollDocument.options(
                        census.optionsJSON, publication: book, index: index,
                        handler: handler, onlyItem: true))
                pins.append(Pin(
                    name: "item/\(variant.name)/\(index)/census",
                    value: "\(census.contentSize.width)x\(census.contentSize.height) "
                        + normalized(censusJSON),
                    digested: !full))
                for isDark in [false, true] {
                    let themed = plan(metrics.themedOptionsJSON(isDark: isDark))
                    let json = EPUBScrollDocument.options(
                        themed.optionsJSON, publication: book, index: index, handler: handler)
                    pins.append(Pin(
                        name: "item/\(variant.name)/\(index)/thumbnail-\(isDark ? "dark" : "light")",
                        value: "\(themed.contentSize.width)x\(themed.contentSize.height) "
                            + normalized(json),
                        digested: !full || !isDark))
                }
            }
        }
        return pins
    }

    /// リーダーが表示中の項目へ渡す setup JSON。sortedKeys なしで直列化されて鍵の
    /// 順序が実行ごとに変わるので、鍵の順だけをそろえて固定する。
    private static func readerPins() async throws -> [Pin] {
        try await readerPins(itemBook(), itemVariants, viewport: viewports[1])
            + readerPins(itemBook(), [portraitVariant], viewport: viewports[2])
            + readerPins(itemBook(rightToLeft: true),
                         [("rtl", itemVariants[0].settings)], viewport: viewports[1])
    }

    private static func readerPins(
        _ book: EPUBPublication, _ variants: [(name: String, settings: EPUBReaderSettings)],
        viewport: CGSize
    ) async throws -> [Pin] {
        // 判定済みにしておくと、読み込みと同時に画像項目の版面が決まる
        for index in book.readingOrder.indices { _ = book.isSingleImageItem(atSpineIndex: index) }
        let view = EPUBReaderView(frame: NSRect(origin: .zero, size: viewport))
        view.accessibilityIncreaseContrastOverride = false
        view.accessibilityDifferentiateWithoutColorOverride = false
        view.networkLockdown = NetworkLockdownRuleList(compile: { throw URLError(.unknown) })
        await view.networkLockdown.prepare()
        let navigation = try makeNavigationTokenForTest()
        view.spineLoadHandler = { _ in navigation }
        defer { view.unload() }
        var pins: [Pin] = []
        for variant in variants {
            for theme in [EPUBReaderTheme.light, .dark] {
                var settings = variant.settings
                settings.theme = theme
                settings.handlesKeyboardNavigation = theme == .light
                view.settings = settings
                view.load(publication: book)
                for item in Item.allCases
                where item != .continuousMissing && item != .continuousHTML {
                    view.loadSpineItem(at: item.rawValue, target: .start)
                    XCTAssertEqual(view.currentSpineIndex, item.rawValue)
                    XCTAssertEqual(view.isImageOnlyItem,
                                   item == .imageOnly || item == .imageSpine)
                    let options = try JSONSerialization.jsonObject(
                        with: Data(view.setupOptionsJSON().utf8))
                    let sorted = try JSONSerialization.data(
                        withJSONObject: options, options: [.sortedKeys])
                    pins.append(Pin(
                        name: "item/\(variant.name)/\(item.rawValue)/reader-"
                            + (theme == .dark ? "dark" : "light"),
                        value: normalized(String(decoding: sorted, as: UTF8.self)),
                        digested: !(variant.name == "basic" && theme == .light)))
                }
            }
        }
        return pins
    }

    // MARK: - 照合

    private nonisolated static func digest(_ value: String) -> String {
        "sha256:" + SHA256.hash(data: Data(value.utf8))
            .map { String(format: "%02x", $0) }.joined()
    }

    private func assertPinned(_ pins: [Pin], file: StaticString = #filePath, line: UInt = #line) {
        for pin in pins {
            let expected = SetupOptionsPins.values[pin.name]
            guard expected != pin.stored else { continue }
            XCTFail("\(pin.name) が固定値と違う\n期待: \(expected ?? "(なし)")\n実際: \(pin.stored)"
                + (pin.digested ? "\n全文: \(pin.value.prefix(20_000))" : ""),
                file: file, line: line)
        }
    }

    func testMetricsKeysAndSizesArePinned() {
        assertPinned(Self.metricsPins())
    }

    func testNumberFormattingOfKeysIsPinned() {
        assertPinned(Self.numberPins())
    }

    func testKeysOfDegenerateViewportsArePinned() {
        assertPinned(Self.degeneratePins())
    }

    func testSetupPlansArePinned() {
        assertPinned(Self.planPins())
    }

    func testGeneratedCSSIsPinned() {
        assertPinned(Self.cssPins())
    }

    func testOffscreenItemSetupIsPinned() throws {
        assertPinned(try Self.offscreenPins())
    }

    func testReaderItemSetupIsPinned() async throws {
        assertPinned(try await Self.readerPins())
    }

    /// 対象を減らして素通りしないよう、固定値と対象の名前が過不足なく一致すること。
    func testEveryPinHasACounterpart() async throws {
        // 一つの式で連結すると、Swift 6.0〜6.2 の型検査が時間切れになる(macos-15 の CI)。
        var pins: [Pin] = Self.metricsPins()
        pins += Self.numberPins()
        pins += Self.degeneratePins()
        pins += Self.planPins()
        pins += Self.cssPins()
        pins += try Self.offscreenPins()
        pins += try await Self.readerPins()
        if let path = ProcessInfo.processInfo.environment["WASHI_RECORD_SETUP_PINS"] {
            try Self.fixtureSource(pins).write(
                to: URL(fileURLWithPath: path), atomically: true, encoding: .utf8)
        }
        XCTAssertEqual(Set(pins.map(\.name)).count, pins.count, "名前が重複している")
        XCTAssertEqual(pins.map(\.name).sorted(), SetupOptionsPins.values.keys.sorted())
    }

    private static func fixtureSource(_ pins: [Pin]) -> String {
        func literal(_ value: String) -> String {
            value.contains("\n") || value.contains("\"##")
                ? value.debugDescription : "##\"\(value)\"##"
        }
        let entries = pins.sorted { $0.name < $1.name }
            .map { "        \"\($0.name)\":\n            \(literal($0.stored)),\n" }.joined()
        return """
            /// Washi-6ui: SetupOptionsPinningTests の期待値。手で編集しない
            /// (書き出し方は SetupOptionsPinningTests の説明を参照)。
            enum SetupOptionsPins {
                static let values: [String: String] = [

            """ + entries + "    ]\n}\n"
    }

    // MARK: - 実 WebKit へ送る文字列

    /// census とサムネイルが実際に __washi.setup へ渡す JSON と WebView の大きさが、
    /// 項目ごとの固定値と同じであること。上の合成が実装とずれたら、ここで分かる。
    func testCensusAndThumbnailsSendPinnedSetupToWebKit() async throws {
        let book = try Self.itemBook()
        let variant = try XCTUnwrap(Self.itemVariants.first)
        XCTAssertEqual(variant.name, "basic")
        let metrics = Self.itemMetrics(variant.settings, for: book)
        // 送る順を spine の順に決めるため、1 つの WebView だけで測る
        let census = EPUBPaginationCensus(maximumWorkers: 1)
        defer { census.invalidate() }
        let atlas = EPUBScreenAtlas(publication: book)
        defer { atlas.invalidate() }
        let recorder = try SetupCallRecorder(marker: Self.marker)
        defer { recorder.stop() }

        let outcome = await census.measure(
            publication: book, optionsJSON: metrics.censusOptionsJSON,
            contentSize: metrics.contentSize, resuming: [])
        guard !outcome.counts.isEmpty else {
            return try failOrSkipIfWebKitUnavailable()
        }
        // 固定レイアウトと欠落した項目は読み込まずに 1 ページと数える
        let measured = Item.allCases.filter { $0 != .fixedLayout && $0 != .continuousMissing }
        assertSent(recorder.take(), matches: measured.map { "item/basic/\($0.rawValue)/census" })

        let drawn = measured.filter { $0 != .continuousHTML }
        for item in drawn {
            let image = await atlas.thumbnail(
                spineIndex: item.rawValue, pageInItem: 0, metrics: metrics,
                isDark: true, maxPixelSize: 64)
            // 群に表示できない章があるので、連続スクロールの画像は描けなくてよい
            if item.rawValue < Item.continuousChapter.rawValue {
                XCTAssertNotNil(image, "\(item)")
            }
        }
        assertSent(recorder.take(),
                   matches: drawn.map { "item/basic/\($0.rawValue)/thumbnail-dark" })
    }

    private func assertSent(_ calls: [(size: CGSize, json: String)], matches names: [String],
                            file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(calls.count, names.count, "setup の回数", file: file, line: line)
        assertPinned(zip(calls, names).map { call, name in
            Pin(name: name, value: "\(call.size.width)x\(call.size.height) "
                + Self.normalized(call.json))
        }, file: file, line: line)
    }
}

/// WKWebView の JavaScript 呼び出しを横取りして、__washi.setup の引数を記録する。
/// 呼び出しはそのまま WebKit へ渡す。本体に観測点を足さずに、画面外の描画が
/// 組み立てた文字列そのものを確かめるための道具。
@MainActor
private final class SetupCallRecorder {
    private typealias Completion = AnyObject
    private typealias Function = @convention(c) (
        WKWebView, Selector, NSString, NSDictionary?, WKFrameInfo?, WKContentWorld, Completion?
    ) -> Void

    private var calls: [(size: CGSize, json: String)] = []
    private let method: Method
    private let original: IMP

    init(marker: String) throws {
        let selector = NSSelectorFromString(
            "callAsyncJavaScript:arguments:inFrame:inContentWorld:completionHandler:")
        let method = try XCTUnwrap(class_getInstanceMethod(WKWebView.self, selector))
        self.method = method
        original = method_getImplementation(method)
        let callOriginal = unsafeBitCast(original, to: Function.self)
        let block: @convention(block) (
            WKWebView, NSString, NSDictionary?, WKFrameInfo?, WKContentWorld, Completion?
        ) -> Void = { [weak self] webView, body, arguments, frame, world, completion in
            MainActor.assumeIsolated {
                self?.record(body as String, in: webView, marker: marker)
            }
            callOriginal(webView, selector, body, arguments, frame, world, completion)
        }
        method_setImplementation(method, imp_implementationWithBlock(block))
    }

    private func record(_ body: String, in webView: WKWebView, marker: String) {
        let prefix = "return __washi.setup("
        let suffix = ");"
        guard body.hasPrefix(prefix), body.hasSuffix(suffix), body.contains(marker) else { return }
        calls.append((webView.frame.size,
                      String(body.dropFirst(prefix.count).dropLast(suffix.count))))
    }

    func take() -> [(size: CGSize, json: String)] {
        defer { calls = [] }
        return calls
    }

    func stop() {
        method_setImplementation(method, original)
    }
}
