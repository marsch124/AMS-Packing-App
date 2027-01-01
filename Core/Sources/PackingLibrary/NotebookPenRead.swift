#if canImport(Vision) && canImport(CoreText)
import Foundation
import CoreGraphics
import Vision

// Reading the pen on a To do or a Habits page (0.144). The page is upright and cut out already; the square code at its
// foot is far from the top, so its place there can be two points off. First the printed lines are looked for near where
// they should be, quarter by quarter; then each box and each ring is looked into.

extension Notebook {
    /// What the pen says; nil = no page that is read this way. Its ticks count also when the words cannot be read now. `page`: the part alone, upright. Slow: off the main thread.
    public static func pen(_ page: CGImage, number: Int, ref: NotebookRef, book: PrintedNotebook) -> PenPage? {
        guard let t = book.parts[number], t.isToDo || t == .habits, let g = Grey(page), g.w > 0 else { return nil }
        let art = art(t, number: number, ref: ref, book: book), k = CGFloat(g.w) / part.width, fit = Shift(art, g, k)
        func at(_ x: CGFloat, _ y: CGFloat) -> CGFloat { let d = fit.at(CGPoint(x: x, y: y)); return g.at(CGPoint(x: (x + d.x) * k, y: (y + d.y) * k)) }
        /// The paper just there: a hand's shadow over half the page is no ink. Where the shadow's own edge runs through, it
        /// covers a whole side a little way out, in one piece; a cross that reaches so far only touches there.
        func paper(_ r: CGRect) -> CGFloat {
            let b = r.insetBy(dx: -4, dy: -4)
            var all: [CGFloat] = [], round: [CGFloat] = [], y = b.minY
            while y <= b.maxY { var x = b.minX; while x <= b.maxX { all.append(at(x, y)); x += 0.8 }; y += 0.8 }
            let light = all.sorted()[all.count * 8 / 10]
            for i in 0..<Int(b.width / 0.8) { round.append(at(b.minX + CGFloat(i) * 0.8, b.minY)) }
            for i in 0..<Int(b.height / 0.8) { round.append(at(b.maxX, b.minY + CGFloat(i) * 0.8)) }
            for i in 0..<Int(b.width / 0.8) { round.append(at(b.maxX - CGFloat(i) * 0.8, b.maxY)) }
            for i in 0..<Int(b.height / 0.8) { round.append(at(b.minX, b.maxY - CGFloat(i) * 0.8)) }
            var run: [CGFloat] = [], best: [CGFloat] = []
            for v in round + round { if v < light * 0.72 { run.append(v); if run.count > best.count { best = run }; if run.count == round.count { break } } else { run = [] } }
            guard best.count * 100 >= round.count * 22 else { return light }
            let dim = best.sorted()[best.count / 2]
            return dim > light * 0.3 ? dim : light
        }
        /// The share of points in it that a pen has made dark.
        func ink(_ r: CGRect, _ keep: (CGFloat, CGFloat) -> Bool = { _, _ in true }) -> CGFloat {
            var all = 0, dark = 0, y = r.minY
            let light = paper(r)
            while y <= r.maxY { var x = r.minX; while x <= r.maxX { if keep(x, y) { all += 1; if at(x, y) < light * 0.66 { dark += 1 } }; x += 0.35 }; y += 0.35 }
            return all == 0 ? 0 : CGFloat(dark) / CGFloat(all)
        }
        if t == .habits {
            let rings = art.rings(), lines = art.nameLines()
            let read = lines.isEmpty ? [] : handLines(page, number: number, ref: ref, book: book) ?? []
            var habits: [PenHabit] = []
            for n in lines.indices {
                let days = rings.indices.filter { rings[$0].habit == n }.compactMap { i -> Int? in
                    let r = rings[i].ring, c = CGPoint(x: r.midX, y: r.midY), most = r.width / 2 - 1.2, least = r.width * 0.23
                    // Between the ring and its figure: a clean one is empty there, a tick, a cross or a fill is not.
                    let share = ink(r) { x, y in let d = hypot(x - c.x, y - c.y); return d < most && d > least }
                    return share >= 0.04 ? rings[i].day : nil
                }
                let line = lines[n], known = book.habits.indices.contains(n) ? book.habits[n] : ""
                let mine = known.isEmpty ? read.filter { $0.box.midY > line.y - 13 * art.f && $0.box.midY < line.y + 3 && $0.box.maxX > line.x1 }.map(\.text).joined(separator: " ") : known
                habits.append(PenHabit(name: mine, days: days))
            }
            return .habits(habits)
        }
        /// A long line in pieces, each beside its own paper.
        func lineInk(_ r: CGRect) -> CGFloat {
            let n = max(1, Int((r.width / 40).rounded(.up))), w = r.width / CGFloat(n)
            return (0..<n).map { ink(CGRect(x: r.minX + CGFloat($0) * w, y: r.minY, width: w, height: r.height)) }.reduce(0, +) / CGFloat(n)
        }
        let rows = art.toDoRows(), printed = book.tasks[number] ?? []
        var lines = rows.enumerated().map { n, r -> PenLine in
            let ticked = ink(r.box.insetBy(dx: 1, dy: 1)) >= 0.06
            // The middle of the line, so a tail from the one above does not count.
            let written = printed.indices.contains(n) || lineInk(CGRect(x: r.x1, y: r.y - min(r.high * 0.72, 9), width: r.x2 - r.x1, height: min(r.high * 0.55, 7))) >= 0.004
            return PenLine(row: n, ticked: ticked, written: written, text: printed.indices.contains(n) ? printed[n].text : "")
        }
        guard lines.contains(where: { $0.written && !printed.indices.contains($0.row) }) else { return .tasks(lines) }
        let read = handLines(page, number: number, ref: ref, book: book, covering: rows.map(\.box)) ?? []
        for w in read.sorted(by: { $0.box.minX < $1.box.minX }) {
            let x = max(w.box.minX, rows.map(\.x1).min() ?? 0) + 4
            guard let n = rows.indices.filter({ x >= rows[$0].box.minX && x <= rows[$0].x2 && w.box.midY > rows[$0].y - rows[$0].high - 1 && w.box.midY <= rows[$0].y + 3 })
                .min(by: { abs(rows[$0].y - 5 - w.box.midY) < abs(rows[$1].y - 5 - w.box.midY) }), !printed.indices.contains(n) else { continue }
            var s = w.text
            // The tick itself, read as a letter.
            if lines[n].text.isEmpty, let first = s.split(separator: " ").first, first.count == 1, s.count > 2, "vVxX/\\✓√☑☐□".contains(first) { s = String(s.dropFirst(2)) }
            if lines[n].text.isEmpty { s = String(s.drop { !$0.isLetter && !$0.isNumber && !"(\"\u{201C}+".contains($0) }) }          // its tail, read as a point
            lines[n].text += (lines[n].text.isEmpty ? "" : " ") + s; lines[n].written = true
        }
        return .tasks(lines)
    }

    /// The printed page as it was, to look at and to cover.
    static func art(_ t: NotebookTemplate, number: Int, ref: NotebookRef?, book: PrintedNotebook?) -> TemplateArt {
        let end = ref?.icons.isEmpty == false ? ownY - 23 : part.height - 74
        var fill = NotebookFill(language: book?.language ?? "es")
        fill.rows = (t == .habits ? book?.habits : book?.tasks[number]?.map(\.text)) ?? []; fill.month = book?.month ?? ""; fill.extras = book?.extras ?? NotebookExtras()
        return TemplateArt(t, in: templateArea(to: end), f: words(ref?.size ?? .a4, big: fill.extras.big), seed: seed(ref, number), fill: fill)
    }

    /// Where a To do line stands on the page, as a part of its width and height: to show him the handwriting beside what was read.
    public static func toDoStrip(_ row: Int, number: Int, ref: NotebookRef, book: PrintedNotebook) -> CGRect? {
        guard let t = book.parts[number], t.isToDo else { return nil }
        let rows = art(t, number: number, ref: ref, book: book).toDoRows()
        guard rows.indices.contains(row) else { return nil }
        let r = rows[row], all = CGRect(x: r.box.minX - 3, y: r.y - r.high - 1, width: r.x2 - r.box.minX + 6, height: r.high + 5)
        return CGRect(x: max(0, all.minX) / part.width, y: all.minY / part.height, width: all.width / part.width, height: all.height / part.height)
    }

    /// How many lines a To do page has.
    public static func toDoHolds(_ t: NotebookTemplate, _ size: NotebookSize, icons: Int, big: Bool = false) -> Int {
        TemplateArt(t, in: templateArea(to: icons == 0 ? part.height - 74 : ownY - 23), f: words(size, big: big)).toDoRows().count
    }

    /// The paper's own brightness: most of a page is empty.
    static func paperLight(_ g: Grey) -> CGFloat {
        var all: [CGFloat] = []
        for y in stride(from: 0, to: g.h, by: max(1, g.h / 90)) { for x in stride(from: 0, to: g.w, by: max(1, g.w / 70)) { all.append(g.at(x, y)) } }
        return all.sorted()[all.count * 6 / 10]
    }

    /// How far the print lies from where it should be, in the part's points: a value for each quarter of the page, blended in between.
    struct Shift {
        private var d: [CGPoint] = Array(repeating: .zero, count: 4)       // top left, top right, bottom left, bottom right
        private let area: CGRect

        init(_ art: TemplateArt, _ g: Grey, _ k: CGFloat) {
            area = art.area
            // Points along every printed stroke, with the direction to look beside it.
            var points: [(p: CGPoint, n: CGPoint)] = []
            func along(_ a: CGPoint, _ b: CGPoint) {
                let long = hypot(b.x - a.x, b.y - a.y), steps = max(1, Int(long / 1.5)), n = CGPoint(x: -(b.y - a.y) / max(long, 0.1), y: (b.x - a.x) / max(long, 0.1))
                for i in 0...steps { let s = CGFloat(i) / CGFloat(steps); points.append((CGPoint(x: a.x + (b.x - a.x) * s, y: a.y + (b.y - a.y) * s), n)) }
            }
            for op in art.ops {
                switch op {
                case .line(let a, let b, _): along(a, b)
                case .box(let r):
                    let c = [CGPoint(x: r.minX, y: r.minY), CGPoint(x: r.maxX, y: r.minY), CGPoint(x: r.maxX, y: r.maxY), CGPoint(x: r.minX, y: r.maxY)]
                    // Four times: they are short, and only they say left from right.
                    for _ in 0..<4 { for i in 0..<4 { along(c[i], c[(i + 1) % 4]) } }
                case .ring(let r): for i in 0..<20 { let a = CGFloat(i) / 20 * 2 * .pi; points.append((CGPoint(x: r.midX + cos(a) * r.width / 2, y: r.midY + sin(a) * r.height / 2), CGPoint(x: cos(a), y: sin(a)))) }
                default: break
                }
            }
            let paper = Notebook.paperLight(g)
            // A thin grey line counts; a pen's dark one counts no more than that.
            func dark(_ p: CGPoint) -> CGFloat { min(0.3, max(0, 1 - g.at(CGPoint(x: p.x * k, y: p.y * k)) / paper)) }
            for q in 0..<4 {
                let here = points.filter { (q % 2 == 0) == ($0.p.x < area.midX) && (q < 2) == ($0.p.y < area.midY) }
                guard here.count > 30 else { continue }
                func score(_ dx: CGFloat, _ dy: CGFloat) -> CGFloat {
                    var s: CGFloat = 0
                    for (p, n) in here {
                        let c = CGPoint(x: p.x + dx, y: p.y + dy)
                        s += dark(c) - (dark(CGPoint(x: c.x + n.x * 1.6, y: c.y + n.y * 1.6)) + dark(CGPoint(x: c.x - n.x * 1.6, y: c.y - n.y * 1.6))) / 2
                    }
                    return s / CGFloat(here.count) - 0.0012 * hypot(dx, dy)
                }
                var best = (s: score(0, 0) + 0.002, x: CGFloat(0), y: CGFloat(0))
                for i in -8...8 { for j in -8...8 { let x = CGFloat(i) * 0.6, y = CGFloat(j) * 0.6, s = score(x, y); if s > best.s { best = (s, x, y) } } }
                let near = best
                for i in -2...2 { for j in -2...2 { let x = near.x + CGFloat(i) * 0.2, y = near.y + CGFloat(j) * 0.2, s = score(x, y); if s > best.s { best = (s, x, y) } } }
                d[q] = CGPoint(x: best.x, y: best.y)
            }
        }

        func at(_ p: CGPoint) -> CGPoint {
            // Each quarter's value holds at its middle.
            let u = min(1, max(0, (p.x - area.minX) / area.width * 2 - 0.5)), v = min(1, max(0, (p.y - area.minY) / area.height * 2 - 0.5))
            func mix(_ a: CGFloat, _ b: CGFloat, _ c: CGFloat, _ e: CGFloat) -> CGFloat { (a * (1 - u) + b * u) * (1 - v) + (c * (1 - u) + e * u) * v }
            return CGPoint(x: mix(d[0].x, d[1].x, d[2].x, d[3].x), y: mix(d[0].y, d[1].y, d[2].y, d[3].y))
        }
    }

    /// Handwriting in one row: what it says and where, in the part's points.
    struct HandLine { var text: String; var box: CGRect }
}

extension TemplateArt {
    /// Where one column ends and the next begins: writing on both sides is never one line.
    func edges() -> [(x: CGFloat, y1: CGFloat, y2: CGFloat)] {
        var out: [(x: CGFloat, y1: CGFloat, y2: CGFloat)] = []
        for op in ops { if case .line(let a, let b, _) = op, abs(a.x - b.x) < 0.5, abs(a.y - b.y) > 12 { out.append((a.x, min(a.y, b.y), max(a.y, b.y))) } }
        for r in toDoRows() where r.box.minX > area.minX + area.width * 0.25 { out.append((r.box.minX, r.y - max(r.high, 12), r.y + 4)) }
        return out
    }
    /// A To do page's lines, from top to bottom, the left column first.
    func toDoRows() -> [(box: CGRect, x1: CGFloat, x2: CGFloat, y: CGFloat, high: CGFloat)] {
        var out: [(box: CGRect, x1: CGFloat, x2: CGFloat, y: CGFloat, high: CGFloat)] = [], box: CGRect?
        for op in ops {
            if case .box(let r) = op { box = r }
            else if case .line(let a, let b, _) = op, let r = box { out.append((r, a.x, b.x, a.y, 0)); box = nil }
        }
        for n in out.indices { let before = n > 0 && out[n - 1].y < out[n].y ? out[n - 1].y : area.minY; out[n].high = out[n].y - before }
        return out
    }
    /// A Habits page's rings: which habit, which day.
    func rings() -> [(habit: Int, day: Int, ring: CGRect)] {
        var out: [(habit: Int, day: Int, ring: CGRect)] = [], habit = -1, day = 0
        for op in ops {
            if case .line = op { habit += 1; day = 0 } else if case .ring(let r) = op { day += 1; out.append((habit, day, r)) }
        }
        return out
    }
    /// The lines the habits' names stand on.
    func nameLines() -> [(x1: CGFloat, y: CGFloat)] { ops.compactMap { if case .line(let a, _, _) = $0 { return (a.x, a.y) }; return nil } }
}
#endif
