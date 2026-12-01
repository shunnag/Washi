import XCTest
@testable import WashiCore

final class ZipChecksumTests: XCTestCase {
    private let entryName = "payload.bin"

    private func assertRejectsWrongCRC(method: UInt16) throws {
        // 出力窓をまたぎ、最初と最後のバイトが異なる本文を使う。
        var payload = Data(repeating: 0x61, count: 131_073)
        payload[payload.count - 1] = 0x62
        var bytes = ZipBuilder.build([(entryName, payload)], method: method)
        XCTAssertEqual(try ZipArchive(data: bytes).data(forEntry: entryName), payload)

        // 単一項目で拡張フィールド・コメントがないので、末尾から中央ヘッダを特定できる。
        let central = bytes.count - 22 - 46 - entryName.utf8.count
        bytes[14] ^= 1
        bytes[central + 16] ^= 1
        let zip = try ZipArchive(data: bytes)
        XCTAssertThrowsError(try zip.data(forEntry: entryName)) {
            XCTAssertEqual($0 as? ZipError, .corruptEntry(self.entryName))
        }
    }

    func testDeflateRejectsWrongCRCWithMatchingSize() throws {
        try assertRejectsWrongCRC(method: 8)
    }

    func testStoredRejectsWrongCRCWithMatchingSize() throws {
        try assertRejectsWrongCRC(method: 0)
    }

    func testDeflateRejectsTruncatedCompressedStream() throws {
        let payload = Data(repeating: 0x61, count: 131_073)
        var bytes = ZipBuilder.build([(entryName, payload)], method: 8)
        let central = bytes.count - 22 - 46 - entryName.utf8.count
        // 展開器に渡る圧縮データを末尾の 1 バイトだけ短くする。元の長さと CRC は保つ。
        let shortSize = UInt32(central - 30 - entryName.utf8.count - 1)
        var field = Data()
        field.appendLE32(shortSize)
        for offset in [18, central + 20] {
            bytes.replaceSubrange(offset..<offset + 4, with: field)
        }
        let zip = try ZipArchive(data: bytes)
        XCTAssertThrowsError(try zip.data(forEntry: entryName)) {
            XCTAssertEqual($0 as? ZipError, .corruptEntry(self.entryName))
        }
    }
}
