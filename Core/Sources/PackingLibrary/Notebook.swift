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

public enum Notebook {
    public static let sheet = CGSize(width: 841.89, height: 595.28)          // A4 lying
    public static let part = CGSize(width: sheet.width / 4, height: sheet.height / 2)
    static let margin: CGFloat = 16
    // The foot of a part, measured from its middle and its bottom edge.
    static let code: CGFloat = 28
    static let footY: CGFloat = part.height - 46
    static let doorX: [NotebookDoor: CGFloat] = [.handOver: -76, .seedboard: -39, .paragon: 39, .mail: 76]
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

    // MARK: Drawing

    /// The sheet as a PDF, ready to print.
    public static func pdf(_ fold: NotebookFold) -> Data {
        let data = NSMutableData()
        var box = CGRect(origin: .zero, size: sheet)
        guard let consumer = CGDataConsumer(data: data), let ctx = CGContext(consumer: consumer, mediaBox: &box, nil) else { return Data() }
        ctx.beginPDFPage(nil)
        draw(fold, in: ctx)
        ctx.endPDFPage()
        ctx.closePDF()
        return data as Data
    }

    /// Draws the sheet into a context of its size, y up.
    public static func draw(_ fold: NotebookFold, in ctx: CGContext) {
        ctx.saveGState()
        ctx.translateBy(x: 0, y: sheet.height); ctx.scaleBy(x: 1, y: -1)          // y down from here
        let w = part.width, h = part.height
        ctx.setStrokeColor(gray: 0.82, alpha: 1); ctx.setLineWidth(0.5)
        ctx.setLineDash(phase: 0, lengths: [2, 4])
        for c in 1..<4 { stroke(ctx, CGFloat(c) * w, 0, CGFloat(c) * w, sheet.height) }
        if fold == .booklet {
            stroke(ctx, 0, h, w, h); stroke(ctx, 3 * w, h, 4 * w, h)
            ctx.setLineDash(phase: 0, lengths: []); ctx.setStrokeColor(gray: 0.55, alpha: 1)       // the one cut
            stroke(ctx, w, h, 3 * w, h)
        } else { stroke(ctx, 0, h, sheet.width, h) }
        ctx.setLineDash(phase: 0, lengths: [])
        for page in 1...8 {
            let at = place(page, fold)
            ctx.saveGState()
            ctx.translateBy(x: CGFloat(at.col) * w, y: CGFloat(at.row) * h)
            if at.turned { ctx.translateBy(x: w, y: h); ctx.rotate(by: .pi) }
            drawPart(page, ctx)
            ctx.restoreGState()
        }
        ctx.restoreGState()
    }

    private static func stroke(_ ctx: CGContext, _ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat) {
        ctx.move(to: CGPoint(x: x1, y: y1)); ctx.addLine(to: CGPoint(x: x2, y: y2)); ctx.strokePath()
    }

    private static func drawPart(_ page: Int, _ ctx: CGContext) {
        let w = part.width, h = part.height, right = w - margin
        // One line at the top: the number, the heading, the date.
        ctx.setStrokeColor(gray: 0.68, alpha: 1); ctx.setLineWidth(0.6)
        text("\(page)", x: margin, y: 37, size: 11, align: 0, ctx)
        text("Heading", x: margin + 12, y: 37, size: 6, align: 0, ctx)
        stroke(ctx, margin + 37, 38, right - 58, 38)
        text("Date", x: right - 54, y: 37, size: 6, align: 0, ctx)
        stroke(ctx, right - 39, 38, right, 38)
        // A dot every 5 mm.
        ctx.setFillColor(gray: 0.7, alpha: 1)
        let step: CGFloat = 14.17
        let cols = Int((w - 2 * margin) / step), left = (w - CGFloat(cols) * step) / 2
        var y: CGFloat = 56
        while y < h - 74 {
            for c in 0...cols { ctx.fillEllipse(in: CGRect(x: left + CGFloat(c) * step - 0.45, y: y - 0.45, width: 0.9, height: 0.9)) }
            y += step
        }
        // The foot: the small square code between the four icons.
        if let m = matrix("\(codeStart)\(page)") {
            let k = code / CGFloat(modules), x0 = w / 2 - code / 2, y0 = footY - code / 2
            ctx.setFillColor(gray: 0.3, alpha: 1); ctx.setShouldAntialias(false)
            for r in 0..<modules { for c in 0..<modules where m[r][c] {
                ctx.addRect(CGRect(x: x0 + CGFloat(c) * k, y: y0 + CGFloat(r) * k, width: k, height: k))
            } }
            ctx.fillPath(); ctx.setShouldAntialias(true)
        }
        ctx.setStrokeColor(gray: 0.5, alpha: 1)
        for door in NotebookDoor.allCases {
            let x = w / 2 + doorX[door]!, s: CGFloat = 17.0 / 24
            ctx.saveGState()
            ctx.translateBy(x: x - 12 * s, y: footY - 12 * s); ctx.scaleBy(x: s, y: s)
            ctx.setLineWidth(1.5); ctx.setLineCap(.round); ctx.setLineJoin(.round)
            ctx.addPath(door.mark); ctx.strokePath()
            ctx.restoreGState()
            text(door.title, x: x, y: footY + 27, size: 5.5, align: 0.5, ctx)
        }
    }

    /// `align`: 0 = starts at x, 0.5 = middle, 1 = ends there. `y` is the baseline.
    private static func text(_ s: String, x: CGFloat, y: CGFloat, size: CGFloat, align: CGFloat, _ ctx: CGContext) {
        let font = CTFontCreateWithName("Helvetica" as CFString, size, nil)
        let attrs = [kCTFontAttributeName: font, kCTForegroundColorAttributeName: CGColor(gray: 0.55, alpha: 1)] as CFDictionary
        guard let a = CFAttributedStringCreate(nil, s as CFString, attrs) else { return }
        let line = CTLineCreateWithAttributedString(a)
        let width = CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil))
        ctx.saveGState()
        ctx.translateBy(x: x - width * align, y: y); ctx.scaleBy(x: 1, y: -1)
        ctx.textMatrix = .identity; ctx.textPosition = .zero
        CTLineDraw(line, ctx)
        ctx.restoreGState()
    }

    /// The square code as dark and light modules (21 × 21), without its white edge.
    static func matrix(_ says: String) -> [[Bool]]? {
        guard let f = CIFilter(name: "CIQRCodeGenerator") else { return nil }
        f.setValue(Data(says.utf8), forKey: "inputMessage"); f.setValue("M", forKey: "inputCorrectionLevel")
        guard let out = f.outputImage, let cg = CIContext(options: [.useSoftwareRenderer: true]).createCGImage(out, from: out.extent),
              let g = Grey(cg), g.w == g.h, g.w >= modules, (g.w - modules) % 2 == 0 else { return nil }
        let e = (g.w - modules) / 2
        guard g.at(e, e) < 0.5, g.at(e + modules - 1, e) < 0.5 else { return nil }
        return (0..<modules).map { r in (0..<modules).map { c in g.at(e + c, e + r) < 0.5 } }
    }

    /// A sheet as if scanned, page 1 circled for PARAGON — for the app's own screen tests.
    public static func sampleScan() -> CGImage? {
        let k: CGFloat = 3.6
        guard let ctx = CGContext(data: nil, width: Int(sheet.width * k), height: Int(sheet.height * k), bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
        ctx.setFillColor(gray: 1, alpha: 1); ctx.fill(CGRect(x: 0, y: 0, width: ctx.width, height: ctx.height))
        ctx.scaleBy(x: k, y: k)
        draw(.plain, in: ctx)
        ctx.setStrokeColor(red: 0.1, green: 0.2, blue: 0.6, alpha: 1); ctx.setLineWidth(1.3)
        ctx.strokeEllipse(in: CGRect(x: part.width / 2 + doorX[.paragon]! - 16, y: sheet.height - footY - 16, width: 32, height: 32))
        return ctx.makeImage()
    }

    // MARK: Reading a scan

    public struct Read: Sendable {
        public var page: Int
        public var circled: [NotebookDoor]
        /// The part alone, upright.
        public var image: CGImage
    }

    /// Every part of the notebook in a scan — one part or the whole sheet, any way up — by its square
    /// code, with the icons circled on it. Slow: off the main thread.
    public static func read(_ scan: CGImage) -> [Read] {
        guard let grey = Grey(scan) else { return [] }
        var out: [Read] = [], seen = Set<Int>()
        for code in codes(scan) {
            guard code.says.hasPrefix(codeStart), let page = Int(code.says.dropFirst(codeStart.count)), (1...8).contains(page),
                  !seen.contains(page), let t = upright(code.corners, grey), let picture = crop(scan, t) else { continue }
            seen.insert(page)
            out.append(Read(page: page, circled: NotebookDoor.allCases.filter { circled($0, t, grey) }, image: picture))
        }
        return out.sorted { $0.page < $1.page }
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
    private static func circled(_ door: NotebookDoor, _ t: CGAffineTransform, _ g: Grey) -> Bool {
        let c = CGPoint(x: part.width / 2 + doorX[door]!, y: footY)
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
