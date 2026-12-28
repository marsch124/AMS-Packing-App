import Foundation
import PackingCore

// Two pouches checked on one page (0.139 — his pick 17). Nothing of its own is stored: every tick is a tick of
// one of the two pouches. A thing on both lists is one line; it can only be in one of them, and it is right
// when it is in either.
extension Library {
    /// The lines of both pouches, the first one's first, a thing on both lists once. `elsewhere` is a THIRD pouch.
    public func edcTogether(_ a: String, _ b: String, today: String) -> [EDCRow] {
        let second = edcRows(id: b, today: today)
        var rows = edcRows(id: a, today: today), at: [String: Int] = [:]
        for (n, r) in rows.enumerated() { at[r.id] = n }
        for r in second {
            guard let n = at[r.id] else { rows.append(r); continue }
            rows[n].packed = rows[n].packed || r.packed
            if r.charged == true { rows[n].charged = true }
            rows[n].aside = rows[n].aside && r.aside
        }
        for n in rows.indices where !rows[n].elsewhere.isEmpty {
            let now = rows[n].item.extra[EDC_NOW_KEY]?.stringValue ?? ""
            if edcPouchesOf(rows[n].id, a, b).contains(now) { rows[n].elsewhere = "" }
        }
        return rows
    }

    /// Which of the two list this thing.
    public func edcPouchesOf(_ thingId: String, _ a: String, _ b: String) -> [String] {
        [a, b].filter { edcPouch(id: $0)?.contents.contains(thingId) == true }
    }

    /// Things on both lists, by the pouch they are packed in: the other one, checked alone, still asks for them.
    public struct EDCShared: Equatable, Sendable {
        public var inside: EDCPouch, asks: EDCPouch, things: [Item]
    }
    public func edcShared(_ a: String, _ b: String, today: String) -> [EDCShared] {
        [(a, b), (b, a)].compactMap { x, y in
            guard let p = edcPouch(id: x), let q = edcPouch(id: y) else { return nil }
            let there = edcRows(id: x, today: today).filter { $0.packed && q.contents.contains($0.id) && !q.aside.contains($0.id) }.map(\.item)
            return there.isEmpty ? nil : EDCShared(inside: p, asks: q, things: there)
        }
    }

    /// Both became right together: that is a last All Systems Go of each, though one alone may still ask for a
    /// thing that is in the other.
    public mutating func setTogetherGo(_ a: String, _ b: String, today: String) {
        guard Library.edcStatus(edcTogether(a, b, today: today)).ready else { return }
        let at = nowISO()
        for id in [a, b] { change(id) { $0.lastGo = at } }
    }

    /// A tick: into the pouch it is in already, else the first of the two that asks for it.
    public mutating func setTogetherPacked(_ a: String, _ b: String, thingId: String, _ on: Bool, today: String) {
        let mine = edcPouchesOf(thingId, a, b)
        guard on else {
            for id in mine where edcPouch(id: id)?.packed.contains(thingId) == true { setEDCPacked(id: id, thingId: thingId, false, today: today) }
            return
        }
        let now = items.first { $0.id == thingId }?.extra[EDC_NOW_KEY]?.stringValue ?? ""
        let asks = mine.filter { edcPouch(id: $0)?.aside.contains(thingId) == false }
        guard let to = asks.first(where: { $0 == now }) ?? asks.first ?? mine.first else { return }
        setEDCPacked(id: to, thingId: thingId, true, today: today)
    }

    public mutating func setTogetherAside(_ a: String, _ b: String, thingId: String, _ on: Bool, today: String) {
        for id in edcPouchesOf(thingId, a, b) { setEDCAside(id: id, thingId: thingId, on, today: today) }
    }
}
