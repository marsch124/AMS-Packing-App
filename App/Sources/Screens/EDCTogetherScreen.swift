import SwiftUI
import PackingCore
import PackingLibrary

// Two pouches checked on one page (0.139, his pick 17), and Coming home (his pick 18).

struct EDCTogetherScreen: View {
    let first: String
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    @State private var second = ""
    @State private var celebrate = false
    @State private var run = 0
    @State private var thing: Opened?
    @State private var rightBefore = false
    @State private var minute = Date()
    private struct Opened: Identifiable { let id: String }

    var body: some View {
        let _ = minute
        let library = model.library, others = library.edcPouches().filter { $0.id != first }
        let tint = EDCLook.packedFill
        // One of the two removed on the other device: pick again.
        let two = others.first { $0.id == second }
        let rows = two == nil ? [] : library.edcTogether(first, second, today: Today.local)
        let s = Library.edcStatus(rows)
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Text(two.map { "\(library.edcPouch(id: first)?.short ?? "") and \($0.short)" } ?? "Two pouches together")
                    .font(.system(.title2, weight: .bold)).foregroundStyle(AppSection.home.color).lineLimit(1).minimumScaleFactor(0.6)
                    .accessibilityIdentifier("both-title")
                Spacer(minLength: 4)
                Button("Done") { dismiss() }
                    .buttonStyle(HeaderButtonStyle(tint: AppSection.home.color)).focusEffectDisabled()
                    .keyboardShortcut(.cancelAction).commandS { dismiss() }
                    .accessibilityIdentifier("both-done")
            }
            .padding(.horizontal, 16).padding(.top, 16).padding(.bottom, 10)
            if two != nil { EDCGauges(s: s, id: "both").padding(.horizontal, 16).padding(.bottom, 8) }
            ScrollViewReader { scroll in
                KeyboardAwayScroll {
                    VStack(alignment: .leading, spacing: 8) {
                        Color.clear.frame(height: 0).id("top")
                        if two != nil, s.ready {
                            GoPanel(line: "Both pouches" + (s.aside > 0 ? " \u{00B7} \(s.aside) left behind" : ""), moves: celebrate, id: "both-go").id("go-\(run)")
                            ForEach(library.edcShared(first, second, today: Today.local), id: \.inside.id) { s in
                                Text("\(EDCLook.names(s.things)): in \(s.inside.short), so \(s.asks.short) alone still asks for \(s.things.count == 1 ? "it" : "them").")
                                    .font(.system(.footnote)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
                                    .accessibilityIdentifier("both-shared-\(s.inside.short)")
                            }
                        }
                        Text("\(library.edcPouch(id: first)?.name ?? "") together with:").font(.system(.callout)).foregroundStyle(Theme.ink)
                        FlowRow(spacing: 6) {
                            ForEach(Array(others.enumerated()), id: \.element.id) { n, p in chip(p, n) }
                        }
                        if two != nil {
                            list(rows, tint)
                            Text("A thing that belongs to both is here once: a tick puts it in the one it is in, or in \(library.edcPouch(id: first)?.short ?? ""). \u{2298} leaves it behind, just this time.")
                                .font(.system(.footnote)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(.horizontal, 16).padding(.bottom, 24)
                }
                .onChange(of: s.ready) { _, now in
                    guard now, celebrate else { return }
                    withAnimation(.easeInOut(duration: 0.3)) { scroll.scrollTo("top", anchor: .top) }
                }
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .onReceive(Timer.publish(every: 60, on: .main, in: .common).autoconnect()) { minute = $0 }
        .sheet(item: $thing, onDismiss: {
            guard !rightBefore, two != nil, ready(model.library) else { return }
            celebrate = true; run += 1; GoSound.play()
            model.change(undoable: false) { $0.setTogetherGo(first, second, today: Today.local) }
        }) { EDCThingScreen(thingId: $0.id, pouchId: first).environmentObject(model) }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("both-page")
        #if os(macOS)
        .frame(minWidth: 540, idealWidth: 620, minHeight: 600)
        #endif
    }

    private func chip(_ p: EDCPouch, _ n: Int) -> some View {
        let on = p.id == second, tint = EDCLook.tint(p.colour)
        return Button { celebrate = false; second = p.id } label: {
            HStack(spacing: 5) {
                IconMark(path: EDCLook.icon(p.icon), size: 18)
                Text(p.short).font(.system(.callout, weight: .semibold))
            }
            .foregroundStyle(on ? .white : tint)
            .padding(.horizontal, 10).frame(minHeight: Metrics.chip)
            .background(Capsule().fill(on ? EDCScreen.fill(p.colour) : tint.opacity(0.10)))
            .overlay(Capsule().stroke(tint.opacity(on ? 0 : 0.6), lineWidth: 1))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain).focusEffectDisabled()
        .accessibilityAddTraits(on ? .isSelected : [])
        .accessibilityIdentifier("both-pick-\(n)")
    }

    private func list(_ rows: [EDCRow], _ tint: Color) -> some View {
        let pictures = rows.contains { model.library.firstThingPhoto(id: $0.id) != nil }
        let a = first, b = second
        return VStack(spacing: 0) {
            if rows.isEmpty { Text("Nothing in them yet.").font(.system(.callout)).foregroundStyle(Theme.muted).frame(minHeight: Metrics.row) }
            ForEach(Array(rows.enumerated()), id: \.element.id) { n, r in
                let mine = model.library.edcPouchesOf(r.id, a, b)
                EDCRowView(row: r, n: n, id: "both", tint: tint, pictures: pictures, pouches: mine.compactMap { model.library.edcPouch(id: $0) },
                           tick: { act(r.packed ? "Untick \(r.item.name)" : "Tick \(r.item.name)") { $0.setTogetherPacked(a, b, thingId: r.id, !r.packed, today: Today.local) } },
                           charge: { act(r.charged == true ? "Not charged" : "Charged") { $0.setEDCCharged(ids: mine, thingId: r.id, r.charged != true, today: Today.local) } },
                           aside: { act(r.aside ? "Take \(r.item.name) along" : "Leave \(r.item.name) behind") { $0.setTogetherAside(a, b, thingId: r.id, !r.aside, today: Today.local) } },
                           open: { rightBefore = ready(model.library); thing = Opened(id: r.id) })
                if n < rows.count - 1 { Theme.line.frame(height: 1).padding(.leading, 40) }
            }
        }
        .padding(.horizontal, 10)
        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: 1))
    }

    private func ready(_ lib: Library) -> Bool { Library.edcStatus(lib.edcTogether(first, second, today: Today.local)).ready }

    private func act(_ name: String, _ body: @escaping (inout Library) -> Void) {
        let before = ready(model.library)
        var next = model.library
        body(&next)
        let after = ready(next)
        if !before { celebrate = after; run += 1 }
        guard model.change(named: name, { body(&$0); if !before { $0.setTogetherGo(first, second, today: Today.local) } }) else { celebrate = false; return }
        if !before, after { GoSound.play() }
    }
}

/// "Everything back?": its own ticks. What is not back is named here and on the pouch until he ticks it.
struct EDCComingHomeScreen: View {
    let pouchId: String
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    /// Things are still missing from an earlier check, and he starts a new one.
    @State private var anew = false
    /// Ticked back here while only the missing ones are listed: they stay on the page, ticked.
    @State private var found: [String] = []
    @State private var minute = Date()

    var body: some View {
        let _ = minute
        let library = model.library
        let p = library.edcPouch(id: pouchId)
        let c = library.edcComingHome(id: pouchId, today: Today.local)
        let tint = EDCLook.tint(p?.colour ?? "")
        // An earlier check left something: first only that.
        let onlyMissing = !c.running && !anew && (!c.missing.isEmpty || !found.isEmpty)
        let rows = onlyMissing
            ? (library.edcRows(id: pouchId, today: Today.local).filter { r in found.contains(r.id) || c.missing.contains { $0.id == r.id } })
                .map { r in EDCComingHome.Row(item: r.item, back: !c.missing.contains { $0.id == r.id }) }
            : c.rows
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                if let p { IconMark(path: EDCLook.icon(p.icon), size: 28).foregroundStyle(tint) }
                Text("Everything back?").font(.system(.title2, weight: .bold)).foregroundStyle(tint).lineLimit(1).minimumScaleFactor(0.6)
                    .accessibilityIdentifier("edc-home-title")
                Spacer(minLength: 4)
                Button("Done") { dismiss() }
                    .buttonStyle(HeaderButtonStyle(tint: EDCScreen.fill(p?.colour ?? ""))).focusEffectDisabled()
                    .keyboardShortcut(.cancelAction).commandS { dismiss() }
                    .accessibilityIdentifier("edc-home-done")
            }
            .padding(16)
            KeyboardAwayScroll {
                VStack(alignment: .leading, spacing: 8) {
                    status(c, rows)
                    if !rows.isEmpty {
                        VStack(spacing: 0) {
                            ForEach(Array(rows.enumerated()), id: \.element.id) { n, r in
                                line(r, n, tint, onlyMissing)
                                if n < rows.count - 1 { Theme.line.frame(height: 1).padding(.leading, 36) }
                            }
                        }
                        .padding(.horizontal, 10)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: 1))
                    }
                    if onlyMissing || c.running {
                        Button("Check everything again") {
                            if c.running { model.change(named: "Check everything again") { $0.endEDCBack(id: pouchId) } }
                            anew = true; found = []
                        }
                            .buttonStyle(SmallOutlineButtonStyle(tint: tint)).focusEffectDisabled()
                            .accessibilityIdentifier("edc-home-anew")
                    }
                    if !c.left.isEmpty, !onlyMissing {
                        Text("Left behind last time, so not asked for: \(EDCLook.names(c.left)).")
                            .font(.system(.footnote)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("edc-home-left")
                    }
                    Text("These ticks are for coming home only; they do not pack anything and clear themselves after 6 hours. What is not back stays named on the pouch until you tick it.")
                        .font(.system(.footnote)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .onReceive(Timer.publish(every: 60, on: .main, in: .common).autoconnect()) { minute = $0 }
        .onAppear { if p == nil { dismiss() } }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("edc-home-page")
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 480)
        #endif
    }

    @ViewBuilder private func status(_ c: EDCComingHome, _ rows: [EDCComingHome.Row]) -> some View {
        if rows.isEmpty {
            Text("Nothing to look for in this pouch.").font(.system(.callout)).foregroundStyle(Theme.muted)
        } else if !c.missing.isEmpty {
            // Half-way through his check it is no alarm yet.
            Text("Not back\(c.running ? " yet" : ""): \(EDCLook.names(c.missing))").font(.system(.callout, weight: .semibold))
                .foregroundStyle(c.running ? Theme.ink : EDCLook.alarm)
                .fixedSize(horizontal: false, vertical: true).accessibilityIdentifier("edc-home-missing")
        } else if rows.allSatisfy(\.back) {
            HStack(spacing: 4) {
                IconMark(path: EDCMark.tick, size: 16, weight: 2.6)
                Text("Everything is back").font(.system(.callout, weight: .semibold))
            }
            .foregroundStyle(EDCLook.go)
            .accessibilityElement(children: .combine).accessibilityIdentifier("edc-home-all")
        } else {
            Text("Tick what is back in the pouch.").font(.system(.callout)).foregroundStyle(Theme.ink)
        }
    }

    private func line(_ r: EDCComingHome.Row, _ n: Int, _ tint: Color, _ onlyMissing: Bool) -> some View {
        Button {
            // Found again from an earlier check: done, its tick only shows it.
            if onlyMissing, r.back { return }
            if model.change(named: r.back ? "Not back" : "Back: \(r.item.name)", { $0.setEDCBack(id: pouchId, thingId: r.id, !r.back, anew: anew, today: Today.local) }),
               onlyMissing { found.append(r.id) }
        } label: {
            HStack(spacing: 8) {
                TickCircle(on: r.back, tint: tint).scaleEffect(1.15).frame(width: 28)
                Text(r.item.name).font(.system(.body, weight: .medium)).foregroundStyle(Theme.ink).multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .frame(minHeight: Metrics.row).contentShape(Rectangle())
        }
        .buttonStyle(.plain).focusEffectDisabled()
        .accessibilityIdentifier("edc-back-\(n)")
        .accessibilityLabel(r.back ? "\(r.item.name), back" : "\(r.item.name), not back")
        .accessibilityAddTraits(r.back ? .isSelected : [])
    }
}
