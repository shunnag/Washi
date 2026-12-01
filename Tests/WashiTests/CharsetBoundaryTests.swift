import XCTest
@testable import Washi
@testable import WashiCore

@MainActor
final class CharsetBoundaryTests: XCTestCase {
    // 宣言の探索範囲を ASCII で満たし、本文末尾のバイトだけで UTF-8 判定を変える。
    private let prefix = Data(("<meta charset='Shift_JIS'>" + String(repeating: " ", count: 1024)).utf8)

    private func assertContentTypeMatchesFoundation(_ bytes: [UInt8],
                                                    line: UInt = #line) {
        let html = prefix + bytes
        let expected = String(data: html, encoding: .utf8) == nil ? "Shift_JIS" : "utf-8"
        XCTAssertEqual(EPUBSchemeHandler.contentType(for: "text/html", data: html),
                       "text/html; charset=\(expected)", "\(bytes)", line: line)
    }

    func testUTF8SequenceBoundaries() {
        let sequences: [[UInt8]] = [
            [], [0], [0x7F], [0xC2, 0x80], [0xDF, 0xBF], [0xE0, 0xA0, 0x80],
            [0xED, 0x9F, 0xBF], [0xEE, 0x80, 0x80], [0xEF, 0xBF, 0xBF],
            [0xF0, 0x90, 0x80, 0x80], [0xF4, 0x8F, 0xBF, 0xBF], Array("あ😀".utf8),
            [0xC0, 0xAF], [0xE0, 0x80, 0xAF], [0xF0, 0x80, 0x80, 0xAF],
            [0xED, 0xA0, 0x80], [0xED, 0xBF, 0xBF], [0xF4, 0x90, 0x80, 0x80],
            [0x80], [0xBF], [0xFF], [0xC2, 0x7F], [0xE1, 0x80, 0xC0],
            [0xF1, 0x80, 0x80, 0x7F]
        ]
        for bytes in sequences {
            for length in 0...bytes.count {
                assertContentTypeMatchesFoundation(Array(bytes.prefix(length)))
            }
        }
    }

    func testUTF8LeadAndSecondByteSweep() {
        for lead in UInt8.min...UInt8.max {
            for second: UInt8 in [0x7F, 0x80, 0x8F, 0x90, 0x9F, 0xA0, 0xBF, 0xC0] {
                var bytes = [lead, second]
                if lead >= 0xE0 { bytes.append(0x80) }
                if lead >= 0xF0 { bytes.append(0x80) }
                assertContentTypeMatchesFoundation(bytes)
            }
        }
    }

    func testMetaCharsetRejectsTrailingLineTerminator() {
        for suffix in ["\n", "\r", "\r\n"] {
            let html = Data("<meta charset='Shift_JIS\(suffix)'>".utf8)
            XCTAssertNil(XMLCharsetDetector.declaredCharsetName(in: html), suffix.debugDescription)
        }
        XCTAssertEqual(XMLCharsetDetector.declaredCharsetName(in: Data("<meta charset='Shift_JIS'>".utf8)),
                       "Shift_JIS")
    }
}
