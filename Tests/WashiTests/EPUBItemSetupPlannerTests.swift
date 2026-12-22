import XCTest
@testable import Washi

/// Washi-6ui: census とサムネイルが項目ごとの setup を導く入口。使い回しても、
/// 組み合わせごとに毎回導いたときと 1 バイトも違わないこと。
@MainActor
final class EPUBItemSetupPlannerTests: XCTestCase {
    private static let spreads: [RenditionSpread] = [.auto, .none, .landscape, .both]
    private static let flows: [RenditionFlow] = [
        .auto, .paginated, .scrolledDoc, .scrolledContinuous,
    ]

    /// 基底にする metrics。余白は整数と、2 進で割り切れない小数の両方を通す
    private func bases() -> [EPUBScreenMetrics] {
        var plain = EPUBReaderSettings()
        plain.userCSS = "p { margin: 0; } /* 利用者 </style> */"
        var fractional = plain
        fractional.fontScale = 1.1
        fractional.pageGap = 18.6
        fractional.insets = EPUBReaderInsets(top: 12.3, left: 21.7, bottom: 0.1, right: 66.3)
        fractional.spreadInsets = EPUBReaderInsets(top: 5.55, left: 61.9, bottom: 7.77, right: 48.2)
        fractional.allowsScriptedContent = true
        return [plain, fractional].flatMap { settings in
            [EPUBColumnMode.auto, .single, .double].flatMap { columnMode in
                [CGSize(width: 600, height: 800), CGSize(width: 1_280.4, height: 799.9)].map {
                    var settings = settings
                    settings.columnMode = columnMode
                    return EPUBScreenMetrics(viewportSize: $0, settings: settings)
                }
            }
        }
    }

    func testReusedPlansMatchAFreshDerivation() {
        for metrics in bases() {
            for json in [metrics.cacheKey, metrics.themedOptionsJSON(isDark: true)] {
                for omitsMarkers in [false, true] {
                    let planner = EPUBItemSetupPlanner(
                        optionsJSON: json, omitsPrintPageMarkers: omitsMarkers)
                    var combinations: [(RenditionSpread, RenditionFlow, Bool)] = []
                    for spread in Self.spreads {
                        for flow in Self.flows {
                            for full in [false, true] { combinations.append((spread, flow, full)) }
                        }
                    }
                    // 2 周目は逆順に尋ね、別の組み合わせの答えを返していないことも見る
                    for (spread, flow, full) in combinations + combinations.reversed() {
                        let derived = EPUBScreenMetrics.setupPlan(
                            optionsJSON: json, applying: spread, flow: flow, fullViewport: full)
                        let expected = EPUBItemSetupPlanner.Plan(
                            optionsJSON: omitsMarkers
                                ? EPUBPaginationCensus.setupJSON(
                                    omittingPrintPageMarkers: derived.optionsJSON)
                                : derived.optionsJSON,
                            contentSize: derived.contentSize)
                        XCTAssertEqual(
                            planner.plan(spread: spread, flow: flow, fullViewport: full,
                                         fallbackSize: CGSize(width: 1, height: 1)),
                            expected, "\(spread) \(flow) \(full)")
                    }
                }
            }
        }
    }

    /// census は印刷ページ境界を省く印を、章の一覧より先に載せる。後から載せていた
    /// ときと同じ文字列になること(小数の寸法も含む)。
    func testContinuousItemsKeepTheSameSetupString() throws {
        var entries = EPUBFixtures.reflowSpreadEntries(renditionSpread: .auto, bodyHTML: "<p>本文</p>")
        entries = try EPUBFixtures.replacing(
            entries, in: "OEBPS/package.opf", of: "<itemref idref=\"c\"/>",
            with: "<itemref idref=\"c\" properties=\"rendition:flow-scrolled-continuous\"/>"
                + "<itemref idref=\"c\" properties=\"rendition:flow-scrolled-continuous "
                + "rendition:layout-pre-paginated\"/>")
        entries = try EPUBFixtures.replacing(
            entries, in: "OEBPS/text/c.xhtml", of: "<meta charset=\"UTF-8\"/>",
            with: "<meta charset=\"UTF-8\"/><meta name=\"viewport\" content=\"width=400.1, height=1280.7\"/>")
        let book = try EPUBFixtures.publication(entries)
        let handler = EPUBSchemeHandler(publication: book)
        XCTAssertEqual(book.readingOrder.count, 2)
        for metrics in bases() {
            let planner = EPUBItemSetupPlanner(
                optionsJSON: metrics.cacheKey, omitsPrintPageMarkers: true)
            for index in book.readingOrder.indices {
                XCTAssertEqual(book.renderingFlow(at: index), .scrolledContinuous)
                let full = EPUBScreenMetrics.fillsViewport(book, spineIndex: index)
                XCTAssertEqual(full, index == 1)
                let markersLast = EPUBPaginationCensus.setupJSON(
                    omittingPrintPageMarkers: EPUBScrollDocument.options(
                        EPUBScreenMetrics.setupPlan(
                            optionsJSON: metrics.cacheKey, applying: .auto,
                            flow: .scrolledContinuous, fullViewport: full).optionsJSON,
                        publication: book, index: index, handler: handler, onlyItem: true))
                let plan = planner.plan(
                    spread: .auto, flow: .scrolledContinuous, fullViewport: full,
                    fallbackSize: metrics.contentSize)
                let setup = EPUBScrollDocument.options(
                    plan.optionsJSON, publication: book, index: index, handler: handler,
                    onlyItem: true)
                XCTAssertEqual(setup, markersLast)
                XCTAssertTrue(setup.contains("continuousItems"))
                if index == 1 { XCTAssertTrue(setup.contains("400.1"), setup) }
            }
        }
    }

    /// 項目の宣言と、判定済みの画像項目だけで決まるときは、メイン actor を離れずに計画する。
    /// サムネイルは同じ項目の画面を続けて描くので、2 枚目からはこの経路になる。
    func testKnownItemsArePlannedWithoutLeavingTheMainActor() async throws {
        var entries = EPUBFixtures.imagePageEntries(bodyHTML: "<img src=\"../images/page.png\"/>")
        entries = try EPUBFixtures.replacing(
            entries, in: "OEBPS/package.opf", of: "<itemref idref=\"c\"/>",
            with: ["", "rendition:flow-scrolled-doc", "rendition:flow-scrolled-continuous",
                   "rendition:layout-pre-paginated",
                   "rendition:layout-pre-paginated rendition:flow-scrolled-continuous"]
                .map { "<itemref idref=\"c\" properties=\"\($0)\"/>" }.joined())
        let book = try EPUBFixtures.publication(entries)
        let metrics = EPUBScreenMetrics(
            viewportSize: CGSize(width: 900, height: 700), settings: EPUBReaderSettings())
        let planner = EPUBItemSetupPlanner(optionsJSON: metrics.cacheKey)

        @MainActor final class Progress { var isPlanned = false }
        /// 計画を待つあいだに、メイン actor の別の仕事が割り込んだか
        func yieldsWhilePlanning(_ index: Int) async -> Bool {
            let progress = Progress()
            let other = Task { @MainActor in !progress.isPlanned }
            let plan = await planner.plan(
                forSpineIndex: index, of: book, fallbackSize: metrics.contentSize)
            progress.isPlanned = true
            let full = EPUBScreenMetrics.fillsViewport(book, spineIndex: index)
            XCTAssertEqual(full, [true, false, false, true, true][index], "spine \(index)")
            XCTAssertEqual(plan.contentSize == CGSize(width: 900, height: 700), full)
            return await other.value
        }
        XCTAssertNil(book.cachedSingleImageItem(atSpineIndex: 0))
        _ = await yieldsWhilePlanning(0)
        XCTAssertEqual(book.cachedSingleImageItem(atSpineIndex: 0), true)
        for index in book.readingOrder.indices {
            let yielded = await yieldsWhilePlanning(index)
            XCTAssertFalse(yielded, "spine \(index)")
        }
    }

    /// 寸法を導けない基底 JSON では、要求ごとの寸法をそのまま使う(前の要求の寸法を
    /// 使い回さない)。
    func testUnderivableSizeFallsBackPerRequest() {
        for json in ["not json", "{}", #"{"engine":4,"height":0,"width":600}"#] {
            let planner = EPUBItemSetupPlanner(optionsJSON: json)
            for size in [CGSize(width: 320, height: 480), CGSize(width: 800, height: 600)] {
                XCTAssertEqual(
                    planner.plan(spread: .auto, flow: .auto, fullViewport: false,
                                 fallbackSize: size).contentSize, size, json)
            }
            XCTAssertFalse(planner.allowsScriptedContent)
        }
        let legacy = EPUBItemSetupPlanner(optionsJSON: #"{"height":500,"width":600}"#)
        XCTAssertEqual(
            legacy.plan(spread: .auto, flow: .auto, fullViewport: false,
                        fallbackSize: CGSize(width: 1, height: 1)).contentSize,
            CGSize(width: 600, height: 500))
    }

    /// 著者スクリプトの許可は基底 JSON だけで決まり、どの項目の計画でも変わらない。
    func testScriptPermissionComesFromTheBaseOptions() {
        for allows in [false, true] {
            var settings = EPUBReaderSettings()
            settings.allowsScriptedContent = allows
            let metrics = EPUBScreenMetrics(
                viewportSize: CGSize(width: 900, height: 700), settings: settings)
            let planner = EPUBItemSetupPlanner(optionsJSON: metrics.cacheKey)
            XCTAssertEqual(planner.allowsScriptedContent, allows)
            let plan = planner.plan(spread: .both, flow: .scrolledDoc, fullViewport: true,
                                    fallbackSize: .zero)
            XCTAssertEqual(
                EPUBScreenMetrics.allowsScriptedContent(in: plan.optionsJSON), allows)
        }
    }
}
