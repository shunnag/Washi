import AppKit
import XCTest
import Washi

/// 利用側と同じ公開 API だけで、再ページ割りの完了の通知を受けられること。
/// 既定の実装があるので、実装しないデリゲートもそのまま適合する。
@MainActor
final class RepaginationNoticePublicAPITests: XCTestCase {
    private final class Observer: EPUBReaderViewDelegate {
        var finishCount = 0
        func readerViewDidFinishRepagination(_ view: EPUBReaderView) {
            finishCount += 1
        }
    }

    private final class Silent: EPUBReaderViewDelegate {}

    func testDelegateCanObserveRepaginationFinished() {
        let view = EPUBReaderView(frame: .zero)
        let observer = Observer()
        view.delegate = observer
        observer.readerViewDidFinishRepagination(view)
        XCTAssertEqual(observer.finishCount, 1)
    }

    func testDefaultImplementationIsANoOp() {
        let view = EPUBReaderView(frame: .zero)
        let silent: any EPUBReaderViewDelegate = Silent()
        silent.readerViewDidFinishRepagination(view)
    }
}
