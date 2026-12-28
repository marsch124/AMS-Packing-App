import Foundation
import PackingCore

// Coming home (0.139 — his pick 18): "Everything back?", with ticks of its own on the pouch's `edc` key.
//   back, backAt   ticked back, and the moment of his last tap there: six hours, as the other ticks
//   missing        what is not back. It does NOT run out: it stays until he ticks it back or packs it again
//   missingWas     what was missing before this check began: his only tick taken back again ends the check,
//                  and `missing` is as it was
//
// From his first tick on, everything still unticked IS missing. So nothing has to be finished or saved: closed
// half-way, or the app put away, the pouch still names what he has not seen.

public struct EDCComingHome: Equatable, Sendable {
    public struct Row: Equatable, Sendable, Identifiable {
        public var id: String { item.id }
        public var item: Item
        public var back: Bool
        public init(item: Item, back: Bool) { self.item = item; self.back = back }
    }
    /// The things to look for.
    public var rows: [Row]
    /// Not back, in the pouch's order.
    public var missing: [Item]
    /// Left behind when he last packed: not asked for.
    public var left: [Item]
    /// A check is under way: ticked within the last six hours.
    public var running: Bool
}

extension Library {
    public func edcComingHome(id: String, today: String) -> EDCComingHome {
        guard let p = edcPouch(id: id) else { return EDCComingHome(rows: [], missing: [], left: [], running: false) }
        let all = edcRows(id: id, today: today).filter(\.broken.isEmpty)
        // Now in another pouch: not looked for here. Left behind on the last round: it never went out.
        let asked = all.filter { p.missing.contains($0.id) || p.back.contains($0.id) || ($0.elsewhere.isEmpty && !p.leftLast.contains($0.id)) }
        return EDCComingHome(rows: asked.map { .init(item: $0.item, back: p.back.contains($0.id)) },
                             missing: all.filter { p.missing.contains($0.id) }.map(\.item),
                             left: all.filter { row in p.leftLast.contains(row.id) && !asked.contains { $0.id == row.id } }.map(\.item),
                             running: Library.edcFresh(p.backAt))
    }

    /// It is back, or not after all. One that was still missing from an earlier check is only taken off the
    /// missing ones: that alone starts no new check, or everything else would be missing again. `anew`: he asked
    /// for a new check.
    public mutating func setEDCBack(id: String, thingId: String, _ on: Bool, anew: Bool = false, today: String) {
        let now = edcComingHome(id: id, today: today)
        guard now.rows.contains(where: { $0.id == thingId }) else { return }
        if !now.running, !on { return }
        if !now.running, !anew, now.missing.contains(where: { $0.id == thingId }) { foundAgain(thingId); return }
        if !now.running { change(id) { $0.missingWas = $0.missing } }
        if on { foundAgain(thingId, checking: id) }
        change(id) { p in
            if on { p.back.insert(thingId) } else { p.back.remove(thingId) }
            if p.back.isEmpty {
                // His only tick, taken back: no check at all.
                p.missing = p.missingWas; p.missingWas = []; p.backAt = ""
                return
            }
            p.backAt = nowISO()
            p.missing = Set(now.rows.map(\.id)).subtracting(p.back)
        }
    }

    /// Check everything again while a check runs: every tick off. What is not back stays named.
    public mutating func endEDCBack(id: String) {
        change(id) { $0.back = []; $0.backAt = ""; $0.missingWas = [] }
    }

    /// Ticked back or packed: no pouch misses it any more. `checking`: the pouch he ticks it in, which keeps what
    /// was missing before, in case he takes the tick back.
    mutating func foundAgain(_ thingId: String, checking: String = "") {
        for p in edcPouches() where p.missing.contains(thingId) || p.missingWas.contains(thingId) {
            change(p.id) { q in
                if q.missing.remove(thingId) != nil, Library.edcFresh(q.backAt) { q.back.insert(thingId) }
                if q.id != checking { q.missingWas.remove(thingId) }
            }
        }
    }
}
