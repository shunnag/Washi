import AppKit
import WebKit
import XCTest
@testable import Washi

/// Washi-6ui: シーク用に展開したまま持つメディアを、別の文書がコミットした時点で手放す。
@MainActor
final class RangeCacheReleaseTests: XCTestCase {
    private func makeView(_ book: EPUBPublication) async throws -> (EPUBReaderView, WKWebView) {
        let view = EPUBReaderView(frame: NSRect(x: 0, y: 0, width: 800, height: 600))
        view.networkLockdown = NetworkLockdownRuleList(compile: { throw URLError(.unknown) })
        await view.networkLockdown.prepare()
        // 読み込みごとに別の navigation を返し、コミットの配達はテストが決める
        view.spineLoadHandler = { _ in try? makeNavigationTokenForTest() }
        view.load(publication: book)
        return (view, try view.firstWebView())
    }

    private func commit(_ view: EPUBReaderView, _ web: WKWebView) throws {
        view.webView(web, didCommit: try XCTUnwrap(view.currentNavigation))
    }

    private func seed(_ view: EPUBReaderView) throws -> EPUBSchemeHandler {
        let handler = try XCTUnwrap(view.schemeHandler)
        handler.cacheRangeResource(path: "audio.mp3", data: Data([1, 2, 3]), mediaType: "audio/mpeg")
        XCTAssertNotNil(handler.cachedRangeResource)
        return handler
    }

    func testMediaIsReleasedWhenAnotherChapterCommits() async throws {
        let (view, web) = try await makeView(spineTransitionPublication())
        defer { view.unload() }
        try commit(view, web)
        let handler = try seed(view)

        let previous = try XCTUnwrap(view.currentNavigation)
        view.loadSpineItem(at: 1, target: .start)
        XCTAssertNotNil(handler.cachedRangeResource, "コミットまでは前の文書が再生を続けられる")
        view.webView(web, didCommit: previous)
        XCTAssertNotNil(handler.cachedRangeResource, "置き換えた前の読み込みでは手放さない")
        try commit(view, web)
        XCTAssertNil(handler.cachedRangeResource)

        // 同じ項目の読み直しは、同じメディアを使う
        _ = try seed(view)
        view.loadSpineItem(at: 1, target: .progression(0.5))
        try commit(view, web)
        XCTAssertNotNil(handler.cachedRangeResource)
    }

    /// 群が違っても連続表示の文書の URL は同じなので、章の範囲で見分ける。
    func testMediaIsKeptInsideAContinuousGroupAndReleasedAtTheNextOne() async throws {
        let book = try scrollPublication(
            flow: "scrolled-continuous", modes: Array(repeating: "horizontal-tb", count: 5),
            overrides: ["", "", "rendition:flow-paginated"])
        XCTAssertEqual(book.scrollGroup(containing: 0), 0..<2)
        XCTAssertEqual(book.scrollGroup(containing: 3), 3..<5)
        let (view, web) = try await makeView(book)
        defer { view.unload() }
        try commit(view, web)
        let handler = try seed(view)

        view.loadSpineItem(at: 1, target: .start)
        try commit(view, web)
        XCTAssertNotNil(handler.cachedRangeResource, "つないだ同じ群の章")
        view.loadSpineItem(at: 3, target: .start)
        try commit(view, web)
        XCTAssertNil(handler.cachedRangeResource, "別の群")
    }

    /// 実際の WebKit のコミットでも手放す。
    func testMediaIsReleasedByARealChapterChange() async throws {
        let view = EPUBReaderView(frame: NSRect(x: 0, y: 0, width: 800, height: 600))
        let window = makeOffscreenWindow(containing: view)
        let delegate = ReaderObservationSpy()
        defer { closeReader(view, in: window, teardown: .unload) }
        try await openAndSettle(view, try spineTransitionPublication(), delegate: delegate)
        let handler = try seed(view)
        let moves = delegate.moveCount
        view.go(to: EPUBLocator(spineIndex: 1, progression: 0))
        XCTAssertNotNil(handler.cachedRangeResource)
        try await waitUntilShown(view.firstWebView(), delegate, after: moves)
        XCTAssertNil(handler.cachedRangeResource)
    }
}
