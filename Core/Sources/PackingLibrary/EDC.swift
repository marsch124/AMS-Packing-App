import Foundation
import PackingCore

// EDC pouches (0.136 — his ask of 27 Dec 2026): Office, City, Hygiene, Travel & Hiking.
//
// A POUCH IS A THING (as a bag is), so it has its own page, photos and care and is in AMS
// Inventory too. What makes it a pouch is ONE extra key on it (`edc`): its place in the row,
// icon, colour, what belongs in it, and the check under way. The things in it are the same
// things as everywhere else — no copies.
//
// 🚨 NOT a kit (ThingKits): a kit holds a thing in ONE place, and `templatesForTrips` puts the
// kit on a trip in the place of a thing inside it. Keys and a passport belong to several
// pouches and must stay themselves on a trip's list, so a pouch never writes `kitContents`.
//
// A thing may BELONG to several pouches; it is IN one at a time (`edcNow` on the thing).

public let EDC_KEY = "edc"
/// On a thing: the id of the pouch it is in now.
public let EDC_NOW_KEY = "edcNow"
/// On a thing: how to use it, one step a line.
public let HOW_TO_KEY = "howToUse"
/// AMS Inventory's own care list on a thing (read, and its `last` written by Done today).
let INV_CARE_KEY = "invCare"

public enum EDCPhoto: String, CaseIterable, Sendable {
    case open, closed, empty
    public var title: String {
        switch self {
        case .open: return "Packed, open"
        case .closed: return "Packed, closed"
        case .empty: return "Empty pouch"
        }
    }
}

public struct EDCPouch: Equatable, Sendable, Identifiable {
    public var id: String
    public var name: String
    public var icon: String
    public var colour: String
    public var order: Double
    /// The things that belong in it, in his order.
    public var contents: [String]
    var packed: Set<String>
    var charged: Set<String>
    /// Left behind, this time only (0.138).
    var aside: Set<String> = []
    /// His last tap on a tick, a charge or \u{2298} (ISO). Six hours later all three are gone.
    var tickedAt: String = ""
    /// When everything was last found right (ISO), "" = the check is not finished.
    public var checkedAt: String
    public var photos: [EDCPhoto: String]
    /// The last All Systems Go (ISO, 0.139). It stays when the ticks clear.
    public var lastGo: String = ""
    /// Coming home (0.139, EDCComingHome.swift): ticked back, his last tap there, and what is not back.
    var back: Set<String> = []
    var backAt: String = ""
    var missing: Set<String> = []
    /// Not back before the check under way began: put back when that check is taken back.
    var missingWas: Set<String> = []
    /// Left behind when he last packed. Only a pack or \u{2298} tap changes it: a later charge tick or Start a new
    /// check clears `aside`, not this.
    var leftLast: Set<String> = []

    /// The name without "EDC " in front, for the small button on Home.
    public var short: String {
        let n = name.lowercased().hasPrefix("edc ") ? jsTrim(String(name.dropFirst(4))) : name
        return n.isEmpty ? name : n
    }
}

/// One line of a pouch.
public struct EDCRow: Equatable, Sendable, Identifiable {
    public var id: String { item.id }
    public var item: Item
    public var packed: Bool
    /// nil = no battery.
    public var charged: Bool?
    /// What care is due ("" = none).
    public var careDue: String
    /// Left behind, this time only: not counted, not asked for.
    public var aside: Bool
    /// The OTHER pouch it is in now ("" = none).
    public var elsewhere: String
    /// "Broken: the zip" ("" = no): out of the check until he says it is fixed (0.140).
    public var broken = ""
    /// "Lent to Kim \u{00B7} 1 Dec 2026" ("" = no): out of the check until it is back (0.145).
    public var lent = ""
}

public struct EDCStatus: Equatable, Sendable {
    public var total = 0, packed = 0, batteries = 0, charged = 0, careDue = 0, aside = 0, broken = 0, lent = 0
    /// What All Systems Go leaves out, as it stands beside it: " · 1 left behind · 1 broken".
    public var without: String { (aside > 0 ? " \u{00B7} \(aside) left behind" : "") + (broken > 0 ? " \u{00B7} \(broken) broken" : "") + (lent > 0 ? " \u{00B7} \(lent) lent out" : "") }
    public var allPacked: Bool { total > 0 && packed == total }
    public var ready: Bool { allPacked && charged == batteries && careDue == 0 }
    /// With what All Systems Go leaves out.
    public var fullWords: String { ready ? words + without : words }
    /// The few words on Home's button, before it is ready.
    public var words: String {
        if total == 0 { return aside > 0 ? "All left behind" : broken > 0 ? "All broken" : lent > 0 ? "All lent out" : "Nothing in it yet" }
        if packed < total { return "\(packed) of \(total) packed" }
        if charged < batteries { return "\(batteries - charged) to charge" }
        if careDue > 0 { return "Care due" }
        return "All Systems Go"
    }
    /// The same in one or two words, beside the name on Home's small button (0.150).
    public var short: String {
        let out = aside + broken + lent
        if total == 0 { return out > 0 ? "All out" : "Empty" }
        if packed < total { return "\(packed)/\(total)" }
        if charged < batteries { return "Charge \(batteries - charged)" }
        if careDue > 0 { return "Care due" }
        return out > 0 ? "Go, \(out) out" : "Go"
    }
}

extension Library {
    public static let edcColours = ["#c89600", "#2f6fe0", "#7c5cd6", "#8f5b34", "#2f9e63", "#dd7324", "#6f7d1c", "#64748b"]
    static let edcFirst: [(name: String, icon: String, colour: String)] = [
        ("EDC Office", "briefcase", "#c89600"), ("EDC City", "city", "#2f6fe0"),
        ("EDC Hygiene", "toothbrush", "#7c5cd6"), ("EDC Travel & Hiking", "hiking", "#8f5b34"),
    ]

    /// As a grab list (his ask, 28 Dec 2026): ticks, charges and what is left behind clear themselves six
    /// hours after his last tap. Nothing is written then: they are simply not read any more, so two devices
    /// never sync a clearing over fresh ticks. 0.136 and 0.137 kept no time of a tap: there `checkedAt` counts.
    static func edcLastTap(_ o: [String: JSONValue]) -> String {
        let t = o["tickedAt"]?.stringValue ?? ""
        return t.isEmpty ? o["checkedAt"]?.stringValue ?? "" : t
    }

    static func edcFresh(_ lastTap: String, at now: Date = PackingEnv.now()) -> Bool {
        guard let last = edcMoment(lastTap) else { return false }
        return now.timeIntervalSince(last) <= GrabState.resetHours * 3600
    }

    static func edcMoment(_ iso: String) -> Date? {
        let f = ISO8601DateFormatter(); f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f.date(from: iso)
    }

    static func edcCleared(_ o: [String: JSONValue]) -> [String: JSONValue] {
        var o = o
        for k in ["packed", "charged", "aside"] where o[k] != nil { o[k] = .array([]) }
        if o["checkedAt"] != nil { o["checkedAt"] = .string("") }
        return o
    }

    /// The same for the coming home check's own ticks. What is missing stays.
    static func backCleared(_ o: [String: JSONValue]) -> [String: JSONValue] {
        var o = o
        if o["back"] != nil { o["back"] = .array([]) }
        return o
    }

    /// A thing's record as it was before a step, for Undo. When the step's tap began a new round, the ticks
    /// before it had run out: they are not brought back, or they would count as fresh beside a newer tick
    /// of the other device. A step without such a tap is taken back as it was.
    static func beforeStep(_ before: StoredRecord?, after: StoredRecord?) -> StoredRecord? {
        guard var r = before, r.table == .items, case .object(let b)? = r.json[EDC_KEY], case .object(let a)? = after?.json[EDC_KEY] else { return before }
        func began(_ was: String, _ now: String) -> Bool { was != now && edcMoment(now).map { !edcFresh(was, at: $0) } == true }
        var o = b
        if began(edcLastTap(b), edcLastTap(a)) {
            if o["left"] == nil { o["left"] = .array(leftIds(o).map { .string($0) }) }
            o = edcCleared(o)
        }
        if began(b["backAt"]?.stringValue ?? "", a["backAt"]?.stringValue ?? "") { o = backCleared(o) }
        r.json[EDC_KEY] = .object(o)
        return r
    }

    // MARK: Reading

    /// Left behind on the last round. A pouch last packed on 0.138 has no such list: there the ticks as they lie.
    private static func leftIds(_ o: [String: JSONValue]) -> [String] {
        func ids(_ k: String) -> [String]? { o[k]?.arrayValue?.compactMap(\.stringValue) }
        if let left = ids("left") { return left }
        let packed = Set(ids("packed") ?? [])
        return (ids("aside") ?? []).filter { !packed.contains($0) }
    }

    static func edcPouch(_ it: Item) -> EDCPouch? {
        guard case .object(let o)? = it.extra[EDC_KEY] else { return nil }
        func ids(_ k: String) -> [String] {
            guard case .array(let a)? = o[k] else { return [] }
            var seen = Set<String>()
            return a.compactMap(\.stringValue).filter { !$0.isEmpty && $0 != it.id && seen.insert($0).inserted }
        }
        var photos: [EDCPhoto: String] = [:]
        if case .object(let p)? = o["photos"] {
            // Only one still on the thing: taken off on its page (or in Inventory) it is gone here too.
            for role in EDCPhoto.allCases { if let id = p[role.rawValue]?.stringValue, it.photos.contains(id) { photos[role] = id } }
        }
        var order = 0.0
        if case .number(let n)? = o["order"], n.isFinite { order = n }
        // One finished on 0.136 or 0.137 counts from then on, also once it is not right any more.
        let ticked = edcLastTap(o), checked = o["checkedAt"]?.stringValue ?? ""
        let fresh = edcFresh(ticked)
        let packed = fresh ? Set(ids("packed")) : []
        let backAt = o["backAt"]?.stringValue ?? "", lastGo = o["lastGo"]?.stringValue ?? ""
        return EDCPouch(id: it.id, name: it.name, icon: o["icon"]?.stringValue ?? "", colour: o["colour"]?.stringValue ?? "",
                        order: order, contents: ids("contents"), packed: packed, charged: fresh ? Set(ids("charged")) : [],
                        aside: fresh ? Set(ids("aside")).subtracting(packed) : [], tickedAt: ticked, checkedAt: fresh ? checked : "", photos: photos,
                        // One that was right on 0.138 is known by its `checkedAt`, which lies there still: the later one.
                        lastGo: max(lastGo, checked), back: edcFresh(backAt) ? Set(ids("back")) : [], backAt: backAt,
                        missing: Set(ids("missing")), missingWas: Set(ids("missingWas")), leftLast: Set(leftIds(o)))
    }

    private static func writeEDC(_ p: EDCPouch, on it: inout Item) {
        // Keys a newer version of the app wrote are kept.
        var o: [String: JSONValue] = [:]
        if case .object(let have)? = it.extra[EDC_KEY] { o = have }
        func list(_ s: [String]) -> JSONValue { .array(s.map { .string($0) }) }
        o["icon"] = .string(p.icon); o["colour"] = .string(p.colour); o["order"] = .number(p.order)
        o["contents"] = list(p.contents)
        // Run out: left as they lie. A new colour is no clearing, or its Undo would bring the old ticks back
        // beside a new one of the other device. A tap has set its moment first, so it does write them.
        if edcFresh(p.tickedAt) {
            o["packed"] = list(p.contents.filter(p.packed.contains)); o["charged"] = list(p.contents.filter(p.charged.contains))
            o["aside"] = list(p.contents.filter(p.aside.contains)); o["tickedAt"] = .string(p.tickedAt)
            o["checkedAt"] = .string(p.checkedAt)
        }
        // "" = the check was ended by hand: written too, or the other device would go on with it.
        if edcFresh(p.backAt) || (p.backAt.isEmpty && !(o["backAt"]?.stringValue ?? "").isEmpty) {
            o["back"] = list(p.contents.filter(p.back.contains)); o["backAt"] = .string(p.backAt)
        }
        if !p.missingWas.isEmpty || o["missingWas"] != nil { o["missingWas"] = list(p.contents.filter(p.missingWas.contains)) }
        if !p.leftLast.isEmpty || o["left"] != nil { o["left"] = list(p.contents.filter(p.leftLast.contains)) }
        if !p.missing.isEmpty || o["missing"] != nil { o["missing"] = list(p.contents.filter(p.missing.contains)) }
        if !p.lastGo.isEmpty { o["lastGo"] = .string(p.lastGo) }
        o["photos"] = .object(Dictionary(uniqueKeysWithValues: p.photos.map { ($0.key.rawValue, .string($0.value)) }))
        it.extra[EDC_KEY] = .object(o)
    }

    /// His pouches, in his order.
    public func edcPouches() -> [EDCPouch] {
        items.filter { !$0.retired && !Library.isGone($0) }.compactMap(Library.edcPouch)
            .sorted { ($0.order, $0.name.lowercased(), $0.id) < ($1.order, $1.name.lowercased(), $1.id) }
    }

    public func edcPouch(id: String) -> EDCPouch? { items.first { $0.id == id }.flatMap(Library.edcPouch) }

    /// The lines of a pouch: a thing deleted, given away or put aside is not asked for.
    public func edcRows(id: String, today: String) -> [EDCRow] {
        guard let p = edcPouch(id: id) else { return [] }
        let wanted = Set(p.contents)
        var byId: [String: Item] = [:], pouches: [String: String] = [:]
        for it in items {
            if wanted.contains(it.id), !it.retired, !Library.isGone(it) { byId[it.id] = it }
            if it.id != id, it.extra[EDC_KEY] != nil, !it.retired, !Library.isGone(it) { pouches[it.id] = it.name }
        }
        return p.contents.compactMap { tid in
            guard let it = byId[tid] else { return nil }
            let now = it.extra[EDC_NOW_KEY]?.stringValue ?? ""
            // Broken: nothing is asked of it (0.140).
            let broken = Library.brokenWords(it)
            if Library.isOut(it) { return EDCRow(item: it, packed: false, charged: nil, careDue: "", aside: false, elsewhere: "", broken: broken, lent: Library.lentLine(it)) }
            return EDCRow(item: it, packed: p.packed.contains(tid) && now == id,
                          charged: Library.hasBattery(it) ? p.charged.contains(tid) : nil,
                          careDue: Library.edcDue(it, today: today), aside: p.aside.contains(tid), elsewhere: pouches[now] ?? "")
        }
    }

    public func edcStatus(id: String, today: String) -> EDCStatus { Library.edcStatus(edcRows(id: id, today: today)) }

    public static func edcStatus(_ all: [EDCRow]) -> EDCStatus {
        let rows = all.filter { !$0.aside && $0.out.isEmpty }, broken = all.filter { !$0.broken.isEmpty }.count, lent = all.filter { $0.broken.isEmpty && !$0.lent.isEmpty }.count
        return EDCStatus(total: rows.count, packed: rows.filter(\.packed).count, batteries: rows.filter { $0.charged != nil }.count,
                  charged: rows.filter { $0.charged == true }.count, careDue: rows.filter { !$0.careDue.isEmpty }.count,
                  aside: all.count - rows.count - broken - lent, broken: broken, lent: lent)
    }

    /// The pouches a thing belongs to, and the one it is in now.
    public func edcsOf(thingId: String) -> (belongs: [EDCPouch], now: String) {
        let all = edcPouches().filter { $0.contents.contains(thingId) }
        let now = items.first { $0.id == thingId }?.extra[EDC_NOW_KEY]?.stringValue ?? ""
        return (all, all.contains { $0.id == now } ? now : "")
    }

    /// What can go into a pouch: his things in use, not already in it, never a pouch or a reminder.
    public func edcCandidates(id: String, matching query: String) -> [Item] {
        guard let p = edcPouch(id: id) else { return [] }
        let have = Set(p.contents), q = normName(query)
        return ownThings()
            .filter { !have.contains($0.id) && !$0.retired && $0.extra[EDC_KEY] == nil && $0.extra["gone"] == nil && $0.itemType != "reminder"
                && (q.isEmpty || normName($0.name).contains(q)) }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    // MARK: Care — Packing's own schedule, or Inventory's list once Inventory keeps one

    /// Inventory's care tasks on a thing; nil = it keeps none, so Packing's own schedule counts.
    static func inventoryCare(_ it: Item) -> [(id: String, what: String, every: Int, last: String)]? {
        guard case .array(let rows)? = it.extra[INV_CARE_KEY] else { return nil }
        return rows.compactMap { r in
            var every = 0
            if case .number(let n)? = r["everyDays"], n.isFinite, n > 0, n < 100_000 { every = Int(n) }
            return (r["id"]?.stringValue ?? "", r["what"]?.stringValue ?? "", every, r["last"]?.stringValue ?? "")
        }
    }

    /// One care task of a thing. `next` "" = never done, or no schedule.
    public struct CareLine: Equatable, Sendable {
        public var what: String
        public var every: Int
        public var next: String
        public var due: Bool
    }

    /// A thing's care, Inventory's list or Packing's schedule. A task Inventory never saw done is not
    /// held against the pouch: only Inventory knows the day it counts from.
    public static func careLines(_ it: Item, today: String) -> [CareLine] {
        if let tasks = inventoryCare(it) {
            return tasks.map { t in
                let next = t.every > 0 ? addDays(t.last, t.every) : ""
                return CareLine(what: t.what.isEmpty ? "Care" : t.what, every: t.every, next: next, due: !next.isEmpty && next <= today)
            }
        }
        guard let s = maintenanceStatus(it, today) else { return [] }
        let first = (it.maintenance?.notes ?? "").split(separator: "\n").first.map(String.init) ?? ""
        return [CareLine(what: first.isEmpty ? "Care" : String(first.prefix(60)), every: s.intervalDays, next: s.nextDue,
                         due: s.scheduled && (s.days ?? 1) <= 0)]
    }

    /// The care that is due on or before today, in a few words ("" = none).
    public static func careDueNow(_ it: Item, today: String) -> String {
        guard let l = careLines(it, today: today).first(where: \.due) else { return "" }
        return l.next == today ? "\(l.what), due today" : "\(l.what), due \(dayWords(l.next))"
    }

    /// Done today: every care task that is due now.
    public mutating func edcCareDone(thingId: String, today: String) {
        guard let it = items.first(where: { $0.id == thingId }) else { return }
        // Each task on its own, and its day kept: EDCCare.swift (0.140).
        let lines = Library.careLines(it, today: today)
        edcCareDone(thingId: thingId, tasks: lines.indices.filter { lines[$0].due }, today: today)
    }

    // MARK: How to use

    public static func howTo(_ it: Item) -> [String] {
        guard case .array(let a)? = it.extra[HOW_TO_KEY] else { return [] }
        return a.compactMap(\.stringValue).filter { !$0.isEmpty }
    }

    /// One step a line; blank lines go.
    public static func setHowTo(_ it: inout Item, text: String) {
        let steps = text.split(whereSeparator: \.isNewline).map { jsTrim(String($0)) }.filter { !$0.isEmpty }
        it.extra[HOW_TO_KEY] = steps.isEmpty ? nil : .array(steps.map { .string($0) })
    }

    // MARK: Making and changing pouches

    /// His four, when he has none. A thing he already has with the name becomes the pouch.
    public mutating func setUpEDCs() {
        guard edcPouches().isEmpty else { return }
        for f in Library.edcFirst { _ = addEDC(name: f.name, icon: f.icon, colour: f.colour) }
    }

    @discardableResult
    public mutating func addEDC(name: String, icon: String = "", colour: String = "") -> String? {
        let clean = jsTrim(name)
        guard !clean.isEmpty else { return nil }
        let have = items.first { normName($0.name) == normName(clean) }
        if have?.extra[EDC_KEY] != nil { return nil }
        let all = edcPouches()
        guard let id = have?.id ?? addThing(name: clean)?.id else { return nil }
        let p = EDCPouch(id: id, name: clean, icon: icon.isEmpty ? "box" : icon,
                         colour: colour.isEmpty ? Library.edcColours[all.count % Library.edcColours.count] : colour,
                         order: (all.map(\.order).max() ?? -1) + 1, contents: [], packed: [], charged: [], checkedAt: "", photos: [:])
        _ = updateThing(id: id) { it in it.retired = false; it.extra[GONE_KEY] = nil; Library.writeEDC(p, on: &it) }
        return id
    }

    /// Off the list of pouches. The pouch itself, its photos and the things in it all stay.
    public mutating func removeEDC(id: String) {
        guard let p = edcPouch(id: id) else { return }
        for t in p.contents { leaveNow(t, pouch: id) }
        _ = updateThing(id: id) { $0.extra[EDC_KEY] = nil }
    }

    public mutating func orderEDCs(_ ids: [String]) {
        for (n, id) in ids.enumerated() { change(id) { $0.order = Double(n) } }
    }

    /// A pouch's Edit page, saved: only what HE changed goes in, onto the pouch as it is now (the
    /// other device may have added or removed a thing meanwhile). Returns what is wrong ("" = saved);
    /// then nothing at all was changed.
    public mutating func saveEDC(id: String, name: String, icon: String, colour: String,
                                 rows: [(id: String, name: String)], opened: [(id: String, name: String)], today: String) -> String {
        var next = self
        guard let p = next.edcPouch(id: id) else { return "This pouch was removed on your other device." }
        let clean = jsTrim(name)
        if clean.isEmpty { return "Give the pouch a name first." }
        if clean != p.name, !next.renameThing(id: id, to: clean) { return "Another thing is already called \u{201C}\(clean)\u{201D}." }
        let before = Dictionary(opened.map { ($0.id, $0.name) }, uniquingKeysWith: { a, _ in a })
        for r in rows {
            let n = jsTrim(r.name)
            if n.isEmpty { return "A thing has no name. Type one, or remove it with \u{2715}." }
            guard n != before[r.id], next.items.contains(where: { $0.id == r.id }) else { continue }
            if !next.renameThing(id: r.id, to: n) { return "Another thing is already called \u{201C}\(n)\u{201D}." }
        }
        let kept = rows.map(\.id), gone = Set(opened.map(\.id)).subtracting(kept)
        let there = Set(p.contents)
        // His order; a thing the other device took out stays out, one it put in comes last.
        let list = kept.filter { there.contains($0) || before[$0] == nil } + p.contents.filter { before[$0] == nil && !kept.contains($0) }
        for t in gone { next.leaveNow(t, pouch: id) }
        next.change(id) { $0.icon = icon; $0.colour = colour; $0.contents = list }
        next.settleEDC(id, today: today)
        self = next
        return ""
    }

    // MARK: What is in it

    @discardableResult
    public mutating func addToEDC(id: String, thingId: String, today: String) -> Bool {
        guard let p = edcPouch(id: id), !p.contents.contains(thingId), thingId != id,
              let it = items.first(where: { $0.id == thingId }), it.extra[EDC_KEY] == nil else { return false }
        keepHeads(id, adding: thingId)
        change(id) { $0.contents.append(thingId) }
        countDays(id, [thingId], today: today)
        settleEDC(id, today: today)
        return true
    }

    // MARK: The check

    /// Tick: it is in this pouch now — and so no longer in another one. A charge ticked there comes along.
    public mutating func setEDCPacked(id: String, thingId: String, _ on: Bool, today: String) {
        guard let p = edcPouch(id: id), p.contents.contains(thingId), !(on && items.contains { $0.id == thingId && Library.isOut($0) }) else { return }
        if on {
            var full = false
            for q in edcPouches() where q.id != id && (q.packed.contains(thingId) || q.charged.contains(thingId)) {
                if q.charged.contains(thingId) { full = true }
                change(q.id) { $0.packed.remove(thingId); $0.charged.remove(thingId) }
                settleEDC(q.id, today: today)
            }
            _ = updateThing(id: thingId) { $0.extra[EDC_NOW_KEY] = .string(id) }
            foundAgain(thingId)
            change(id) {
                $0.packed.insert(thingId); $0.aside.remove(thingId); if full { $0.charged.insert(thingId) }; $0.tickedAt = nowISO()
                $0.leftLast = $0.aside
                // He packs again: the coming home check before it is over. What is not back stays named.
                $0.back = []; $0.backAt = ""; $0.missingWas = []
            }
            countDays(id, [thingId], today: today)      // the last day it was needed here (0.140)
        } else {
            change(id) { $0.packed.remove(thingId); $0.tickedAt = nowISO(); $0.leftLast = $0.aside }
            leaveNow(thingId, pouch: id)
        }
        settleEDC(id, today: today)
    }

    public mutating func setEDCCharged(id: String, thingId: String, _ on: Bool, today: String) {
        setEDCCharged(ids: [id], thingId: thingId, on, today: today)      // keeps the day too (EDCCharge.swift)
    }

    /// \u{2298}: left behind, this time only (0.138, his ask). It is not in the pouch then; its charge stays known.
    public mutating func setEDCAside(id: String, thingId: String, _ on: Bool, today: String) {
        guard edcPouch(id: id)?.contents.contains(thingId) == true else { return }
        change(id) { if on { $0.aside.insert(thingId); $0.packed.remove(thingId) } else { $0.aside.remove(thingId) }; $0.tickedAt = nowISO(); $0.leftLast = $0.aside }
        if on { leaveNow(thingId, pouch: id) }
        settleEDC(id, today: today)
    }

    /// Every tick, charge and \u{2298} off. Where the things are is still known.
    public mutating func startEDCCheck(id: String) {
        change(id) { $0.packed = []; $0.charged = []; $0.aside = []; $0.checkedAt = "" }
    }

    // MARK: Photos

    /// One photo for each of its three places; a new one takes the old one's place. false = no room
    /// (a thing holds `MAX_PHOTOS`).
    @discardableResult
    public mutating func setEDCPhoto(id: String, _ role: EDCPhoto, jpeg: Data) -> Bool {
        guard !jpeg.isEmpty, let p = edcPouch(id: id), let it = items.first(where: { $0.id == id }),
              it.photos.count - (p.photos[role] == nil ? 0 : 1) < MAX_PHOTOS else { return false }
        removeEDCPhoto(id: id, role)
        let photo = PhotoRecord(id: PackingEnv.makeId(), data: "data:image/jpeg;base64,\(jpeg.base64EncodedString())", createdAt: nowISO())
        photos.append(photo)
        _ = updateThing(id: id) { $0.photos.append(photo.id) }
        change(id) { $0.photos[role] = photo.id }
        return true
    }

    public mutating func removeEDCPhoto(id: String, _ role: EDCPhoto) {
        guard let old = edcPouch(id: id)?.photos[role] else { return }
        change(id) { $0.photos[role] = nil }
        _ = removeThingPhoto(id: id, photoId: old)
    }

    /// Two look-alikes merged, both of them pouches: one pouch with everything of both.
    static func mergeEDC(_ kept: inout Item, from old: Item) {
        guard var a = edcPouch(kept), let b = edcPouch(old) else { return }
        a.contents += b.contents.filter { !a.contents.contains($0) }
        a.packed.formUnion(b.packed); a.charged.formUnion(b.charged)
        a.aside = a.aside.union(b.aside).subtracting(a.packed)
        a.tickedAt = max(a.tickedAt, b.tickedAt)
        a.photos.merge(b.photos) { mine, _ in mine }
        a.missing.formUnion(b.missing); a.leftLast.formUnion(b.leftLast); a.lastGo = max(a.lastGo, b.lastGo)
        if a.checkedAt.isEmpty || b.checkedAt.isEmpty { a.checkedAt = "" }
        writeEDC(a, on: &kept)
    }

    // MARK: Helpers

    mutating func change(_ id: String, _ body: (inout EDCPouch) -> Void) {
        guard var p = edcPouch(id: id) else { return }
        let was = p
        body(&p)
        if p != was { _ = updateThing(id: id) { Library.writeEDC(p, on: &$0) } }
    }

    /// The moment it became right is kept; anything out of place takes it away.
    mutating func settleEDC(_ id: String, today: String) {
        let ready = edcStatus(id: id, today: today).ready
        change(id) { p in
            if !ready { p.checkedAt = "" } else if p.checkedAt.isEmpty { p.checkedAt = nowISO(); p.lastGo = p.checkedAt }
        }
    }

    private mutating func leaveNow(_ thingId: String, pouch: String) {
        guard items.first(where: { $0.id == thingId })?.extra[EDC_NOW_KEY]?.stringValue == pouch else { return }
        _ = updateThing(id: thingId) { $0.extra[EDC_NOW_KEY] = nil }
    }
}
