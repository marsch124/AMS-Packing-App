import SwiftUI
import PackingCore
import PackingLibrary

// Parts of the pouches' pages for the things in them (0.140, his picks 21, 22, 26, 39 and 46): his headings,
// single examples, used up, broken, best before.

// MARK: - Shared

extension View {
    /// The white field with its thin line, as on every EDC page.
    func edcCard(_ inside: CGFloat = 12) -> some View {
        padding(.horizontal, inside).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: 1))
    }
}

/// Cancel, the page's name, Save. Escape is Cancel on the Mac.
struct EDCEditBar: View {
    let title: String
    let id: String
    let tint: Color
    var fill: Color?
    let cancel: () -> Void
    let save: () -> Void
    var body: some View {
        HStack {
            Button("Cancel", action: cancel).buttonStyle(BarCancelStyle(tint: tint)).focusEffectDisabled()
                .keyboardShortcut(.cancelAction).accessibilityIdentifier("\(id)-cancel")
            Spacer()
            Text(title).font(.system(.headline)).foregroundStyle(Theme.ink).lineLimit(1).minimumScaleFactor(0.7)
            Spacer()
            Button("Save", action: save).buttonStyle(HeaderButtonStyle(tint: fill ?? tint)).focusEffectDisabled()
                .commandS(save).accessibilityIdentifier("\(id)-save")
        }
    }
}

/// The name of a page and its Done.
struct EDCDoneBar: View {
    let title: String
    let id: String
    let tint: Color
    var fill: Color?
    let done: () -> Void
    var body: some View {
        HStack(spacing: 8) {
            Text(title).font(.system(.title3, weight: .bold)).foregroundStyle(tint).lineLimit(1).minimumScaleFactor(0.6)
                .accessibilityIdentifier("\(id)-title")
            Spacer(minLength: 4)
            Button("Done", action: done).buttonStyle(HeaderButtonStyle(tint: fill ?? tint)).focusEffectDisabled()
                .keyboardShortcut(.cancelAction).commandS(done).accessibilityIdentifier("\(id)-done")
        }
        .padding(16)
    }
}

struct EDCField: View {
    let prompt: String
    @Binding var text: String
    let id: String
    var body: some View {
        TextField(prompt, text: $text).textFieldStyle(.plain).font(.system(.body)).foregroundStyle(Theme.ink)
            .padding(.horizontal, 10).frame(minHeight: Metrics.tap)
            .background(RoundedRectangle(cornerRadius: 8).fill(Theme.card))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.line, lineWidth: 1))
            .accessibilityIdentifier(id)
    }
}

/// Two or more side by side, all as wide.
struct EDCEven: ButtonStyle {
    let tint: Color
    var filled = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(.callout, weight: .semibold)).foregroundStyle(filled ? .white : tint)
            .lineLimit(1).minimumScaleFactor(0.75)
            .padding(.horizontal, 10).frame(maxWidth: .infinity, minHeight: Metrics.compact)
            .background(Capsule().fill(filled ? tint : tint.opacity(0.10)))
            .overlay(Capsule().stroke(tint.opacity(filled ? 0 : 0.6), lineWidth: 1))
            .opacity(configuration.isPressed ? 0.6 : 1).contentShape(Capsule())
    }
}

// MARK: - His headings on the pouch's page (22)

/// The lines of a pouch under his headings. One with nothing left to do under it turns green and folds, as in a
/// grab list; a tap opens it, and it stays open. A broken thing is not right: it never folds away.
struct EDCGroupedRows<Line: View>: View {
    let groups: [EDCGroup]
    /// Every line of the pouch, each with its number.
    let all: [EDCRow]
    let onlyMissing: Bool
    @ViewBuilder let line: (Int, EDCRow) -> Line
    @State private var folded: Set<String> = []
    @State private var settledNow: Set<String> = []
    @Environment(\.colorScheme) private var scheme

    private struct Part: Identifiable { let id: String; let head: EDCHead?; let all: [(offset: Int, element: EDCRow)]; let shown: [(offset: Int, element: EDCRow)] }
    private var parts: [Part] {
        let rows = Dictionary(all.enumerated().map { ($1.id, ($0, $1)) }, uniquingKeysWith: { a, _ in a })
        return groups.map { g in
            let mine = g.things.compactMap { rows[$0] }.map { (offset: $0.0, element: $0.1) }
            return Part(id: g.id, head: g.head, all: mine, shown: mine.filter { !onlyMissing || $0.element.waits })
        }
        .filter { !$0.shown.isEmpty }                       // a heading with nothing under it is in Edit only
    }

    var body: some View {
        let parts = parts
        let settled = Set(parts.filter { $0.head != nil && !$0.all.contains { $0.element.waits || !$0.element.out.isEmpty } }.map(\.id))
        VStack(spacing: 0) {
            ForEach(Array(parts.enumerated()), id: \.element.id) { n, p in
                if let h = p.head { heading(h, p, n, settled.contains(p.id)) }
                if p.head == nil || !folded.contains(p.id) {
                    ForEach(p.shown, id: \.element.id) { k, r in
                        line(k, r)
                        if r.id != p.shown.last?.element.id { Theme.line.frame(height: 1).padding(.leading, 40) }
                    }
                }
            }
        }
        .onAppear { folded = settled; settledNow = settled }
        .onChange(of: settled) { was, now in
            settledNow = now
            let new = now.subtracting(was)          // one he opened by hand stays open
            withAnimation(.easeInOut(duration: 0.3)) { folded.formIntersection(now) }
            // First the tick lands, then it folds.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                withAnimation(.easeInOut(duration: 0.3)) { folded.formUnion(new.intersection(settledNow)) }
            }
        }
    }

    private func heading(_ h: EDCHead, _ p: Part, _ n: Int, _ settled: Bool) -> some View {
        let asked = p.all.filter { !$0.element.aside }
        let done = settled && !asked.isEmpty, shut = folded.contains(p.id)
        return Button {
            guard settled else { return }
            withAnimation(.easeInOut(duration: 0.3)) { if shut { folded.remove(p.id) } else { folded.insert(p.id) } }
        } label: {
            HStack(spacing: 6) {
                Text(h.words).font(.system(.subheadline, weight: .semibold))
                    .foregroundStyle(done ? GroupProgressMark.words(scheme) : Theme.muted).lineLimit(1)
                if !asked.isEmpty { GroupProgressMark(packed: asked.filter { !$0.element.waits && $0.element.out.isEmpty }.count, total: asked.count, id: "edc-head-\(n)-progress", word: "right") }
                Spacer(minLength: 0)
                if settled { IconMark(path: shut ? "M6 9l6 6 6-6" : "M6 15l6-6 6 6", size: 16).foregroundStyle(Theme.muted) }
            }
            .padding(.top, n == 0 || shut ? 7 : 10).padding(.bottom, shut ? 7 : 3).contentShape(Rectangle())
        }
        .buttonStyle(.plain).focusEffectDisabled()
        .overlay(alignment: .top) { if n > 0 { Theme.line.frame(height: 1) } }
        .accessibilityIdentifier("edc-head-\(n)")
        .accessibilityLabel(h.words)
        .accessibilityAddTraits(.isHeader)
        .accessibilityHint(settled ? (shut ? "Everything is right, folded. Tap to open." : "Everything is right. Tap to fold.") : "")
    }
}

/// Edit's last line: a new heading, dragged to its place afterwards.
struct EDCNewHeading: View {
    @Binding var words: String
    let tint: Color
    let add: (String) -> Void
    @State private var needs = ""
    var body: some View {
        HStack(spacing: 8) {
            EDCField(prompt: "A new heading", text: $words, id: "edc-edit-heading-name").onSubmit(press)
            Button(action: press) { FieldButtonLabel(title: "Add", tint: tint) }
                .buttonStyle(.plain).focusEffectDisabled().accessibilityIdentifier("edc-edit-heading-add")
        }
        .needsLine($needs, typed: words, id: "edc-edit-heading-needs")
    }
    private func press() {
        let w = jsTrim(words)
        guard !w.isEmpty else { needs = "Type the heading first."; return }
        add(w); words = ""
    }
}

// MARK: - A thing's line: the rarer facts and its menu

/// Broken, on To buy, best before: under a thing's name, only when there is something to say.
struct EDCThingNotes: View {
    let thing: Item
    let broken: String
    var lent = ""
    let quiet: Bool
    @EnvironmentObject var model: LibraryModel
    var body: some View {
        if !broken.isEmpty { Text(broken).font(.system(.footnote, weight: .semibold)).foregroundStyle(Theme.ink).multilineTextAlignment(.leading) }
        if !lent.isEmpty { Text(lent).font(.system(.footnote, weight: .semibold)).foregroundStyle(Theme.ink).multilineTextAlignment(.leading) }
        if model.library.isOnToBuy(thing) { Text("On To buy").font(.system(.footnote, weight: .semibold)).foregroundStyle(Theme.ink) }
        let soon = Library.dateSoon(thing, today: Today.local)
        if !soon.isEmpty, broken.isEmpty, lent.isEmpty, !quiet { Text(soon).font(.system(.footnote, weight: .semibold)).foregroundStyle(EDCLook.care) }
    }
}

extension View {
    /// Held on the iPhone, right-clicked on the Mac.
    func edcRowMenu(_ r: EDCRow, model: LibraryModel, lend: @escaping () -> Void, broken: @escaping () -> Void) -> some View {
        contextMenu {
            if model.library.isOnToBuy(r.item) {
                Button("On To buy already") {}.disabled(true)
            } else {
                Button(r.broken.isEmpty ? "Used up: put on To buy" : "Put a replacement on To buy") {
                    model.change(named: "\(r.item.name) on To buy") { $0.putOnToBuy(thingId: r.id) }
                }
                .accessibilityIdentifier("edc-menu-usedup")
            }
            if r.lent.isEmpty { Button("Lent out\u{2026}", action: lend).accessibilityIdentifier("edc-menu-lend") }
            else { Button("Back home") { model.change(named: "Back home") { $0.lentIsBack(thingId: r.id, today: Today.local) } }.accessibilityIdentifier("edc-menu-lentback") }
            if r.broken.isEmpty { Button("Broken\u{2026}", action: broken).accessibilityIdentifier("edc-menu-broken") }
            else { Button("Fixed") { model.change(named: "Fixed") { $0.setFixed(thingId: r.id, today: Today.local) } }.accessibilityIdentifier("edc-menu-fixed") }
        }
    }
}

/// On a thing's page: used up, broken, fixed.
struct EDCThingState: View {
    let thing: Item
    @EnvironmentObject var model: LibraryModel
    @State private var breaking = false
    @State private var lending = false
    var body: some View {
        let lent = Library.lentLine(thing)
        let broken = Library.brokenWords(thing), listed = model.library.isOnToBuy(thing), tint = AppSection.home.color
        Text("Used up, broken or lent out").font(.system(.headline)).foregroundStyle(tint).padding(.top, 4)
        VStack(alignment: .leading, spacing: 6) {
            if !broken.isEmpty {
                Text("\(broken)\(since). No pouch asks for it until it is fixed.").font(.system(.callout)).foregroundStyle(Theme.ink)
                    .fixedSize(horizontal: false, vertical: true).accessibilityIdentifier("edc-broken-words")
            }
            if !lent.isEmpty {
                HStack(spacing: 8) {
                    Text("\(lent). No pouch asks for it until it is back.").font(.system(.callout)).foregroundStyle(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true).accessibilityIdentifier("edc-lent-words")
                    Spacer(minLength: 4)
                    Button("Back home") { model.change(named: "Back home") { $0.lentIsBack(thingId: thing.id, today: Today.local) } }
                        .buttonStyle(HeaderButtonStyle(tint: EDCLook.goFill)).focusEffectDisabled().accessibilityIdentifier("edc-lent-back")
                }
            }
            HStack(spacing: 8) {
                if listed {
                    Text("On To buy").font(.system(.callout, weight: .semibold)).foregroundStyle(tint)
                        .frame(maxWidth: .infinity, minHeight: Metrics.compact).accessibilityIdentifier("edc-on-tobuy")
                } else {
                    Button(broken.isEmpty ? "Used up" : "Buy a new one") { model.change(named: "\(thing.name) on To buy") { $0.putOnToBuy(thingId: thing.id) } }
                        .buttonStyle(EDCEven(tint: tint)).focusEffectDisabled().accessibilityIdentifier("edc-usedup")
                }
                if broken.isEmpty {
                    Button("Broken") { breaking = true }.buttonStyle(EDCEven(tint: tint)).focusEffectDisabled().accessibilityIdentifier("edc-broken")
                    if lent.isEmpty { Button("Lend") { lending = true }.buttonStyle(EDCEven(tint: tint)).focusEffectDisabled().accessibilityIdentifier("edc-lend") }
                } else {
                    Button("Fixed") { model.change(named: "Fixed") { $0.setFixed(thingId: thing.id, today: Today.local) } }
                        .buttonStyle(EDCEven(tint: EDCLook.goFill, filled: true)).focusEffectDisabled().accessibilityIdentifier("edc-fixed")
                }
            }
            if broken.isEmpty || !listed {
                Text(broken.isEmpty ? (listed ? "" : "Used up puts it on To buy. ") + (lent.isEmpty ? "Broken and lent out take it out of the check." : "Broken takes it out of the check.") : "Buy a new one puts it on To buy.")
                    .font(.system(.footnote)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.vertical, 8).edcCard()
        .sheet(isPresented: $breaking) { EDCBrokenScreen(thingId: thing.id).environmentObject(model) }
        .sheet(isPresented: $lending) { EDCLendScreen(thingId: thing.id).environmentObject(model) }
    }
    private var since: String { let d = Library.brokenDay(thing); return d.isEmpty ? "" : ", since \(Library.dayWords(d))" }
}

/// What is broken, in a word.
struct EDCBrokenScreen: View {
    let thingId: String
    var saved: () -> Void = {}
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    @State private var words = ""
    @State private var problem = ""
    var body: some View {
        let name = model.library.items.first { $0.id == thingId }?.name ?? ""
        VStack(alignment: .leading, spacing: 10) {
            EDCEditBar(title: "Broken: \(name)", id: "edc-broken", tint: AppSection.home.color, cancel: { dismiss() }, save: save)
                .needsLine($problem, typed: words, id: "edc-broken-problem")
            EDCField(prompt: "What is broken? For example: the zip", text: $words, id: "edc-broken-what").onSubmit(save)
            Text("It stays on the list of its pouches. The check leaves it out until you say it is fixed.")
                .font(.system(.footnote)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(16).background(Theme.bg.ignoresSafeArea())
        .asksBeforeDiscarding(!words.isEmpty) { dismiss() }
        .accessibilityElement(children: .contain).accessibilityIdentifier("edc-broken-page")
        #if os(iOS)
        .presentationDetents([.medium, .large])
        #else
        .frame(minWidth: 420, minHeight: 200)
        #endif
    }
    private func save() {
        if model.change(named: "Broken", { $0.setBroken(thingId: thingId, words: words, today: Today.local) }) { saved(); dismiss() } else { problem = "Not saved. Try again." }
    }
}

// MARK: - Best before (39)

struct EDCDateScreen: View {
    let thingId: String
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    @State private var date = ""
    @State private var start: String?
    @State private var problem = ""
    var body: some View {
        let name = model.library.items.first { $0.id == thingId }?.name ?? ""
        VStack(alignment: .leading, spacing: 10) {
            EDCEditBar(title: "Best before", id: "edc-date", tint: EDCLook.care, fill: EDCLook.careFill, cancel: { dismiss() }, save: save)
                .needsLine($problem, typed: date, id: "edc-date-problem")
            HStack(spacing: 10) {
                Text(name).font(.system(.body, weight: .medium)).foregroundStyle(Theme.ink).lineLimit(2)
                Spacer(minLength: 8)
                if date.isEmpty {
                    Text("No date").font(.system(.callout)).foregroundStyle(Theme.muted)
                } else {
                    DatePicker("", selection: Binding(get: { Library.ymdDay(date) ?? Date() }, set: { date = Library.ymd($0) }), displayedComponents: .date)
                        .labelsHidden().datePickerStyle(.compact).fixedSize().accessibilityIdentifier("edc-date-pick")
                }
            }
            .frame(minHeight: Metrics.row).edcCard()
            FlowRow(spacing: 6) {
                ForEach(Array([(0, "Pick a day"), (3, "In 3 months"), (6, "In 6 months"), (12, "In a year"), (24, "In 2 years")].enumerated()), id: \.offset) { n, c in
                    Button(c.1) { date = c.0 == 0 ? (date.isEmpty ? Today.local : date) : Library.ymd(Calendar.current.date(byAdding: .month, value: c.0, to: Library.ymdDay(Today.local) ?? Date()) ?? Date()) }
                        .buttonStyle(SmallOutlineButtonStyle(tint: EDCLook.care)).focusEffectDisabled().accessibilityIdentifier("edc-date-\(n)")
                }
                if !date.isEmpty {
                    Button("No date") { date = "" }.buttonStyle(SmallOutlineButtonStyle(tint: Theme.muted)).focusEffectDisabled().accessibilityIdentifier("edc-date-none")
                }
            }
            Text("The pouch says it a month before. Once the date is over, the pouch is not ready. It is the same date as Valid until on its page.")
                .font(.system(.footnote)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(16).background(Theme.bg.ignoresSafeArea())
        .onAppear { if start == nil { date = model.library.items.first { $0.id == thingId }?.expiry ?? ""; start = date } }
        .asksBeforeDiscarding(start != nil && date != start) { dismiss() }
        .accessibilityElement(children: .contain).accessibilityIdentifier("edc-date-page")
        #if os(iOS)
        .presentationDetents([.medium, .large])
        #else
        .frame(minWidth: 460, minHeight: 260)
        #endif
    }
    private func save() {
        guard date != start else { dismiss(); return }
        if model.change(named: "Best before", { $0.setBestBefore(thingId: thingId, date, today: Today.local) }) { dismiss() } else { problem = "Not saved. Try again." }
    }
}

// MARK: - Single examples, on the Add page (21)

struct EDCExamplePicks: View {
    let pouchId: String
    let query: String
    let tint: Color
    let added: (String) -> Void
    let failed: () -> Void
    @EnvironmentObject var model: LibraryModel
    var body: some View {
        let list = model.library.edcExampleChoices(id: pouchId, matching: query)
        if !list.isEmpty {
            title("Examples")
            ForEach(Array(list.enumerated()), id: \.element.example.name) { n, c in
                Button {
                    var ok = false
                    let kept = model.change(named: "Add \(c.example.name)") { ok = $0.addEDCExample(id: pouchId, name: c.example.name, today: Today.local, picture: EDCLook.example) }
                    if kept, ok { added(c.example.name) } else { failed() }
                } label: {
                    HStack(spacing: 8) {
                        IconMark(path: EDCMark.plus, size: 20).foregroundStyle(tint)
                        if let p = EDCExamplePicture.image(c.example.picture) {
                            Image(decorative: p, scale: 1).resizable().scaledToFill().frame(width: 34, height: 34).clipShape(RoundedRectangle(cornerRadius: 6))
                        }
                        Text(c.example.name).font(.system(.body)).foregroundStyle(Theme.ink).lineLimit(1)
                        Spacer(minLength: 0)
                        if c.mine { Text("you have it").font(.system(.footnote)).foregroundStyle(Theme.muted) }
                    }
                    .padding(.vertical, 3).frame(minHeight: Metrics.row).contentShape(Rectangle())
                }
                .buttonStyle(.plain).focusEffectDisabled()
                .overlay(alignment: .bottom) { Theme.line.frame(height: 1) }
                .accessibilityIdentifier("edc-example-pick-\(n)")
            }
            title("Your things")
        }
    }
    private func title(_ words: String) -> some View {
        Text(words).font(.system(.headline)).foregroundStyle(tint).frame(maxWidth: .infinity, alignment: .leading).padding(.top, 8).padding(.bottom, 2)
    }
}

@MainActor enum EDCExamplePicture {
    private static var made: [String: CGImage] = [:]
    static func image(_ picture: String) -> CGImage? {
        if let hit = made[picture] { return hit }
        guard let data = EDCLook.example("thing-\(picture)"), let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let small = CGImageSourceCreateThumbnailAtIndex(source, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: 120] as CFDictionary)
        made[picture] = small
        return small
    }
}
