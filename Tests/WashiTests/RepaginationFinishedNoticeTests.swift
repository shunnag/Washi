import AppKit
import XCTest
@testable import Washi
@testable import WashiCore

// 再ページ割りの完了の通知(readerViewDidFinishRepagination)。組版に効く変更で
// 再ページ割りが走るたびに、画面へ反映した後で 1 回届く。失敗・取り消し・
// 再ページ割りの要らない変更では届かない。読み込みの直後には寸法を反映する
// 再ページ割りが続いて届きうるので、各試験は開いて落ち着いた後の通知を数える。
// 待ちは条件のポーリング。

@MainActor
final class RepaginationNoticeSpy: EPUBReaderViewDelegate {
    var events: [String] = []
    var failures: [any Error] = []
    var onMove: ((EPUBReaderView) -> Void)?
    var onFinish: ((EPUBReaderView) -> Void)?

    var finishCount: Int { events.filter { $0 == "finish" }.count }
    var moveCount: Int { events.filter { $0 == "move" }.count }

    func readerView(_ view: EPUBReaderView, didMoveTo locator: EPUBLocator,
                    pageInItem: Int, pageCountInItem: Int) {
        events.append("move")
        onMove?(view)
    }

    func readerView(_ view: EPUBReaderView, didFailWith error: any Error) {
        failures.append(error)
        events.append("failure")
    }

    func readerViewDidFinishRepagination(_ view: EPUBReaderView) {
        events.append("finish")
        onFinish?(view)
    }
}

@MainActor
final class RepaginationFinishedNoticeTests: XCTestCase {
    private var view: EPUBReaderView!
    private var window: NSWindow!
    private var spy: RepaginationNoticeSpy!

    override func tearDown() async throws {
        if let view, let window {
            closeReader(view, in: window, teardown: .unload, clearsDelegate: true)
        }
        view = nil
        window = nil
        spy = nil
    }

    private func makeReader(size: CGSize) {
        view = EPUBReaderView(frame: NSRect(origin: .zero, size: size))
        view.settings.insets = .zero
        window = makeOffscreenWindow(containing: view)
        spy = RepaginationNoticeSpy()
        view.delegate = spy
    }

    private func pagedBook() throws -> EPUBPublication {
        let body = (0..<300)
            .map { "<p>本文の段落 \($0) です。ここは再ページ割りの検証用の文章。</p>" }
            .joined()
        return try EPUBFixtures.singleSpine(bodyHTML: body, name: "washi-repagination-notice")
    }

    /// 開いてから表示が落ち着く(位置の報告が届き、setup も再ページ割りも走っていない)まで待つ
    private func open(_ book: EPUBPublication, progression: Double = 0,
                      file: StaticString = #filePath, line: UInt = #line) async throws {
        view.load(publication: book, at: book.locator(forSpineIndex: 0, progression: progression))
        let shown = await waitUntil(timeout: .seconds(15)) {
            self.spy.moveCount > 0 && self.view.webView?.alphaValue == 1
        }
        if !shown { try failOrSkipIfWebKitUnavailable(file: file, line: line) }
        await waitForIdle(file: file, line: line)
        XCTAssertTrue(spy.failures.isEmpty, "\(spy.failures)", file: file, line: line)
        // 読み込みの直後の再ページ割りの分は数えない
        spy.events = []
    }

    /// 予約・実行中・繰り越しの再ページ割りが無くなるまで待つ。予約のタスクの完了を待ち、
    /// その間に繰り越し・再予約されたものも続けて待つ(通知の中の操作で予約が差し替わる)
    private func waitForIdle(file: StaticString = #filePath, line: UInt = #line) async {
        for _ in 0..<20 {
            let settled = await waitUntil(timeout: .seconds(15)) {
                !self.view.spineLoad.isSettingUp && !self.view.spineLoad.isLoadingSpineItem
                    && !self.view.repagination.pendingRepaginate
            }
            XCTAssertTrue(settled, "再ページ割りが落ち着かない", file: file, line: line)
            guard let work = view.repagination.repaginateWork else { return }
            await work.value
            if work == view.repagination.repaginateWork,
               !view.spineLoad.isSettingUp, !view.repagination.pendingRepaginate {
                return
            }
        }
        XCTFail("再ページ割りが続いている", file: file, line: line)
    }

    private func waitForFinishCount(_ count: Int, file: StaticString = #filePath,
                                    line: UInt = #line) async {
        let reached = await waitUntil(timeout: .seconds(15)) { self.spy.finishCount >= count }
        XCTAssertTrue(reached, "完了の通知が \(count) 回に届かない: \(spy.events)",
                      file: file, line: line)
    }

    // MARK: - 届く場合

    /// 文字サイズの変更で 1 回届く。ページ表示では再ページ割り自身の didMoveTo の後に届く
    func testFontScaleChangeNotifiesOnceAfterItsOwnPositionReport() async throws {
        makeReader(size: CGSize(width: 480, height: 360))
        try await open(try pagedBook(), progression: 0.5)
        view.settings.fontScale = 1.4
        await waitForFinishCount(1)
        await waitForIdle()
        XCTAssertEqual(spy.finishCount, 1, "\(spy.events)")
        // 再ページ割り自身の報告が通知より前にある(後に scroll のずれの補正が続くことはある)
        let move = try XCTUnwrap(spy.events.firstIndex(of: "move"), "位置の報告が無い: \(spy.events)")
        let finish = try XCTUnwrap(spy.events.firstIndex(of: "finish"))
        XCTAssertLessThan(move, finish, "\(spy.events)")
        XCTAssertTrue(spy.failures.isEmpty, "\(spy.failures)")
    }

    func testResizeNotifies() async throws {
        makeReader(size: CGSize(width: 480, height: 360))
        try await open(try pagedBook(), progression: 0.5)
        window.setContentSize(CGSize(width: 600, height: 420))
        await waitForFinishCount(1)
        await waitForIdle()
        XCTAssertEqual(spy.finishCount, 1, "\(spy.events)")
    }

    /// 連続スクロールでは、位置の報告が無い(同じオプション)場合や複数回の場合があるが、
    /// 完了の通知は再ページ割りごとに 1 回届く
    func testContinuousScrollNotifiesOncePerRepagination() async throws {
        makeReader(size: CGSize(width: 500, height: 400))
        let book = try scrollPublication(flow: "scrolled-continuous",
                                         modes: ["horizontal-tb", "horizontal-tb"])
        try await open(book)
        view.settings.fontScale = 1.3
        await waitForFinishCount(1)
        await waitForIdle()
        XCTAssertEqual(spy.finishCount, 1, "\(spy.events)")
        XCTAssertTrue(spy.failures.isEmpty, "\(spy.failures)")
    }

    /// 固定レイアウトでは再ページ割りが位置を報告しない(didMoveTo が 0 回)が、通知は届く
    func testFixedLayoutSettingsChangeNotifiesWithoutPositionReport() async throws {
        makeReader(size: CGSize(width: 480, height: 360))
        try await open(try EPUBFixtures.fxlComic())
        view.settings.fontScale = 1.4
        await waitForFinishCount(1)
        await waitForIdle()
        XCTAssertEqual(spy.finishCount, 1, "\(spy.events)")
        XCTAssertEqual(spy.moveCount, 0, "固定レイアウトの再ページ割りが位置を報告した: \(spy.events)")
    }

    /// 非表示中の変更は表示に戻って再ページ割りが走った後に届く
    func testHiddenChangeNotifiesAfterUnhide() async throws {
        makeReader(size: CGSize(width: 480, height: 360))
        try await open(try pagedBook(), progression: 0.5)
        view.isHidden = true
        view.settings.fontScale = 1.4
        await waitForIdle()
        XCTAssertEqual(spy.finishCount, 0, "非表示中に届いた: \(spy.events)")
        view.isHidden = false
        await waitForFinishCount(1)
        await waitForIdle()
        XCTAssertEqual(spy.finishCount, 1, "\(spy.events)")
    }

    /// 設定もサイズも変えずに隠して戻しても、復帰の再ページ割りで届く。連続スクロールで
    /// オプションが同じなので、再ページ割りは位置を報告しない(didMoveTo が 0 回)
    func testUnchangedUnhideInContinuousScrollNotifiesWithoutPositionReport() async throws {
        makeReader(size: CGSize(width: 500, height: 400))
        let book = try scrollPublication(flow: "scrolled-continuous",
                                         modes: ["horizontal-tb", "horizontal-tb"])
        try await open(book)
        view.isHidden = true
        await waitForIdle()
        view.isHidden = false
        await waitForFinishCount(1)
        await waitForIdle()
        XCTAssertEqual(spy.finishCount, 1, "\(spy.events)")
        XCTAssertEqual(spy.moveCount, 0, "同じオプションの再ページ割りが位置を報告した: \(spy.events)")
        XCTAssertTrue(spy.failures.isEmpty, "\(spy.failures)")
    }

    /// 予約後、実行前にビューを外した場合は、復帰時の再ページ割りだけを通知する。
    func testDetachBeforeRepaginationNotifiesOnlyAfterReattachment() async throws {
        makeReader(size: CGSize(width: 480, height: 360))
        try await open(try pagedBook(), progression: 0.5)
        view.settings.fontScale = 1.4
        let work = try XCTUnwrap(view.repagination.repaginateWork)
        window.contentView = nil
        await work.value
        XCTAssertEqual(spy.finishCount, 0, "ウインドウから外れたまま通知された")
        window.contentView = view
        await waitForFinishCount(1)
        await waitForIdle()
        XCTAssertEqual(spy.finishCount, 1)
        XCTAssertTrue(spy.failures.isEmpty)
    }

    /// 再ページ割り中の位置通知から外してすぐ戻す。完了時に window だけを調べると、
    /// 外す前の処理と復帰後の処理の両方で完了が通知されてしまう。
    func testReattachDuringPositionReportDiscardsPreviousRepagination() async throws {
        makeReader(size: CGSize(width: 480, height: 360))
        try await open(try pagedBook(), progression: 0.5)
        var detached = false
        spy.onMove = { [weak self] reader in
            guard let self, !detached, reader.spineLoad.isSettingUp else { return }
            detached = true
            self.window.contentView = nil
            self.window.contentView = reader
        }
        view.settings.fontScale = 1.4
        await waitForFinishCount(1)
        await waitForIdle()
        XCTAssertTrue(detached)
        XCTAssertEqual(spy.finishCount, 1, "\(spy.events)")
        XCTAssertTrue(spy.failures.isEmpty)
    }

    // MARK: - 通知の中からの操作

    /// 通知の中でテキストアンカー付きの位置へ戻せる(この通知の主な用途)。錨から離れた
    /// 位置で文字サイズを変え、通知の中の go(to:) で錨のページへ着地することを、同じ設定で
    /// 錨へ直に移動したときのページと比べて確かめる
    func testGoToTextAnchorFromNoticeLands() async throws {
        makeReader(size: CGSize(width: 480, height: 360))
        let book = try pagedBook()
        try await open(book, progression: 0.5)
        let anchored = await view.currentLocatorWithTextAnchor()
        XCTAssertNotNil(anchored.textOffset, "錨を取得できていない")
        let anchorPage = view.pageInItem
        view.go(to: book.locator(forSpineIndex: 0, progression: 0.1))
        let away = await waitUntil(timeout: .seconds(15)) { self.view.pageInItem < anchorPage }
        XCTAssertTrue(away, "錨から離れない")
        await waitForIdle()
        spy.events = []

        spy.onFinish = { view in view.go(to: anchored) }
        view.settings.fontScale = 1.6
        await waitForFinishCount(1)
        spy.onFinish = nil
        await waitForTextAnchorLanding()
        await waitForIdle()
        XCTAssertTrue(spy.failures.isEmpty, "\(spy.failures)")
        XCTAssertEqual(spy.finishCount, 1, "着地で再ページ割りが走った: \(spy.events)")
        let landedPage = view.pageInItem

        // 同じ設定のまま、いったん章頭へ移ってから錨へ直に移動したときのページと同じ
        view.go(to: book.locator(forSpineIndex: 0, progression: 0))
        let atTop = await waitUntil(timeout: .seconds(15)) { self.view.pageInItem == 0 }
        XCTAssertTrue(atTop)
        view.go(to: anchored)
        await waitForTextAnchorLanding()
        XCTAssertGreaterThan(landedPage, 0)
        XCTAssertEqual(landedPage, view.pageInItem, "通知の中の go(to:) で錨へ戻っていない")
    }

    private func waitForTextAnchorLanding(file: StaticString = #filePath,
                                          line: UInt = #line) async {
        let landed = await waitUntil(timeout: .seconds(15)) {
            self.view.textRangeTask == nil && !self.view.spineLoad.isAwaitingTextAnchorLanding
        }
        XCTAssertTrue(landed, "着地が終わらない", file: file, line: line)
    }

    /// 通知の中で設定を変えると、次の再ページ割りが走ってもう 1 回届く(毎回届く)
    func testSettingsChangeFromNoticeRepaginatesAndNotifiesAgain() async throws {
        makeReader(size: CGSize(width: 480, height: 360))
        try await open(try pagedBook(), progression: 0.5)
        var changed = false
        spy.onFinish = { view in
            guard !changed else { return }
            changed = true
            view.settings.fontScale = 1.2
        }
        view.settings.fontScale = 1.5
        await waitForFinishCount(2)
        await waitForIdle()
        XCTAssertEqual(spy.finishCount, 2, "\(spy.events)")
        XCTAssertEqual(view.settings.fontScale, 1.2)
        XCTAssertTrue(spy.failures.isEmpty, "\(spy.failures)")
    }

    // MARK: - 届かない場合

    /// 初回の表示(最初の setup)そのものでは届かない。読み込みの直後の寸法の反映は、
    /// 寸法を反映済みにしておくことで起こさない
    func testInitialDisplayItselfDoesNotNotify() async throws {
        makeReader(size: CGSize(width: 480, height: 360))
        view.layoutSubtreeIfNeeded()
        view.repagination.lastLaidOutSize = view.bounds.size
        let book = try pagedBook()
        view.load(publication: book, at: book.locator(forSpineIndex: 0, progression: 0.5))
        let shown = await waitUntil(timeout: .seconds(15)) {
            self.spy.moveCount > 0 && self.view.webView?.alphaValue == 1
        }
        if !shown { try failOrSkipIfWebKitUnavailable() }
        await waitForIdle()
        XCTAssertEqual(spy.finishCount, 0, "初回の表示で届いた: \(spy.events)")
    }

    /// 配色だけの変更は再ページ割りをしないので届かない(続く組版の変更では 1 回だけ)
    func testThemeOnlyChangeDoesNotNotify() async throws {
        makeReader(size: CGSize(width: 480, height: 360))
        try await open(try pagedBook(), progression: 0.5)
        view.settings.theme = view.settings.theme == .dark ? .light : .dark
        await waitForIdle()
        XCTAssertEqual(spy.finishCount, 0, "配色の変更で届いた: \(spy.events)")
        view.settings.fontScale = 1.4
        await waitForFinishCount(1)
        await waitForIdle()
        XCTAssertEqual(spy.finishCount, 1, "\(spy.events)")
    }

    /// 再ページ割りが失敗したら didFailWith だけが届く
    func testFailedRepaginationReportsFailureOnly() async throws {
        makeReader(size: CGSize(width: 480, height: 360))
        try await open(try pagedBook(), progression: 0.5)
        _ = try await view.evaluateForTest(
            "__washi.repaginate = () => { throw new Error('repaginate failed'); }; return true;")
        view.settings.fontScale = 1.4
        let failed = await waitUntil(timeout: .seconds(15)) { !self.spy.failures.isEmpty }
        XCTAssertTrue(failed, "失敗が届かない: \(spy.events)")
        await waitForIdle()
        XCTAssertEqual(spy.finishCount, 0, "失敗で届いた: \(spy.events)")
    }

    /// 走る前に取り消された(本を外した)再ページ割りでは届かない
    func testCancelledRepaginationDoesNotNotify() async throws {
        makeReader(size: CGSize(width: 480, height: 360))
        try await open(try pagedBook(), progression: 0.5)
        view.settings.fontScale = 1.4
        let work = try XCTUnwrap(view.repagination.repaginateWork, "再ページ割りが予約されない")
        view.unload()
        await work.value
        XCTAssertEqual(spy.finishCount, 0, "取り消しで届いた: \(spy.events)")
    }
}
