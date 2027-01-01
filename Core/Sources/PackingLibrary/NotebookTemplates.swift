import Foundation
import CoreGraphics

// What a part of the notebook can be printed as (0.141, his ask of 30 Dec 2026: 25 to 50 templates, after the
// kinds pocketmod.com names). All drawn here, for our own page. A template is a list of strokes and words, so the
// paper, its small picture on the page and the reading of a scan (which covers the printed words) share one source.

public enum NotebookTemplate: Hashable, CaseIterable, Sendable, Identifiable {
    // Plan
    case day, today, weekGrid, month, year, taskChart, habits, timetable, project
    // Lists
    case todo, todoTwo, shopping, packing, gifts, holiday, lent, readWatch
    // Notes
    case meeting, cornell, call, contacts, prosCons, fourBoxes, mindMap, journal
    // Paper
    case smallSquares, triangles, handwriting, music, storyboard
    // Food
    case recipe, meals, coffee
    // On the way
    case travelDay, expenses, car, measures
    // Sport and health
    case workout, trainingWeek, raceDay, dive, golf, medicine, pressure, healthInfo
    // Games
    case sudoku, dotsAndBoxes, noughts, battleships, score
    // Filled in by the app (0.143)
    case words, emergency, cover
    // Over two parts, side by side (0.148)
    case monthLeft, monthRight, mindMapLeft, mindMapRight
    /// One of his own, by its id; one of his packing templates, by its id, and which of its pages (1, 2 …).
    case own(String), pack(String, Int)

    /// The 53 of the app. 🚨 The names are kept on paper's records: never change one.
    private static let named: [(NotebookTemplate, String)] = [
        (.day, "day"), (.today, "today"), (.weekGrid, "weekGrid"), (.month, "month"), (.year, "year"), (.taskChart, "taskChart"), (.habits, "habits"),
        (.timetable, "timetable"), (.project, "project"), (.todo, "todo"), (.todoTwo, "todoTwo"), (.shopping, "shopping"), (.packing, "packing"),
        (.gifts, "gifts"), (.holiday, "holiday"), (.lent, "lent"), (.readWatch, "readWatch"), (.meeting, "meeting"), (.cornell, "cornell"),
        (.call, "call"), (.contacts, "contacts"), (.prosCons, "prosCons"), (.fourBoxes, "fourBoxes"), (.mindMap, "mindMap"), (.journal, "journal"),
        (.smallSquares, "smallSquares"), (.triangles, "triangles"), (.handwriting, "handwriting"), (.music, "music"), (.storyboard, "storyboard"),
        (.recipe, "recipe"), (.meals, "meals"), (.coffee, "coffee"), (.travelDay, "travelDay"), (.expenses, "expenses"), (.car, "car"),
        (.measures, "measures"), (.workout, "workout"), (.trainingWeek, "trainingWeek"), (.raceDay, "raceDay"), (.dive, "dive"), (.golf, "golf"),
        (.medicine, "medicine"), (.pressure, "pressure"), (.healthInfo, "healthInfo"), (.sudoku, "sudoku"), (.dotsAndBoxes, "dotsAndBoxes"),
        (.noughts, "noughts"), (.battleships, "battleships"), (.score, "score"), (.words, "words"), (.emergency, "emergency"), (.cover, "cover"),
    ]
    private static let halves: [(NotebookTemplate, String)] = [(.monthLeft, "monthLeft"), (.monthRight, "monthRight"), (.mindMapLeft, "mindMapLeft"), (.mindMapRight, "mindMapRight")]
    private static let toName = Dictionary(uniqueKeysWithValues: named + halves), byName = Dictionary(uniqueKeysWithValues: (named + halves).map { ($0.1, $0.0) })
    public static let allCases: [NotebookTemplate] = named.map(\.0)

    /// As it is kept: no comma in it, and an older version takes one it does not know for a free part.
    public var rawValue: String {
        switch self {
        case .own(let id): return "own:\(id)"
        case .pack(let id, let page): return "pack:\(page):\(id)"
        default: return NotebookTemplate.toName[self] ?? ""
        }
    }
    public init?(rawValue: String) {
        if let t = NotebookTemplate.byName[rawValue] { self = t; return }
        let p = rawValue.split(separator: ":", maxSplits: 2, omittingEmptySubsequences: false).map(String.init)
        if p.count == 2, p[0] == "own", !p[1].isEmpty { self = .own(p[1]) }
        else if p.count == 3, p[0] == "pack", let page = Int(p[1]), page > 0, !p[2].isEmpty { self = .pack(p[2], page) }
        else { return nil }
    }

    public var id: String { rawValue }

    public enum Group: String, CaseIterable, Sendable, Identifiable {
        case plan = "Plan", lists = "Lists", notes = "Notes", paper = "Paper", food = "Food", way = "On the way", sport = "Sport and health", games = "Games", filled = "Filled in for you", mine = "Your own", packing = "Your packing templates"
        public var id: String { rawValue }
        /// The app's; what goes over two parts stands beside the small one, by its left half. His own come from the library.
        public var templates: [NotebookTemplate] {
            NotebookTemplate.allCases.filter { $0.group == self }.flatMap { t -> [NotebookTemplate] in t == .month ? [t, .monthLeft] : t == .mindMap ? [t, .mindMapLeft] : [t] }
        }
    }

    public var group: Group {
        switch self {
        case .day, .today, .weekGrid, .month, .year, .taskChart, .habits, .timetable, .project: return .plan
        case .todo, .todoTwo, .shopping, .packing, .gifts, .holiday, .lent, .readWatch: return .lists
        case .meeting, .cornell, .call, .contacts, .prosCons, .fourBoxes, .mindMap, .journal: return .notes
        case .smallSquares, .triangles, .handwriting, .music, .storyboard: return .paper
        case .recipe, .meals, .coffee: return .food
        case .travelDay, .expenses, .car, .measures: return .way
        case .workout, .trainingWeek, .raceDay, .dive, .golf, .medicine, .pressure, .healthInfo: return .sport
        case .sudoku, .dotsAndBoxes, .noughts, .battleships, .score: return .games
        case .words, .emergency, .cover: return .filled
        case .monthLeft, .monthRight: return .plan
        case .mindMapLeft, .mindMapRight: return .notes
        case .own: return .mine
        case .pack: return .packing
        }
    }

    /// Its name, in the app and at the top of the printed part.
    public var title: String {
        switch self {
        case .day: return "Day by the hour"
        case .today: return "Three things today"
        case .weekGrid: return "Week, three times a day"
        case .month: return "Month"
        case .year: return "Year"
        case .taskChart: return "Chores of the week"
        case .habits: return "Habits, 31 days"
        case .timetable: return "Timetable"
        case .project: return "Project"
        case .todo: return "To do"
        case .todoTwo: return "To do, two columns"
        case .shopping: return "Shopping"
        case .packing: return "Packing"
        case .gifts: return "Gift ideas"
        case .holiday: return "Holiday countdown"
        case .lent: return "Lent and borrowed"
        case .readWatch: return "To read and watch"
        case .meeting: return "Meeting"
        case .cornell: return "Notes with cues"
        case .call: return "Phone call"
        case .contacts: return "Contacts"
        case .prosCons: return "For and against"
        case .fourBoxes: return "Urgent or important"
        case .mindMap: return "Mind map"
        case .journal: return "Diary"
        case .smallSquares: return "Small squares"
        case .triangles: return "Triangles"
        case .handwriting: return "Writing lines"
        case .music: return "Music"
        case .storyboard: return "Storyboard"
        case .recipe: return "Recipe"
        case .meals: return "Meals of the week"
        case .coffee: return "Coffee tasting"
        case .travelDay: return "Travel day"
        case .expenses: return "Expenses"
        case .car: return "Car log"
        case .measures: return "Measurements"
        case .workout: return "Workout"
        case .trainingWeek: return "Training week"
        case .raceDay: return "Race day"
        case .dive: return "Dive"
        case .golf: return "Golf card"
        case .medicine: return "Medicines"
        case .pressure: return "Blood pressure"
        case .healthInfo: return "Health card"
        case .sudoku: return "Sudoku"
        case .dotsAndBoxes: return "Dots and boxes"
        case .noughts: return "Noughts and crosses"
        case .battleships: return "Battleships"
        case .score: return "Score sheet"
        case .words: return "Ten words to learn"
        case .emergency: return "Emergency page"
        case .cover: return "Front page"
        case .monthLeft: return "Month, left half"
        case .monthRight: return "Month, right half"
        case .mindMapLeft: return "Mind map, left half"
        case .mindMapRight: return "Mind map, right half"
        case .own: return "Your own"                     // its name is in the library (`Library.templateName`)
        case .pack: return "Packing list"
        }
    }

    // MARK: Which part has which

    /// The eight parts as one line to keep: names with commas between, empty = free to write on.
    public static func parts(_ kept: String) -> [Int: NotebookTemplate] {
        var out: [Int: NotebookTemplate] = [:]
        for (n, s) in kept.split(separator: ",", omittingEmptySubsequences: false).prefix(8).enumerated() { out[n + 1] = NotebookTemplate(rawValue: String(s.hasSuffix("+") ? s.dropLast() : s)) }
        return out
    }
    /// For a printed notebook: a page whose boxes are read carries a "+" when its rows are wider. A version before 0.148
    /// does not know that name and leaves the page alone; it would look for the boxes in the wrong place.
    static func keptPrinted(_ parts: [Int: NotebookTemplate], big: Bool) -> String {
        !big || parts.isEmpty ? kept(parts) : (1...8).map { n in parts[n].map { $0.rawValue + ($0.isToDo || $0 == .habits ? "+" : "") } ?? "" }.joined(separator: ",")
    }
    public static func kept(_ parts: [Int: NotebookTemplate]) -> String {
        parts.isEmpty ? "" : (1...8).map { parts[$0]?.rawValue ?? "" }.joined(separator: ",")
    }
}

/// Strokes and words on a part, in its own measures (points, y down).
struct TemplateArt {
    enum Op {
        case line(CGPoint, CGPoint, strong: Bool)
        case box(CGRect)
        case ring(CGRect)
        case dot(CGPoint)
        /// `y` is the baseline; `fit`: no wider than this.
        case word(String, x: CGFloat, y: CGFloat, size: CGFloat, align: CGFloat, fit: CGFloat)
    }
    private(set) var ops: [Op] = []
    /// An empty line he can have words printed on: which heading it stands under ("" = none), and where the words go.
    struct Slot { let section: String, x: CGFloat, y: CGFloat, size: CGFloat, fit: CGFloat }
    private(set) var slots: [Slot] = []
    private var section = ""
    let area: CGRect
    /// How much larger words and rows are on small paper.
    let f: CGFloat
    /// Makes a sudoku its own: the notebook's number and the part.
    let seed: Int
    let fill: NotebookFill

    init(_ t: NotebookTemplate, in area: CGRect, f: CGFloat, seed: Int = 1, fill: NotebookFill = NotebookFill()) {
        self.area = area; self.f = f; self.seed = seed; self.fill = fill
        make(t)
    }

    // MARK: Tools

    mutating func add(_ op: Op) { ops.append(op) }
    mutating func empty() { ops = []; slots = [] }
    mutating func slot(_ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ fit: CGFloat) { slots.append(Slot(section: section, x: x, y: y, size: size, fit: fit)) }

    var l: CGFloat { area.minX }
    var r: CGFloat { area.maxX }
    var t: CGFloat { area.minY }
    var b: CGFloat { area.maxY }
    var w: CGFloat { area.width }
    /// A row to write in: 5 mm on A4.
    var row: CGFloat { 14 * f }
    var small: CGFloat { 5.5 * f }

    mutating func h(_ y: CGFloat, _ x1: CGFloat, _ x2: CGFloat, strong: Bool = false) { ops.append(.line(CGPoint(x: x1, y: y), CGPoint(x: x2, y: y), strong: strong)) }
    mutating func v(_ x: CGFloat, _ y1: CGFloat, _ y2: CGFloat, strong: Bool = false) { ops.append(.line(CGPoint(x: x, y: y1), CGPoint(x: x, y: y2), strong: strong)) }
    mutating func word(_ s: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat? = nil, align: CGFloat = 0, fit: CGFloat? = nil) {
        ops.append(.word(s, x: x, y: y, size: size ?? small, align: align, fit: fit ?? (align == 0 ? r - x : w)))
    }
    func rows(_ from: CGFloat, _ to: CGFloat, _ high: CGFloat? = nil) -> Int { max(1, Int((to - from) / (high ?? row) + 0.001)) }

    /// Lines to write on, evenly down to `to`.
    mutating func lines(_ from: CGFloat, _ to: CGFloat, x1: CGFloat? = nil, x2: CGFloat? = nil) {
        let n = rows(from, to), high = (to - from) / CGFloat(n)
        for i in 1...n {
            let y = from + CGFloat(i) * high, a = x1 ?? l, e = x2 ?? r
            h(y, a, e); slot(a + 1, y - 2.5, min(7.5 * f, high * 0.62), e - a - 2)
        }
    }
    /// Boxes to tick, each with its line.
    mutating func ticks(_ from: CGFloat, _ to: CGFloat, x1: CGFloat? = nil, x2: CGFloat? = nil, _ names: [String] = [], tasks: [String] = []) {
        let a = x1 ?? l, e = x2 ?? r, n = names.isEmpty ? rows(from, to, 13 * f) : max(names.count, rows(from, to, 13 * f)), high = (to - from) / CGFloat(n), box = min(6 * f, high * 0.62)
        for i in 0..<n {
            let y = from + CGFloat(i + 1) * high
            ops.append(.box(CGRect(x: a, y: y - box - 1, width: box, height: box)))
            h(y, a + box + 3, e)
            if names.indices.contains(i) { word(names[i], a + box + 4, y - 2, min(small, high * 0.7), fit: e - a - box - 5) }
            if tasks.indices.contains(i) { word(tasks[i], a + box + 4, y - 2.5, min(7.5 * f, high * 0.62), fit: e - a - box - 5) }
            else if !names.indices.contains(i) { slot(a + box + 4, y - 2.5, min(7.5 * f, high * 0.62), e - a - box - 5) }
        }
    }
    /// A word and a line behind it, one under the other. Returns where they end.
    @discardableResult
    mutating func fields(_ names: [String], _ from: CGFloat, _ high: CGFloat? = nil, x1: CGFloat? = nil, x2: CGFloat? = nil, label: CGFloat = 40) -> CGFloat {
        let a = x1 ?? l, e = x2 ?? r, high = high ?? row
        for (i, s) in names.enumerated() {
            let y = from + CGFloat(i + 1) * high
            word(s, a, y - 2, min(small, high * 0.7), fit: label * f - 3)
            h(y, a + label * f, e)
        }
        return from + CGFloat(names.count) * high
    }
    /// A heading above, then columns to the end. Widths are parts of the whole; `first` fills the first column.
    mutating func table(_ heads: [(String, CGFloat)], _ from: CGFloat, _ to: CGFloat, first: [String] = [], count: Int? = nil) {
        let all = heads.map(\.1).reduce(0, +), head = min(9 * f, (to - from) * 0.45), top = from + head
        let n = count ?? (first.isEmpty ? rows(top, to) : first.count), high = (to - top) / CGFloat(n)
        var x = l
        for (i, c) in heads.enumerated() {
            let wide = w * c.1 / all
            word(c.0, x + 2, top - head * 0.28, min(small, head * 0.7), fit: wide - 3)
            if i > 0 { v(x, from, to) }
            x += wide
        }
        h(top, l, r, strong: true)
        for i in 1...n { h(top + CGFloat(i) * high, l, r) }
        let wide = w * heads[0].1 / all
        if first.isEmpty { for i in 1...n { slot(l + 2, top + CGFloat(i) * high - 2.5, min(7 * f, high * 0.62), wide - 4) } }
        for (i, s) in first.enumerated() { word(s, l + 2, top + (CGFloat(i) + 0.5) * high + 2 * f, min(small, high * 0.75), fit: wide - 3) }
    }
    /// Boxes in columns, each with its name in the corner.
    mutating func boxes(_ names: [String], columns: Int, _ from: CGFloat, _ to: CGFloat) {
        let down = (names.count + columns - 1) / columns, wide = w / CGFloat(columns), high = (to - from) / CGFloat(down)
        for (i, s) in names.enumerated() {
            let x = l + CGFloat(i % columns) * wide, y = from + CGFloat(i / columns) * high
            ops.append(.box(CGRect(x: x, y: y, width: wide, height: high)))
            if !s.isEmpty { word(s, x + 2.5, y + min(7 * f, high * 0.8), min(small, high * 0.62), fit: wide - 5) }
        }
    }
    /// A square net; every `strong`th line darker.
    mutating func net(_ x: CGFloat, _ y: CGFloat, _ cell: CGFloat, _ across: Int, _ down: Int, strong: Int = 0) {
        for i in 0...across { v(x + CGFloat(i) * cell, y, y + CGFloat(down) * cell, strong: strong > 0 && i % strong == 0) }
        for i in 0...down { h(y + CGFloat(i) * cell, x, x + CGFloat(across) * cell, strong: strong > 0 && i % strong == 0) }
    }
    mutating func title(_ s: String, _ y: CGFloat) -> CGFloat { section = s; word(s, l, y + 9 * f, 6 * f); return y + 10 * f }

    private static let days = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]

    // MARK: The templates

    private mutating func make(_ template: NotebookTemplate) {
        let days = Self.days
        switch template {
        // Plan
        case .day:
            let hours = Array(7...21), high = (b - t) / CGFloat(hours.count)
            for (i, hour) in hours.enumerated() {
                let y = t + CGFloat(i + 1) * high
                word(hour < 10 ? "0\(hour)" : "\(hour)", l, y - 2, min(small, high * 0.75), fit: 14 * f)
                h(y, l + 14 * f, r)
            }
        case .today:
            var y = title("The three that matter", t)
            let high = (b - y) * 0.42 / 3
            for n in 1...3 {
                let line = y + CGFloat(n) * high
                word("\(n)", l, line - 2, 9 * f, fit: 12 * f); h(line, l + 12 * f, r, strong: true)
            }
            y = title("If there is time", y + 3 * high + 2)
            ticks(y, b)
        case .weekGrid: table([("", 0.6), ("Morning", 1), ("Afternoon", 1), ("Evening", 1)], t, b, first: days)
        case .month: month(Array(0..<7), from: l, cell: w / 7)
        // Seven days and a column for notes over both pages: four columns each, the fold between Thursday and Friday.
        case .monthLeft: month(Array(0..<4), from: l, cell: (w + Notebook.margin) / 4)
        case .monthRight: month(Array(4..<8), from: l - Notebook.margin, cell: (w + Notebook.margin) / 4)
        case .year: boxes(["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"], columns: 3, t, b)
        case .taskChart: table([("What", 3.4)] + days.map { ($0, 1) }, t, b)
        case .habits:
            // Three habits, a round to fill for each day.
            let high = (b - t) / 3
            for n in 0..<3 {
                let y = t + CGFloat(n) * high
                word("Habit", l, y + 10 * f, fit: 20 * f); h(y + 11 * f, l + 20 * f, r)
                if fill.rows.indices.contains(n), !fill.rows[n].isEmpty { word(fill.rows[n], l + 21 * f, y + 9 * f, 7 * f) }
                let from = y + 13 * f, cell = min(w / 11, (y + high - from) / 3), wide = w / 11
                for d in 1...NotebookMonth.days(fill.month) {
                    let x = l + (CGFloat((d - 1) % 11) + 0.5) * wide, m = from + (CGFloat((d - 1) / 11) + 0.5) * cell, size = cell * 0.86
                    ops.append(.ring(CGRect(x: x - size / 2, y: m - size / 2, width: size, height: size)))
                    word("\(d)", x, m + cell * 0.15, min(5 * f, cell * 0.42), align: 0.5, fit: size)
                }
            }
        case .timetable: table([("Time", 0.8)] + days.prefix(5).map { ($0, 1) }, t, b)
        case .project:
            var y = fields(["Project", "Goal", "Ready by"], t)
            y = title("Next steps", y + 1); let mid = l + w * 0.62
            word("Who", mid + 3, y - 1 * f, fit: w * 0.17); word("By", l + w * 0.81 + 3, y - 1 * f, fit: w * 0.18)
            ticks(y, b, x2: mid); let n = rows(y, b, 13 * f), high = (b - y) / CGFloat(n)
            for i in 1...n { h(y + CGFloat(i) * high, mid + 3, l + w * 0.8); h(y + CGFloat(i) * high, l + w * 0.81 + 3, r) }
        // Lists
        case .todo: ticks(t, b, tasks: fill.rows)
        case .todoTwo:
            let n = rows(t, b, 13 * f)
            ticks(t, b, x2: l + w / 2 - 4, tasks: Array(fill.rows.prefix(n))); ticks(t, b, x1: l + w / 2 + 4, tasks: Array(fill.rows.dropFirst(n)))
        case .shopping:
            let names = [["Fruit and vegetables", "Bread", "Frozen"], ["Milk and cheese", "Meat and fish", "Home"]], high = (b - t) / 3
            for (c, side) in names.enumerated() { for (i, s) in side.enumerated() {
                let x = l + CGFloat(c) * (w / 2 + 4), y = t + CGFloat(i) * high
                section = s; word(s, x, y + 9 * f, 6 * f, fit: w / 2 - 4); ticks(y + 10 * f, y + high, x1: x, x2: x + w / 2 - 4)
            } }
        case .packing:
            let names = [("Clothes", ["Shirts", "Underwear", "Socks", "Jacket"]), ("Wash bag", ["Toothbrush", "Medicines", "Sunscreen"]),
                         ("Papers", ["Passport", "Tickets", "Cards"]), ("Devices", ["Phone", "Charger", "Headphones"])], high = (b - t) / 2
            for (i, part) in names.enumerated() {
                let x = l + CGFloat(i % 2) * (w / 2 + 4), y = t + CGFloat(i / 2) * high
                section = part.0; word(part.0, x, y + 9 * f, 6 * f, fit: w / 2 - 4); ticks(y + 10 * f, y + high, x1: x, x2: x + w / 2 - 4, part.1)
            }
        case .gifts: table([("Who", 1), ("Idea", 1.8), ("Price", 0.6), ("Got it", 0.55)], t, b)
        case .holiday:
            let high = (b - t) / 3
            for (i, s) in ["Two weeks before", "The week before", "The day itself"].enumerated() {
                let y = title(s, t + CGFloat(i) * high); ticks(y, t + CGFloat(i + 1) * high)
            }
        case .lent: table([("What", 1.6), ("Who", 1), ("Since", 0.7), ("Back", 0.6)], t, b)
        case .readWatch:
            let mid = t + (b - t) / 2
            var y = title("To read", t); ticks(y, mid)
            y = title("To watch", mid + 1); ticks(y, b)
        // Notes
        case .meeting:
            var y = fields(["About", "With"], t)
            let left = b - y
            y = title("Said", y + 1); lines(y, t + 2 * row + left * 0.42)
            y = title("Decided", t + 2 * row + left * 0.42 + 1); lines(y, t + 2 * row + left * 0.68)
            y = title("To do", t + 2 * row + left * 0.68 + 1); ticks(y, b)
        case .cornell:
            let foot = b - (b - t) * 0.24, x = l + w * 0.3
            word("Cues", l, t + 7 * f, 6 * f, fit: w * 0.3 - 4); word("Notes", x + 4, t + 7 * f, 6 * f)
            section = "Notes"; v(x, t, foot, strong: true); lines(t + 9 * f, foot, x1: x + 4); h(foot, l, r, strong: true)
            let y = title("In short", foot + 1); lines(y, b)
        case .call:
            var y = fields(["Who", "Number", "About"], t)
            y = title("Notes", y + 1); let end = b - 2 * row
            lines(y, end); fields(["Call back", "Next step"], end)
        case .contacts:
            let n = max(2, Int((b - t) / (3 * 13 * f))), high = (b - t) / CGFloat(n)
            for i in 0..<n { fields(["Name", "Phone", "Mail"], t + CGFloat(i) * high, (high - 4) / 3, label: 24) }
        case .prosCons:
            let y = fields(["Question"], t), end = b - row, mid = l + w / 2, top = y + 10 * f
            word("For", l, top - 2.5 * f, 6 * f, fit: w / 2 - 5); word("Against", mid + 5, top - 2.5 * f, 6 * f, fit: w / 2 - 5)
            h(top, l, r, strong: true); v(mid, y + 2, end - 2, strong: true)
            section = "For"; lines(top, end - 2, x2: mid - 5); section = "Against"; lines(top, end - 2, x1: mid + 5); fields(["So"], end)
        case .fourBoxes: boxes(["Urgent and important", "Important, not urgent", "Urgent, not important", "Neither"], columns: 2, t, b)
        case .mindMap: mindMap(middle: area.midX, wide: w)
        // One map over both pages; what lies beyond the fold is the other page's.
        case .mindMapLeft: mindMap(middle: r + Notebook.margin, wide: 2 * (w + Notebook.margin) - 2)
        case .mindMapRight: mindMap(middle: l - Notebook.margin, wide: 2 * (w + Notebook.margin) - 2)
        case .journal:
            var y = fields(["Where", "Weather", "With"], t)
            y = title("What happened", y + 1); let end = b - row
            lines(y, end); fields(["Best of it"], end)
        // Paper
        case .smallSquares:
            let cell = 7.085 * (f > 1 ? f * 1.2 : 1), across = Int(w / cell), down = Int((b - t) / cell)
            net(l + (w - CGFloat(across) * cell) / 2, t, cell, across, down, strong: 5)
        case .triangles:
            // Three directions of lines through one net of points, each cut at the frame.
            let side = 14.17 * f, high = side * 0.8660254, down = Int((b - t) / high), end = t + CGFloat(down) * high, tan60: CGFloat = 1.7320508
            for i in 0...down { h(t + CGFloat(i) * high, l, r) }
            let reach = (end - t) / tan60
            let out = Int((reach / side).rounded(.up)), across = Int((w / side).rounded(.up))
            for k in -out...(across + out) {
                for way in [CGFloat(1), -1] {
                    // From the top at `s` down to the right (or left).
                    let s = l + CGFloat(k) * side
                    if way > 0 ? s >= r || s + reach <= l : s <= l || s - reach >= r { continue }
                    var p = CGPoint(x: s, y: t), q = CGPoint(x: s + way * reach, y: end)
                    if p.x < l { p = CGPoint(x: l, y: t + (l - s) * way * tan60) }; if p.x > r { p = CGPoint(x: r, y: t + (r - s) * way * tan60) }
                    if q.x > r { q = CGPoint(x: r, y: t + (r - s) * way * tan60) }; if q.x < l { q = CGPoint(x: l, y: t + (l - s) * way * tan60) }
                    if q.y - p.y > 0.5 { ops.append(.line(p, q, strong: false)) }
                }
            }
        case .handwriting:
            // Four lines a row: up, middle, base, down.
            let n = rows(t, b, 24 * f), high = (b - t) / CGFloat(n), gap = high * 0.27
            for i in 0..<n { for k in 0..<4 { h(t + CGFloat(i) * high + CGFloat(k) * gap + 1, l, r, strong: k == 2) } }
        case .music:
            let n = rows(t, b, 32 * f), high = (b - t) / CGFloat(n), gap = high * 0.14
            for i in 0..<n {
                let y = t + CGFloat(i) * high + high * 0.2
                for k in 0..<5 { h(y + CGFloat(k) * gap, l, r) }
                v(l, y, y + 4 * gap); v(r, y, y + 4 * gap)
            }
        case .storyboard:
            let wide = (w - 8) / 2, high = (b - t) / 3
            for i in 0..<6 {
                let x = l + CGFloat(i % 2) * (wide + 8), y = t + CGFloat(i / 2) * high
                ops.append(.box(CGRect(x: x, y: y, width: wide, height: high - 12 * f)))
                word("\(i + 1)", x, y + high - 4 * f, fit: 7 * f); h(y + high - 3 * f, x + 7 * f, x + wide)
            }
        // Food
        case .recipe:
            let y = fields(["Name"], t), half = l + w / 2
            fields(["For"], y, x2: half - 5, label: 24); fields(["Time"], y, x1: half + 5, label: 24)
            var z = title("What you need", y + row + 1); let mid = z + (b - z) * 0.42
            lines(z, mid, x2: half - 4); lines(z, mid, x1: half + 4)
            z = title("How to make it", mid + 1); lines(z, b)
        case .meals: table([("", 0.5), ("Lunch", 1), ("Dinner", 1), ("To buy", 0.8)], t, b, first: days)
        case .coffee:
            let y = fields(["Coffee", "Roaster", "Grams, water", "Grind, time"], t, label: 44)
            let names = ["Aroma", "Acidity", "Sweetness", "Body", "Aftertaste"], end = b - row * 1.2, high = (end - y - 2) / CGFloat(names.count)
            for (i, s) in names.enumerated() {
                let m = y + 2 + (CGFloat(i) + 0.5) * high, d = min(8 * f, high * 0.8)
                word(s, l, m + 2 * f, min(small, high * 0.75), fit: 60 * f)
                for k in 0..<5 { ops.append(.ring(CGRect(x: l + w * 0.45 + CGFloat(k) * w * 0.11, y: m - d / 2, width: d, height: d))) }
            }
            fields(["Again?"], b - row, label: 44)
        // On the way
        case .travelDay:
            let y = fields(["From", "To", "Booking", "Seat, gate", "Sleeping at"], t, min(row, (b - t) / 10), label: 40)
            table([("Time", 0.5), ("What", 2)], y + 3, b)
        case .expenses:
            table([("Day", 0.6), ("What", 2), ("Paid with", 0.9), ("Amount", 0.9)], t, b - row)
            word("Together", l + w * 0.6, b - 2, 6 * f, fit: w * 0.18); h(b, l + w * 0.79, r, strong: true)
        case .car: table([("Day", 0.7), ("Km", 1), ("Litres or kWh", 1), ("Price", 0.8), ("Service", 1.1)], t, b)
        case .measures:
            let foot = b - 4 * row * 0.86, step = 14.17 * f, across = Int(w / step), down = max(1, Int((foot - t - 3) / step))
            let x = l + (w - CGFloat(across) * step) / 2
            for i in 0...across { for k in 0...down { ops.append(.dot(CGPoint(x: x + CGFloat(i) * step, y: t + 1 + CGFloat(k) * step))) } }
            table([("What", 1.6), ("Length", 1), ("Width", 1), ("Height", 1)], foot, b, count: 3)
        // Sport and health
        case .workout:
            table([("Exercise", 2), ("Set 1", 0.8), ("Set 2", 0.8), ("Set 3", 0.8), ("Set 4", 0.8)], t, b - row); fields(["It felt"], b - row, label: 28)
        case .trainingWeek: table([("", 0.55), ("Swim", 1), ("Bike", 1), ("Run", 1), ("Strength", 1)], t, b, first: days + ["Sum"])
            trainingCells()
        case .raceDay:
            var y = fields(["Race", "Start", "Goal"], t, min(row, (b - t) / 11), label: 28)
            y += 3; let end = b - (b - y) * 0.36
            table([("", 0.55), ("Time", 0.8), ("Plan", 1.4), ("Eat, drink", 1.1)], y, end, first: ["Swim", "T1", "Bike", "T2", "Run"])
            y = title("Do not forget", end + 1); ticks(y, b, x2: l + w / 2 - 4); ticks(y, b, x1: l + w / 2 + 4)
        case .dive:
            let mid = l + w / 2, n = 5, high = min(row, (b - t) * 0.6 / CGFloat(n))
            fields(["Place"], t, high, label: 28)
            fields(["In", "Depth, m", "Bar, start", "Water, \u{00B0}C"], t + high, high, x2: mid - 5, label: 34)
            fields(["Out", "Minutes", "Bar, end", "Sight, m"], t + high, high, x1: mid + 5, label: 34)
            let y = title("Seen", t + CGFloat(n) * high + 1); lines(y, b - row); fields(["Buddy"], b - row, label: 28)
        case .golf:
            // Two halves beside each other: 1–9 and 10–18.
            let gap: CGFloat = 8, wide = (w - gap) / 2, top = t + row, end = b, high = (end - top - 9 * f) / 10
            fields(["Course"], t, row - 3, label: 28)
            if let g = fill.extras.golf { word(g.name, l + 29 * f, t + row - 5, 7 * f, fit: w - 30 * f) }
            for side in 0..<2 {
                let x = l + CGFloat(side) * (wide + gap), y = top + 9 * f, cols: [(String, CGFloat)] = [("Hole", 0.24), ("Par", 0.22), ("Strokes", 0.30), ("Putts", 0.24)]
                var at = x
                for (i, c) in cols.enumerated() {
                    word(c.0, at + 1.5, y - 2.5 * f, fit: wide * c.1 - 2.5)
                    if i > 0 { v(at, top, end) }
                    at += wide * c.1
                }
                h(y, x, x + wide, strong: true)
                let pars = (0..<9).compactMap { fill.extras.golf?.par($0 + side * 9) }
                for n in 0..<10 {
                    if let par = n < pars.count ? pars[n] : n == 9 && pars.count == 9 ? pars.reduce(0, +) : nil { word("\(par)", x + wide * 0.35, y + (CGFloat(n) + 0.5) * high + 2 * f, min(small, high * 0.75), align: 0.5, fit: wide * 0.2) }
                    word(n == 9 ? "Sum" : "\(n + 1 + side * 9)", x + 1.5, y + (CGFloat(n) + 0.5) * high + 2 * f, min(small, high * 0.75), fit: wide * 0.24 - 2.5)
                    h(y + CGFloat(n + 1) * high, x, x + wide, strong: n == 8)
                }
            }
        case .medicine: table([("Medicine", 2.6), ("Dose", 1.1)] + days.map { ($0, 0.8) }, t, b)
        case .pressure: table([("Day", 0.9), ("Time", 0.8), ("Upper", 0.8), ("Lower", 0.8), ("Pulse", 0.8), ("Note", 1.3)], t, b)
        case .healthInfo:
            let names = ["Name", "Born", "Blood group", "Illnesses", "", "Medicines", "", "", "Allergies", "Doctor", "Please call"]
            fields(names, t, min(row, (b - t) / CGFloat(names.count)), label: 40)
        // Games
        case .sudoku:
            let cell = min(w, b - t) / 9, x = area.midX - 4.5 * cell
            net(x, t, cell, 9, 9, strong: 3)
            for (i, n) in Sudoku.puzzle(seed).enumerated() where n > 0 {
                word("\(n)", x + (CGFloat(i % 9) + 0.5) * cell, t + (CGFloat(i / 9) + 0.72) * cell, cell * 0.62, align: 0.5, fit: cell)
            }
        case .dotsAndBoxes:
            let step = 14.17 * f, across = Int((w - 2) / step), down = Int((b - t - 2) / step), x = l + (w - CGFloat(across) * step) / 2
            for i in 0...across { for k in 0...down { ops.append(.dot(CGPoint(x: x + CGFloat(i) * step, y: t + 1 + CGFloat(k) * step))) } }
        case .noughts:
            let wide = w / 3, high = (b - t) / 3, side = min(wide, high) * 0.8
            for i in 0..<9 {
                let x = l + (CGFloat(i % 3) + 0.5) * wide - side / 2, y = t + (CGFloat(i / 3) + 0.5) * high - side / 2
                for k in 1...2 { v(x + CGFloat(k) * side / 3, y, y + side); h(y + CGFloat(k) * side / 3, x, x + side) }
            }
        case .battleships:
            // My sea and yours: 8 × 8 each, side by side, the ships below.
            let gap: CGFloat = 8, cell = min((w - gap) / 2 / 9, (b - t - 10 * f) / 14)
            for side in 0..<2 {
                let x = l + CGFloat(side) * (w + gap) / 2, y = t + 9 * f
                word(side == 0 ? "My sea" : "Your sea", x, t + 7 * f, 6 * f, fit: w / 2 - gap)
                for i in 0..<8 {
                    word(String(UnicodeScalar(UInt8(65 + i))), x + (CGFloat(i) + 1.5) * cell, y + cell * 0.75, cell * 0.6, align: 0.5, fit: cell)
                    word("\(i + 1)", x + cell * 0.5, y + (CGFloat(i) + 1.72) * cell, cell * 0.6, align: 0.5, fit: cell)
                }
                net(x + cell, y + cell, cell, 8, 8)
            }
            let from = t + 9 * f + 9 * cell + 6, high = (b - from) / 4
            for (i, n) in [4, 3, 3, 2].enumerated() {
                let d = min(cell, high * 0.75), y = from + CGFloat(i) * high
                for k in 0..<n { ops.append(.box(CGRect(x: l + CGFloat(k) * d, y: y, width: d, height: d))) }
                word(["Battleship, 4", "Cruiser, 3", "Cruiser, 3", "Destroyer, 2"][i], l + 5 * d, y + d * 0.75, min(small, high * 0.75), fit: w / 2)
            }
        case .score:
            table([("Round", 0.7), ("", 1), ("", 1), ("", 1), ("", 1)], t, b - row)
            word("Sum", l + 2, b - 3, 6 * f, fit: w * 0.13); h(b, l, r, strong: true)
            for k in 0..<4 { v(l + w * (0.7 + CGFloat(k)) / 4.7, b - row, b) }
        // Filled in by the app
        case .words:
            // The meaning on the outer half: the page is folded back along the middle line. Odd pages lie on the right.
            let ten = LearnWords.ten(LearnWords.set(seed), fill.language), mid = area.midX, half = w / 2 - 5, outRight = seed % 2 == 1
            let front = outRight ? l : mid + 5, back = outRight ? mid + 5 : l, top = t + 10 * f, high = (b - top) / CGFloat(ten.words.count)
            word(LearnWords.name(fill.language), front, top - 3 * f, 6 * f, fit: half); word(ten.title, back, top - 3 * f, 6 * f, fit: half)
            v(mid, t, b, strong: true); h(top, l, mid - 5, strong: true); h(top, mid + 5, r, strong: true)
            for (i, pair) in ten.words.enumerated() {
                let y = top + (CGFloat(i) + 1) * high, size = min(7 * f, high * 0.62)
                word(pair.word, front, y - high * 0.3, size, fit: half); word(pair.means, back, y - high * 0.3, size, fit: half)
                h(y, front, front + half)
            }
        case .emergency: emergency(fill.card)
        case .own(let id): if let o = fill.extras.own[id] { own(o) }
        case .pack(let id, let page): if let p = fill.extras.packs[id] { pack(p, page) }
        case .cover:
            // The photo and the title are drawn by `Notebook.drawCover`; this is their place, for the small picture.
            let frame = CGRect(x: l, y: t, width: w, height: (b - t) * 0.76)
            ops.append(.box(frame)); ops.append(.ring(CGRect(x: frame.maxX - 40, y: frame.minY + 14, width: 18, height: 18)))
            let foot = frame.maxY - 8, a = CGPoint(x: l + w * 0.32, y: frame.minY + frame.height * 0.35), c = CGPoint(x: l + w * 0.68, y: frame.minY + frame.height * 0.55)
            ops.append(.line(CGPoint(x: l + 8, y: foot), a, strong: true)); ops.append(.line(a, CGPoint(x: l + w * 0.56, y: foot), strong: true))
            ops.append(.line(CGPoint(x: l + w * 0.5, y: foot - 14), c, strong: true)); ops.append(.line(c, CGPoint(x: r - 8, y: foot), strong: true))
            word("Your title", area.midX, b - 8 * f, 12 * f, align: 0.5)
        }
    }

    private mutating func mindMap(middle: CGFloat, wide: CGFloat) {
        let c = CGPoint(x: middle, y: area.midY), rx = wide * 0.19, ry = (b - t) * 0.12
        ops.append(.ring(CGRect(x: c.x - rx, y: c.y - ry, width: 2 * rx, height: 2 * ry)))
        for (dx, dy) in [(-1.0, -1.0), (0, -1), (1, -1), (-1, 1), (0, 1), (1, 1)] {
            let ex = wide * 0.155, ey = (b - t) * 0.09, e = CGPoint(x: c.x + dx * (wide / 2 - ex), y: c.y + dy * ((b - t) / 2 - ey))
            ops.append(.ring(CGRect(x: e.x - ex, y: e.y - ey, width: 2 * ex, height: 2 * ey)))
            let from = CGPoint(x: c.x + dx * rx * 0.72, y: c.y + dy * ry * (dx == 0 ? 1 : 0.69)), to = CGPoint(x: e.x - dx * ex * 0.55, y: e.y - dy * ey * (dx == 0 ? 1 : 0.84))
            ops.append(.line(from, to, strong: false))
        }
    }

    /// The numbers large, then every line that must be read. Nothing is cut without saying so: smaller first, then the last line says there is more.
    private mutating func emergency(_ card: EmergencyCard?) {
        // Never a number of a country he did not choose.
        guard let card else { word("Choose the country in the app", l, t + 10 * f, 7 * f, fit: w); return }
        var y = t
        // Which country it is for: a page kept from the last journey must not pass for this one.
        word(card.country, r, y + 5 * f, 5 * f, align: 1, fit: w * 0.5); if card.numbers.count > 1 { y += 6 * f }
        if card.numbers.count == 1 { word(card.numbers[0].number, l, y + 15 * f, 19 * f, fit: w * 0.45); y += 19 * f }
        else {
            for (i, n) in card.numbers.enumerated() {
                let x = l + CGFloat(i) * w / 3
                word(n.name, x, y + 5 * f, 5 * f, fit: w / 3 - 3); word(n.number, x, y + 16 * f, 13 * f, fit: w / 3 - 4)
            }
            y += 20 * f
        }
        h(y, l, r, strong: true)
        var all: [(String, String)] = [(card.help, "")] + card.others.map { ($0, "") } + [(card.speaks, "")].filter { !$0.0.isEmpty }
        if !card.contacts.isEmpty { all.append(("\(card.callTitle):", "")); all += card.contacts.map { ($0.name, $0.phone) } }
        if !card.medical.isEmpty { all.append(("\(card.medicalTitle):", "")); all += (card.known + card.medical).map { ($0, "") } }
        var size = 6.6 * f, rows: [(String, String)] = []
        repeat {
            rows = all.flatMap { left, right -> [(String, String)] in
                right.isEmpty ? TemplateArt.wrapped(left, size, w - 1).map { ($0, "") }
                    : Notebook.measure(left, size) + Notebook.measure(right, size) + 6 <= w ? [(left, right)] : TemplateArt.wrapped(left, size, w - 1).map { ($0, "") } + [("", right)]
            }
            if CGFloat(rows.count) * size * 1.22 <= b - y - 1 { break }
            size -= 0.2
        } while size > 4.4 * f
        let room = max(1, Int((b - y - 1) / (size * 1.22)))
        if rows.count > room { rows = Array(rows.prefix(room - 1)) + [("\u{2026} more in the app AMS Packing", "")] }
        for (i, row) in rows.enumerated() {
            let base = y + CGFloat(i + 1) * size * 1.22 - size * 0.1
            if !row.0.isEmpty { word(row.0, l, base, size, fit: w) }
            if !row.1.isEmpty { word(row.1, r, base, size, align: 1, fit: w) }
        }
    }

    /// Broken between words, a word too long for a line inside it.
    static func wrapped(_ s: String, _ size: CGFloat, _ wide: CGFloat) -> [String] {
        var out: [String] = [], line = ""
        for part in s.split(separator: " ").map(String.init) {
            let next = line.isEmpty ? part : "\(line) \(part)"
            if Notebook.measure(next, size) <= wide { line = next; continue }
            if !line.isEmpty { out.append(line) }
            line = part
            while Notebook.measure(line, size) > wide, line.count > 1 {
                var head = line
                while head.count > 1, Notebook.measure(head, size) > wide { head.removeLast() }
                out.append(head); line = String(line.dropFirst(head.count))
            }
        }
        if !line.isEmpty { out.append(line) }
        return out
    }
}

/// A sudoku with one answer, always the same for the same seed.
enum Sudoku {
    private struct Dice { var s: UInt64; mutating func next(_ n: Int) -> Int { s = s &* 6364136223846793005 &+ 1442695040888963407; return Int((s >> 33) % UInt64(n)) } }
    private static let lock = NSLock()
    nonisolated(unsafe) private static var made: [Int: [Int]] = [:]

    static func puzzle(_ seed: Int) -> [Int] {
        lock.lock(); defer { lock.unlock() }
        if let have = made[seed] { return have }
        let new = make(seed)
        if made.count > 60 { made.removeAll() }
        made[seed] = new
        return new
    }

    private static func make(_ seed: Int) -> [Int] {
        var d = Dice(s: UInt64(bitPattern: Int64(seed)) &* 0x9E3779B97F4A7C15 &+ 11)
        func mixed(_ n: Int) -> [Int] { var a = Array(0..<n); for i in stride(from: n - 1, to: 0, by: -1) { a.swapAt(i, d.next(i + 1)) }; return a }
        // A full board that is right by its making, then rows, columns and figures mixed within the rules.
        let figures = mixed(9), rows = mixed(3).flatMap { b in mixed(3).map { b * 3 + $0 } }, columns = mixed(3).flatMap { b in mixed(3).map { b * 3 + $0 } }
        var board = rows.flatMap { r in columns.map { c in figures[(r * 3 + r / 3 + c) % 9] + 1 } }
        var left = 81
        for cell in mixed(81) where left > 34 {                             // 34 figures: an easy to middling one
            let was = board[cell]; board[cell] = 0
            if answers(board, 2) == 1 { left -= 1 } else { board[cell] = was }
        }
        return board
    }

    /// How many answers, counted up to `most`.
    static func answers(_ start: [Int], _ most: Int) -> Int {
        var board = start, rows = [Int](repeating: 0, count: 9), cols = rows, boxes = rows
        for i in 0..<81 where board[i] > 0 {
            let bit = 1 << board[i], x = i / 27 * 3 + i % 9 / 3
            if (rows[i / 9] | cols[i % 9] | boxes[x]) & bit != 0 { return 0 }
            rows[i / 9] |= bit; cols[i % 9] |= bit; boxes[x] |= bit
        }
        func go() -> Int {
            // The free cell with the fewest figures left.
            var best = -1, can = 0, few = 10
            for i in 0..<81 where board[i] == 0 {
                let free = ~(rows[i / 9] | cols[i % 9] | boxes[i / 27 * 3 + i % 9 / 3]) & 0x3FE, n = free.nonzeroBitCount
                if n < few { best = i; can = free; few = n; if n < 2 { break } }
            }
            if best < 0 { return 1 }
            var found = 0
            let r = best / 9, c = best % 9, x = best / 27 * 3 + best % 9 / 3
            for n in 1...9 where can & (1 << n) != 0 {
                let bit = 1 << n
                board[best] = n; rows[r] |= bit; cols[c] |= bit; boxes[x] |= bit
                found += go()
                board[best] = 0; rows[r] &= ~bit; cols[c] &= ~bit; boxes[x] &= ~bit
                if found >= most { break }
            }
            return found
        }
        return go()
    }
}
