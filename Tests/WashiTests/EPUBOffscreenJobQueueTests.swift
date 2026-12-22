import XCTest
@testable import Washi

/// 共有する 1 つの WebView を使うジョブの直列化。投げる版と nil を返す版で、
/// 順序と取消しの扱いが同じであること。
@MainActor
final class EPUBOffscreenJobQueueTests: XCTestCase {
    /// 開けるまでジョブを止めておく門
    @MainActor
    private final class Gate {
        private var isOpen = false
        private var waiters: [CheckedContinuation<Void, Never>] = []

        func wait() async {
            if isOpen { return }
            await withCheckedContinuation { waiters.append($0) }
        }

        func open() {
            isOpen = true
            for waiter in waiters { waiter.resume() }
            waiters = []
        }
    }

    private enum Form: CaseIterable { case throwing, optional }
    private struct JobError: Error {}

    /// 2 つの版を同じ形で呼ぶ。取消しで打ち切られたら nil
    private func run(_ form: Form, on queue: EPUBOffscreenJobQueue,
                     _ body: @escaping @MainActor () async -> Int) async -> Int? {
        switch form {
        case .throwing:
            do {
                return try await queue.enqueue { () async throws -> Int in await body() }
            } catch {
                XCTAssertTrue(error is CancellationError, "\(error)")
                return nil
            }
        case .optional:
            return await queue.enqueue { () async -> Int? in await body() }
        }
    }

    /// 待機中のジョブを取り消すとすぐに戻るが、その後ろのジョブは、まだ終わっていない
    /// 先頭のジョブを追い越さない。
    func testCancelledWaiterReturnsAtOnceAndKeepsTheOrder() async throws {
        for form in Form.allCases {
            for lastForm in Form.allCases {
                let queue = EPUBOffscreenJobQueue()
                let gate = Gate()
                var events: [String] = []
                let first = Task { @MainActor in
                    await run(form, on: queue) {
                        events.append("first began")
                        await gate.wait()
                        events.append("first ended")
                        return 1
                    }
                }
                let began = await waitUntil(timeout: .seconds(30), poll: .milliseconds(5)) {
                    events == ["first began"]
                }
                XCTAssertTrue(began)
                // 印を付けてから列に積むまでに中断は無いので、印が見えたら積み終えている
                var isQueued = false
                let queued = Task { @MainActor in
                    isQueued = true
                    return await run(form, on: queue) { events.append("cancelled ran"); return 2 }
                }
                let didQueue = await waitUntil(timeout: .seconds(30), poll: .milliseconds(5)) { isQueued }
                XCTAssertTrue(didQueue)
                queued.cancel()
                let cancelled = await queued.value
                XCTAssertNil(cancelled)
                XCTAssertEqual(events, ["first began"], "先頭の終わりを待たずに戻る")
                XCTAssertFalse(queue.isIdle)

                let last = Task { @MainActor in
                    await run(lastForm, on: queue) { events.append("last ran"); return 3 }
                }
                // 追い越すなら、この間に走る
                for _ in 0..<50 { await Task.yield() }
                XCTAssertEqual(events, ["first began"], "\(form) \(lastForm)")
                gate.open()
                let results = (await first.value, await last.value)
                XCTAssertEqual(results.0, 1)
                XCTAssertEqual(results.1, 3)
                XCTAssertEqual(events, ["first began", "first ended", "last ran"])
                XCTAssertTrue(queue.isIdle)
            }
        }
    }

    /// 呼び出し元の取消しは、走っているジョブへ届く。ジョブが返した値は捨てない。
    func testCallerCancellationReachesTheRunningJob() async throws {
        for form in Form.allCases {
            let queue = EPUBOffscreenJobQueue()
            let gate = Gate()
            var began = false
            var sawCancellation = false
            let caller = Task { @MainActor in
                await run(form, on: queue) {
                    began = true
                    await gate.wait()
                    sawCancellation = Task.isCancelled
                    return 7
                }
            }
            let started = await waitUntil(timeout: .seconds(30), poll: .milliseconds(5)) { began }
            XCTAssertTrue(started)
            caller.cancel()
            gate.open()
            let value = await caller.value
            XCTAssertEqual(value, 7)
            XCTAssertTrue(sawCancellation)
        }
    }

    /// ジョブの失敗(投げた誤り、または nil)は呼び出し元へそのまま届き、次のジョブは走る。
    func testFailuresReachTheCallerAndDoNotStopTheQueue() async throws {
        let queue = EPUBOffscreenJobQueue()
        do {
            _ = try await queue.enqueue { () async throws -> Int in throw JobError() }
            XCTFail("誤りが届かない")
        } catch {
            XCTAssertTrue(error is JobError)
        }
        let missing = await queue.enqueue { () async -> Int? in nil }
        XCTAssertNil(missing)
        for form in Form.allCases {
            let value = await run(form, on: queue) { 5 }
            XCTAssertEqual(value, 5)
        }
    }

    /// cancelAll は待機中のジョブを走らせずに返す。以後のジョブは受け付ける。
    func testCancelAllReleasesWaitingJobs() async throws {
        for form in Form.allCases {
            let queue = EPUBOffscreenJobQueue()
            let gate = Gate()
            var began = false
            var ranWaiting = false
            let first = Task { @MainActor in
                await run(form, on: queue) { began = true; await gate.wait(); return 1 }
            }
            let started = await waitUntil(timeout: .seconds(30), poll: .milliseconds(5)) { began }
            XCTAssertTrue(started)
            var isQueued = false
            let waiting = Task { @MainActor in
                isQueued = true
                return await run(form, on: queue) { ranWaiting = true; return 2 }
            }
            let didQueue = await waitUntil(timeout: .seconds(30), poll: .milliseconds(5)) { isQueued }
            XCTAssertTrue(didQueue)
            queue.cancelAll()
            let released = await waiting.value
            XCTAssertNil(released)
            XCTAssertFalse(ranWaiting)
            XCTAssertTrue(queue.isIdle)
            gate.open()
            _ = await first.value
            let next = await run(form, on: queue) { 9 }
            XCTAssertEqual(next, 9)
        }
    }
}
