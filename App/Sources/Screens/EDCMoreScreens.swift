import SwiftUI
import PackingCore
import PackingLibrary

// Pouches, 0.145 (his picks 15, 16, 19, 20 and 21 of 30 Dec 2026): lent out, the surprise test, the what-if cards,
// the sticker that opens a pouch, and the check by voice.

enum MoreLook {
    static let ifTint = Color(light: 0x806200, dark: 0xe3bf4d), ifFill = Color(hex: 0x806200)
    static let testTint = Color(light: 0x7a4a21, dark: 0xd8a878), testFill = Color(hex: 0x7a4a21)
    static let voice = AppSection.events.color
    static let dice = "M5.5 4.5h13a1 1 0 0 1 1 1v13a1 1 0 0 1-1 1h-13a1 1 0 0 1-1-1v-13a1 1 0 0 1 1-1Z M8.7 8.7h.1 M12 12h.1 M15.3 15.3h.1"
    static let sticker = "M12 12h.1 M8.8 8.8a4.5 4.5 0 0 0 0 6.4 M15.2 8.8a4.5 4.5 0 0 1 0 6.4 M6 6a8.5 8.5 0 0 0 0 12 M18 6a8.5 8.5 0 0 1 0 12"
}

/// A button on Home with its page. A label scanned or a reminder tapped while it is up: Home closes it first.
private struct HomeDoor<Page: View>: ViewModifier {
    @Binding var open: Bool
    @ViewBuilder let page: () -> Page
    @State private var key = UUID()
    func body(content: Content) -> some View {
        content.sheet(isPresented: $open, content: page)
            .onChange(of: open) { _, now in if now { RootPages.opened(key) { open = false } } else { RootPages.closed(key) } }
    }
}

// MARK: - Lent out (20)

struct EDCLendScreen: View {
    let thingId: String
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    @State private var to = ""
    @State private var day = Date()
    @State private var problem = ""
    var body: some View {
        let tint = AppSection.home.color, name = model.library.items.first { $0.id == thingId }?.name ?? "", names = model.library.lentToNames()
        VStack(alignment: .leading, spacing: 10) {
            EDCEditBar(title: "Lend: \(name)", id: "edc-lend", tint: tint, cancel: { dismiss() }, save: save)
                .needsLine($problem, typed: to, id: "edc-lend-problem")
            EDCField(prompt: "Who has it?", text: $to, id: "edc-lend-to").onSubmit(save)
            if !names.isEmpty {
                FlowRow(spacing: 6) {
                    ForEach(Array(names.prefix(8).enumerated()), id: \.offset) { n, name in
                        Button(name) { to = name }.buttonStyle(SmallOutlineButtonStyle(tint: tint)).focusEffectDisabled().accessibilityIdentifier("edc-lend-name-\(n)")
                    }
                }
            }
            HStack {
                Text("Since").font(.system(.body)).foregroundStyle(Theme.ink)
                Spacer()
                DatePicker("", selection: $day, in: ...Date(), displayedComponents: .date).labelsHidden().tint(tint).accessibilityIdentifier("edc-lend-day")
            }
            .frame(minHeight: Metrics.row).edcCard()
            Text("No pouch asks for it until it is back. A reminder comes every three weeks.")
                .font(.system(.footnote)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(16).background(Theme.bg.ignoresSafeArea())
        .asksBeforeDiscarding(!to.isEmpty) { dismiss() }
        .accessibilityElement(children: .contain).accessibilityIdentifier("edc-lend-page")
        #if os(iOS)
        .presentationDetents([.medium, .large])
        #else
        .frame(minWidth: 420, minHeight: 260)
        #endif
    }
    private func save() {
        guard !jsTrim(to).isEmpty else { problem = "Say who has it first."; return }
        if model.change(named: "Lend it", { $0.lendFromEDC(thingId: thingId, to: to, on: Library.ymd(day), today: Today.local) }) { dismiss() } else { problem = "Not saved. Try again." }
    }
}

// MARK: - Surprise test (19)

/// On Home while there is one to answer this month.
struct SurpriseDoor: View {
    @EnvironmentObject var model: LibraryModel
    @State private var open = false
    var body: some View {
        let waiting = model.library.surpriseWaiting(today: Today.local)
        Group {
            if waiting > 0 {
                Button { open = true } label: {
                    HStack(spacing: 6) { IconMark(path: MoreLook.dice, size: 20).frame(height: EDCLook.pill); Text("Surprise test: \(waiting)") }
                }
                .accessibilityLabel(waiting == 1 ? "Surprise test: 1 thing" : "Surprise test: \(waiting) things")
                .buttonStyle(SmallOutlineButtonStyle(tint: MoreLook.testTint)).focusEffectDisabled().accessibilityIdentifier("edc-surprise")
            } else { Color.clear.frame(width: 0, height: 0) }
        }
        .modifier(HomeDoor(open: $open) { SurpriseScreen().environmentObject(model) })
    }
}

struct SurpriseScreen: View {
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    @State private var breaking: Opened?
    private struct Opened: Identifiable { let id: String }
    var body: some View {
        let list = model.library.surpriseTest(today: Today.local), tint = MoreLook.testTint
        VStack(spacing: 0) {
            EDCDoneBar(title: "Surprise test", id: "surprise", tint: tint, fill: MoreLook.testFill) { dismiss() }
            KeyboardAwayScroll {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Fetch these and try them. Next month it picks others.").font(.system(.callout)).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true)
                    if list.isEmpty {
                        Text("Nothing to test: your pouches hold no things of your own.").font(.system(.callout)).foregroundStyle(Theme.muted)
                    }
                    ForEach(Array(list.enumerated()), id: \.element.id) { n, t in card(t, n) }
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 16).padding(.bottom, 24)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        // Said broken there: that is its answer. Cancelled: it still waits.
        .sheet(item: $breaking, onDismiss: nil) { b in
            EDCBrokenScreen(thingId: b.id) { answer(b.id, .broken) }.environmentObject(model)
        }
        .accessibilityElement(children: .contain).accessibilityIdentifier("surprise-page")
        #if os(macOS)
        .frame(minWidth: 480, minHeight: 480)
        #endif
    }

    private func card(_ t: SurpriseThing, _ n: Int) -> some View {
        let tint = MoreLook.testTint
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                if !photoRefs(t.item).isEmpty { ThingPhotoThumb(item: t.item, id: "surprise-photo-\(n)", big: true) {} }
                VStack(alignment: .leading, spacing: 0) {
                    Text(t.item.name).font(.system(.headline)).foregroundStyle(tint)
                    Text(t.pouch + (t.last.isEmpty ? "" : " \u{00B7} last tested \(Library.dayWords(t.last))")).font(.system(.footnote)).foregroundStyle(Theme.muted)
                }
                Spacer(minLength: 0)
            }
            Text(t.question).font(.system(.body)).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true).accessibilityIdentifier("surprise-ask-\(n)")
            if let a = t.answer {
                HStack(spacing: 6) {
                    if a == .works { IconMark(path: EDCMark.tick, size: 18, weight: 2.4).foregroundStyle(EDCLook.go) }
                    Text(a == .works ? "It works" : a == .broken ? (Library.brokenWords(t.item).isEmpty ? "Was broken, fixed" : Library.brokenWords(t.item)) : "Not this month")
                        .font(.system(.callout, weight: .semibold)).foregroundStyle(a == .works ? EDCLook.go : Theme.ink).accessibilityIdentifier("surprise-said-\(n)")
                    Spacer(minLength: 4)
                    // Broken is undone with Fixed, on its own page: never by a second tap here.
                    if a != .broken { Button("Change") { answer(t.id, nil) }.buttonStyle(SmallOutlineButtonStyle(tint: tint)).focusEffectDisabled().accessibilityIdentifier("surprise-change-\(n)") }
                }
            } else {
                HStack(spacing: 8) {
                    Button("Yes") { answer(t.id, .works) }.buttonStyle(EDCEven(tint: EDCLook.goFill, filled: true)).focusEffectDisabled().accessibilityIdentifier("surprise-yes-\(n)")
                    Button("Broken") { breaking = Opened(id: t.id) }.buttonStyle(EDCEven(tint: tint)).focusEffectDisabled().accessibilityIdentifier("surprise-broken-\(n)")
                    Button("Not now") { answer(t.id, .later) }.buttonStyle(EDCEven(tint: tint)).focusEffectDisabled().accessibilityIdentifier("surprise-later-\(n)")
                }
            }
        }
        .padding(.vertical, 10).edcCard()
    }
    private func answer(_ id: String, _ a: SurpriseThing.Answer?) { model.change(named: "Surprise test") { $0.answerSurprise(thingId: id, a, today: Today.local) } }
}

// MARK: - What if (21)

struct WhatIfDoor: View {
    @EnvironmentObject var model: LibraryModel
    @State private var open = false
    var body: some View {
        Button { open = true } label: { Text("What if\u{2026}").frame(minHeight: EDCLook.pill) }
            .buttonStyle(SmallOutlineButtonStyle(tint: MoreLook.ifTint)).focusEffectDisabled().accessibilityIdentifier("edc-whatif")
            .modifier(HomeDoor(open: $open) { WhatIfScreen().environmentObject(model) })
    }
}

struct WhatIfScreen: View {
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    @State private var opened: Set<String> = []
    @State private var editing: WhatIfCard?
    @State private var thing: Opened?
    private struct Opened: Identifiable { let id: String }
    var body: some View {
        let tint = MoreLook.ifTint, cards = model.library.whatIfCards()
        VStack(spacing: 0) {
            EDCDoneBar(title: "What if\u{2026}", id: "whatif", tint: tint, fill: MoreLook.ifFill) { dismiss() }
            KeyboardAwayScroll {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(Array(cards.enumerated()), id: \.element.id) { n, c in card(c, n) }
                    HStack(spacing: 8) {
                        Button { editing = WhatIfCard(id: "", title: "", steps: []) } label: { HStack(spacing: 6) { IconMark(path: EDCMark.plus, size: 18, weight: 2.2); Text("New card") } }
                            .buttonStyle(SmallOutlineButtonStyle(tint: tint)).focusEffectDisabled().accessibilityIdentifier("whatif-new")
                        if model.library.whatIfRemoved > 0 {
                            Button("Bring back the ready ones") { model.change(named: "Bring back the ready cards") { $0.bringBackWhatIfs() } }
                                .buttonStyle(SmallOutlineButtonStyle(tint: tint)).focusEffectDisabled().accessibilityIdentifier("whatif-back")
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 16).padding(.bottom, 24)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .sheet(item: $editing) { WhatIfEditScreen(card: $0).environmentObject(model) }
        .sheet(item: $thing) { EDCThingScreen(thingId: $0.id, pouchId: "").environmentObject(model) }
        .accessibilityElement(children: .contain).accessibilityIdentifier("whatif-page")
        #if os(macOS)
        .frame(minWidth: 500, minHeight: 560)
        #endif
    }

    private func card(_ c: WhatIfCard, _ n: Int) -> some View {
        let tint = MoreLook.ifTint, on = opened.contains(c.id)
        return VStack(alignment: .leading, spacing: 6) {
            Button { withAnimation(.easeInOut(duration: 0.2)) { if on { opened.remove(c.id) } else { opened.insert(c.id) } } } label: {
                HStack(spacing: 8) {
                    Text(c.title).font(.system(.headline)).foregroundStyle(tint).multilineTextAlignment(.leading)
                    Spacer(minLength: 4)
                    IconMark(path: on ? "M6 15l6-6 6 6" : "M6 9l6 6 6-6", size: 18).foregroundStyle(tint)
                }
                .frame(minHeight: Metrics.row).contentShape(Rectangle())
            }
            .buttonStyle(.plain).focusEffectDisabled().accessibilityIdentifier("whatif-\(n)").accessibilityValue(on ? "Open" : "Closed")
            if on {
                ForEach(Array(c.steps.enumerated()), id: \.offset) { k, s in
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text("\(k + 1)").font(.system(.footnote, weight: .bold)).foregroundStyle(.white).frame(width: 20, height: 20).background(Circle().fill(MoreLook.ifFill))
                        Text(s).font(.system(.callout)).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true)
                    }
                    .accessibilityElement(children: .combine)
                }
                let help = model.library.whatIfHelp(c)
                Text("What helps").font(.system(.subheadline, weight: .semibold)).foregroundStyle(EDCLook.go).padding(.top, 4)
                if help.isEmpty {
                    Text("Nothing in your pouches yet. Edit chooses the things.").font(.system(.footnote)).foregroundStyle(Theme.muted).accessibilityIdentifier("whatif-nothing-\(n)")
                }
                ForEach(Array(help.enumerated()), id: \.element.id) { k, h in
                    Button { thing = Opened(id: h.id) } label: {
                        HStack(spacing: 8) {
                            VStack(alignment: .leading, spacing: 0) {
                                Text(h.item.name).font(.system(.callout, weight: .semibold)).foregroundStyle(h.out.isEmpty ? Theme.ink : Theme.muted)
                                Text(h.out.isEmpty ? h.place : h.out).font(.system(.footnote)).foregroundStyle(Theme.muted)
                            }
                            .multilineTextAlignment(.leading)
                            Spacer(minLength: 4)
                            IconMark(path: EDCMark.chevron, size: 16).foregroundStyle(Theme.faint)
                        }
                        .frame(minHeight: Metrics.row).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain).focusEffectDisabled().accessibilityIdentifier("whatif-\(n)-thing-\(k)")
                }
                HStack { Spacer(); Button("Edit") { editing = c }.buttonStyle(SmallOutlineButtonStyle(tint: tint)).focusEffectDisabled().accessibilityIdentifier("whatif-edit-\(n)") }
            }
        }
        .padding(.vertical, 6).edcCard()
    }
}

struct WhatIfEditScreen: View {
    let card: WhatIfCard
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var steps = ""
    @State private var things: Set<String> = []
    @State private var start: [String]?
    @State private var startThings: Set<String> = []
    /// What is typed to find one of the pouches' things (0.149).
    @State private var find = ""
    @State private var problem = ""
    @State private var asking = false
    var body: some View {
        let tint = MoreLook.ifTint
        VStack(spacing: 0) {
            EDCEditBar(title: card.id.isEmpty ? "New card" : "Edit the card", id: "whatif-edit", tint: tint, fill: MoreLook.ifFill, cancel: { dismiss() }, save: save)
                .needsLine($problem, typed: title + steps, id: "whatif-edit-problem").padding(16)
            KeyboardAwayScroll {
                VStack(alignment: .leading, spacing: 8) {
                    EDCField(prompt: "What if\u{2026}", text: $title, id: "whatif-edit-title")
                    Text("What to do, one step on each line").font(.system(.subheadline, weight: .semibold)).foregroundStyle(tint).padding(.top, 4)
                    TextEditor(text: $steps).font(.system(.body)).scrollContentBackground(.hidden).frame(minHeight: 170)
                        .padding(8).background(RoundedRectangle(cornerRadius: 10).fill(Theme.card)).overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.line, lineWidth: 1))
                        .accessibilityIdentifier("whatif-edit-steps")
                    Text("What helps").font(.system(.subheadline, weight: .semibold)).foregroundStyle(EDCLook.go).padding(.top, 4)
                    let pouches = model.library.edcPouches(), known = Dictionary(model.library.items.filter { !$0.retired }.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
                    let inside = pouches.flatMap { $0.contents.compactMap { known[$0]?.name } }
                    if PickRows.field(inside.count, find) { PickSearchField(text: $find, id: "whatif-search") }
                    if PickRows.searching(find), PickRows.order(find, inside).isEmpty { PickNothing(typed: find, id: "whatif-nothing") }
                    ForEach(Array(pouches.enumerated()), id: \.element.id) { n, p in pouch(p, n, p.contents.compactMap { known[$0] }) }
                    if !card.id.isEmpty { remove.padding(.top, 12) }
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 16).padding(.bottom, 24)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .onAppear {
            guard start == nil else { return }
            title = card.title; steps = card.steps.joined(separator: "\n"); start = [title, steps]
            things = Set(card.things ?? model.library.whatIfHelp(card).map(\.id)); startThings = things
        }
        .asksBeforeDiscarding(start != nil && ([title, steps] != start || things != startThings)) { dismiss() }
        .accessibilityElement(children: .contain).accessibilityIdentifier("whatif-edit-page")
        #if os(macOS)
        .frame(minWidth: 480, minHeight: 600)
        #endif
    }

    /// A pouch and what is in it now.
    @ViewBuilder private func pouch(_ p: EDCPouch, _ n: Int, _ list: [Item]) -> some View {
        let found = PickRows.order(find, list.map(\.name))
        if !found.isEmpty {
            Text(p.name).font(.system(.footnote, weight: .semibold)).foregroundStyle(EDCLook.tint(p.colour)).padding(.top, 2)
            FlowRow(spacing: 6) {
                ForEach(found.map { (k: $0, it: list[$0]) }, id: \.it.id) { k, it in
                    let on = things.contains(it.id)
                    Button { if on { things.remove(it.id) } else { things.insert(it.id) } } label: {
                        HStack(spacing: 4) { if on { IconMark(path: EDCMark.tick, size: 14, weight: 2.6) }; Text(it.name).lineLimit(1) }
                    }
                    .buttonStyle(SmallOutlineButtonStyle(tint: on ? EDCLook.go : Theme.muted)).focusEffectDisabled()
                    .accessibilityAddTraits(on ? .isSelected : []).accessibilityIdentifier("whatif-pick-\(n)-\(k)")
                }
            }
        }
    }

    @ViewBuilder private var remove: some View {
        if asking {
            HStack(spacing: 8) {
                Text("Remove this card?").font(.system(.callout, weight: .semibold)).foregroundStyle(Theme.ink)
                Spacer(minLength: 4)
                Button("Keep") { asking = false }.buttonStyle(SmallOutlineButtonStyle(tint: MoreLook.ifTint)).focusEffectDisabled()
                Button("Remove") { if model.change(named: "Remove a card", { $0.removeWhatIf(card.id) }) { dismiss() } else { problem = "Not removed. Try again." } }
                    .buttonStyle(HeaderButtonStyle(tint: AppSection.actions.color)).focusEffectDisabled().accessibilityIdentifier("whatif-remove-yes")
            }
        } else { SmallDeleteButton(title: "Remove the card", id: "whatif-remove") { asking = true } }
    }

    private func save() {
        guard card.id.isEmpty || [title, steps] != start || things != startThings else { dismiss(); return }
        // The things stay a matter of their names until he chooses himself.
        let chosen = things != startThings || card.things != nil ? things.sorted() : nil
        var said = ""
        let new = WhatIfCard(id: card.id, title: title, steps: steps.components(separatedBy: .newlines), things: chosen)
        let ok = model.change(named: "Edit a card") { said = $0.saveWhatIf(new) }
        if said.isEmpty, ok { dismiss() } else { problem = said.isEmpty ? "Not saved. Try again." : said }
    }
}

#if os(iOS)
// MARK: - Touch the pouch (15)

/// A sticker read by the iPhone starts an automation of Shortcuts, and that opens the pouch: made once, by him.
struct TouchPouchScreen: View {
    let pouch: String
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    var body: some View {
        let tint = MoreLook.testTint
        let steps = ["Put an NFC sticker in or on the pouch. Any sticker sold as NTAG213 or NTAG215 will do.", "Open Shortcuts, tap Automation below, then + above.",
                     "Choose NFC, tap Scan, hold the top of the iPhone to the sticker, and call it \u{201C}\(pouch)\u{201D}.", "Choose Run Immediately, then Next.",
                     "Search for \u{201C}Check a pouch\u{201D}, choose it, tap Pouch and take \u{201C}\(pouch)\u{201D}.", "Tap Done. From now on, hold the iPhone to the sticker and the check opens."]
        VStack(spacing: 0) {
            EDCDoneBar(title: "Touch the pouch", id: "touch", tint: tint, fill: MoreLook.testFill) { dismiss() }
            KeyboardAwayScroll {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 10) {
                        IconMark(path: MoreLook.sticker, size: 34).foregroundStyle(tint)
                        Text("Hold the iPhone to a small sticker, and this pouch\u{2019}s check opens. You set it up once, in about two minutes.").font(.system(.callout)).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true)
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(Array(steps.enumerated()), id: \.offset) { n, s in
                            HStack(alignment: .firstTextBaseline, spacing: 10) {
                                Text("\(n + 1)").font(.system(.footnote, weight: .bold)).foregroundStyle(.white).frame(width: 20, height: 20).background(Circle().fill(MoreLook.testFill))
                                Text(s).font(.system(.callout)).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true)
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }
                    .padding(.vertical, 10).edcCard()
                    Button("Open Shortcuts") { if let u = URL(string: "shortcuts://") { openURL(u) } }
                        .buttonStyle(HeaderButtonStyle(tint: MoreLook.testFill)).focusEffectDisabled().accessibilityIdentifier("touch-open")
                    Text("The iPhone must be unlocked. The automation is on this iPhone only.").font(.system(.footnote)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 16).padding(.bottom, 24)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .accessibilityElement(children: .contain).accessibilityIdentifier("touch-page")
    }
}

// MARK: - Check by voice (16)

/// Says a thing, listens, ticks it, says the next. A word tapped goes the same way as one heard.
@MainActor
final class PouchVoiceWalker: ObservableObject {
    enum Phase: Equatable { case off, running, over }
    @Published private(set) var phase: Phase = .off
    @Published private(set) var walk: PouchVoice?
    @Published private(set) var said = ""
    @Published private(set) var heard = ""
    @Published private(set) var listening = false
    @Published private(set) var cutShort = ""
    private var io: VoiceIO?
    private weak var model: LibraryModel?
    private var round = 0

    /// nil = it runs; otherwise what is missing.
    func start(pouchId: String, model: LibraryModel) async -> String? {
        guard let p = model.library.edcPouch(id: pouchId) else { return "This pouch is no longer here." }
        let walk = PouchVoice(pouchId: pouchId, library: model.library, today: Today.local)
        guard !walk.isOver else { return "Nothing left to ask: everything is ticked." }
        let io = self.io ?? VoiceIOs.forThisLaunch()
        self.io = io
        io.expects = PouchWord.expected
        io.interrupted = { [weak self] why in self?.cut(why) }
        if let missing = await io.prepare() { return missing }
        self.model = model; self.walk = walk; heard = ""; cutShort = ""; phase = .running
        UIApplication.shared.isIdleTimerDisabled = true
        speak(walk.opening(p.name))
        return nil
    }

    func answer(_ word: PouchWord, heard text: String?) {
        guard phase == .running, var w = walk, !w.isOver, let model, let step = w.current else { return }
        if word == .yes {
            let now = w
            // Not saved: the same thing is asked again, never passed over as if it were ticked.
            guard model.change(named: "Tick \(step.name)", { now.apply(word, to: &$0, today: Today.local) }) else { speak("Not saved. " + w.question); return }
        }
        let next = w.answer(word, library: model.library, today: Today.local)
        walk = w
        speak(next, thenEnd: w.isOver)
    }

    func cut(_ why: String) { if phase == .running {
            cutShort = why
            if let w = walk, let model { said = w.summary(model.library, Today.local) }
            end()
        } }
    func close() { if phase == .running { end() }; phase = .off; walk = nil; said = ""; heard = "" }

    private func speak(_ text: String, thenEnd: Bool = false) {
        round += 1
        let mine = round
        listening = false; said = text
        io?.say(text) { [weak self] in
            guard let self, self.round == mine, self.phase == .running else { return }
            if thenEnd { self.end() } else { self.listen() }
        }
    }
    private func listen() {
        round += 1
        let mine = round
        listening = true
        io?.listen { [weak self] text, final in
            guard let self, self.round == mine, self.phase == .running else { return }
            self.heard = text
            // "not" may still become "not here": a word counts once he paused, or when it can mean nothing else.
            if final, let word = PouchWord.heard(text) { self.answer(word, heard: jsTrim(text)) }
            else if final, !jsTrim(text).isEmpty { self.speak("Sorry? " + (self.walk?.question ?? "")) }
        }
    }
    private func end() {
        round += 1; io?.finish(); listening = false; phase = .over
        UIApplication.shared.isIdleTimerDisabled = false
    }
}

/// The button on a pouch's page, and its panel.
struct PouchVoiceDoor: View {
    let pouchId: String
    /// `true`: the pouch was right already before.
    let closed: (Bool) -> Void
    @EnvironmentObject var model: LibraryModel
    @StateObject private var walker = PouchVoiceWalker()
    @State private var open = false
    @State private var starting = false
    @State private var wasReady = false
    @State private var here = true
    /// Something to ask. The button goes when nothing is left, but never from under its own panel.
    let asks: Bool
    @Binding var needs: String
    var body: some View {
        HStack(spacing: 0) { if asks || open { button } }
            .onAppear { here = true }
            .onDisappear { here = false; if !open { walker.close() } }
            .sheet(isPresented: $open, onDismiss: { walker.close(); closed(wasReady) }) { PouchVoicePanel(walker: walker) { open = false } }
    }
    private var button: some View {
        Button {
            guard !starting else { return }
            starting = true; needs = ""; wasReady = model.library.edcStatus(id: pouchId, today: Today.local).ready
            Task {
                let missing = await walker.start(pouchId: pouchId, model: model)
                starting = false
                // He left the pouch while the question about the microphone stood there.
                guard here else { walker.close(); return }
                if let missing { needs = missing } else { open = true }
            }
        } label: { HStack(spacing: 4) { MicMark().frame(width: 18, height: 18); Text("By voice") } }
        .buttonStyle(SmallOutlineButtonStyle(tint: MoreLook.voice)).focusEffectDisabled()
        .accessibilityLabel("Check by voice").accessibilityIdentifier("edc-voice")
    }
}

struct PouchVoicePanel: View {
    @ObservedObject var walker: PouchVoiceWalker
    let close: () -> Void
    @Environment(\.scenePhase) private var scenePhase
    var body: some View {
        let running = walker.phase == .running, tint = MoreLook.voice, w = walker.walk
        VStack(spacing: 0) {
            HStack {
                Text("Check by voice").font(.system(.title3, weight: .bold)).foregroundStyle(tint)
                Spacer()
                if !running {
                    Button("Done", action: close).buttonStyle(HeaderButtonStyle(tint: tint)).focusEffectDisabled().keyboardShortcut(.cancelAction).commandS(close).accessibilityIdentifier("pouch-voice-done")
                }
            }
            .padding(16)
            KeyboardAwayScroll {
                VStack(alignment: .leading, spacing: 12) {
                    if running, let w {
                        HStack(spacing: 8) {
                            Circle().fill(walker.listening ? tint : Theme.line).frame(width: 10, height: 10)
                            Text(walker.listening ? "Listening" : "Speaking").font(.system(.subheadline, weight: .semibold)).foregroundStyle(Theme.muted)
                            Spacer()
                            Text("\(min(w.at + 1, w.steps.count)) of \(w.steps.count)").font(.system(.subheadline, weight: .semibold)).monospacedDigit().foregroundStyle(Theme.muted)
                                .accessibilityIdentifier("pouch-voice-at")
                        }
                        Text(w.current == nil ? walker.said : w.question).font(.system(.largeTitle, weight: .bold)).foregroundStyle(Theme.ink).lineLimit(4).minimumScaleFactor(0.5)
                            .accessibilityIdentifier("pouch-voice-asks").padding(.vertical, 16).edcCard(16)
                        if !walker.heard.isEmpty { Text("Heard: \u{201C}\(walker.heard)\u{201D}").font(.system(.callout)).foregroundStyle(Theme.muted) }
                    } else {
                        if !walker.cutShort.isEmpty { Text(walker.cutShort).font(.system(.body, weight: .semibold)).foregroundStyle(AppSection.actions.color).fixedSize(horizontal: false, vertical: true) }
                        Text(walker.said).font(.system(.title3, weight: .semibold)).foregroundStyle(walker.said == "All Systems Go." ? EDCLook.go : Theme.ink)
                            .fixedSize(horizontal: false, vertical: true).accessibilityIdentifier("pouch-voice-said").padding(.vertical, 16).edcCard(16)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 16)
            }
            if running {
                VStack(spacing: 10) {
                    HStack(spacing: 10) { word(.yes, "Yes", EDCLook.goFill, filled: true); word(.missing, w?.current?.ask == .charged ? "No" : "Missing", tint) }
                    HStack(spacing: 10) { word(.again, "Again", tint); word(.stop, "Stop", tint) }
                }
                .padding(16)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .interactiveDismissDisabled(running)
        // Also when the page under it is taken away (a sticker read, the pouch removed elsewhere): the microphone closes.
        .onDisappear { walker.close() }
        .onChange(of: scenePhase) { _, p in if p == .background { walker.cut("Stopped when Packing was put away. What you said is kept.") } }
        .accessibilityElement(children: .contain).accessibilityIdentifier("pouch-voice-panel")
    }
    private func word(_ w: PouchWord, _ title: String, _ tint: Color, filled: Bool = false) -> some View {
        Button { walker.answer(w, heard: nil) } label: {
            Text(title).font(.system(.title3, weight: .semibold)).foregroundStyle(filled ? .white : tint).frame(maxWidth: .infinity, minHeight: 50)
                .background(RoundedRectangle(cornerRadius: 12).fill(filled ? tint : tint.opacity(0.10))).overlay(RoundedRectangle(cornerRadius: 12).stroke(tint, lineWidth: filled ? 0 : 1.4)).contentShape(Rectangle())
        }
        .buttonStyle(.plain).focusEffectDisabled().accessibilityIdentifier("pouch-voice-\(w.rawValue)")
    }
}
#endif
