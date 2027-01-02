import SwiftUI
import PackingCore
import PackingLibrary

// EDC pouches on Home and their list (0.136 — his ask of 27 Dec 2026, his picture's "a").

/// The drawings the pouches' pages use, in the icons' style.
enum EDCMark {
    static let printer = "M7 9V4.5h10V9 M7 16.5H5c-.8 0-1.5-.7-1.5-1.5v-4.5C3.5 9.7 4.2 9 5 9h14c.8 0 1.5.7 1.5 1.5V15c0 .8-.7 1.5-1.5 1.5h-2 M7 13.5h10v6H7Z"
    static let book = "M12 7C10 5.3 7.2 4.8 3.5 5v13c3.7-.2 6.5.3 8.5 2 2-1.7 4.8-2.2 8.5-2V5C16.8 4.8 14 5.3 12 7Z M12 7v13"
    static let tick = "M5 12.5l4.5 4.5L19 7"
    static let plus = "M12 5v14M5 12h14"
    static let lens = "M11 4a7 7 0 1 0 0 14 7 7 0 0 0 0-14ZM20 20l-4-4"
    static let chevron = "M9 6l6 6-6 6"
    static let scan = "M4 8.5V4h4.5 M15.5 4H20v4.5 M20 15.5V20h-4.5 M8.5 20H4v-4.5 M4 12h16"
    static let pen = "M15.2 5.3L18.7 8.8L8.6 18.9L4.3 19.7L5.1 15.4Z M13 7.5L16.5 11"
    /// Packed: a bag, closed. The bare tick is the round tick's and \u{201C}right\u{201D}.
    static let bag = "M7.5 7.5h9c1.4 0 2.5 1.1 2.5 2.5v10.5H5V10c0-1.4 1.1-2.5 2.5-2.5Z M9.5 7.5V5.2c0-.9.7-1.7 1.7-1.7h1.6c.9 0 1.7.8 1.7 1.7v2.3 M5 13h14 M10 13v2.5h4V13"
    static let wrench = "M14.5 6.5a4 4 0 0 1 5-1.2l-2.7 2.7 1.7 1.7 2.7-2.7a4 4 0 0 1-5.3 5L8.5 19.4a2 2 0 0 1-2.9-2.9l7.4-7.4a4 4 0 0 1 1.5-2.6Z"
    /// A plug and its cable.
    static let cable = "M8 3.5v4 M13 3.5v4 M6 7.5h9v3.2a4.5 4.5 0 0 1-9 0Z M10.5 15.2v1.8c0 1.9 1.3 3 3 3s3-1.1 3-3v-1.5c0-1.4 1-2.2 2.2-2.2h1.3"
    /// PARAGON's cut stone, as on the notebook.
    static let paragon = "M7.5 5h9l4 5-8.5 10-8.5-10Z M3.5 10h17"
    static let star = "M12 4l2.5 5.1 5.6.8-4 4 .9 5.6-5-2.6-5 2.6.9-5.6-4-4 5.6-.8Z"
    static let house = "M4 11.5 12 4.5l8 7 M6 10v9.5h12V10"
}

enum EDCLook {
    /// What stands inside a pill of Home's EDC frame: all of them the same height (0.150).
    #if os(macOS)
    static let pill: CGFloat = Metrics.compact - 8
    #else
    static let pill: CGFloat = 20
    #endif
    /// An example's drawing (0.137, our own: tools/edc_pictures.py).
    static func example(_ name: String) -> Data? {
        let main = Bundle.main
        return (main.url(forResource: name, withExtension: "jpg") ?? main.url(forResource: name, withExtension: "jpg", subdirectory: "EDCExamples"))
            .flatMap { try? Data(contentsOf: $0) }
    }

    /// A pouch's colour, a little lighter by night so words in it can be read.
    static func tint(_ hex: String) -> Color {
        var s = hex; if s.hasPrefix("#") { s.removeFirst() }
        let v = UInt32(s, radix: 16) ?? 0x64748b
        func up(_ shift: UInt32) -> UInt32 { let c = (v >> shift) & 0xff; return (c + (255 - c) * 38 / 100) << shift }
        return Color(light: v, dark: up(16) | up(8) | up(0))
    }
    static let go = Color(light: 0x237a4b, dark: 0x58c98d)
    /// The same green under white words, day and night.
    static let goFill = Color(hex: 0x25804f)
    static let charge = Color(light: 0x6a48c9, dark: 0xa793ea)
    static let care = Color(light: 0xb4530f, dark: 0xef9a5a)
    /// PARAGON's door and window (violet is charging).
    static let paragon = Color(light: 0xa3246f, dark: 0xf08cc4), paragonFill = Color(hex: 0xa3246f)

    /// Something is missing. Red means nothing else here.
    static let alarm = Color(light: 0xc4282e, dark: 0xff7a7e)

    /// Under a white drawing, day and night (0.138): Packed blue, Charge violet, Care orange.
    static let packedFill = Color(hex: 0x1f6fd1), chargeFill = Color(hex: 0x6a48c9), careFill = Color(hex: 0xc2590f)

    static func icon(_ key: String) -> String { TemplateIcons.icon(key)?.path ?? TemplateIcons.icon("box")?.path ?? EDCMark.house }
    static func isToday(_ iso: String) -> Bool {
        guard let d = date(iso) else { return false }
        return HomeScreen.ymd(d) == Today.local
    }
    static func date(_ iso: String) -> Date? {
        let f = ISO8601DateFormatter(); f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f.date(from: iso)
    }
    /// "Checked today 07:42", "Checked 24 Dec 07:42".
    private static func day(_ d: Date) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_GB"); f.dateFormat = "d MMM"; return f.string(from: d)
    }
    static func checked(_ iso: String) -> String { let m = moment(iso); return m.isEmpty ? "" : "Checked \(m)" }
    /// "today 07:42", "24 Dec 07:42".
    static func moment(_ iso: String) -> String {
        guard let d = date(iso) else { return "" }
        return "\(isToday(iso) ? "today" : day(d)) \(Today.time(of: d))"
    }
    /// "Keys, Umbrella and 2 more".
    static func names(_ things: [Item]) -> String {
        things.prefix(3).map(\.name).joined(separator: ", ") + (things.count > 3 ? " and \(things.count - 3) more" : "")
    }
}

/// Packed, Charge or Care: its white drawing on its own colour, the same everywhere (0.138, his ask). On the
/// green panel the other way round: the coloured drawing on white.
struct EDCBadge: View {
    enum Kind: CaseIterable { case packed, charge, care }
    let kind: Kind
    var size: CGFloat = 26
    var onGreen = false
    var body: some View {
        let (path, fill): (String, Color) = switch kind {
        case .packed: (EDCMark.bag, EDCLook.packedFill)
        case .charge: (ToChargeCard.battery, EDCLook.chargeFill)
        case .care: (EDCMark.wrench, EDCLook.careFill)
        }
        IconMark(path: path, size: size * 0.74, weight: 2.1).foregroundStyle(onGreen ? fill : .white)
            .frame(width: size, height: size)
            .background(RoundedRectangle(cornerRadius: size * 0.26).fill(onGreen ? .white : fill))
            .accessibilityHidden(true)
    }
}

/// A button that is only its drawing: 22 points in a round-cornered soft field of its colour.
struct EDCIconButton: View {
    let path: String
    let label: String
    let id: String
    let tint: Color
    let press: () -> Void
    var body: some View {
        Button(action: press) {
            IconMark(path: path, size: 20).foregroundStyle(tint)
                .frame(width: Metrics.compact + 6, height: Metrics.compact)
                .background(Capsule().fill(tint.opacity(0.10)))
                .overlay(Capsule().stroke(tint.opacity(0.6), lineWidth: 1))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain).focusEffectDisabled()
        .help(label)
        .accessibilityLabel(label)
        .accessibilityIdentifier(id)
    }
}

/// The paper notebook's three ways in, icons only, in the EDC frame's heading (0.150, his ask of 2 Jan 2027:
/// "only icons no text", "move all buttons into the main EDC panel"). 0.147 to 0.149: a frame of its own.
struct NotebookIcons: View {
    let templates: () -> Void
    let search: () -> Void
    let page: () -> Void

    var body: some View {
        let tint = AppSection.home.color
        HStack(spacing: 4) {
            EDCIconButton(path: EDCMark.book, label: "Notebook templates", id: "home-notebook-templates", tint: tint, press: templates)
            EDCIconButton(path: EDCMark.printer, label: "Print or scan the notebook", id: "edc-notebook", tint: tint, press: page)
            EDCIconButton(path: EDCMark.lens, label: "Search notebook templates", id: "home-notebook-search", tint: tint, press: search)
        }
    }
}

/// The lens with its word: opens the notebook's templates ready to type (0.147, his ask).
struct NotebookSearchButton: View {
    let id: String
    let press: () -> Void
    var body: some View {
        Button(action: press) {
            HStack(spacing: 4) { IconMark(path: EDCMark.lens, size: 20).frame(height: Metrics.compact - 8); Text("Search") }
        }
        .buttonStyle(SmallOutlineButtonStyle(tint: AppSection.home.color)).focusEffectDisabled()
        .accessibilityLabel("Search notebook templates").accessibilityIdentifier(id)
    }
}

/// Home's EDC frame: the notebook's icons, Charge, Care and the pen beside the heading; the pouches as small as
/// Grab and Go's buttons, four in a row where they fit, else two (0.150); What if, Emergency, Surprise test in one line.
struct EDCFrame: View {
    @EnvironmentObject var model: LibraryModel
    let open: (String) -> Void
    let edit: () -> Void
    let charge: () -> Void
    let care: () -> Void
    let notebook: NotebookIcons
    @State private var seen: SyncWatch.Seen? = SyncWatch.last
    /// Set up pressed while iCloud is still bringing things in.
    @State private var asking = false

    private func heading(_ tint: Color) -> some View {
        Text("EDC").font(.system(.headline, weight: .bold)).foregroundStyle(tint).fixedSize()
            .accessibilityIdentifier("home-edc-heading")
    }
    private func pen(_ tint: Color) -> some View {
        EDCIconButton(path: EDCMark.pen, label: "Edit EDCs", id: "edc-edit-list", tint: tint, press: edit)
    }

    var body: some View {
        let tint = AppSection.home.color
        let pouches = model.library.edcPouches()
        VStack(alignment: .leading, spacing: 6) {
            // One row where it has room (Mac, iPad); on an iPhone Charge and Care go under the heading (0.142).
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 6) {
                    heading(tint)
                    Spacer(minLength: 4)
                    notebook
                    EDCChargeDoor(press: charge)
                    EDCCareDoor(press: care)
                    pen(tint)
                }
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 4) { heading(tint); Spacer(minLength: 4); notebook; pen(tint) }
                    HStack(spacing: 6) {
                        EDCChargeDoor(press: charge)
                        EDCCareDoor(press: care)
                    }
                }
                // The largest text sizes: one under the other.
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 4) { heading(tint); Spacer(minLength: 4); notebook; pen(tint) }
                    EDCChargeDoor(press: charge)
                    EDCCareDoor(press: care)
                }
            }
            if pouches.isEmpty {
                Button { if stillComing { asking = true } else { setUp() } } label: {
                    Text("Set up Office, City, Hygiene and Travel & Hiking, filled with examples")
                        .font(.system(.callout, weight: .semibold)).foregroundStyle(tint)
                        .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Theme.bg))
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(tint.opacity(0.5), lineWidth: 1.2))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain).focusEffectDisabled()
                .accessibilityIdentifier("edc-setup")
                // A new device: set up now, he would have every pouch twice once iCloud has brought his.
                if stillComing {
                    Text("iCloud is still working. Wait until your things and EDCs from your other device are here, or you get them twice.")
                        .font(.system(.footnote)).foregroundStyle(EDCLook.care).fixedSize(horizontal: false, vertical: true)
                    if asking {
                        HStack {
                            Button("Wait") { asking = false }
                                .buttonStyle(HeaderButtonStyle(tint: tint)).focusEffectDisabled().accessibilityIdentifier("edc-setup-wait")
                            Button("Set up anyway") { asking = false; setUp() }
                                .buttonStyle(HeaderButtonStyle(tint: tint, filled: false)).focusEffectDisabled().accessibilityIdentifier("edc-setup-anyway")
                        }
                    }
                }
            }
            if !pouches.isEmpty {
                PouchGrid { ForEach(Array(pouches.enumerated()), id: \.element.id) { n, p in tile(p, n: n) } }
            }
            // One line, wrapping where it is too narrow. Surprise test last: it is there only while one waits.
            FlowRow(spacing: 6) { WhatIfDoor(); EmergencyDoor(); SurpriseDoor() }
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)      // never wider than an iPhone
        }
        // Again every 30 seconds, as the sync dot does: one look at the start left the warning standing
        // long after iCloud was done (his report, 27 Dec 2026).
        .task(id: pouches.isEmpty) {
            if pouches.isEmpty, SyncWatch.on(model) { await SyncWatch.keepLooking(model) { seen = $0 } }
        }
        .onReceive(SyncWatch.storeChanged) { _ in
            if model.library.edcPouches().isEmpty { Task { seen = await SyncWatch.look(model) } }
        }
        .homeCard(id: "home-edc-frame", vertical: 10)
    }

    private func setUp() {
        model.change(named: "Set up EDCs") { $0.setUpEDCsWithExamples(today: Today.local, picture: EDCLook.example) }
    }

    private var stillComing: Bool {
        guard SyncWatch.on(model) else { return false }
        guard let seen else { return true }                     // not looked yet
        guard seen.on else { return false }
        let light = SyncCheck.light(usesICloud: true, check: seen.check, now: seen.now, awake: SyncWatch.awake)
        return light != .inSync && light != .off
    }

    private func tile(_ p: EDCPouch, n: Int) -> some View {
        let s = model.library.edcStatus(id: p.id, today: Today.local)
        let tint = EDCLook.tint(p.colour)
        // Never an old one: the ticks clear themselves after six hours (0.138).
        let go = s.ready
        return Button { open(p.id) } label: {
            HStack(spacing: 4) {
                IconMark(path: EDCLook.icon(p.icon), size: GrabButtons.doodle).foregroundStyle(tint)
                Text(p.short).font(.system(.caption, weight: .semibold)).foregroundStyle(Theme.ink)
                    .lineLimit(1).minimumScaleFactor(0.6)
                HStack(spacing: 2) {
                    if go { IconMark(path: EDCMark.tick, size: 12, weight: 2.6) }
                    Text(s.short).font(.system(.caption, weight: go ? .semibold : .regular)).monospacedDigit().lineLimit(1)
                }
                .foregroundStyle(go ? EDCLook.go : Theme.muted)
                .fixedSize()
            }
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity, minHeight: GrabButtons.height)
            .background(RoundedRectangle(cornerRadius: 10).fill(Theme.bg))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(tint.opacity(0.5), lineWidth: 1.2))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain).focusEffectDisabled()
        .help("\(p.name), \(s.fullWords)")
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel("\(p.name), \(s.fullWords)")
        .accessibilityIdentifier("edc-\(n)")
    }
}

/// The pouches in columns of one width: four where the longest name fits whole, else two (the iPhone), else one
/// (the largest text sizes, or a very long name). In two columns a name may shrink to 0.8 first. Up to four pouches
/// stay in one row as long as they fit there together: a long name then takes room from the short ones.
struct PouchGrid: Layout {
    var spacing: CGFloat = 6

    private func plan(_ width: CGFloat?, _ subviews: Subviews) -> (widths: [CGFloat], rows: [CGFloat]) {
        let needs = subviews.map { $0.sizeThatFits(.unspecified).width }, widest = needs.max() ?? 0
        let all = 4 * widest + 3 * spacing, w = width.map { $0.isFinite ? $0 : all } ?? all
        func tile(_ n: Int) -> CGFloat { max(0, (w - CGFloat(n - 1) * spacing) / CGFloat(n)) }
        var widths: [CGFloat]
        if tile(4) >= widest { widths = Array(repeating: tile(4), count: 4) }
        else if needs.count <= 4, needs.reduce(0, +) + CGFloat(needs.count - 1) * spacing <= w { widths = Self.share(w - CGFloat(needs.count - 1) * spacing, needs) }
        else { let n = tile(2) >= widest * 0.8 ? 2 : 1; widths = Array(repeating: tile(n), count: n) }
        let heights = subviews.enumerated().map { i, v in v.sizeThatFits(ProposedViewSize(width: widths[i % widths.count], height: nil)).height }
        return (widths, stride(from: 0, to: heights.count, by: widths.count).map { heights[$0..<min($0 + widths.count, heights.count)].max() ?? 0 })
    }

    /// Equal parts, but never less than one needs.
    private static func share(_ room: CGFloat, _ needs: [CGFloat]) -> [CGFloat] {
        var fixed = Set<Int>()
        while true {
            let part = (room - fixed.reduce(0) { $0 + needs[$1] }) / CGFloat(max(1, needs.count - fixed.count))
            let more = needs.indices.filter { !fixed.contains($0) && needs[$0] > part }
            if more.isEmpty { return needs.indices.map { fixed.contains($0) ? needs[$0] : part } }
            fixed.formUnion(more)
        }
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let p = plan(proposal.width, subviews)
        return CGSize(width: p.widths.reduce(0, +) + CGFloat(p.widths.count - 1) * spacing,
                      height: p.rows.reduce(0, +) + CGFloat(max(0, p.rows.count - 1)) * spacing)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let p = plan(bounds.width, subviews)
        var y = bounds.minY
        for (r, h) in p.rows.enumerated() {
            var x = bounds.minX
            for (c, w) in p.widths.enumerated() where r * p.widths.count + c < subviews.count {
                subviews[r * p.widths.count + c].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(width: w, height: h))
                x += w + spacing
            }
            y += h + spacing
        }
    }
}

/// Your EDCs: their order, and a new one. A pouch's own name, icon and things are on its page.
struct EDCListScreen: View {
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    @State private var newName = ""
    @State private var needs = ""
    @State private var carried: ReorderDrag?
    @State private var heights: [String: CGFloat] = [:]
    @State private var editing: Pouch?
    private struct Pouch: Identifiable { let id: String }

    var body: some View {
        let tint = AppSection.home.color
        let pouches = model.library.edcPouches()
        VStack(spacing: 0) {
            HStack {
                Text("Your EDCs").font(.system(.title3, weight: .bold)).foregroundStyle(tint)
                Spacer()
                Button("Done") { dismiss() }
                    .buttonStyle(HeaderButtonStyle(tint: tint)).focusEffectDisabled()
                    .keyboardShortcut(.cancelAction).commandS { dismiss() }
                    .accessibilityIdentifier("edcs-done")
            }
            .padding(16)
            KeyboardAwayScroll {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(Array(pouches.enumerated()), id: \.element.id) { n, p in
                        HStack(spacing: 8) {
                            if pouches.count > 1 {
                                ReorderGrip(id: "edcs-grip-\(n)", label: "Move \(p.name)", key: p.id,
                                            step: (heights[p.id] ?? Metrics.tap) + 6, drag: $carried,
                                            canMove: { can(p.id, $0) }, move: { move(p.id, $0) })
                                    .padding(.leading, -6)
                            }
                            Button { editing = Pouch(id: p.id) } label: {
                                HStack(spacing: 8) {
                                    IconMark(path: EDCLook.icon(p.icon), size: 22).foregroundStyle(EDCLook.tint(p.colour))
                                    Text(p.name).font(.system(.body, weight: .semibold)).foregroundStyle(Theme.ink).lineLimit(1)
                                    Spacer(minLength: 8)
                                    Text("Edit").font(.system(.subheadline, weight: .semibold)).foregroundStyle(tint)
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain).focusEffectDisabled()
                            .accessibilityIdentifier("edcs-row-\(n)")
                            if ReorderArrows.shown {
                                EDCEditScreen.arrow("M6 14l6-6 6 6", "Move \(p.name) up", on: can(p.id, -1)) { move(p.id, -1) }
                                EDCEditScreen.arrow("M6 10l6 6 6-6", "Move \(p.name) down", on: can(p.id, 1)) { move(p.id, 1) }
                            }
                        }
                        .padding(.horizontal, 10).frame(minHeight: Metrics.tap)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Theme.card))
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.line, lineWidth: 1))
                        .reorderStep(p.id, into: $heights)
                        .reorderLift(carried, key: p.id, tint: tint)
                    }
                    if pouches.isEmpty {
                        Text("No EDC yet. Type a name below.").font(.system(.subheadline)).foregroundStyle(Theme.muted)
                    }
                }
                .padding(.horizontal, 16).padding(.bottom, 16)
            }
            HStack(spacing: 8) {
                TextField("A new EDC", text: $newName).textFieldStyle(.plain)
                    .font(.system(.body)).foregroundStyle(Theme.ink)
                    .padding(.horizontal, 12).frame(minHeight: Metrics.tap)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Theme.card))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.line, lineWidth: 1))
                    .onSubmit { add() }
                    .accessibilityIdentifier("edcs-new-name")
                Button { add() } label: { FieldButtonLabel(title: "Make", tint: tint) }
                    .buttonStyle(.plain).focusEffectDisabled()
                    .accessibilityIdentifier("edcs-new")
            }
            .needsLine($needs, typed: newName, id: "edcs-needs")
            .padding(.horizontal, 16).padding(.vertical, 10)
        }
        .background(Theme.bg.ignoresSafeArea())
        .sheet(item: $editing) { EDCEditScreen(pouchId: $0.id).environmentObject(model) }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("edcs-page")
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 460)
        #endif
    }

    private func can(_ id: String, _ by: Int) -> Bool {
        let ids = model.library.edcPouches().map(\.id)
        return ids.firstIndex(of: id).map { ids.indices.contains($0 + by) } ?? false
    }
    private func move(_ id: String, _ by: Int) {
        var ids = model.library.edcPouches().map(\.id)
        guard let n = ids.firstIndex(of: id), ids.indices.contains(n + by) else { return }
        ids.swapAt(n, n + by)
        model.change(named: "Move an EDC") { $0.orderEDCs(ids) }
    }
    private func add() {
        let name = jsTrim(newName)
        guard !name.isEmpty else { needs = "Type a name first."; return }
        var made: String?
        let kept = model.change(named: "New EDC \(name)") { made = $0.addEDC(name: name) }
        if made == nil { needs = "You already have an EDC called that." } else if kept { newName = "" }
    }
}
