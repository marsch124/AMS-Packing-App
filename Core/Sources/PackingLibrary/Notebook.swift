#if canImport(Vision) && canImport(CoreText)
import Foundation
import CoreGraphics
import CoreText
import CoreImage
import Vision

// The pouch's paper notebook (0.136): one A4 sheet, lying, in 8 numbered parts, faint grey —
// and the way back in: the four small icons at the foot of a part, one circled with a pen, read
// again from a scan. Drawing and reading are one file because they share every measure.

/// Where a scanned page can go.
public enum NotebookDoor: String, CaseIterable, Sendable, Identifiable {
    case handOver, seedboard, paragon, mail
    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .handOver: return "Hand Over"
        case .seedboard: return "Seedboard"
        case .paragon: return "PARAGON"
        case .mail: return "Mail"
        }
    }

    /// Its drawing on the 24-point grid, y down.
    public var mark: CGPath {
        let p = CGMutablePath()
        func line(_ pts: [(Double, Double)], close: Bool = false) {
            p.addLines(between: pts.map { CGPoint(x: $0.0, y: $0.1) }); if close { p.closeSubpath() }
        }
        switch self {
        case .handOver:                                     // an arrow down into a tray
            line([(12, 4), (12, 14.5)]); line([(8, 10.5), (12, 14.5), (16, 10.5)]); line([(4.5, 14.5), (4.5, 19.5), (19.5, 19.5), (19.5, 14.5)])
        case .seedboard:                                    // a sprout
            line([(12, 20), (12, 11)]); line([(7, 20), (17, 20)])
            p.move(to: CGPoint(x: 12, y: 12)); p.addCurve(to: CGPoint(x: 4.5, y: 5.5), control1: CGPoint(x: 7.5, y: 12), control2: CGPoint(x: 4.5, y: 9.5))
            p.addCurve(to: CGPoint(x: 12, y: 12), control1: CGPoint(x: 8.5, y: 5.5), control2: CGPoint(x: 12, y: 8))
            p.move(to: CGPoint(x: 12, y: 14)); p.addCurve(to: CGPoint(x: 19.5, y: 8), control1: CGPoint(x: 16.5, y: 14), control2: CGPoint(x: 19.5, y: 11.5))
            p.addCurve(to: CGPoint(x: 12, y: 14), control1: CGPoint(x: 15, y: 8), control2: CGPoint(x: 12, y: 10.5))
        case .paragon:                                      // a cut stone
            line([(7.5, 5), (16.5, 5), (20.5, 10), (12, 20), (3.5, 10)], close: true); line([(3.5, 10), (20.5, 10)])
        case .mail:                                         // an envelope
            line([(4, 6), (20, 6), (20, 18), (4, 18)], close: true); line([(4.5, 6.8), (12, 13), (19.5, 6.8)])
        }
        return p
    }
}

public enum NotebookFold: String, CaseIterable, Sendable {
    /// Folded, one cut in the middle: a little book of 8 pages.
    case booklet
    /// Folded only: 8 parts, all the same way up.
    case plain
}

/// One notebook to print: how it folds, what is on it, and the number it carries.
public struct NotebookSheet: @unchecked Sendable {
    /// His own icon with its drawing on the 24-point grid (the app draws its icons, not this package).
    public struct Icon {
        public var id: String, name: String, mark: CGPath
        public init(id: String, name: String, mark: CGPath) { self.id = id; self.name = name; self.mark = mark }
    }
    public var fold: NotebookFold
    /// nil = as printed until 0.138: A4, dots, no number.
    public var ref: NotebookRef?
    public var icons: [Icon] = []
    /// A pouch's things to tick, on part 8.
    public var list: (title: String, names: [String])?
    /// Seven small days, on part 1.
    public var week: NotebookWeek?
    /// What else a part is printed as. A week on part 1 and a list on part 8 come before it.
    public var parts: [Int: NotebookTemplate] = [:]
    /// What the app fills in: the words, the emergency page, the front page (0.143).
    public var fill = NotebookFill()
    /// What is still open, on the To do pages; the names on its Habits page, and its month (0.144).
    public var tasks: [Int: [String]] = [:]
    public var habits: [String] = []
    public var month = ""
    /// A part's own filling.
    func fill(_ page: Int) -> NotebookFill {
        var f = fill
        if parts[page] == .habits { f.rows = habits; f.month = month } else { f.rows = tasks[page] ?? [] }
        return f
    }
    public init(fold: NotebookFold, ref: NotebookRef? = nil, icons: [Icon] = [], list: (title: String, names: [String])? = nil, week: NotebookWeek? = nil,
                parts: [Int: NotebookTemplate] = [:], fill: NotebookFill = NotebookFill()) {
        self.fill = fill
        self.fold = fold; self.ref = ref; self.list = list; self.week = week
        self.parts = parts.filter { !($0.key == 1 && week != nil) && !($0.key == 8 && list != nil) }
        self.ref?.week = week != nil; self.ref?.list = list != nil
        // Only what its code says is on it.
        self.icons = (ref?.icons ?? []).compactMap { id in icons.first { $0.id == id } }
    }
    var size: NotebookSize { ref?.size ?? .a4 }
}

public enum Notebook {
    public static let sheet = CGSize(width: 841.89, height: 595.28)          // A4 lying
    /// A part's own measures. A smaller notebook is the same part made smaller; only its words shrink less.
    public static let part = CGSize(width: sheet.width / 4, height: sheet.height / 2)
    static let margin: CGFloat = 16
    // The foot of a part, measured from its middle and its bottom edge.
    static let code: CGFloat = 28
    static let footY: CGFloat = part.height - 46
    static let doorX: [NotebookDoor: CGFloat] = [.handOver: -76, .seedboard: -39, .paragon: 39, .mail: 76]
    /// His own icons, a row of their own above the four: where each stands, its name to the right of it.
    static let ownX: [CGFloat] = [-76, 18]
    static let ownY: CGFloat = footY - 42
    static let modules = 21
    static let codeStart = "AMSPACKING-P"

    /// A page's place on the sheet: column, row from the top, and whether it stands on its head.
    static func place(_ page: Int, _ fold: NotebookFold) -> (col: Int, row: Int, turned: Bool) {
        guard fold == .booklet else { return ((page - 1) % 4, (page - 1) / 4, false) }
        // Round the sheet: 8 1 2 3 along the bottom, 4 5 6 7 back along the top.
        switch page {
        case 8: return (0, 1, false)
        case 1...3: return (page, 1, false)
        default: return (7 - page, 0, true)
        }
    }

    // MARK: Paper

    static func scale(_ size: NotebookSize) -> CGFloat { size == .a4 ? 1 : size == .a5 ? 0.5.squareRoot() : 0.5 }
    /// How many of them one A4 holds.
    public static func onA4(_ size: NotebookSize) -> Int { size == .a4 ? 1 : size == .a5 ? 2 : 4 }

    /// The paper, and where on it each notebook's top left corner is. `cutA4`: an A4 to cut into 2 or 4;
    /// else paper of the notebook's own size.
    public static func paper(_ size: NotebookSize, cutA4: Bool) -> (size: CGSize, places: [CGPoint]) {
        let k = scale(size), own = CGSize(width: sheet.width * k, height: sheet.height * k)
        guard cutA4, size != .a4 else { return (own, [.zero]) }
        if size == .a5 { return (CGSize(width: own.width, height: own.height * 2), [.zero, CGPoint(x: 0, y: own.height)]) }
        return (sheet, [.zero, CGPoint(x: own.width, y: 0), CGPoint(x: 0, y: own.height), CGPoint(x: own.width, y: own.height)])
    }

    // MARK: Drawing

    /// The paper as a PDF, ready to print. `sheets`: as many as `paper` has places, all of one size.
    public static func pdf(_ sheets: [NotebookSheet], cutA4: Bool = false) -> Data {
        let data = NSMutableData()
        var box = CGRect(origin: .zero, size: paper(sheets.first?.size ?? .a4, cutA4: cutA4).size)
        guard let consumer = CGDataConsumer(data: data), let ctx = CGContext(consumer: consumer, mediaBox: &box, nil) else { return Data() }
        ctx.beginPDFPage(nil)
        draw(sheets, cutA4: cutA4, in: ctx)
        ctx.endPDFPage()
        ctx.closePDF()
        return data as Data
    }

    /// Draws the whole paper into a context of its size, y up.
    public static func draw(_ sheets: [NotebookSheet], cutA4: Bool, in ctx: CGContext) {
        guard let size = sheets.first?.size else { return }
        let page = paper(size, cutA4: cutA4), k = scale(size)
        for (s, at) in zip(sheets, page.places) {
            ctx.saveGState()
            ctx.translateBy(x: at.x, y: page.size.height - at.y - sheet.height * k); ctx.scaleBy(x: k, y: k)
            draw(s, in: ctx)
            ctx.restoreGState()
        }
        guard page.places.count > 1 else { return }
        // Where to cut the notebooks apart.
        ctx.setStrokeColor(gray: 0.55, alpha: 1); ctx.setLineWidth(0.5)
        stroke(ctx, 0, page.size.height / 2, page.size.width, page.size.height / 2)
        if page.places.count > 2 { stroke(ctx, page.size.width / 2, 0, page.size.width / 2, page.size.height) }
    }

    /// The sheet as it was until 0.138: A4, dots, no number.
    public static func draw(_ fold: NotebookFold, in ctx: CGContext) { draw(NotebookSheet(fold: fold), in: ctx) }

    /// One notebook, in the measures of `sheet`, y up.
    static func draw(_ s: NotebookSheet, in ctx: CGContext) {
        ctx.saveGState()
        ctx.translateBy(x: 0, y: sheet.height); ctx.scaleBy(x: 1, y: -1)          // y down from here
        let w = part.width, h = part.height
        ctx.setStrokeColor(gray: 0.82, alpha: 1); ctx.setLineWidth(0.5)
        ctx.setLineDash(phase: 0, lengths: [2, 4])
        for c in 1..<4 { stroke(ctx, CGFloat(c) * w, 0, CGFloat(c) * w, sheet.height) }
        if s.fold == .booklet {
            stroke(ctx, 0, h, w, h); stroke(ctx, 3 * w, h, 4 * w, h)
            ctx.setLineDash(phase: 0, lengths: []); ctx.setStrokeColor(gray: 0.55, alpha: 1)       // the one cut
            stroke(ctx, w, h, 3 * w, h)
        } else { stroke(ctx, 0, h, sheet.width, h) }
        ctx.setLineDash(phase: 0, lengths: [])
        for page in 1...8 {
            let at = place(page, s.fold)
            ctx.saveGState()
            ctx.translateBy(x: CGFloat(at.col) * w, y: CGFloat(at.row) * h)
            if at.turned { ctx.translateBy(x: w, y: h); ctx.rotate(by: .pi) }
            drawPart(page, s, ctx)
            ctx.restoreGState()
        }
        ctx.restoreGState()
    }

    private static func stroke(_ ctx: CGContext, _ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat) {
        ctx.move(to: CGPoint(x: x1, y: y1)); ctx.addLine(to: CGPoint(x: x2, y: y2)); ctx.strokePath()
    }

    /// Words shrink less than the paper, or an A6 could not be read.
    static func words(_ size: NotebookSize) -> CGFloat { size == .a4 ? 1 : size == .a5 ? 1.15 : 1.3 }
    /// … and in the templates with "Bigger writing" on (0.148): words and rows about a third larger on A4, a little less more on small paper, where they are larger already.
    static func words(_ size: NotebookSize, big: Bool) -> CGFloat { !big ? words(size) : size == .a4 ? 1.35 : size == .a5 ? 1.45 : 1.55 }
    /// Where the part to write on begins and ends.
    static let top: CGFloat = 56
    private static func bottom(_ s: NotebookSheet) -> CGFloat { s.icons.isEmpty ? part.height - 74 : ownY - 23 }

    private static func drawPart(_ page: Int, _ s: NotebookSheet, _ ctx: CGContext) {
        let w = part.width, right = w - margin, f = words(s.size)
        // One line at the top: the number, the heading, the date. A list or a week has its name there.
        let template = s.parts[page]
        if template == .cover { drawCover(s, f, ctx); drawFoot(page, s, f, ctx); return }
        let named = (template == .emergency ? s.fill.card?.title : template == .habits && !s.month.isEmpty ? "Habits, \(NotebookMonth.title(s.month))" : template.flatMap(s.fill.extras.heading)) ?? template?.title ?? (page == 8 ? s.list?.title : page == 1 ? s.week.map { "Week \($0.number)" } : nil)
        ctx.setStrokeColor(gray: 0.68, alpha: 1); ctx.setLineWidth(0.6)
        text("\(page)", x: margin, y: 37, size: 11 * f, align: 0, ctx)
        let start = margin + 12 * f, dateLine = right - 39, dateWord = dateLine - 15 * f
        if let named {
            text(named, x: start, y: 37, size: 8 * f, align: 0, fit: (page == 1 && template == nil ? right : dateWord - 4) - start, ctx)
        } else {
            text("Heading", x: start, y: 37, size: 6 * f, align: 0, ctx)
            stroke(ctx, start + 25 * f, 38, dateWord - 4, 38)
        }
        if page != 1 || s.week == nil {
            text("Date", x: dateWord, y: 37, size: 6 * f, align: 0, ctx)
            stroke(ctx, dateLine, 38, right, 38)
        }
        if let r = s.ref { text("Notebook \(r.number) \u{00B7} \(day(r.start))", x: margin, y: 48, size: 5 * f, align: 0, ctx) }
        let end = bottom(s)
        if let template {
            let fill = s.fill(page), area = templateArea(to: end)
            ctx.saveGState()
            ctx.clip(to: CGRect(x: 0, y: 0, width: w, height: part.height))          // a half ends at the fold
            if case .own(let id) = template, fill.extras.own[id]?.photo.isEmpty == false { drawPhoto(fill.photos[id], area, ctx) }
            else { drawArt(TemplateArt(template, in: area, f: words(s.size, big: fill.extras.big), seed: seed(s.ref, page), fill: fill), ink: template == .emergency ? 0.1 : template == .words || template.isToDo || fill.extras.fills(template) ? 0.3 : nil, ctx) }
            ctx.restoreGState()
        }
        else if page == 1, let week = s.week { drawWeek(week, to: end, f, ctx) }
        else {
            var from = top
            if page == 8, let list = s.list { from = drawList(list.names, to: end, f, ctx) }
            drawPattern(s.ref?.pattern ?? .dots, from: from, to: end, step: 14.17 / scale(s.size), ctx)
        }
        drawFoot(page, s, f, ctx)
    }

    /// A page made from his photo: whole, as large as it goes, in the middle. Not here yet (iCloud) or gone: an empty frame.
    private static func drawPhoto(_ photo: CGImage?, _ area: CGRect, _ ctx: CGContext) {
        guard let photo, photo.width > 0, photo.height > 0 else { ctx.setStrokeColor(gray: 0.7, alpha: 1); ctx.setLineWidth(0.6); ctx.stroke(area); return }
        let k = min(area.width / CGFloat(photo.width), area.height / CGFloat(photo.height)), size = CGSize(width: CGFloat(photo.width) * k, height: CGFloat(photo.height) * k)
        ctx.saveGState()
        ctx.translateBy(x: area.midX - size.width / 2, y: area.midY + size.height / 2); ctx.scaleBy(x: 1, y: -1)
        ctx.interpolationQuality = .high
        ctx.draw(photo, in: CGRect(origin: .zero, size: size))
        ctx.restoreGState()
    }

    static func templateArea(to end: CGFloat) -> CGRect { CGRect(x: margin, y: top - 2, width: part.width - 2 * margin, height: end - top + 2) }
    static func seed(_ ref: NotebookRef?, _ page: Int) -> Int { (ref?.number ?? 1) * 8 + page }

    /// The front page: his photo as large as it goes, filled to its frame, and his title under it. No number, no date line.
    private static func drawCover(_ s: NotebookSheet, _ f: CGFloat, _ ctx: CGContext) {
        let title = s.fill.coverTitle.trimmingCharacters(in: .whitespacesAndNewlines), wide = part.width - 2 * margin
        let end = bottom(s), room = title.isEmpty ? 0 : 24 * f
        let frame = CGRect(x: margin, y: 22, width: wide, height: end - 22 - room)
        if let photo = s.fill.coverPhoto, photo.width > 0, photo.height > 0 {
            let k = max(frame.width / CGFloat(photo.width), frame.height / CGFloat(photo.height)), size = CGSize(width: CGFloat(photo.width) * k, height: CGFloat(photo.height) * k)
            ctx.saveGState()
            ctx.clip(to: frame)
            ctx.translateBy(x: frame.midX - size.width / 2, y: frame.midY + size.height / 2); ctx.scaleBy(x: 1, y: -1)
            ctx.interpolationQuality = .high
            ctx.draw(photo, in: CGRect(origin: .zero, size: size))
            ctx.restoreGState()
        } else { ctx.setStrokeColor(gray: 0.7, alpha: 1); ctx.setLineWidth(0.6); ctx.stroke(frame) }
        if !title.isEmpty { text(title, x: part.width / 2, y: end - 7 * f, size: 15 * f, align: 0.5, fit: wide, ink: 0.2, ctx) }
    }

    private static func drawArt(_ art: TemplateArt, bold: Bool = false, ink: CGFloat? = nil, _ ctx: CGContext) {
        for op in art.ops {
            ctx.setStrokeColor(gray: bold ? 0.45 : 0.74, alpha: 1); ctx.setLineWidth(bold ? 0.9 : 0.5)
            switch op {
            case .line(let a, let b, let strong):
                if strong { ctx.setStrokeColor(gray: bold ? 0.3 : 0.55, alpha: 1); ctx.setLineWidth(bold ? 1.2 : 0.7) }
                stroke(ctx, a.x, a.y, b.x, b.y)
            case .box(let r): ctx.stroke(r)
            case .ring(let r): ctx.strokeEllipse(in: r)
            case .dot(let p):
                let r: CGFloat = bold ? 1.2 : 0.7
                ctx.setFillColor(gray: bold ? 0.4 : 0.55, alpha: 1); ctx.fillEllipse(in: CGRect(x: p.x - r, y: p.y - r, width: 2 * r, height: 2 * r))
            case .word(let s, let x, let y, let size, let align, let fit): text(s, x: x, y: y, size: size, align: align, fit: fit, ink: bold ? 0.3 : ink ?? 0.55, ctx)
            }
        }
    }

    /// A template's measures for a small picture of it.
    public static let pictureSize = templateArea(to: part.height - 74).insetBy(dx: -6, dy: -6).size
    /// A template (nil = free to write on) as a small picture, y up, in the measures of `pictureSize`. Darker than on paper, or nothing could be seen.
    public static func drawPicture(_ t: NotebookTemplate?, pattern: NotebookPattern, fill: NotebookFill = NotebookFill(), in ctx: CGContext) {
        let area = templateArea(to: part.height - 74)
        var fill = fill
        if fill.card == nil { fill.card = EmergencyAbroad.card("ES", info: EmergencyInfo()) }          // a sample, in the list of templates only
        ctx.saveGState()
        ctx.translateBy(x: 6 - area.minX, y: pictureSize.height + area.minY - 6); ctx.scaleBy(x: 1, y: -1)
        if case .own(let id)? = t, fill.extras.own[id]?.photo.isEmpty == false { drawPhoto(fill.photos[id], area, ctx) }
        else if let t { drawArt(TemplateArt(t, in: area, f: words(.a4, big: fill.extras.big), fill: fill), bold: true, ctx) } else { drawPattern(pattern, from: area.minY, to: area.maxY, step: 14.17, ctx) }
        ctx.restoreGState()
    }

    /// One part of a sheet alone, upright, y up, in the measures of `part`.
    public static func drawPage(_ page: Int, _ s: NotebookSheet, in ctx: CGContext) {
        ctx.saveGState()
        ctx.translateBy(x: 0, y: part.height); ctx.scaleBy(x: 1, y: -1)
        drawPart(page, s, ctx)
        ctx.restoreGState()
    }

    /// Dots and squares every 5 mm on every size of paper, lines every 6 mm (5 on A6).
    private static func drawPattern(_ p: NotebookPattern, from: CGFloat, to end: CGFloat, step: CGFloat, _ ctx: CGContext) {
        let w = part.width, cols = Int((w - 2 * margin) / step), left = (w - CGFloat(cols) * step) / 2, wide = CGFloat(cols) * step
        let k = 14.17 / step                                       // a dot and a line as fine on small paper
        ctx.setFillColor(gray: 0.7, alpha: 1); ctx.setStrokeColor(gray: 0.82, alpha: 1); ctx.setLineWidth(0.5 / k)
        var ys: [CGFloat] = []
        let gap = p == .lines && step < 28 ? step * 1.2 : step
        var y = p == .lines ? from + gap : from
        while y <= end { ys.append(y); y += gap }
        switch p {
        case .dots:
            let r = 0.45 / k
            for y in ys { for c in 0...cols { ctx.fillEllipse(in: CGRect(x: left + CGFloat(c) * step - r, y: y - r, width: 2 * r, height: 2 * r)) } }
        case .lines: for y in ys { stroke(ctx, left, y, left + wide, y) }
        case .squares:
            guard let last = ys.last, ys.count > 1 else { return }
            for y in ys { stroke(ctx, left, y, left + wide, y) }
            for c in 0...cols { stroke(ctx, left + CGFloat(c) * step, from, left + CGFloat(c) * step, last) }
        }
    }

    private static func drawWeek(_ week: NotebookWeek, to end: CGFloat, _ f: CGFloat, _ ctx: CGContext) {
        let h = (end - top + 4) / 7
        ctx.setStrokeColor(gray: 0.75, alpha: 1); ctx.setLineWidth(0.6)
        for (n, d) in week.days.enumerated() {
            let y = top - 4 + CGFloat(n) * h
            text(d, x: margin, y: y + 7 * f, size: 6 * f, align: 0, ctx)
            stroke(ctx, margin, y + h, part.width - margin, y + h)
        }
        for e in weekWords(week.events, to: end, f) { text(e.says, x: e.x, y: e.y, size: e.size, align: 0, fit: e.fit, ink: 0.35, ctx) }
    }

    private static func shown(_ day: [String], _ room: Int) -> [String] { day.count > room ? Array(day.prefix(room - 1)) + ["\(day.count - room + 1) more"] : day }

    /// The calendar's lines as they stand on the paper: only these are kept with the notebook.
    public static func printedEvents(_ s: NotebookSheet) -> [[String]] {
        guard let week = s.week, s.parts[1] == nil else { return [] }
        let f = words(s.size), room = max(1, Int(((bottom(s) - top + 4) / 7 - 1) / (6.8 * f)))
        return week.events.prefix(7).map { shown($0, room) }
    }

    /// His calendar on the week's page: beside the day, a line for each, as many as the day has room for; the last says how many more.
    private static func weekWords(_ events: [[String]], to end: CGFloat, _ f: CGFloat) -> [(says: String, x: CGFloat, y: CGFloat, size: CGFloat, fit: CGFloat)] {
        let h = (end - top + 4) / 7, high = 6.8 * f, room = max(1, Int((h - 1) / high)), x = margin + 38 * f
        return events.prefix(7).enumerated().flatMap { n, day -> [(says: String, x: CGFloat, y: CGFloat, size: CGFloat, fit: CGFloat)] in
            return shown(day, room).enumerated().map { k, s in (s, x, top - 4 + CGFloat(n) * h + 7 * f + CGFloat(k) * high, 5.8 * f, part.width - margin - x) }
        }
    }

    // A list's rows: how high, and how many fit in two columns.
    private static func listRow(_ f: CGFloat) -> CGFloat { 11.5 * f }
    /// How many of a pouch's things fit on part 8. The app says so when some do not.
    public static func listHolds(_ size: NotebookSize, icons: Int) -> Int {
        let end = icons == 0 ? part.height - 74 : ownY - 23
        return Int((end - top + 4) / listRow(words(size))) * 2
    }

    /// Returns where the free part below begins.
    private static func drawList(_ names: [String], to end: CGFloat, _ f: CGFloat, _ ctx: CGContext) -> CGFloat {
        let row = listRow(f), rows = Int((end - top + 4) / row), two = names.count > rows
        let shown = names.count > rows * 2 ? Array(names.prefix(rows * 2 - 1)) + ["and \(names.count - rows * 2 + 1) more"] : names
        let each = two ? (shown.count + 1) / 2 : shown.count, width = (part.width - 2 * margin) / (two ? 2 : 1), box = 5.5 * f
        ctx.setStrokeColor(gray: 0.6, alpha: 1); ctx.setLineWidth(0.6)
        for (n, name) in shown.enumerated() {
            let x = margin + CGFloat(n / each) * width, y = top - 4 + CGFloat(n % each) * row
            let more = names.count > rows * 2 && n == shown.count - 1
            if !more { ctx.stroke(CGRect(x: x, y: y + 2.5 * f, width: box, height: box)) }
            text(name, x: x + box + 4 * f, y: y + 7.5 * f, size: 6.5 * f, align: 0, fit: width - box - 8 * f, ctx)
        }
        return top + CGFloat(each) * row + 6
    }

    private static func drawFoot(_ page: Int, _ s: NotebookSheet, _ f: CGFloat, _ ctx: CGContext) {
        let w = part.width
        // The small square code between the four icons.
        if let m = matrix(s.ref?.code(page: page) ?? "\(codeStart)\(page)") {
            let k = code / CGFloat(modules), x0 = w / 2 - code / 2, y0 = footY - code / 2
            ctx.setFillColor(gray: 0.3, alpha: 1); ctx.setShouldAntialias(false)
            for r in 0..<modules { for c in 0..<modules where m[r][c] {
                ctx.addRect(CGRect(x: x0 + CGFloat(c) * k, y: y0 + CGFloat(r) * k, width: k, height: k))
            } }
            ctx.fillPath(); ctx.setShouldAntialias(true)
        }
        ctx.setStrokeColor(gray: 0.5, alpha: 1)
        func mark(_ path: CGPath, _ x: CGFloat, _ y: CGFloat) {
            let s: CGFloat = 17.0 / 24
            ctx.saveGState()
            ctx.translateBy(x: x - 12 * s, y: y - 12 * s); ctx.scaleBy(x: s, y: s)
            ctx.setLineWidth(1.5); ctx.setLineCap(.round); ctx.setLineJoin(.round)
            ctx.addPath(path); ctx.strokePath()
            ctx.restoreGState()
        }
        for door in NotebookDoor.allCases {
            mark(door.mark, w / 2 + doorX[door]!, footY)
            text(door.title, x: w / 2 + doorX[door]!, y: footY + 27, size: 5.5 * min(f, 1.08), align: 0.5, ctx)
        }
        for (n, own) in s.icons.enumerated() {
            mark(own.mark, w / 2 + ownX[n], ownY)
            text(own.name, x: w / 2 + ownX[n] + 23, y: ownY + 2 * f, size: 5.5 * f, align: 0, fit: 46, ctx)
        }
    }

    /// "28 Dec 2026"
    public static func day(_ ymd: String) -> String {
        let p = ymd.split(separator: "-").compactMap { Int($0) }
        guard p.count == 3, (1...12).contains(p[1]) else { return ymd }
        return "\(p[2]) \(["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"][p[1] - 1]) \(p[0])"
    }

    /// `align`: 0 = starts at x, 0.5 = middle, 1 = ends there. `y` is the baseline.
    /// `fit`: no wider than this — smaller first, down to 70 %, then cut with "…".
    private static func text(_ s: String, x: CGFloat, y: CGFloat, size: CGFloat, align: CGFloat, fit: CGFloat? = nil,
                             font name: String = "Helvetica", ink: CGFloat = 0.55, _ ctx: CGContext) {
        if let fit, fit > 0 {
            let wide = measure(s, size)
            if wide > fit {
                let small = max(size * 0.7, size * fit / wide)
                var short = s
                while short.count > 1, measure(short == s ? s : short + "\u{2026}", small) > fit * 1.001 { short.removeLast() }
                return text(short == s ? s : short + "\u{2026}", x: x, y: y, size: small, align: align, font: name, ink: ink, ctx)
            }
        }
        let font = CTFontCreateWithName(name as CFString, size, nil)
        let attrs = [kCTFontAttributeName: font, kCTForegroundColorAttributeName: CGColor(gray: ink, alpha: 1)] as CFDictionary
        guard let a = CFAttributedStringCreate(nil, s as CFString, attrs) else { return }
        let line = CTLineCreateWithAttributedString(a)
        let width = CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil))
        ctx.saveGState()
        ctx.translateBy(x: x - width * align, y: y); ctx.scaleBy(x: 1, y: -1)
        ctx.textMatrix = .identity; ctx.textPosition = .zero
        CTLineDraw(line, ctx)
        ctx.restoreGState()
    }

    static func measure(_ s: String, _ size: CGFloat) -> CGFloat {
        let attrs = [kCTFontAttributeName: CTFontCreateWithName("Helvetica" as CFString, size, nil)] as CFDictionary
        guard let a = CFAttributedStringCreate(nil, s as CFString, attrs) else { return 0 }
        return CGFloat(CTLineGetTypographicBounds(CTLineCreateWithAttributedString(a), nil, nil, nil))
    }

    private final class Matrix: NSObject { let m: [[Bool]]; init(_ m: [[Bool]]) { self.m = m } }
    /// The page is drawn again at each change; its codes are the same.
    private static let made: NSCache<NSString, Matrix> = { let c = NSCache<NSString, Matrix>(); c.countLimit = 200; return c }()
    private static let maker = CIContext(options: [.useSoftwareRenderer: true])

    /// The square code as dark and light modules (21 × 21), without its white edge.
    static func matrix(_ says: String) -> [[Bool]]? {
        if let have = made.object(forKey: says as NSString) { return have.m }
        let m = make(says)
        if let m { made.setObject(Matrix(m), forKey: says as NSString) }
        return m
    }

    private static func make(_ says: String) -> [[Bool]]? {
        guard let f = CIFilter(name: "CIQRCodeGenerator") else { return nil }
        f.setValue(Data(says.utf8), forKey: "inputMessage"); f.setValue("M", forKey: "inputCorrectionLevel")
        guard let out = f.outputImage, let cg = maker.createCGImage(out, from: out.extent),
              let g = Grey(cg), g.w == g.h, g.w >= modules, (g.w - modules) % 2 == 0 else { return nil }
        let e = (g.w - modules) / 2
        guard g.at(e, e) < 0.5, g.at(e + modules - 1, e) < 0.5 else { return nil }
        return (0..<modules).map { r in (0..<modules).map { c in g.at(e + c, e + r) < 0.5 } }
    }

    /// A sheet as if scanned, page 1 written on and circled for PARAGON, page 2 for his first own icon — for the app's own screen tests.
    /// `also`: a second line on page 1. A To do page gets a tick on its first line and a line of handwriting, a Habits page three days.
    public static func sampleScan(_ s: NotebookSheet = NotebookSheet(fold: .plain), also: String = "") -> CGImage? {
        let k: CGFloat = 3.6
        guard let ctx = CGContext(data: nil, width: Int(sheet.width * k), height: Int(sheet.height * k), bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
        ctx.setFillColor(gray: 1, alpha: 1); ctx.fill(CGRect(x: 0, y: 0, width: ctx.width, height: ctx.height))
        ctx.scaleBy(x: k, y: k)
        draw(s, in: ctx)
        ctx.translateBy(x: 0, y: sheet.height); ctx.scaleBy(x: 1, y: -1)
        ctx.setStrokeColor(red: 0.1, green: 0.2, blue: 0.6, alpha: 1); ctx.setLineWidth(1.3)
        func ring(_ page: Int, _ x: CGFloat, _ y: CGFloat) {
            let at = place(page, s.fold)
            var p = CGPoint(x: part.width / 2 + x, y: y)
            if at.turned { p = CGPoint(x: part.width - p.x, y: part.height - p.y) }
            ctx.strokeEllipse(in: CGRect(x: CGFloat(at.col) * part.width + p.x - 16, y: CGFloat(at.row) * part.height + p.y - 16, width: 32, height: 32))
        }
        ring(1, doorX[.paragon]!, footY)
        if !s.icons.isEmpty { ring(2, ownX[0], ownY) }
        let at = place(1, s.fold)
        text("Buy lamp oil", x: CGFloat(at.col) * part.width + 40, y: CGFloat(at.row) * part.height + 110, size: 17, align: 0, font: "Noteworthy-Light", ink: 0.2, ctx)
        if !also.isEmpty { text(also, x: CGFloat(at.col) * part.width + 24, y: CGFloat(at.row) * part.height + 160, size: 15, align: 0, font: "Noteworthy-Light", ink: 0.2, ctx) }
        for (n, t) in s.parts where t.isToDo || t == .habits {
            let at = place(n, s.fold), art = TemplateArt(t, in: templateArea(to: bottom(s)), f: words(s.size, big: s.fill.extras.big), seed: seed(s.ref, n), fill: s.fill(n))
            ctx.saveGState(); ctx.translateBy(x: CGFloat(at.col) * part.width, y: CGFloat(at.row) * part.height)
            if at.turned { ctx.translateBy(x: part.width, y: part.height); ctx.rotate(by: .pi) }
            func tick(_ r: CGRect) { ctx.addLines(between: [CGPoint(x: r.minX + 0.5, y: r.midY), CGPoint(x: r.midX, y: r.maxY), CGPoint(x: r.maxX + 3, y: r.minY - 3)]); ctx.strokePath() }
            if t == .habits { for r in art.rings() where r.habit == 0 && [2, 3, 5].contains(r.day) { tick(r.ring.insetBy(dx: 3, dy: 3)) } }
            else {
                let rows = art.toDoRows(), free = s.tasks[n]?.count ?? 0
                tick(rows[0].box)
                for (k, says) in ["Water the plants", "Call the plumber"].enumerated() where rows.indices.contains(free + k) { text(says, x: rows[free + k].x1 + 6, y: rows[free + k].y - 2, size: 12, align: 0, font: "Noteworthy-Light", ink: 0.2, ctx) }
            }
            ctx.restoreGState()
        }
        return ctx.makeImage()
    }

    // MARK: Reading a scan

    public struct Read: Sendable {
        public var page: Int
        public var circled: [NotebookDoor]
        /// The notebook it is from; nil on a sheet printed until 0.138.
        public var ref: NotebookRef?
        /// The ids of his own icons circled on it.
        public var own: [String]
        /// The part alone, upright.
        public var image: CGImage
        /// How many parts of this size the whole picture has room for.
        public var room: Double
    }

    /// Every part of the notebook in a scan — one part or the whole sheet, any way up — by its square
    /// code, with the icons circled on it. Slow: off the main thread.
    public static func read(_ scan: CGImage) -> [Read] { read(scan, onlyCloser: false) }
    /// `onlyCloser`: without the first look, for a test of the second one.
    static func read(_ scan: CGImage, onlyCloser: Bool) -> [Read] {
        guard let grey = Grey(scan) else { return [] }
        var out: [Read] = [], seen = Set<String>()
        func take(_ found: [(says: String, corners: [CGPoint])]) { for code in found {
            let new = NotebookRef.read(code.says)
            let old = code.says.hasPrefix(codeStart) ? Int(code.says.dropFirst(codeStart.count)) : nil
            guard let page = new?.page ?? old, (1...8).contains(page), !seen.contains("\(new?.ref.id ?? "") \(page)"),
                  let t = upright(code.corners, grey), let picture = crop(scan, t) else { continue }
            seen.insert("\(new?.ref.id ?? "") \(page)")
            let own = (new?.ref.icons ?? []).enumerated().filter { n, _ in circled(ownX[n], ownY, t, grey) }.map(\.element)
            out.append(Read(page: page, circled: NotebookDoor.allCases.filter { circled(doorX[$0]!, footY, t, grey) }, ref: new?.ref, own: own, image: picture,
                            room: Double(scan.width * scan.height) / Double(part.width * part.height * abs(t.a * t.d - t.b * t.c))))
        } }
        if !onlyCloser { take(codes(scan)) }
        // The first look can pass over a page (0.146): look closer, but only where one is missing.
        if missing(out) { take(closer(scan)) }
        return out.sorted { ($0.ref?.number ?? 0, $0.ref?.id ?? "", $0.page) < ($1.ref?.number ?? 0, $1.ref?.id ?? "", $1.page) }
    }

    /// Has the picture room for a page that was not found? Nothing found, a notebook not whole, or room for one more sheet.
    static func missing(_ found: [Read]) -> Bool {
        guard let room = found.map(\.room).max() else { return true }
        let books = Dictionary(grouping: found) { $0.ref?.id ?? "" }.values
        // Half a part to spare: a picture cut to the paper's edge measures a little under its eight.
        return Double(found.count) + 0.5 <= room && (books.contains { $0.count < 8 } || room + 0.5 >= Double(8 * (books.count + 1)))
    }

    /// The second, closer look (0.146): small pieces, twice as large, through both readers. On an iPhone the first
    /// look sometimes passes over a page; this one takes longer, so it is only for a sheet with pages missing.
    private static func closer(_ scan: CGImage) -> [(says: String, corners: [CGPoint])] {
        let W = CGFloat(scan.width), H = CGFloat(scan.height), cols = 6, rows = 5, wide = W * 0.25, high = H * 0.28, by: CGFloat = 2
        var out: [(String, [CGPoint])] = []
        let d = CIDetector(ofType: CIDetectorTypeQRCode, context: nil, options: [CIDetectorAccuracy: CIDetectorAccuracyHigh])
        for row in 0..<rows { for col in 0..<cols where !Task.isCancelled { autoreleasepool {
            let piece = CGRect(x: (W - wide) * CGFloat(col) / CGFloat(cols - 1), y: (H - high) * CGFloat(row) / CGFloat(rows - 1), width: wide, height: high).integral
            guard let part = scan.cropping(to: piece),
                  let ctx = CGContext(data: nil, width: Int(CGFloat(part.width) * by), height: Int(CGFloat(part.height) * by), bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return }
            ctx.interpolationQuality = .high
            ctx.draw(part, in: CGRect(x: 0, y: 0, width: ctx.width, height: ctx.height))
            guard let big = ctx.makeImage() else { return }
            for case let f as CIQRCodeFeature in d?.features(in: CIImage(cgImage: big)) ?? [] {
                guard let says = f.messageString else { continue }
                out.append((says, [f.topLeft, f.topRight, f.bottomRight, f.bottomLeft].map { CGPoint(x: piece.minX + $0.x / by, y: piece.minY + CGFloat(part.height) - $0.y / by) }))
            }
            let ask = VNDetectBarcodesRequest()
            ask.symbologies = [.qr]
            try? VNImageRequestHandler(cgImage: big, options: [:]).perform([ask])
            for o in ask.results ?? [] {
                guard let says = o.payloadStringValue else { continue }
                out.append((says, [o.topLeft, o.topRight, o.bottomRight, o.bottomLeft].map { CGPoint(x: piece.minX + $0.x * CGFloat(part.width), y: piece.minY + (1 - $0.y) * CGFloat(part.height)) }))
            }
        } } }
        return out
    }

    /// Every square code in the picture with its corners in pixels, y down. Two readers, for they miss
    /// different things: Core Image reads the small codes of a whole sheet, which Vision passes over
    /// in a large picture; Vision reads blurred ones — piece by piece, so they are large enough.
    private static func codes(_ scan: CGImage) -> [(says: String, corners: [CGPoint])] {
        let W = CGFloat(scan.width), H = CGFloat(scan.height)
        var out: [(String, [CGPoint])] = []
        if let d = CIDetector(ofType: CIDetectorTypeQRCode, context: nil, options: [CIDetectorAccuracy: CIDetectorAccuracyHigh]) {
            for case let f as CIQRCodeFeature in d.features(in: CIImage(cgImage: scan)) {
                guard let says = f.messageString else { continue }
                out.append((says, [f.topLeft, f.topRight, f.bottomRight, f.bottomLeft].map { CGPoint(x: $0.x, y: H - $0.y) }))
            }
        }
        for row in 0..<3 { for col in 0..<4 {
            // Pieces that overlap by more than a code's width.
            let piece = CGRect(x: W * CGFloat(col) * 0.225, y: H * CGFloat(row) * 0.3, width: W * 0.325, height: H * 0.4).integral
            guard let part = scan.cropping(to: piece) else { continue }
            let ask = VNDetectBarcodesRequest()
            ask.symbologies = [.qr]
            try? VNImageRequestHandler(cgImage: part, options: [:]).perform([ask])
            for o in ask.results ?? [] {
                guard let says = o.payloadStringValue else { continue }
                out.append((says, [o.topLeft, o.topRight, o.bottomRight, o.bottomLeft].map {
                    CGPoint(x: piece.minX + $0.x * CGFloat(part.width), y: piece.minY + (1 - $0.y) * CGFloat(part.height))
                }))
            }
        } }
        return out
    }

    /// From a part's own measures (points, y down) to the scan's pixels. The code says which way up:
    /// three of its corners hold a finder square, the fourth does not.
    private static func upright(_ c: [CGPoint], _ g: Grey) -> CGAffineTransform? {
        // Clockwise as seen (y down), whatever order they came in.
        let mid = CGPoint(x: c.map(\.x).reduce(0, +) / 4, y: c.map(\.y).reduce(0, +) / 4)
        let ring = c.sorted { atan2($0.y - mid.y, $0.x - mid.x) < atan2($1.y - mid.y, $1.x - mid.x) }
        var best: (score: Int, t: CGAffineTransform)?
        for k in 0..<4 {
            let tl = ring[k], tr = ring[(k + 1) % 4], br = ring[(k + 2) % 4], bl = ring[(k + 3) % 4]
            // The straight sheet that fits the four corners best.
            let ax = (tr.x - tl.x + br.x - bl.x) / 2, ay = (tr.y - tl.y + br.y - bl.y) / 2
            let bx = (bl.x - tl.x + br.x - tr.x) / 2, by = (bl.y - tl.y + br.y - tr.y) / 2
            guard hypot(ax, ay) > 15, hypot(bx, by) > 15 else { return nil }
            let n = CGFloat(modules)
            let m = CGAffineTransform(a: ax / n, b: ay / n, c: bx / n, d: by / n, tx: mid.x - (ax + bx) / 2, ty: mid.y - (ay + by) / 2)
            var score = 0
            for (x, y) in [(3.5, 3.5), (n - 3.5, 3.5), (3.5, n - 3.5)] {
                func lum(_ dx: CGFloat, _ dy: CGFloat) -> CGFloat { g.at(CGPoint(x: x + dx, y: y + dy).applying(m)) }
                let dark = lum(0, 0)
                for (dx, dy) in [(2.0, 0.0), (-2, 0), (0, 2), (0, -2)] where lum(dx, dy) > dark + 0.15 { score += 1 }
                for (dx, dy) in [(3.0, 0.0), (-3, 0), (0, 3), (0, -3)] where lum(dx, dy) < dark + 0.15 { score += 1 }
            }
            if best == nil || score > best!.score {
                let s = n / code
                let toModules = CGAffineTransform(a: s, b: 0, c: 0, d: s, tx: -(part.width / 2 - code / 2) * s, ty: -(footY - code / 2) * s)
                best = (score, toModules.concatenating(m))
            }
        }
        return best?.t
    }

    /// Is there a pen line most of the way round the icon? The band looked at is empty paper on a
    /// clean print; its middle brightness is the paper's own.
    private static func circled(_ x: CGFloat, _ y: CGFloat, _ t: CGAffineTransform, _ g: Grey) -> Bool {
        let c = CGPoint(x: part.width / 2 + x, y: y)
        let sectors = 24, inner: CGFloat = 12, outer: CGFloat = 21
        var all: [CGFloat] = [], by: [[CGFloat]] = []
        for s in 0..<sectors {
            var here: [CGFloat] = []
            for sub in 0..<3 {
                let a = (CGFloat(s) + (CGFloat(sub) + 0.5) / 3) / CGFloat(sectors) * 2 * .pi
                var r = inner
                while r <= outer { here.append(g.at(CGPoint(x: c.x + cos(a) * r, y: c.y + sin(a) * r).applying(t))); r += 0.4 }
            }
            by.append(here); all += here
        }
        let paper = all.sorted()[all.count * 6 / 10]
        let hit = by.filter { $0.filter { $0 < paper * 0.8 }.count >= 3 }.count
        return hit >= 16
    }

    /// The part cut out of the scan and turned upright.
    private static func crop(_ scan: CGImage, _ t: CGAffineTransform) -> CGImage? {
        let px = min(max(hypot(t.a, t.b), 2), 8)                         // pixels a point
        let w = Int(part.width * px), h = Int(part.height * px)
        guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
        ctx.setFillColor(gray: 1, alpha: 1); ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
        ctx.interpolationQuality = .high
        ctx.translateBy(x: 0, y: CGFloat(h)); ctx.scaleBy(x: px, y: -px)              // the part's own measures, y down
        ctx.concatenate(t.inverted())                                                // …and from the scan's pixels
        ctx.translateBy(x: 0, y: CGFloat(scan.height)); ctx.scaleBy(x: 1, y: -1)
        ctx.draw(scan, in: CGRect(x: 0, y: 0, width: scan.width, height: scan.height))
        return ctx.makeImage()
    }
}

extension Notebook {
    /// The languages this device reads, of the two he writes: English and Swedish.
    public static func languages() -> [String] {
        let can = (try? VNRecognizeTextRequest().supportedRecognitionLanguages()) ?? []
        return ["en-US", "sv-SE"].filter(can.contains)
    }

    /// What is written on a page (`page`: the part alone, upright), read on this device only. nil = it could
    /// not be read now; "" = nothing found. `number`: which part it is, `book`: what it was printed as. Slow: off the main thread.
    public static func handwriting(_ page: CGImage, number: Int, ref: NotebookRef?, book: PrintedNotebook? = nil) -> String? {
        handLines(page, number: number, ref: ref, book: book)?.map(\.text).filter { $0.count > 1 }.joined(separator: "\n")
    }

    /// The same, row by row with its place; what Vision splits in one row is put together again. `covering`: printed boxes, for a tick is no letter.
    static func handLines(_ page: CGImage, number: Int, ref: NotebookRef?, book: PrintedNotebook?, covering: [CGRect] = []) -> [HandLine]? {
        let template = book?.parts[number]
        // Printed from top to foot, and not kept word by word: nothing on them is searched.
        if template == .cover || template == .emergency { return [] }
        if case .own(let id)? = template, book?.extras.own[id]?.photo.isEmpty == false { return [] }          // a form from a photo: its printed words are not known
        let f = words(ref?.size ?? .a4)
        // The printed words are covered first, or "Heading" and "Mail" would be found on every page.
        let w = page.width, h = page.height, k = CGFloat(w) / part.width
        guard w > 0, h > 0, let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                                                bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
        ctx.draw(page, in: CGRect(x: 0, y: 0, width: w, height: h))
        ctx.translateBy(x: 0, y: CGFloat(h)); ctx.scaleBy(x: k, y: -k)
        ctx.setFillColor(gray: 0.96, alpha: 1)
        let foot = ref?.icons.isEmpty == false ? ownY - 14 : footY - 20
        ctx.fill(CGRect(x: 0, y: foot, width: part.width, height: part.height - foot))
        let named = (number == 1 && ref?.week == true) || (number == 8 && ref?.list == true) || template != nil       // a printed name in place of the heading
        ctx.fill(CGRect(x: margin - 1, y: 37 - 8.5 * f, width: named ? part.width - 2 * margin - 40 - 17 * f : 37 * f, height: 10.5 * f))
        if number == 1, ref?.week == true {
            let end = ref?.icons.isEmpty == false ? ownY - 23 : part.height - 74, h = (end - top + 4) / 7
            for n in 0..<7 { ctx.fill(CGRect(x: margin - 1, y: top - 3.5 + CGFloat(n) * h, width: 35 * f, height: 8.5 * f)) }
            for e in weekWords(book?.events ?? [], to: end, f) { ctx.fill(CGRect(x: e.x - 0.5, y: e.y - e.size * 0.85, width: min(measure(e.says, e.size), e.fit) + 1, height: e.size * 1.1)) }
        }
        if let template {
            for case .word(let s, let x, let y, let size, let align, let fit) in art(template, number: number, ref: ref, book: book).ops {
                let wide = min(measure(s, size), fit)
                ctx.fill(CGRect(x: x - wide * align - 0.5, y: y - size * 0.8, width: wide + 1, height: size * 1.05))
            }
        }
        for r in covering { ctx.fill(r.insetBy(dx: -1.5, dy: -1.5)) }
        ctx.fill(CGRect(x: part.width - margin - 40 - 15 * f, y: 37 - 5 * f, width: 15 * f, height: 7 * f))
        if ref != nil { ctx.fill(CGRect(x: margin - 1, y: 48 - 4.2 * f, width: 72 * f, height: 5.6 * f)) }
        guard let clean = ctx.makeImage() else { return nil }
        let ask = VNRecognizeTextRequest()
        ask.recognitionLevel = .accurate; ask.usesLanguageCorrection = true
        ask.recognitionLanguages = languages()
        do { try VNImageRequestHandler(cgImage: clean, options: [:]).perform([ask]) } catch { return nil }
        let edges = template.map { art($0, number: number, ref: ref, book: book).edges() } ?? []
        func edge(_ from: CGFloat, _ to: CGFloat, _ y: CGFloat) -> CGFloat? { edges.first { $0.x > from && $0.x < to && y > $0.y1 && y < $0.y2 }?.x }
        var out: [HandLine] = []
        for o in ask.results ?? [] {
            // The page is upright: a word read standing on its head is read wrong.
            guard let read = o.topCandidates(1).first, o.topLeft.x < o.topRight.x else { continue }
            func place(_ b: CGRect) -> CGRect { CGRect(x: b.minX * part.width, y: (1 - b.maxY) * part.height, width: b.width * part.width, height: b.height * part.height) }
            let s = read.string, box = place(o.boundingBox)
            // Read as one across two columns: word by word, each side its own.
            if let x = edge(box.minX + 6, box.maxX - 6, box.midY) {
                for right in [false, true] {
                    var says: [Substring] = [], all = CGRect.null
                    for w in s.split(separator: " ") {
                        guard let b = try? read.boundingBox(for: w.startIndex..<w.endIndex) else { continue }
                        let at = place(b.boundingBox)
                        if (at.midX > x) == right { says.append(w); all = all.union(at) }
                    }
                    if !says.isEmpty { out.append(HandLine(text: says.joined(separator: " "), box: all)) }
                }
                continue
            }
            if let n = out.lastIndex(where: { abs($0.box.midY - box.midY) < min($0.box.height, box.height) * 0.45 && box.minX > $0.box.midX && box.minX - $0.box.maxX < 34 && edge($0.box.maxX - 6, box.minX + 6, box.midY) == nil }) {
                out[n].text += " " + s; out[n].box = out[n].box.union(box)
            } else { out.append(HandLine(text: s, box: box)) }
        }
        return out
    }
}

/// A picture as brightness, 0 black … 1 white, y down.
struct Grey {
    let w: Int, h: Int
    private var px: [UInt8]
    init?(_ cg: CGImage) {
        w = cg.width; h = cg.height
        guard w > 0, h > 0 else { return nil }
        px = [UInt8](repeating: 255, count: w * h)
        let (w, h) = (w, h)
        let ok = px.withUnsafeMutableBytes { raw -> Bool in
            guard let ctx = CGContext(data: raw.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w,
                                      space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return false }
            ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
            return true
        }
        if !ok { return nil }
    }
    func at(_ x: Int, _ y: Int) -> CGFloat { x >= 0 && y >= 0 && x < w && y < h ? CGFloat(px[y * w + x]) / 255 : 1 }
    func at(_ p: CGPoint) -> CGFloat { p.x.isFinite && p.y.isFinite && abs(p.x) < 1e6 && abs(p.y) < 1e6 ? at(Int(p.x.rounded(.down)), Int(p.y.rounded(.down))) : 1 }
}
#endif
