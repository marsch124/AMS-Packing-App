import SwiftUI
import PackingCore
import PackingLibrary

/// One trip, in Packing Mode: its lines under his "When" headings, a tap ticks
/// a line — and that tick is ONE small record, so the other device can tick
/// another line at the same moment and both survive.
struct TripScreen: View {
    /// The trip that was opened. A new trip started from it (Trip settings → Start a
    /// new trip from this one) takes its place on this screen.
    private let openedId: String
    @State private var startedId: String?
    private var tripId: String { startedId ?? openedId }
    /// `place`: opened from a place's code (0.69) — sorted From where, showing only the
    /// lines kept there until its chip is tapped.
    init(tripId: String, place: String? = nil) {
        self.openedId = tripId
        _placeFilter = State(initialValue: place)
    }
    /// Only the lines kept at this place (a place's code, 0.69); nil = every line.
    @State private var placeFilter: String?
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    /// His "When" colours are HIS — pale or bright — so they are made readable for
    /// the screen they land on ("Bad text color twice", 2026-09-26).
    @Environment(\.colorScheme) private var scheme
    /// When / Into / From where / Category / Section — remembered on this device, as
    /// the web app does.
    @AppStorage("ams.view") private var view = "when"
    /// Sections folded away — his ask (2026-09-26): "the list is extremely long".
    /// Remembered per trip and per sorting, one "trip|sorting|heading" per line.
    @AppStorage("ams.trip.folded") private var foldedRaw = ""
    @State private var newName = ""
    /// What Add was missing, said under the field (never a grey button).
    @State private var addNeeds = ""
    /// ＋ Add is open (0.111): its field stands right above the floating bar.
    @State private var adding = false
    @FocusState private var addFocus: Bool
    @State private var reviewing = false
    /// A tapped step on the strip (0.112): Plan opens the pen's page, Refine its own.
    @State private var settingsNow = 0
    @State private var refining = false
    @State private var sweeping = false
    @State private var askingToDelete = false
    /// The line whose place is being chosen (his ask, 2026-09-26: set a place for
    /// "No place set" in one or two taps, without leaving the trip).
    @State private var placing: String?
    /// Move to bag's list, and Where is … kept's, are open (0.149).
    @State private var pickingBag = false
    @State private var pickingPlace = false
    /// What the last Trip settings save did to the list, said under the loop.
    @State private var rebuiltNote = ""
    @State private var newPlace = ""
    /// What Save in Set place was missing, said under it (never a grey button).
    @State private var placeNeeds = ""
    /// The thing opened from Before you go — or from a line's menu, Open thing (0.104).
    @State private var checking: CheckedThing?
    /// The line whose Show note is up (0.104, from its menu): "<group>|<line id>", the copy pressed
    /// (until 0.106 a line could stand under two templates). Never part of a row's key (spec 03, the endless redraw).
    @State private var noteShown: String?
    /// On site is open (their field test, 3 Oct 2026) — Pack to go home is inside it.
    @State private var onSite = false
    /// Unpack is open (0.126) — from its door, or from Home's "still in the bag" line.
    @State private var unpacking = false
    /// Kits opened or folded on this visit (0.70); a kit not in here is open only while
    /// it is checked before each trip and not packed yet.
    @State private var kitOpen: [String: Bool] = [:]
    /// The line just ticked whose bag has pockets: its pockets show under it (0.69) —
    /// "<group>|<line id>", the copy tapped (0.74–0.105 a line could stand under two templates).
    @State private var pocketing: String?
    /// Only the lines still to pack — unticked, not set aside — under the same headings: "Still to pack"
    /// beside "Everything" under Group by (0.108, his ask of 2 Nov 2026: "a mode where I just see all the
    /// items that are not packed, but of course, I need to be able to group them"). Kept per trip on this
    /// device (the trip ids it is on for); a tapped door check turns it on (0.69).
    @AppStorage(TripScreen.onlyLeftKey) private var onlyLeftRaw = ""
    static let onlyLeftKey = "ams.trip.onlyLeft"
    private var onlyUnticked: Bool {
        get { onlyLeftRaw.split(separator: ",").contains { $0 == tripId } }
        nonmutating set {
            var ids = onlyLeftRaw.split(separator: ",").map(String.init).filter { $0 != tripId }
            if newValue { ids.append(tripId) }
            onlyLeftRaw = ids.joined(separator: ",")
        }
    }
    /// A tapped door check for the way home: On site opens, and in it Pack to go home.
    @State private var homeFromDoor = false
    /// The last press that ticked or unticked many lines — a heading's round tick, Clear every
    /// tick in Trip settings — offered back for 6 seconds above the add bar (0.79, his decision
    /// of 13 Oct 2026). One at a time: a new press replaces it.
    @State private var undo: TickUndo?
    /// Several lines selected on the Mac (0.105, his yes of 28 Oct 2026): ⌘-click, ⇧-click, ⌘A; Esc or a
    /// plain click lets them go. 2 or more bring the bar above "Add a thing" (`selectionBar`). Never part of a
    /// row's key — the selection's tint hangs on the row itself, as Pack's light does (spec 03, the endless redraw).
    @State private var picked = LineSelection()
    #if os(macOS)
    /// Space and Esc while lines are selected, read before anything else in the trip's window sees them (0.105).
    @StateObject private var selectKeys = SelectionKeys()
    #endif
    /// The clock the loop's step and the On site door are read by (0.75): read when the trip
    /// opens, again at the next moment the trip turns by the clock alone (`Library.clockTurns`:
    /// it sets off at the time he leaves, or goes to Review) and whenever the app comes back to
    /// the front. So a trip left open at 07:59, leaving at 08:00, is On site at 08:00.
    @State private var clock = Today.now
    @Environment(\.scenePhase) private var scenePhase
    /// The Packing day sheet, open on a station (0.79, spec 07 part 17).
    @State private var daySheet: DayOpen?
    /// The sheet says so when it has really come up (Weigh by itself waits for that).
    @State private var dayAppeared = false
    /// What the Packing day sheet opens on — and whether it opened by itself (the last thing ticked).
    struct DayOpen: Identifiable {
        let station: PackingDayStation
        var byItself = false
        var id: String { station.rawValue + (byItself ? "-itself" : "") }
    }
    /// Bumped to send the trip to its list (the Packing day's Pack).
    @State private var toList = 0
    /// Pack's answer (0.101): the line it brought into view, lit a moment (its id; nil = none) — and which
    /// press of Pack lit it, so a second press lights it again from the start.
    @State private var flash: String?
    @State private var flashToken = 0
    /// Bumped to bring Before you go's To charge into view (a tapped "Charge tonight", 0.87).
    @State private var toCharge = 0
    struct CheckedThing: Identifiable { let id: String; var pouch = false }
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    // His words (2026-09-25): "Where" → "Into" (the bag it goes into), and "From where" —
    // where it is kept at home — "so that I can pick all stuff from a specific location".
    // Section since 0.64 (his ask, 6 Oct 2026): sections "give a visual structure to the
    // packing" — the lines under their templates' section NAMES, in the order they first
    // come, "Everything else" last (`groupBySection`).
    // Template since 0.74 (his ask, 12 Oct 2026): "pack focused on e.g. Bike, Run or Golf" — the lines
    // under the templates they come from, a line on two templates once, under the first (`linesByTemplate`, 0.106).
    // Whose it is since 0.103 (his idea, 27 Oct 2026: "pack everything that we share on my own, so that when
    // she comes home, I have already packed a lot"): the lines under the owner of each thing, "Both have one"
    // last (`linesByWhose`). The property's own name on a thing's page.
    static let views: [(id: String, label: String)] = [("when", "When"), ("container", "Into"), ("stored", "From where"),
                                                       ("category", "Category"), ("section", "Section"),
                                                       ("template", "Template"), ("whose", "Whose it is")]

    /// The middle of a text's FIRST line: its height less the distance between its first
    /// and last baselines is one line's height. A one-line name is centred as before.
    static func firstLineCentre(_ d: ViewDimensions) -> CGFloat {
        (d.height - (d[.lastTextBaseline] - d[.firstTextBaseline])) / 2
    }

    /// Laundry is on AND the trip is long enough for it to cap anything.
    private func washes(_ trip: TripEvent) -> Bool { laundryWashes(trip) }

    /// What a settings save did, in a few words.
    static func saying(_ r: Library.TripRebuilt) -> String {
        switch (r.added, r.removed) {
        case (0, 0): return "Saved. The list is the same."
        case (let a, 0): return "Saved: \(a) new on the list."
        case (0, let g): return "Saved: \(g) no longer on the list."
        case (let a, let g): return "Saved: \(a) new, \(g) no longer on the list."
        }
    }

    private func foldKey(_ label: String) -> String { TripFolds.key(trip: tripId, view: view, heading: label) }
    private func isFolded(_ label: String) -> Bool { TripFolds.isFolded(foldedRaw, foldKey(label)) }
    /// Folding also sweeps out the folds of trips this device no longer has (the spec
    /// pass, 5 Oct 2026: a deleted trip's folds were kept for ever).
    private func toggleFold(_ label: String) {
        foldedRaw = TripFolds.toggled(foldedRaw, foldKey(label), trips: Set(model.library.trips.map(\.id)))
    }

    /// Fold all / Unfold all (0.101, his list of 26 Oct 2026: "toggle or collapse all items with one
    /// click, not only the individual 'From where', 'Into' etc areas"): every heading of this sorting
    /// folded, or — when all are — every one opened. Each heading's own arrow works on as before.
    private func foldAll(_ headings: [String], folded: Bool) {
        withAnimation(.easeInOut(duration: reduceMotion ? 0.2 : 0.3)) {
            foldedRaw = TripFolds.settingAll(foldedRaw, trip: tripId, view: view, headings: headings, folded: folded,
                                             trips: Set(model.library.trips.map(\.id)))
        }
    }

    /// A heading's arrow: folds or opens that heading — and on the Mac, Option-click folds or opens
    /// every heading the way this one goes (the Finder's outline, 0.101).
    private func pressFold(_ label: String, headings: [String]) {
        #if os(macOS)
        if NSEvent.modifierFlags.contains(.option) { foldAll(headings, folded: !isFolded(label)); return }
        #endif
        toggleFold(label)
    }

    /// Beside the sorting (0.101): Fold all while any heading is open, Unfold all once all are
    /// folded. A drawn glyph in a ring the field's height — two chevrons closing on a line (fold
    /// all), or opening from it (unfold all) — filled the trip's green while all are folded; on the
    /// Mac its words beside it. On the iPhone the words did not fit: the sorting's field shrank to
    /// "Fr…" and Pack by voice to "Voice". Selected (for VoiceOver and the tests) when all are folded.
    private func foldAllButton(_ headings: [String]) -> some View {
        let all = TripFolds.allFolded(foldedRaw, trip: tripId, view: view, headings: headings)
        let tint = AppSection.events.color
        return Button { foldAll(headings, folded: !all) } label: {
            HStack(spacing: 5) {
                // On the 24-point grid, then scaled (0.108, his words of 2 Nov 2026: "looks terrible. The arrows
                // are not centered" — framed straight at 18, the 24-unit drawing hung off its middle).
                SVGPath.path(all ? "M7 9l5-5 5 5 M7 15l5 5 5-5" : "M7 4l5 5 5-5 M7 20l5-5 5 5")
                    .stroke(style: StrokeStyle(lineWidth: 2.6, lineCap: .round, lineJoin: .round))
                    .onGrid(18)
                #if os(macOS)
                Text(all ? "Unfold all" : "Fold all").font(.system(.subheadline, weight: .semibold)).lineLimit(1)
                #endif
            }
            .fixedSize()
            .foregroundStyle(all ? Color.white : tint)
            #if os(macOS)
            .padding(.horizontal, 10)
            #else
            .frame(minWidth: Metrics.tap + 6)
            #endif
            .frame(minHeight: Metrics.tap)
            .background(Capsule().fill(all ? tint : tint.opacity(0.10)))
            .overlay(Capsule().stroke(tint, lineWidth: 1.4))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain).focusEffectDisabled()
        .accessibilityIdentifier("trip-fold-all")
        .accessibilityLabel(all ? "Unfold all" : "Fold all")
        .accessibilityAddTraits(all ? .isSelected : [])
        .help(all ? "Open every heading" : "Fold every heading \u{2014} Option-click a heading\u{2019}s arrow does it too")
    }

    /// Group by — "Sorting" until 0.101, his words of 26 Oct 2026: "please change the word 'Sorting'
    /// into 'Grouping', I believe that is more correct": each choice puts the list under headings, so
    /// it is Apple's own name for that, as in the Finder and Files. ONE drop-down since 0.64 — five
    /// pills do not fit an iPhone's line, and he asked for drop-downs everywhere (6 Oct 2026). The
    /// ids stay `trip-view…`. The words stay to the left of its
    /// field, on the same line (his marks, 2026-09-25). Its rows keep the pills' ids,
    /// `trip-view-0…6`; the field is `trip-view`, the word `trip-view-label`.
    /// The groups the lines stand in under the chosen sorting: Template is the library's
    /// (it reads the templates); every other sorting is the web app's `groupBy` — sorted by
    /// Into, a reminder goes in no bag, it stands under "To do" (spec 07, part 12). One rule
    /// in the library (`linesGrouped`), which Take a break's overview reads too (0.77).
    private func groups(_ lines: [Item]) -> [EntryGroup] {
        model.library.linesGrouped(tripId: tripId, sorting: view, lines: lines)
    }

    /// A heading's colour: under When the colour of its first line's "When"; under
    /// Template the Templates violet (the colour template names have in Your things) —
    /// the trip's green for "Added on the trip"; otherwise the trip's green.
    private func headingColour(_ group: EntryGroup) -> Color {
        switch view {
        case "when": return Color(hexString: readableHex(phaseColor(group.entries[0].phase), dark: scheme == .dark))
        case "template" where group.label != Library.addedOnTheTrip: return ThingDetailLine.violet(scheme)
        default: return AppSection.events.color
        }
    }

    private var sorting: some View {
        DropDown(title: "Group by", heading: .inline, options: TripScreen.views.map { ($0.id, $0.label) },
                 selected: TripScreen.views.contains { $0.id == view } ? view : "when",
                 id: DropDownIds(field: "trip-view", list: "trip-view-list", row: "trip-view", title: "trip-view-label"),
                 tint: AppSection.events.color) { view = $0 }
    }

    var body: some View {
        let trip = model.library.trips.first { $0.id == tripId } ?? newEvent()
        let p = progress(trip.entries)
        // Nothing left to decide: every line ticked or set aside. Set aside counts
        // as handled (his choice, 2026-09-23), so it leaves the total.
        let allPacked = p.total > 0 && p.done == p.total
        // Never trap on a repeated id (his E.6 crash, 28 Sep): the first line keeps it.
        let index: [String: Int] = Dictionary(trip.entries.enumerated().map { ($1.id, $0) }, uniquingKeysWith: { first, _ in first })
        // Opened from a place's code: its lines only — and nothing else on the page, so
        // they are what he sees first (his plan, stop A: "the trip opens showing only
        // what to take from the garage"). The chip under Group by shows everything again.
        // A tapped door check (0.69) shows only the lines still unticked; both may hold.
        let placeLines = placeFilter.map { place in trip.entries.filter { Library.isKept($0.storage, at: place) } } ?? trip.entries
        let shownLines = onlyUnticked ? placeLines.filter { !$0.checked && !isSetAside($0) } : placeLines
        // Its kits, read once for every line (0.70, TripKitLine.swift).
        let kits = model.library.kitLines(tripId: tripId)
        let pouches = model.library.edcLines(tripId: tripId, today: Today.iso(clock))       // 0.140
        // Every bag's pockets, asked once for all the lines (0.69).
        let pockets = model.library.pocketsByBag()
        // Where each line comes from (0.74): its templates' icons, before its bag. Sorted by
        // Template the heading says the first; the line says only the others, "also Plane" (0.106).
        let from = view == "template" ? model.library.alsoOnTemplates(tripId: tripId) : model.library.lineTemplates(tripId: tripId)
        // Reminders on things (0.101): each line's, read once for all the lines.
        let remind = model.library.thingReminders(tripId: tripId)
        // What is written about each line's thing (0.104): its menu's Show note, and the Mac's tooltip.
        let notes = model.library.lineNotes(tripId: tripId)
        // The things still in the library, for Open thing (a line typed on the trip has none behind it).
        let things = Set(model.library.items.map(\.id))
        // Where the trip stands in the loop, on the screen's clock — the strip, Take a break and the
        // Packing day read the same answer.
        let step = model.library.loopStep(tripId: tripId, today: Today.iso(clock), time: Today.time(of: clock))
        // The groups, asked once: the list and Fold all (0.101) read the same headings.
        let grouped = groups(shownLines)
        let headings = grouped.filter { !$0.entries.isEmpty }.map(\.label)
        // The lines as the list shows them, top to bottom — the folded headings' left out — for ⇧-click and ⌘A
        // (0.105); and the selected lines in that order, each once.
        let order = grouped.filter { !$0.entries.isEmpty && !isFolded($0.label) }.flatMap { $0.entries.map(\.id) }
        let chosen = picked.ordered(order).compactMap { id in index[id].map { trip.entries[$0] } }
        ScrollViewReader { proxy in
        VStack(spacing: 0) {
            // The top (B, 0.111 — stage 2 of the redesign he picked on 11 Nov 2026): "‹ Trips" at the left,
            // and at the right the pen, Review when it is offered and a full-colour Done — all on one centre
            // line, as since 0.73. Under it the name as a big green title, and one line of where it stands:
            // "0 of 7 packed · 7 left · about 5 min · from 4 Dec". Until 0.110 the name was Title 3 on
            // the buttons' line and the count "0/7" under it.
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .center, spacing: 8) {
                    BackArrow(title: "Trips", tint: AppSection.events.color, id: "trip-back") { dismiss() }
                    Spacer(minLength: 8)
                    // After the trip: what did I use, what did I miss. Once, then it says so —
                    // by the one rule every screen uses (the spec pass, 5 Oct 2026: a trip with
                    // only a review time looked reviewed on its card and offered Review here) —
                    // in the Trips row's own badge (0.73).
                    if Library.isReviewed(trip) {
                        TripStateBadge(state: .reviewed).fixedSize()
                            .accessibilityIdentifier("trip-reviewed")
                    } else if model.library.offersReview(tripId: tripId, today: Today.iso(clock), time: Today.time(of: clock))
                                || (TripScreen.reviewAtPack && !trip.entries.isEmpty) {
                        // Only once the trip has started — On site or later; a trip with no dates as
                        // before (0.84, his yes of 15 Oct 2026: "is that really necessary?" beside Done
                        // while he packed). The loop strip's Review step is unchanged.
                        // In the Templates (Refine) violet — what a review teaches goes to the templates
                        // (0.81, his pick of variant A, 14 Oct 2026); Done stays the trip's green.
                        Button("Review") { reviewing = true }
                            .buttonStyle(HeaderButtonStyle(tint: TripHeaderTone.review.ringColour, filled: false,
                                                           words: TripHeaderTone.review.wordsColour)).focusEffectDisabled()
                            .font(.system(.body, weight: .semibold))
                            .accessibilityIdentifier("trip-review")
                    }
                    // Its settings, after it is made (the gap list's first High item): the pen.
                    TripSettingsDoor(tripId: tripId, openNow: settingsNow, rebuilt: { rebuiltNote = TripScreen.saying($0) },
                                     startedAgain: { new in
                        let from = trip.name
                        startedId = new.id
                        rebuiltNote = "New trip from \u{201C}\(from)\u{201D}: \(new.entries.count) things, nothing ticked. Its dates are under the pen."
                    }, cleared: { change in undo = change.isEmpty ? nil : .cleared(change, step: model.lastStep) })
                    .environmentObject(model)
                    Button("Done") {
                        #if os(macOS)
                        // Esc is the selection's while lines are selected (0.105) — and an Esc that comes a moment
                        // after one that let them go is not taken as a second, closing the trip (GitHub's Mac).
                        if selectKeys.isSelectionsEscape(NSApp.currentEvent) { picked.clear(); return }
                        #endif
                        dismiss()
                    }
                        .buttonStyle(HeaderButtonStyle(tint: AppSection.events.color, filled: true)).focusEffectDisabled()
                        .font(.system(.body, weight: .semibold)).foregroundStyle(AppSection.events.color)
                        // Escape closes it, as Done does (the spec pass, 5 Oct 2026 — on the Mac,
                        // and on an iPhone with a keyboard).
                        // …unless lines are selected (0.105): then Esc lets them go, as in the Finder (`SelectionKeys`).
                        // …and not while one of its two searched lists is open: Escape is that list's.
                        .pageKey(.cancelAction, when: !pickingBag && !pickingPlace)
                        .commandS(when: !pickingBag && !pickingPlace) { dismiss() }                         // ⌘S = Done (0.103)
                        .accessibilityIdentifier("trip-done")
                }
                .frame(minHeight: Metrics.tap)
                // The name: Large Title in the trip's green (B), the whole name — two lines before it shrinks.
                Text(trip.name.isEmpty ? "Untitled event" : trip.name)
                    .font(.system(.largeTitle, weight: .bold)).foregroundStyle(AppSection.events.color)
                    .lineLimit(2).minimumScaleFactor(0.6)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("trip-name")
                HStack(alignment: .center, spacing: 8) {
                    // One line when it fits; else the count and what's left on the first, the day under it.
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 0) { statusWords(trip, p: p, allPacked: allPacked, step: step, apart: true) }
                        VStack(alignment: .leading, spacing: 1) {
                            HStack(spacing: 0) { statusWords(trip, p: p, allPacked: allPacked, step: step, apart: true, part: .count) }
                            HStack(spacing: 0) { statusWords(trip, p: p, allPacked: allPacked, step: step, apart: true, part: .day) }
                        }
                        VStack(alignment: .leading, spacing: 1) { statusWords(trip, p: p, allPacked: allPacked, step: step, apart: false) }
                    }
                    Spacer(minLength: 8)
                    // Take a break (0.77, his yes of 13 Oct 2026; spec 07 part 16): at the calm
                    // end of the count's line, while the trip is at Pack with something left.
                    if !allPacked, step == .pack {
                        TakeABreakButton(tripId: tripId).environmentObject(model)
                    }
                }
            }
            .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 10)
            // Where this trip stands in the loop (his picture, 2026-09-27); a tap shows it whole.
            LoopDoor(here: step, onStep: { open($0, trip) })
                .frame(maxWidth: .infinity, alignment: .leading)
                // 6 under it (10 until 0.104, his arrows of 28 Oct 2026: a tad tighter). A segmented
                // control since 0.111, right under the title's line.
                .padding(.horizontal, 16).padding(.bottom, 6)
            // The Packing day (0.79, his yes of 13 Oct 2026; spec 07 part 17): the Pack step's stations,
            // right under the strip, while the trip is being packed — not on a place's view.
            if step == .pack, placeFilter == nil, let day = model.library.packingDay(tripId: tripId) {
                PackingDayRow(day: day, tripId: tripId) { station in
                    if station == .pack { toList += 1 } else { daySheet = DayOpen(station: station) }
                }
                .padding(.horizontal, 16).padding(.top, -2).padding(.bottom, 4)   // 8 until 0.104
                .sheet(item: $daySheet) { open in
                    PackingDaySheet(tripId: tripId, start: open.station, byItself: open.byItself, appeared: { dayAppeared = true }) {
                        // After the sheet has gone: the list is on this screen.
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { toList += 1 }
                    }
                    .environmentObject(model)
                }
            }
            if !rebuiltNote.isEmpty {
                Text(rebuiltNote)
                    .font(.system(.subheadline, weight: .semibold)).foregroundStyle(AppSection.events.color)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16).padding(.bottom, 8)
                    .accessibilityIdentifier("trip-rebuilt")
            }
            KeyboardAwayScroll {
                // The card is deliberately OUTSIDE the lazy stack: a lazy row is
                // thrown away and rebuilt as it scrolls off, which loses what he
                // has typed into it (found by the test, 2026-09-23).
                VStack(alignment: .leading, spacing: 4) {
                if placeFilter == nil {
                // Before you start, the weather and the bags (B, 0.111): rows of ONE grouped list, as in
                // Apple's Settings — until 0.110 three cards. Before you start (his yes of 14 Oct 2026, spec 07
                // part 19) above everything, while the trip is at Plan or at Pack with nothing packed yet; the
                // weather only until he sets off (0.108, his words of 2 Nov 2026 in Torremolinos: "Please stop
                // this."); the bags once something is in one.
                topGroup(trip)
                    .padding(.horizontal, 16)
                // Before you go (0.77, his yes of 13 Oct 2026): only when something needs him — ONE card for
                // what would stop him at the airport (his ideas 4 and 5), the reminders due and To charge (spec
                // 07 part 15). Under Before you start, as since 0.83.
                BeforeYouGoCard(tripId: trip.id) { checking = CheckedThing(id: $0) }.environmentObject(model)
                    .padding(.top, Metrics.cardGap).padding(.horizontal, 16)
                // Trip papers (0.125): bookings, boarding passes, the hotel — on the device, so offline too.
                TripPapersCard(tripId: trip.id).environmentObject(model).id("papers-\(trip.id)")
                    .padding(.top, Metrics.cardGap).padding(.horizontal, 16)
                // On site (their field test, 3 Oct 2026; Pack to go home, his idea 13, is in
                // it now): once the trip has begun, or something was bought on site.
                if model.library.onSiteBegun(tripId: trip.id, today: Today.iso(clock), time: Today.time(of: clock)) {
                    onSiteDoor(trip)
                        .padding(.top, Metrics.cardGap).padding(.horizontal, 16)
                }
                // Unpack (0.126, his idea 1): back home, each thing into its room.
                if model.library.unpackOffered(tripId: trip.id, today: Today.iso(clock), time: Today.time(of: clock)) {
                    unpackDoor(trip)
                        .padding(.top, Metrics.cardGap).padding(.horizontal, 16)
                }
                }
                // Group by and Pack by voice moved to the floating bar at the foot in 0.111 (B); this anchor
                // stays where the list starts, for the Packing day's Pack and for a tapped "Charge tonight".
                Color.clear.frame(height: 1).id(TripScreen.listTop)
                if let place = placeFilter { placeChip(place) }
                #if DEBUG
                if AMSPackingApp.testing && ProcessInfo.processInfo.arguments.contains("-showDoorChecks") {
                    DoorCheckList(tripId: tripId).padding(.horizontal, 16).padding(.top, 4)
                }
                if AMSPackingApp.testing && ProcessInfo.processInfo.arguments.contains("-showTripMessages") {
                    TripMessageList(tripId: tripId).padding(.horizontal, 16).padding(.top, 4)
                }
                #endif
                if p.total > 0 { showRow(left: p.total - p.done, headings: headings) }
                if onlyUnticked && placeFilter == nil && shownLines.isEmpty {
                    Text("Everything is packed. Everything shows the whole list.")
                        .font(.system(.subheadline)).foregroundStyle(Theme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 16).padding(.top, 10)
                        .accessibilityIdentifier("trip-left-none")
                }
                if placeFilter != nil && shownLines.isEmpty {
                    Text("Nothing on this trip is kept here. Tap the place above to see every line.")
                        .font(.system(.subheadline)).foregroundStyle(Theme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 16).padding(.top, 10)
                        .accessibilityIdentifier("trip-place-none")
                }
                // No space between lines: each is as tall as its words (`Metrics.line`).
                LazyVStack(alignment: .leading, spacing: 0) {
                    // One level of groups; inside a group the lines keep the trip's own order.
                    // (The web app nests: When → by bag inside; the others → by When inside.)
                    ForEach(Array(grouped.enumerated()), id: \.offset) { g, group in
                        if !group.entries.isEmpty {
                            // The heading, and one press to tick the whole section
                            // (his ask: "so that I could toggle all done").
                            let mine = group.entries.filter { !isSetAside($0) }
                            let sectionDone = !mine.isEmpty && mine.allSatisfy { $0.checked }
                            let folded = isFolded(group.label)
                            let ticked = mine.filter { $0.checked }.count
                            HStack(spacing: 8) {
                                // Fold the section away, or open it again. The arrow is its own
                                // button: the Mac folds a button's texts into the button, and the
                                // heading's name must stay a text of its own.
                                Button { pressFold(group.label, headings: headings) } label: {
                                    SVGPath.path("M9 6l6 6-6 6")
                                        .stroke(style: StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round))
                                        .onGrid(Metrics.glyph)
                                        .rotationEffect(.degrees(folded ? 0 : 90))
                                        .foregroundStyle(Theme.ink)
                                        .frame(width: Metrics.lineButton - 6, height: Metrics.line).contentShape(Rectangle())
                                }
                                .buttonStyle(.plain).focusEffectDisabled()
                                .accessibilityIdentifier("trip-group-\(g)-fold")
                                .accessibilityLabel(folded ? "Open \(group.label)" : "Fold \(group.label)")
                                // Done (0.82, spec 07 part 20): the words and the count in the trip's
                                // green, on a soft green band — under When the "When" colour comes back
                                // when a line is unticked.
                                Text(group.label)
                                    .font(.system(.subheadline, weight: .semibold))
                                    .foregroundStyle(sectionDone ? GroupProgressMark.words(scheme) : headingColour(group))
                                    .accessibilityIdentifier("trip-group-\(g)-label")
                                    .onTapGesture { toggleFold(group.label) }
                                // The plain count (0.127, the sign check of 19 Nov 2026): no ring beside it any
                                // more — a dead ring next to the live round tick at the right end looked like
                                // two ticks. The round tick is the heading's only tick. Its words are its label.
                                Text("\(ticked)/\(mine.count)")
                                    .font(.system(.footnote, weight: .semibold).monospacedDigit())
                                    .foregroundStyle(sectionDone ? GroupProgressMark.words(scheme) : Theme.muted)
                                    .accessibilityLabel(mine.isEmpty ? "" : sectionDone ? "all packed" : "\(ticked) of \(mine.count) packed")
                                    .accessibilityIdentifier("trip-group-\(g)-progress")
                                Spacer()
                                // Only while the section has something to tick: with every line set
                                // aside there is nothing, and a switched-off grey circle is what his
                                // rule forbids (the spec pass, 5 Oct 2026) — the space stays, so the
                                // heading does not jump.
                                if mine.isEmpty {
                                    Color.clear.frame(width: Metrics.lineButton, height: Metrics.line)
                                } else {
                                    Button {
                                        // What it changed, offered back as Undo (0.79): exactly those ticks.
                                        var change: TicksChanged?
                                        // Edit ▸ Undo names it after the heading (0.105): "Tick Toiletries".
                                        let heading = jsTrim(group.label)
                                        model.change(named: heading.isEmpty ? nil : "\(sectionDone ? "Untick" : "Tick") \(heading)") {
                                            change = $0.setChecked(!sectionDone, tripId: tripId, entryIds: mine.map(\.id))
                                        }
                                        if let change, !change.isEmpty { undo = .heading(change, group: group.label, step: model.lastStep) }
                                    } label: {
                                        TickCircle(on: sectionDone, tint: AppSection.events.color, ring: sectionDone ? nil : Theme.line)
                                            .frame(width: Metrics.lineButton, height: Metrics.line).contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain).focusEffectDisabled()
                                    .accessibilityIdentifier("trip-group-\(g)-all")
                                    .accessibilityLabel(sectionDone ? "Untick \(group.label)" : "Tick all of \(group.label)")
                                    .accessibilityAddTraits(sectionDone ? .isSelected : [])
                                }
                            }
                            // A done group's soft green band (0.82), a little past the row on each side.
                            .background {
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(AppSection.events.color.opacity(scheme == .dark ? 0.18 : 0.10))
                                    .padding(.horizontal, -6)
                                    .opacity(sectionDone ? 1 : 0)
                                    .accessibilityHidden(true)
                            }
                            .animation(.easeInOut(duration: reduceMotion ? 0.2 : 0.3), value: sectionDone)
                            // A little air above a heading, none under it (12 points above,
                            // and 36-point buttons, until 0.67) — 10 from 0.111, the lines in a card under it;
                            // 6 again since 0.127, his choice of 22 Nov 2026 (the spec's: the words about 12 pt
                            // under the line above; 10 left 16 on the iPhone). 2 under it, as since 0.111.
                            .padding(.top, 6).padding(.bottom, 2)
                            if !folded {
                            ForEach(Array(group.entries.enumerated()), id: \.element.id) { place, line in
                                let n = index[line.id] ?? 0
                                let aside = isSetAside(line)
                                let needsPlace = view == "stored" && group.label == "No place set"
                                VStack(alignment: .leading, spacing: 0) {
                                VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 4) {
                                    Button {
                                        #if os(macOS)
                                        if select(line, order: order) { return }
                                        #endif
                                        tick(line, g: g, aside: aside, pockets: pockets)
                                    } label: {
                                        PackLine(line: line, nights: qtyNights(trip), tint: Color(hexString: readableHex(phaseColor(line.phase), dark: scheme == .dark, graphic: true)),
                                                 showBag: view != "container", washed: washes(trip),
                                                 kitWords: kits[line.id]?.insideWords ?? "",
                                                 from: from[line.id] ?? [], fromId: "trip-line-\(n)-from", also: view == "template",
                                                 remindLeft: (remind[line.id] ?? []).filter { !$0.done }.count,
                                                 with: model.library.withNames(line), markId: "trip-line-\(n)")
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityIdentifier("trip-line-\(n)")
                                    .accessibilityValue(PackLine.count(line, qtyNights(trip), washed: washes(trip)))
                                    .accessibilityAddTraits(line.checked ? .isSelected : [])
                                    #if os(macOS)
                                    // The pointer resting on a line shows what is written about its thing (0.104).
                                    .help(Library.lineNotesTip(notes[line.id] ?? []))
                                    #endif
                                    // A kit: the arrow that shows what is inside it (0.70).
                                    if let kit = kits[line.id] {
                                        KitFoldButton(open: kitIsOpen(kit, line), name: line.name, id: "trip-line-\(n)-kit") {
                                            kitOpen[line.id] = !kitIsOpen(kit, line)
                                        }
                                    }
                                    // ⊘ "not this time" — one tap, his call, no confirmation; ↻ takes it back.
                                    Button {
                                        model.change { _ = $0.setAside(!aside, tripId: tripId, entryId: line.id) }
                                    } label: {
                                        // As tall as the line, no taller; wide enough to hit.
                                        AsideMark(back: aside).onGrid(Metrics.glyph)
                                            .frame(width: Metrics.lineButton, height: Metrics.line)
                                            .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain).focusEffectDisabled()
                                    .accessibilityIdentifier("trip-line-\(n)-aside")
                                    .accessibilityLabel(aside ? "Take it this time" : "Not this time")
                                }
                                // The line's menu (0.104, his ask of 28 Oct 2026): right-click on the Mac, a
                                // press held on the iPhone — a tap still ticks. Spec 03, "A line's menu".
                                #if os(iOS)
                                .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: 8))
                                #endif
                                .contextMenu {
                                    lineMenu(line, n: n, g: g, aside: aside, notes: notes[line.id] ?? [],
                                             thing: line.sourceItemId.flatMap { things.contains($0) ? $0 : nil }, pockets: pockets,
                                             many: chosen.count > 1 && picked.contains(line.id) ? chosen : [])
                                }
                                // A kit (0.70): what is missing from it, what is worth saying, what is inside.
                                if let kit = kits[line.id] { kitParts(kit, line, n: n, trip: trip) }
                                // An EDC pouch (0.140): how it stands; a tap opens it.
                                if let p = pouches[line.id] { EDCTripPart(line: p, n: n) { checking = CheckedThing(id: p.pouch.id, pouch: true) } }
                                // Which pocket (0.69): one short row of small pills under the line just
                                // ticked — tap one, or ignore it.
                                if pocketing == "\(g)|\(line.id)", line.checked, let choices = pockets[normName(line.container)], Library.asksPocket(choices) {
                                    PocketPills(pockets: choices, chosen: Library.pocket(line), tint: AppSection.events.color,
                                                id: "trip-line-\(n)-pocket") { picked in
                                        let id = tripId, entry = line.id
                                        model.change { _ = $0.setPocket(picked, tripId: id, entryId: entry) }
                                        pocketing = nil
                                    }
                                    .padding(.leading, Metrics.mark + 8).padding(.bottom, 4)
                                }
                                // On its own line under the name, so the name keeps its width.
                                if needsPlace {
                                    if placing == line.id { placePanel(line) }
                                    else {
                                        Button { placing = line.id; newPlace = ""; placeNeeds = "" } label: {
                                            Text("Set place").font(.system(.footnote, weight: .semibold))
                                                .foregroundStyle(AppSection.events.color)
                                                .padding(.horizontal, 10).frame(minHeight: Metrics.chip)
                                                .overlay(Capsule().stroke(AppSection.events.color, lineWidth: 1.2))
                                                .contentShape(Capsule())
                                        }
                                        .buttonStyle(.plain).focusEffectDisabled()
                                        .padding(.leading, Metrics.mark + 8).padding(.bottom, 4)
                                        .accessibilityIdentifier("trip-line-\(n)-place")
                                    }
                                }
                                }
                                // Bug B1 (his Mac, 2026-09-26): a row kept showing NO tick while the
                                // stored trip — and the section's own count — had it ticked. Not
                                // reproduced on demand; this makes the row's face rebuild whenever its
                                // tick or its set-aside changes, so it cannot be left showing an old state
                                // — and when its place panel opens or closes, its pocket pills come or
                                // go, or the nights change.
                                .id("\(line.checked)|\(aside)|\(placing == line.id)|\(qtyNights(trip))|\(pocketing == "\(g)|\(line.id)")|\(Library.pocket(line))|\((remind[line.id] ?? []).filter { !$0.done }.count)")
                                // Ticked: its thing's reminders still open, right under it (0.101) —
                                // outside the box above, so one ticked here can stay a moment, struck through.
                                if line.checked, let rows = remind[line.id] {
                                    ThingRemindersUnder(tripId: tripId, rows: rows, n: n).environmentObject(model)
                                }
                                }
                                // In its section's card (B, 0.111): 10 inside it at each side.
                                .padding(.horizontal, 10)
                                // Show note (0.104): over the list, pointing at this line — on the row itself, outside
                                // the box whose key renews its face, so a tick arriving meanwhile leaves it up.
                                .popover(isPresented: noteBinding("\(g)|\(line.id)"), arrowEdge: .bottom) {
                                    LineNoteCard(name: line.name, notes: notes[line.id] ?? []) { noteShown = nil }
                                }
                                // Pack's answer (0.101): this line lit a moment, the trip's green, softly.
                                .background {
                                    #if os(macOS)
                                    // Selected (0.105): the system's selection colour — his accent colour in System
                                    // Settings, as the Finder's and Mail's rows — as a tint, so the line's own colours
                                    // stay readable, day and night.
                                    if picked.contains(line.id) {
                                        RoundedRectangle(cornerRadius: 6)
                                            .fill(SelectionKeys.colour.opacity(scheme == .dark ? 0.34 : 0.20))
                                            .padding(.horizontal, -6)
                                            .accessibilityHidden(true)
                                    }
                                    #endif
                                    if flash == line.id {
                                        RoundedRectangle(cornerRadius: 8)
                                            .fill(AppSection.events.color.opacity(scheme == .dark ? 0.30 : 0.18))
                                            .padding(.horizontal, -6)
                                            .accessibilityHidden(true)
                                    }
                                }
                                // What the fill says, as an element of its own — a few points at the row's edge,
                                // never over the line: the fill as an element covered the line's own centre,
                                // and on the Mac the line then answered "not hittable" while it was lit
                                // (GitHub's Mac, 27 Oct 2026, probe).
                                .overlay(alignment: .leading) {
                                    if flash == line.id {
                                        Color.clear.frame(width: 4, height: 4)
                                            .accessibilityElement()
                                            .accessibilityLabel("Next to pack")
                                            .accessibilityIdentifier("trip-flash-\(n)")
                                    }
                                }
                                .animation(.easeOut(duration: 0.6), value: flash == line.id)
                                #if os(macOS)
                                // Selected, as an element of its own for the tests — at the row's foot, never over the line.
                                .overlay(alignment: .bottomLeading) {
                                    if picked.contains(line.id) {
                                        Color.clear.frame(width: 4, height: 4)
                                            .accessibilityElement()
                                            .accessibilityLabel(AMSPackingApp.testing ? "Selected · \(selectKeys.said)" : "Selected")
                                            .accessibilityIdentifier("trip-picked-\(n)")
                                    }
                                }
                                #endif
                                // The row ITSELF is a new row only when it MOVES — to another section, or up
                                // or down in its own: a lazy row that moved kept its old face ("Set place"
                                // still showing under the place just chosen — the same staleness, seen
                                // 2026-09-26 in the Set place test, and again on 20 Oct 2026 without this).
                                // Never on a tick (0.96): until then the whole key above sat here, so a tick
                                // gave the lazy list a NEW row in the same place, and with the keyboard up —
                                // the list a window one line tall — iOS redrew the list without end: the trip
                                // froze for good (GitHub's way-home tests since 0.88). A row that stays where
                                // it is takes its changes in place, and the key above renews its face.
                                // Spec 03, the trip's list.
                                // Its cell of the section's card (B, 0.111): rounded at the section's top and foot,
                                // a hairline over every line but the first. Behind the light and the selection.
                                .background { LineCell(first: place == 0, last: place == group.entries.count - 1) }
                                .id("\(line.id)|\(group.label)|\(place)")
                            }
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)

                if placeFilter == nil {
                // Tick everything and Clear every tick stood here until 0.79 — "two very risky
                // buttons" (his decision of 13 Oct 2026): Clear every tick is in Trip settings now.
                // The web app's Excel button (the trip as a spreadsheet) and its Share (a
                // link, a QR code when it fits, or a file) — two real buttons side by side,
                // his test D.22.
                // Share went to the floating bar in 0.111 (B); Save as Excel stays here, alone.
                TripExcelButton(tripId: tripId).environmentObject(model)
                    .padding(.horizontal, 16).padding(.top, 12)
                // After the review: the trip's page in his Obsidian vault (0.70, spec 07 part 8)
                // — at the foot since 0.73, under Excel and Share and in their style (his ask,
                // 12 Oct 2026; until then a card at the top). Only Delete comes after it.
                if Library.isReviewed(trip) {
                    VaultCard(tripId: trip.id).environmentObject(model)
                        .padding(.horizontal, 16).padding(.top, 12)
                }
                // Last on the screen, quiet and red, and it asks first — his rule for
                // removing anything. His two test trips had no way out (2026-09-26).
                deleteTrip(trip)
                    .padding(.horizontal, 16).padding(.top, 18)
                }
                }
                .padding(.bottom, 16)
            }
            .sheet(item: $checking) { c in
                if c.pouch { EDCScreen(pouchId: c.id).environmentObject(model) } else { ThingEditor(itemId: c.id).environmentObject(model) }
            }
            // The Packing day's Pack (0.101, his ask of 26 Oct 2026 — a tap on Pack "only scrolls to the
            // list, nothing visible if already there"): the first line not packed yet comes to the
            // middle and its row is lit a moment, then fades — as iOS Settings lights the row a search
            // opens. With everything packed (or folded away): the top of the list, as before.
            .onChange(of: toList) { _, _ in
                let next = TripScreen.firstToPack(groups(shownLines)) { isFolded($0) }
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.35)) {
                    if let next { proxy.scrollTo(next.row, anchor: .center) } else { proxy.scrollTo(TripScreen.listTop, anchor: .top) }
                }
                if let next { light(next.line) }
            }
            // A tapped "Charge tonight" (0.87): To charge in view — centred, so a part near the top
            // does not move and the card's heading stays above it.
            .onChange(of: toCharge) { _, _ in
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.35)) { proxy.scrollTo(TripScreen.chargeAnchor, anchor: .center) }
            }
            // The foot (B, 0.111): over the list's end, a floating glass bar — Share, Pack by voice and Group by
            // at the left, a full-colour "＋ Add" at the right. ＋ Add opens the field right above the bar
            // (until 0.110 "Add a thing to this trip" stood across the foot always, Excel and Share beside
            // each other under the list, Group by above it). Above them, as before: Undo for 6 seconds after a
            // heading's round tick or Clear every tick (0.79), and on the Mac the bar of several lines selected.
            .safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(spacing: 8) {
                    if let u = undo, u.change.tripId == tripId, model.stillUndoable(u.step) {
                        TickUndoBar(undo: u, act: {
                            // The press's step, through Edit ▸ Undo's history (0.105) — ⌘Z and this bar take back
                            // the same step once. Not in the history (a restore forgot it): exactly those ticks, as before.
                            if !model.undoStep(u.step) { model.change { _ = $0.undo(u.change) } }
                            undo = nil
                        }, gone: { if undo?.id == u.id { undo = nil } })
                    }
                    #if os(macOS)
                    // Several lines selected (0.105): what can be done to them all at once, right above the bar.
                    if chosen.count > 1 { selectionBar(chosen) }
                    #endif
                    // "Also the tripod" — a thing for THIS trip only, typed on the spot. Not while one place's
                    // lines are shown: a line typed here has no place, and would vanish.
                    if placeFilter == nil && adding { addPanel }
                    footBar(trip)
                }
                .padding(.bottom, 6)
            }
        }
        }
        .onAppear { if placeFilter != nil { view = "stored" } }
        #if os(macOS)
        .background { selectionKeys(order: order) }
        .background { WindowReader { selectKeys.window = $0 } }
        .onAppear { selectKeys.start() }
        .onDisappear { selectKeys.stop() }
        .onChange(of: picked.isEmpty, initial: true) { _, none in selectKeys.active = !none }
        .onChange(of: selectKeys.space) { _, _ in
            let open = chosen.filter { !isSetAside($0) }
            tickSelection(open.contains { !$0.checked }, chosen)
        }
        .onChange(of: selectKeys.escape) { _, _ in picked.clear() }
        #endif
        // Only lines still shown stay selected: a heading folded, another grouping, a line gone (0.105).
        .onChange(of: order) { _, shown in
            var still = picked
            still.keep(only: shown)
            if still != picked { picked = still }
        }
        .onChange(of: tripId) { _, _ in picked.clear() }
        .background {
            // Everything packed: the screen itself says so. The green is painted ON
            // the background, not under it, or the opaque one hides it.
            ZStack {
                Theme.bg
                if allPacked { AppSection.events.color.opacity(0.34) }
            }
            .ignoresSafeArea()
            .animation(.easeInOut(duration: 0.5), value: allPacked)
        }
        .sheet(isPresented: $reviewing) { ReviewScreen(tripId: tripId).environmentObject(model) }
        .sheet(isPresented: $unpacking) { UnpackScreen(tripId: tripId).environmentObject(model) }
        .sheet(isPresented: $refining) { RefineScreen().environmentObject(model) }
        // On site's page — from its door or from the strip's step (0.112; on the door until then).
        .sheet(isPresented: $onSite, onDismiss: { homeFromDoor = false }) {
            OnSiteScreen(tripId: tripId, openHome: homeFromDoor).environmentObject(model)
        }
        .accessibilityElement(children: .contain)
        .overlay(alignment: .top) {
            // The moment: ONE sweep down the screen, never a blink — a blinking
            // screen keeps demanding attention after the news is delivered.
            if sweeping {
                LinearGradient(colors: [AppSection.events.color.opacity(0.55), AppSection.events.color.opacity(0.0)],
                               startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .accessibilityHidden(true)
            }
        }
        .onChange(of: allPacked) { _, packed in
            // Everything packed: a break waiting for this trip goes with it (0.77, spec 07 part 16).
            if packed, !Library.breakUntil(trip).isEmpty {
                let id = tripId
                model.change { _ = $0.setBreak(until: nil, tripId: id) }
            }
            // …and the Packing day opens Weigh by itself, once (0.79, spec 07 part 17 rule 9).
            if packed { weighByItself() }
            guard packed, !reduceMotion else { return }
            withAnimation(.easeOut(duration: 0.45)) { sweeping = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                withAnimation(.easeIn(duration: 0.55)) { sweeping = false }
            }
        }
        .holdsPageKeys()
        .accessibilityIdentifier("trip-detail")
        #if os(macOS)
        .frame(minWidth: 520, minHeight: 640)
        // Quick open (⌘K, 0.105) offers this trip's commands while its page is in front.
        .background(TripPageMark(tripId: tripId))
        #endif
        .onAppear(perform: takeFocus)
        .onChange(of: model.tripFocus) { _, _ in takeFocus() }
        // The step turns by itself while he looks (0.75): ONE sleep, to the next moment the
        // trip turns by the clock — a new time saved in Trip settings moves it, and one
        // already passed wakes it at once. Half a second over, so the minute has turned.
        .task(id: nextTurn(trip)) {
            guard let at = Today.moment(nextTurn(trip)) else { return }
            let wait = at.timeIntervalSince(Today.now) + 0.5
            if wait > 0 { try? await Task.sleep(for: .seconds(wait)) }
            guard !Task.isCancelled else { return }
            clock = Today.now
        }
        .onChange(of: scenePhase) { _, phase in if phase == .active { clock = Today.now } }
    }

    /// The floating bar at a trip's foot (B, 0.111).
    private func footBar(_ trip: TripEvent) -> some View {
        HStack(spacing: 10) {
            HStack(spacing: 2) {
                if placeFilter == nil {
                    // Share (a link, a QR code when it fits, or a file) — the mark alone, as in Apple's toolbars.
                    ShareDoor(id: "trip-share", bare: true) {
                        ShareOffer(title: "Share \u{201C}\(trip.name)\u{201D}", link: model.library.shareLink(tripId: tripId),
                                   file: model.library.shareFile(tripId: tripId))
                    }
                }
                #if os(iOS)
                // Pack by voice (0.71, spec 07 part 10): the microphone; the panel gone, Weigh may open now if
                // the walk packed the last thing (0.79).
                VoiceSortingRow(tripId: tripId, compact: true) { sorting } closed: { weighByItself() }
                #else
                sorting
                #endif
            }
            .padding(.leading, 8).padding(.trailing, 14)
            .frame(minHeight: Metrics.tap + 8)
            .glassBar()
            Spacer(minLength: 0)
            if placeFilter == nil && !adding {
                // Always full colour (his rule for a main button).
                Button { adding = true; addFocus = true } label: {
                    HStack(spacing: 5) {
                        SVGPath.path("M12 5v14M5 12h14")
                            .stroke(style: StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round))
                            .onGrid(Metrics.glyph * 0.85)
                        Text("Add").font(.system(.body, weight: .semibold))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16).frame(minHeight: Metrics.tap + 8)
                    .background(Capsule().fill(AppSection.events.color))
                    .shadow(color: .black.opacity(0.15), radius: 6, y: 2)
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain).focusEffectDisabled()
                .accessibilityIdentifier("trip-add-open")
                .accessibilityLabel("Add a thing to this trip")
            }
        }
        .padding(.horizontal, 16)
    }

    /// ＋ Add's field (0.111), right above the bar: "Add a thing to this trip", Add — always in colour; pressed
    /// with nothing typed it says so under the field — and Bought on site once something is typed (his idea 12:
    /// on the list in one go, in hand already). It stays open to add several; ✕ closes it.
    private var addPanel: some View {
        VStack(alignment: .leading, spacing: 8) {
            addSuggestions
            if jsTrim(newName).isEmpty { EDCTripChips(tripId: tripId).environmentObject(model) }
            addRow
        }
        .needsLine($addNeeds, typed: newName, id: "trip-add-needs")
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 16).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line, lineWidth: 1))
        .shadow(color: .black.opacity(0.10), radius: 8, y: 2)
        .padding(.horizontal, 16)
    }

    /// His own things as he types (0.112, his ask of 11 Nov 2026: "＋ Add could suggest your own things as you
    /// type"): up to four whose name matches, those starting with what he typed first, none already on the
    /// trip. A tap puts that very thing on — its bag, its When, its weight — and what goes with it.
    @ViewBuilder private var addSuggestions: some View {
        let found = model.library.addSuggestions(tripId: tripId, typed: newName)
        if !found.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(Array(found.enumerated()), id: \.element.id) { n, thing in
                        Button {
                            model.change { _ = $0.addOwnThing(tripId: tripId, itemId: thing.id) }
                            newName = ""; addNeeds = ""; addFocus = true
                        } label: {
                            HStack(spacing: 4) {
                                SVGPath.path("M12 5v14M5 12h14")
                                    .stroke(style: StrokeStyle(lineWidth: 2, lineCap: .round))
                                    .onGrid(Metrics.glyph * 0.7)
                                Text(thing.name).font(.system(.subheadline, weight: .semibold)).lineLimit(1)
                            }
                            .foregroundStyle(AppSection.events.color)
                            .padding(.horizontal, 10).frame(minHeight: Metrics.chip)
                            .background(Capsule().fill(AppSection.events.color.opacity(0.10)))
                            .overlay(Capsule().stroke(AppSection.events.color, lineWidth: 1))
                            .contentShape(Capsule())
                        }
                        .buttonStyle(.plain).focusEffectDisabled()
                        .accessibilityIdentifier("trip-add-suggest-\(n)")
                        .accessibilityLabel("Add \(thing.name)")
                    }
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("trip-add-suggestions")
        }
    }

    private var addRow: some View {
        HStack(spacing: 8) {
            TextField("Add a thing to this trip", text: $newName)
                .textFieldStyle(.plain)
                .font(.system(.body)).foregroundStyle(Theme.ink)
                .padding(.horizontal, 12).frame(minHeight: Metrics.tap)
                .background(RoundedRectangle(cornerRadius: 10).fill(Theme.bg))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.line, lineWidth: 1))
                .focused($addFocus)
                .onSubmit { add(); addFocus = true }
                .accessibilityIdentifier("trip-add-name")
            Button { if jsTrim(newName).isEmpty { addNeeds = "Type a thing first." } else { add() } } label: {
                FieldButtonLabel(title: "Add", tint: AppSection.events.color)
            }
            .buttonStyle(.plain).focusEffectDisabled()
            .accessibilityIdentifier("trip-add")
            // "On site", not "there" — their word from the field test (Oct 2026).
            if !jsTrim(newName).isEmpty {
                Button { addBought() } label: {
                    Text("Bought on site").font(.system(.callout, weight: .semibold))
                        .lineLimit(1).fixedSize()
                        .foregroundStyle(AppSection.events.color)
                        .padding(.horizontal, 12).frame(minHeight: Metrics.tap)
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppSection.events.color, lineWidth: 1.4))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain).focusEffectDisabled()
                .accessibilityIdentifier("trip-add-bought")
            }
            Button { adding = false; addFocus = false; addNeeds = "" } label: {
                IconMark(path: StationDrawings.cross, size: Metrics.glyph * 0.8, weight: 2)
                    .foregroundStyle(Theme.muted)
                    .frame(width: Metrics.tap, height: Metrics.tap)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain).focusEffectDisabled()
            .accessibilityIdentifier("trip-add-close")
            .accessibilityLabel("Close")
        }
    }

    /// The grouped list at the top of a trip (B, 0.111): the rows that have something to say.
    @ViewBuilder private func topGroup(_ trip: TripEvent) -> some View {
        let rows = topRows(trip)
        if !rows.isEmpty { GroupedRows(rows: rows, id: "trip-top-group") }
    }

    private func topRows(_ trip: TripEvent) -> [(key: String, view: AnyView)] {
        let today = Today.iso(clock), time = Today.time(of: clock)
        var rows: [(key: String, view: AnyView)] = []
        if !model.library.beforeYouStart(tripId: trip.id, today: today, time: time).isEmpty {
            rows.append(("start", AnyView(BeforeYouStartDoor(tripId: trip.id, today: today, time: time).environmentObject(model))))
        }
        if !Library.hasSetOff(trip, today: today, time: time) {
            rows.append(("weather", AnyView(WeatherCard(tripId: trip.id).environmentObject(model))))
        }
        if model.library.weighedBags(tripId: trip.id).contains(where: { $0.load.items > 0 || $0.added }) {
            rows.append(("bags", AnyView(BagsCard(tripId: trip.id).environmentObject(model))))
        }
        return rows
    }

    /// The line under the title (B, 0.111): "3 of 7 packed", then what is left at his pace while the trip
    /// is at Pack ("4 left · about 5 min"), then "from 4 Dec" until it starts. `apart`: on one line with
    /// dots between; else the count over the rest. The count keeps "3/7" as what it SAYS (VoiceOver and
    /// the tests read it so since 0.30) — the screen shows the words.
    @ViewBuilder private func statusWords(_ trip: TripEvent, p: PackingProgress, allPacked: Bool,
                                          step: Library.LoopStep, apart: Bool, part: StatusPart = .all) -> some View {
        let said = p.aside > 0 ? "\(p.done)/\(p.total) · \(p.aside) set aside" : "\(p.done)/\(p.total)"
        let shown = "\(p.done) of \(p.total) packed" + (p.aside > 0 ? " · \(p.aside) set aside" : "")
        let left = step == .pack ? model.library.whatsLeft(tripId: tripId, today: Today.iso(clock)) : nil
        let from = !Library.hasSetOff(trip, today: Today.iso(clock), time: Today.time(of: clock)) && !trip.startDate.isEmpty
            ? "from \(TripScreen.shortDay(trip.startDate))" : nil
        let dot = Text(" \u{00B7} ").font(.system(.subheadline)).foregroundStyle(Theme.muted)
        if part != .day {
        Text(shown)
            .font(.system(.subheadline, weight: allPacked ? .semibold : .regular).monospacedDigit())
            .foregroundStyle(allPacked ? AppSection.events.color : Theme.muted)
            .lineLimit(1).fixedSize()
            .accessibilityLabel(said)
            .accessibilityIdentifier("trip-progress")
            .accessibilityValue(allPacked ? "all packed" : "")
        // What's left (0.82, his yes of 14 Oct 2026; spec 07 part 20).
        if let left {
            if apart { dot }
            WhatsLeftLine(left: left).fixedSize()
        }
        }
        if part != .count, let from {
            if apart && part == .all { dot }
            Text(from).font(.system(.subheadline)).foregroundStyle(Theme.muted).lineLimit(1).fixedSize()
                .accessibilityIdentifier("trip-from")
        }
    }

    /// Which words of the status line a part of it shows (0.111).
    enum StatusPart { case all, count, day }

    /// "4 Dec" this year, "4 Dec 2027" another.
    static func shortDay(_ ymd: String) -> String {
        let said = TripChecksCard.day(ymd)
        let year = " \(Calendar.current.component(.year, from: Today.now))"
        return said.hasSuffix(year) ? String(said.dropLast(year.count)) : said
    }

    /// A tap on a line, or Tick in its menu: ticks it, or takes the tick back — not a line set aside.
    private func tick(_ line: Item, g: Int, aside: Bool, pockets: [String: [String]]) {
        guard !aside else { return }
        let on = !line.checked
        model.change { _ = $0.setChecked(on, tripId: tripId, entryId: line.id) }
        // Its bag has pockets to choose from: they show under it, the usual one chosen (0.69) —
        // not for a bag with one pocket (0.105.2). Under the copy tapped only.
        pocketing = on && Library.asksPocket(pockets[normName(line.container)] ?? []) ? "\(g)|\(line.id)" : nil
    }

    /// A line's menu (0.104): Show note — "No note", switched off, when nothing is written, so the menu is
    /// always the same — Open thing (off for a line typed on the trip: no thing behind it), then the
    /// line's own two: Tick / Untick, and Not this time / Take it this time (its ⊘ / ↻).
    /// On a line among several selected (0.105, the Mac) those two act on all of them — "Tick 4 things" — the
    /// note and the thing staying this line's own; the same four entries, so the menu keeps its shape.
    @ViewBuilder private func lineMenu(_ line: Item, n: Int, g: Int, aside: Bool, notes: [LineNote], thing: String?,
                                       pockets: [String: [String]], many: [Item] = []) -> some View {
        Button(notes.isEmpty ? "No note" : "Show note") { noteShown = "\(g)|\(line.id)" }
            .disabled(notes.isEmpty)
            .accessibilityIdentifier("trip-line-\(n)-menu-note")
        Button("Open thing") { if let thing { checking = CheckedThing(id: thing) } }
            .disabled(thing == nil)
            .accessibilityIdentifier("trip-line-\(n)-menu-open")
        Divider()
        if many.count > 1 {
            let them = LineSelection.things(many.count)
            let open = many.filter { !isSetAside($0) }
            let on = open.contains { !$0.checked }
            let allAside = open.isEmpty
            Button("\(on || open.isEmpty ? "Tick" : "Untick") \(them)") { tickSelection(on, many) }
                .disabled(open.isEmpty)
                .accessibilityIdentifier("trip-line-\(n)-menu-tick")
            Button(allAside ? "Take \(them) this time" : "Not this time for \(them)") { asideSelection(!allAside, many) }
                .accessibilityIdentifier("trip-line-\(n)-menu-aside")
        } else {
            Button(line.checked && !aside ? "Untick" : "Tick") { tick(line, g: g, aside: aside, pockets: pockets) }
                .disabled(aside)
                .accessibilityIdentifier("trip-line-\(n)-menu-tick")
            Button(aside ? "Take it this time" : "Not this time") {
                model.change { _ = $0.setAside(!aside, tripId: tripId, entryId: line.id) }
            }
            .accessibilityIdentifier("trip-line-\(n)-menu-aside")
        }
    }

    // MARK: - Several lines selected (0.105, the Mac)

    /// One action on the selected lines is ONE change of the library: one save, and one step back for Edit ▸
    /// One ⌘Z step (0.105) — `name` is what Edit ▸ Undo calls it ("Undo Tick 4 things").
    private func changeSelection(_ name: String, _ body: (inout Library) -> Void) {
        model.change(named: name) { body(&$0) }
    }

    /// Tick, or Untick, the selected lines — a line set aside is left alone, a kit still waiting for what is
    /// inside refuses, as by hand — and offer it back for 6 seconds, as a heading's round tick does.
    private func tickSelection(_ on: Bool, _ lines: [Item]) {
        let ids = lines.map(\.id)
        var change: TicksChanged?
        changeSelection("\(on ? "Tick" : "Untick") \(LineSelection.things(ids.count))") {
            change = $0.setChecked(on, tripId: tripId, entryIds: ids)
        }
        if let change, !change.isEmpty { undo = .selection(change, step: model.lastStep) }
        pocketing = nil
    }

    /// Not this time — or Take them this time — for the selected lines, as ⊘ / ↻ on each.
    private func asideSelection(_ aside: Bool, _ lines: [Item]) {
        let ids = lines.map(\.id)
        changeSelection(aside ? "Not this time for \(LineSelection.things(ids.count))" : "Take \(LineSelection.things(ids.count)) this time") {
            _ = $0.setAside(aside, tripId: tripId, entryIds: ids)
        }
    }

    /// Move to bag: the selected lines go into the bag, on this trip only (`Library.moveLines`).
    private func moveSelection(_ bag: String, _ lines: [Item]) {
        let ids = lines.map(\.id)
        changeSelection("Move \(LineSelection.things(ids.count)) to \(bag)") {
            _ = $0.moveLines(tripId: tripId, entryIds: ids, toBag: bag)
        }
        pocketing = nil
    }

    #if os(macOS)
    /// ⌘-click and ⇧-click choose lines (0.105) — and tick nothing; true when the click was one of them. A plain
    /// click lets a selection go, and ticks as before. The keys are the event's that made the click.
    private func select(_ line: Item, order: [String]) -> Bool {
        let keys = NSApp.currentEvent?.modifierFlags ?? NSEvent.modifierFlags
        guard keys.contains(.command) || keys.contains(.shift) else {
            if !picked.isEmpty { picked.clear() }
            return false
        }
        if keys.contains(.command) { picked.toggle(line.id) } else { picked.extend(to: line.id, shown: order) }
        pocketing = nil
        // A field left with the keyboard would take Space and Esc: they are the selection's now.
        if let window = NSApp.keyWindow {
            selectKeys.window = window                  // the window the click was in: the trip's
            window.makeFirstResponder(nil)
        }
        return true
    }

    /// The field being typed in, if any — ⌘A and Space are its own there.
    private var typing: NSTextView? {
        guard let editor = NSApp.keyWindow?.firstResponder as? NSTextView, editor.isEditable else { return nil }
        return editor
    }

    /// ⌘A selects every line shown — a hidden button, as ⌘S's behind Done (Keys.swift); in a field being typed in,
    /// its words, as anywhere. Space and Esc are `SelectionKeys`'s.
    private func selectionKeys(order: [String]) -> some View {
        Button("Select all lines") {
            if let field = typing { field.selectAll(nil) } else {
                picked.selectAll(order)
                if let window = NSApp.keyWindow { selectKeys.window = window; window.makeFirstResponder(nil) }
            }
        }
        .keyboardShortcut("a", modifiers: .command)
        .buttonStyle(.plain)
        .opacity(0).allowsHitTesting(false).accessibilityHidden(true)
    }

    /// Several lines selected (0.105): "4 selected", then Tick, Untick, Not this time (Take them this time when
    /// all are set aside), Move to bag ▾ (the trip's bags, in the Bags card's order) and Clear — each ONE change.
    /// A slim card between the list and "Add a thing", as the Undo bar; it never covers a line.
    private func selectionBar(_ lines: [Item]) -> some View {
        let tint = AppSection.events.color
        let allAside = lines.allSatisfy(isSetAside)
        let bags = model.library.dayBags(tripId: tripId)
        func chip(_ words: String, filled: Bool = false) -> some View {
            Text(words).font(.system(.subheadline, weight: .semibold)).lineLimit(1).fixedSize()
                .foregroundStyle(filled ? Color.white : tint)
                .padding(.horizontal, 10).frame(minHeight: Metrics.chip)
                .background(Capsule().fill(filled ? tint : Color.clear))
                .overlay(Capsule().stroke(tint, lineWidth: 1.4))
                .contentShape(Capsule())
        }
        return HStack(spacing: 6) {
            Text("\(lines.count) selected")
                .font(.system(.subheadline, weight: .semibold).monospacedDigit()).foregroundStyle(Theme.ink)
                .lineLimit(1).minimumScaleFactor(0.75)
                .accessibilityIdentifier("trip-select-count")
            Spacer(minLength: 4)
            Button { tickSelection(true, lines) } label: { chip("Tick", filled: true) }
                .buttonStyle(.plain).focusEffectDisabled()
                .accessibilityIdentifier("trip-select-tick")
            Button { tickSelection(false, lines) } label: { chip("Untick") }
                .buttonStyle(.plain).focusEffectDisabled()
                .accessibilityIdentifier("trip-select-untick")
            Button { asideSelection(!allAside, lines) } label: { chip(allAside ? "Take them this time" : "Not this time") }
                .buttonStyle(.plain).focusEffectDisabled()
                .accessibilityIdentifier("trip-select-aside")
            if !bags.isEmpty {
                let face = HStack(spacing: 4) {
                        Text("Move to bag")
                        SVGPath.path("M7 10l5 5 5-5")
                            .stroke(style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))
                            .onGrid(12)
                    }
                    .font(.system(.subheadline, weight: .semibold)).lineLimit(1).fixedSize()
                    .foregroundStyle(tint)
                    .padding(.horizontal, 10).frame(minHeight: Metrics.chip)
                    .overlay(Capsule().stroke(tint, lineWidth: 1.4))
                    .contentShape(Capsule())
                if PickRows.long(bags.count) {
                    PickOpener(items: { PickRows.items(bags.map { ($0, $0) }) }, tint: tint, key: "trip-select-bag", open: $pickingBag,
                               pick: { moveSelection($0, lines) }) { face }
                        .fixedSize()
                        .accessibilityLabel("Move to bag")
                } else {
                    Menu {
                        ForEach(Array(bags.enumerated()), id: \.offset) { k, bag in
                            Button(bag) { moveSelection(bag, lines) }
                                .accessibilityIdentifier("trip-select-bag-\(k)")
                        }
                    } label: { face }
                    .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden).fixedSize()
                    .focusEffectDisabled()
                    .accessibilityIdentifier("trip-select-bag")
                    .accessibilityLabel("Move to bag")
                }
            }
            Button { picked.clear() } label: { chip("Clear") }
                .buttonStyle(.plain).focusEffectDisabled()
                .accessibilityIdentifier("trip-select-clear")
        }
        .padding(.horizontal, 12).padding(.vertical, 6)
        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(SelectionKeys.colour.opacity(0.55), lineWidth: 1))
        .padding(.horizontal, 16).padding(.top, 8)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("trip-select-bar")
    }
    #endif

    /// Whether this copy of a line has its Show note up.
    private func noteBinding(_ key: String) -> Binding<Bool> {
        Binding(get: { noteShown == key }, set: { if !$0, noteShown == key { noteShown = nil } })
    }

    /// Where the Packing day's Pack sends the list (the Sorting row, above the first heading).
    static let listTop = "trip-list-top"

    /// Pack's answer (0.101): the first line not ticked and not set aside, in the order the list shows
    /// them, in a group that is not folded — its row's key (as the list keys it) and the line.
    static func firstToPack(_ groups: [EntryGroup], folded: (String) -> Bool) -> (row: String, line: String)? {
        for group in groups where !folded(group.label) {
            for (place, line) in group.entries.enumerated() where !line.checked && !isSetAside(line) {
                return ("\(line.id)|\(group.label)|\(place)", line.id)
            }
        }
        return nil
    }

    /// Light a line a moment (Pack's answer), then let it fade: 1.6 s — and 8 s under the UI tests,
    /// which read it by its id: on GitHub's loaded Mac the read came after it had gone (27 Oct 2026).
    /// It still fades as it goes, and a second press lights it again from the start.
    private func light(_ id: String) {
        flashToken += 1
        let token = flashToken
        flash = id
        let hold = AMSPackingApp.testing ? 8.0 : 1.6
        DispatchQueue.main.asyncAfter(deadline: .now() + hold) {
            withAnimation(.easeOut(duration: 0.6)) { if flashToken == token { flash = nil } }
        }
    }
    /// Where a tapped "Charge tonight" brings the screen: Before you go's To charge (0.87).
    static let chargeAnchor = "trip-charge-anchor"

    /// The last thing ticked: Weigh opens by itself — once per trip — a moment after the tick has
    /// settled (the green sweep takes 1 s), if the trip is still all packed then, still at Pack with
    /// bags to weigh, no other sheet of this screen is up, and the trip never showed it before. The
    /// trip keeps that it was offered only when the sheet has really come up (`PackingDaySheet`'s
    /// `byItself`): a sheet already up elsewhere — Pack by voice's panel, Take a break — keeps a
    /// second one from coming; then it is asked for again once that is gone (the panel's `closed`),
    /// or the next time the trip turns all packed.
    private func weighByItself() {
        // Under the UI tests only when the launch asks for it: many tests tick everything on
        // the sample's trip at Pack, and the sheet would cover their next step (GitHub's Mac, 0.79).
        if AMSPackingApp.testing && !ProcessInfo.processInfo.arguments.contains("-dayWeighItself") { return }
        let id = tripId
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            guard placeFilter == nil, daySheet == nil, checking == nil, !reviewing, !onSite,
                  model.library.weighOpensItself(tripId: id, today: Today.iso(clock), time: Today.time(of: clock)) else { return }
            dayAppeared = false
            daySheet = DayOpen(station: .weigh, byItself: true)
            // Not up a moment later (another sheet was): let go, so a tap or the next try can open it.
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                if !dayAppeared, daySheet?.byItself == true { daySheet = nil }
            }
        }
    }

    /// The next moment, after the screen's clock, at which the trip turns by the clock alone;
    /// "" = none (reviewed, undated, or both moments past).
    private func nextTurn(_ trip: TripEvent) -> String {
        let now = Today.stamp(clock)
        return Library.clockTurns(trip).first { $0 > now } ?? ""
    }

    /// UI tests only (`-reviewAtPack`): the header's Review on a trip still at Pack, for the tests
    /// about the review itself on the sample trip (a month ahead). The rule of when it shows
    /// (`Library.offersReview`) is tested without it.
    static let reviewAtPack = AMSPackingApp.testing && ProcessInfo.processInfo.arguments.contains("-reviewAtPack")

    /// A tapped door check opened this trip (0.69): on just its unticked lines — or, for
    /// the way home, On site opens and in it Pack to go home, on what is not in a bag yet.
    private func takeFocus() {
        guard let focus = model.tripFocus, focus.tripId == tripId else { return }
        model.tripFocus = nil
        if focus.review {
            // A tapped "Welcome home — review …" (0.77): its review, unless it is reviewed already.
            guard let trip = model.library.trips.first(where: { $0.id == tripId }), !Library.isReviewed(trip) else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { reviewing = true }
        } else if focus.charge {
            // A tapped "Charge tonight" (0.87): every line, Before you go's To charge in view —
            // once the screen has arrived and laid out its cards. Folded by his choice (0.101), the
            // card opens: his choice is forgotten, and with something left to charge it shows.
            foldedRaw = TripFolds.beforeYouGoReset(foldedRaw, trip: tripId)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { toCharge += 1 }
        } else if focus.home {
            homeFromDoor = true
            // After this window has finished arriving: one cannot come up while another still is.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { onSite = true }
        } else if focus.unpack {
            // Home's "still in the bag" line (0.126): Unpack.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { unpacking = true }
        } else if focus.onSite {
            // Home's "On your trip" card (0.108): the trip at its On site step, every line kept.
            homeFromDoor = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { onSite = true }
        } else {
            onlyUnticked = true
        }
    }

    /// Everything, or Still to pack (0.108): two halves of one capsule right under Group by, the chosen
    /// one filled the trip's green. Still to pack says how many are left. Until 0.108 a door check's
    /// view had a line of its own, "Only what is still unticked" with Show all.
    private func showRow(left: Int, headings: [String]) -> some View {
        let tint = AppSection.events.color
        func half(_ title: String, on: Bool, id: String, _ act: @escaping () -> Void) -> some View {
            Button(action: act) {
                Text(title).font(.system(.subheadline, weight: .semibold)).lineLimit(1)
                    .foregroundStyle(on ? Color.white : tint)
                    .frame(maxWidth: .infinity, minHeight: Metrics.chip)
                    .background(Capsule().fill(on ? tint : Color.clear))
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain).focusEffectDisabled()
            .accessibilityIdentifier(id)
            .accessibilityAddTraits(on ? .isSelected : [])
        }
        // Fold all at its right end (0.111: it stood beside Group by, which went down to the bar).
        return HStack(spacing: 8) {
            HStack(spacing: 2) {
                half("Everything", on: !onlyUnticked, id: "trip-show-all") { onlyUnticked = false }
                half(left > 0 ? "Still to pack \u{00B7} \(left)" : "Still to pack", on: onlyUnticked, id: "trip-show-left") { onlyUnticked = true }
            }
            .padding(2)
            .overlay(Capsule().stroke(tint, lineWidth: 1.2))
            .frame(maxWidth: 420)
            Spacer(minLength: 0)
            foldAllButton(headings)
        }
        .padding(.horizontal, 16).padding(.top, 10)
    }

    /// The place a code opened the trip on (0.69), as a chip under Sorting: its name and
    /// an ✕ — a tap shows every line again. Its words are the button's value, so a test
    /// reads them on the Mac too (a button folds its texts into itself there).
    private func placeChip(_ place: String) -> some View {
        Button { placeFilter = nil } label: {
            HStack(spacing: 6) {
                Text(place).font(.system(.subheadline, weight: .semibold)).lineLimit(1)
                SVGPath.path("M7 7L17 17M17 7L7 17")
                    .stroke(style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
                    .onGrid(14)
            }
            .foregroundStyle(Color.white)
            .padding(.horizontal, 12).frame(minHeight: Metrics.chip)
            .background(Capsule().fill(AppSection.events.color))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain).focusEffectDisabled()
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16).padding(.top, 6)
        .accessibilityIdentifier("trip-place-filter")
        .accessibilityLabel("Only \(place). Show every line")
        .accessibilityValue(place)
    }

    /// A kit shows what is inside it while it is checked before each trip and not packed
    /// yet — until he folds it; any other kit when he opens it (0.70).
    private func kitIsOpen(_ kit: KitOnLine, _ line: Item) -> Bool {
        kitOpen[line.id] ?? (kit.check && !line.checked && !isSetAside(line))
    }

    private func kitParts(_ kit: KitOnLine, _ line: Item, n: Int, trip: TripEvent) -> some View {
        let open = kitIsOpen(kit, line)
        let id = tripId, entry = line.id
        // A past trip's kit (0.73) is what was inside it then: nothing to warn about now.
        return KitLineParts(kit: kit, line: line, n: n, open: open,
                            warnings: kit.kept ? [] : model.library.kitWarnings(kitId: kit.kit.id, today: Today.local, before: trip.endDate),
                            tint: Color(hexString: readableHex(phaseColor(line.phase), dark: scheme == .dark, graphic: true)),
                            tick: { thing, on in
                                model.change { _ = $0.setKitContentTicked(on, tripId: id, entryId: entry, contentId: thing) }
                            },
                            takeOut: { thing, out in model.change { _ = $0.setTakenOut(thingId: thing, out) } })
            // Rebuilt whenever what it shows changes (the lazy list's stale rows, B1).
            .id("kit|\(line.id)|\(open)|\(line.checked)|\(kit.ticked.sorted())|\(kit.missing.count)|\(kit.contents.count)|\(kit.kept)")
    }

    /// His places, one tap each; or a new one typed. The thing keeps the place.
    private func placePanel(_ line: Item) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text("Where is \(line.name) kept?")
                    .font(.system(.footnote, weight: .semibold)).foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                Button("Close") { placing = nil; newPlace = ""; placeNeeds = "" }
                    .buttonStyle(BarCancelStyle(tint: AppSection.events.color)).focusEffectDisabled()
                    .font(.system(.footnote, weight: .semibold))
                    .accessibilityIdentifier("trip-place-close")
            }
            let places = model.library.storagePlaces()
            if PickRows.long(places.count) {
                PickOpener(items: { PickRows.items(places.map { ($0, $0) }) }, tint: AppSection.events.color, key: "trip-place",
                           open: $pickingPlace, pick: { putAway(line, $0) }) {
                    PickPill(words: "Choose a place\u{2026}", tint: AppSection.events.color)
                }
            } else {
                FlowRow(spacing: 6) {
                    ForEach(Array(places.enumerated()), id: \.offset) { i, place in
                        Button { putAway(line, place) } label: {
                            Text(place).font(.system(.footnote, weight: .semibold)).foregroundStyle(Theme.ink)
                                .padding(.horizontal, 10).frame(minHeight: 32)
                                .background(Capsule().fill(Theme.bg))
                                .overlay(Capsule().stroke(Theme.line, lineWidth: 1))
                                .contentShape(Capsule())
                        }
                        .buttonStyle(.plain).focusEffectDisabled()
                        .accessibilityIdentifier("trip-place-\(i)")
                    }
                }
            }
            HStack(spacing: 8) {
                TextField("A new place", text: $newPlace)
                    .textFieldStyle(.plain)
                    .font(.system(.subheadline)).foregroundStyle(Theme.ink)
                    .padding(.horizontal, 10).frame(minHeight: Metrics.chip)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Theme.bg))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.line, lineWidth: 1))
                    .onSubmit { putAway(line, newPlace) }
                    .accessibilityIdentifier("trip-place-new")
                // Always in colour (his rule for a main button, 2026-09-26 — it sat grey and
                // switched off until the spec pass, 5 Oct 2026); pressed with nothing typed
                // it says so under the field.
                Button {
                    if jsTrim(newPlace).isEmpty { placeNeeds = "Type a place first, or choose one above." } else { putAway(line, newPlace) }
                } label: {
                    Text("Save").font(.system(.subheadline, weight: .semibold))
                        .foregroundStyle(Color.white)
                        .padding(.horizontal, 12).frame(minHeight: Metrics.chip)
                        .background(RoundedRectangle(cornerRadius: 8).fill(AppSection.events.color))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain).focusEffectDisabled()
                .accessibilityIdentifier("trip-place-save")
            }
            .needsLine($placeNeeds, typed: newPlace, id: "trip-place-save-needs")
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 10).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppSection.events.color.opacity(0.5), lineWidth: 1))
        .padding(.leading, Metrics.mark + 8).padding(.bottom, 6)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("trip-place-panel")
    }

    private func putAway(_ line: Item, _ place: String) {
        guard !jsTrim(place).isEmpty else { return }
        let id = tripId, entry = line.id
        model.change { _ = $0.setPlace(place, tripId: id, entryId: entry) }
        placing = nil
        newPlace = ""
    }

    @ViewBuilder private func deleteTrip(_ trip: TripEvent) -> some View {
        if askingToDelete {
            VStack(alignment: .leading, spacing: 8) {
                Text("Delete \u{201C}\(trip.name)\u{201D}?")
                    .font(.system(.callout, weight: .semibold)).foregroundStyle(Theme.ink)
                Text("The trip and its \(trip.entries.count) line\(trip.entries.count == 1 ? "" : "s") go. Your things and your templates stay.")
                    .font(.system(.footnote)).foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 10) {
                    Button("Keep it") { askingToDelete = false }
                        .buttonStyle(.plain).focusEffectDisabled()
                        .font(.system(.callout, weight: .semibold)).foregroundStyle(Theme.ink)
                        .accessibilityIdentifier("trip-delete-no")
                    Spacer()
                    Button {
                        let id = tripId
                        dismiss()
                        model.change { _ = $0.deleteTrip(id: id) }
                        foldedRaw = TripFolds.without(trip: id, in: foldedRaw)     // its folds go with it
                    } label: {
                        Text("Delete the trip")
                            .font(.system(.callout, weight: .semibold)).foregroundStyle(.white)
                            .padding(.horizontal, 12).frame(minHeight: Metrics.compact)
                            .background(Capsule().fill(AppSection.actions.color))
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain).focusEffectDisabled()
                    .accessibilityIdentifier("trip-delete-yes")
                }
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppSection.actions.color, lineWidth: 1))
        } else {
            SmallDeleteButton(title: "Delete trip", id: "trip-delete") { askingToDelete = true }
        }
    }

    private func add() {
        let name = newName
        guard !jsTrim(name).isEmpty else { return }
        if let p = model.library.edcPouch(named: name) {                                    // a pouch, once (0.140)
            var on = false
            model.change(named: "Add \(p.name)") { on = $0.addEDCToTrip(id: p.id, tripId: tripId) }
            if on { newName = "" } else { addNeeds = "\(p.name) is already on this trip." }
            return
        }
        // A thing of his typed here brings what goes with it (0.101).
        model.change { lib in _ = lib.addCustomLine(tripId: tripId, name: name); lib.bringCompanions(tripId: tripId) }
        newName = ""
    }

    /// The door to On site: what it holds in one line — "2 bought · 1 left · 3 notes ·
    /// home 4/9" — short enough for an iPhone. The line is also the button's value:
    /// the Mac folds a button's words into the button.
    private func onSiteDoor(_ trip: TripEvent) -> some View {
        let says = model.library.onSiteSummary(tripId: trip.id)
        return Button { onSite = true } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("On site").font(.system(.body, weight: .semibold)).foregroundStyle(Theme.ink)
                    Text(says)
                        .font(.system(.footnote).monospacedDigit()).foregroundStyle(Theme.muted)
                        .lineLimit(1).minimumScaleFactor(0.85)
                }
                Spacer()
                SVGPath.path("M9 6l6 6-6 6").stroke(style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))
                    .frame(width: 22, height: 22).foregroundStyle(Theme.muted)
            }
            .padding(.horizontal, 14).frame(minHeight: 58)
            .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppSection.events.color, lineWidth: 1.2))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain).focusEffectDisabled()
        .accessibilityIdentifier("trip-onsite")
        .accessibilityValue(says)
    }

    /// The door to Unpack (0.126): "3/9 back", or all back.
    private func unpackDoor(_ trip: TripEvent) -> some View {
        let p = model.library.unpackProgress(tripId: trip.id)
        let says = p.done == p.total ? "Everything is back \u{00B7} \(p.total)" : "\(p.done)/\(p.total) back \u{00B7} \(p.total - p.done) still in the bag"
        return Button { unpacking = true } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Unpack").font(.system(.body, weight: .semibold)).foregroundStyle(Theme.ink)
                    Text(says)
                        .font(.system(.footnote).monospacedDigit()).foregroundStyle(Theme.muted)
                        .lineLimit(1).minimumScaleFactor(0.85)
                }
                Spacer()
                SVGPath.path("M9 6l6 6-6 6").stroke(style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))
                    .frame(width: 22, height: 22).foregroundStyle(Theme.muted)
            }
            .padding(.horizontal, 14).frame(minHeight: 58)
            .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppSection.events.color, lineWidth: 1.2))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain).focusEffectDisabled()
        .accessibilityIdentifier("trip-unpack")
        .accessibilityValue(says)
    }

    /// A step tapped on the strip (0.112, his ask of 11 Nov 2026): its page, not the loop picture.
    private func open(_ step: Library.LoopStep, _ trip: TripEvent) {
        switch step {
        case .plan: settingsNow += 1
        case .pack: toList += 1
        case .onSite: onSite = true
        case .review: reviewing = true
        case .refine: refining = true
        }
    }

    private func addBought() {
        let name = newName
        guard !jsTrim(name).isEmpty else { return }
        model.change { _ = $0.addBoughtOnSite(tripId: tripId, name: name) }
        newName = ""
    }
}

/// One line of a packing list. Ticked = a filled circle; set aside = greyed and
/// struck through (3px, his call), and it leaves the counts.
struct PackLine: View {
    let line: Item
    let nights: Int
    let tint: Color
    var showBag = true
    /// Laundry capped the nights: a per-night line says so with the washtub.
    var washed = false
    /// A kit's "3 inside", after its name (0.70).
    var kitWords = ""
    /// The templates it comes from (0.74): their icons, before the bag. Empty = nothing.
    var from: [PackList] = []
    var fromId = ""
    /// Sorted by Template (0.106): `from` holds the OTHER templates the line is on — "also Plane".
    var also = false
    /// Its thing's reminders not ticked yet on this trip (0.101): "1 left", orange.
    var remindLeft = 0
    /// What brought it along (0.101): "with Camera", violet.
    var with: [String] = []
    /// The line's id, for the marks' own ("<id>-left", "<id>-with").
    var markId = ""

    /// "×4 · laundry", "×7", or nothing — what the line says about how many.
    static func count(_ line: Item, _ nights: Int, washed: Bool) -> String {
        let qty = effectiveQty(line, nights)
        guard qty > 1 else { return "" }
        let n = qty.rounded() == qty ? String(Int(qty)) : String(qty)
        return washed && line.perNight ? "×\(n) · laundry" : "×\(n)"
    }

    var body: some View {
        let aside = isSetAside(line)
        let qty = effectiveQty(line, nights)
        // A line as tall as its words (`Metrics.line`, 30 / 22 top to top), a small tick
        // circle (`Metrics.mark`). His words, 5 Oct 2026: "slimmer rows in the trip,
        // smaller tick circles and less space between lines"; 6 Oct, testing 0.63: "Far
        // too much space between the lines" — 44 points top to top until 0.67.
        HStack(spacing: 8) {
            if aside {
                // Not this time (0.106, his pick D of 28 Oct 2026): a small, faint "no" sign where the
                // circle was — no empty ring that looks like a tick to tap.
                NotThisTimeMark()
                    .accessibilityElement()
                    .accessibilityLabel("Not this time")
                    .accessibilityIdentifier("\(markId)-notthistime")
            } else {
                TickCircle(on: line.checked, tint: tint)
            }
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 6) {
                (Text(line.name) + (kitWords.isEmpty ? Text("") : Text(" \u{00B7} \(kitWords)").foregroundStyle(Theme.muted)))
                    .font(.system(.body))
                    .foregroundStyle(aside ? Theme.muted : (line.checked ? Theme.muted : Theme.ink))
                    .strikethrough(aside, pattern: .solid, color: Theme.muted)
                    .lineLimit(2)
                    // Reminders on things (0.101): what is still to remember with it.
                    if remindLeft > 0 && !aside { RemindLeftMark(left: remindLeft, id: "\(markId)-left") }
                }
                // What it came along with (0.101) — under the name, so the name keeps its width.
                if !with.isEmpty { WithMark(names: with, id: "\(markId)-with") }
                if Library.isBoughtOnSite(line) {
                    Text("Bought on site").font(.system(.footnote, weight: .semibold)).foregroundStyle(AppSection.events.color)
                }
            }
            Spacer(minLength: 8)
            // A reminder (spec 07, part 12) is something to DO: no count, no bag.
            if Library.isReminder(line) {
                if !from.isEmpty { TemplateMarks(from: from, id: fromId, also: also) }
                if showBag {
                    Text("To do").font(.system(.footnote, weight: .semibold)).foregroundStyle(Theme.muted).lineLimit(1)
                }
            } else {
            if qty > 1 {
                Text("×\(qty.rounded() == qty ? String(Int(qty)) : String(qty))")
                    .font(.system(.subheadline, weight: .semibold).monospacedDigit()).foregroundStyle(Theme.muted)
                if washed && line.perNight {
                    LaundryMark().onGrid(Metrics.glyph).foregroundStyle(Theme.muted)
                }
            }
            // The pocket it went into, once ticked (0.69): "Backpack · Front pocket" — just
            // the pocket when the list is sorted by bag (the heading names the bag).
            let pocket = line.checked && !aside ? Library.pocket(line) : ""
            let bag = showBag ? Library.bagAndPocket(line.container, pocket) : pocket
            let cap: CGFloat = pocket.isEmpty ? 150 : 200
            if !from.isEmpty {
                // Where it comes from (0.74): its templates' icons, right before the bag —
                // the bag's words are cut first, never the icons.
                MarksBeforeBag(cap: cap) {
                    TemplateMarks(from: from, id: fromId, also: also)
                    if showBag || !pocket.isEmpty {
                        Text(bag).font(.system(.footnote)).foregroundStyle(Theme.muted).lineLimit(1)
                    }
                }
            } else if showBag || !pocket.isEmpty {
                Text(bag)
                    .font(.system(.footnote)).foregroundStyle(Theme.muted).lineLimit(1)
                    .frame(maxWidth: cap, alignment: .trailing)
            }
            }
        }
        // A hair above and below, so a name on two lines keeps off the hairline.
        .padding(.vertical, 2)
        .frame(minHeight: Metrics.line)
        .contentShape(Rectangle())
        // Its own line underneath went in 0.111: the section's card draws one hairline across the whole row
        // (`LineCell`), the ⊘ included.
    }
}

/// Where a trip's line comes from (0.74, his ask of 12 Oct 2026 — "valuable to know from
/// which template the item comes"; of three looks he picked the template's OWN icon): the
/// icon of each template, small and in the Templates violet — or, since 0.90, in the colour
/// he chose for that template, made readable on the page (`Library.markColour`) — in the
/// trip's template order.
/// Up to three; four or more = two and "+N". A template that shows a letter on its cover
/// is its name's first word. Never squeezed: the bag's words are cut first. ONE element
/// for VoiceOver and the tests — the template NAMES, never icon ids — and a tooltip on the Mac.
struct TemplateMarks: View {
    let from: [PackList]
    let id: String
    /// Sorted by Template (0.106): the other templates the line is on, after the word "also".
    var also = false
    @Environment(\.colorScheme) private var scheme

    #if os(macOS)
    static let size: CGFloat = 12
    #else
    static let size: CGFloat = 15
    #endif

    static func names(_ from: [PackList]) -> String {
        from.map { jsTrim($0.name).isEmpty ? "Untitled template" : $0.name }.joined(separator: ", ")
    }

    var body: some View {
        let violet = ThingDetailLine.violet(scheme)
        let shown = from.count > 3 ? Array(from.prefix(2)) : from
        HStack(spacing: 3) {
            if also { Text("also").font(.system(.footnote)).foregroundStyle(Theme.muted).padding(.trailing, 1) }
            ForEach(Array(shown.enumerated()), id: \.offset) { _, list in
                // His colour for the template (0.90), else the violet.
                let tint = Library.markColour(list, dark: scheme == .dark).map { Color(hexString: $0) } ?? violet
                if let icon = TemplateIcons.icon(Library.icon(of: list)) {
                    IconMark(path: icon.path, size: TemplateMarks.size, weight: 1.9)
                        .foregroundStyle(tint)
                } else {
                    Text(String(jsTrim(list.name).split(separator: " ").first ?? ""))
                        .font(.system(.footnote, weight: .semibold)).lineLimit(1)
                        .foregroundStyle(tint)
                }
            }
            if from.count > 3 {
                Text("+\(from.count - 2)").font(.system(.footnote, weight: .semibold).monospacedDigit())
            }
        }
        .foregroundStyle(violet)
        .fixedSize()
        .layoutPriority(1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(also ? "Also on" : "From") \(TemplateMarks.names(from))")
        .accessibilityValue(TemplateMarks.names(from))
        .accessibilityIdentifier(id)
        #if os(macOS)
        .help("\(also ? "Also on" : "From") \(TemplateMarks.names(from))")
        #endif
    }
}

/// A line's template icons and its bag's words, side by side at the line's right: the
/// words at most `cap` wide and cut first when the line is short of room, the icons always
/// whole, right beside them (a bag text framed at its full cap would leave a gap between).
struct MarksBeforeBag: Layout {
    var cap: CGFloat
    var spacing: CGFloat = 6

    private func sizes(_ proposal: ProposedViewSize, _ subviews: Subviews) -> [CGSize] {
        guard let marks = subviews.first else { return [] }
        let m = marks.sizeThatFits(.unspecified)
        guard subviews.count > 1 else { return [m] }
        let room = max(0, min(cap, (proposal.width ?? .infinity) - m.width - spacing))
        let t = subviews[1].sizeThatFits(ProposedViewSize(width: room, height: proposal.height))
        return [m, CGSize(width: min(t.width, room), height: t.height)]
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let all = sizes(proposal, subviews)
        let width = all.reduce(0) { $0 + $1.width } + spacing * CGFloat(max(0, all.count - 1))
        return CGSize(width: width, height: all.map(\.height).max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let all = sizes(proposal, subviews)
        var x = bounds.maxX
        for (i, sub) in subviews.enumerated().reversed() where i < all.count {
            x -= all[i].width
            sub.place(at: CGPoint(x: x, y: bounds.midY), anchor: .leading, proposal: ProposedViewSize(all[i]))
            x -= spacing
        }
    }
}

/// A trip line set aside (Not this time): a small, faint "no" sign in the tick circle's place — a ring
/// two thirds its size with a slash, in the muted grey at half strength (0.106, his pick D of 28 Oct 2026:
/// the empty ring looked like a tick to tap). As wide as `Metrics.mark`, so the names stay in line.
struct NotThisTimeMark: View {
    var body: some View {
        let s = Metrics.mark, r = s * 0.62
        ZStack {
            Circle().stroke(Theme.muted, lineWidth: 1.3).frame(width: r, height: r)
            Path { p in
                let d = r / 2 * 0.7071
                p.move(to: CGPoint(x: s / 2 - d, y: s / 2 + d)); p.addLine(to: CGPoint(x: s / 2 + d, y: s / 2 - d))
            }
            .stroke(Theme.muted, style: StrokeStyle(lineWidth: 1.3, lineCap: .round))
        }
        .opacity(0.55)
        .frame(width: s, height: s)
    }
}

/// The round tick of a list's line — a ring, or filled with a white tick — as wide as
/// `Metrics.mark` (18 on the iPhone, 14 on the Mac; until 0.67 a trip's was 20, a
/// to-do's and a grab list's 26). Drawn, like every mark in this app.
struct TickCircle: View {
    let on: Bool
    let tint: Color
    /// The empty ring's colour when it is not the tint (a line set aside: the hairline's).
    var ring: Color? = nil

    var body: some View {
        let s = Metrics.mark
        ZStack {
            Circle().stroke(ring ?? tint, lineWidth: 1.6)
            if on {
                Circle().fill(tint)
                Tick().stroke(Color.white, style: StrokeStyle(lineWidth: s / 10, lineCap: .round, lineJoin: .round))
            }
        }
        .frame(width: s, height: s)
        .accessibilityHidden(true)
    }
}

/// A group's progress, beside its heading's count (0.82, his yes of 14 Oct 2026; spec 07 part 20):
/// a hairline ring that fills green as the group's lines are ticked; all ticked, a filled green
/// check that springs in — a touch larger, then settles — or, with Reduce Motion, fades in. It only
/// shows: the group's round tick, a button, stays at the heading's right end and is bigger. ONE
/// element for VoiceOver and the tests, its words as its LABEL: "3 of 12 packed" / "all packed" (a
/// value set on such an element never reached the Mac's tests — GitHub's Mac probe, 14 Oct 2026).
struct GroupProgressMark: View {
    let packed: Int
    let total: Int
    let id: String
    /// The word its label ends in: "packed" on a trip; "in hand" on a grab list's heading (0.87).
    var word = "packed"
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    #if os(macOS)
    static let size: CGFloat = 11
    static let track: CGFloat = 1.6
    #else
    static let size: CGFloat = 14
    static let track: CGFloat = 2
    #endif

    private var done: Bool { total > 0 && packed >= total }

    /// Words in the trip's green that read on the screen they land on — a done heading, "All
    /// packed": #227147 by day (5.4 : 1, where #2f9e63 gives 3.4), the green itself at night.
    static func words(_ scheme: ColorScheme) -> Color {
        Color(hexString: readableHex("#2f9e63", dark: scheme == .dark))
    }

    var body: some View {
        let green = AppSection.events.color
        let s = GroupProgressMark.size, w = GroupProgressMark.track
        ZStack {
            if done {
                ZStack {
                    Circle().fill(green)
                    Tick().stroke(Color.white, style: StrokeStyle(lineWidth: max(1.3, s / 10), lineCap: .round, lineJoin: .round))
                }
                .transition(reduceMotion ? .opacity : .scale(scale: 0.3).combined(with: .opacity))
            } else {
                ZStack {
                    Circle().stroke(Theme.line, lineWidth: w)
                    if packed > 0 {
                        Circle().trim(from: 0, to: CGFloat(packed) / CGFloat(max(total, 1)))
                            .stroke(green, style: StrokeStyle(lineWidth: w, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                    }
                }
                .padding(w / 2)
                .transition(.opacity)
            }
        }
        .frame(width: s, height: s)
        // The done moment: a spring that overshoots a little — a plain fade with Reduce Motion.
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(response: 0.35, dampingFraction: 0.55), value: done)
        .animation(.easeOut(duration: 0.25), value: packed)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(done ? "all \(word)" : "\(packed) of \(total) \(word)")
        .accessibilityIdentifier(id)
    }
}

/// What is left on a trip being packed (0.82, spec 07 part 20), under its count: "23 left · 2 to
/// charge · about 25 min" — muted; nothing left, "All packed" in green.
struct WhatsLeftLine: View {
    let left: WhatsLeft
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Text(left.words)
            .font(.system(.subheadline, weight: left.allPacked ? .semibold : .regular).monospacedDigit())
            .foregroundStyle(left.allPacked ? GroupProgressMark.words(scheme) : Theme.muted)
            .lineLimit(2).minimumScaleFactor(0.85)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier("trip-left")
    }
}

/// ⊘ (a circle with a slash) to set a line aside, ↻ (an arrow round) to take it
/// back — drawn, like every mark in this app.
struct AsideMark: View {
    let back: Bool
    var body: some View {
        let d = back
            ? "M17.5 9.5A6 6 0 1 0 18 13.5M18 8v3.5h-3.5"
            : "M12 4.5a7.5 7.5 0 1 0 0 15a7.5 7.5 0 1 0 0-15M7 17L17 7"
        SVGPath.path(d)
            .stroke(style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))
            .frame(width: 24, height: 24)
            .foregroundStyle(Theme.muted)
    }
}

/// Show note, from a line's menu (0.104 — his words, 28 Oct 2026: "During my packing, I sometimes don't
/// understand what the English word means, so I would need to have a way to see the notes for an item"):
/// the line's name, then everything written about its thing (`Library.lineNotes`), each under its small
/// label — In Swedish, Note, Note on the Hiking template, Note on this trip, Note for the way home. A
/// bubble pointing at the line, on the iPhone too (as Home's sync light), so the list stays in sight;
/// Done, Escape or a click beside it closes it. Spec 03.
struct LineNoteCard: View {
    let name: String
    let notes: [LineNote]
    let done: () -> Void

    #if os(macOS)
    static let width: CGFloat = 300
    #else
    static let width: CGFloat = 320
    #endif

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 12) {
                Text(name)
                    .font(.system(.headline)).foregroundStyle(Theme.ink)
                    .lineLimit(2).fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("trip-note-name")
                Spacer(minLength: 8)
                Button("Done", action: done)
                    .buttonStyle(HeaderButtonStyle(tint: AppSection.events.color, filled: true)).focusEffectDisabled()
                    .keyboardShortcut(.cancelAction)
                    .commandS { done() }
                    .accessibilityIdentifier("trip-note-done")
            }
            ForEach(Array(notes.enumerated()), id: \.offset) { k, note in
                VStack(alignment: .leading, spacing: 2) {
                    Text(note.label)
                        .font(.system(.footnote, weight: .semibold)).foregroundStyle(Theme.muted)
                        .accessibilityIdentifier("trip-note-\(k)-label")
                    Text(note.text)
                        .font(.system(.body)).foregroundStyle(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("trip-note-\(k)")
                }
            }
        }
        .padding(16)
        // A width of its own: a bubble takes its content's ideal width, and wrapping words have none.
        .frame(width: LineNoteCard.width, alignment: .leading)
        .presentationCompactAdaptation(.popover)
        .presentationBackground(Theme.card)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("trip-note")
    }
}

/// A tick mark, drawn — the web app's own (M8.5 12.2 l2.4 2.4 4.6-5), scaled.
struct Tick: Shape {
    func path(in rect: CGRect) -> Path {
        let k = rect.width / 24
        return SVGPath.path("M8.5 12.2l2.4 2.4 4.6-5").applying(CGAffineTransform(scaleX: k, y: k))
    }
}

#if os(macOS)
/// Space and Esc on a trip with lines selected (0.105): Space ticks them (unticks them, all ticked), Esc lets them
/// go. Read by a key monitor BEFORE the window sees them, and taken: as hidden shortcuts they also reached the
/// button that had the keyboard's focus — GitHub's Mac probe, 28 Oct 2026: Space ticked the selection and the
/// next Esc closed the trip. Only in the trip's own window while it is in front, never while a field is typed in
/// (Space types a space there), and never with ⌘, ⌥, ⌃ or ⇧ held.
final class SelectionKeys: ObservableObject {
    @Published var space = 0
    @Published var escape = 0
    /// Lines are selected on this window's trip.
    var active = false
    weak var window: NSWindow?
    private var token: Any?
    /// The keys whose press was taken: their release is taken too. Let through, the release of Space and then
    /// of Esc reached the window, and the Esc after a Space closed the trip (GitHub's Mac probes, 28 Oct 2026 —
    /// the same with Space and Esc as hidden shortcuts).
    private var held: Set<UInt16> = []
    private var lastEscape = Date.distantPast

    /// Done was pressed by Esc while lines are selected, or a moment after an Esc that let them go: the
    /// selection's, not Done's.
    func isSelectionsEscape(_ event: NSEvent?) -> Bool {
        guard let event, event.type == .keyDown || event.type == .keyUp, event.keyCode == 53 else { return false }
        return active || Date().timeIntervalSince(lastEscape) < 0.8
    }

    func start() {
        stop()
        token = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp]) { [weak self] event in self?.take(event) ?? event }
    }
    func stop() {
        if let token { NSEvent.removeMonitor(token) }
        token = nil
        held = []
    }
    deinit { stop() }

    private func take(_ event: NSEvent) -> NSEvent? {
        if event.type == .keyUp { return held.remove(event.keyCode) != nil ? nil : event }
        guard active, let window, event.window === window, window.isKeyWindow,
              event.modifierFlags.intersection([.command, .option, .control, .shift]).isEmpty else { return event }
        switch event.keyCode {
        case 53:                                 // Esc — in a field too: the selection goes first
            held.insert(53)
            if !event.isARepeat { escape += 1; lastEscape = Date() }
            return nil
        case 49:                                 // Space — a field being typed in keeps it
            if let field = window.firstResponder as? NSTextView, field.isEditable { return event }
            held.insert(49)
            if !event.isARepeat { space += 1 }   // held down, it ticks once
            return nil
        default: return event
        }
    }

    /// Under the UI tests, on a selected line's marker: what the keys would meet — for a failure's words.
    var said: String {
        let first = window?.firstResponder.map { String(describing: type(of: $0)) } ?? "-"
        let key = NSApp.keyWindow.map { String(describing: type(of: $0)) } ?? "none"
        return "active \(active) window \(window != nil) key \(window?.isKeyWindow == true) first \(first) keyWindow \(key) same \(NSApp.keyWindow === window)"
    }

    /// A selected line's tint and the bar's ring: the accent colour he chose in System Settings — and with
    /// Multicolor (none chosen) the Finder's blue: the app's own accent there is the trip's green, the colour of a
    /// packed line and of Pack's light.
    static var colour: Color {
        UserDefaults.standard.object(forKey: "AppleAccentColor") == nil
            ? Color(nsColor: .systemBlue) : Color(nsColor: .controlAccentColor)
    }
}
#endif

// MARK: - Redesign B, stage 2 (0.111): the trip's grouped rows

private struct InGroupKey: EnvironmentKey { static let defaultValue = false }

extension EnvironmentValues {
    /// A card drawn as a ROW of a grouped list (B, 0.111): Before you start, Weather and Bags at the top of
    /// a trip stand in one card with hairlines between, as Apple's Settings — each drops its own frame.
    var inGroup: Bool {
        get { self[InGroupKey.self] }
        set { self[InGroupKey.self] = newValue }
    }
}

/// A card of its own, or — inside `GroupedRows` — a plain row of the group (0.111).
private struct TripCardLook: ViewModifier {
    let inGroup: Bool
    let border: Color
    func body(content: Content) -> some View {
        if inGroup {
            content
        } else {
            content
                .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(border, lineWidth: 1).allowsHitTesting(false))
        }
    }
}

extension View {
    func tripCardLook(_ inGroup: Bool, border: Color = Theme.line) -> some View {
        modifier(TripCardLook(inGroup: inGroup, border: border))
    }
}

/// One grouped inset list (B, 0.111): its rows in one rounded card, a hairline between them. The rows
/// are given as a list of views that may be absent; the hairlines go only between those shown.
struct GroupedRows: View {
    /// Each row with a name of its own, so a row coming or going leaves the others' state alone.
    let rows: [(key: String, view: AnyView)]
    var id: String
    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.element.key) { n, row in
                if n > 0 { CardHairline() }
                row.view
            }
        }
        .environment(\.inGroup, true)
        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: 1).allowsHitTesting(false))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(id)
    }
}

/// A packing line's cell in its section's card (B, 0.111): the first rounded at the top, the last at the
/// bottom, a hairline over every one but the first. Drawn per row, so the list stays lazy.
struct LineCell: View {
    let first: Bool
    let last: Bool
    /// Where the hairline starts: past a trip line's circle; the row's own edge elsewhere (0.112).
    var inset: CGFloat = Metrics.mark + 14
    var body: some View {
        let r: CGFloat = 12
        UnevenRoundedRectangle(topLeadingRadius: first ? r : 0, bottomLeadingRadius: last ? r : 0,
                               bottomTrailingRadius: last ? r : 0, topTrailingRadius: first ? r : 0)
            .fill(Theme.card)
            .overlay(alignment: .top) {
                if !first { Theme.line.frame(height: 1).padding(.leading, inset) }
            }
            .accessibilityHidden(true)
    }
}

/// "‹ Trips" (0.111): the back arrow at the top left of a trip's page — it closes the page, as Done does.
struct BackArrow: View {
    let title: String
    let tint: Color
    let id: String
    let act: () -> Void
    var body: some View {
        Button(action: act) {
            HStack(spacing: 2) {
                SVGPath.path("M15 6l-6 6 6 6")
                    .stroke(style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))
                    .onGrid(Metrics.glyph)
                Text(title).font(.system(.body))
            }
            .foregroundStyle(tint)
            .frame(minHeight: Metrics.tap).contentShape(Rectangle())
        }
        .buttonStyle(.plain).focusEffectDisabled()
        .accessibilityIdentifier(id)
        .accessibilityLabel(title)
    }
}
