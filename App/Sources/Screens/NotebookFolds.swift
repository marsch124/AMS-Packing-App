import SwiftUI
import PackingLibrary

/// How to fold the notebook (0.139), one drawn picture a step.
enum NotebookFolds {
    /// A sheet with its corner folding over.
    static let mark = "M5 4.5h14v10l-5 5H5Z M14 19.5v-5h5 M9.7 4.5v15 M14.3 4.5v6"

    static let printing = "Print at full size (100 %), on one side. Never \u{201C}Fit to page\u{201D}: the folds would miss the parts."

    enum Step: Hashable {
        case apart(Int), creases, cut, lengthwise, push, round, book
        case half, quarter, eighth, plainDone
        var words: String {
            switch self {
            case .apart(let n): return "Cut the A4 along the long lines into \(n) notebooks."
            case .creases: return "Print side up. Fold it into 8 parts, then open it again."
            case .cut: return "Fold the right half behind. Cut along the solid line, from the fold to the middle, through both layers."
            case .lengthwise: return "Open it. Fold the upper half behind."
            case .push: return "Push the two ends together: the cut opens."
            case .round: return "Push on until the pages stand as a cross. Then fold them round, page 1 in front."
            case .book: return "Press it flat. Pages 1 to 8 are in order."
            case .half: return "Print side up. Fold the right half behind."
            case .quarter: return "Fold the right half behind again."
            case .eighth: return "Fold the lower half behind."
            case .plainDone: return "Page 1 is in front."
            }
        }
    }

    static func steps(_ fold: NotebookFold, cut: Int) -> [Step] {
        (cut > 1 ? [.apart(cut)] : []) + (fold == .booklet ? [.creases, .cut, .lengthwise, .push, .round, .book] : [.half, .quarter, .eighth, .plainDone])
    }
}

struct FoldGuide: View {
    @State var fold: NotebookFold
    /// How many notebooks are on the A4 (1 = nothing to cut apart).
    let cut: Int
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let violet = AppSection.templates.color
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                IconMark(path: NotebookFolds.mark, size: 28).foregroundStyle(violet)
                Text("How to fold").font(.system(.title2, weight: .bold)).foregroundStyle(violet)
                Spacer()
                Button("Done") { dismiss() }
                    .buttonStyle(HeaderButtonStyle(tint: violet)).focusEffectDisabled()
                    .keyboardShortcut(.cancelAction).commandS { dismiss() }.accessibilityIdentifier("folds-done")
            }
            .padding(16)
            Picker("Fold", selection: $fold) {
                Text("Booklet, one cut").tag(NotebookFold.booklet)
                Text("Fold only").tag(NotebookFold.plain)
            }
            .pickerStyle(.segmented).labelsHidden().padding(.horizontal, 16).padding(.bottom, 10).accessibilityIdentifier("folds-which")
            ScrollView {
                VStack(spacing: 8) {
                    // Scaled to fit the page, the parts would not meet the folds (0.141, his yes).
                    HStack(spacing: 10) {
                        IconMark(path: EDCMark.printer, size: 24).foregroundStyle(AppSection.home.color)
                        Text(NotebookFolds.printing).font(.system(.callout)).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                    }
                    .padding(.vertical, 4)
                    .accessibilityElement(children: .combine).accessibilityIdentifier("folds-print")
                    ForEach(Array(NotebookFolds.steps(fold, cut: cut).enumerated()), id: \.element) { n, s in
                        HStack(alignment: .center, spacing: 12) {
                            FoldPicture(step: s).frame(width: 168, height: 112)
                            VStack(alignment: .leading, spacing: 4) {
                                Text("\(n + 1)").font(.system(.footnote, weight: .bold)).foregroundStyle(.white)
                                    .frame(width: 20, height: 20).background(Circle().fill(violet))
                                Text(s.words).font(.system(.callout)).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(8)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: 1))
                        .accessibilityElement(children: .combine).accessibilityIdentifier("fold-step-\(n)")
                    }
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 640)
        #endif
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("folds-page")
    }
}

/// A step, drawn in a box of 168 × 112. Dashed: a fold. Solid and thick: the cut. Violet: what the hand does.
private struct FoldPicture: View {
    let step: NotebookFolds.Step
    private static let edge = Color(light: 0x34444c, dark: 0xc4cfd2)
    private static let paper = Color(light: 0xffffff, dark: 0x2b3a40), shade = Color(light: 0xe6ebed, dark: 0x202c31)
    private static let hand = Color(light: 0x7c5cd6, dark: 0xb39cf0)

    var body: some View {
        Canvas { ctx, _ in
            switch step {
            case .apart(let n): apart(ctx, n)
            case .creases: sheet(ctx, [[7, 6, 5, 4], [8, 1, 2, 3]], turnedTop: true, folds: true, cutFrom: 1, to: 3)
            case .cut: sheet(ctx, [[7, 6], [8, 1]], turnedTop: true, folds: true, cutFrom: 1, to: 2, thick: true); scissors(ctx, CGPoint(x: 134, y: 60))
            case .lengthwise: strip(ctx)
            case .push: walls(ctx, open: 0.55)
            case .round: walls(ctx, open: 1)
            case .book: book(ctx, 1)
            case .half: sheet(ctx, [[1, 2, 3, 4], [5, 6, 7, 8]], half: true); over(ctx, from: 126, to: 42, y: 18)
            case .quarter: sheet(ctx, [[1, 2], [5, 6]], half: true); over(ctx, from: 105, to: 63, y: 18)
            case .eighth: sheet(ctx, [[1], [5]], across: true); round(ctx)
            case .plainDone: book(ctx, 1, spine: false)
            }
        }
        .accessibilityHidden(true)
    }

    private let w: CGFloat = 36, h: CGFloat = 42

    private func line(_ c: GraphicsContext, _ pts: [CGPoint], _ colour: Color = FoldPicture.edge, _ width: CGFloat = 1.4, dash: [CGFloat] = []) {
        var p = Path(); p.addLines(pts)
        c.stroke(p, with: .color(colour), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round, dash: dash))
    }

    private func area(_ c: GraphicsContext, _ pts: [CGPoint], _ colour: Color = FoldPicture.paper) {
        var p = Path(); p.addLines(pts); p.closeSubpath()
        c.fill(p, with: .color(colour))
        c.stroke(p, with: .color(FoldPicture.edge), style: StrokeStyle(lineWidth: 1.4, lineJoin: .round))
    }

    private func number(_ c: GraphicsContext, _ n: Int, _ at: CGPoint, turned: Bool = false, size: CGFloat = 14) {
        var c = c
        c.translateBy(x: at.x, y: at.y); if turned { c.rotate(by: .degrees(180)) }
        c.draw(Text("\(n)").font(.system(size: size, weight: .semibold)).foregroundStyle(FoldPicture.edge), at: .zero)
    }

    /// Parts side by side, lying flat, in the middle of the box.
    private func sheet(_ c: GraphicsContext, _ rows: [[Int]], turnedTop: Bool = false, folds: Bool = false, half: Bool = false, across: Bool = false,
                       cutFrom: Int? = nil, to: Int = 0, thick: Bool = false) {
        let cols = rows[0].count, W = CGFloat(cols) * w, H = 2 * h, x = (168 - W) / 2, y: CGFloat = 20
        if cols < 4 {                                             // what is folded behind, a little seen
            area(c, [CGPoint(x: x + 3, y: y + 3), CGPoint(x: x + W + 3, y: y + 3), CGPoint(x: x + W + 3, y: y + H + 3), CGPoint(x: x + 3, y: y + H + 3)], FoldPicture.shade)
        }
        area(c, [CGPoint(x: x, y: y), CGPoint(x: x + W, y: y), CGPoint(x: x + W, y: y + H), CGPoint(x: x, y: y + H)])
        for (r, row) in rows.enumerated() { for (k, n) in row.enumerated() {
            number(c, n, CGPoint(x: x + (CGFloat(k) + 0.5) * w, y: y + (CGFloat(r) + 0.5) * h), turned: turnedTop && r == 0)
        } }
        func fold(_ a: CGPoint, _ b: CGPoint, now: Bool) { line(c, [a, b], now ? FoldPicture.hand : FoldPicture.edge.opacity(0.55), now ? 1.8 : 1, dash: [4, 4]) }
        for k in 1..<max(cols, 1) where cols > 1 { fold(CGPoint(x: x + CGFloat(k) * w, y: y), CGPoint(x: x + CGFloat(k) * w, y: y + H), now: half && k * 2 == cols) }
        fold(CGPoint(x: x, y: y + h), CGPoint(x: x + W, y: y + h), now: across)
        if let cutFrom {
            line(c, [CGPoint(x: x + CGFloat(cutFrom) * w, y: y + h), CGPoint(x: x + CGFloat(to) * w, y: y + h)], FoldPicture.edge, thick ? 3 : 2.2)
        }
    }

    private func head(_ c: GraphicsContext, _ tip: CGPoint, _ angle: CGFloat) {
        func p(_ a: CGFloat) -> CGPoint { CGPoint(x: tip.x - 7 * cos(angle + a), y: tip.y - 7 * sin(angle + a)) }
        line(c, [p(0.5), tip, p(-0.5)], FoldPicture.hand, 2)
    }

    /// The hand's arrow over the top edge, right to left.
    private func over(_ c: GraphicsContext, from: CGFloat, to: CGFloat, y: CGFloat) {
        var p = Path(); p.move(to: CGPoint(x: from, y: y - 3)); p.addQuadCurve(to: CGPoint(x: to, y: y - 3), control: CGPoint(x: (from + to) / 2, y: y - 26))
        c.stroke(p, with: .color(FoldPicture.hand), style: StrokeStyle(lineWidth: 2, lineCap: .round))
        head(c, CGPoint(x: to, y: y - 3), atan2(23, -(from - to) / 2))
    }

    /// … and round the right side, from the lower half up behind.
    private func round(_ c: GraphicsContext) {
        var p = Path(); p.move(to: CGPoint(x: 110, y: 84)); p.addQuadCurve(to: CGPoint(x: 110, y: 40), control: CGPoint(x: 138, y: 62))
        c.stroke(p, with: .color(FoldPicture.hand), style: StrokeStyle(lineWidth: 2, lineCap: .round))
        head(c, CGPoint(x: 110, y: 40), atan2(-22, -28))
    }

    private func scissors(_ c: GraphicsContext, _ at: CGPoint) {
        var c = c
        c.translateBy(x: at.x - 5, y: at.y + 2)
        for s in [1.0, -1.0] {
            line(c, [CGPoint(x: -4, y: -5 * s), CGPoint(x: 13, y: 5 * s)], FoldPicture.hand, 2)
            c.stroke(Path(ellipseIn: CGRect(x: 13, y: 6 * s - 4, width: 8, height: 8)), with: .color(FoldPicture.hand), lineWidth: 2)
        }
    }

    private func apart(_ c: GraphicsContext, _ n: Int) {
        let size = n == 2 ? CGSize(width: 66, height: 94) : CGSize(width: 126, height: 89)
        let x = (150 - size.width) / 2 - (n == 2 ? 0 : 6), y = (112 - size.height) / 2, mx = x + size.width / 2, my = y + size.height / 2
        area(c, [CGPoint(x: x, y: y), CGPoint(x: x + size.width, y: y), CGPoint(x: x + size.width, y: y + size.height), CGPoint(x: x, y: y + size.height)])
        line(c, [CGPoint(x: x, y: my), CGPoint(x: x + size.width, y: my)], FoldPicture.edge, 3)
        if n > 2 { line(c, [CGPoint(x: mx, y: y), CGPoint(x: mx, y: y + size.height)], FoldPicture.edge, 3) }
        scissors(c, CGPoint(x: x + size.width + 4, y: my - 2))
    }

    /// The upper half going behind: 8 1 2 3 in front, the cut along the top.
    private func strip(_ c: GraphicsContext) {
        let x: CGFloat = 5, y: CGFloat = 58, W = 4 * w
        area(c, [CGPoint(x: x, y: y), CGPoint(x: x + 12, y: y - 26), CGPoint(x: x + W + 12, y: y - 26), CGPoint(x: x + W, y: y)], FoldPicture.shade)
        for k in 1..<4 { line(c, [CGPoint(x: x + CGFloat(k) * w, y: y), CGPoint(x: x + CGFloat(k) * w + 12, y: y - 26)], FoldPicture.edge.opacity(0.55), 1, dash: [4, 4]) }
        area(c, [CGPoint(x: x, y: y), CGPoint(x: x + W, y: y), CGPoint(x: x + W, y: y + h), CGPoint(x: x, y: y + h)])
        for (k, n) in [8, 1, 2, 3].enumerated() {
            if k > 0 { line(c, [CGPoint(x: x + CGFloat(k) * w, y: y), CGPoint(x: x + CGFloat(k) * w, y: y + h)], FoldPicture.edge.opacity(0.55), 1, dash: [4, 4]) }
            number(c, n, CGPoint(x: x + (CGFloat(k) + 0.5) * w, y: y + h / 2))
        }
        line(c, [CGPoint(x: x + w, y: y), CGPoint(x: x + 3 * w, y: y)], FoldPicture.edge, 3)
        var p = Path(); p.move(to: CGPoint(x: 84, y: 26)); p.addQuadCurve(to: CGPoint(x: 104, y: 8), control: CGPoint(x: 88, y: 8))
        c.stroke(p, with: .color(FoldPicture.hand), style: StrokeStyle(lineWidth: 2, lineCap: .round))
        head(c, CGPoint(x: 104, y: 8), 0)
    }

    /// The standing pages, seen a little from above. `open` 0 = a strip, 1 = a cross.
    private func walls(_ c: GraphicsContext, open: CGFloat) {
        let half = cos(open * .pi / 2), d = sin(open * .pi / 2)                // how far the middle has come together, and out
        func at(_ x: CGFloat, _ y: CGFloat, _ z: CGFloat) -> CGPoint { CGPoint(x: 84 + x * 33 - y * 14, y: 58 + y * 21 - z * 34) }
        func wall(_ a: (CGFloat, CGFloat), _ b: (CGFloat, CGFloat), _ n: Int?, _ colour: Color = FoldPicture.paper, aside: CGFloat = 0) {
            area(c, [at(a.0, a.1, 0), at(b.0, b.1, 0), at(b.0, b.1, 1), at(a.0, a.1, 1)], colour)
            if let n { let m = at((a.0 + b.0) / 2, (a.1 + b.1) / 2, 0.5); number(c, n, CGPoint(x: m.x + aside, y: m.y), size: 13) }
        }
        let l = -half, r = half
        wall((l, 0), (0, -d), nil, FoldPicture.shade); wall((0, -d), (r, 0), nil, FoldPicture.shade)
        wall((l - 1, 0), (l, 0), 8, aside: open < 1 ? 0 : -8); wall((r, 0), (r + 1, 0), 3)
        if open < 1 { wall((l, 0), (0, d), 1); wall((0, d), (r, 0), 2) } else { wall((0, 0), (0, d), nil) }
        if open < 1 {
            let y: CGFloat = 97
            line(c, [CGPoint(x: 8, y: y), CGPoint(x: 34, y: y)], FoldPicture.hand, 2); head(c, CGPoint(x: 34, y: y), 0)
            line(c, [CGPoint(x: 160, y: y), CGPoint(x: 134, y: y)], FoldPicture.hand, 2); head(c, CGPoint(x: 134, y: y), .pi)
        } else {
            // Round, all to one side.
            var p = Path(); p.move(to: CGPoint(x: 128, y: 70)); p.addQuadCurve(to: CGPoint(x: 86, y: 98), control: CGPoint(x: 122, y: 97))
            c.stroke(p, with: .color(FoldPicture.hand), style: StrokeStyle(lineWidth: 2, lineCap: .round))
            head(c, CGPoint(x: 86, y: 98), .pi - 0.03)
        }
    }

    private func book(_ c: GraphicsContext, _ n: Int, spine: Bool = true) {
        let x: CGFloat = 58, y: CGFloat = 20, W: CGFloat = 50, H: CGFloat = 70
        for k in stride(from: CGFloat(3), to: 0, by: -1) {
            area(c, [CGPoint(x: x + (spine ? 0 : 2 * k), y: y + 2 * k), CGPoint(x: x + W + 2 * k, y: y + 2 * k), CGPoint(x: x + W + 2 * k, y: y + H + 2 * k), CGPoint(x: x + (spine ? 0 : 2 * k), y: y + H + 2 * k)], FoldPicture.shade)
        }
        area(c, [CGPoint(x: x, y: y), CGPoint(x: x + W, y: y), CGPoint(x: x + W, y: y + H), CGPoint(x: x, y: y + H)])
        number(c, n, CGPoint(x: x + W / 2, y: y + H / 2), size: 24)
    }
}
