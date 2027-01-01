import Foundation
import PackingCore

// What his pen says on a scanned page (0.144, his picks 1 and 4 of 30 Dec 2026): the To do pages' ticks and lines, the
// Habits pages' days. One note per LINE and per HABIT in the synced notes (`meta`): iCloud keeps one whole note of two, so
// two devices at the same page never lose each other's lines. A page scanned again adds, and never undoes his own hand.

/// A line of a To do page as it was read.
public struct PenLine: Equatable, Sendable {
    /// Its place on the page, from 0.
    public var row: Int
    public var ticked: Bool
    /// Something is written behind the box.
    public var written: Bool
    public var text: String
    public init(row: Int, ticked: Bool, written: Bool, text: String) { self.row = row; self.ticked = ticked; self.written = written; self.text = text }
}

/// A habit of a Habits page as it was read.
public struct PenHabit: Equatable, Sendable {
    public var name: String
    public var days: [Int]
    public init(name: String, days: [Int]) { self.name = name; self.days = days }
}

public enum PenPage: Equatable, Sendable { case tasks([PenLine]), habits([PenHabit]) }

/// Something to do, from a To do page. `id`: "K7QX:2:4" = notebook, page, line.
public struct PenTask: Equatable, Sendable, Identifiable {
    public var id: String
    /// "" = there is handwriting, but it could not be read.
    public var text: String
    /// The day it was done; nil = open.
    public var done: String?
    /// The day its page was first scanned.
    public var at: String
    public var number: Int
    /// The order of the lines added by hand (their row is by chance); 0 = a line of the page.
    public var place = 0
    public var page: Int { Int(id.split(separator: ":").dropFirst().first ?? "") ?? 0 }
    public var row: Int { Int(id.split(separator: ":").last ?? "") ?? 0 }
}

/// A task printed on a To do page, from an earlier notebook.
public struct PrintedTask: Equatable, Sendable {
    public var id: String, text: String
    public init(id: String, text: String) { self.id = id; self.text = text }
}

/// A scanned Habits page.
public struct HabitPage: Equatable, Sendable, Identifiable {
    /// "K7QX:5"
    public var id: String
    public var number: Int
    public var month: String
    public var habits: [PenHabit]
    public var at: String
    public var page: Int { Int(id.split(separator: ":").last ?? "") ?? 0 }
}

/// One habit over the months.
public struct HabitChart: Equatable, Sendable, Identifiable {
    public var name: String
    /// Month → the days done.
    public var months: [String: Set<Int>]
    public var id: String { name.lowercased() }
}

extension Library {
    static let notebookTasksPrefix = "notebookTasks:", notebookHabitsPrefix = "notebookHabits:"
    public static let habitRows = 3

    // MARK: To do

    private static func ints(_ v: JSONValue?) -> [Int] { (v?.arrayValue ?? []).compactMap { if case .number(let n) = $0, n.isFinite, abs(n) < 1000 { return Int(n) }; return nil } }
    private static func number(_ v: JSONValue?) -> Int { if case .number(let n)? = v, n.isFinite, n >= 0, n < 1e6 { return Int(n) }; return 0 }
    private static func strings(_ v: JSONValue?) -> [String] { (v?.arrayValue ?? []).compactMap(\.stringValue) }

    /// Every line kept, the oldest first.
    public func penTasks() -> [PenTask] {
        meta.compactMap { key, r -> PenTask? in
            guard key.hasPrefix(Library.notebookTasksPrefix), r["gone"]?.boolValue != true else { return nil }
            let id = String(key.dropFirst(Library.notebookTasksPrefix.count)), p = id.split(separator: ":")
            guard p.count == 3, Int(p[1]) != nil, let row = Int(p[2]), (0..<1_000_000).contains(row) else { return nil }
            return PenTask(id: id, text: r["t"]?.stringValue ?? "", done: r["d"]?.stringValue, at: r["at"]?.stringValue ?? "", number: Library.number(r["number"]), place: Library.number(r["place"]))
        }.sorted { a, b in
            if (a.at, a.number, a.page, a.place) != (b.at, b.number, b.page, b.place) { return (a.at, a.number, a.page, a.place) < (b.at, b.number, b.page, b.place) }
            return (a.row, a.id) < (b.row, b.id)
        }
    }
    public func openTasks() -> [PenTask] { penTasks().filter { $0.done == nil } }

    /// The tasks a scanned page holds: its own lines and the ones printed on it.
    public func penTasks(notebook: String, page: Int) -> [PenTask] {
        let own = penTasks(), printed = printedNotebooks().first { $0.id == notebook }?.tasks[page]?.map(\.id) ?? []
        return printed.compactMap { id in own.first { $0.id == id } } + own.filter { $0.id.hasPrefix("\(notebook):\(page):") }
    }

    private mutating func change(_ id: String, _ body: (inout [String: JSONValue]) -> Void) {
        guard id.split(separator: ":").count == 3 else { return }
        let key = Library.notebookTasksPrefix + id
        var row = meta[key]?.objectValue ?? [:]
        body(&row)
        if meta[key] != .object(row) { meta[key] = .object(row) }
    }

    /// A To do page was scanned. What he put right by hand stays; a tick never seen in this place before counts.
    public mutating func keepPen(_ lines: [PenLine], ref: NotebookRef, page: Int, today: String) {
        let books = printedNotebooks(), printed = books.first { $0.id == ref.id }?.tasks[page] ?? []
        for l in lines where printed.indices.contains(l.row) || l.written {
            let here = "\(ref.id):\(page):\(l.row)", old = printed.indices.contains(l.row) ? printed[l.row] : nil
            let from = old.map { t in books.first { t.id.hasPrefix($0.id + ":") }?.ref.number ?? 0 } ?? ref.number
            // An open one whose own note iCloud has not brought yet: writing here could undo that it was done or removed.
            if let old, !l.ticked, meta[Library.notebookTasksPrefix + old.id] == nil { continue }
            change(old?.id ?? here) { r in
                if r["at"] == nil { r["at"] = .string(today) }
                if Library.number(r["number"]) == 0 { r["number"] = .number(Double(from)) }
                // Printed from a page this device has not got yet: its words are on the paper.
                if let old { if r["t"] == nil, r["gone"] == nil { r["t"] = .string(old.text) } }
                else if r["mine"]?.boolValue != true, r["gone"] == nil, !l.text.isEmpty || r["t"] == nil { r["t"] = .string(l.text) }
                // Every place a tick was ever read in: one he took off again stays off, however often the page is scanned.
                let seen = Library.strings(r["seen"])
                if l.ticked, !seen.contains(here) { r["seen"] = .array((seen + [here]).map { .string($0) }); if r["d"] == nil { r["d"] = .string(today) } }
            }
        }
    }

    /// By his own hand in the app: this counts, whatever a scan reads later. nil = he did not touch it, so what the
    /// other device made of it meanwhile stays.
    public mutating func setPenTask(_ id: String, text: String? = nil, done: Bool? = nil, today: String) {
        guard let was = penTasks().first(where: { $0.id == id }) else { return }
        change(id) { r in
            if let text { r["t"] = .string(jsTrim(text)); r["mine"] = .bool(true) }
            if let done, done != (was.done != nil) { r["d"] = done ? .string(today) : nil }
        }
    }
    /// He looked at these beside their handwriting and saved: a later, worse scan changes none of them.
    public mutating func penChecked(_ ids: [String]) {
        for t in penTasks() where ids.contains(t.id) && !t.text.isEmpty { change(t.id) { $0["mine"] = .bool(true) } }
    }
    /// A line the scan passed over, written in by hand while he checks the page.
    public mutating func addPenTask(_ text: String, done: Bool, ref: NotebookRef, page: Int, today: String) {
        let clean = jsTrim(text)
        guard !clean.isEmpty else { return }
        // Above every line a page can have, so a scan never writes on it; by chance, so two devices never take the same.
        let place = meta.filter { $0.key.hasPrefix("\(Library.notebookTasksPrefix)\(ref.id):\(page):") }.map { Library.number($0.value["place"]) }.max() ?? 0
        var row = Int.random(in: 1000..<900_000)
        while meta["\(Library.notebookTasksPrefix)\(ref.id):\(page):\(row)"] != nil { row = Int.random(in: 1000..<900_000) }
        change("\(ref.id):\(page):\(row)") { r in
            r["t"] = .string(clean); r["at"] = .string(today); r["number"] = .number(Double(ref.number)); r["mine"] = .bool(true); r["place"] = .number(Double(place + 1)); if done { r["d"] = .string(today) }
        }
    }
    /// Off every list. The line stays known, or the next scan of the page would bring it back.
    public mutating func removePenTask(_ id: String) { change(id) { r in r["gone"] = .bool(true); r["t"] = nil } }

    /// What is open, on the To do pages of the next notebook: as many as leave three lines free on each. Lines that
    /// could not be read are left out.
    public func tasksToPrint(parts: [Int: NotebookTemplate], size: NotebookSize, icons: Int, big: Bool = false) -> (on: [Int: [PrintedTask]], left: Int) {
        var open = openTasks().filter { !$0.text.isEmpty }.map { PrintedTask(id: $0.id, text: $0.text) }, on: [Int: [PrintedTask]] = [:]
        for n in parts.keys.sorted() {
            guard let t = parts[n], t.isToDo, !open.isEmpty else { continue }
            let take = open.prefix(max(0, Notebook.toDoHolds(t, size, icons: icons, big: big) - 3))
            if !take.isEmpty { on[n] = Array(take); open.removeFirst(take.count) }
        }
        return (on, open.count)
    }

    // MARK: Habits

    /// One note for each habit of a page: "<notebook>:<page>:<0…2>".
    public func habitPages() -> [HabitPage] {
        var by: [String: [Int: JSONValue]] = [:]
        for (key, v) in meta where key.hasPrefix(Library.notebookHabitsPrefix) {
            let p = key.dropFirst(Library.notebookHabitsPrefix.count).split(separator: ":")
            guard p.count == 3, Int(p[1]) != nil, let n = Int(p[2]), (0..<Library.habitRows).contains(n), v["month"]?.stringValue != nil else { continue }
            by["\(p[0]):\(p[1])", default: [:]][n] = v
        }
        return by.map { id, rows -> HabitPage in
            let one = rows[rows.keys.min()!]!
            let habits = (0..<Library.habitRows).map { PenHabit(name: rows[$0]?["name"]?.stringValue ?? "", days: Set(Library.ints(rows[$0]?["days"]).filter { (1...31).contains($0) }).sorted()) }
            return HabitPage(id: id, number: Library.number(one["number"]), month: one["month"]?.stringValue ?? "", habits: habits, at: rows.values.compactMap { $0["at"]?.stringValue }.max() ?? "")
        }.sorted { ($0.month, $0.at, $0.number, $0.id) > ($1.month, $1.at, $1.number, $1.id) }
    }

    private mutating func write(_ p: HabitPage, seen: [[Int]]? = nil) {
        for (n, h) in p.habits.prefix(Library.habitRows).enumerated() {
            let key = "\(Library.notebookHabitsPrefix)\(p.id):\(n)"
            var note = meta[key]?.objectValue ?? [:]
            note["month"] = .string(p.month); note["number"] = .number(Double(p.number)); note["name"] = .string(h.name)
            note["days"] = .array(h.days.map { .number(Double($0)) }); if note["at"] == nil || seen != nil { note["at"] = .string(p.at) }
            if let seen, seen.indices.contains(n) { note["seen"] = .array(seen[n].map { .number(Double($0)) }) }
            if meta[key] != .object(note) { meta[key] = .object(note) }
        }
    }

    /// A Habits page was scanned: days never read there before are added; a day he took off by hand stays off.
    public mutating func keepHabits(_ read: [PenHabit], ref: NotebookRef, page: Int, today: String) {
        let id = "\(ref.id):\(page)", book = printedNotebooks().first { $0.id == ref.id }, have = habitPages().first { $0.id == id }
        guard have != nil || read.contains(where: { !$0.days.isEmpty }) else { return }
        let month = have?.month ?? book?.month ?? NotebookMonth.forPrint(ref.start), last = NotebookMonth.days(month)
        var rows: [PenHabit] = [], all: [[Int]] = []
        for n in 0..<Library.habitRows {
            let r = read.indices.contains(n) ? read[n] : PenHabit(name: "", days: []), was = have?.habits[n]
            let seen = Set(Library.ints(meta["\(Library.notebookHabitsPrefix)\(id):\(n)"]?["seen"]))
            rows.append(PenHabit(name: was?.name.isEmpty == false ? was!.name : jsTrim(r.name), days: Set((was?.days ?? []) + r.days.filter { !seen.contains($0) && $0 <= last }).sorted()))
            all.append(seen.union(r.days).sorted())
        }
        write(HabitPage(id: id, number: ref.number, month: month, habits: rows, at: today), seen: all)
    }

    /// The page as it is kept; one with nothing read on it yet as it was printed.
    public func habitPage(ref: NotebookRef, page: Int) -> HabitPage {
        let id = "\(ref.id):\(page)", book = printedNotebooks().first { $0.id == ref.id }
        return habitPages().first { $0.id == id } ?? HabitPage(id: id, number: ref.number, month: book?.month ?? NotebookMonth.forPrint(ref.start),
                                                               habits: (0..<Library.habitRows).map { PenHabit(name: book?.habits.indices.contains($0) == true ? book!.habits[$0] : "", days: []) }, at: "")
    }
    /// Put right by his own hand. `page`: as it was when he opened it; only what he changed goes in, onto the page as it is now.
    public mutating func setHabits(_ page: HabitPage, month: String, habits: [PenHabit], today: String) {
        var now = habitPages().first { $0.id == page.id } ?? page
        if now.at.isEmpty { now.at = today }
        if month != page.month { now.month = month }
        let last = NotebookMonth.days(now.month), none = PenHabit(name: "", days: [])
        now.habits = (0..<Library.habitRows).map { n in
            func of(_ l: [PenHabit]) -> PenHabit { l.indices.contains(n) ? l[n] : none }
            let was = of(page.habits), his = of(habits), is0 = of(now.habits)
            let days = Set(is0.days).union(Set(his.days).subtracting(was.days)).subtracting(Set(was.days).subtracting(his.days))
            return PenHabit(name: his.name != was.name ? jsTrim(his.name) : is0.name, days: days.filter { $0 <= last }.sorted())
        }
        write(now)
    }
    public mutating func removeHabits(_ id: String) { for n in 0..<Library.habitRows { meta["\(Library.notebookHabitsPrefix)\(id):\(n)"] = nil } }

    /// Every habit with its months; the same name on two pages of a month is one. A page without a name is not counted: it could be any.
    public func habitCharts() -> [HabitChart] {
        var order: [String] = [], all: [String: HabitChart] = [:]
        for p in habitPages() { for h in p.habits where !h.name.isEmpty && !(h.days.isEmpty && all[h.name.lowercased()] == nil) {
            let k = h.name.lowercased()
            if all[k] == nil { order.append(k); all[k] = HabitChart(name: h.name, months: [:]) }
            all[k]!.months[p.month, default: []].formUnion(h.days)
        } }
        return order.map { all[$0]! }
    }
    /// The names for the next Habits page: those of the newest one.
    public func habitNames() -> [String] { habitPages().first { $0.habits.contains { !$0.name.isEmpty } }?.habits.map(\.name) ?? [] }
}

extension NotebookTemplate {
    /// Its boxes are read when it is scanned, and what is open is printed on it.
    public var isToDo: Bool { self == .todo || self == .todoTwo }
}
