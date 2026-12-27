import Foundation
import SQLite3

// Where the library's file lives (0.136.1).
//
// 0.136 gave the app the right to the folder PARAGON and Seedboard share (the notebook's pages). With
// such a right, SwiftData puts the store INTO that folder by itself: at the first start it copied
// Library.store there and went on with the copy, while the sync dot, which reads the app's own folder,
// looked at a file nobody wrote to any more. Since 0.136.1 the store is told to stay in the app's own
// folder (`groupContainer: .none`), and what 0.136 wrote in the shared one is brought back here, once,
// before the store is opened.
public enum StoreHome {
    static let files = ["Library.store", "Library.store-wal", "Library.store-shm", ".Library_SUPPORT", "Library_ckAssets"]
    static let moved = "Packing 0.136 - moved back"
    static let before = "Library before 0.136.1"

    /// In the shared folder while a move runs: the name of its folder for the older file. A second try
    /// finds it and goes on; a new move (after a step back to 0.136) takes a new folder.
    static let marker = "Packing is moving.txt"

    struct Broken: Error {}

    /// Is a store of ours still in the shared folder?
    public static func waits(in shared: URL) -> Bool {
        FileManager.default.fileExists(atPath: shared.appendingPathComponent(files[0]).path)
    }

    /// Brings the store in `shared` back to `own`. Nothing is deleted: the file that was in `own` goes
    /// into a folder beside it, the shared one is moved into a folder when all is done. Stopped half
    /// way, it starts again at the next launch, because the shared file still has its name. Returns
    /// whether it moved. Throws only while the shared file is untouched: the app then goes on with it.
    @discardableResult
    public static func bringBack(from shared: URL, to own: URL) throws -> Bool {
        let fm = FileManager.default
        let mark = shared.appendingPathComponent(marker)
        guard fm.fileExists(atPath: shared.appendingPathComponent(files[0]).path) else {
            // Stopped in the last step: a log without its store must not lie there for a later one.
            if fm.fileExists(atPath: mark.path) { putAway(shared); try? fm.removeItem(at: mark) }
            return false
        }
        try fm.createDirectory(at: own, withIntermediateDirectories: true)

        // 1. A whole copy beside the store, its log worked in, and looked over: a full disk or a copy
        //    that is not sound stops here, with nothing changed.
        let coming = own.appendingPathComponent("Library coming back")
        try? fm.removeItem(at: coming)
        defer { try? fm.removeItem(at: coming) }          // also when a later step fails
        do {
            try fm.createDirectory(at: coming, withIntermediateDirectories: true)
            for f in files where !f.hasSuffix("-shm") && fm.fileExists(atPath: shared.appendingPathComponent(f).path) {
                try fm.copyItem(at: shared.appendingPathComponent(f), to: coming.appendingPathComponent(f))
            }
            guard sound(coming.appendingPathComponent(files[0])) else { throw Broken() }
        }

        // 2. The older file steps aside. At a second try, what stands here may be our own copy.
        var name = (try? String(contentsOf: mark, encoding: .utf8)) ?? ""
        if name.isEmpty {
            name = free(before, in: own)
            try Data(name.utf8).write(to: mark, options: .atomic)
        }
        let aside = own.appendingPathComponent(name)
        // The store goes last, so when it is there, the set is whole.
        let whole = fm.fileExists(atPath: aside.appendingPathComponent(files[0]).path)
        try fm.createDirectory(at: aside, withIntermediateDirectories: true)
        for f in files.reversed() where fm.fileExists(atPath: own.appendingPathComponent(f).path) {
            let old = own.appendingPathComponent(f), kept = aside.appendingPathComponent(f)
            if whole || fm.fileExists(atPath: kept.path) { try fm.removeItem(at: old) } else { try fm.moveItem(at: old, to: kept) }
        }

        // 3. The copy takes its place, the store itself last.
        for f in files.reversed() where fm.fileExists(atPath: coming.appendingPathComponent(f).path) {
            try fm.moveItem(at: coming.appendingPathComponent(f), to: own.appendingPathComponent(f))
        }

        // 4. Done: the shared one is put away, the store itself first — that is what ends it. From there
        //    on nothing may fail: the app must open its own.
        let done = shared.appendingPathComponent(free(moved, in: shared))
        try fm.createDirectory(at: done, withIntermediateDirectories: true)
        try fm.moveItem(at: shared.appendingPathComponent(files[0]), to: done.appendingPathComponent(files[0]))
        putAway(shared, in: done)
        try? fm.removeItem(at: mark)
        return true
    }

    private static func putAway(_ shared: URL, in folder: URL? = nil) {
        let fm = FileManager.default
        let left = files.filter { fm.fileExists(atPath: shared.appendingPathComponent($0).path) }
        guard !left.isEmpty else { return }
        let to = folder ?? shared.appendingPathComponent(free(moved, in: shared))
        try? fm.createDirectory(at: to, withIntermediateDirectories: true)
        for f in left { try? fm.moveItem(at: shared.appendingPathComponent(f), to: to.appendingPathComponent(f)) }
    }

    private static func free(_ name: String, in folder: URL) -> String {
        var out = name, n = 2
        while FileManager.default.fileExists(atPath: folder.appendingPathComponent(out).path) { out = "\(name) \(n)"; n += 1 }
        return out
    }

    /// The copy's log is worked into it, and SQLite finds nothing wrong with it.
    private static func sound(_ file: URL) -> Bool {
        var db: OpaquePointer?
        defer { sqlite3_close(db) }
        guard sqlite3_open_v2(file.path, &db, SQLITE_OPEN_READWRITE, nil) == SQLITE_OK,
              sqlite3_exec(db, "PRAGMA wal_checkpoint(TRUNCATE)", nil, nil, nil) == SQLITE_OK else { return false }
        var s: OpaquePointer?
        defer { sqlite3_finalize(s) }
        guard sqlite3_prepare_v2(db, "PRAGMA quick_check", -1, &s, nil) == SQLITE_OK,
              sqlite3_step(s) == SQLITE_ROW, let words = sqlite3_column_text(s, 0) else { return false }
        return String(cString: words) == "ok"
    }
}
