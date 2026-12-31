import SwiftUI
import Combine
import CoreSpotlight
import PackingCore
import PackingLibrary

/// The frame of the app: one screen at a time, and the tab bar under it.
struct RootView: View {
    @State private var tab: AppSection = .home
    /// A tab asked for from outside waits for the emergency page's Edit, as the page it opens does (0.140).
    private var section: AppSection { get { tab } nonmutating set { EmergencyHold.run { tab = newValue } } }
    @EnvironmentObject var model: LibraryModel
    @Environment(\.scenePhase) private var scenePhase
    /// The window's undo manager (0.105): on the iPhone it holds his steps for shake to undo (`SystemUndo`).
    @Environment(\.undoManager) private var undoManager
    #if os(macOS)
    /// For a Dock menu choice made while no window is open (0.86, `GrabQuickActions`).
    @Environment(\.openWindow) private var openWindow
    #endif
    /// The app went to the background since it was last in front (the UI tests play
    /// "something happened while he was away" on its return).
    @State private var wasAway = false
    /// A page this window opened over its tab (0.105): ⌘N's new thing, or what Quick open opened (QuickOpen.swift).
    @State private var rootPage: RootPage?
    /// This window, for `RootPages`.
    @State private var windowKey = UUID()

    var body: some View { page }

    /// The web app's column, on the Mac.
    static let column: CGFloat = 720

    /// How File ▸ New Thing and Quick open reach this window (0.105).
    private var opener: PageOpener {
        let open: (RootPage) -> Void = { rootPage = $0 }
        #if os(macOS)
        let tab = section
        let sections = SectionSwitch(current: section, go: { section = $0 })
        return PageOpener(open: open, quickOpen: {
            let target = QuickOpenTarget(opener: PageOpener(open: open), sections: sections, trip: PageWatch.shared.tripInFront)
            QuickOpenPanel.shared.toggle(over: NSApp.keyWindow, target: target, tab: tab)
        })
        #else
        return PageOpener(open: open)
        #endif
    }

    /// The frame (0.110, the redesign "B" — his pick, 11 Nov 2026). The iPhone: the tab's screen, and
    /// over its foot a floating, glass-style bar of five tabs. The Mac: a sidebar at the left — the
    /// five parts and Settings — and the screen beside it, under the window's normal title bar.
    @ViewBuilder
    private var frame: some View {
        #if os(macOS)
        HStack(spacing: 0) {
            SideBar(section: $tab)
            Theme.line.frame(width: 1)
            SectionScreen(section: section, go: { section = $0 })
                .frame(maxWidth: RootView.column)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .navigationTitle(section.label)
        #else
        SectionScreen(section: section, go: { section = $0 })
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .safeAreaInset(edge: .bottom, spacing: 0) { TabBar(section: $tab) }
        #endif
    }

    private var page: some View {
        frame
        .background(Theme.bg.ignoresSafeArea())
        // The Go menu acts on the window in front (0.103, Keys.swift): which tab it shows and how to change it.
        .focusedSceneValue(\.sectionSwitch, SectionSwitch(current: section, go: { section = $0 }))
        // File ▸ New Thing and Go ▸ Quick Open (0.105) open their pages over this window's tab, which stays.
        .focusedSceneValue(\.pageOpener, opener)
        .sheet(item: $rootPage) { RootPageView(page: $0).environmentObject(model) }
        .onChange(of: rootPage) { _, page in
            if page != nil { RootPages.opened(windowKey) { rootPage = nil } } else { RootPages.closed(windowKey) }
        }
        .onDisappear { RootPages.closed(windowKey) }       // a window closed with its page up
        // New Thing under the app icon (iPhone) or in the Dock's menu (Mac), 0.105: Home opens it, as a Spotlight result.
        // A tapped "EDC: charge tonight" (0.139): Home opens it.
        .onReceive(EDCReminder.shared.$tapped) { if $0 { section = .home } }
        .onReceive(SundayNotebook.shared.$tapped.combineLatest(SundayNotebook.shared.$reading)) { if $0, !$1 { section = .home } }     // "Next week's notebook is ready" (0.143)
        .onReceive(EDCCareDay.shared.$tapped) { if $0 { section = .home } }     // "EDC: care day" (0.140)
        .onChange(of: model.newThingToOpen, initial: true) { _, asked in if asked { section = .home } }
        // Packing reminders (his idea 7): a tapped one opens its trip on Home; and
        // whenever the library settles after a change, the waiting ones are put right.
        .onAppear {
            PackingReminders.shared.open = { id in
                section = .home
                model.tripToOpen = id
            }
            PackingReminders.shared.start()
            // A tapped warranty or care reminder (0.120): the Inventory tab.
            InventoryReminders.shared.open = { _ in section = .care }   // 0.135: no Inventory tab; Your things is in Care
            #if os(iOS)
            SaveNote.shared.watchKeyboard()    // a failed save's note sits above the keyboard (0.93)
            SystemUndo.shared.use(undoManager, model)            // shake to undo (0.105)
            #if DEBUG
            UndoTestHook.install()
            #endif
            #endif
            // A tapped door check (0.69): its trip, on just what is left.
            DoorChecks.shared.open = { id, kind in
                section = .home
                model.tripFocus = LibraryModel.TripFocus(tripId: id, home: kind == .home)
                model.tripToOpen = id
            }
            // A tapped trip message (0.77, spec 07 part 16): its trip — "Welcome home", its review;
            // "Charge tonight" (0.87), its To charge.
            TripMessages.shared.open = { id, kind in
                section = .home
                if kind == .home { model.tripFocus = LibraryModel.TripFocus(tripId: id, home: false, review: true) }
                if kind == .charge { model.tripFocus = LibraryModel.TripFocus(tripId: id, home: false, charge: true) }
                model.tripToOpen = id
            }
            if AMSPackingApp.testing {
                RootView.playTappedDoorCheck(model)
                RootView.playTappedTripMessage(model)
                // A Spotlight result tapped as the app opens (0.92).
                ThingSpotlight.playTapped("-spotlightTap")
            }
            #if os(macOS)
            // The Dock icon's menu (0.86) opens a window first when none is open.
            GrabQuickActions.mainWindows += 1
            GrabQuickActions.openMainWindow = { openWindow(id: AMSPackingApp.mainWindowId) }
            GrabQuickActions.playDockMenu("-dockMenu")
            #endif
        }
        #if os(macOS)
        .onDisappear {
            GrabQuickActions.mainWindows -= 1
            if GrabQuickActions.mainWindows == 0 {
                GrabQuickActions.playDockMenu("-dockMenuWhenClosed")
                ThingSpotlight.playTapped("-spotlightTapWhenClosed")
            }
        }
        #endif
        .onReceive(model.$library.debounce(for: .seconds(2), scheduler: RunLoop.main)) { library in
            Task { await PackingReminders.shared.reschedule(library) }
            Task { await InventoryReminders.shared.reschedule(library) }
            EDCReminder.shared.reschedule(library)
            Task { await DoorChecks.shared.reschedule(library) }
            Task { await TripMessages.shared.reschedule(library) }
            // The grab lists Shortcuts offers by name follow his — and so do the four under
            // the app icon (0.86): a list added, renamed, removed or moved on Home.
            PackingShortcuts.updateAppShortcutParameters()
            GrabQuickActions.refresh(library)
            // His things in this device's Spotlight (0.92): what changed is handed over again.
            ThingSpotlight.shared.sync(library)
        }
        // Back from the shop: what was ticked in Reminders is ticked here (field test 8.4).
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await ShopReminders.shared.readBack(into: model) } }
            // Back in front — perhaps from the device's Settings, where reminders were
            // allowed again: put the packing reminders right at once, not at the next
            // change of the library.
            if phase == .active { Task { await PackingReminders.shared.reschedule(model.library) } }
            if phase == .active { Task { await InventoryReminders.shared.reschedule(model.library) } }
            if phase == .active { EDCReminder.shared.reschedule(model.library); SundayNotebook.shared.reschedule() }
            if phase == .active { Task { await DoorChecks.shared.reschedule(model.library) } }
            if phase == .active { Task { await TripMessages.shared.reschedule(model.library) } }
            // The day alone moves a trip under way on — and so where a thing is, in Spotlight.
            if phase == .active { ThingSpotlight.shared.sync(model.library) }
            if phase == .background {
                wasAway = true
                // What he finds under the icon on the Home Screen is right as he gets there.
                GrabQuickActions.refresh(model.library)
            }
            if phase == .active, wasAway {
                wasAway = false
                if AMSPackingApp.testing { RootView.playWhatHappenedWhileAway(model) }
            }
        }
        // A sync that hangs heals itself (0.104, `SyncHealer`): it looks every 30 s and as the app comes to
        // the front, and restarts the connection when an exchange has hung. Once per run.
        .onAppear { SyncHealer.shared.start(model) }
        #if os(iOS)
        .onChange(of: undoManager.map(ObjectIdentifier.init)) { _, _ in SystemUndo.shared.use(undoManager, model) }
        #endif
        // This device checks in by itself while it syncs (0.101, `SyncWatch.checkInIfDue`): as the app
        // opens, every minute while it runs (a quarter of an hour apart at most), and back in front.
        // Today's currency rates (0.121), once a day, for the totals.
        .task { await RatesWatch.refreshIfDue(model) }
        // The five sample things, once, on the iPhone (0.122).
        .task { await SampleThingsSeed.addOnceIfDue(model) }
        // Spare parts that are due go onto To buy (0.124) — as the app opens and comes to the front.
        .task {
            for _ in 0..<60 where model.state != .ready { try? await Task.sleep(for: .seconds(1)) }
            PartsWatch.sync(model)
        }
        .task {
            while !Task.isCancelled {
                SyncWatch.checkInIfDue(model)
                try? await Task.sleep(for: .seconds(60))
            }
        }
        .onChange(of: scenePhase) { _, phase in if phase == .active { SyncWatch.checkInIfDue(model); PartsWatch.sync(model) } }
        // A place's printed code, read by the iPhone's Camera (0.69): it opens on Home.
        .onOpenURL { model.open($0) }
        // A thing's result tapped in Spotlight (0.92) — at a cold start or while the app runs, on
        // the iPhone and the Mac: its page opens on Home.
        .onContinueUserActivity(CSSearchableItemActionType) { ThingSpotlight.open($0) }
        .onChange(of: model.thingToOpen, initial: true) { _, id in if id != nil { section = .home } }
        .onChange(of: model.placeToOpen, initial: true) { _, place in if place != nil { section = .home } }
        // A Shortcut asked for a grab list or a trip: both open on Home.
        .onChange(of: model.grabToOpen, initial: true) { _, id in if id != nil { section = .home } }
        .onChange(of: model.grabMenuOpen, initial: true) { _, open in if open { section = .home } }
        .onChange(of: model.tripToOpen, initial: true) { _, id in if id != nil { section = .home } }
        // A window sent him to a tab (Search → a to-do → To do).
        .onChange(of: model.tabToOpen) { _, tab in
            guard let tab else { return }
            section = tab
            model.tabToOpen = nil
        }
    }

    /// UI tests only (`-tapDoorCheck out|home`): a door check tapped as the app opens —
    /// for the first trip with that time set.
    private static func playTappedDoorCheck(_ model: LibraryModel) {
        let args = ProcessInfo.processInfo.arguments
        guard let n = args.firstIndex(of: "-tapDoorCheck"), n + 1 < args.count else { return }
        let home = args[n + 1] == "home"
        guard let trip = model.library.trips.first(where: { !Library.leaveTime($0, home: home).isEmpty }) else { return }
        DoorChecks.shared.open?(trip.id, home ? .home : .out)
    }

    /// UI tests only (`-tapTripMessage break|onsite|review|charge`): a trip message tapped as the app
    /// opens — for the first trip with lines.
    private static func playTappedTripMessage(_ model: LibraryModel) {
        let args = ProcessInfo.processInfo.arguments
        guard let n = args.firstIndex(of: "-tapTripMessage"), n + 1 < args.count,
              let kind = TripMessage.Kind(rawValue: args[n + 1]),
              let trip = model.library.trips.first(where: { !$0.entries.isEmpty }) else { return }
        TripMessages.shared.open?(trip.id, kind)
    }

    /// UI tests only: what reaches the app from outside while it is in the
    /// background, played when it comes back to the front — as a Shortcut or the
    /// Action button would (`-openGrabOnReturn <word>`), a tapped packing reminder
    /// (`-openNextTripOnReturn`), the other device's later write that no longer
    /// holds his own grab lists (`-dropOwnGrabListsOnReturn`), or (iPhone, 0.86) an entry
    /// under the app icon (`-quickActionOnReturn <title>`), or (iPhone, 0.92) a thing's result
    /// tapped in Spotlight (`-spotlightTapOnReturn <name>`).
    private static func playWhatHappenedWhileAway(_ model: LibraryModel) {
        let args = ProcessInfo.processInfo.arguments
        if let n = args.firstIndex(of: "-openGrabOnReturn"), n + 1 < args.count {
            model.grabToOpen = model.library.allGrabLists().first { $0.label == args[n + 1] || $0.title == args[n + 1] }?.id
        }
        if args.contains("-openNextTripOnReturn"), let next = model.library.nextTrip(today: Today.local) {
            PackingReminders.shared.open?(next.id)
        }
        if args.contains("-dropOwnGrabListsOnReturn") {
            model.change(undoable: false) { $0.meta[GRAB_OWN_META] = nil }
        }
        // The other device put a thing in another bag while its page was open here (0.93):
        // `-bagOnReturn <thing> <bag>`.
        if let n = args.firstIndex(of: "-bagOnReturn"), n + 2 < args.count,
           let id = model.library.items.first(where: { $0.name == args[n + 1] })?.id {
            model.change(undoable: false) { _ = $0.updateThing(id: id) { $0.container = args[n + 2] } }
        }
        #if os(iOS)
        // An entry under the app icon tapped while the app waited in the background (0.86).
        if let n = args.firstIndex(of: "-quickActionOnReturn"), n + 1 < args.count {
            GrabQuickActions.playWhileRunning(title: args[n + 1])
        }
        ThingSpotlight.playTapped("-spotlightTapOnReturn")
        #endif
    }
}

/// One section's screen. The ones not built yet show their mark and their name.
private struct SectionScreen: View {
    let section: AppSection
    /// A screen that sends him somewhere else (the to-do chip → Actions).
    var go: (AppSection) -> Void = { _ in }
    @EnvironmentObject var model: LibraryModel

    var body: some View {
        Group {
            switch (model.state, section) {
            case (.failed(let why), _):
                Text(why).font(.system(.body, weight: .semibold)).foregroundStyle(Color(hex: 0xdc3d43))
                    .multilineTextAlignment(.center).padding(24)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .accessibilityIdentifier("library-problem")
            case (.empty, .home): FirstRunView()
            case (.ready, .home): HomeScreen()
            case (.ready, .templates): TemplatesScreen()
            case (.ready, .events): EventsScreen(goToActions: { go(.actions) })
            case (.ready, .actions): ActionsScreen()
            case (.ready, .care): CareScreen()
            case (.ready, .inventory): InventoryScreen()
            case (.ready, .settings), (.empty, .settings): SettingsScreen()
            default: placeholder
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // A named container must say it CONTAINS its children, or it swallows
        // their identifiers and the tests cannot find anything inside it.
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screen-\(section.rawValue)")
    }

    private var placeholder: some View {
        VStack(spacing: 18) {
            Spacer()
            SectionMark(section: section, size: 96, weight: 1.6)
                .foregroundStyle(section.color)
            Text(section.label)
                .font(.system(.title, weight: .bold))
                .foregroundStyle(Theme.ink)
                .accessibilityIdentifier("screen-title")
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }
}

/// The iPhone's tab bar (0.110, the redesign "B"): five tabs — Settings is the nut on Home now — in a
/// rounded bar that floats over the foot of the page, glass on iOS 26, each tab his hand-drawn mark in
/// its part's colour. Settings open lights Home, where its door is. The version is on Home (`app-version`).
private struct TabBar: View {
    @Binding var section: AppSection
    @EnvironmentObject var model: LibraryModel

    var body: some View {
        // What is still open on the To do tab's two sides (0.101, `Library.toDoTabCount`).
        let open = model.library.toDoTabCount()
        HStack(spacing: 0) {
            ForEach(AppSection.tabs) { s in
                TabButton(section: s, current: $section, count: s == .actions ? open : nil)
            }
        }
        .padding(.horizontal, 6).padding(.vertical, 4)
        .glassBar()
        .frame(maxWidth: 520)
        .padding(.horizontal, 16)
        .padding(.bottom, 2)
        .frame(maxWidth: .infinity)
    }
}

/// The Mac's sidebar (0.110): the five parts and, under them, Settings — each its mark and its name,
/// the open one on a soft band of its colour; To do's badge at the right of its row.
private struct SideBar: View {
    @Binding var section: AppSection
    @EnvironmentObject var model: LibraryModel

    var body: some View {
        let open = model.library.toDoTabCount()
        VStack(alignment: .leading, spacing: 2) {
            ForEach(AppSection.tabs) { s in
                TabButton(section: s, current: $section, count: s == .actions ? open : nil, row: true)
            }
            Spacer(minLength: 12)
            TabButton(section: .settings, current: $section, count: nil, row: true)
            Text(AppInfo.version)
                .font(.system(.caption2, weight: .semibold))
                .foregroundStyle(Theme.muted.opacity(0.7))
                .padding(.leading, 10).padding(.top, 2)
                .allowsHitTesting(false)
                .accessibilityIdentifier("sidebar-version")
        }
        .padding(.horizontal, 8).padding(.vertical, 10)
        .frame(width: 180)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Theme.card.opacity(0.6).ignoresSafeArea())
    }
}

/// One tab (iPhone) or sidebar row (Mac). Its own type (0.101): GitHub's Mac could not type-check the
/// badge's words inside the `ForEach` in reasonable time.
private struct TabButton: View {
    let section: AppSection
    @Binding var current: AppSection
    let count: ToDoTabCount?
    var row = false

    /// Settings is reached from Home: while it is open, Home's tab is the lit one.
    private var active: Bool { section == current || (!row && section == .home && current == .settings) }

    var body: some View {
        // The two counts behind the badge, in words: VoiceOver says them, and on the Mac they are the
        // tab's tooltip (0.101). In DEBUG builds the value starts with the badge's number, for the tests.
        let words: String = count.map { $0.total > 0 ? $0.words : "" } ?? ""
        var value: String = words
        #if DEBUG
        if let c = count {
            let badge: String = c.badge.map { "badge " + $0 } ?? "no badge"
            value = badge + " \u{00B7} " + c.words
        }
        #endif
        let selected: AccessibilityTraits = section == current ? .isSelected : []
        return Button { current = section } label: {
            if row { SideRowLabel(section: section, active: active, badge: count?.badge) }
            else { TabButtonLabel(section: section, active: active, badge: count?.badge) }
        }
        .buttonStyle(.plain)
        .focusEffectDisabled()      // no keyboard ring round a tab on the Mac
        .accessibilityIdentifier("tab-\(section.rawValue)")
        .accessibilityLabel(section.label)
        .accessibilityValue(value)
        #if os(macOS)
        .help(words)
        #endif
        .accessibilityAddTraits(selected)
    }
}

private struct TabButtonLabel: View {
    let section: AppSection
    let active: Bool
    /// The tab's badge (0.101 — his words, 26 Oct 2026): To do's open to-dos and to-buys together, nil = none.
    var badge: String? = nil

    var body: some View {
        VStack(spacing: 1) {
            SectionMark(section: section, size: 22, weight: active ? 2.2 : 1.9)
                .foregroundStyle(section.color)
                .frame(width: 30, height: 26)
                .overlay(alignment: .topTrailing) { if let badge { TabBadge(text: badge).offset(x: 12, y: -4) } }
            Text(section.label)
                .font(.system(.caption2, weight: active ? .bold : .semibold))
                .foregroundStyle(active ? section.color : Theme.muted)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, minHeight: 44)
        .background(Capsule().fill(active ? section.color.opacity(0.14) : Color.clear))
        .contentShape(Rectangle())
    }
}

private struct SideRowLabel: View {
    let section: AppSection
    let active: Bool
    var badge: String? = nil

    var body: some View {
        HStack(spacing: 8) {
            SectionMark(section: section, size: 18, weight: active ? 2.2 : 1.9)
                .foregroundStyle(section.color)
            Text(section.label)
                .font(.system(.body, weight: active ? .semibold : .regular))
                .foregroundStyle(active ? section.color : Theme.ink)
                .lineLimit(1)
            Spacer(minLength: 4)
            if let badge { TabBadge(text: badge) }
        }
        .padding(.horizontal, 10)
        .frame(maxWidth: .infinity, minHeight: Metrics.row, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 8).fill(active ? section.color.opacity(0.14) : Color.clear))
        .contentShape(Rectangle())
    }
}

extension View {
    /// The bar's glass (iOS 26), or a thin material with a hairline on older systems.
    @ViewBuilder
    func glassBar() -> some View {
        if #available(iOS 26.0, macOS 26.0, *) {
            self.glassEffect(.regular, in: Capsule())
        } else {
            self.background(Capsule().fill(.ultraThinMaterial))
                .overlay(Capsule().stroke(Theme.line, lineWidth: 1))
        }
    }
}

/// A tab's badge, as Apple draws one on a tab bar (0.101): the number in white on red, a capsule at
/// least as wide as it is tall, at the top right of the tab's mark — ringed in the bar's own colour,
/// so it stands apart from the To do mark's red when that tab is open. Hidden from VoiceOver: the
/// tab says the counts in words.
private struct TabBadge: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(.caption2, weight: .semibold).monospacedDigit())
            .foregroundStyle(.white)
            .lineLimit(1).fixedSize()
            .padding(.horizontal, 5)
            .frame(minWidth: 18, minHeight: 18)
            .background(Capsule().fill(AppSection.actions.color))
            .padding(2)
            .background(Capsule().fill(Theme.card))
            .accessibilityHidden(true)
    }
}

// MARK: - A save that failed (0.93, the outside review of 0.92 — his "fix 1, 2 and 6")
//
// One failed save replaced every tab with the error, and the failed change stayed waiting in the
// store. Now the store rolls it back (`CloudStore.apply`), the library is read again — the screen
// shows what is kept — and this note says so for a few seconds, in plain words, over whatever is
// open. A page is a sheet above the tabs, so the note is a small window of its own: on the iPhone
// above the tab bar — and above the keyboard while it is up — on the Mac at the foot of the window
// in front (a sheet's own window when one is open). A tap puts it away.

@MainActor
final class SaveNote {
    static let shared = SaveNote()
    static let words = "Couldn't save that \u{2014} try again."
    private var hide: DispatchWorkItem?
    #if os(iOS)
    private var window: UIWindow?
    /// The keyboard's top on the screen while it is up — the note sits above it.
    private var keyboardTop: CGFloat?
    private var watching: NSObjectProtocol?

    /// Where the keyboard is, heard from the app's start (RootView): a note shown while it is up
    /// would sit under it.
    func watchKeyboard() {
        guard watching == nil else { return }
        watching = NotificationCenter.default.addObserver(
            forName: UIResponder.keyboardWillChangeFrameNotification, object: nil, queue: .main
        ) { [weak self] note in
            let end = (note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue
            Task { @MainActor in self?.keyboardMoved(end) }
        }
    }

    private func keyboardMoved(_ end: CGRect?) {
        guard let screen = SaveNote.scene()?.coordinateSpace.bounds else { return }
        if let end, end.height > 0, end.minY < screen.height { keyboardTop = end.minY } else { keyboardTop = nil }
        if let w = window { place(w) }
    }

    private static func scene() -> UIWindowScene? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        return scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first
    }

    /// Above the tab bar, and above the keyboard while it is up; across the middle.
    private func place(_ w: UIWindow) {
        guard let scene = w.windowScene else { return }
        let screen = scene.coordinateSpace.bounds
        let size = w.frame.size
        let bottom = scene.windows.first(where: \.isKeyWindow)?.safeAreaInsets.bottom ?? 0
        var y = screen.height - bottom - size.height - 64
        if let top = keyboardTop { y = min(y, top - size.height - 12) }
        w.frame = CGRect(x: (screen.width - size.width) / 2, y: y, width: size.width, height: size.height)
    }
    #else
    private var panel: NSPanel?
    #endif

    /// The note, for a few seconds. Since 0.102 also a save that crossed (`LibraryModel.reload`):
    /// its own words and identifier, longer, and wrapped on two lines where one is too wide.
    func show(_ words: String = SaveNote.words, id: String = "save-problem", seconds: Double = 4) {
        close()
        #if os(iOS)
        guard let scene = SaveNote.scene() else { return }
        let host = UIHostingController(rootView: SaveNoteView(words: words, id: id) { [weak self] in self?.close() })
        host.view.backgroundColor = .clear
        host.safeAreaRegions = []
        let screen = scene.coordinateSpace.bounds
        let size = host.sizeThatFits(in: CGSize(width: screen.width - 32, height: 200))
        let w = UIWindow(windowScene: scene)
        w.windowLevel = .alert + 1
        w.backgroundColor = .clear
        w.rootViewController = host
        w.frame = CGRect(origin: .zero, size: size)
        place(w)
        w.isHidden = false                     // shown, never made key: typing stays where it was
        window = w
        #else
        guard let front = NSApp.keyWindow ?? NSApp.mainWindow else { return }
        let host = NSHostingView(rootView: SaveNoteView(words: words, id: id) { [weak self] in self?.close() })
        let size = host.fittingSize
        let p = NSPanel(contentRect: NSRect(x: front.frame.midX - size.width / 2, y: front.frame.minY + 24,
                                            width: size.width, height: size.height),
                        styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = false
        p.contentView = host
        front.addChildWindow(p, ordered: .above)
        panel = p
        #endif
        let work = DispatchWorkItem { [weak self] in self?.close() }
        hide = work
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: work)
    }

    func close() {
        hide?.cancel()
        hide = nil
        #if os(iOS)
        window?.isHidden = true
        window = nil
        #else
        if let p = panel {
            p.parent?.removeChildWindow(p)
            p.orderOut(nil)
        }
        panel = nil
        #endif
    }
}

/// The note's look: calm, the app's card and ink, a thin line round it.
private struct SaveNoteView: View {
    let words: String
    let id: String
    let close: () -> Void
    /// Wider than one short line (a save that crossed, 0.102): wrapped, at most this wide.
    private var long: Bool { words.count > 40 }

    var body: some View {
        Text(words)
            .font(.system(.subheadline, weight: .semibold))
            .foregroundStyle(Theme.ink)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16).padding(.vertical, 10)
            .frame(width: long ? 330 : nil)
            .fixedSize(horizontal: !long, vertical: true)
            .background(RoundedRectangle(cornerRadius: 20).fill(Theme.card))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(Theme.line, lineWidth: 1))
            .padding(4)
            .contentShape(Rectangle())
            .onTapGesture(perform: close)
            .accessibilityIdentifier(id)
    }
}
