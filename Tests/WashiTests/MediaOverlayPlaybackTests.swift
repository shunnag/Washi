import AppKit
import WebKit
import XCTest
@testable import Washi
@testable import WashiCore

/// cooViewer-oxr.46 C08: 再生エンジンのタイマーが実行ループの追跡モードでも
/// 動くこと。ライブリサイズやメニュー追跡の間 tick が止まると、音声だけ先へ
/// 進んで clipEnd を跨ぎ、復帰後の連続判定が外れて clipBegin へ巻き戻る。
@MainActor
final class MediaOverlayPlaybackTests: XCTestCase {
    private func publication(parCount: Int) throws -> EPUBPublication {
        try EPUBFixtures.publication(EPUBFixtures.silentMediaOverlayEntries(parCount: parCount),
            name: "washi-silent-mo")
    }

    /// 実行ループを追跡モード(.eventTracking)だけで回しても par が進むこと。
    /// Timer.scheduledTimer(= .default のみ)では 1 つも進まない。
    func testPlaybackAdvancesWhileRunLoopIsInTrackingMode() throws {
        let book = try publication(parCount: 4)
        XCTAssertNotNil(book.mediaOverlay(forSpineIndex: 0))
        let view = EPUBReaderView(frame: NSRect(x: 0, y: 0, width: 320, height: 240))
        view.load(publication: book)
        let controller = MediaOverlayController(
            reader: view, publication: book, activeClass: "-epub-media-overlay-active")
        // 実際の経路と同じく reader に持たせる(世代・所有権のガードが働く)
        view.mediaOverlayController = controller
        controller.continuesToNextItem = false
        controller.play(fromSpineIndex: 0)
        XCTAssertTrue(controller.isPlaying)
        XCTAssertEqual(controller.parIndex, 0)

        // 音声の無い par は 0.4 秒で次へ進む。追跡モードだけで 1.4 秒回す。
        let deadline = Date().addingTimeInterval(1.4)
        while Date() < deadline {
            RunLoop.main.run(mode: .eventTracking,
                             before: Date().addingTimeInterval(0.05))
        }

        XCTAssertGreaterThan(controller.parIndex, 0,
                             "追跡モード中に par が進まない(タイマーが .default モード)")
        controller.stop()
    }

    /// cooViewer-oxr.46 C07: 1 つの SMIL が複数の XHTML を束ねる本で、
    /// 別文書を指す par に来たらその文書へ移ってからハイライトする。
    func testParPointingAtAnotherDocumentMovesThere() throws {
        let book = try EPUBFixtures.publication(EPUBFixtures.multiDocumentMediaOverlayEntries(),
            name: "washi-multi-mo")
        XCTAssertEqual(book.readingOrder.count, 2)
        let overlay = try XCTUnwrap(book.mediaOverlay(forSpineIndex: 0))
        XCTAssertEqual(overlay.parallels.count, 4, "SMIL が 2 文書分の par を持つ")

        let view = EPUBReaderView(frame: NSRect(x: 0, y: 0, width: 320, height: 240))
        view.load(publication: book)
        let controller = MediaOverlayController(
            reader: view, publication: book, activeClass: "-epub-media-overlay-active")
        // 実際の経路と同じく reader に持たせる(世代・所有権のガードが働く)
        view.mediaOverlayController = controller
        controller.continuesToNextItem = false
        controller.play(fromSpineIndex: 0)
        XCTAssertEqual(controller.spineIndex, 0)

        // 無音 par は 0.4 秒で進む。3 つめ(b.xhtml)まで進める
        let deadline = Date().addingTimeInterval(2.0)
        while Date() < deadline, controller.parIndex < 2 {
            RunLoop.main.run(mode: .default, before: Date().addingTimeInterval(0.05))
        }
        XCTAssertGreaterThanOrEqual(controller.parIndex, 2, "par が進まない")
        XCTAssertEqual(controller.spineIndex, 1,
                       "別文書を指す par で文書を移っていない")
        controller.stop()
    }

    /// 同じ SMIL を指す隣の項目へは連続再生で戻らない(頭から鳴らし直さない)。
    func testNextItemSkipsSpineItemsSharingTheSameOverlay() throws {
        let book = try EPUBFixtures.publication(EPUBFixtures.multiDocumentMediaOverlayEntries(),
            name: "washi-multi-mo2")
        XCTAssertEqual(book.mediaOverlayPath(forSpineIndex: 0),
                       book.mediaOverlayPath(forSpineIndex: 1),
                       "2 項目が同じ SMIL を指す前提")
        let view = EPUBReaderView(frame: NSRect(x: 0, y: 0, width: 320, height: 240))
        view.load(publication: book)
        let controller = MediaOverlayController(
            reader: view, publication: book, activeClass: "-epub-media-overlay-active")
        view.mediaOverlayController = controller
        controller.play(fromSpineIndex: 0)
        // 最後まで進めても、同じ SMIL を par 0 から鳴らし直さない
        let deadline = Date().addingTimeInterval(3.0)
        while Date() < deadline, controller.isPlaying {
            RunLoop.main.run(mode: .default, before: Date().addingTimeInterval(0.05))
        }
        XCTAssertFalse(controller.isPlaying, "同じ SMIL を鳴らし直して終わらない")
    }

    private static let sharedSMILPath = "OEBPS/text/all.smil"

    private func countedBook(
        _ entries: [(name: String, data: Data)] = EPUBFixtures.multiDocumentMediaOverlayEntries()
    ) throws -> (EPUBPublication, ReadCountingReader) {
        let reader = try ReadCountingReader(entries: entries)
        let book = try EPUBPublication(
            url: URL(fileURLWithPath: "/tmp/washi-counted-mo.epub"), reader: reader)
        return (book, reader)
    }

    /// Washi-6ui: ホストのメニュー検証と再生の開始は、同じ SMIL を 1 度だけ読む。
    /// 同じ SMIL を指す隣の項目も読み直さない。
    func testMenuValidationAndPlaybackReadTheOverlayOnce() throws {
        let (book, reader) = try countedBook()
        let view = EPUBReaderView(frame: NSRect(x: 0, y: 0, width: 320, height: 240))
        view.load(publication: book)
        XCTAssertEqual(reader.readCount(for: Self.sharedSMILPath), 0)
        for _ in 0..<5 { XCTAssertTrue(view.hasMediaOverlayForCurrentItem) }
        view.playMediaOverlay()
        XCTAssertTrue(view.isPlayingMediaOverlay)
        view.stopMediaOverlay()
        XCTAssertTrue(view.playMediaOverlay(atSpineIndex: 1, parIndex: 2))
        XCTAssertEqual(view.mediaOverlayPosition?.parIndex, 2)
        view.stopMediaOverlay()
        XCTAssertEqual(reader.readCount(for: Self.sharedSMILPath), 1)
    }

    /// Washi-6ui: 読めなかった結果と、取消し済みの Task での結果は残さない。
    func testFailedOverlayReadIsNotRemembered() async throws {
        let (book, reader) = try countedBook()
        let view = EPUBReaderView(frame: NSRect(x: 0, y: 0, width: 320, height: 240))
        view.load(publication: book)
        reader.failNextReads(of: Self.sharedSMILPath)
        XCTAssertFalse(view.hasMediaOverlayForCurrentItem)
        let cancelled = Task { @MainActor in
            withUnsafeCurrentTask { $0?.cancel() }
            return view.hasMediaOverlayForCurrentItem
        }
        let cancelledResult = await cancelled.value
        XCTAssertFalse(cancelledResult)
        XCTAssertTrue(view.hasMediaOverlayForCurrentItem)
        XCTAssertTrue(view.hasMediaOverlayForCurrentItem)
        XCTAssertEqual(reader.readCount(for: Self.sharedSMILPath), 3)
    }

    /// Washi-6ui: 覚えるのは表示中の本の 1 件だけ。本を替えたら、SMIL のパスが同じでも
    /// 前の本の内容を返さない。前の本のコントローラも、新しい本の内容を使わない。
    func testRememberedOverlayBelongsToTheDisplayedBook() throws {
        let (first, firstReader) = try countedBook()
        let entries = EPUBFixtures.multiDocumentMediaOverlayEntries().map { entry in
            guard entry.name == Self.sharedSMILPath else { return entry }
            return (name: entry.name, data: Data("""
                <smil xmlns="http://www.w3.org/ns/SMIL" version="3.0"><body>
                  <par><text src="a.xhtml#s0"/></par>
                </body></smil>
                """.utf8))
        }
        let (second, secondReader) = try countedBook(entries)
        let view = EPUBReaderView(frame: NSRect(x: 0, y: 0, width: 320, height: 240))
        view.load(publication: first)
        XCTAssertEqual(view.mediaOverlay(forSpineIndex: 0)?.parallels.count, 4)

        view.load(publication: second)
        XCTAssertNil(view.parsedMediaOverlayCache)
        XCTAssertEqual(view.mediaOverlay(forSpineIndex: 0)?.parallels.count, 1)
        XCTAssertEqual(secondReader.readCount(for: Self.sharedSMILPath), 1)

        let stale = MediaOverlayController(
            reader: view, publication: first, activeClass: "-epub-media-overlay-active")
        view.mediaOverlayController = stale
        stale.play(fromSpineIndex: 0, parIndex: 1)
        XCTAssertEqual(stale.parIndex, 1)
        stale.stop()
        XCTAssertEqual(firstReader.readCount(for: Self.sharedSMILPath), 2)
        XCTAssertEqual(secondReader.readCount(for: Self.sharedSMILPath), 1)
        XCTAssertEqual(view.parsedMediaOverlayCache?.parallels.count, 1)
    }

    /// Washi-6ui: 別の SMIL を見たら前の 1 件を手放す。公開 API の
    /// `EPUBPublication.mediaOverlay(forSpineIndex:)` は従来どおり毎回読む。
    func testOnlyTheLatestOverlayIsKept() throws {
        let entries = try EPUBFixtures.replacing(
            EPUBFixtures.multiDocumentMediaOverlayEntries(), in: "OEBPS/package.opf",
            of: """
                <item id="b" href="text/b.xhtml" media-type="application/xhtml+xml"
                          media-overlay="smil"/>
                """,
            with: """
                <item id="b" href="text/b.xhtml" media-type="application/xhtml+xml"
                          media-overlay="other"/>
                <item id="other" href="text/other.smil" media-type="application/smil+xml"/>
                """)
        let otherPath = "OEBPS/text/other.smil"
        let smil = try XCTUnwrap(entries.first { $0.name == Self.sharedSMILPath }).data
        let (book, reader) = try countedBook(entries + [(name: otherPath, data: smil)])
        let view = EPUBReaderView(frame: NSRect(x: 0, y: 0, width: 320, height: 240))
        view.load(publication: book)
        for index in [0, 0, 1, 1, 0] {
            XCTAssertEqual(view.mediaOverlay(forSpineIndex: index)?.basePath,
                           index == 0 ? Self.sharedSMILPath : otherPath)
        }
        XCTAssertEqual(reader.readCount(for: Self.sharedSMILPath), 2)
        XCTAssertEqual(reader.readCount(for: otherPath), 1)
        XCTAssertNil(view.mediaOverlay(forSpineIndex: 2))

        XCTAssertNotNil(book.mediaOverlay(forSpineIndex: 1))
        XCTAssertNotNil(book.mediaOverlay(forSpineIndex: 1))
        XCTAssertEqual(reader.readCount(for: otherPath), 3)
    }

    /// 破棄した後もタイマーが起き続けないこと(次の発火で自分を止める)。
    func testTimerStopsAfterControllerIsReleased() throws {
        let book = try publication(parCount: 8)
        let view = EPUBReaderView(frame: NSRect(x: 0, y: 0, width: 320, height: 240))
        view.load(publication: book)
        weak var weakController: MediaOverlayController?
        do {
            let controller = MediaOverlayController(
                reader: view, publication: book,
                activeClass: "-epub-media-overlay-active")
            controller.continuesToNextItem = false
            controller.play(fromSpineIndex: 0)
            weakController = controller
        }
        XCTAssertNil(weakController, "所有者が消えたら解放される(タイマーが強参照しない)")
        let deadline = Date().addingTimeInterval(0.8)
        while Date() < deadline {
            RunLoop.main.run(mode: .default, before: Date().addingTimeInterval(0.05))
        }
    }
}
