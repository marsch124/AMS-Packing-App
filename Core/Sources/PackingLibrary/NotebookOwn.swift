#if canImport(CoreGraphics)
import Foundation
import CoreGraphics
import PackingCore

// His own templates and what the app fills in since 0.148 (his 19 picks of 31 Dec 2026): a page of his own rows, a ready
// one with his words, a form from a photo; a packing template to tick; birthdays on the Month; the sessions of his
// training plan; a course on the Golf card. Everything printed is kept with the notebook, so a scan is read right later.

// MARK: - A template of his own (6, 7, 8)

/// One part of a page he made: a heading and what is under it.
public struct OwnBlock: Codable, Equatable, Hashable, Sendable {
    public enum Kind: String, CaseIterable, Sendable {
        case ticks, lines, columns, boxes, fields, dots, squares
        public var title: String {
            switch self {
            case .ticks: return "Tick boxes"
            case .lines: return "Lines"
            case .columns: return "Columns"
            case .boxes: return "Boxes"
            case .fields: return "Words with a line"
            case .dots: return "Dots"
            case .squares: return "Squares"
            }
        }
        /// What his words are, one on each line; nil = it has none.
        public var asks: String? {
            switch self {
            case .ticks: return "What stands beside the boxes"
            case .lines: return "What stands on the lines"
            case .columns: return "The name of each column"
            case .boxes: return "The name of each box"
            case .fields: return "The words"
            case .dots, .squares: return nil
            }
        }
        public var most: Int { self == .columns ? 6 : self == .boxes ? 12 : 40 }
    }
    var kindName: String
    public var heading: String
    public var words: [String]
    /// 1 small, 2 middle, 3 large: its share of the page.
    public var size: Int
    public var kind: Kind { get { Kind(rawValue: kindName) ?? .lines } set { kindName = newValue.rawValue } }
    public init(_ kind: Kind, heading: String = "", words: [String] = [], size: Int = 2) { kindName = kind.rawValue; self.heading = heading; self.words = words; self.size = size }
}

public struct OwnTemplate: Codable, Equatable, Hashable, Sendable, Identifiable {
    public var id: String
    public var name: String
    /// The ready one it began as, by its kept name; "" = his own rows.
    public var base = ""
    /// His word for a printed one; "" = left away.
    public var words: [String: String] = [:]
    /// What is printed on the empty lines, by the heading above them ("" = none above).
    public var lines: [String: [String]] = [:]
    public var blocks: [OwnBlock] = []
    /// The id of the photo it is printed from; "" = none.
    public var photo = ""
    public init(id: String = "", name: String = "", base: String = "", words: [String: String] = [:], lines: [String: [String]] = [:], blocks: [OwnBlock] = [], photo: String = "") {
        self.id = id; self.name = name; self.base = base; self.words = words; self.lines = lines; self.blocks = blocks; self.photo = photo
    }
    enum CodingKeys: String, CodingKey { case id, name, base, words, lines, blocks, photo }
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id); name = try c.decode(String.self, forKey: .name)
        base = (try? c.decode(String.self, forKey: .base)) ?? ""; words = (try? c.decode([String: String].self, forKey: .words)) ?? [:]
        lines = (try? c.decode([String: [String]].self, forKey: .lines)) ?? [:]; blocks = (try? c.decode([OwnBlock].self, forKey: .blocks)) ?? []
        photo = (try? c.decode(String.self, forKey: .photo)) ?? ""
    }
    public static let longest = 28, mostBlocks = 6
}

/// A word of a ready template he can change, and how many empty lines stand under it.
public struct ChangeableWord: Equatable, Sendable, Identifiable {
    public var word: String
    public var rows: Int
    /// Printed itself; off: only the lines (a page without a heading).
    public var printed: Bool
    public var id: String { "\(printed) \(word)" }
}

extension NotebookTemplate {
    /// The words of a ready one he can change, in order; empty = it cannot be changed.
    public var changeable: [ChangeableWord] {
        switch self {
        // Those the app fills in or reads back would lose that; the others have no words of their own.
        case .todo, .todoTwo, .month, .trainingWeek, .golf, .habits, .words, .emergency, .cover, .sudoku, .battleships, .monthLeft, .monthRight, .mindMapLeft, .mindMapRight, .own, .pack: return []
        default: break
        }
        let art = TemplateArt(self, in: Notebook.templateArea(to: Notebook.part.height - 74), f: 1)
        var out: [ChangeableWord] = []
        for case .word(let s, _, _, _, _, _) in art.ops where s.contains(where: \.isLetter) && !out.contains(where: { $0.word == s }) { out.append(ChangeableWord(word: s, rows: 0, printed: true)) }
        for slot in art.slots {
            if let n = out.firstIndex(where: { $0.word == slot.section }) { out[n].rows += 1 }
            else { out.insert(ChangeableWord(word: slot.section, rows: 1, printed: false), at: 0) }
        }
        return out
    }

    /// The two halves of one over two parts.
    public var halves: (left: NotebookTemplate, right: NotebookTemplate)? {
        switch self {
        case .monthLeft, .monthRight: return (.monthLeft, .monthRight)
        case .mindMapLeft, .mindMapRight: return (.mindMapLeft, .mindMapRight)
        default: return nil
        }
    }
    /// Its name among the templates, where the two halves are one choice.
    public var choiceTitle: String {
        switch self {
        case .monthLeft, .monthRight: return "Month, over two parts"
        case .mindMapLeft, .mindMapRight: return "Mind map, over two parts"
        default: return title
        }
    }

    /// Other words for it (his pick 3): what one might type and not find by its name.
    var also: String {
        switch self {
        case .day: return "hours schedule agenda diary planner appointments today"
        case .today: return "priorities focus important top"
        case .weekGrid: return "planner agenda schedule weekly"
        case .month, .monthLeft, .monthRight: return "calendar planner birthdays holidays monthly dates"
        case .year: return "calendar planner months yearly"
        case .taskChart: return "household cleaning housework family duties weekly"
        case .habits: return "routine streak tracker daily goals month"
        case .timetable: return "school lessons schedule hours classes"
        case .project: return "plan goal steps work"
        case .todo: return "tasks checklist list tick errands"
        case .todoTwo: return "tasks checklist list tick errands"
        case .shopping: return "groceries food supermarket list buy store"
        case .packing: return "luggage suitcase travel trip bag clothes list"
        case .gifts: return "presents birthday christmas"
        case .holiday: return "vacation travel trip preparation before"
        case .lent: return "loan owe return"
        case .readWatch: return "books films movies series reading television"
        case .meeting: return "work minutes conference agenda"
        case .cornell: return "study course lecture learning school"
        case .call: return "telephone conversation ring"
        case .contacts: return "addresses people telephone email"
        case .prosCons: return "pros cons decision choose choice"
        case .fourBoxes: return "eisenhower priorities matrix tasks"
        case .mindMap, .mindMapLeft, .mindMapRight: return "ideas brainstorm thoughts think"
        case .journal: return "journal day memories travel writing"
        case .smallSquares: return "graph grid maths squared millimetre"
        case .triangles: return "isometric drawing 3d sketch grid"
        case .handwriting: return "calligraphy letters practice lined"
        case .music: return "notes staves score song guitar piano"
        case .storyboard: return "film video comic drawing sketch scenes"
        case .recipe: return "cooking baking kitchen food dish ingredients"
        case .meals: return "cooking food kitchen menu lunch dinner weekly"
        case .coffee: return "espresso beans brew cup taste"
        case .travelDay: return "flight train journey trip airport ticket itinerary"
        case .expenses: return "money costs budget spending cash receipts"
        case .car: return "petrol fuel charging mileage driving vehicle kilometres"
        case .measures: return "size length width centimetres furniture room"
        case .workout: return "gym strength exercise training sets bike run fitness"
        case .trainingWeek: return "triathlon swim bike cycling run sport plan fitness"
        case .raceDay: return "triathlon competition marathon swim bike run ironman"
        case .dive: return "scuba diving sea log underwater"
        case .golf: return "scorecard course holes round club"
        case .medicine: return "pills tablets drugs doctor weekly"
        case .pressure: return "heart pulse doctor health"
        case .healthInfo: return "doctor allergies medical blood illness"
        case .sudoku: return "puzzle numbers game"
        case .dotsAndBoxes: return "game children play squares"
        case .noughts: return "tic tac toe game children play"
        case .battleships: return "game ships sea play"
        case .score: return "game points cards results"
        case .words: return "language vocabulary spanish swedish french italian german portuguese learn"
        case .emergency: return "ambulance help doctor sos accident police"
        case .cover: return "title photo picture"
        case .own: return "mine own"
        case .pack: return "luggage suitcase checklist things bag packing tick"
        }
    }

    /// Does what he typed fit: its name, its group, or the beginning of another word for it. Every word he typed must.
    public func fits(_ query: String, named name: String? = nil) -> Bool {
        let typed = query.split(whereSeparator: \.isWhitespace).map(String.init)
        let words = also.split(separator: " ")
        return !typed.isEmpty && typed.allSatisfy { t in
            (name ?? choiceTitle).localizedStandardContains(t) || group.rawValue.localizedStandardContains(t)
                || words.contains { $0.range(of: t, options: [.caseInsensitive, .diacriticInsensitive, .anchored]) != nil }
        }
    }
}

// MARK: - What is filled in, as printed

public struct NotebookExtras: Codable, Equatable, Sendable {
    /// A packing template, its names in order; `pages`: how many parts of this notebook it goes on.
    public struct Pack: Codable, Equatable, Sendable {
        public var title: String, names: [String], pages: Int
        public init(title: String, names: [String], pages: Int) { self.title = title; self.names = names; self.pages = pages }
    }
    public struct Golf: Codable, Equatable, Sendable {
        public var name: String, pars: [Int]
        public init(name: String, pars: [Int]) { self.name = name; self.pars = pars }
        /// Nine holes are played twice. nil = not known.
        func par(_ hole: Int) -> Int? { let n = pars.count == 9 ? hole % 9 : hole; return pars.indices.contains(n) && pars[n] > 0 ? pars[n] : nil }
    }
    /// Larger words and rows on the templates.
    public var big = false
    public var own: [String: OwnTemplate] = [:]
    public var packs: [String: Pack] = [:]
    /// The Month's own dates, "2027-01"; "" = none. And who is celebrated on which day.
    public var month = ""
    public var days: [String: [String]] = [:]
    /// Seven days, four sports: what the plan says. And "Week 2".
    public var training: [[String]] = []
    public var trainingTitle = ""
    public var golf: Golf?
    /// For "The same as last time": a week on part 1, a pouch's list on part 8.
    public var week = false
    public var pouch = ""
    public init() {}

    enum CodingKeys: String, CodingKey { case big, own, packs, month, days, training, trainingTitle, golf, week, pouch }
    /// Key by key: one a newer version wrote in another way leaves the rest readable.
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        func get<T: Decodable>(_ k: CodingKeys, _ none: T) -> T { (try? c.decode(T.self, forKey: k)) ?? none }
        big = get(.big, false); own = get(.own, [:]); packs = get(.packs, [:]); month = get(.month, ""); days = get(.days, [:])
        training = get(.training, []); trainingTitle = get(.trainingTitle, ""); golf = try? c.decode(Golf.self, forKey: .golf); week = get(.week, false); pouch = get(.pouch, "")
    }
    var kept: String? {
        let e = JSONEncoder(); e.outputFormatting = .sortedKeys
        return (try? e.encode(self)).flatMap { String(data: $0, encoding: .utf8) }
    }
    private final class Held { let is0: NotebookExtras; init(_ x: NotebookExtras) { is0 = x } }
    private static let held: NSCache<NSString, Held> = { let c = NSCache<NSString, Held>(); c.countLimit = 400; return c }()
    /// The printed notebooks are looked through often; each text is read once.
    static func read(_ s: String?) -> NotebookExtras {
        guard let s else { return NotebookExtras() }
        if let h = held.object(forKey: s as NSString) { return h.is0 }
        let x = (try? JSONDecoder().decode(NotebookExtras.self, from: Data(s.utf8))) ?? NotebookExtras()
        held.setObject(Held(x), forKey: s as NSString)
        return x
    }

    /// What stands at the top of a part in place of the template's own name.
    func heading(_ t: NotebookTemplate) -> String? {
        switch t {
        case .own(let id): return own[id]?.name
        case .pack(let id, let page): return packs[id].map { $0.pages > 1 ? "\($0.title), \(page) of \($0.pages)" : $0.title }
        case .month, .monthLeft, .monthRight: return month.isEmpty ? "Month" : NotebookMonth.title(month)
        case .mindMapLeft, .mindMapRight: return "Mind map"
        case .trainingWeek: return trainingTitle.isEmpty ? nil : "Training, \(trainingTitle)"
        default: return nil
        }
    }
    /// Its words are his, to be read well: darker.
    func fills(_ t: NotebookTemplate) -> Bool {
        switch t {
        case .own, .pack: return true
        case .month, .monthLeft, .monthRight: return !month.isEmpty
        case .trainingWeek: return !training.isEmpty
        case .golf: return golf != nil
        default: return false
        }
    }
}

// MARK: - Drawing them

extension TemplateArt {
    /// His page: the ready one with his words in it, or his own rows.
    mutating func own(_ o: OwnTemplate) {
        if let base = NotebookTemplate(rawValue: o.base), !base.changeable.isEmpty {
            let made = TemplateArt(base, in: area, f: f, seed: seed, fill: fill)
            for op in made.ops {
                if case .word(let s, let x, let y, let size, let align, let fit) = op, let new = o.words[s] {
                    if !new.isEmpty { add(.word(new, x: x, y: y, size: size, align: align, fit: fit)) }
                } else { add(op) }
            }
            for (section, says) in o.lines { put(says, on: made.slots.filter { $0.section == section }) }
            return
        }
        let blocks = o.blocks.prefix(OwnTemplate.mostBlocks), all = CGFloat(blocks.map { min(3, max(1, $0.size)) }.reduce(0, +))
        guard all > 0 else { return }
        var y = t
        for block in blocks {
            let high = (b - t) * CGFloat(min(3, max(1, block.size))) / all, end = y + high - (blocks.count > 1 ? 2 : 0)
            var from = y
            if !block.heading.isEmpty { let room = min(10 * f, high * 0.45); word(block.heading, l, y + room * 0.9, room * 0.6); from = y + room }
            draw(block, from, end)
            y += high
        }
    }

    private mutating func draw(_ k: OwnBlock, _ from: CGFloat, _ to: CGFloat) {
        let words = Array(k.words.filter { !$0.isEmpty }.prefix(k.kind.most)), first = slots.count          // on lines and boxes to tick an empty one is a line left free
        switch k.kind {
        case .ticks: ticks(from, to); put(k.words, on: Array(slots[first...]))
        case .lines: lines(from, to); put(k.words, on: Array(slots[first...]))
        case .columns:
            if words.isEmpty { table([("", 1), ("", 1), ("", 1)], from, to) } else { table(words.map { ($0, 1) }, from, to) }
        case .boxes: boxes(words.isEmpty ? [""] : words, columns: words.count > 6 ? 3 : words.count > 1 ? 2 : 1, from, to)
        case .fields:
            let names = words.isEmpty ? [""] : words, high = min(row, (to - from) / CGFloat(names.count)), size = min(small, high * 0.7)
            // As wide as the longest word, half the page at most.
            let label = min(w / 2, (names.map { Notebook.measure($0, size) }.max() ?? 0) + 5)
            for (i, s) in names.enumerated() { let y = from + CGFloat(i + 1) * high; if !s.isEmpty { word(s, l, y - 2, size, fit: label - 3) }; h(y, l + label, r) }
        case .dots:
            let step = 14.17 * f, across = Int(w / step), down = max(0, Int((to - from - 2) / step)), x = l + (w - CGFloat(across) * step) / 2
            for i in 0...across { for n in 0...down { add(.dot(CGPoint(x: x + CGFloat(i) * step, y: from + 1 + CGFloat(n) * step))) } }
        case .squares:
            let cell = min(14.17 * f, to - from), across = Int(w / cell), down = max(1, Int((to - from) / cell + 0.001))
            net(l + (w - CGFloat(across) * cell) / 2, from, cell, across, down)
        }
    }

    /// His words on the lines from the top; more than there are lines: the last says how many more.
    mutating func put(_ says: [String], on lines: [Slot]) {
        guard !lines.isEmpty else { return }
        var says = says; while says.last?.isEmpty == true { says.removeLast() }
        let over = says.dropFirst(lines.count - 1).filter { !$0.isEmpty }.count
        let shown = says.count > lines.count ? Array(says.prefix(lines.count - 1)) + ["and \(over) more"] : says
        for (s, at) in zip(shown, lines) where !s.isEmpty { word(s, at.x, at.y, at.size, fit: at.fit) }
    }

    static func packRow(_ f: CGFloat) -> CGFloat { 11.5 * f }
    /// A packing template, two columns of boxes to tick.
    mutating func pack(_ p: NotebookExtras.Pack, _ page: Int) {
        let rows = max(1, Int((b - t) / TemplateArt.packRow(f))), high = (b - t) / CGFloat(rows), holds = rows * 2, box = 5.5 * f
        let rest = Array(p.names.dropFirst((page - 1) * holds)), cut = rest.count > holds && page >= p.pages
        let shown = cut ? Array(rest.prefix(holds - 1)) + ["and \(rest.count - holds + 1) more"] : Array(rest.prefix(holds))
        let two = shown.count > rows, wide = two ? (w - 6) / 2 : w, each = two ? (shown.count + 1) / 2 : rows
        for (n, name) in shown.enumerated() {
            let x = l + CGFloat(n / each) * (wide + 6), y = t + CGFloat(n % each + 1) * high
            if !(cut && n == shown.count - 1) { add(.box(CGRect(x: x, y: y - box - 2, width: box, height: box))) }
            word(name, x + box + 4, y - 2.5, 6.5 * f, fit: wide - box - 5)
        }
    }

    /// Month: the columns it has on this part (0 = Monday … 6, 7 = Notes), from `x0`, each `cell` wide.
    mutating func month(_ columns: [Int], from x0: CGFloat, cell: CGFloat) {
        let names = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun", "Notes"], top = t + 9 * f, dated = NotebookMonth.first(fill.extras.month)
        let weeks = dated.map { ($0.weekday + $0.days + 6) / 7 } ?? 6, high = (b - top) / CGFloat(weeks), days = columns.filter { $0 < 7 }.count, end = x0 + CGFloat(columns.count) * cell
        // A word at the fold stays clear of it.
        for (i, c) in columns.enumerated() { word(names[c], x0 + (CGFloat(i) + 0.5) * cell, top - 2.5 * f, align: 0.5, fit: cell - 2) }
        for i in 0...columns.count { v(x0 + CGFloat(i) * cell, top, b) }
        h(top, x0, end); h(b, x0, end)
        for i in 1..<weeks { h(top + CGFloat(i) * high, x0, x0 + CGFloat(days) * cell) }
        guard let dated else { return }
        for day in 1...dated.days {
            let place = dated.weekday + day - 1
            guard let i = columns.firstIndex(of: place % 7) else { continue }
            let x = x0 + CGFloat(i) * cell, y = top + CGFloat(place / 7) * high, size = min(5.5 * f, high * 0.3)
            word("\(day)", x + 2, y + size + 0.5, size, fit: cell - 4)
            let small = min(4.4 * f, high * 0.2), step = small * 1.12, room = max(0, Int((high - size - 2) / step))
            let rows = (fill.extras.days["\(day)"] ?? []).flatMap { TemplateArt.wrapped($0, small, cell - 4) }
            let shown = rows.count > room ? Array(rows.prefix(max(0, room - 1))) + (room > 0 ? ["+ more"] : []) : rows
            for (n, s) in shown.enumerated() { word(s, x + 2, y + size + 1 + CGFloat(n + 1) * step - small * 0.1, small, fit: cell - 4) }
        }
    }

    /// The sessions of his plan in the table that `trainingWeek` has just drawn: Mon … Sun, then Sum.
    mutating func trainingCells() {
        let top = t + 9 * f, high = (b - top) / 8, all: CGFloat = 4.55, wide = w / all
        for (d, day) in fill.extras.training.prefix(7).enumerated() { for (k, s) in day.prefix(4).enumerated() where !s.isEmpty {
            word(s, l + (0.55 + CGFloat(k)) * wide + 2, top + (CGFloat(d) + 0.5) * high + 2 * f, min(6 * f, high * 0.6), fit: wide - 3)
        } }
    }
}

extension NotebookMonth {
    /// Its first day's place in the week (0 = Monday) and how many days it has.
    static func first(_ m: String) -> (weekday: Int, days: Int)? {
        guard title(m) != m, let since = daysBetween("2024-01-01", "\(m)-01") else { return nil }          // a Monday
        return (((since % 7) + 7) % 7, days(m))
    }
}

extension Notebook {
    /// How many things of a packing template go on one part.
    public static func packHolds(_ size: NotebookSize, icons: Int, big: Bool) -> Int {
        let area = templateArea(to: icons == 0 ? part.height - 74 : ownY - 23)
        return max(1, Int(area.height / TemplateArt.packRow(words(size, big: big)))) * 2
    }
    /// The parts that lie side by side when it is open: where a template over two parts can go, each by its left one.
    public static func pairs(_ fold: NotebookFold) -> [Int] { fold == .booklet ? [2, 4, 6] : [1, 2, 3, 5, 6, 7] }
    /// The pair for one he wants on part `n`: with `n` in it if there is one, a free one first.
    public static func pair(for n: Int, _ fold: NotebookFold, free: (Int) -> Bool) -> Int {
        let all = pairs(fold), with = [n, n - 1].filter(all.contains)
        if let whole = with.first(where: { free($0) && free($0 + 1) }) ?? with.first { return whole }
        return all.first { free($0) && free($0 + 1) } ?? all.min { abs($0 - n) < abs($1 - n) } ?? 2
    }
}

// MARK: - Which parts a choice goes on

extension Notebook {
    public struct Placed: Equatable, Sendable {
        public var parts: [Int: NotebookTemplate]
        /// Where it went.
        public var on: [Int] = []
        /// What had no room.
        public var left: [NotebookTemplate] = []
        /// Nothing was free: all eight begun anew.
        public var anew = false
    }

    /// Off a part; the other half of one over two parts goes with it.
    private static func clear(_ n: Int, _ parts: inout [Int: NotebookTemplate]) {
        if let t = parts[n], let h = t.halves { let other = t == h.left ? n + 1 : n - 1; if parts[other] == (t == h.left ? h.right : h.left) { parts[other] = nil } }
        parts[n] = nil
    }
    private static func put(_ t: NotebookTemplate, _ n: Int, _ out: inout Placed) {
        if let h = t.halves { for (k, half) in [(n, h.left), (n + 1, h.right)] { clear(k, &out.parts); out.parts[k] = half; out.on.append(k) } }
        else { clear(n, &out.parts); out.parts[n] = t; out.on.append(n) }
    }
    /// The pages of each packing list count from 1 in the order of the parts.
    private static func tidy(_ parts: [Int: NotebookTemplate]) -> [Int: NotebookTemplate] {
        var out = parts, seen: [String: Int] = [:]
        for n in parts.keys.sorted() { if case .pack(let id, _) = parts[n]! { seen[id, default: 0] += 1; out[n] = .pack(id, seen[id]!) } }
        return out
    }

    /// One choice. `free`: no template, no week and no list on a part; `pages`: how many parts a packing list wants.
    public static func choose(_ t: NotebookTemplate?, on part: Int, all: Bool, parts: [Int: NotebookTemplate], fold: NotebookFold, free: (Int) -> Bool, pages: (String) -> Int) -> Placed {
        var out = Placed(parts: parts)
        guard let t else {
            for n in all ? Array(1...8) : [part] { clear(n, &out.parts); out.on.append(n) }
            out.parts = tidy(out.parts); return out
        }
        if t.halves != nil {
            for n in all ? (fold == .booklet ? [2, 4, 6] : [1, 3, 5, 7]) : [pair(for: part, fold, free: free)] { put(t, n, &out) }
        } else if case .pack(let id, _) = t {
            // On the parts once: chosen again, it moves.
            for (n, old) in out.parts { if case .pack(id, _) = old { out.parts[n] = nil } }
            let now = out.parts, next = all ? Array(1...8) : [part] + (part + 1 ..< 9).filter { free($0) || (parts[$0] != nil && now[$0] == nil) }
            for (page, n) in next.prefix(max(1, pages(id))).enumerated() { put(.pack(id, page + 1), n, &out) }
        } else { for n in all ? Array(1...8) : [part] { put(t, n, &out) } }
        out.parts = tidy(out.parts)
        return out
    }

    /// Several at once, in the order he ticked them, on the free parts; none free: all eight anew.
    public static func several(_ list: [NotebookTemplate], parts: [Int: NotebookTemplate], fold: NotebookFold, free: (Int) -> Bool, pages: (String) -> Int) -> Placed {
        var room = (1...8).filter(free), out = Placed(parts: parts)
        // A packing list that is on already keeps its parts, and takes more or fewer as it needs.
        func its(_ t: NotebookTemplate) -> [Int] {
            guard case .pack(let id, _) = t else { return [] }
            return out.parts.keys.sorted().filter { if case .pack(id, _) = out.parts[$0] { return true }; return false }
        }
        if room.isEmpty, !list.allSatisfy({ !its($0).isEmpty }) { room = Array(1...8); out.parts = [:]; out.anew = true }
        for t in list {
            if t.halves != nil {
                guard let n = pairs(fold).first(where: { room.contains($0) && room.contains($0 + 1) }) else { out.left.append(t); continue }
                put(t, n, &out); room.removeAll { $0 == n || $0 == n + 1 }
            } else if case .pack(let id, _) = t {
                let old = its(t); for n in old { out.parts[n] = nil }
                let take = (old + room.filter { !old.contains($0) }).prefix(max(1, pages(id))).sorted()
                guard !take.isEmpty else { out.left.append(t); continue }
                room = Set(room + old).subtracting(take).sorted()
                for (page, n) in take.enumerated() { put(.pack(id, page + 1), n, &out) }
            } else if let n = room.first { put(t, n, &out); room.removeFirst() } else { out.left.append(t) }
        }
        out.parts = tidy(out.parts)
        return out
    }

    /// Halves that do not lie side by side with this fold, or lost their other half: the parts they are on.
    public static func apart(_ parts: [Int: NotebookTemplate], _ fold: NotebookFold) -> [Int] {
        parts.keys.sorted().filter { n in
            guard let t = parts[n], let h = t.halves else { return false }
            let left = t == h.left ? n : n - 1
            return !pairs(fold).contains(left) || parts[left] != h.left || parts[left + 1] != h.right
        }
    }
}

// MARK: - Kept in the library

extension Library {
    static let templateLookPrefix = "notebookLook:", ownTemplatePrefix = "notebookOwn:", golfCoursePrefix = "notebookCourse:", templateGroupsKey = "notebookGroups"
    static func isTemplateNote(_ key: String) -> Bool { key == templateGroupsKey || key.hasPrefix(templateLookPrefix) || key.hasPrefix(ownTemplatePrefix) || key.hasPrefix(golfCoursePrefix) }

    // Favourites (1) and hidden ones (9): a note for each template, so two devices never write over each other.
    private func looks(_ what: String) -> Set<NotebookTemplate> {
        Set(meta.compactMap { k, v in k.hasPrefix(Library.templateLookPrefix) && v[what]?.boolValue == true ? NotebookTemplate(rawValue: String(k.dropFirst(Library.templateLookPrefix.count))) : nil })
    }
    private mutating func look(_ t: NotebookTemplate, _ what: String, _ on: Bool) {
        let key = Library.templateLookPrefix + t.rawValue
        var o = meta[key]?.objectValue ?? [:]
        o[what] = on ? .bool(true) : nil
        meta[key] = o.isEmpty ? nil : .object(o)
    }
    /// In the order of the app's list, his own ones last, by name.
    public func favouriteTemplates() -> [NotebookTemplate] {
        let on = looks("star"), ready = NotebookTemplate.Group.allCases.flatMap(\.templates)
        return ready.filter(on.contains) + (ownTemplates().map { .own($0.id) } + packingTemplates()).filter(on.contains)
    }
    public func hiddenTemplates() -> Set<NotebookTemplate> { looks("hide") }
    public mutating func setFavourite(_ t: NotebookTemplate, _ on: Bool) { look(t, "star", on) }
    public mutating func setHidden(_ t: NotebookTemplate, _ on: Bool) { look(t, "hide", on) }

    /// His order of the groups (10); one he has not placed comes where the app has it, his own first.
    public func templateGroups() -> [NotebookTemplate.Group] {
        let all: [NotebookTemplate.Group] = [.mine] + NotebookTemplate.Group.allCases.filter { $0 != .mine }          // his packing templates last: there may be many
        let his = (meta[Library.templateGroupsKey]?.arrayValue ?? []).compactMap { $0.stringValue.flatMap(Library.group) }
        return his.isEmpty ? all : his + all.filter { !his.contains($0) }
    }
    public mutating func setTemplateGroups(_ g: [NotebookTemplate.Group]) { meta[Library.templateGroupsKey] = .array(g.map { .string(Library.key($0)) }) }
    /// Kept by these, never by the words on the screen.
    private static let groupKeys: [(NotebookTemplate.Group, String)] = [(.plan, "plan"), (.lists, "lists"), (.notes, "notes"), (.paper, "paper"), (.food, "food"), (.way, "way"), (.sport, "sport"), (.games, "games"), (.filled, "filled"), (.mine, "mine"), (.packing, "packing")]
    private static func key(_ g: NotebookTemplate.Group) -> String { groupKeys.first { $0.0 == g }!.1 }
    private static func group(_ k: String) -> NotebookTemplate.Group? { groupKeys.first { $0.1 == k }?.0 }

    /// The last ones he printed (2), the newest first.
    public func recentTemplates(_ most: Int = 6) -> [NotebookTemplate] {
        var out: [NotebookTemplate] = []
        for book in newestFirst() { for n in book.parts.keys.sorted() {
            var t = book.parts[n]!
            if let h = t.halves { t = h.left } else if case .pack(let id, _) = t { t = .pack(id, 1) }
            if !out.contains(t), has(t) { out.append(t) }
            if out.count == most { return out }
        } }
        return out
    }
    private func newestFirst() -> [PrintedNotebook] { printedNotebooks().sorted { ($0.ref.start, $0.ref.number, $0.id) > ($1.ref.start, $1.ref.number, $1.id) } }

    /// The notebook he printed last (13); nil = none yet, or nothing was on it.
    public func lastNotebookIsOld() -> Bool { newestFirst().first?.old == true }
    public func lastNotebook() -> NotebookSet? {
        guard let b = newestFirst().first else { return nil }
        let parts = b.parts.filter { has($0.value) }, week = parts[1] == nil && (b.extras.week || b.events.contains { !$0.isEmpty }), pouch = parts[8] == nil ? b.extras.pouch : ""
        return parts.isEmpty && !week && pouch.isEmpty ? nil : NotebookSet(id: "last", name: "Notebook \(b.ref.number)", parts: parts, week: week, pouch: pouch)
    }

    /// Is it still there? One of his own or a packing template may have been removed.
    public func has(_ t: NotebookTemplate) -> Bool {
        switch t {
        case .own(let id): return ownTemplate(id: id) != nil
        case .pack(let id, _): return templates.contains { $0.id == id }
        default: return true
        }
    }
    /// Its name, his own ones too. `page`: with the page of a packing list on several parts.
    public func templateName(_ t: NotebookTemplate) -> String {
        switch t {
        case .own(let id): return ownTemplate(id: id)?.name ?? t.title
        case .pack(let id, let page): return templates.first { $0.id == id }.map { page > 1 ? "\($0.name), \(page)" : $0.name } ?? t.title
        default: return t.title
        }
    }
    public func templateChoiceName(_ t: NotebookTemplate) -> String { t.halves == nil ? templateName(t) : t.choiceTitle }

    // MARK: His own

    public func ownTemplates() -> [OwnTemplate] {
        meta.compactMap { k, v in
            guard k.hasPrefix(Library.ownTemplatePrefix), let s = v["is"]?.stringValue, var o = try? JSONDecoder().decode(OwnTemplate.self, from: Data(s.utf8)) else { return nil }
            o.id = String(k.dropFirst(Library.ownTemplatePrefix.count))
            return o
        }.sorted { ($0.name.lowercased(), $0.id) < ($1.name.lowercased(), $1.id) }
    }
    public func ownTemplate(id: String) -> OwnTemplate? {
        meta[Library.ownTemplatePrefix + id]?["is"]?.stringValue.flatMap { try? JSONDecoder().decode(OwnTemplate.self, from: Data($0.utf8)) }
    }
    /// What is wrong with it; "" = it can be saved.
    public func wrong(with o: OwnTemplate, photo: Bool) -> String {
        let name = jsTrim(o.name)
        if name.isEmpty { return "Give it a name first." }
        if ownTemplates().contains(where: { $0.id != o.id && $0.name.lowercased() == name.lowercased() }) { return "You have one called \u{201C}\(name)\u{201D} already." }
        if o.base.isEmpty, o.blocks.isEmpty, !photo { return "Put something on the page first." }
        return ""
    }
    /// Saves it, new or changed. `photo`: a new picture (JPEG). Returns its id, nil = not saved.
    public mutating func saveOwnTemplate(_ new: OwnTemplate, photo: Data? = nil) -> String? {
        guard wrong(with: new, photo: photo != nil || !new.photo.isEmpty).isEmpty else { return nil }
        var o = new
        o.name = String(jsTrim(o.name).prefix(OwnTemplate.longest))
        if o.id.isEmpty { o.id = PackingEnv.makeId() }
        o.blocks = o.blocks.prefix(OwnTemplate.mostBlocks).map { var k = $0; k.heading = jsTrim(k.heading); k.words = Library.trimmed(k.words); return k }
        o.lines = o.lines.mapValues(Library.trimmed).filter { !$0.value.isEmpty }
        if let photo, !photo.isEmpty {
            let p = PhotoRecord(id: PackingEnv.makeId(), data: "data:image/jpeg;base64,\(photo.base64EncodedString())", createdAt: nowISO())
            photos.append(p); o.photo = p.id
        }
        guard let s = (try? JSONEncoder().encode(o)).flatMap({ String(data: $0, encoding: .utf8) }) else { return nil }
        meta[Library.ownTemplatePrefix + o.id] = .object(["is": .string(s), "photo": .string(o.photo)])
        // The old photo stays: another device may still name it. Worth a look offers it after a day.
        return o.id
    }
    /// Empty lines at the end go; one in the middle stays, a line left free on purpose.
    private static func trimmed(_ s: [String]) -> [String] { var s = s.map { jsTrim($0) }; while s.last == "" { s.removeLast() }; return s }
    public mutating func removeOwnTemplate(id: String) {
        let old = ownTemplate(id: id)?.photo ?? ""
        meta[Library.ownTemplatePrefix + id] = nil; meta[Library.templateLookPrefix + NotebookTemplate.own(id).rawValue] = nil
        if !old.isEmpty, !photoInUse(old) { photos.removeAll { $0.id == old } }
    }
    /// The photos his templates are printed from: in use, so Worth a look never offers them.
    func ownTemplatePhotoIds() -> [String] { meta.compactMap { k, v in k.hasPrefix(Library.ownTemplatePrefix) ? v["photo"]?.stringValue : nil }.filter { !$0.isEmpty } }

    // MARK: His packing templates (16)

    /// Each one with something on it.
    public func packingTemplates() -> [NotebookTemplate] {
        let there = Set(items.map(\.id)), used = Set(memberships.filter { there.contains($0.itemId) }.map(\.templateId))
        return templates.filter { $0.role != CONTAINER_ROLE && $0.role != "loose" && used.contains($0.id) }.stableSorted(compare: { a, b in jsLocaleCompare(a.name, b.name) }).map { .pack($0.id, 1) }
    }
    /// Its things as the template has them, section by section.
    public func packNames(_ id: String) -> [String] {
        guard let l = resolvedTemplate(id: id) else { return [] }
        return l.items.map { jsTrim($0.name) }.filter { !$0.isEmpty }
    }

    /// How many parts it wants.
    public func packPages(_ id: String, _ size: NotebookSize, icons: Int, big: Bool) -> Int {
        let holds = Notebook.packHolds(size, icons: icons, big: big)
        return min(8, max(1, (packNames(id).count + holds - 1) / holds))
    }
    /// The packing lists on these parts, as they are now.
    public func packs(on parts: [Int: NotebookTemplate]) -> [String: NotebookExtras.Pack] {
        var count: [String: Int] = [:]
        for case .pack(let id, _) in parts.values { count[id, default: 0] += 1 }
        return Dictionary(uniqueKeysWithValues: count.map { id, n in (id, NotebookExtras.Pack(title: templates.first { $0.id == id }?.name ?? "Packing list", names: packNames(id), pages: n)) })
    }
    /// His own templates on these parts, as they are now.
    public func owns(on parts: [Int: NotebookTemplate]) -> [String: OwnTemplate] {
        var out: [String: OwnTemplate] = [:]
        for case .own(let id) in parts.values { out[id] = ownTemplate(id: id) }
        return out
    }

    // MARK: Courses (20)

    public struct GolfCourse: Equatable, Sendable, Identifiable {
        public var id: String, name: String, pars: [Int]
        public var mark: String { "\(id)|\(name)|\(pars.map(String.init).joined(separator: ","))" }
    }
    public func golfCourses() -> [GolfCourse] {
        meta.compactMap { k, v in
            guard k.hasPrefix(Library.golfCoursePrefix), let name = v["name"]?.stringValue, !name.isEmpty else { return nil }
            let pars = (v["pars"]?.arrayValue ?? []).map { p -> Int in if case .number(let n) = p, n.isFinite, (0...9).contains(n) { return Int(n) }; return 0 }
            return GolfCourse(id: String(k.dropFirst(Library.golfCoursePrefix.count)), name: name, pars: pars)
        }.sorted { ($0.name.lowercased(), $0.id) < ($1.name.lowercased(), $1.id) }
    }
    /// The courses in the file of AMS Golf Companion (golf.json); nil = it is not that file. Its rounds and the rest are not looked at.
    public static func golfCourses(in file: Data) -> [GolfCourse]? {
        struct File: Decodable {
            struct Course: Decodable {
                struct Meta: Decodable { var deletedAt: Anything? }
                struct Hole: Decodable { var number: Int; var par: Int? }
                var id: String; var name: String; var holes: [Hole]?; var meta: Meta?
            }
            struct Anything: Decodable { init(from d: Decoder) throws {} }
            struct Loose: Decodable { var course: Course?; init(from d: Decoder) throws { course = try? Course(from: d) } }
            var courses: [Loose]
        }
        guard let f = try? JSONDecoder().decode(File.self, from: file) else { return nil }
        return f.courses.compactMap(\.course).filter { $0.meta?.deletedAt == nil && !jsTrim($0.name).isEmpty }.map { c in
            let by = Dictionary((c.holes ?? []).map { ($0.number, $0.par ?? 0) }, uniquingKeysWith: { a, _ in a }), last = min(18, by.keys.max() ?? 0)
            return GolfCourse(id: c.id, name: jsTrim(c.name), pars: last < 1 ? [] : (1...last).map { n in by[n].flatMap { (0...9).contains($0) ? $0 : nil } ?? 0 })
        }
    }
    /// Those of `all` that are not here yet, and those that are here with another name or other pars. `seen`: what this device
    /// found in the file the last time; one that is still the same there is no news, so a device whose file is behind never
    /// puts an old par back over the newer one of another device.
    public func golfNews(_ all: [GolfCourse], seen: [String] = []) -> (new: [GolfCourse], changed: [GolfCourse]) {
        let here = Dictionary(golfCourses().map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        return (all.filter { here[$0.id] == nil }, all.filter { here[$0.id] != nil && here[$0.id] != $0 && !seen.contains($0.mark) })
    }
    /// Brought in, new or as they are now; one that is no longer in the file stays.
    public mutating func keepGolfCourses(_ all: [GolfCourse]) { for c in all { meta[Library.golfCoursePrefix + c.id] = .object(["name": .string(c.name), "pars": .array(c.pars.map { .number(Double($0)) })]) } }
}

// MARK: - His training plan (18) and birthdays (17), from calendar entries

public enum CalendarWords {
    /// AMS Triathlon Training's entries of seven days, as "Swim 40", "Bike 2h30min", "Rest day": into Swim, Bike, Run, Strength.
    public static func training(_ days: [[String]]) -> [[String]] {
        days.prefix(7).map { day in
            var cells = ["", "", "", ""]
            func add(_ s: String, _ n: Int) { cells[n] += (cells[n].isEmpty ? "" : ", ") + s }
            for entry in day {
                let title = jsTrim(entry)
                guard !title.isEmpty else { continue }
                if let n = ["swim", "bike", "run", "strength"].firstIndex(where: { title.lowercased() == $0 || title.lowercased().hasPrefix($0 + " ") }) {
                    let rest = jsTrim(String(title.drop { !$0.isWhitespace }))
                    add(rest.isEmpty ? "yes" : rest.allSatisfy(\.isNumber) ? "\(rest) min" : rest.replacingOccurrences(of: "h", with: " h ").replacingOccurrences(of: "min", with: " min").split(separator: " ").joined(separator: " "), n)
                } else if title.lowercased() == "rest day" { add("Rest", 0) } else { add(title, 3) }
            }
            return cells
        }
    }

    /// "Kim Example’s 50th Birthday" = "Kim Example 50"; a holiday stays as it is.
    public static func birthday(_ title: String) -> String {
        let s = title.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        guard let r = s.range(of: #"(['’]s?)?( (\d+)(st|nd|rd|th))? birthday$"#, options: [.regularExpression, .caseInsensitive]), r.lowerBound > s.startIndex else { return s }
        let age = s[r].filter(\.isNumber)
        return s[..<r.lowerBound] + (age.isEmpty ? "" : " \(age)")
    }
}
#endif
