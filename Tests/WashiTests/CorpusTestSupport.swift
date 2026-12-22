import Foundation
import XCTest

/// 実在する本を使うテストが読む場所
enum CorpusLocation {
    /// 環境変数 WASHI_CORPUS_DIR のディレクトリ。未設定か、存在しなければ skip
    static func directory() throws -> URL {
        guard let path = ProcessInfo.processInfo.environment["WASHI_CORPUS_DIR"],
              !path.isEmpty else {
            throw XCTSkip("WASHI_CORPUS_DIR が未設定です")
        }
        let url = URL(fileURLWithPath: path, isDirectory: true).standardizedFileURL
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory),
              isDirectory.boolValue else {
            throw XCTSkip("WASHI_CORPUS_DIR が存在しません: \(url.path)")
        }
        return url
    }
}
