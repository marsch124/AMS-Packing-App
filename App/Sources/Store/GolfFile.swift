import Foundation

/// The file of AMS Golf Companion, remembered on this device once he has chosen it (0.148, his ask of 1 Jan 2027):
/// new courses come in by themselves. It is only ever read.
enum GolfFile {
    static let key = "ams.notebook.golfFile"
    /// The courses as this device found them in the file the last time (`GolfCourse.mark`).
    static let seenKey = "ams.notebook.golfSeen"
    static var seen: [String] {
        get { UserDefaults.standard.stringArray(forKey: seenKey) ?? [] }
        set { UserDefaults.standard.set(newValue, forKey: seenKey) }
    }
    static var known: Bool { UserDefaults.standard.data(forKey: key) != nil }

    #if os(macOS)
    private static let make: URL.BookmarkCreationOptions = [.withSecurityScope, .securityScopeAllowOnlyReadAccess], open: URL.BookmarkResolutionOptions = [.withSecurityScope, .withoutUI]
    #else
    private static let make: URL.BookmarkCreationOptions = [], open: URL.BookmarkResolutionOptions = [.withoutUI]
    #endif

    /// What the file he chose holds now; nil = it cannot be read.
    static func read(_ url: URL) async -> Data? { await timed { clock in inside(url) { contents(url, clock) } } }

    /// Kept for the next time; false = this device does not let the app remember it, and the one before is forgotten too.
    @discardableResult static func remember(_ url: URL) -> Bool {
        guard let mark = mark(url) else { UserDefaults.standard.removeObject(forKey: key); return false }
        UserDefaults.standard.set(mark, forKey: key)
        return true
    }

    /// The remembered file as it is now; nil = it is gone, in the Trash, or not on this device yet.
    static func again() async -> Data? {
        guard let old = UserDefaults.standard.data(forKey: key) else { return nil }
        return await timed { clock in
            var stale = false
            guard let url = try? URL(resolvingBookmarkData: old, options: open, relativeTo: nil, bookmarkDataIsStale: &stale),
                  !url.pathComponents.contains(where: { $0 == ".Trash" || $0 == ".Trashes" }) else { return nil }
            let data = inside(url) { contents(url, clock) }
            // Another file chosen in the meantime stays.
            if stale, data != nil, let fresh = mark(url), UserDefaults.standard.data(forKey: key) == old { UserDefaults.standard.set(fresh, forKey: key) }
            return data
        }
    }

    private static func mark(_ url: URL) -> Data? {
        inside(url) { try? url.bookmarkData(options: make, includingResourceValuesForKeys: nil, relativeTo: nil) }
    }

    private static func inside<T>(_ url: URL, _ work: () -> T) -> T {
        let granted = url.startAccessingSecurityScopedResource()
        defer { if granted { url.stopAccessingSecurityScopedResource() } }
        return work()
    }

    /// Through the file coordinator: it brings the file from iCloud first, and never hands over one half written.
    private static func contents(_ url: URL, _ coordinator: NSFileCoordinator) -> Data? {
        var data: Data?, wrong: NSError?
        coordinator.coordinate(readingItemAt: url, options: [], error: &wrong) { data = try? Data(contentsOf: $0) }
        return data
    }

    /// iCloud may be slow or away: after 20 seconds the reading is given up, and the page says so.
    private static func timed(_ work: @escaping @Sendable (NSFileCoordinator) -> Data?) async -> Data? {
        let box = Box()
        return await withCheckedContinuation { (c: CheckedContinuation<Data?, Never>) in
            box.waiting = c
            DispatchQueue.global(qos: .userInitiated).async { box.end(work(box.coordinator)) }
            DispatchQueue.global().asyncAfter(deadline: .now() + 20) { box.coordinator.cancel(); box.end(nil) }
        }
    }

    /// Answers once, whichever comes first.
    private final class Box: @unchecked Sendable {
        let coordinator = NSFileCoordinator()
        var waiting: CheckedContinuation<Data?, Never>?
        private let lock = NSLock()
        func end(_ data: Data?) {
            lock.lock(); let c = waiting; waiting = nil; lock.unlock()
            c?.resume(returning: data)
        }
    }
}
