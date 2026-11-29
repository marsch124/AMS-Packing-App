import SwiftUI
#if os(macOS)
import AppKit
#endif

// The pictures of How it works (0.131) — the recipe of AMS SimCard Menu 0.4/0.4.1, made for the iPhone and
// the Mac: a picture of the real screen with invented values (Guide.xcassets: the day picture, and the night
// one for the dark look — so it follows the device), its numbered circles (guide-marks.json, in the
// picture's own points), the part's short lines, and a tap that opens the part bigger in a sheet.
// Ids: `guide-picture-<name>` (the picture, a button), `guide-viewer` (the sheet), `guide-viewer-done`.

/// Each picture's size and circles, read once from guide-marks.json (written by tools/guide-pictures.py).
enum GuideCircles {
    struct Picture: Decodable {
        let size: [Double]
        let marks: [[Double]]
        var natural: CGSize { CGSize(width: size.first ?? 0, height: size.count > 1 ? size[1] : 0) }
        /// Circle n's place on the picture, in its own points; nil = that circle is not on it.
        func place(_ n: Int) -> CGPoint? {
            marks.first { $0.count == 3 && Int($0[0]) == n }.map { CGPoint(x: $0[1], y: $0[2]) }
        }
        var numbers: [Int] { marks.compactMap { $0.first.map(Int.init) } }
    }

    static let all: [String: Picture] = {
        guard let url = Bundle.main.url(forResource: "guide-marks", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let read = try? JSONDecoder().decode([String: Picture].self, from: data) else { return [:] }
        return read
    }()

    /// The picture and its circles — nil when the app has no such picture (then the part shows lines only).
    static func picture(_ name: String?) -> Picture? {
        guard let name, let p = all[name], p.natural.width > 0, hasImage("guide-\(name)") else { return nil }
        return p
    }

    private static func hasImage(_ asset: String) -> Bool {
        #if os(macOS)
        return NSImage(named: asset) != nil
        #else
        return UIImage(named: asset) != nil
        #endif
    }
}

/// The numbered circle on a picture and before its line: black by day, white by night, with a thin
/// ring, so it shows on any colour of the picture.
struct GuideNumber: View {
    let n: Int
    var size: CGFloat = 20
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let dark = scheme == .dark
        Text(String(n))
            .font(.system(size: size * 0.62, weight: .bold, design: .rounded))
            .foregroundStyle(dark ? Color.black : Color.white)
            .frame(width: size, height: size)
            .background(Circle().fill(dark ? Color.white : Color(white: 0.12)))
            .overlay(Circle().stroke(dark ? Color.black.opacity(0.55) : Color.white, lineWidth: 1.5))
            .accessibilityHidden(true)
    }
}

/// A picture of the real screen with its circles — as wide as it really is, or narrower when there is
/// less room; never wider unless `fill` (the bigger view).
struct GuidePicture: View {
    let name: String
    let picture: GuideCircles.Picture
    var fill = false
    var circle: CGFloat = 20
    /// Drawn only while it is in sight: How it works builds every part at once (its search and the tests
    /// need them all), and 28 full pictures held at once would weigh about 200 MB. Out of sight, an empty
    /// frame of the same size keeps the page's length.
    @State private var inSight = false

    var body: some View {
        let natural = picture.natural
        let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)
        Group {
            if inSight {
                Image("guide-\(name)").resizable().interpolation(.high)
            } else {
                Rectangle().fill(Theme.line.opacity(0.4))
            }
        }
            .aspectRatio(natural, contentMode: .fit)
            .onScrollVisibilityChange(threshold: 0.001) { inSight = $0 }
            .frame(maxWidth: fill ? .infinity : natural.width)
            .clipShape(shape)
            .overlay(shape.stroke(Theme.line, lineWidth: 1))
            .overlay {
                GeometryReader { g in
                    let scale = g.size.width / max(natural.width, 1)
                    ForEach(picture.numbers, id: \.self) { n in
                        if let p = picture.place(n) {
                            GuideNumber(n: n, size: circle).position(x: p.x * scale, y: p.y * scale)
                        }
                    }
                }
            }
            .accessibilityHidden(true)
    }
}

/// A part's lines: the numbered circle before a line that explains one on the picture, else a dot in
/// the part's colour.
struct GuideLines: View {
    let lines: [GuideLine]
    let tint: Color
    /// The numbers the picture really carries; a line whose circle is not on it gets a dot.
    var numbers: Set<Int> = []
    var big = false

    var body: some View {
        VStack(alignment: .leading, spacing: big ? 8 : 6) {
            ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    if let n = line.n, numbers.contains(n) {
                        GuideNumber(n: n, size: big ? 20 : 18)
                    } else {
                        Circle().fill(tint).frame(width: 6, height: 6).offset(y: -2)
                            .frame(width: big ? 20 : 18)
                    }
                    Text(line.text).font(big ? .body : .callout).foregroundStyle(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}

/// One part of How it works: its tab's mark and its title, its picture (a tap opens it bigger — the
/// screen says so under it), and its lines. Container `guide-topic-<n>`.
struct GuideTopicCard: View {
    let n: Int
    let topic: HowItWorksScreen.Topic
    var open: (Int) -> Void = { _ in }

    var body: some View {
        let picture = GuideCircles.picture(topic.picture)
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                SectionMark(section: topic.section, size: 24, weight: 1.9).foregroundStyle(topic.section.color)
                Text(topic.title).font(.system(.body, weight: .semibold)).foregroundStyle(Theme.ink)
            }
            if let picture, let name = topic.picture {
                VStack(alignment: .trailing, spacing: 4) {
                    Button { open(n) } label: {
                        GuidePicture(name: name, picture: picture)
                    }
                    .buttonStyle(.plain).focusEffectDisabled()
                    .accessibilityLabel("Picture of \(topic.title). Shows it bigger")
                    .accessibilityIdentifier("guide-picture-\(name)")
                    // What a tap does, said on the screen itself (his sign rule, 19 Nov 2026).
                    Button { open(n) } label: {
                        Text(GuideTopicCard.biggerWords)
                            .font(.system(.caption2, weight: .semibold))
                            .foregroundStyle(topic.section.color)
                            .padding(.horizontal, 8).padding(.vertical, 3)
                            .overlay(Capsule().stroke(topic.section.color, lineWidth: 1))
                    }
                    .buttonStyle(.plain).focusEffectDisabled()
                    .accessibilityHidden(true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            GuideLines(lines: topic.lines, tint: topic.section.color, numbers: Set(picture?.numbers ?? []))
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: 1))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("guide-topic-\(n)")
    }

    #if os(macOS)
    static let biggerWords = "Click to see it bigger"
    #else
    static let biggerWords = "Tap to see it bigger"
    #endif
}

/// The part bigger, in a sheet of its own: the picture as wide as the sheet (1.5 times on the Mac, as
/// far as the screen allows) with its circles, its lines under it, and Done (Escape on the Mac). On the
/// iPhone, pinch or double-tap zooms the picture further.
struct GuideViewer: View {
    let topic: HowItWorksScreen.Topic
    @Environment(\.dismiss) private var dismiss
    @State private var zoom: CGFloat = 1
    @GestureState private var pinch: CGFloat = 1
    @State private var shift: CGSize = .zero
    @GestureState private var drag: CGSize = .zero

    var body: some View {
        let picture = GuideCircles.picture(topic.picture)
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                SectionMark(section: topic.section, size: 24, weight: 1.9).foregroundStyle(topic.section.color)
                Text(topic.title).font(.system(.title3, weight: .bold)).foregroundStyle(topic.section.color)
                    .lineLimit(2)
                Spacer(minLength: 8)
                Button("Done") { dismiss() }
                    // Full colour, never grey (0.132): a Settings part's slate would read as grey, so blue.
                    .buttonStyle(HeaderButtonStyle(tint: topic.section == .settings ? AppSection.settingsMain : topic.section.color,
                                                   filled: true)).focusEffectDisabled()
                    .font(.system(.body, weight: .semibold))
                    .keyboardShortcut(.cancelAction)
                    .accessibilityIdentifier("guide-viewer-done")
            }
            .padding(16)
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if let picture, let name = topic.picture {
                        zoomed(GuidePicture(name: name, picture: picture, fill: true, circle: 24))
                        #if os(iOS)
                        Text("Pinch or double-tap the picture to zoom.")
                            .font(.system(.footnote)).foregroundStyle(Theme.muted)
                        #endif
                    }
                    GuideLines(lines: topic.lines, tint: topic.section.color,
                               numbers: Set(picture?.numbers ?? []), big: true)
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
            .scrollDisabled(zoom > 1)
        }
        .background(Theme.bg)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("guide-viewer")
        #if os(macOS)
        .frame(width: GuideViewer.macWidth(picture?.natural))
        .frame(minHeight: 420, idealHeight: 700)
        #endif
    }

    @ViewBuilder private func zoomed(_ view: GuidePicture) -> some View {
        #if os(iOS)
        let now = min(4, max(1, zoom * pinch))
        view
            .scaleEffect(now)
            .offset(x: shift.width + drag.width, y: shift.height + drag.height)
            .zIndex(1)
            .gesture(MagnifyGesture()
                .updating($pinch) { value, state, _ in state = value.magnification }
                .onEnded { value in
                    zoom = min(4, max(1, zoom * value.magnification))
                    if zoom == 1 { shift = .zero }
                })
            .simultaneousGesture(DragGesture()
                .updating($drag) { value, state, _ in state = value.translation }
                .onEnded { value in shift.width += value.translation.width; shift.height += value.translation.height },
                including: zoom > 1 ? .all : .subviews)
            .onTapGesture(count: 2) {
                withAnimation(.easeInOut(duration: 0.25)) {
                    zoom = zoom > 1 ? 1 : 2
                    shift = .zero
                }
            }
        #else
        view
        #endif
    }

    #if os(macOS)
    /// 1.5 times the picture, as far as the screen allows, never under 480 points.
    static func macWidth(_ natural: CGSize?) -> CGFloat {
        let screen = (NSScreen.main ?? NSScreen.screens.first)?.visibleFrame.size ?? CGSize(width: 1280, height: 800)
        let want = (natural?.width ?? 400) * 1.5 + 32
        return max(480, min(want, screen.width - 120))
    }
    #endif
}
