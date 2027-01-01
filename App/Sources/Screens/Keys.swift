import SwiftUI
import PackingCore
import PackingLibrary
#if os(macOS)
import AppKit
#endif

// Keyboard shortcuts (0.103) — his asks of 27 Oct 2026: "when I am in a trip and want to press
// Command-S, it does not work", and "I would also like keyboard shortcuts to change tabs. Home,
// Trips, Templates, Care, To do and Settings."
//
// The rule (spec 06 §20a): ⌘S = Save, or Done; Escape = Cancel, or close; ⌘Q quits; ⌘1 … ⌘6 are the
// six tabs, as Apple's own apps number theirs (the Mac's Go menu, ⌘, for Settings).
//
// Why ⌘S did nothing on a trip: a SwiftUI button carries ONE keyboard shortcut, and Done on a page that
// only shows something (a trip, How it works, Search, a list of things …) carries Escape — 0.92 gave ⌘S
// only to the pages that change something. So ⌘S went to the Thing menu's Save, which is switched off
// unless a thing's page is open. `commandS` is the second key of such a Done.
//
// Mac only. The hidden button behind a Done is built for the Mac's keyboard; on an iPhone or iPad it stayed in
// the accessibility tree whatever `accessibilityHidden` said (the iPhone run of 27 Oct 2026 found a second
// "guide-done" button, labelled Save, beside every Done) — so there it is left out: an iPhone or iPad keeps the
// ⌘S of the pages that change something (a real Save button, 0.92) and Esc / ⌘. everywhere.

extension View {
    /// ⌘S as this button's second key: it does what the button does. A button carries one shortcut and
    /// Done already carries Escape (`.cancelAction`), so a hidden button behind it holds ⌘S — no size of its
    /// own, out of VoiceOver's way, never in the way of a tap (as How it works' ⌘F, 0.90). Mac only (see above).
    @ViewBuilder
    func commandS(when on: Bool = true, _ action: @escaping () -> Void) -> some View {
        #if os(macOS)
        background {
            if on {
                Button("Save") { action() }
                    .pageKey(KeyboardShortcut("s", modifiers: .command))
                    .buttonStyle(.plain)
                    .opacity(0).allowsHitTesting(false).accessibilityHidden(true)
            }
        }
        #else
        self
        #endif
    }
}

// A page's Escape and ⌘S wait while one of its drop-downs is open (0.149): Escape then closes the list and not the
// page. Every `DropDown` says so itself, by a preference that is true while any of them is open (so no flag is
// shared); `holdsPageKeys()` on the page hears it and tells the page's buttons, whose keys are `pageKey`s.
struct ListOpenKey: PreferenceKey {
    static let defaultValue = false
    static func reduce(value: inout Bool, nextValue: () -> Bool) { value = nextValue() || value }
}

private struct ListOpenValue: EnvironmentKey { static let defaultValue = false }
extension EnvironmentValues {
    /// One of the page's drop-downs is open.
    var listOpen: Bool {
        get { self[ListOpenValue.self] }
        set { self[ListOpenValue.self] = newValue }
    }
}

private struct PageKey: ViewModifier {
    let key: KeyboardShortcut
    let on: Bool
    @Environment(\.listOpen) private var listOpen
    func body(content: Content) -> some View { content.keyboardShortcut(on && !listOpen ? key : nil) }
}

private struct HoldsPageKeys: ViewModifier {
    @State private var open = false
    func body(content: Content) -> some View {
        content.environment(\.listOpen, open).onPreferenceChange(ListOpenKey.self) { open = $0 }
    }
}

extension View {
    /// The button's key, but not while a drop-down of the page is open.
    func pageKey(_ key: KeyboardShortcut, when on: Bool = true) -> some View { modifier(PageKey(key: key, on: on)) }
    /// On a page with drop-downs: its `pageKey`s wait for them.
    func holdsPageKeys() -> some View { modifier(HoldsPageKeys()) }
}

#if os(macOS)
/// Is a page (a sheet) open? The tab keys are off while one is — the Apple modal rule: tabs do not change
/// underneath a page with changes not confirmed yet.
final class PageWatch: ObservableObject {
    static let shared = PageWatch()

    /// A sheet is on one of the app's windows. Said to the Go menu, which greys its items.
    @Published private(set) var open = false
    /// The trip whose page is in front with nothing over it (0.105, `TripPages`): Quick open (⌘K) stays on for its
    /// commands. nil = none.
    @Published private(set) var tripInFront: String?
    private var watching: [Any] = []

    private init() {
        let names: [Notification.Name] = [NSWindow.willBeginSheetNotification, NSWindow.didEndSheetNotification,
                                          NSWindow.didBecomeKeyNotification, NSWindow.didResignKeyNotification,
                                          NSWindow.willCloseNotification]
        for name in names {
            watching.append(NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                // "Will begin": the sheet is attached a moment later (as `QuitGuard.start`); "did end": it is
                // still on its way out, so look again once it has gone.
                DispatchQueue.main.async { self?.refresh() }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { self?.refresh() }
            })
        }
        refresh()
    }

    func refresh() {
        let now = NSApplication.shared.windows.contains { $0.sheetParent != nil || $0.attachedSheet != nil }
        if now != open { open = now }
        let trip = MainActor.assumeIsolated { TripPages.inFront() }
        if trip != tripInFront { tripInFront = trip }
    }
}
#endif

/// What the Go menu needs of the window in front: which tab it shows, and how to change it. Given by
/// `RootView` to its scene (`focusedSceneValue`), so the menu acts on the window in front and is off
/// when none of the app's tab windows is.
struct SectionSwitch {
    let current: AppSection
    let go: (AppSection) -> Void
}

private struct SectionSwitchKey: FocusedValueKey {
    typealias Value = SectionSwitch
}

extension FocusedValues {
    var sectionSwitch: SectionSwitch? {
        get { self[SectionSwitchKey.self] }
        set { self[SectionSwitchKey.self] = newValue }
    }
}

#if os(macOS)
/// The Go menu: the six tabs, ⌘1 to ⌘6 in the tab bar's order, the tab showing ticked. Off while a page is open.
/// Then Quick Open… ⌘K (0.105, QuickOpen.swift) — on while no page is open, and on a trip's page for its commands.
struct GoCommands: Commands {
    @FocusedValue(\.sectionSwitch) private var window
    @FocusedValue(\.pageOpener) private var opener
    @ObservedObject private var pages = PageWatch.shared

    var body: some Commands {
        CommandMenu("Go") {
            ForEach(Array(AppSection.goList.enumerated()), id: \.element) { n, section in
                Toggle(section.label, isOn: Binding(get: { window?.current == section }, set: { _ in window?.go(section) }))
                    .keyboardShortcut(KeyEquivalent(Character(String(n + 1))), modifiers: .command)
                    .disabled(window == nil || pages.open)
            }
            Divider()
            Button("Quick Open\u{2026}") { opener?.quickOpen?() }
                .keyboardShortcut("k", modifiers: .command)
                .disabled(opener?.quickOpen == nil || (pages.open && pages.tripInFront == nil))
        }
    }
}

/// ⌘, opens the Settings tab (the Mac's convention, in the app menu), and Help ▸ Keyboard Shortcuts opens
/// How it works at its Keyboard shortcuts topic. Both off while a page is open.
struct SettingsAndHelpCommands: Commands {
    @FocusedValue(\.sectionSwitch) private var window
    @ObservedObject private var pages = PageWatch.shared

    var body: some Commands {
        CommandGroup(replacing: .appSettings) {
            Button("Settings\u{2026}") { window?.go(.settings) }
                .keyboardShortcut(",", modifiers: .command)
                .disabled(window == nil || pages.open)
        }
        CommandGroup(replacing: .help) {
            Button("Keyboard Shortcuts") {
                LibraryModel.shared.keysToOpen = true
                window?.go(.settings)
            }
            .disabled(window == nil || pages.open)
        }
    }
}

extension ThingKeys {
    /// The Go menu's items, ⌘, and Help's Keyboard Shortcuts, named for the tests (SwiftUI hands a menu item
    /// no identifier; `nameMenuItems` calls this): `go-home`, `go-events`, `go-templates`, `go-care`,
    /// `go-actions`, `go-settings`, `go-settings-comma`, `help-keys` — and since 0.105 `go-quick-open`,
    /// `file-new-thing`, `file-new-window`.
    static func nameGoMenuItems(_ bar: NSMenu) {
        let tabs = Dictionary(uniqueKeysWithValues: AppSection.goList.map { ($0.label, "go-\($0.rawValue)") })
        func name(_ item: NSMenuItem, _ id: String) {
            guard item.identifier?.rawValue != id else { return }
            item.identifier = NSUserInterfaceItemIdentifier(id)
        }
        for top in bar.items {
            switch top.title {
            case "Go":
                for item in top.submenu?.items ?? [] { if let id = tabs[item.title] { name(item, id) } }
                for item in top.submenu?.items ?? [] where item.title.hasPrefix("Quick Open") { name(item, "go-quick-open") }
            case "File":
                for item in top.submenu?.items ?? [] {
                    if item.title == "New Thing" { name(item, "file-new-thing") }
                    if item.title == "New Window" { name(item, "file-new-window") }
                }
            case "Help":
                for item in top.submenu?.items ?? [] where item.title == "Keyboard Shortcuts" { name(item, "help-keys") }
            default:
                for item in top.submenu?.items ?? [] where item.keyEquivalent == "," { name(item, "go-settings-comma") }
            }
        }
    }
}
#endif
