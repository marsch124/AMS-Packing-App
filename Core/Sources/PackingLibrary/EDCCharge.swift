import Foundation
import PackingCore

// The batteries of the EDC pouches (0.139 — his picks 1, 2, 3, 6, 7, 9 and 10 of 28 Dec 2026).
//
// "Charged" on a pouch is a tick and clears itself after six hours. The DAY a battery was charged is kept
// on the THING, in keys of its own, so the clearing never reaches it and 0.138 and AMS Inventory carry it on:
//   edcChargeDays  ["2026-12-01", "2026-12-24", "2026-12-24#2"]   the days, oldest first; "#2": charged again
//                                                                   that day, after the first tick had gone
//   edcCable       "USB-C"     which cable, or his own words
//   edcLasts       "3 days"    his own note on how long it lasts
// A list of days, not "last" and a count: Undo, a merge and two devices each put it right entry by entry.

public let EDC_CHARGE_DAYS_KEY = "edcChargeDays"
public let EDC_CABLE_KEY = "edcCable"
public let EDC_LASTS_KEY = "edcLasts"

/// One battery of the pouches, for Charge tonight.
public struct EDCBattery: Equatable, Sendable, Identifiable {
    public var id: String { item.id }
    public var item: Item
    /// The pouches that ask for it now, in his order.
    public var pouches: [EDCPouch]
    public var charged: Bool
    public var last: String
    public var resting: Bool
}

extension Library {
    /// What he can pick; anything else he types.
    public static let edcCables = ["USB-C", "Lightning", "Micro-USB", "Own charger", "Spare batteries"]
    /// Three months without a charge: resting.
    static let edcRestingDays = 90
    /// From this many days of charging a battery is called old.
    public static let edcOldFrom = 300
    /// Enough for any battery, and the thing stays small.
    static let edcDaysKept = 1000

    // MARK: On the thing

    private static func dayEntries(_ it: Item) -> [String] {
        guard case .array(let a)? = it.extra[EDC_CHARGE_DAYS_KEY] else { return [] }
        return unique(a.compactMap(\.stringValue).filter { isYMD(String($0.prefix(10))) })
    }

    private static func writeDays(_ entries: [String], on it: inout Item) {
        it.extra[EDC_CHARGE_DAYS_KEY] = entries.isEmpty ? nil : .array(entries.suffix(edcDaysKept).map { .string($0) })
    }

    /// The days it was charged, oldest first, each once.
    public static func chargeDays(_ it: Item) -> [String] { unique(dayEntries(it).map { String($0.prefix(10)) }).sorted() }

    /// The day it was last ticked charged, "" = not known.
    public static func lastCharged(_ it: Item) -> String { chargeDays(it).last ?? "" }

    /// "Charged today", "Charged yesterday", "Charged 24 Dec" (with the year when it is another one).
    public static func chargedWords(_ it: Item, today: String) -> String {
        let last = lastCharged(it)
        if last.isEmpty { return "" }
        if last >= today { return "Charged today" }
        if last == addDays(today, -1) { return "Charged yesterday" }
        let day = dayWords(last)
        return "Charged " + (last.prefix(4) == today.prefix(4) ? String(day.dropLast(5)) : day)
    }

    /// Not charged for three months. A battery whose last day is not known is not resting.
    public static func isResting(_ it: Item, today: String) -> Bool {
        let last = lastCharged(it)
        return hasBattery(it) && !last.isEmpty && last <= addDays(today, -edcRestingDays)
    }

    public static func edcCable(_ it: Item) -> String { jsTrim(it.extra[EDC_CABLE_KEY]?.stringValue ?? "") }
    public static func edcLasts(_ it: Item) -> String { jsTrim(it.extra[EDC_LASTS_KEY]?.stringValue ?? "") }

    public static func setCable(_ it: inout Item, _ words: String) {
        let w = jsTrim(words); it.extra[EDC_CABLE_KEY] = w.isEmpty ? nil : .string(w)
    }
    public static func setLasts(_ it: inout Item, _ words: String) {
        let w = jsTrim(words); it.extra[EDC_LASTS_KEY] = w.isEmpty ? nil : .string(w)
    }

    /// Two look-alikes made one: the days of both.
    static func mergeCharge(_ kept: inout Item, from old: Item) {
        guard !dayEntries(old).isEmpty else { return }
        writeDays(unique(dayEntries(kept) + dayEntries(old)).sorted(), on: &kept)
    }

    // MARK: Ticking

    /// Is it ticked charged in any pouch now?
    private func edcTickedCharged(_ thingId: String) -> Bool { edcPouches().contains { $0.charged.contains(thingId) } }

    /// Charged, or not, in these pouches at once: one charge, however many pouches ask for it. Taken back
    /// everywhere, its day goes too — the newest one, and only today's or last night's.
    public mutating func setEDCCharged(ids: [String], thingId: String, _ on: Bool, today: String) {
        let there = ids.filter { edcPouch(id: $0)?.contents.contains(thingId) == true }
        guard !there.isEmpty else { return }
        let was = edcTickedCharged(thingId), at = nowISO()
        for id in there {
            change(id) { if on { $0.charged.insert(thingId) } else { $0.charged.remove(thingId) }; $0.tickedAt = at }
            settleEDC(id, today: today)
        }
        guard was != edcTickedCharged(thingId) else { return }
        _ = updateThing(id: thingId) { it in
            var days = Library.dayEntries(it)
            if on {
                let n = days.filter { $0.hasPrefix(today) }.count
                var entry = n == 0 ? today : "\(today)#\(n + 1)"
                while days.contains(entry) { entry += "+" }
                days.append(entry)
            } else if let newest = days.last, newest.prefix(10) >= addDays(today, -1) {
                days.removeLast()
            }
            Library.writeDays(days, on: &it)
        }
    }

    /// Charge tonight's tick: in every pouch that asks for it. Off: wherever it is ticked.
    public mutating func setEDCChargedEverywhere(thingId: String, _ on: Bool, today: String) {
        let ids = edcPouches().filter { on ? $0.contents.contains(thingId) && !$0.aside.contains(thingId) : $0.charged.contains(thingId) }
        setEDCCharged(ids: ids.map(\.id), thingId: thingId, on, today: today)
    }

    // MARK: Charge tonight

    /// Every battery of the pouches, each once, in the order of the pouches. One left behind in every pouch
    /// it belongs to is not listed.
    public func edcBatteries(today: String) -> [EDCBattery] {
        let pouches = edcPouches()
        var seen = Set<String>(), out: [EDCBattery] = []
        var byId: [String: Item] = [:]
        for it in items where Library.hasBattery(it) && !it.retired && !Library.isGone(it) && it.extra[EDC_BROKEN_KEY] == nil { byId[it.id] = it }
        for p in pouches {
            for tid in p.contents where !p.aside.contains(tid) {
                guard let it = byId[tid], seen.insert(tid).inserted else { continue }
                out.append(EDCBattery(item: it, pouches: pouches.filter { $0.contents.contains(tid) && !$0.aside.contains(tid) },
                                      charged: pouches.contains { $0.charged.contains(tid) },
                                      last: Library.lastCharged(it), resting: Library.isResting(it, today: today)))
            }
        }
        return out
    }

    // MARK: The evening reminder

    /// What the evening of `day` (its reminder comes at `moment`) has to say: every battery whose last known
    /// charge is `after` days ago or longer, or that was never ticked charged. "" = no reminder that evening.
    /// Ticks and \u{2298} are judged as they will stand THEN: they clear themselves meanwhile.
    public func edcChargeNotice(day: String, at moment: Date, after: Int) -> String {
        let pouches = edcPouches()
        let limit = addDays(day, -max(1, after))
        var seen = Set<String>(), due: [String] = []
        for p in pouches {
            for tid in p.contents where !seen.contains(tid) {
                if p.aside.contains(tid), Library.edcFresh(p.tickedAt, at: moment) { continue }
                seen.insert(tid)
                guard let it = items.first(where: { $0.id == tid }), Library.hasBattery(it), !it.retired, !Library.isGone(it), it.extra[EDC_BROKEN_KEY] == nil else { continue }
                let last = Library.lastCharged(it)
                if last.isEmpty {
                    // Ticked on a device that kept no day yet (0.138).
                    if pouches.contains(where: { $0.charged.contains(tid) && Library.edcFresh($0.tickedAt, at: moment) }) { continue }
                } else if last > limit { continue }
                due.append("\(it.name) (\(p.name))")
            }
        }
        guard !due.isEmpty else { return "" }
        return due.prefix(3).joined(separator: ", ") + (due.count > 3 ? " and \(due.count - 3) more" : "")
    }
}
