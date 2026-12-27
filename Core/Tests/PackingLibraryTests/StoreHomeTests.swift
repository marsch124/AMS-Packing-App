import SQLite3
import XCTest
@testable import PackingLibrary

/// 0.136 left the store in the shared folder: it comes back whole, and the older one is kept. Real
/// SQLite files, with a log that is not yet worked in, as an app that was just shut leaves them.
final class StoreHomeTests: XCTestCase {
    private let fm = FileManager.default
    private var root = URL(fileURLWithPath: "/"), own = URL(fileURLWithPath: "/"), shared = URL(fileURLWithPath: "/")

    override func setUpWithError() throws {
        root = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        own = root.appendingPathComponent("own"); shared = root.appendingPathComponent("shared")
        for d in [own, shared] { try fm.createDirectory(at: d, withIntermediateDirectories: true) }
    }
    override func tearDown() { try? fm.removeItem(at: root) }

    /// A store holding `word`, which stands in the log only.
    private func make(_ dir: URL, _ word: String) throws {
        let made = root.appendingPathComponent(UUID().uuidString)
        try fm.createDirectory(at: made, withIntermediateDirectories: true)
        var db: OpaquePointer?
        XCTAssertEqual(sqlite3_open(made.appendingPathComponent("Library.store").path, &db), SQLITE_OK)
        sqlite3_exec(db, "PRAGMA journal_mode=WAL; CREATE TABLE t(w); PRAGMA wal_checkpoint(TRUNCATE); INSERT INTO t VALUES('\(word)')", nil, nil, nil)
        for f in ["Library.store", "Library.store-wal", "Library.store-shm"] {
            try? fm.removeItem(at: dir.appendingPathComponent(f))
            try fm.copyItem(at: made.appendingPathComponent(f), to: dir.appendingPathComponent(f))
        }
        sqlite3_close(db)
    }
    private func word(_ dir: URL) -> String? {
        var db: OpaquePointer?, s: OpaquePointer?
        defer { sqlite3_finalize(s); sqlite3_close(db) }
        guard sqlite3_open_v2(dir.appendingPathComponent("Library.store").path, &db, SQLITE_OPEN_READWRITE, nil) == SQLITE_OK,
              sqlite3_prepare_v2(db, "SELECT w FROM t", -1, &s, nil) == SQLITE_OK, sqlite3_step(s) == SQLITE_ROW else { return nil }
        return String(cString: sqlite3_column_text(s, 0))
    }
    private func there(_ dir: URL, _ f: String) -> Bool { fm.fileExists(atPath: dir.appendingPathComponent(f).path) }

    func testTheStoreComesBackAndTheOlderIsKept() throws {
        try make(own, "old")
        XCTAssertFalse(try StoreHome.bringBack(from: shared, to: own))
        try make(shared, "new")
        try fm.createDirectory(at: shared.appendingPathComponent(".Library_SUPPORT"), withIntermediateDirectories: true)
        try Data("big".utf8).write(to: shared.appendingPathComponent(".Library_SUPPORT/photo"))
        XCTAssertTrue(try StoreHome.bringBack(from: shared, to: own))
        XCTAssertEqual(word(own), "new")
        XCTAssertTrue(there(own, ".Library_SUPPORT/photo"))
        XCTAssertEqual(word(own.appendingPathComponent(StoreHome.before)), "old")
        XCTAssertEqual(word(shared.appendingPathComponent(StoreHome.moved)), "new")
        for f in StoreHome.files + [StoreHome.marker] { XCTAssertFalse(there(shared, f), f) }
        // Back to 0.136 and up again: a new round, the last one's files all kept.
        try make(shared, "newer")
        XCTAssertTrue(try StoreHome.bringBack(from: shared, to: own))
        XCTAssertEqual(word(own), "newer")
        XCTAssertEqual(word(own.appendingPathComponent(StoreHome.before + " 2")), "new")
        XCTAssertEqual(word(own.appendingPathComponent(StoreHome.before)), "old")
    }

    func testStoppedHalfWayItGoesOn() throws {
        // Stopped once the copy stood in its place, the shared one not yet put away.
        try make(own, "copy"); try make(shared, "new")
        let aside = own.appendingPathComponent(StoreHome.before)
        try fm.createDirectory(at: aside, withIntermediateDirectories: true)
        try make(aside, "old")
        try Data(StoreHome.before.utf8).write(to: shared.appendingPathComponent(StoreHome.marker))
        XCTAssertTrue(try StoreHome.bringBack(from: shared, to: own))
        XCTAssertEqual(word(own), "new")
        XCTAssertEqual(word(aside), "old")
        // Stopped in the last step: the log left alone is put away, his store untouched.
        try Data(StoreHome.before.utf8).write(to: shared.appendingPathComponent(StoreHome.marker))
        try Data("log".utf8).write(to: shared.appendingPathComponent("Library.store-wal"))
        XCTAssertFalse(try StoreHome.bringBack(from: shared, to: own))
        XCTAssertFalse(there(shared, "Library.store-wal"))
        XCTAssertEqual(word(own), "new")
    }

    func testABrokenCopyChangesNothing() throws {
        try make(own, "old")
        try Data(repeating: 7, count: 9000).write(to: shared.appendingPathComponent("Library.store"))
        XCTAssertThrowsError(try StoreHome.bringBack(from: shared, to: own))
        XCTAssertEqual(word(own), "old")
        XCTAssertTrue(there(shared, "Library.store"))
        XCTAssertFalse(there(own, "Library coming back"))
    }
}
