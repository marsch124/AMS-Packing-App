import SwiftUI
import PackingCore
import PackingLibrary

// One EDC pouch (0.136): its three photos, how it stands (packed, charged, care), its things to
// tick, and "All Systems Go" by itself once everything is right.

struct EDCScreen: View {
    let pouchId: String
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    @State private var window: Window?
    /// It became right just now, by a tap here: the green panel moves and sounds. Not on opening.
    @State private var celebrate = false
    /// Each time it moves anew; and whether it was right when a page opened over this one.
    @State private var run = 0
    @State private var rightBefore = false
    /// The ticks clear themselves six hours after the last tap, also on an open page (0.138).
    @State private var minute = Date()
    /// Only what is missing (0.139): this device's choice, the same for every pouch.
    @AppStorage("ams.edc.onlyMissing") private var onlyMissing = false
    /// Said under the button once a task is on its way to PARAGON.
    @State private var said = ""
    @State private var cards: EDCCardsPage?
    @Environment(\.scenePhase) private var scenePhase
    /// Why the check by voice did not start.
    @State private var voiceNeeds = ""

    private enum Window: Identifiable {
        case edit, add, photo(EDCPhoto), thing(String), home, together, task
        case wishes, weight, pouch, year, broken(String)      // 0.140
        case lend(String), touch                               // 0.145
        var id: String {
            switch self {
            case .edit: return "edit"
            case .add: return "add"
            case .photo(let r): return "photo-\(r.rawValue)"
            case .thing(let t): return "thing-\(t)"
            case .home: return "home"
            case .together: return "together"
            case .task: return "task"
            case .wishes: return "wishes"
            case .weight: return "weight"
            case .pouch: return "pouch"
            case .year: return "year"
            case .broken(let t): return "broken-\(t)"
            case .lend(let t): return "lend-\(t)"
            case .touch: return "touch"
            }
        }
    }

    var body: some View {
        let _ = (minute, scenePhase)
        let library = model.library
        if let p = library.edcPouch(id: pouchId) {
            page(p, library.edcRows(id: pouchId, today: Today.local))
        } else {
            // Removed on the other device while it was open.
            Theme.bg.ignoresSafeArea().onAppear { dismiss() }
        }
    }

    private func page(_ p: EDCPouch, _ rows: [EDCRow]) -> some View {
        let s = Library.edcStatus(rows)
        let tint = EDCLook.tint(p.colour)
        return VStack(spacing: 0) {
            HStack(spacing: 8) {
                IconMark(path: EDCLook.icon(p.icon), size: 30).foregroundStyle(tint)
                Text(p.name).font(.system(.title2, weight: .bold)).foregroundStyle(tint)
                    .lineLimit(1).minimumScaleFactor(0.6)
                    .accessibilityIdentifier("edc-title")
                Spacer(minLength: 4)
                Button("Edit") { window = .edit }
                    .buttonStyle(HeaderButtonStyle(tint: tint, filled: false)).focusEffectDisabled()
                    .accessibilityIdentifier("edc-edit")
                Button("Done") { dismiss() }
                    .buttonStyle(HeaderButtonStyle(tint: EDCScreen.fill(p.colour))).focusEffectDisabled()
                    .keyboardShortcut(.cancelAction).commandS { dismiss() }
                    .accessibilityIdentifier("edc-done")
            }
            .padding(.horizontal, 16).padding(.top, 16).padding(.bottom, 10)
            // Above the list, not in it (0.139, his pick 12): the count stays in sight while it scrolls.
            EDCGauges(s: s, id: "edc").padding(.horizontal, 16).padding(.bottom, 8)
            ScrollViewReader { scroll in
                KeyboardAwayScroll {
                    VStack(alignment: .leading, spacing: 8) {
                        Color.clear.frame(height: 0).id("top")
                        if s.ready {
                            GoPanel(line: (p.checkedAt.isEmpty ? "All in its place" : EDCLook.checked(p.checkedAt))
                                    + s.without, moves: celebrate).id("go-\(run)")
                                .transition(.opacity)
                        } else if !p.lastGo.isEmpty {
                            Text("Last All Systems Go: \(EDCLook.moment(p.lastGo))").font(.system(.footnote)).foregroundStyle(Theme.muted)
                                .accessibilityIdentifier("edc-last-go")
                        }
                        notBack
                        quietLines(rows)
                        photos(p, tint)
                        tools(rows, tint)
                        list(rows, tint)
                        notNeeded
                        if !rows.isEmpty {
                            Text("\u{2298} leaves a thing behind, just this time. Ticks, charges and \u{2298} clear themselves 6 hours after your last tap. \(EDCScreen.holdWords) a thing that is used up, broken or lent out.")
                                .font(.system(.footnote)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
                                .accessibilityIdentifier("edc-help")
                        }
                        HStack {
                            if s.packed > 0 || s.charged > 0 || s.aside > 0 || rows.contains(where: { $0.charged == true }) {
                                Button("Start a new check") {
                                    celebrate = false
                                    model.change(named: "Start a new check") { $0.startEDCCheck(id: pouchId) }
                                }
                                .buttonStyle(SmallOutlineButtonStyle(tint: tint)).focusEffectDisabled()
                                .accessibilityIdentifier("edc-restart")
                            }
                            Spacer()
                            EDCIconButton(path: EDCMark.plus, label: "Add a thing to this pouch", id: "edc-add", tint: tint) { window = .add }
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
        // The page of two pouches has a green panel and a sound of its own: not a second time here.
        .onChange(of: window?.id) { old, now in if old == nil, now != nil { rightBefore = s.ready || now == "together"; said = "" } }
        // Made right on a page over this one (its last care done): it moves and sounds on coming back.
        .sheet(item: $window, onDismiss: {
            guard !rightBefore, model.library.edcStatus(id: pouchId, today: Today.local).ready else { return }
            celebrate = true; run += 1; GoSound.play()
        }) { w in
            switch w {
            case .edit: EDCEditScreen(pouchId: pouchId).environmentObject(model)
            case .add: EDCAddScreen(pouchId: pouchId).environmentObject(model)
            case .photo(let role): EDCPhotoScreen(pouchId: pouchId, role: role).environmentObject(model)
            case .thing(let id): EDCThingScreen(thingId: id, pouchId: pouchId).environmentObject(model)
            case .home: EDCComingHomeScreen(pouchId: pouchId).environmentObject(model)
            case .together: EDCTogetherScreen(first: pouchId).environmentObject(model)
            case .task: ParagonTaskScreen(words: p.name) { said = ParagonTaskScreen.sent }
            case .wishes: EDCWishScreen(pouchId: pouchId).environmentObject(model)
            case .weight: EDCWeightScreen(pouchId: pouchId).environmentObject(model)
            case .pouch: EDCPouchCard(pouchId: pouchId).environmentObject(model)
            case .year: EDCNotNeededScreen(pouchId: pouchId).environmentObject(model)
            case .broken(let id): EDCBrokenScreen(thingId: id).environmentObject(model)
            case .lend(let id): EDCLendScreen(thingId: id).environmentObject(model)
            case .touch:
                #if os(iOS)
                TouchPouchScreen(pouch: p.name)
                #else
                EmptyView()
                #endif
            }
        }
        .edcCards($cards, pouchId: pouchId, model: model)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("edc-page")
        #if os(macOS)
        .frame(minWidth: 540, idealWidth: 620, minHeight: 640)
        #endif
    }

    #if os(macOS)
    static let holdWords = "Right-click"
    #else
    static let holdWords = "Hold"
    #endif

    /// White words are read on it: the deep colour, never the lighter one of the night.
    static func fill(_ hex: String) -> Color { hex.lowercased() == "#c89600" ? Color(hex: 0x9a7300) : Color(hexString: hex) }

    // MARK: Photos

    private func photos(_ p: EDCPouch, _ tint: Color) -> some View {
        #if os(macOS)
        let height: CGFloat = 170
        #else
        let height: CGFloat = 118
        #endif
        return HStack(spacing: 8) {
            ForEach(EDCPhoto.allCases, id: \.self) { role in
                let picture = p.photos[role].flatMap { id in model.library.photos.first { $0.id == id } }.flatMap { PhotoThumbs.image($0, side: 220) }
                Button { window = .photo(role) } label: {
                    VStack(spacing: 2) {
                        ZStack {
                            if let picture { Image(decorative: picture, scale: 1).resizable().scaledToFit().clipShape(RoundedRectangle(cornerRadius: 6)) }
                            else { IconMark(path: EDCMark.plus, size: 22).foregroundStyle(tint) }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        Text(role.title).font(.system(.caption)).foregroundStyle(Theme.muted).lineLimit(1).minimumScaleFactor(0.8)
                    }
                    .padding(5)
                    .frame(maxWidth: .infinity).frame(height: height)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Theme.card))
                    .overlay(RoundedRectangle(cornerRadius: 10)
                        .stroke(picture == nil ? Theme.faint : Theme.line, style: StrokeStyle(lineWidth: 1, dash: picture == nil ? [4, 3] : [])))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain).focusEffectDisabled()
                .accessibilityIdentifier("edc-photo-\(role.rawValue)")
                .accessibilityLabel(picture == nil ? "Add a photo: \(role.title)" : "Photo: \(role.title)")
            }
        }
    }

    // MARK: Only what is missing, and More

    /// What is not back since he last looked: named until he ticks it back.
    @ViewBuilder private var notBack: some View {
        let missing = model.library.edcComingHome(id: pouchId, today: Today.local).missing
        if !missing.isEmpty {
            Button { window = .home } label: {
                HStack(spacing: 4) {
                    Text("Not back: \(EDCLook.names(missing))").font(.system(.callout, weight: .semibold)).multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    IconMark(path: EDCMark.chevron, size: 14)
                }
                .foregroundStyle(EDCLook.alarm).contentShape(Rectangle())
            }
            .buttonStyle(.plain).focusEffectDisabled()
            .accessibilityIdentifier("edc-not-back")
        }
    }

    /// Said quietly, only when there is something (0.140): a date within a month.
    @ViewBuilder private func quietLines(_ rows: [EDCRow]) -> some View {
        let soon = rows.filter { $0.out.isEmpty && !Library.dateSoon($0.item, today: Today.local).isEmpty }.sorted { $0.item.expiry < $1.item.expiry }
        if !soon.isEmpty {
            Text("Runs out soon: \(EDCLook.names(soon.map(\.item)))").font(.system(.footnote, weight: .semibold)).foregroundStyle(EDCLook.care)
                .fixedSize(horizontal: false, vertical: true).accessibilityIdentifier("edc-soon")
        }
    }

    /// What a year did not need. Under the list: it goes with the first tick, and no line may move under his finger.
    @ViewBuilder private var notNeeded: some View {
        let year = model.library.edcNotNeeded(id: pouchId, today: Today.local)
        if !year.isEmpty {
            Button { window = .year } label: {
                HStack(spacing: 4) {
                    Text("Not needed for a year? \(EDCLook.names(year))").font(.system(.footnote)).multilineTextAlignment(.leading)
                    IconMark(path: EDCMark.chevron, size: 13)
                }
                .foregroundStyle(Theme.muted).contentShape(Rectangle())
            }
            .buttonStyle(.plain).focusEffectDisabled().accessibilityIdentifier("edc-year")
        }
    }

    @ViewBuilder private func tools(_ rows: [EDCRow], _ tint: Color) -> some View {
        HStack(spacing: 8) {
            if !rows.isEmpty {
                Toggle("Only what is missing", isOn: $onlyMissing)
                    .font(.system(.footnote, weight: .semibold)).foregroundStyle(Theme.ink)
                    .tint(EDCLook.go).toggleStyle(.switch).controlSize(.mini).fixedSize()
                    .accessibilityIdentifier("edc-only-missing")
            }
            Spacer(minLength: 0)
            #if os(iOS)
            PouchVoiceDoor(pouchId: pouchId, closed: voiceClosed, asks: rows.contains { !$0.aside && $0.out.isEmpty && (!$0.packed || $0.charged == false) }, needs: $voiceNeeds)
                .onChange(of: rows) { _, _ in voiceNeeds = "" }
            #endif
            Menu {
                Button("Coming home: everything back?") { window = .home }.accessibilityIdentifier("edc-more-home")
                if model.library.edcPouches().count > 1 {
                    Button("Check with another pouch") { window = .together }.accessibilityIdentifier("edc-more-together")
                }
                #if os(iOS)
                Button("Touch the pouch: a sticker") { window = .touch }.accessibilityIdentifier("edc-more-touch")
                #endif
                Button("Take it on a trip") { cards = .trip }.accessibilityIdentifier("edc-more-trip")
                Button("New task in PARAGON") { window = .task }.accessibilityIdentifier("edc-more-task")
                Divider()
                // Two short lists of their own: a dozen lines at once would be a wall of words.
                Menu("About this pouch") {
                    Button("Wish list") { window = .wishes }.accessibilityIdentifier("edc-more-wishes")
                    Button("Weight") { window = .weight }.accessibilityIdentifier("edc-more-weight")
                    Button("The pouch itself") { window = .pouch }.accessibilityIdentifier("edc-more-pouch")
                    Button("Not needed for a year?") { window = .year }.accessibilityIdentifier("edc-more-year")
                }
                .accessibilityIdentifier("edc-more-about")
                Menu("Print or share") {
                    ForEach([EDCCardsPage.card, .labels, .page]) { p in
                        Button(p.title) { cards = p }.accessibilityIdentifier("edc-more-\(p.rawValue)")
                    }
                }
                .accessibilityIdentifier("edc-more-paper")
                Divider()
                Button(EDCCardsPage.emergency.title) { cards = .emergency }.accessibilityIdentifier("edc-more-emergency")
            } label: {
                HStack(spacing: 3) {
                    Text("More").font(.system(.footnote, weight: .semibold))
                    IconMark(path: "M6 9l6 6 6-6", size: 13, weight: 2.4)
                }
                .foregroundStyle(tint).padding(.horizontal, 10).padding(.vertical, 4)
                .background(Capsule().fill(tint.opacity(0.10))).overlay(Capsule().stroke(tint.opacity(0.6), lineWidth: 1))
                .frame(minHeight: Metrics.compact).contentShape(Rectangle())
            }
            .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden).fixedSize().focusEffectDisabled()
            .accessibilityIdentifier("edc-more")
        }
        if !voiceNeeds.isEmpty {
            Text(voiceNeeds).font(.system(.footnote, weight: .semibold)).foregroundStyle(AppSection.actions.color).fixedSize(horizontal: false, vertical: true).accessibilityIdentifier("edc-voice-needs")
        }
        if !said.isEmpty {
            Text(said).font(.system(.footnote, weight: .semibold)).foregroundStyle(EDCLook.paragon).accessibilityIdentifier("edc-task-sent")
        }
    }

    // MARK: The things

    @ViewBuilder private func list(_ rows: [EDCRow], _ tint: Color) -> some View {
        VStack(spacing: 0) {
            if rows.isEmpty {
                HStack(spacing: 4) {
                    Text("Nothing in it yet. Add things with")
                    IconMark(path: EDCMark.plus, size: 16).foregroundStyle(tint)
                    Text("below.")
                }
                .font(.system(.callout)).foregroundStyle(Theme.muted)
                .padding(.vertical, 10).frame(maxWidth: .infinity)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("edc-empty")
            }
            if rows.isEmpty, model.library.canFillEDC(id: pouchId) {
                Button("Fill with examples") {
                    model.change(named: "Fill with examples") { $0.fillEDC(id: pouchId, today: Today.local, picture: EDCLook.example) }
                }
                .buttonStyle(SmallOutlineButtonStyle(tint: tint)).focusEffectDisabled()
                .accessibilityIdentifier("edc-fill").padding(.bottom, 10)
            }
            // A place for a photo only when one of them has one: never a row of empty boxes.
            let pictures = rows.contains { model.library.firstThingPhoto(id: $0.id) != nil }
            // Each keeps its number, also when others are hidden.
            let shown = Array(rows.enumerated()).filter { !onlyMissing || $0.element.needsHim }
            if shown.isEmpty, !rows.isEmpty {
                Text("Nothing is missing.").font(.system(.callout)).foregroundStyle(Theme.muted)
                    .frame(maxWidth: .infinity, minHeight: Metrics.row).accessibilityIdentifier("edc-nothing-missing")
            }
            EDCGroupedRows(groups: model.library.edcGroups(id: pouchId), all: rows, onlyMissing: onlyMissing) { n, r in
                EDCRowView(row: r, n: n, id: "edc", tint: tint, pictures: pictures,
                           tick: { act(r.packed ? "Untick \(r.item.name)" : "Tick \(r.item.name)") { $0.setEDCPacked(id: pouchId, thingId: r.id, !r.packed, today: Today.local) } },
                           charge: { act(r.charged == true ? "Not charged" : "Charged") { $0.setEDCCharged(id: pouchId, thingId: r.id, r.charged != true, today: Today.local) } },
                           aside: { aside(r) }, open: { window = .thing(r.id) })
                    .edcRowMenu(r, model: model, lend: { window = .lend(r.id) }, broken: { window = .broken(r.id) })
            }
        }
        .padding(.horizontal, 10)
        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: 1))
    }

    /// The voice's panel is gone: made right by it, the green panel moves and sounds now.
    private func voiceClosed(_ was: Bool) {
        guard !was, model.library.edcStatus(id: pouchId, today: Today.local).ready else { return }
        celebrate = true; run += 1; GoSound.play()
    }

    private func aside(_ r: EDCRow) {
        act(r.aside ? "Take \(r.item.name) along" : "Leave \(r.item.name) behind") { $0.setEDCAside(id: pouchId, thingId: r.id, !r.aside, today: Today.local) }
    }

    /// One tap; when it makes the pouch right, the green panel moves and sounds.
    private func act(_ name: String, _ body: @escaping (inout Library) -> Void) {
        let before = model.library.edcStatus(id: pouchId, today: Today.local).ready
        var next = model.library
        body(&next)
        let after = next.edcStatus(id: pouchId, today: Today.local).ready
        if !before { celebrate = after; run += 1 }
        guard model.change(named: name, body) else { celebrate = false; return }
        if !before, after { GoSound.play() }
    }
}

/// "All Systems Go". When it `moves`: the ring draws itself, the tick follows, the words slide in and
/// the three marks land one by one on the three notes. With Reduce Motion it stands there at once.
struct GoPanel: View {
    let line: String
    let moves: Bool
    var id = "edc-go"
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var ring: CGFloat = 1
    @State private var tick: CGFloat = 1
    @State private var words = true
    @State private var marks = 3
    @State private var wave = false

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().stroke(Color.white.opacity(0.9), lineWidth: 2).scaleEffect(wave ? 2.4 : 1).opacity(wave ? 0 : (moves ? 0.7 : 0))
                Circle().trim(from: 0, to: ring).stroke(Color.white, style: StrokeStyle(lineWidth: 3, lineCap: .round)).rotationEffect(.degrees(-90))
                GridShape(d: "M7 12.6l3.4 3.4L17.2 8.8").trim(from: 0, to: tick)
                    .stroke(Color.white, style: StrokeStyle(lineWidth: 3.4, lineCap: .round, lineJoin: .round))
            }
            .frame(width: 40, height: 40)
            VStack(alignment: .leading, spacing: 0) {
                Text("All Systems Go").font(.system(.title2, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
                Text(line).font(.system(.footnote)).lineLimit(1).minimumScaleFactor(0.75)
            }
            .opacity(words ? 1 : 0).offset(x: words ? 0 : 24)
            Spacer(minLength: 0)
            HStack(spacing: 6) {
                ForEach(Array(EDCBadge.Kind.allCases.enumerated()), id: \.offset) { n, k in
                    EDCBadge(kind: k, size: 24, onGreen: true).scaleEffect(marks > n ? 1 : 0.2).opacity(marks > n ? 1 : 0).offset(y: marks > n ? 0 : -14)
                }
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 14).padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 12).fill(EDCLook.goFill))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("All Systems Go. \(line)")
        .accessibilityIdentifier(id)
        .onAppear {
            guard moves, !still else { return }
            ring = 0; tick = 0; words = false; marks = 0
            withAnimation(.easeInOut(duration: 0.55)) { ring = 1 }
            withAnimation(.easeOut(duration: 0.3).delay(0.5)) { tick = 1 }
            withAnimation(.easeOut(duration: 0.8).delay(0.75)) { wave = true }
            withAnimation(.spring(duration: 0.45, bounce: 0.3).delay(0.6)) { words = true }
            for n in 0..<3 { withAnimation(.spring(duration: 0.4, bounce: 0.45).delay(GoSound.beat * Double(n))) { marks = n + 1 } }
        }
    }
}

// MARK: - Edit

/// A pouch's Edit: its name, icon and colour, and its things — renamed, dragged into order, removed.
struct EDCEditScreen: View {
    let pouchId: String
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    /// Things and, among them, his headings (0.140).
    private typealias Row = EDCEditLine
    @State private var name = ""
    @State private var icon = ""
    @State private var colour = ""
    @State private var rows: [Row] = []
    @State private var opened: [Row] = []
    @State private var start: [String] = []
    @State private var loaded = false
    @State private var problem = ""
    @State private var choosingIcon = false
    @State private var asking = false
    @State private var carried: ReorderDrag?
    @State private var heights: [String: CGFloat] = [:]
    /// Typed under "A new heading", not added yet: Save adds it.
    @State private var heading = ""

    private var changed: Bool { loaded && ([name, icon, colour] != start || rows != opened || !jsTrim(heading).isEmpty) }

    var body: some View {
        let tint = EDCLook.tint(colour)
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Button("Cancel") { dismiss() }
                    .buttonStyle(BarCancelStyle(tint: tint)).focusEffectDisabled()
                    .keyboardShortcut(.cancelAction)
                    .accessibilityIdentifier("edc-edit-cancel")
                Spacer()
                Text("Edit EDC").font(.system(.headline)).foregroundStyle(Theme.ink)
                Spacer()
                Button("Save") { save() }
                    .buttonStyle(HeaderButtonStyle(tint: EDCScreen.fill(colour))).focusEffectDisabled()
                    .commandS { save() }
                    .accessibilityIdentifier("edc-edit-save")
            }
            .needsLine($problem, typed: rows.map(\.name) + [name], id: "edc-edit-problem")
            .padding(16)
            KeyboardAwayScroll {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Button { choosingIcon = true } label: {
                            IconMark(path: EDCLook.icon(icon), size: 26).foregroundStyle(tint)
                                .frame(width: 44, height: Metrics.tap)
                                .background(RoundedRectangle(cornerRadius: 8).fill(tint.opacity(0.12)))
                                .overlay(RoundedRectangle(cornerRadius: 8).stroke(tint, lineWidth: 1.2))
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain).focusEffectDisabled()
                        .accessibilityLabel("Change the icon").accessibilityIdentifier("edc-edit-icon")
                        field("Name", $name, "edc-edit-name")
                    }
                    HStack(spacing: 8) {
                        ForEach(Library.edcColours, id: \.self) { c in
                            Button { colour = c } label: {
                                Circle().fill(Color(hexString: c)).frame(width: 24, height: 24)
                                    .overlay { if c == colour { Tick().stroke(.white, style: StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round)).frame(width: 24, height: 24) } }
                                    .frame(maxWidth: .infinity, minHeight: Metrics.compact).contentShape(Rectangle())
                            }
                            .buttonStyle(.plain).focusEffectDisabled()
                            .accessibilityLabel("Colour \((Library.edcColours.firstIndex(of: c) ?? 0) + 1)")
                            .accessibilityAddTraits(c == colour ? .isSelected : [])
                        }
                    }
                    Text("Things").font(.system(.headline)).foregroundStyle(tint).padding(.top, 6)
                    Text(ReorderArrows.shown ? "Tap a name to change it \u{2014} it is the same thing everywhere in the app. Drag \u{2261} or use \u{25B2}\u{25BC} to move, \u{2715} takes it out of this pouch. A thing goes under the heading above it."
                                             : "Tap a name to change it \u{2014} it is the same thing everywhere in the app. Hold \u{2261} and drag to move, \u{2715} takes it out of this pouch. A thing goes under the heading above it.")
                        .font(.system(.footnote)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
                    ForEach(Array(rows.enumerated()), id: \.element.id) { n, r in
                        HStack(spacing: 2) {
                            if rows.count > 1 {
                                ReorderGrip(id: "edc-edit-grip-\(n)", label: "Move \(r.name)", key: r.id,
                                            step: (heights[r.id] ?? Metrics.tap) + 8, drag: $carried,
                                            canMove: { can(r.id, $0) }, move: { move(r.id, $0) })
                                    .padding(.leading, -8)
                            }
                            field(r.isHead ? "Heading" : "Name", Binding(get: { rows.first { $0.id == r.id }?.name ?? "" },
                                                  set: { v in if let k = rows.firstIndex(where: { $0.id == r.id }) { rows[k].name = v } }), "edc-edit-thing-\(n)", heading: r.isHead)
                            if ReorderArrows.shown {
                                EDCEditScreen.arrow("M6 14l6-6 6 6", "Move \(r.name) up", on: can(r.id, -1)) { move(r.id, -1) }
                                EDCEditScreen.arrow("M6 10l6 6 6-6", "Move \(r.name) down", on: can(r.id, 1)) { move(r.id, 1) }
                            }
                            EDCEditScreen.arrow("M7 7L17 17M17 7L7 17", r.isHead ? "Remove the heading \(r.name)" : "Take \(r.name) out of this pouch", on: true) { rows.removeAll { $0.id == r.id } }
                                .accessibilityIdentifier("edc-edit-remove-\(n)")
                        }
                        .reorderStep(r.id, into: $heights)
                        .reorderLift(carried, key: r.id, tint: tint)
                    }
                    EDCNewHeading(words: $heading, tint: EDCScreen.fill(colour)) { rows.append(Row(id: PackingEnv.makeId(), name: $0, isHead: true)) }
                    remove.padding(.top, 12)
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .onAppear(perform: load)
        .asksBeforeDiscarding(changed) { dismiss() }
        .sheet(isPresented: $choosingIcon) { EDCIconPicker(current: icon, colour: colour) { icon = $0 } }
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 560)
        #endif
    }

    private func field(_ prompt: String, _ text: Binding<String>, _ id: String, heading: Bool = false) -> some View {
        TextField(prompt, text: text).textFieldStyle(.plain)
            .font(.system(.body, weight: heading ? .semibold : .regular)).foregroundStyle(heading ? Theme.muted : Theme.ink)
            .padding(.horizontal, 10).frame(minHeight: Metrics.tap)
            .background(RoundedRectangle(cornerRadius: 8).fill(heading ? .clear : Theme.card))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(heading ? .clear : Theme.line, lineWidth: 1))
            .accessibilityIdentifier(id)
    }

    static func arrow(_ d: String, _ label: String, on: Bool, _ press: @escaping () -> Void) -> some View {
        Button(action: press) {
            IconMark(path: d, size: 22, weight: 1.8).foregroundStyle(on ? Theme.ink : Theme.line)
                .frame(width: 34, height: Metrics.tap).contentShape(Rectangle())
        }
        .buttonStyle(.plain).focusEffectDisabled().disabled(!on).accessibilityLabel(label)
    }

    @ViewBuilder private var remove: some View {
        if asking {
            VStack(alignment: .leading, spacing: 8) {
                Text("Remove this EDC?").font(.system(.body, weight: .semibold)).foregroundStyle(Theme.ink)
                Text("It leaves Home. The pouch, its photos and everything in it stay in Your things."
                     + (model.library.edcWishes(id: pouchId).isEmpty ? "" : " Its wish list comes back if you make it an EDC again.")
                     + (model.library.edcGroups(id: pouchId).contains { $0.head != nil } ? " Its headings go." : ""))
                    .font(.system(.subheadline)).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true)
                HStack {
                    Button("Keep it") { asking = false }
                        .buttonStyle(SmallOutlineButtonStyle(tint: EDCLook.tint(colour))).focusEffectDisabled()
                    Spacer()
                    Button("Remove the EDC") {
                        let id = pouchId
                        if model.change(named: "Remove \(name)", { $0.removeEDC(id: id) }) { dismiss() }
                    }
                    .buttonStyle(HeaderButtonStyle(tint: AppSection.actions.color)).focusEffectDisabled()
                    .accessibilityIdentifier("edc-remove-yes")
                }
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppSection.actions.color, lineWidth: 1))
        } else {
            SmallDeleteButton(title: "Remove EDC", id: "edc-remove") { asking = true }
        }
    }

    private func load() {
        guard !loaded, let p = model.library.edcPouch(id: pouchId) else { return }
        name = p.name; icon = p.icon; colour = p.colour; start = [name, icon, colour]
        // Everything on its list, what is given away or put aside too: Save must not drop it unseen.
        rows = model.library.edcEditLines(id: pouchId)
        opened = rows; loaded = true
    }

    private func can(_ id: String, _ by: Int) -> Bool { rows.firstIndex { $0.id == id }.map { rows.indices.contains($0 + by) } ?? false }
    private func move(_ id: String, _ by: Int) {
        guard can(id, by), let n = rows.firstIndex(where: { $0.id == id }) else { return }
        rows.swapAt(n, n + by)
    }

    private func save() {
        guard changed else { dismiss(); return }
        var said = ""
        let rows = rows + (jsTrim(heading).isEmpty ? [] : [Row(id: PackingEnv.makeId(), name: jsTrim(heading), isHead: true)])
        let kept = model.change(named: "Edit \(name)") {
            said = $0.saveEDC(id: pouchId, name: name, icon: icon, colour: colour, lines: rows, opened: opened, today: Today.local)
        }
        if said.isEmpty, kept { dismiss() } else { problem = said.isEmpty ? "Not saved. Try again." : said }
    }
}

/// The app's drawn icons, for a pouch.
struct EDCIconPicker: View {
    let current: String
    let colour: String
    let pick: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Icon").font(.system(.title3, weight: .bold)).foregroundStyle(Theme.ink)
                Spacer()
                Button("Cancel") { dismiss() }
                    .buttonStyle(BarCancelStyle(tint: EDCLook.tint(colour))).focusEffectDisabled()
                    .keyboardShortcut(.cancelAction).accessibilityIdentifier("edc-icon-cancel")
            }
            .padding(16)
            KeyboardAwayScroll {
                IconChoices(isOn: { $0.key == current }, tint: EDCScreen.fill(colour), ink: .white,
                            pick: { pick($0); dismiss() }, close: { dismiss() }) { EmptyView() }
                    .padding(.horizontal, 16).padding(.bottom, 24)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 560)
        #endif
    }
}

// MARK: - Add

/// Things into a pouch, for good — next time too. One he has, or a new one by its name.
struct EDCAddScreen: View {
    let pouchId: String
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var added: [String] = []
    @State private var problem = ""

    var body: some View {
        let library = model.library
        let p = library.edcPouch(id: pouchId)
        let tint = EDCLook.tint(p?.colour ?? "")
        let found = library.edcCandidates(id: pouchId, matching: query)
        let q = jsTrim(query)
        let exact = library.items.contains { normName($0.name) == normName(q) }
        VStack(spacing: 0) {
            HStack {
                Text("Add to \(p?.name ?? "")").font(.system(.title3, weight: .bold)).foregroundStyle(tint).lineLimit(1).minimumScaleFactor(0.7)
                Spacer()
                Button("Done") { dismiss() }
                    .buttonStyle(HeaderButtonStyle(tint: EDCScreen.fill(p?.colour ?? ""))).focusEffectDisabled()
                    .keyboardShortcut(.cancelAction).commandS { dismiss() }
                    .accessibilityIdentifier("edc-add-done")
            }
            .padding(16)
            TextField("Find a thing, or type a new one", text: $query).textFieldStyle(.plain)
                .font(.system(.body)).foregroundStyle(Theme.ink)
                .clearButton($query, id: "edc-add-search")
                .padding(.horizontal, 10).frame(minHeight: Metrics.tap)
                .background(RoundedRectangle(cornerRadius: 10).fill(Theme.card))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.line, lineWidth: 1))
                .needsLine($problem, typed: query, id: "edc-add-problem")
                .padding(.horizontal, 16).padding(.bottom, 6)
            Text(added.isEmpty ? "It stays on this pouch\u{2019}s list, next time too." : "Added: \(added.joined(separator: ", "))")
                .font(.system(.footnote)).foregroundStyle(Theme.muted)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16).padding(.bottom, 6)
                .accessibilityIdentifier("edc-added")
            ScrollView {
                // The one lazy list here: he may own a thousand things.
                LazyVStack(spacing: 0) {
                    if !q.isEmpty, !exact {
                        line("New thing \u{201C}\(q)\u{201D}", nil, tint, "edc-add-new") {
                            model.change(named: "Add \(q)") { lib in
                                if let t = lib.addThing(name: q) { _ = lib.addToEDC(id: pouchId, thingId: t.id, today: Today.local) }
                            }
                        }
                    }
                    EDCExamplePicks(pouchId: pouchId, query: q, tint: tint) { added.append($0); query = "" } failed: { problem = "Not added. Try again." }
                    if !q.isEmpty, exact, found.isEmpty, library.edcExampleChoices(id: pouchId, matching: q).isEmpty {
                        Text(already(q)).font(.system(.callout)).foregroundStyle(Theme.muted)
                            .frame(maxWidth: .infinity, minHeight: Metrics.row, alignment: .leading)
                            .accessibilityIdentifier("edc-add-why")
                    }
                    ForEach(Array(found.enumerated()), id: \.element.id) { n, t in
                        line(t.name, t, tint, "edc-add-\(n)") {
                            model.change(named: "Add \(t.name)") { _ = $0.addToEDC(id: pouchId, thingId: t.id, today: Today.local) }
                        }
                    }
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.immediately)
        }
        .background(Theme.bg.ignoresSafeArea())
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("edc-add-page")
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 560)
        #endif
    }

    /// Why a name he types cannot be added.
    private func already(_ q: String) -> String {
        guard let t = model.library.items.first(where: { normName($0.name) == normName(q) }) else { return "" }
        if model.library.edcPouch(id: pouchId)?.contents.contains(t.id) == true { return "\(t.name) is already in this pouch." }
        if t.extra[EDC_KEY] != nil { return "\(t.name) is a pouch itself." }
        return "\(t.name) is not in use. Take it back into use on its page in Your things."
    }

    private func line(_ words: String, _ item: Item?, _ tint: Color, _ id: String, _ add: @escaping () -> Bool) -> some View {
        Button {
            if add() { added.append(item?.name ?? jsTrim(query)); query = "" } else { problem = "Not added. Try again." }
        } label: {
            HStack(spacing: 8) {
                IconMark(path: EDCMark.plus, size: 20).foregroundStyle(tint)
                Text(words).font(.system(.body)).foregroundStyle(Theme.ink).lineLimit(1)
                Spacer(minLength: 0)
            }
            .frame(minHeight: Metrics.row).contentShape(Rectangle())
        }
        .buttonStyle(.plain).focusEffectDisabled()
        .overlay(alignment: .bottom) { Theme.line.frame(height: 1) }
        .accessibilityIdentifier(id)
    }
}

// MARK: - A photo of the pouch

struct EDCPhotoScreen: View {
    let pouchId: String
    let role: EDCPhoto
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    @State private var problem = ""
    /// A dot's thing, and Straighten (0.140).
    @State private var thing: Opened?
    @State private var straighten: Straight?
    private struct Opened: Identifiable { let id: String }
    private struct Straight: Identifiable { let photo: PhotoRecord; var id: String { photo.id } }

    var body: some View {
        let p = model.library.edcPouch(id: pouchId)
        let tint = EDCLook.tint(p?.colour ?? "")
        let photo = p?.photos[role].flatMap { id in model.library.photos.first { $0.id == id } }
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(role.title).font(.system(.title3, weight: .bold)).foregroundStyle(tint)
                Spacer()
                if photo != nil {
                    Button("Remove") { model.change(named: "Remove the photo") { $0.removeEDCPhoto(id: pouchId, role) } }
                        .buttonStyle(HeaderButtonStyle(tint: AppSection.actions.color, filled: false)).focusEffectDisabled()
                        .accessibilityIdentifier("edc-photo-remove")
                }
                Button("Done") { dismiss() }
                    .buttonStyle(HeaderButtonStyle(tint: EDCScreen.fill(p?.colour ?? ""))).focusEffectDisabled()
                    .keyboardShortcut(.cancelAction).commandS { dismiss() }
                    .accessibilityIdentifier("edc-photo-done")
            }
            if let photo, let image = PhotoThumbs.image(photo, side: 530) {
                EDCDottedPhoto(image: image, dots: role == .open ? model.library.edcDots(id: pouchId).dots : [], tint: EDCScreen.fill(p?.colour ?? ""),
                               name: { id in model.library.items.first { $0.id == id }?.name ?? "" }) { thing = Opened(id: $0) }
                if role == .open {
                    EDCDotsPart(pouchId: pouchId, tint: tint, fill: EDCScreen.fill(p?.colour ?? ""), open: { thing = Opened(id: $0) }) { straighten = Straight(photo: photo) }
                } else { Button("Straighten") { straighten = Straight(photo: photo) }.buttonStyle(SmallOutlineButtonStyle(tint: tint)).focusEffectDisabled()
                    .accessibilityIdentifier("edc-photo-straighten") }
            } else { Spacer(minLength: 0) }
            PhotoTakers(id: "edc-photo-take", testTitle: "Photo of the pouch", tint: tint, guide: true) { keep($0) }
                .needsLine($problem, typed: photo?.id, id: "edc-photo-problem")
            if photo == nil { Spacer(minLength: 0) }
        }
        .padding(16)
        .takesDroppedPhoto(room: true, tint: tint) { keep($0) }
        .sheet(item: $thing) { EDCThingScreen(thingId: $0.id, pouchId: pouchId).environmentObject(model) }
        .background { Color.clear.sheet(item: $straighten) { s in EDCStraighten(photo: s.photo, tint: tint, fill: EDCScreen.fill(p?.colour ?? "")) { jpeg in
            guard model.library.edcPouch(id: pouchId)?.photos[role] == s.photo.id else {
                return "The photo was changed on your other device. Press Cancel and look at the new one first."
            }
            keep(jpeg)
            return problem
        } } }
        .background(Theme.bg.ignoresSafeArea())
        #if os(macOS)
        .frame(minWidth: 480, minHeight: 480)
        #endif
    }

    private func keep(_ jpeg: Data?) {
        guard let jpeg else { return }
        var room = true
        let kept = model.change(named: "Photo of the pouch") { room = $0.setEDCPhoto(id: pouchId, role, jpeg: jpeg) }
        problem = !room ? "This pouch has \(MAX_PHOTOS) photos already. Remove one on its page in Your things." : kept ? "" : "Not saved. Try again."
    }
}

// MARK: - A thing, opened from its pouch

struct EDCThingScreen: View {
    let thingId: String
    /// The pouch it was opened from, for a task's words.
    var pouchId = ""
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var editing = false
    @State private var steps = false
    @State private var noInventory = false
    @State private var removing = false
    @State private var removeProblem = ""
    @State private var battery = false
    @State private var task = false
    @State private var said = ""

    var body: some View {
        if let it = model.library.items.first(where: { $0.id == thingId }) { page(it) }
        else { Theme.bg.ignoresSafeArea().onAppear { dismiss() } }
    }

    private func page(_ it: Item) -> some View {
        let tint = AppSection.care.color
        return VStack(spacing: 0) {
            HStack(spacing: 8) {
                Text(it.name).font(.system(.title2, weight: .bold)).foregroundStyle(tint).lineLimit(1).minimumScaleFactor(0.6)
                    .accessibilityIdentifier("edc-thing-title")
                Spacer(minLength: 4)
                Button("Edit") { editing = true }
                    .buttonStyle(HeaderButtonStyle(tint: tint, filled: false)).focusEffectDisabled()
                    .accessibilityIdentifier("edc-thing-edit")
                Button("Done") { dismiss() }
                    .buttonStyle(HeaderButtonStyle(tint: tint)).focusEffectDisabled()
                    .keyboardShortcut(.cancelAction).commandS { dismiss() }
                    .accessibilityIdentifier("edc-thing-done")
            }
            .padding(16)
            KeyboardAwayScroll {
                VStack(alignment: .leading, spacing: 8) {
                    if let photo = model.library.firstThingPhoto(id: thingId), let image = PhotoThumbs.image(photo, side: 400) {
                        Image(decorative: image, scale: 1).resizable().scaledToFit()
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            .frame(maxWidth: .infinity, maxHeight: 190).padding(6)
                            .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card))
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: 1))
                    }
                    if Library.isEDCExample(it) { example(it) }
                    howTo(it)
                    if Library.hasBattery(it) { EDCBatteryPart(thing: it) { battery = true } }
                    care(it)
                    if !Library.isEDCExample(it) { EDCThingState(thing: it) }
                    place(it)
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .sheet(isPresented: $editing) { ThingEditor(itemId: thingId).environmentObject(model) }
        .sheet(isPresented: $steps) { HowToEditScreen(thingId: thingId).environmentObject(model) }
        .sheet(isPresented: $battery) { EDCBatteryEditScreen(thingId: thingId).environmentObject(model) }
        .sheet(isPresented: $task) { ParagonTaskScreen(words: ParagonTask.words(thing: it.name, pouch: pouchName)) { said = ParagonTaskScreen.sent } }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("edc-thing-page")
        #if os(macOS)
        .frame(minWidth: 480, minHeight: 560)
        #endif
    }

    /// An example (0.137): his with one tap, or onto To buy.
    private func example(_ it: Item) -> some View {
        let toBuy = model.library.actions.contains { $0.itemId == it.id && $0.kind == "shopping" && !$0.done }
        return box {
            VStack(alignment: .leading, spacing: 6) {
                Text("This is an example. Give it your own name or photo, or press I have it, and it is yours.")
                    .font(.system(.callout)).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 8) {
                    Button("I have it") { model.change(named: "I have it") { $0.ownEDCExample(thingId: it.id) } }
                        .buttonStyle(HeaderButtonStyle(tint: AppSection.care.color)).focusEffectDisabled()
                        .accessibilityIdentifier("edc-example-mine")
                    if toBuy {
                        Text("On To buy").font(.system(.callout, weight: .semibold)).foregroundStyle(AppSection.actions.color)
                            .accessibilityIdentifier("edc-example-on-list")
                    } else {
                        Button("Put on To buy") { model.change(named: "Put on To buy") { _ = $0.addToBuyList(thing: it) } }
                            .buttonStyle(HeaderButtonStyle(tint: AppSection.actions.color, filled: false)).focusEffectDisabled()
                            .accessibilityIdentifier("edc-example-buy")
                    }
                    Spacer(minLength: 0)
                    if !removing {
                        Button("Remove") { removing = true }
                            .buttonStyle(SmallOutlineButtonStyle(tint: Theme.muted)).focusEffectDisabled()
                            .accessibilityIdentifier("edc-example-remove")
                    }
                }
                if removing {
                    Text("Remove this example everywhere, in AMS Inventory too, with all you wrote on it?")
                        .font(.system(.callout, weight: .semibold)).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true)
                    HStack {
                        Button("Keep it") { removing = false }
                            .buttonStyle(SmallOutlineButtonStyle(tint: AppSection.care.color)).focusEffectDisabled()
                        Spacer()
                        Button("Remove the example") {
                            var gone = false
                            let kept = model.change(named: "Remove \(it.name)") { gone = $0.removeEDCExample(thingId: it.id, today: Today.local) }
                            if kept, gone { dismiss() } else { removeProblem = gone ? "Not removed. Try again." : "It is one of your bags now. Remove it there." }
                        }
                        .buttonStyle(HeaderButtonStyle(tint: AppSection.actions.color)).focusEffectDisabled()
                        .accessibilityIdentifier("edc-example-remove-yes")
                    }
                    if !removeProblem.isEmpty {
                        Text(removeProblem).font(.system(.footnote, weight: .semibold)).foregroundStyle(EDCLook.care)
                    }
                }
            }
            .padding(.vertical, 8)
        }
    }

    private func heading(_ words: String, _ tint: Color) -> some View {
        Text(words).font(.system(.headline)).foregroundStyle(tint).padding(.top, 4)
    }

    private func box<C: View>(@ViewBuilder _ c: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 0) { c() }
            .padding(.horizontal, 12).padding(.vertical, 2).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: 1))
    }

    @ViewBuilder private func howTo(_ it: Item) -> some View {
        let blue = AppSection.home.color, list = Library.howTo(it)
        HStack {
            heading("How to use", blue)
            Spacer()
            EDCIconButton(path: EDCMark.pen, label: "Write how to use it", id: "edc-howto-edit", tint: blue) { steps = true }
        }
        box {
            if list.isEmpty, Library.manualURL(it) == nil {
                Text("Nothing written yet.").font(.system(.callout)).foregroundStyle(Theme.muted).frame(minHeight: Metrics.row)
            }
            ForEach(Array(list.enumerated()), id: \.offset) { n, s in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text("\(n + 1)").font(.system(.footnote, weight: .bold)).foregroundStyle(.white)
                        .frame(width: 20, height: 20).background(Circle().fill(blue))
                    Text(s).font(.system(.callout)).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true)
                }
                .padding(.vertical, 4)
                .accessibilityElement(children: .combine).accessibilityIdentifier("edc-howto-\(n)")
            }
            if let url = Library.manualURL(it) {
                door("Manual", EDCMark.book, blue, "edc-manual") { openURL(url) }
            }
        }
    }

    @ViewBuilder private func care(_ it: Item) -> some View {
        let lines = Library.careLines(it, today: Today.local)
        HStack {
            heading("Care", EDCLook.care)
            Spacer()
            if lines.contains(where: \.due) {
                Button("Done today") { model.change(named: "Care of \(it.name)") { $0.edcCareDone(thingId: thingId, today: Today.local) } }
                    .buttonStyle(HeaderButtonStyle(tint: AppSection.care.color)).focusEffectDisabled()
                    .accessibilityIdentifier("edc-care-done")
            }
        }
        box {
            if lines.isEmpty {
                Text("No care set.").font(.system(.callout)).foregroundStyle(Theme.muted).frame(minHeight: Metrics.row)
            }
            ForEach(Array(lines.enumerated()), id: \.offset) { n, l in
                HStack(spacing: 8) {
                    EDCBadge(kind: .care, size: 22)
                    Text(l.what).font(.system(.callout)).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 8)
                    Text(when(l)).font(.system(.footnote, weight: l.due ? .semibold : .regular)).foregroundStyle(l.due ? EDCLook.care : Theme.muted)
                        .multilineTextAlignment(.trailing)
                }
                .frame(minHeight: Metrics.row)
                .accessibilityElement(children: .combine).accessibilityIdentifier("edc-care-\(n)")
            }
            EDCCareMore(thing: it, tasks: !lines.isEmpty)
        }
    }

    private func when(_ l: Library.CareLine) -> String {
        guard l.every > 0 else { return "no schedule" }
        let often = MAINTENANCE_INTERVALS.first { $0.days == l.every }?.label.lowercased() ?? "every \(l.every) days"
        guard !l.next.isEmpty else { return often }
        return "\(often)\n\(l.due ? "due" : "next") \(Library.dayWords(l.next))"
    }

    @ViewBuilder private func place(_ it: Item) -> some View {
        let at = model.library.edcsOf(thingId: thingId), green = EDCLook.go
        heading("Where it is", green)
        box {
            ForEach(Array(at.belongs.enumerated()), id: \.element.id) { n, p in
                HStack(spacing: 8) {
                    IconMark(path: EDCLook.icon(p.icon), size: 22).foregroundStyle(EDCLook.tint(p.colour))
                    Text(p.name).font(.system(.callout)).foregroundStyle(Theme.ink)
                    Spacer(minLength: 8)
                    if !Library.brokenWords(it).isEmpty || Library.lent(it) != nil {
                        EmptyView()                 // broken or lent out: it is asked for nowhere (0.140)
                    } else if p.id == at.now {
                        Text("now").font(.system(.footnote, weight: .semibold)).foregroundStyle(green)
                    } else {
                        Button("Move here") { model.change(named: "Move \(it.name)") { $0.setEDCPacked(id: p.id, thingId: thingId, true, today: Today.local) } }
                            .buttonStyle(SmallOutlineButtonStyle(tint: EDCLook.tint(p.colour))).focusEffectDisabled()
                            .accessibilityIdentifier("edc-thing-move-\(n)")
                    }
                }
                .frame(minHeight: Metrics.row)
            }
            if !jsTrim(it.storage).isEmpty {
                HStack {
                    Text("Kept at home").font(.system(.callout)).foregroundStyle(Theme.ink); Spacer()
                    Text(it.storage).font(.system(.footnote)).foregroundStyle(Theme.muted)
                }
                .frame(minHeight: Metrics.row)
            }
            // Inventory opens on the thing itself when it has a label code there, else on its list.
            door("Open in AMS Inventory", EDCMark.house, Color(light: 0x3c3489, dark: 0xa9a2ee), "edc-inventory") {
                let code = it.extra["labelCode"]?.stringValue ?? ""
                guard let url = URL(string: code.isEmpty ? "amsinventory://open" : "amsinventory://t/\(code)") else { return }
                openURL(url) { ok in noInventory = !ok }
            }
            if noInventory {
                Text("AMS Inventory is not on this device.").font(.system(.footnote, weight: .semibold)).foregroundStyle(EDCLook.care).padding(.bottom, 6)
            }
            door("New task in PARAGON", EDCMark.paragon, EDCLook.paragon, "edc-thing-task") { said = ""; task = true }
            if !said.isEmpty {
                Text(said).font(.system(.footnote, weight: .semibold)).foregroundStyle(EDCLook.paragon).padding(.bottom, 6)
                    .accessibilityIdentifier("edc-task-sent")
            }
        }
    }

    private var pouchName: String {
        let at = model.library.edcsOf(thingId: thingId).belongs
        return (at.first { $0.id == pouchId } ?? at.first)?.name ?? ""
    }

    private func door(_ words: String, _ mark: String, _ tint: Color, _ id: String, _ press: @escaping () -> Void) -> some View {
        Button(action: press) {
            HStack(spacing: 8) {
                IconMark(path: mark, size: 22)
                Text(words).font(.system(.callout, weight: .semibold))
                Spacer()
                IconMark(path: EDCMark.chevron, size: 16).foregroundStyle(Theme.faint)
            }
            .foregroundStyle(tint).frame(minHeight: Metrics.row).contentShape(Rectangle())
        }
        .buttonStyle(.plain).focusEffectDisabled().accessibilityIdentifier(id)
    }
}

/// How to use a thing: one step a line.
struct HowToEditScreen: View {
    let thingId: String
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var start: String?
    @State private var problem = ""

    var body: some View {
        let blue = AppSection.home.color
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Button("Cancel") { dismiss() }
                    .buttonStyle(BarCancelStyle(tint: blue)).focusEffectDisabled()
                    .keyboardShortcut(.cancelAction).accessibilityIdentifier("edc-howto-cancel")
                Spacer()
                Text("How to use").font(.system(.headline)).foregroundStyle(Theme.ink)
                Spacer()
                Button("Save") { save() }
                    .buttonStyle(HeaderButtonStyle(tint: blue)).focusEffectDisabled()
                    .commandS { save() }.accessibilityIdentifier("edc-howto-save")
            }
            .needsLine($problem, typed: text, id: "edc-howto-problem")
            Text("One step on each line.").font(.system(.footnote)).foregroundStyle(Theme.muted)
            TextEditor(text: $text).font(.system(.body)).scrollContentBackground(.hidden)
                .padding(8).background(RoundedRectangle(cornerRadius: 10).fill(Theme.card))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.line, lineWidth: 1))
                .accessibilityIdentifier("edc-howto-text")
        }
        .padding(16)
        .background(Theme.bg.ignoresSafeArea())
        .onAppear {
            guard start == nil, let it = model.library.items.first(where: { $0.id == thingId }) else { return }
            text = Library.howTo(it).joined(separator: "\n"); start = text
        }
        .asksBeforeDiscarding(start != nil && text != start) { dismiss() }
        #if os(macOS)
        .frame(minWidth: 440, minHeight: 380)
        #endif
    }

    private func save() {
        if model.change(named: "How to use", { _ = $0.updateThing(id: thingId) { Library.setHowTo(&$0, text: text) } }) { dismiss() }
        else { problem = "Not saved. Try again." }
    }
}
