import AppKit
import XCTest
@testable import Washi
@testable import WashiCore

@MainActor
final class EPUBScreenThumbnailRendererTests: XCTestCase {
    func testPixelSizeUsesLongEdgeAndActualBackingScale() {
        for contentSize in [CGSize(width: 420, height: 600),
                            CGSize(width: 900, height: 600)] {
            for backingScale: CGFloat in [1, 1.5, 2, 3] {
                for pixels in [1, 255, 256, 8192] {
                    let size = ScreenThumbnailSize.maxPixelSize(pixels)
                    XCTAssertTrue(size.isValid)
                    let width = size.snapshotWidth(contentSize: contentSize,
                                                   backingScale: backingScale)
                    let longEdge = width * backingScale
                        * max(contentSize.width, contentSize.height) / contentSize.width
                    XCTAssertEqual(longEdge, CGFloat(pixels), accuracy: 0.000001)
                    XCTAssertEqual(size.rasterizerMaxPixelSize(backingScale: backingScale), pixels)
                }
                let legacy = ScreenThumbnailSize.widthInPoints(256)
                XCTAssertEqual(legacy.snapshotWidth(contentSize: contentSize,
                                                     backingScale: backingScale), 256)
                XCTAssertEqual(legacy.rasterizerMaxPixelSize(backingScale: backingScale),
                               Int(256 * backingScale))
            }
        }
    }

    func testPixelSizeNormalizesRoundingAndRasterizerZoomLimits() throws {
        for dimensions in [(512, 731), (731, 512), (3, 7), (256, 256)] {
            let context = try XCTUnwrap(CGContext(
                data: nil, width: dimensions.0, height: dimensions.1,
                bitsPerComponent: 8, bytesPerRow: 0,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
            let source = try XCTUnwrap(context.makeImage())
            for pixels in [1, 255, 256] {
                let image = try XCTUnwrap(EPUBScreenThumbnailRenderer.resized(
                    source, maxPixelSize: pixels))
                XCTAssertEqual(max(image.width, image.height), pixels)
                let ratio = CGFloat(pixels) / CGFloat(max(source.width, source.height))
                XCTAssertEqual(CGFloat(image.width), CGFloat(source.width) * ratio, accuracy: 1)
                XCTAssertEqual(CGFloat(image.height), CGFloat(source.height) * ratio, accuracy: 1)
            }
        }
    }

    func testInvalidPixelSizesDoNotCreateWebKit() async throws {
        let renderer = EPUBScreenThumbnailRenderer(publication: try makeSmallPublication())
        defer { renderer.invalidate() }
        for pixels in [Int.min, -1, 0, 8193, Int.max] {
            let image = await renderer.thumbnail(
                spineIndex: 0, pageInItem: 0, optionsJSON: "{}",
                contentSize: makeMetrics().contentSize, size: .maxPixelSize(pixels))
            XCTAssertNil(image)
            XCTAssertFalse(renderer.hasLiveWebView)
        }
    }

    /// 低優先度の先読みからでも明示的な描画優先度へ昇格し、両レイアウトで
    /// 指定ピクセル数になることを実 WebKit で確かめる。
    func testPublicPixelThumbnailsFromUtilityTask() async throws {
        for publication in [try makeSmallPublication(), try makeFXLPublication()] {
            let atlas = EPUBScreenAtlas(publication: publication)
            defer { atlas.invalidate() }
            let metrics = makeMetrics()
            for pixels in [256, 255, 1] {
                let image = await Task.detached(priority: .utility) {
                    await atlas.thumbnail(
                        spineIndex: 0, pageInItem: 0, metrics: metrics,
                        isDark: false, maxPixelSize: pixels)
                }.value
                guard let image else { return try failOrSkipIfWebKitUnavailable() }
                XCTAssertEqual(max(image.width, image.height), pixels)
            }
        }
    }

    /// 同じ項目の画面を続けて描くとき、CSS の全文を含む setup JSON を画面ごとに
    /// 解析し直さない(Washi-6ui)。条件が変われば導き直す。
    func testConsecutiveScreensDeriveTheItemSetupOnce() async throws {
        let publication = try EPUBFixtures.publication(
            EPUBFixtures.reflowSpreadEntries(
                renditionSpread: .none,
                bodyHTML: "<p>" + String(repeating: "本文。", count: 800) + "</p>"),
            name: "washi-thumbnail-item-setup")
        let renderer = EPUBScreenThumbnailRenderer(publication: publication)
        defer { renderer.invalidate() }
        let marker = "item-setup-parse-count"
        func options(isDark: Bool) -> (json: String, size: CGSize) {
            var settings = EPUBReaderSettings()
            settings.insets = .zero
            settings.userCSS = "/* \(marker) */"
            let metrics = EPUBScreenMetrics(
                viewportSize: CGSize(width: 420, height: 600), settings: settings)
            return (metrics.themedOptionsJSON(isDark: isDark), metrics.contentSize)
        }
        let light = options(isDark: false), dark = options(isDark: true)
        let counter = try JSONParseCounter(marker: marker)
        defer { counter.stop() }

        guard await renderer.thumbnail(
            spineIndex: 0, pageInItem: 0, optionsJSON: light.json,
            contentSize: light.size, snapshotWidth: 60) != nil else {
            return try failOrSkipIfWebKitUnavailable()
        }
        XCTAssertGreaterThan(counter.take(), 0, "数えられていない")
        for page in 1...3 {
            let image = await renderer.thumbnail(
                spineIndex: 0, pageInItem: page, optionsJSON: light.json,
                contentSize: light.size, snapshotWidth: 60)
            XCTAssertNotNil(image)
        }
        XCTAssertEqual(counter.take(), 0, "同じ項目の続きの画面")

        let darkImage = await renderer.thumbnail(
            spineIndex: 0, pageInItem: 0, optionsJSON: dark.json,
            contentSize: dark.size, snapshotWidth: 60)
        XCTAssertNotNil(darkImage)
        XCTAssertGreaterThan(counter.take(), 0, "配色が変われば導き直す")
    }

    /// 固定レイアウトの項目は専用のラスタライザで描き、setup を使わない。基底 JSON から
    /// 読むのは著者スクリプトの許可だけで、それも画面ごとには読み直さない(Washi-6ui)。
    func testFixedLayoutScreensDoNotDeriveASetup() async throws {
        let publication = try makeFXLPublication()
        let renderer = EPUBScreenThumbnailRenderer(publication: publication)
        defer { renderer.invalidate() }
        let marker = "fixed-layout-parse-count"
        var settings = EPUBReaderSettings()
        settings.userCSS = "/* \(marker) */"
        let metrics = EPUBScreenMetrics(
            viewportSize: CGSize(width: 420, height: 600), settings: settings)
        let options = metrics.themedOptionsJSON(isDark: false)
        let counter = try JSONParseCounter(marker: marker)
        defer { counter.stop() }
        for index in 0..<2 {
            guard await renderer.thumbnail(
                spineIndex: index, pageInItem: 0, optionsJSON: options,
                contentSize: metrics.contentSize, snapshotWidth: 60) != nil else {
                return try failOrSkipIfWebKitUnavailable()
            }
            XCTAssertEqual(counter.take(), index == 0 ? 1 : 0, "spine \(index)")
        }
    }

    /// cooViewer-oxr.68: レンダー完了後の idle 期限で不可視 WebKit を解放し、
    /// 次の要求では同じ renderer が遅延再構築して再び画像を返す。
    func testIdleReleaseTearsDownWebViewAndNextThumbnailRebuilds() async throws {
        let publication = try makeSmallPublication()
        let scheduler = ManualOffscreenIdleScheduler()
        let renderer = EPUBScreenThumbnailRenderer(
            publication: publication, idleTimerScheduler: scheduler.scheduler)
        defer { renderer.invalidate() }
        let metrics = makeMetrics()
        let options = metrics.themedOptionsJSON(isDark: false)

        guard await renderer.thumbnail(
            spineIndex: 0, pageInItem: 0, optionsJSON: options,
            contentSize: metrics.contentSize, snapshotWidth: 120) != nil else {
            return try failOrSkipIfWebKitUnavailable()
        }

        XCTAssertTrue(renderer.hasLiveWebView)
        let idle = try XCTUnwrap(scheduler.lastActiveEntry)
        XCTAssertEqual(idle.delay, EPUBOffscreenIdleReleaseTimer.defaultInterval)

        scheduler.fire(idle)
        XCTAssertFalse(renderer.hasLiveWebView)

        let rebuilt = await renderer.thumbnail(
            spineIndex: 0, pageInItem: 0, optionsJSON: options,
            contentSize: metrics.contentSize, snapshotWidth: 120)
        XCTAssertNotNil(rebuilt)
        XCTAssertTrue(renderer.hasLiveWebView)
    }

    /// cooViewer-oxr.68: FXL を委譲する nested rasterizer も idle 時に破棄し、
    /// 次の固定レイアウト要求では新しい rasterizer / WebView を構築する。
    func testIdleReleaseTearsDownFXLRasterizerAndNextThumbnailRebuilds()
        async throws {
        let publication = try makeFXLPublication()
        let scheduler = ManualOffscreenIdleScheduler()
        let renderer = EPUBScreenThumbnailRenderer(
            publication: publication, idleTimerScheduler: scheduler.scheduler)
        defer { renderer.invalidate() }
        let metrics = makeMetrics()
        let options = metrics.themedOptionsJSON(isDark: false)

        guard await renderer.thumbnail(
            spineIndex: 0, pageInItem: 0, optionsJSON: options,
            contentSize: metrics.contentSize, snapshotWidth: 120) != nil else {
            return try failOrSkipWebKitTest("FXL WKWebView rendering is unavailable in this sandbox")
        }

        XCTAssertTrue(renderer.hasLiveWebView)
        let idle = try XCTUnwrap(scheduler.lastActiveEntry)

        scheduler.fire(idle)
        XCTAssertFalse(renderer.hasLiveWebView)

        let rebuilt = await renderer.thumbnail(
            spineIndex: 0, pageInItem: 0, optionsJSON: options,
            contentSize: metrics.contentSize, snapshotWidth: 120)
        XCTAssertNotNil(rebuilt)
        XCTAssertTrue(renderer.hasLiveWebView)
    }

    /// cooViewer-oxr.68: FIFO の先頭と待機中の両要求を busy と数え、旧 idle
    /// callback が競合しても共有 WebKit と要求を中断しない。
    func testStaleIdleTimerDoesNotInterruptQueuedThumbnails() async throws {
        let publication = try makeSmallPublication()
        let scheduler = ManualOffscreenIdleScheduler()
        let renderer = EPUBScreenThumbnailRenderer(
            publication: publication, idleTimerScheduler: scheduler.scheduler)
        defer { renderer.invalidate() }
        let metrics = makeMetrics()
        let options = metrics.themedOptionsJSON(isDark: false)
        guard await renderer.thumbnail(
            spineIndex: 0, pageInItem: 0, optionsJSON: options,
            contentSize: metrics.contentSize, snapshotWidth: 120) != nil else {
            return try failOrSkipIfWebKitUnavailable()
        }
        let staleIdle = try XCTUnwrap(scheduler.lastActiveEntry)

        let first = Task { @MainActor in
            await renderer.thumbnail(
                spineIndex: 0, pageInItem: 0, optionsJSON: options,
                contentSize: metrics.contentSize, snapshotWidth: 120)
        }
        let queued = Task { @MainActor in
            await renderer.thumbnail(
                spineIndex: 0, pageInItem: 0, optionsJSON: options,
                contentSize: metrics.contentSize, snapshotWidth: 120)
        }
        for _ in 0..<100 {
            if staleIdle.isCancelled { break }
            await Task.yield()
        }
        XCTAssertTrue(staleIdle.isCancelled)

        scheduler.fire(staleIdle, includingCancelled: true)
        XCTAssertTrue(renderer.hasLiveWebView)
        let firstImage = await first.value
        let queuedImage = await queued.value
        XCTAssertNotNil(firstImage)
        XCTAssertNotNil(queuedImage)
    }

    /// cooViewer-oxr.62: invalidate は進行中のナビゲーションを即座に止める。
    func testInvalidateDuringRequestReturnsWithinOneSecond() async throws {
        let publication = try makeLargePublication()
        let renderer = EPUBScreenThumbnailRenderer(publication: publication)
        let metrics = EPUBScreenMetrics(
            viewportSize: CGSize(width: 420, height: 600),
            settings: EPUBReaderSettings())
        let task = Task { @MainActor in
            await renderer.thumbnail(
                spineIndex: 0, pageInItem: 0,
                optionsJSON: metrics.themedOptionsJSON(isDark: false),
                contentSize: metrics.contentSize, snapshotWidth: 120)
        }
        try? await Task.sleep(for: .milliseconds(5))
        let invalidatedAt = ContinuousClock.now

        renderer.invalidate()
        let image = await task.value

        XCTAssertNil(image)
        XCTAssertLessThan(ContinuousClock.now - invalidatedAt, .seconds(1))
    }

    /// cooViewer-oxr.62: thumbnail の呼び出し元キャンセルを、独立した
    /// FIFO レンダージョブと NavigationWaiter へ伝播する。
    func testCallerCancellationReturnsWithinOneSecond() async throws {
        let publication = try makeLargePublication()
        let renderer = EPUBScreenThumbnailRenderer(publication: publication)
        defer { renderer.invalidate() }
        let metrics = EPUBScreenMetrics(
            viewportSize: CGSize(width: 420, height: 600),
            settings: EPUBReaderSettings())
        let task = Task { @MainActor in
            await renderer.thumbnail(
                spineIndex: 0, pageInItem: 0,
                optionsJSON: metrics.themedOptionsJSON(isDark: false),
                contentSize: metrics.contentSize, snapshotWidth: 120)
        }
        try? await Task.sleep(for: .milliseconds(5))
        let cancelledAt = ContinuousClock.now

        task.cancel()
        let image = await task.value

        XCTAssertNil(image)
        XCTAssertLessThan(ContinuousClock.now - cancelledAt, .seconds(1))
    }

    /// cooViewer-oxr.62: 先行レンダーの FIFO 待ちにいる要求も、先行処理の
    /// 完了を待たず caller cancellation へ即応する。
    func testQueuedCallerCancellationReturnsWithinOneSecond() async throws {
        let publication = try makeLargePublication()
        let renderer = EPUBScreenThumbnailRenderer(publication: publication)
        let metrics = EPUBScreenMetrics(
            viewportSize: CGSize(width: 420, height: 600),
            settings: EPUBReaderSettings())
        let options = metrics.themedOptionsJSON(isDark: false)
        let first = Task { @MainActor in
            await renderer.thumbnail(
                spineIndex: 0, pageInItem: 0, optionsJSON: options,
                contentSize: metrics.contentSize, snapshotWidth: 120)
        }
        try? await Task.sleep(for: .milliseconds(5))
        let queued = Task { @MainActor in
            await renderer.thumbnail(
                spineIndex: 0, pageInItem: 1, optionsJSON: options,
                contentSize: metrics.contentSize, snapshotWidth: 120)
        }
        try? await Task.sleep(for: .milliseconds(5))
        let cancelledAt = ContinuousClock.now

        queued.cancel()
        let image = await queued.value

        XCTAssertNil(image)
        XCTAssertLessThan(ContinuousClock.now - cancelledAt, .seconds(1))
        renderer.invalidate()
        _ = await first.value
    }

    private func makeLargePublication() throws -> EPUBPublication {
        let body = "<p>" + String(repeating: "A long rendering request. ",
                                    count: 100_000) + "</p>"
        return try EPUBFixtures.publication(
            EPUBFixtures.reflowSpreadEntries(renditionSpread: .none, bodyHTML: body),
            name: "washi-thumbnail-cancel")
    }

    private func makeSmallPublication() throws -> EPUBPublication {
        try EPUBFixtures.publication(
            EPUBFixtures.reflowSpreadEntries(
                renditionSpread: .none, bodyHTML: "<p>Idle thumbnail lifecycle fixture.</p>"),
            name: "washi-thumbnail-idle-release")
    }

    private func makeFXLPublication() throws -> EPUBPublication {
        try EPUBFixtures.fxlComic(name: "washi-thumbnail-fxl-idle-release")
    }

    private func makeMetrics() -> EPUBScreenMetrics {
        var settings = EPUBReaderSettings()
        settings.insets = .zero
        return EPUBScreenMetrics(
            viewportSize: CGSize(width: 420, height: 600), settings: settings)
    }
}

/// 印を含む JSON の解析回数を数える。本体に観測点を足さずに、繰り返しの解析が
/// 無いことを確かめるための道具(解析はそのまま Foundation へ渡す)。
private final class JSONParseCounter: @unchecked Sendable {
    private typealias Function = @convention(c) (
        AnyClass, Selector, NSData, UInt, UnsafeMutablePointer<NSError?>?
    ) -> AnyObject?

    private let lock = NSLock()
    private var count = 0
    private let method: Method
    private let original: IMP

    init(marker: String) throws {
        let selector = NSSelectorFromString("JSONObjectWithData:options:error:")
        let method = try XCTUnwrap(class_getClassMethod(JSONSerialization.self, selector))
        self.method = method
        original = method_getImplementation(method)
        let callOriginal = unsafeBitCast(original, to: Function.self)
        let needle = Data(marker.utf8)
        let block: @convention(block) (
            AnyClass, NSData, UInt, UnsafeMutablePointer<NSError?>?
        ) -> AnyObject? = { [weak self] type, data, options, error in
            if (data as Data).range(of: needle) != nil { self?.add() }
            return callOriginal(type, selector, data, options, error)
        }
        method_setImplementation(method, imp_implementationWithBlock(block))
    }

    private func add() {
        lock.lock()
        defer { lock.unlock() }
        count += 1
    }

    /// 前回からの回数
    func take() -> Int {
        lock.lock()
        defer { lock.unlock(); count = 0 }
        return count
    }

    func stop() { method_setImplementation(method, original) }
}
