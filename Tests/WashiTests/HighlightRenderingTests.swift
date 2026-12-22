import AppKit
import XCTest
@testable import Washi
@testable import WashiCore

/// 実際に本を開き、CSS Custom Highlight API へ登録されるところまで見る。
@MainActor
final class HighlightRenderingTests: XCTestCase {
    func testHighlightsAreRegisteredForTheVisibleItem() async throws {
        let body = (0..<60).map { "<p>本文の段落 \($0) です。検証用の文章。</p>" }
            .joined()
        let publication = try EPUBFixtures.singleSpine(bodyHTML: body, name: "washi-highlight")
        let view = EPUBReaderView(frame: NSRect(x: 0, y: 0, width: 480, height: 360))
        let window = makeOffscreenWindow(containing: view, ignoresMouseEvents: false)
        window.makeKeyAndOrderFront(nil)
        defer { window.contentView = nil; window.orderOut(nil) }

        view.load(publication: publication)
        for _ in 0..<300 where view.pageCountInItem <= 1 {
            try await Task.sleep(for: .milliseconds(20))
        }
        XCTAssertGreaterThan(view.pageCountInItem, 1)

        view.highlights = [
            EPUBHighlight(id: "a", spineIndex: 0, utf16Offset: 5, utf16Length: 8,
                          style: .yellow),
            EPUBHighlight(id: "b", spineIndex: 0, utf16Offset: 40, utf16Length: 6,
                          style: .green, note: "メモ"),
            // 別の項目のものは描かない
            EPUBHighlight(id: "c", spineIndex: 5, utf16Offset: 0, utf16Length: 3),
        ]
        try await Task.sleep(for: .milliseconds(400))

        let registered = try await view.evaluateForTest(
            "return CSS.highlights ? Array.from(CSS.highlights.keys()).sort() : [];")
        let keys = try XCTUnwrap(registered as? [String])
        XCTAssertEqual(keys, ["washi-hl-green", "washi-hl-yellow"],
                       "登録された見た目が期待と違う: \(keys)")

        // 空にすると解除される
        view.highlights = []
        try await Task.sleep(for: .milliseconds(300))
        let cleared = try await view.evaluateForTest(
            "return CSS.highlights ? CSS.highlights.size : -1;")
        XCTAssertEqual(cleared as? Int, 0, "解除されていない")
    }

    // MARK: - 読み込みをまたぐハイライト(Washi-6ui)

    /// 表示中の文書(連続スクロールでは現在の章)に登録された見た目の名前。
    private func registeredHighlights(in view: EPUBReaderView) async throws -> [String] {
        let value = try await view.evaluateForTest("""
            const document = __washi.activeDocument ? __washi.activeDocument() : window.document;
            const registry = document.defaultView.CSS.highlights;
            return registry ? Array.from(registry.keys()).sort() : [];
            """)
        return try XCTUnwrap(value as? [String])
    }

    /// ハイライト用の style 要素が文書に入っているか。
    private func hasHighlightStyle(in view: EPUBReaderView) async throws -> Bool {
        let value = try await view.evaluateForTest(
            "return document.getElementById('washi-highlights') !== null;")
        return try XCTUnwrap(value as? Bool)
    }

    /// 項目 `index` の表示と、予約済みの再ページ割りが終わるまで待つ。章をまたぐ移動だけでは
    /// 再ページ割りは起きないので、移動後のハイライトは読み込みの経路で送られたものになる。
    private func waitUntilSettled(_ view: EPUBReaderView, at index: Int,
                                  file: StaticString = #filePath, line: UInt = #line) async {
        func isShown() async -> Bool {
            await waitUntil(timeout: .seconds(30)) {
                view.currentSpineIndex == index && !view.spineLoad.isLoadingSpineItem
                    && !view.spineLoad.isSettingUp && !view.repagination.pendingRepaginate
                    && (try? view.firstWebView().alphaValue) == 1
            }
        }
        var settled = await isShown()
        if let work = view.repagination.repaginateWork {
            await work.value
            settled = await isShown()
        }
        XCTAssertTrue(settled, "項目 \(index) の表示が落ち着かない", file: file, line: line)
    }

    private func highlight(_ id: String, spine: Int, _ style: EPUBHighlight.Style) -> EPUBHighlight {
        EPUBHighlight(id: id, spineIndex: spine, utf16Offset: 0, utf16Length: 2, style: style)
    }

    /// 次の章のハイライトは、章をまたいで移動しただけで描かれる
    /// (highlights の説明どおり、設定し直しや再ページ割りを要しない)。
    func testHighlightsAreDrawnAfterMovingToAnotherItem() async throws {
        try await withSettledReader(publication: try spineTransitionPublication()) { view, _ in
            await waitUntilSettled(view, at: 0)
            view.highlights = [highlight("a", spine: 0, .yellow), highlight("b", spine: 1, .green)]
            let first = try await registeredHighlights(in: view)
            XCTAssertEqual(first, ["washi-hl-yellow"])

            view.go(to: EPUBLocator(spineIndex: 1, progression: 0))
            await waitUntilSettled(view, at: 1)
            let second = try await registeredHighlights(in: view)
            XCTAssertEqual(second, ["washi-hl-green"], "移動先の章のハイライトが描かれない")

            // ページ送りで章の境界を戻っても同じ
            view.goBackward()
            await waitUntilSettled(view, at: 0)
            let back = try await registeredHighlights(in: view)
            XCTAssertEqual(back, ["washi-hl-yellow"], "戻った章のハイライトが描かれない")
        }
    }

    /// 開く前に設定したハイライトは、最初の章から描かれる。
    func testHighlightsAssignedBeforeLoadingAreDrawn() async throws {
        try await withSettledReader(
            publication: try spineTransitionPublication(),
            configure: { $0.highlights = [self.highlight("a", spine: 0, .pink)] }
        ) { view, _ in
            await waitUntilSettled(view, at: 0)
            let keys = try await registeredHighlights(in: view)
            XCTAssertEqual(keys, ["washi-hl-pink"])
        }
    }

    /// 連続スクロールの文書を途中の章から開いても、その章のハイライトが描かれる。
    func testHighlightsAreDrawnInContinuousScroll() async throws {
        let harness = ScrollReaderHarness()
        defer { harness.close() }
        let reader = harness.reader
        reader.highlights = [highlight("a", spine: 0, .yellow), highlight("b", spine: 1, .blue)]
        try await harness.load(
            scrollPublication(flow: "scrolled-continuous",
                              modes: ["horizontal-tb", "horizontal-tb", "horizontal-tb"]),
            at: EPUBLocator(spineIndex: 1, progression: 0))
        await waitUntilSettled(reader, at: 1)
        let keys = try await registeredHighlights(in: reader)
        XCTAssertEqual(keys, ["washi-hl-blue"])
    }

    /// 描くハイライトが無い文書には何も送らず、style 要素も足さない。一度描いた文書では、
    /// 空にしたことを送って解除する。
    func testDocumentsWithoutHighlightsAreLeftAlone() async throws {
        try await withSettledReader(publication: try spineTransitionPublication()) { view, delegate in
            await waitUntilSettled(view, at: 0)
            var injected = try await hasHighlightStyle(in: view)
            XCTAssertFalse(injected, "ハイライトを使わない本に style を足している")

            // 別の章のものだけがあるときも、この章では描くものが無い
            view.highlights = [highlight("b", spine: 1, .green)]
            view.settings.fontScale = 1.25
            await waitUntilSettled(view, at: 0)
            injected = try await hasHighlightStyle(in: view)
            XCTAssertFalse(injected, "描くものの無い章に style を足している")

            view.highlights = [highlight("a", spine: 0, .yellow)]
            let drawn = try await registeredHighlights(in: view)
            XCTAssertEqual(drawn, ["washi-hl-yellow"])
            view.highlights = []
            let cleared = try await registeredHighlights(in: view)
            XCTAssertEqual(cleared, [], "解除が届いていない")
        }
    }

    /// 移動先で撮る控え(次の章の切り替わりに重ねる絵)にもハイライトが写る。範囲への
    /// 着地を setup の後で待つ移動(go(to:textRange:))でも同じ。
    func testPageCoverOfTheNextItemShowsItsHighlight() async throws {
        for usesTextRange in [false, true] {
            let (view, window) = makeCoverReader()
            defer { closeReader(view, in: window, teardown: .cancelPageCensus) }
            // 描画フレームの待ちは本物を使う。WebKit はハイライトの範囲を描画の更新で解決する
            // ので、JS の応答だけを待つ代用では、登録済みでも写らないことがある
            view.animationFrameWait = EPUBReaderView(frame: .zero).animationFrameWait
            let delegate = ReaderObservationSpy()
            let publication = try spineTransitionPublication()
            try await openAndSettle(view, publication, delegate: delegate)
            // 章の本文全体(見出しと 1 段落)
            let length = try publication.extractText(forSpineIndex: 1).utf16.count
            view.highlights = [EPUBHighlight(id: "b", spineIndex: 1, utf16Offset: 0,
                                             utf16Length: length, style: .yellow)]
            let destination = EPUBLocator(spineIndex: 1, progression: 0)
            if usesTextRange {
                let landing = await view.go(to: destination, textRange: (0, 2))
                XCTAssertNotNil(landing)
            } else {
                view.go(to: destination)
            }
            await waitUntilSettled(view, at: 1)
            var cover = try await settledCover(view, delegate: delegate)
            XCTAssertEqual(cover.spineIndex, 1)
            // 画面外のウインドウでは描画の更新が遅れうるので、写るまで撮り直す
            // (文書に登録されていなければ、何度撮っても写らない)
            let deadline = ContinuousClock.now.advanced(by: .seconds(20))
            while try yellowPixelCount(cover.image) <= 100, ContinuousClock.now < deadline {
                view.schedulePageCoverPrefetchAfterFrames()
                cover = try await waitForCover(view, replacing: cover.image)
            }
            XCTAssertGreaterThan(try yellowPixelCount(cover.image), 100,
                                 "控えにハイライトの地色が写っていない(範囲への移動: \(usesTextRange))")
        }
    }

    /// 赤・緑に比べて青が明らかに弱い画素(黄色のハイライト)の数。
    private func yellowPixelCount(_ image: NSImage) throws -> Int {
        let source = try XCTUnwrap(image.cgImage(forProposedRect: nil, context: nil, hints: nil))
        let width = 200, height = 150
        let context = try XCTUnwrap(CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
            space: XCTUnwrap(CGColorSpace(name: CGColorSpace.sRGB)),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
                | CGBitmapInfo.byteOrder32Big.rawValue))
        context.draw(source, in: CGRect(x: 0, y: 0, width: width, height: height))
        let pixels = try XCTUnwrap(context.data).assumingMemoryBound(to: UInt8.self)
        return stride(from: 0, to: width * height * 4, by: 4).reduce(0) { count, offset in
            let red = Int(pixels[offset]), green = Int(pixels[offset + 1])
            let blue = Int(pixels[offset + 2])
            return count + (min(red, green) - blue > 40 ? 1 : 0)
        }
    }
}
