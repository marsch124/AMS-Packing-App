import Foundation
import PackingCore

// The care of the EDC pouches' things (0.140 — his picks 39, 40, 41, 44 and 45 of 28 Dec 2026).
//
// "Best before" IS the thing's Valid until (`expiry`), so the Care tab, To buy and a trip know it too.
// New keys on a thing, all optional:
//   careSteps    ["…", "…"]                 how to do the care, one step a line, his words
//   careLog      ["2026-12-28 Descale"]     the days a task of AMS Inventory's list was done. Packing's own
//                                             schedule keeps its days itself (`maintenance.log`)
//   edcCareDay   (every pouch) {from, at}   the first care day, a Sunday, "" = off; the newest `at` counts

public let CARE_STEPS_KEY = "careSteps"
public let CARE_LOG_KEY = "careLog"
public let EDC_CARE_DAY_KEY = "edcCareDay"

/// One thing to look after, or its date.
public struct EDCCareEntry: Equatable, Sendable, Identifiable {
    public var id: String { "\(item.id)-\(task.map(String.init) ?? "date")" }
    public var item: Item
    public var pouches: [EDCPouch]
    /// Which of the thing's care tasks (`Library.careLines`); nil = its date.
    public var task: Int?
    public var what: String
    /// "" = never done, so no day is known.
    public var next: String
    public var due: Bool
}

extension Library {
    // MARK: Best before (39)

    /// A month ahead it is said.
    static let edcSoonDays = 30
    /// Thirteen weeks: three months, and always a Sunday.
    static let careDayEvery = 91

    private static func shortDay(_ ymd: String, _ today: String) -> String {
        let w = dayWords(ymd)
        return ymd.prefix(4) == today.prefix(4) ? String(w.dropLast(5)) : w
    }

    /// Its date is over. The day itself is still good.
    public static func datePast(_ it: Item, today: String) -> Bool { isYMD(it.expiry) && it.expiry < today }

    /// "Best before 12 Jan 2027", from a month ahead until that day; "" = nothing to say yet, or it is over.
    public static func dateSoon(_ it: Item, today: String) -> String {
        guard isYMD(it.expiry), it.expiry >= today, it.expiry <= addDays(today, edcSoonDays) else { return "" }
        return "Best before \(shortDay(it.expiry, today))"
    }

    /// What holds a thing back in its pouch: care that is due, and a date that is over ("" = nothing).
    public static func edcDue(_ it: Item, today: String) -> String {
        let past = datePast(it, today: today) ? "Past its best before date, \(shortDay(it.expiry, today))" : ""
        return [careDueNow(it, today: today), past].filter { !$0.isEmpty }.joined(separator: "\n")
    }

    // MARK: Steps (44)

    /// How to do it. Until he writes some here: the lines after the first of Packing's own care words.
    public static func careSteps(_ it: Item) -> [String] {
        if case .array(let a)? = it.extra[CARE_STEPS_KEY] { return a.compactMap(\.stringValue).filter { !$0.isEmpty } }
        return (it.maintenance?.notes ?? "").split(whereSeparator: \.isNewline).dropFirst().map { jsTrim(String($0)) }.filter { !$0.isEmpty }
    }

    /// One step a line. All taken away stays taken away.
    public static func setCareSteps(_ it: inout Item, text: String) {
        it.extra[CARE_STEPS_KEY] = nil
        let steps = text.split(whereSeparator: \.isNewline).map { jsTrim(String($0)) }.filter { !$0.isEmpty }
        if steps != careSteps(it) { it.extra[CARE_STEPS_KEY] = .array(steps.map { .string($0) }) }
    }

    // MARK: Done, and its history (45)

    static func careLog(_ it: Item) -> [String] {
        guard case .array(let a)? = it.extra[CARE_LOG_KEY] else { return [] }
        return a.compactMap(\.stringValue).filter { isYMD(String($0.prefix(10))) }
    }

    /// Every day its care was done, newest first, each task once a day.
    public static func careHistory(_ it: Item) -> [(day: String, what: String)] {
        var all = careLog(it).map { (day: String($0.prefix(10)), what: jsTrim(String($0.dropFirst(10)))) }
        for t in inventoryCare(it) ?? [] where isYMD(t.last) { all.append((t.last, t.what)) }
        if let m = it.maintenance {
            let what = m.notes.split(separator: "\n").first.map(String.init) ?? ""
            all += m.log.map { ($0.date, $0.note.isEmpty ? what : $0.note) }
            if isYMD(m.lastDone), !m.log.contains(where: { $0.date == m.lastDone }) { all.append((m.lastDone, what)) }
        }
        var seen = Set<String>()
        return all.filter { seen.insert("\($0.day) \($0.what)").inserted }.stableSorted(by: { $0.day > $1.day })
    }

    /// These tasks of `careLines` were done today, due or not yet.
    public mutating func edcCareDone(thingId: String, tasks: [Int], today: String) {
        guard let it = items.first(where: { $0.id == thingId }), !tasks.isEmpty else { return }
        let holding = edcPouches().filter { $0.contents.contains(thingId) }.map(\.id)
        // Not right until now: the day it was right before is over.
        for id in holding { settleEDC(id, today: today) }
        if case .array(var rows)? = it.extra[INV_CARE_KEY], let list = Library.inventoryCare(it) {
            var log = Library.careLog(it)
            let lines = Library.careLines(it, today: today), wasDue = tasks.contains { lines.indices.contains($0) && lines[$0].due }
            for n in tasks where rows.indices.contains(n) && list.indices.contains(n) {
                guard case .object(var o) = rows[n] else { continue }
                // The day before this one too: Inventory keeps only the last.
                for day in [list[n].last, today] where isYMD(day) { log.append("\(day) \(list[n].what)") }
                o["last"] = .string(today); rows[n] = .object(o)
            }
            _ = updateThing(id: thingId) {
                $0.extra[INV_CARE_KEY] = .array(rows)
                $0.extra[CARE_LOG_KEY] = .array(Library.unique(log).sorted().map { .string($0) })
            }
            // Packing's own schedule, when it is due too: the Care tab must not go on asking. Not while another
            // task here is still due: then the care is not done yet. Nor when this one was done before its time.
            let open = items.first { $0.id == thingId }.map { Library.careLines($0, today: today).contains(where: \.due) } == true
            if wasDue, !open, let s = maintenanceStatus(it, today), s.scheduled, (s.days ?? 1) <= 0 { _ = logCare(itemId: thingId, on: today) }
        } else {
            _ = logCare(itemId: thingId, on: today)
        }
        for id in holding { settleEDC(id, today: today) }
    }

    /// Around a change of a thing's date or care on another page: `was` = `edcDue` before it. Its pouches are right,
    /// or not any more, as after Done today.
    public mutating func edcDueChanged(thingId: String, was: String, today: String) {
        guard let it = items.first(where: { $0.id == thingId }), Library.edcDue(it, today: today) != was else { return }
        for p in edcPouches() where p.contents.contains(thingId) {
            // It was not right with this one due: the day it was right before is over.
            if !was.isEmpty, !p.aside.contains(thingId), it.extra[EDC_BROKEN_KEY] == nil { change(p.id) { $0.checkedAt = "" } }
            settleEDC(p.id, today: today)
        }
    }

    /// Done on the Care tab: its pouches are right again, or not, as after Done today.
    public mutating func logCareAndSettle(itemId: String, on today: String) {
        let due = items.first { $0.id == itemId }.map { Library.edcDue($0, today: today) }
        _ = logCare(itemId: itemId, on: today)
        if let due { edcDueChanged(thingId: itemId, was: due, today: today) }
    }

    /// Best before, a new day or none ("").
    public mutating func setBestBefore(thingId: String, _ day: String, today: String) {
        guard let it = items.first(where: { $0.id == thingId }) else { return }
        let was = Library.edcDue(it, today: today)
        _ = updateThing(id: thingId) { $0.expiry = day }
        edcDueChanged(thingId: thingId, was: was, today: today)
    }

    // MARK: All care (40)

    /// Every task with a schedule and every date of the things in the pouches, each thing once, in order of
    /// the day; what was never done, so has no day, comes last. Broken things are not asked for.
    public func edcAllCare(today: String) -> [EDCCareEntry] {
        let pouches = edcPouches()
        var seen = Set<String>(), out: [EDCCareEntry] = []
        var byId: [String: Item] = [:]
        for it in items where !it.retired && !Library.isGone(it) && it.extra[EDC_BROKEN_KEY] == nil { byId[it.id] = it }
        for p in pouches {
            for t in p.contents {
                guard let it = byId[t], seen.insert(t).inserted else { continue }
                let holding = pouches.filter { $0.contents.contains(t) }
                for (n, l) in Library.careLines(it, today: today).enumerated() where l.every > 0 {
                    out.append(EDCCareEntry(item: it, pouches: holding, task: n, what: l.what, next: l.next, due: l.due))
                }
                if isYMD(it.expiry) {
                    out.append(EDCCareEntry(item: it, pouches: holding, task: nil, what: "Best before", next: it.expiry, due: it.expiry < today))
                }
            }
        }
        return out.stableSorted(by: { ($0.next.isEmpty ? "9999" : $0.next) < ($1.next.isEmpty ? "9999" : $1.next) })
    }

    // MARK: Care day (41)

    /// The first care day he chose, "" = off.
    private var careDayFrom: String {
        let all = items.compactMap { it -> (String, String)? in
            guard it.extra[EDC_KEY] != nil, case .object(let o)? = it.extra[EDC_CARE_DAY_KEY] else { return nil }
            return (o["at"]?.stringValue ?? "", o["from"]?.stringValue ?? "")
        }
        let from = all.max { $0.0 < $1.0 }?.1 ?? ""
        return isYMD(from) ? from : ""
    }

    /// The care day on or after `day`, "" = he has none.
    public func edcCareDay(onOrAfter day: String) -> String {
        let from = careDayFrom
        guard !from.isEmpty, let gone = daysBetween(from, day) else { return "" }
        return gone <= 0 ? from : addDays(from, (gone + Library.careDayEvery - 1) / Library.careDayEvery * Library.careDayEvery)
    }

    /// On, from this Sunday, or off (""). Kept on every pouch, so it does not go with one of them.
    public mutating func setEDCCareDay(_ from: String) {
        let at = nowISO()
        for p in edcPouches() { _ = updateThing(id: p.id) { $0.extra[EDC_CARE_DAY_KEY] = .object(["from": .string(from), "at": .string(at)]) } }
    }

    /// The Sundays of the next three months, from `today` on.
    public static func careSundays(today: String) -> [String] {
        // 1970-01-04 was a Sunday.
        guard let n = daysBetween("1970-01-04", today) else { return [] }
        let first = addDays(today, (7 - (n % 7 + 7) % 7) % 7)
        return (0..<13).map { addDays(first, $0 * 7) }
    }

    /// What falls due before the care day after this one. That Sunday it is all shown at once.
    public func edcCare(onCareDay day: String) -> [EDCCareEntry] {
        let until = addDays(day, Library.careDayEvery)
        return edcAllCare(today: day).filter { !$0.next.isEmpty && $0.next < until }
    }

    /// The reminder's words, "" = nothing to do that Sunday.
    public func edcCareNotice(day: String) -> String {
        let names = Library.unique(edcCare(onCareDay: day).map(\.item.name))
        guard !names.isEmpty else { return "" }
        return names.prefix(3).joined(separator: ", ") + (names.count > 3 ? " and \(names.count - 3) more" : "")
    }
}
