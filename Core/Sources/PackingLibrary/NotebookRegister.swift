import Foundation
import PackingCore

// The printed notebooks (0.139): each has its running number and start date, and his own icons to circle.
// Both live in the library's notes (`meta`), so they sync and an older version keeps them unread. ONE note
// per notebook: two devices that print at once never write over each other.

/// An icon of his own at the foot of a page. Circled, it keeps the page on the shelf under its name.
public struct NotebookIcon: Equatable, Sendable, Identifiable {
    /// Two signs, 0–9 A–Z: what the printed code has room for.
    public var id: String
    public var name: String
    /// A key of the app's own drawings (`TemplateIconCatalog`).
    public var icon: String
    public init(id: String, name: String, icon: String) { self.id = id; self.name = name; self.icon = icon }
    public static let most = 2
    /// Longer would not fit beside the icon on paper.
    public static let longest = 14
}

public enum NotebookSize: String, CaseIterable, Sendable {
    case a4, a5, a6
    public var title: String { rawValue.uppercased() }
}

/// What is printed to write on.
public enum NotebookPattern: String, CaseIterable, Sendable {
    case dots, lines, squares
    public var title: String { rawValue.prefix(1).uppercased() + rawValue.dropFirst() }
}

/// What a printed code says about its notebook. `id` tells notebooks apart, not the number: two devices
/// that have not synced may both print a number 7, and their pages still never mix.
public struct NotebookRef: Equatable, Hashable, Sendable {
    public var id: String
    public var number: Int
    /// The day it was printed, YYYY-MM-DD.
    public var start: String
    public var size: NotebookSize
    public var pattern: NotebookPattern
    /// The ids of his own icons printed on it, first and second place.
    public var icons: [String]
    /// A week on part 1, a pouch's list on part 8: their printed words are no handwriting.
    public var week = false, list = false

    public init(id: String, number: Int, start: String, size: NotebookSize, pattern: NotebookPattern, icons: [String], week: Bool = false, list: Bool = false) {
        self.week = week; self.list = list
        self.id = id; self.number = number; self.start = start; self.size = size; self.pattern = pattern
        self.icons = Array(icons.prefix(NotebookIcon.most))
    }

    // The code: 20 signs, exactly what the smallest square code (21 × 21) holds.
    // AMSN · page · look (size, pattern, week, list) · notebook (4) · number (3) · start day (3) · own icons (2 + 2, "--" = none)
    static let mark = "AMSN"
    static let epoch = "2026-01-01"
    static let highest = 36 * 36 * 36 - 1

    static func signs(_ n: Int, _ width: Int) -> String {
        let s = String(max(0, n), radix: 36, uppercase: true)
        return String(repeating: "0", count: max(0, width - s.count)) + s.suffix(width)
    }

    func code(page: Int) -> String {
        let look = NotebookSize.allCases.firstIndex(of: size)! * 3 + NotebookPattern.allCases.firstIndex(of: pattern)! + (week ? 9 : 0) + (list ? 18 : 0)
        let own = (0..<NotebookIcon.most).map { icons.indices.contains($0) ? icons[$0] : "--" }.joined()
        return "\(Self.mark)\(page)\(Self.signs(look, 1))\(id)\(Self.signs(min(number, Self.highest), 3))\(Self.signs(daysBetween(Self.epoch, start) ?? 0, 3))\(own)"
    }

    static func read(_ code: String) -> (page: Int, ref: NotebookRef)? {
        let c = Array(code)
        guard code.hasPrefix(mark), c.count == 20, code.allSatisfy({ $0.isASCII && ($0.isNumber || $0.isUppercase || $0 == "-") }),
              let page = c[4].wholeNumberValue, (1...8).contains(page), let look = Int(String(c[5]), radix: 36),
              let number = Int(String(c[10..<13]), radix: 36), number > 0, let day = Int(String(c[13..<16]), radix: 36) else { return nil }
        var own = [String(c[16..<18]), String(c[18..<20])].filter { $0 != "--" }
        if own.count == 2, own[0] == own[1] { own.removeLast() }
        return (page, NotebookRef(id: String(c[6..<10]), number: number, start: addDays(epoch, day), size: NotebookSize.allCases[look % 9 / 3],
                                  pattern: NotebookPattern.allCases[look % 3], icons: own,
                                  week: look / 9 % 2 == 1, list: look >= 18))
    }

    static func newId(_ width: Int) -> String { String((0..<width).map { _ in "0123456789ABCDEFGHJKLMNPQRSTUVWXYZ".randomElement()! }) }
}

/// A notebook he printed.
public struct PrintedNotebook: Equatable, Sendable, Identifiable {
    public var ref: NotebookRef
    /// His own icons as they were then: a sheet keeps what was printed on it.
    public var icons: [NotebookIcon]
    /// "iPhone" or "Mac".
    public var device: String
    /// What its parts were printed as.
    public var parts: [Int: NotebookTemplate] = [:]
    /// The language of its ten words, and what stood on its week from the calendar (0.143).
    public var language = "es"
    public var events: [[String]] = []
    /// What was open and stands on its To do pages, by part; the names and the month of its Habits page (0.144).
    public var tasks: [Int: [PrintedTask]] = [:]
    public var habits: [String] = []
    public var month: String?
    /// What else the app filled in, as it was printed (0.148).
    public var extras = NotebookExtras()
    /// Printed before 0.148: its week and its list were not kept.
    public var old = false
    public var id: String { ref.id }
}

extension Library {
    static let notebookIconsKey = "notebookIcons"
    static let notebookPrefix = "notebook:"
    static let backupNotebooksKey = "notebooks"
    static func isNotebookNote(_ key: String) -> Bool { key == notebookIconsKey || key.hasPrefix(notebookPrefix) || key.hasPrefix(notebookSetPrefix) || key.hasPrefix(notebookTasksPrefix) || key.hasPrefix(notebookHabitsPrefix) || key.hasPrefix(whatIfPrefix) || key == surpriseKey || isTemplateNote(key) }

    private static func icon(_ v: JSONValue) -> NotebookIcon? {
        guard let id = v["id"]?.stringValue, id.count == 2, let name = v["name"]?.stringValue, !name.isEmpty else { return nil }
        return NotebookIcon(id: id, name: name, icon: v["icon"]?.stringValue ?? "")
    }

    /// His own icons to circle, two at most.
    public func notebookIcons() -> [NotebookIcon] {
        Array((meta[Library.notebookIconsKey]?.arrayValue ?? []).compactMap(Library.icon).prefix(NotebookIcon.most))
    }

    /// A new one: an id never used before, not by one taken away or printed either.
    public func newNotebookIcon(besides: [NotebookIcon] = []) -> NotebookIcon {
        let used = Set((notebookIcons() + besides + printedNotebooks().flatMap(\.icons)).map(\.id))
        var id = NotebookRef.newId(2)
        while used.contains(id) && used.count < 1_000 { id = NotebookRef.newId(2) }
        return NotebookIcon(id: id, name: "", icon: "notebook")
    }

    public mutating func setNotebookIcons(_ icons: [NotebookIcon]) {
        let had = meta[Library.notebookIconsKey]?.arrayValue ?? []
        let rows: [JSONValue] = icons.prefix(NotebookIcon.most).compactMap { i in
            let name = String(jsTrim(i.name).prefix(NotebookIcon.longest))
            guard !name.isEmpty else { return nil }
            var o = had.first { $0["id"]?.stringValue == i.id }?.objectValue ?? [:]          // keys a newer version wrote stay
            o["id"] = .string(i.id); o["name"] = .string(name); o["icon"] = .string(i.icon)
            return .object(o)
        }
        meta[Library.notebookIconsKey] = rows.isEmpty ? nil : .array(rows)
    }

    public func printedNotebooks() -> [PrintedNotebook] {
        meta.compactMap { key, v in
            guard key.hasPrefix(Library.notebookPrefix), case .number(let n)? = v["number"], n.isFinite, n >= 1, n < 1e6 else { return nil }
            let icons = (v["icons"]?.arrayValue ?? []).compactMap(Library.icon)
            let ref = NotebookRef(id: String(key.dropFirst(Library.notebookPrefix.count)), number: Int(n), start: v["start"]?.stringValue ?? "",
                                  size: NotebookSize(rawValue: v["size"]?.stringValue ?? "") ?? .a4,
                                  pattern: NotebookPattern(rawValue: v["pattern"]?.stringValue ?? "") ?? .dots, icons: icons.map(\.id))
            var tasks: [Int: [PrintedTask]] = [:]
            for (part, rows) in v["tasks"]?.objectValue ?? [:] { if let n = Int(part) { tasks[n] = (rows.arrayValue ?? []).compactMap { r in r["id"]?.stringValue.map { PrintedTask(id: $0, text: r["t"]?.stringValue ?? "") } } } }
            return PrintedNotebook(ref: ref, icons: icons, device: v["device"]?.stringValue ?? "",
                                   parts: NotebookTemplate.parts(v["parts"]?.stringValue ?? ""), language: v["language"]?.stringValue ?? "es",
                                   events: (v["events"]?.arrayValue ?? []).map { ($0.arrayValue ?? []).compactMap(\.stringValue) },
                                   tasks: tasks, habits: (v["habits"]?.arrayValue ?? []).compactMap(\.stringValue), month: v["month"]?.stringValue,
                                   extras: NotebookExtras.read(v["extras"]?.stringValue), old: v["extras"] == nil)
        }.sorted { ($0.ref.number, $0.ref.start, $0.id) < ($1.ref.number, $1.ref.start, $1.id) }
    }

    /// The next notebooks to print: one above the highest number known here, on paper or on the shelf.
    public func nextNotebooks(_ count: Int, seen: Int = 0, today: String, size: NotebookSize, pattern: NotebookPattern) -> [NotebookRef] {
        let have = printedNotebooks(), icons = notebookIcons().map(\.id)
        let first = max(have.map(\.ref.number).max() ?? 0, seen) + 1
        var used = Set(have.map(\.id))
        return (0..<max(0, count)).map { n in
            var id = NotebookRef.newId(4)
            while !used.insert(id).inserted { id = NotebookRef.newId(4) }
            return NotebookRef(id: id, number: first + n, start: today, size: size, pattern: pattern, icons: icons)
        }
    }

    /// Printed: now the number is taken.
    public mutating func keepPrinted(_ refs: [NotebookRef], device: String, parts: [Int: NotebookTemplate] = [:], language: String = "es", events: [[String]] = [],
                                     tasks: [Int: [PrintedTask]] = [:], habits: [String] = [], month: String? = nil, extras: NotebookExtras = NotebookExtras()) {
        let icons = notebookIcons()
        for (n, r) in refs.enumerated() {
            var note: [String: JSONValue] = [
                "number": .number(Double(r.number)), "start": .string(r.start), "size": .string(r.size.rawValue), "pattern": .string(r.pattern.rawValue),
                "device": .string(device),
                "icons": .array(r.icons.compactMap { id in icons.first { $0.id == id } }
                    .map { .object(["id": .string($0.id), "name": .string($0.name), "icon": .string($0.icon)]) }),
            ]
            // The printed code has no room for it, and older versions pass over a key they do not know.
            if !parts.isEmpty { note["parts"] = .string(NotebookTemplate.keptPrinted(parts, big: extras.big)) }
            if parts.values.contains(.words) { note["language"] = .string(language) }
            if events.contains(where: { !$0.isEmpty }) { note["events"] = .array(events.map { .array($0.map { .string($0) }) }) }
            // What is open goes on the first of several notebooks on one A4 only.
            if n == 0, !tasks.isEmpty { note["tasks"] = .object(Dictionary(uniqueKeysWithValues: tasks.map { ("\($0.key)", .array($0.value.map { .object(["id": .string($0.id), "t": .string($0.text)]) })) })) }
            if parts.values.contains(.habits) {
                if habits.contains(where: { !$0.isEmpty }) { note["habits"] = .array(habits.map { .string($0) }) }
                if let month { note["month"] = .string(month) }
            }
            if let s = extras.kept { note["extras"] = .string(s) }
            meta[Library.notebookPrefix + r.id] = .object(note)
        }
    }

    /// His own icon by its id: as it is called now, else as it was printed.
    public func notebookIcon(id: String) -> NotebookIcon? {
        notebookIcons().first { $0.id == id } ?? printedNotebooks().last { $0.icons.contains { $0.id == id } }?.icons.first { $0.id == id }
    }
}

/// The seven days of a week for a page, Monday first.
public struct NotebookWeek: Equatable, Sendable {
    public var number: Int
    /// "Mon 28 Dec" …
    public var days: [String]
    /// The same days, YYYY-MM-DD.
    public var dates: [String]
    /// What his calendar holds on each, a line for each entry; empty = not asked for.
    public var events: [[String]] = []
    public var range: String { "\(days[0].split(separator: " ").dropFirst().joined(separator: " ")) \u{2013} \(days[6].split(separator: " ").dropFirst().joined(separator: " "))" }

    /// The week `ahead` weeks after the one `today` is in; nil when `today` is no date.
    public init?(today: String, ahead: Int) {
        var cal = Calendar(identifier: .iso8601); cal.timeZone = TimeZone(identifier: "UTC")!
        let f = DateFormatter(); f.locale = Locale(identifier: "en_GB"); f.timeZone = cal.timeZone; f.calendar = cal; f.dateFormat = "yyyy-MM-dd"
        guard let day = f.date(from: today), let monday = cal.dateInterval(of: .weekOfYear, for: day)?.start,
              let start = cal.date(byAdding: .weekOfYear, value: ahead, to: monday) else { return nil }
        number = cal.component(.weekOfYear, from: start)
        f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "EEE d MMM"
        days = (0..<7).compactMap { cal.date(byAdding: .day, value: $0, to: start).map(f.string) }
        f.dateFormat = "yyyy-MM-dd"
        dates = (0..<7).compactMap { cal.date(byAdding: .day, value: $0, to: start).map(f.string) }
    }
}
