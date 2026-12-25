import Darwin
import Foundation
import XCTest
@testable import MacintoGeometry

final class HeadlessPolicyTests: XCTestCase {
    func testValidRootOwnedMarkerPasses() {
        XCTAssertTrue(HeadlessPolicy.isValid(
            dirMode: S_IFDIR | 0o755, dirUID: 0,
            fileMode: S_IFREG | 0o644, fileUID: 0
        ))
        XCTAssertTrue(HeadlessPolicy.isValid(
            dirMode: S_IFDIR | 0o700, dirUID: 0,
            fileMode: S_IFREG | 0o400, fileUID: 0
        ))
    }

    func testRejectsNonRootOwnership() {
        XCTAssertFalse(HeadlessPolicy.isValid(
            dirMode: S_IFDIR | 0o755, dirUID: 501,
            fileMode: S_IFREG | 0o644, fileUID: 0
        ))
        XCTAssertFalse(HeadlessPolicy.isValid(
            dirMode: S_IFDIR | 0o755, dirUID: 0,
            fileMode: S_IFREG | 0o644, fileUID: 502
        ))
    }

    func testRejectsGroupOrWorldWritable() {
        XCTAssertFalse(HeadlessPolicy.isValid(
            dirMode: S_IFDIR | 0o775, dirUID: 0,
            fileMode: S_IFREG | 0o644, fileUID: 0
        ))
        XCTAssertFalse(HeadlessPolicy.isValid(
            dirMode: S_IFDIR | 0o755, dirUID: 0,
            fileMode: S_IFREG | 0o664, fileUID: 0
        ))
        XCTAssertFalse(HeadlessPolicy.isValid(
            dirMode: S_IFDIR | 0o755, dirUID: 0,
            fileMode: S_IFREG | 0o646, fileUID: 0
        ))
    }

    func testRejectsSymlinksAndWrongTypes() {
        XCTAssertFalse(HeadlessPolicy.isValid(
            dirMode: S_IFLNK | 0o755, dirUID: 0,
            fileMode: S_IFREG | 0o644, fileUID: 0
        ))
        XCTAssertFalse(HeadlessPolicy.isValid(
            dirMode: S_IFDIR | 0o755, dirUID: 0,
            fileMode: S_IFLNK | 0o644, fileUID: 0
        ))
        XCTAssertFalse(HeadlessPolicy.isValid(
            dirMode: S_IFDIR | 0o755, dirUID: 0,
            fileMode: S_IFDIR | 0o755, fileUID: 0
        ))
    }

    func testDiskCheckRejectsMissingRelativeAndNonRootFiles() throws {
        XCTAssertFalse(HeadlessPolicy.isEnabled(markerPath: "relative/path"))
        XCTAssertFalse(HeadlessPolicy.isEnabled(markerPath: "/nonexistent/macinto-test-marker-\(UUID().uuidString)"))

        // A file created by the test user under a temp dir must be rejected (either non-root or /tmp world-writable).
        let tmpDir = FileManager.default.temporaryDirectory.appendingPathComponent("macinto-headless-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }
        let marker = tmpDir.appendingPathComponent("headless-auto-enable")
        try Data().write(to: marker)
        XCTAssertFalse(HeadlessPolicy.isEnabled(markerPath: marker.path))
    }
}
