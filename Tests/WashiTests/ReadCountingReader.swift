import Foundation
@testable import WashiCore

/// パスごとの読み取り回数を数えるコンテナ。キャッシュや使い回しで減るはずの読み取りを、
/// 所要時間に頼らず確かめるために使う。全可変状態をロック内で扱う。
final class ReadCountingReader: ContainerReader, @unchecked Sendable {
    private let base: ZipContainerReader
    private let lock = NSLock()
    private var counts: [String: Int] = [:]
    private var failuresLeft: [String: Int] = [:]

    init(entries: [(name: String, data: Data)]) throws {
        // 取消しは展開の途中で検出されるので、無圧縮では作らない。
        base = ZipContainerReader(
            archive: try ZipArchive(data: ZipBuilder.build(entries, method: 8)))
    }

    /// 次の `count` 回だけ、`path` の読み取りを失敗させる
    func failNextReads(of path: String, count: Int = 1) {
        lock.lock()
        defer { lock.unlock() }
        failuresLeft[path] = count
    }

    /// 失敗させた分も含む、`read` の呼び出し回数
    func readCount(for path: String) -> Int {
        lock.lock()
        defer { lock.unlock() }
        return counts[path, default: 0]
    }

    var allPaths: [String] { base.allPaths }
    func exists(_ path: String) -> Bool { base.exists(path) }

    func read(_ path: String) throws -> Data {
        lock.lock()
        counts[path, default: 0] += 1
        let failures = failuresLeft[path, default: 0]
        if failures > 0 { failuresLeft[path] = failures - 1 }
        lock.unlock()
        if failures > 0 { throw EPUBError.containerReadFailed(path: path, reason: "test") }
        return try base.read(path)
    }
}
