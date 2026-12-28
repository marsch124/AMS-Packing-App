import Foundation
import PackingCore

// The two moves between the store and the library in memory — reading everything,
// and storing the difference. The app's LibraryModel makes exactly these moves and
// only publishes what they answer; they live here so a model test can reach them
// (the spec pass, 2026-10-05: reload, commit and a refusing store had no test).
//
// ⚠️ What they cost (the spec pass, 2026-10-05 — written down so a rewrite decides it
// on purpose): `save` rebuilds EVERY record of the library — base64-decoding every
// photo — and diffs them all, so the cost of one tick grows with the library and its
// photos; `load` reads the whole store, and runs on every iCloud notification. Fine
// at a few thousand records; the first thing to change if a tick ever feels slow.

public enum StoreSession {
    /// Read everything the store holds. Twins of a key (CloudKit cannot keep a key
    /// unique) are settled by rule, and the survivors written again so the store
    /// drops the losers — both devices end up holding the same records. Only the
    /// survivors of keys with a twin that says something ELSE are written: twins
    /// identical to their survivor are left alone (0.94, `planTwins`).
    ///
    /// `held` is what the store is believed to hold, rebuilt from the LIBRARY, not
    /// from what was read: records the library cannot see (a line of a trip deleted on
    /// the other device, a table a newer build added) are therefore never in it, and a
    /// later difference never deletes them.
    public static func load(_ store: LibraryStore) throws -> (library: Library, held: [StoredRecord]) {
        var none: EDCTwinsKnown = [:]
        return try load(store, twins: &none)
    }

    /// `twins` (0.140): what this device last knew its pairs of rows to say (`Library.mergeEDCTwins`), brought up to date.
    public static func load(_ store: LibraryStore, twins: inout EDCTwinsKnown) throws -> (library: Library, held: [StoredRecord]) {
        let all = try store.loadAll(), settled = settleDuplicates(all, known: twins)
        if !settled.dropped.isEmpty {
            let winners = Dictionary(settled.kept.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
            let losers = Set(settled.dropped.filter { !(winners[$0.id]?.identical(to: $0) ?? false) }.map(\.id))
            if !losers.isEmpty { try store.apply(RecordChanges(puts: settled.kept.filter { losers.contains($0.id) })) }
        }
        twins = Library.edcTwinsKnown(all, settled: settled.kept)
        var library = Library(records: settled.kept)
        // Rows whose note or "How many" an older build froze from their thing follow the
        // thing again (spec 04, the spec pass of 5 Oct 2026). Nothing on screen changes;
        // only a place that still holds a copy is written, so a load with none writes nothing.
        let loaded = library.records()
        if library.letCopiedAnswersFollowTheirThings() > 0 {
            try store.apply(recordChanges(from: loaded, to: library.records()))
        }
        return (library, library.records())
    }

    /// Store what changed between `held` and `next`. nil = nothing changed and
    /// nothing was written. A store that refuses throws, and nothing is believed
    /// written: the caller keeps its old library and its old `held`.
    public static func save(_ next: Library, held: [StoredRecord], to store: LibraryStore) throws -> [StoredRecord]? {
        try saveReturningChanges(next, held: held, to: store)?.records
    }

    /// `save`, and what it wrote (0.105: the change is this device's undo step — `UndoBook.record` — and
    /// is not worked out twice).
    public static func saveReturningChanges(_ next: Library, held: [StoredRecord],
                                            to store: LibraryStore) throws -> (records: [StoredRecord], changes: RecordChanges)? {
        let records = next.records()
        let changes = recordChanges(from: held, to: records)
        guard !changes.isEmpty else { return nil }
        try store.apply(changes)
        return (records, changes)
    }
}
