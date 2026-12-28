import SwiftUI
import PackingCore
import PackingLibrary
#if os(iOS)
import UIKit
#endif

// The pouch's photos (0.140, his picks 31 and 32): numbered dots on "Packed, open", and the layout lines —
// over the iPhone's camera, and in Straighten for any photo on both devices.

/// The photo with its dots. They sit by their part of the picture, so right at every size.
struct EDCDottedPhoto: View {
    let image: CGImage
    let dots: [Library.EDCDot]
    let tint: Color
    let name: (String) -> String
    let tap: (String) -> Void
    var body: some View {
        Image(decorative: image, scale: 1).resizable().scaledToFit()
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .overlay {
                GeometryReader { g in
                    ForEach(Array(dots.enumerated()), id: \.element.id) { n, d in
                        Button { tap(d.id) } label: { EDCDotMark(n: n + 1, tint: tint) }
                            .buttonStyle(.plain).focusEffectDisabled()
                            .accessibilityIdentifier("edc-dot-\(n)").accessibilityLabel("\(n + 1), \(name(d.id))")
                            .position(x: d.x * g.size.width, y: d.y * g.size.height)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// White figure on the pouch's colour; a finger's width around it takes the tap.
struct EDCDotMark: View {
    let n: Int
    let tint: Color
    var body: some View {
        Text("\(n)").font(.system(.footnote, weight: .bold).monospacedDigit()).foregroundStyle(.white)
            .frame(width: 24, height: 24).background(Circle().fill(tint))
            .overlay(Circle().stroke(.white, lineWidth: 1.5))
            .shadow(color: .black.opacity(0.35), radius: 1.5, y: 0.5)
            .frame(width: 40, height: 40).contentShape(Circle())
    }
}

/// Under "Packed, open": the dots' names, the question after a new photo, and the way into Edit.
struct EDCDotsPart: View {
    let pouchId: String
    let tint: Color
    let fill: Color
    let open: (String) -> Void
    let straighten: () -> Void
    @EnvironmentObject var model: LibraryModel
    @State private var editing = false
    var body: some View {
        let dots = model.library.edcDots(id: pouchId).dots
        VStack(alignment: .leading, spacing: 8) {
            if model.library.edcDotsAsk(id: pouchId) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("This is a new photo. Do the dots still stand right?").font(.system(.callout, weight: .semibold)).foregroundStyle(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 8) {
                        Button("Keep them") { model.change(named: "Keep the dots") { $0.setEDCDots(id: pouchId, dots) } }
                            .buttonStyle(EDCEven(tint: fill, filled: true)).accessibilityIdentifier("edc-dots-keep")
                        Button("Move them") { editing = true }.buttonStyle(EDCEven(tint: tint)).accessibilityIdentifier("edc-dots-move")
                        Button("Remove dots") { model.change(named: "Remove the dots") { $0.setEDCDots(id: pouchId, []) } }
                            .buttonStyle(EDCEven(tint: tint)).accessibilityIdentifier("edc-dots-remove")
                    }
                    .focusEffectDisabled()
                }
                .padding(.vertical, 8).edcCard()
            }
            if !dots.isEmpty {
                FlowRow(spacing: 6) {
                    ForEach(Array(dots.enumerated()), id: \.element.id) { n, d in
                        Button { open(d.id) } label: {
                            Text("\(n + 1)  \(name(d.id))").font(.system(.footnote, weight: .semibold)).foregroundStyle(Theme.ink)
                                .padding(.horizontal, 8).frame(minHeight: Metrics.chip)
                                .background(Capsule().fill(Theme.card)).overlay(Capsule().stroke(Theme.line, lineWidth: 1)).contentShape(Capsule())
                        }
                        .buttonStyle(.plain).focusEffectDisabled().accessibilityIdentifier("edc-dot-name-\(n)")
                    }
                }
            }
            HStack(spacing: 8) {
                Button(dots.isEmpty ? "Put numbered dots on it" : "Edit the dots") { editing = true }
                    .buttonStyle(SmallOutlineButtonStyle(tint: tint)).accessibilityIdentifier("edc-dots-edit")
                Button("Straighten", action: straighten).buttonStyle(SmallOutlineButtonStyle(tint: tint)).accessibilityIdentifier("edc-photo-straighten")
            }
            .focusEffectDisabled()
        }
        .sheet(isPresented: $editing) { EDCDotsEdit(pouchId: pouchId).environmentObject(model) }
    }
    private func name(_ id: String) -> String { model.library.items.first { $0.id == id }?.name ?? "" }
}

/// Dots placed and moved by dragging. A thing's name puts its dot on the photo, or takes it off.
struct EDCDotsEdit: View {
    let pouchId: String
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    @State private var dots: [Library.EDCDot] = []
    @State private var start: [Library.EDCDot]?
    @State private var photoId = ""
    @State private var image: CGImage?
    @State private var problem = ""
    /// Where a dot was when its drag began.
    @State private var held: Library.EDCDot?

    var body: some View {
        let p = model.library.edcPouch(id: pouchId), tint = EDCLook.tint(p?.colour ?? ""), fill = EDCScreen.fill(p?.colour ?? "")
        let things = model.library.edcRows(id: pouchId, today: Today.local).map(\.item)
        // Numbered in the pouch's order, as they will stand.
        let order = things.compactMap { t in dots.first { $0.id == t.id } }
        VStack(alignment: .leading, spacing: 10) {
            EDCEditBar(title: "Dots on the photo", id: "edc-dots", tint: tint, fill: fill, cancel: { dismiss() }, save: save)
                .needsLine($problem, typed: dots, id: "edc-dots-problem")
            if let image {
                Image(decorative: image, scale: 1).resizable().scaledToFit().clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay {
                        GeometryReader { g in
                            ForEach(Array(order.enumerated()), id: \.element.id) { n, d in
                                EDCDotMark(n: n + 1, tint: fill)
                                    .accessibilityElement(children: .ignore)
                                    .accessibilityLabel("\(n + 1), \(things.first { $0.id == d.id }?.name ?? "")")
                                    .accessibilityIdentifier("edc-dots-dot-\(n)")
                                    .position(x: d.x * g.size.width, y: d.y * g.size.height)
                                    .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .global)
                                        .onChanged { m in
                                            if held?.id != d.id { held = d }
                                            guard let from = held, let k = dots.firstIndex(where: { $0.id == d.id }), g.size.width > 0, g.size.height > 0 else { return }
                                            dots[k] = .init(id: d.id, x: from.x + m.translation.width / g.size.width, y: from.y + m.translation.height / g.size.height)
                                        }
                                        .onEnded { _ in held = nil })
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .layoutPriority(1)
            }
            Text("Tap a name to put its dot on the photo, then drag the dot to its place. Tap the name again to take it off.")
                .font(.system(.footnote)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
            ScrollView {
                FlowRow(spacing: 6) {
                    ForEach(Array(things.enumerated()), id: \.element.id) { n, t in
                        let at = order.firstIndex { $0.id == t.id }
                        Button {
                            if at != nil { dots.removeAll { $0.id == t.id } }
                            else {
                                // Beside each other in the middle, so none hides another.
                                let k = Double(dots.count % 5)
                                dots.append(.init(id: t.id, x: 0.3 + k * 0.1, y: 0.45 + Double(dots.count / 5 % 4) * 0.1))
                            }
                        } label: {
                            Text(at.map { "\($0 + 1)  \(t.name)" } ?? t.name).font(.system(.callout, weight: at == nil ? .regular : .semibold))
                                .foregroundStyle(at == nil ? Theme.ink : .white).padding(.horizontal, 10).frame(minHeight: Metrics.chip)
                                .background(Capsule().fill(at == nil ? Theme.card : fill)).overlay(Capsule().stroke(at == nil ? Theme.line : fill, lineWidth: 1))
                                .contentShape(Capsule())
                        }
                        .buttonStyle(.plain).focusEffectDisabled().accessibilityAddTraits(at == nil ? [] : .isSelected).accessibilityIdentifier("edc-dots-thing-\(n)")
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(minHeight: 90)
        }
        .padding(16).background(Theme.bg.ignoresSafeArea())
        .onAppear {
            guard start == nil else { return }
            photoId = model.library.edcPouch(id: pouchId)?.photos[.open] ?? ""
            image = model.library.photos.first { $0.id == photoId }.flatMap { PhotoThumbs.image($0, side: 530) }
            dots = model.library.edcDots(id: pouchId).dots; start = dots
        }
        .asksBeforeDiscarding(start != nil && dots != start) { dismiss() }
        .accessibilityElement(children: .contain).accessibilityIdentifier("edc-dots-page")
        #if os(macOS)
        .frame(minWidth: 520, minHeight: 600)
        #endif
    }

    private func save() {
        guard model.library.edcPouch(id: pouchId)?.photos[.open] == photoId else {
            problem = "The photo was changed on your other device. Press Cancel and look at the new one first."; return
        }
        if model.change(named: "Dots on the photo", { $0.setEDCDots(id: pouchId, dots) }) { dismiss() } else { problem = "Not saved. Try again." }
    }
}

// MARK: - Layout lines (32)

/// Thirds, faint: white with a dark edge, so they show on any picture.
struct EDCGuideLines: View {
    var body: some View {
        GeometryReader { g in
            let lines = Path { p in
                for k in 1...2 {
                    let x = g.size.width * CGFloat(k) / 3, y = g.size.height * CGFloat(k) / 3
                    p.move(to: CGPoint(x: x, y: 0)); p.addLine(to: CGPoint(x: x, y: g.size.height))
                    p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: g.size.width, y: y))
                }
            }
            lines.stroke(.black.opacity(0.25), lineWidth: 2)
            lines.stroke(.white.opacity(0.6), lineWidth: 1)
        }
        .allowsHitTesting(false).accessibilityHidden(true)
    }
}

#if os(iOS)
/// The same faint lines over the camera: squares a third of the picture wide. They take no touch.
final class CameraGuide: UIView {
    init() {
        super.init(frame: UIScreen.main.bounds)
        backgroundColor = .clear; isUserInteractionEnabled = false; isAccessibilityElement = false
        autoresizingMask = [.flexibleWidth, .flexibleHeight]; contentMode = .redraw
    }
    required init?(coder: NSCoder) { nil }
    override func draw(_ rect: CGRect) {
        let step = bounds.width / 3
        guard step > 0 else { return }
        // The camera's picture is a third taller than wide; its place differs a little from iPhone to iPhone.
        let height = bounds.width * 4 / 3, top = max(0, (bounds.height - height) / 2 - 24)
        for (colour, width) in [(UIColor.black.withAlphaComponent(0.25), 2.0), (UIColor.white.withAlphaComponent(0.5), 1.0)] {
            let path = UIBezierPath()
            for k in 1...2 { path.move(to: CGPoint(x: step * CGFloat(k), y: top)); path.addLine(to: CGPoint(x: step * CGFloat(k), y: top + height)) }
            for k in 1...3 { path.move(to: CGPoint(x: 0, y: top + step * CGFloat(k))); path.addLine(to: CGPoint(x: bounds.width, y: top + step * CGFloat(k))) }
            colour.setStroke(); path.lineWidth = width; path.stroke()
        }
    }
}
#endif

/// Straighten and crop: turned by a slider, made larger by another, moved by dragging, under the same lines.
/// The picture keeps its shape and never shows an empty corner.
struct EDCStraighten: View {
    let photo: PhotoRecord
    let tint: Color
    let fill: Color
    /// What is wrong, "" = kept.
    let keep: (Data) -> String
    @Environment(\.dismiss) private var dismiss
    @State private var image: CGImage?
    @State private var degrees = 0.0
    @State private var zoom = 1.0
    /// As parts of the picture's width.
    @State private var moved = CGSize.zero
    @State private var held: CGSize?
    @State private var problem = ""

    /// How the picture lies in its frame of width 1 and height `ratio`: its size, and how far it may move.
    static func place(degrees: Double, zoom: Double, moved: CGSize, ratio: Double) -> (scale: Double, move: CGSize) {
        let a = degrees * .pi / 180, c = abs(cos(a)), s = abs(sin(a))
        let needX = (c + ratio * s) / 2, needY = (s + ratio * c) / 2       // half the frame, seen from the turned picture
        let scale = max(needX * 2, needY * 2 / ratio) * max(1, zoom)
        let x = moved.width * cos(a) + moved.height * sin(a), y = -moved.width * sin(a) + moved.height * cos(a)
        let roomX = max(0, scale / 2 - needX), roomY = max(0, scale * ratio / 2 - needY)
        let u = min(roomX, max(-roomX, x)), v = min(roomY, max(-roomY, y))
        return (scale, CGSize(width: u * cos(a) - v * sin(a), height: u * sin(a) + v * cos(a)))
    }

    static func render(_ image: CGImage, degrees: Double, zoom: Double, moved: CGSize) -> Data? {
        let w = Double(image.width), h = Double(image.height)
        let at = place(degrees: degrees, zoom: zoom, moved: moved, ratio: h / w)
        guard let ctx = CGContext(data: nil, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
        ctx.interpolationQuality = .high
        // Its y runs upwards: down and clockwise turn round.
        ctx.translateBy(x: w / 2 + at.move.width * w, y: h / 2 - at.move.height * w)
        ctx.rotate(by: -degrees * .pi / 180)
        ctx.scaleBy(x: at.scale, y: at.scale)
        ctx.draw(image, in: CGRect(x: -w / 2, y: -h / 2, width: w, height: h))
        return ctx.makeImage().flatMap(JPEG.encode)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            EDCEditBar(title: "Straighten", id: "edc-straighten", tint: tint, fill: fill, cancel: { dismiss() }, save: save)
                .needsLine($problem, typed: degrees, id: "edc-straighten-problem")
            if let image {
                let ratio = Double(image.height) / Double(image.width)
                GeometryReader { g in
                    let at = Self.place(degrees: degrees, zoom: zoom, moved: moved, ratio: ratio)
                    Image(decorative: image, scale: 1).resizable()
                        .frame(width: g.size.width * at.scale, height: g.size.width * ratio * at.scale)
                        .rotationEffect(.degrees(degrees))
                        .position(x: g.size.width * (0.5 + at.move.width), y: g.size.height / 2 + g.size.width * at.move.height)
                        .gesture(DragGesture()
                            .onChanged { m in
                                let from = held ?? at.move
                                held = from
                                moved = CGSize(width: from.width + m.translation.width / g.size.width, height: from.height + m.translation.height / g.size.width)
                            }
                            .onEnded { _ in held = nil })
                }
                .aspectRatio(1 / ratio, contentMode: .fit)
                .overlay { EDCGuideLines() }
                .clipShape(Rectangle())
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .accessibilityElement(children: .ignore).accessibilityLabel("The photo").accessibilityIdentifier("edc-straighten-photo")
                slider("Turn", $degrees, -15...15, "edc-straighten-turn")
                slider("Larger", $zoom, 1...3, "edc-straighten-zoom")
                Text("Drag the photo to move it. The lines are not in the picture.").font(.system(.footnote)).foregroundStyle(Theme.muted)
            } else {
                Text("The photo is not on this device yet.").font(.system(.callout)).foregroundStyle(Theme.muted)
                Spacer(minLength: 0)
            }
        }
        .padding(16).background(Theme.bg.ignoresSafeArea())
        .onAppear { if image == nil { image = JPEG.image(dataURL: photo.data) } }
        .asksBeforeDiscarding(changed) { dismiss() }
        .accessibilityElement(children: .contain).accessibilityIdentifier("edc-straighten-page")
        #if os(macOS)
        .frame(minWidth: 520, minHeight: 560)
        #endif
    }

    private var changed: Bool { degrees != 0 || zoom != 1 || moved != .zero }
    private func slider(_ what: String, _ value: Binding<Double>, _ range: ClosedRange<Double>, _ id: String) -> some View {
        HStack(spacing: 10) {
            Text(what).font(.system(.callout)).foregroundStyle(Theme.ink).frame(width: 56, alignment: .leading)
            Slider(value: value, in: range).tint(tint).accessibilityLabel(what).accessibilityIdentifier(id)
        }
    }
    private func save() {
        guard changed, let image else { dismiss(); return }
        guard let jpeg = Self.render(image, degrees: degrees, zoom: zoom, moved: moved) else { problem = "The photo could not be changed."; return }
        problem = keep(jpeg)
        if problem.isEmpty { dismiss() }
    }
}
