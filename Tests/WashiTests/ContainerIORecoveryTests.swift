import Darwin
import Foundation
import XCTest
@testable import WashiCore

final class ContainerIORecoveryTests: XCTestCase {
    func testHundredsOfMappedZIPsDoNotRetainFileDescriptors() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let bytes = try ZipBuilder.build(EPUBFixtures.verticalNovelEntries())
        func descriptorCount() -> Int { (0..<1024).reduce(0) { $0 + (fcntl(Int32($1), F_GETFD) >= 0 ? 1 : 0) } }
        let before = descriptorCount()
        var retained: [ZipArchive] = []
        for index in 0..<300 {
            let url = root.appendingPathComponent("book-\(index).epub")
            try bytes.write(to: url)
            retained.append(try ZipArchive(url: url))
        }
        XCTAssertLessThanOrEqual(descriptorCount() - before, 2)
        for index in [0, 150, 299] {
            XCTAssertEqual(try retained[index].data(forEntry: "mimetype"), Data("application/epub+zip".utf8))
        }
        withExtendedLifetime(retained) {}
    }

    func testOptionalMetadataIOFailuresArePropagatedAndRecoverOnReopen() throws {
        let paths = ["mimetype", "META-INF/encryption.xml", "OEBPS/nav.xhtml", "OEBPS/toc.ncx",
                     "META-INF/com.apple.ibooks.display-options.xml", "META-INF/com.kobobooks.display-options.xml"]
        for path in paths {
            var entries = Dictionary(uniqueKeysWithValues: EPUBFixtures.verticalNovelEntries().map { ($0.name, $0.data) })
            if entries[path] == nil { entries[path] = Data("<metadata/>".utf8) }
            if path == "OEBPS/toc.ncx" { entries["OEBPS/nav.xhtml"] = Data("<html/>".utf8) }
            let url = URL(fileURLWithPath: "/tmp/synthetic.epub")
            for code in [EMFILE, EACCES] {
                XCTAssertThrowsError(try EPUBPublication(url: url,
                    reader: FaultingContainerReader(entries: entries, failingPath: path, code: code))) {
                    let error = $0 as NSError
                    XCTAssertEqual(error.domain, NSPOSIXErrorDomain, path)
                    XCTAssertEqual(error.code, Int(code), path)
                }
            }
            let recovered = try EPUBPublication(url: url, reader: FaultingContainerReader(entries: entries))
            XCTAssertEqual(recovered.readingOrder.count, 3)
        }
    }

    func testRealDescriptorExhaustionIsNotReportedAsMissingResourceOrInvalidEPUB() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let file = root.appendingPathComponent("book.epub")
        try ZipBuilder.build(EPUBFixtures.verticalNovelEntries()).write(to: file)
        let reader = FolderContainerReader(rootURL: root, readStrategy: .alwaysCopy)
        var saved = rlimit(); XCTAssertEqual(getrlimit(RLIMIT_NOFILE, &saved), 0)
        var limited = saved; limited.rlim_cur = min(saved.rlim_cur, 256)
        XCTAssertEqual(setrlimit(RLIMIT_NOFILE, &limited), 0)
        defer { _ = setrlimit(RLIMIT_NOFILE, &saved) }
        var descriptors: [Int32] = []
        while true {
            let fd = Darwin.open("/dev/null", O_RDONLY | O_CLOEXEC)
            if fd < 0 { break }
            descriptors.append(fd)
        }
        var readError: Error?, openError: Error?
        do { _ = try reader.read("book.epub") } catch { readError = error }
        do { _ = try EPUBPublication(url: file, readStrategy: .alwaysCopy) } catch { openError = error }
        for fd in descriptors { Darwin.close(fd) }
        XCTAssertNotNil(readError)
        XCTAssertNotNil(openError)
        XCTAssertFalse(readError is EPUBError)
        XCTAssertFalse(openError is EPUBError)
        XCTAssertFalse(try reader.read("book.epub").isEmpty)
        XCTAssertEqual(try EPUBPublication(url: file).readingOrder.count, 3)
    }

    func testMissingAndCorruptOptionalMetadataKeepExistingTolerance() throws {
        let reader = FaultingContainerReader(entries: [:])
        XCTAssertNil(try optionalContainerData(reader, at: "missing"))
        let corrupt = FaultingContainerReader(entries: ["bad": Data()], failingPath: "bad", code: nil)
        XCTAssertNil(try optionalContainerData(corrupt, at: "bad"))
    }

    func testFolderReadMapsCommonIOFailuresWithoutHidingThemFromOptionalReads() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let protected = root.appendingPathComponent("protected")
        try Data("secret".utf8).write(to: protected)
        try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: protected.path)
        try FileManager.default.createDirectory(
            at: root.appendingPathComponent("directory"), withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(
            atPath: root.appendingPathComponent("loop").path, withDestinationPath: "loop")
        defer {
            try? FileManager.default.setAttributes(
                [.posixPermissions: 0o600], ofItemAtPath: protected.path)
            try? FileManager.default.removeItem(at: root)
        }
        let reader = FolderContainerReader(rootURL: root, readStrategy: .alwaysCopy)

        for (path, code) in [("protected", EACCES), ("directory", EISDIR), ("loop", ELOOP)] {
            XCTAssertThrowsError(try reader.read(path), path) { error in
                guard case EPUBError.containerReadFailed(
                    path: let failedPath, reason: let reason) = error,
                    let epubError = error as? EPUBError
                else { return XCTFail("containerReadFailed ではない: \(error)") }
                XCTAssertEqual(failedPath, path)
                XCTAssertTrue(reason.hasPrefix(ContainerIOFailure.reasonPrefix), reason)
                XCTAssertTrue(ContainerIOFailure.isIOFailure(epubError))
                XCTAssertTrue(reason.contains(String(code)), reason)
            }
            XCTAssertThrowsError(try optionalContainerData(reader, at: path), path) { error in
                XCTAssertTrue(error is EPUBError, "I/O 失敗を任意メタデータの欠落にしてはいけない")
            }
        }
    }

    func testFolderReaderFollowsCurrentEditionOfTheBook() throws {
        let manager = FileManager.default
        let bookshelf = manager.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try manager.createDirectory(at: bookshelf, withIntermediateDirectories: true)
        defer { try? manager.removeItem(at: bookshelf) }
        let selection = bookshelf.appendingPathComponent("Current")
        for edition in ["First", "Second"] {
            let directory = bookshelf.appendingPathComponent(edition)
            try manager.createDirectory(at: directory, withIntermediateDirectories: false)
            try Data(edition.utf8).write(to: directory.appendingPathComponent("chapter.xhtml"))
        }

        try manager.createSymbolicLink(at: selection, withDestinationURL: bookshelf.appendingPathComponent("First"))
        let reader = FolderContainerReader(rootURL: selection, readStrategy: .alwaysCopy)
        XCTAssertEqual(try reader.read("chapter.xhtml"), Data("First".utf8))
        try manager.removeItem(at: selection)
        try manager.createSymbolicLink(at: selection, withDestinationURL: bookshelf.appendingPathComponent("Second"))
        XCTAssertEqual(reader.allPaths, ["chapter.xhtml"])
        XCTAssertTrue(reader.exists("chapter.xhtml"))
        XCTAssertEqual(try reader.read("chapter.xhtml"), Data("Second".utf8))
    }

    /// Washi-gc0: 展開済みフォルダでも、列挙するパスはすべて読み取れる。
    /// Cc を含む名前は列挙せず、書式文字(ZWNJ)を含む名前は列挙して読める。
    func testFolderListingMatchesReadablePaths() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let control = "bad\u{1}name.txt"
        let formatted = "\u{0645}\u{06CC}\u{200C}\u{062E}.txt"
        try Data("control".utf8).write(to: root.appendingPathComponent(control))
        try Data("formatted".utf8).write(to: root.appendingPathComponent(formatted))
        let reader = FolderContainerReader(rootURL: root, readStrategy: .alwaysCopy)

        XCTAssertFalse(reader.allPaths.contains(control))
        XCTAssertTrue(reader.allPaths.contains(formatted))
        for path in reader.allPaths {
            XCTAssertNoThrow(try reader.read(path), path)
        }
        XCTAssertEqual(try reader.read(formatted), Data("formatted".utf8))
    }
}

private struct FaultingContainerReader: ContainerReader {
    let entries: [String: Data]
    var failingPath: String?
    var code: Int32? = EMFILE
    var allPaths: [String] { Array(entries.keys) }
    func exists(_ path: String) -> Bool { entries[path] != nil }
    func read(_ path: String) throws -> Data {
        if path == failingPath {
            if let code { throw NSError(domain: NSPOSIXErrorDomain, code: Int(code)) }
            throw EPUBError.containerReadFailed(path: path, reason: "synthetic corrupt metadata")
        }
        guard let bytes = entries[path] else { throw EPUBError.resourceNotFound(path) }
        return bytes
    }
}
