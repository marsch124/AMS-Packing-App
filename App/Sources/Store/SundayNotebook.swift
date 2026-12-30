import Foundation
import UserNotifications
import SwiftUI
import PackingLibrary

/// Next week's notebook, ready on Sunday evening (0.143, his pick 9): one reminder that comes every week, on the iPhone
/// only — the Mac would say it a second time. A tap opens the notebook with the chosen ready-made one on it and next
/// week on part 1; he only presses Print. Off until he switches it on.
@MainActor
final class SundayNotebook: ObservableObject {
    static let shared = SundayNotebook()
    static let onKey = "ams.notebook.sunday", timeKey = "ams.notebook.sundayTime", setKey = "ams.notebook.sundaySet"
    static let defaultTime = "18:00"
    /// (`-sundayTapped`: the UI tests open the app as the reminder does.)
    @Published var tapped = AMSPackingApp.testing && ProcessInfo.processInfo.arguments.contains("-sundayTapped")
    /// The Notebook page is reading a scan: the tap waits until it is done.
    @Published var reading = false
    /// iOS would not take it: said beside the switch.
    @Published private(set) var failed = false
    private var last: Task<Void, Never>?

    /// What he chose; the week always goes on part 1.
    static func set(_ library: Library) -> NotebookSet {
        let id = UserDefaults.standard.string(forKey: setKey) ?? ""
        var s = (library.ownNotebookSets() + NotebookSet.ready).first { $0.id == id } ?? NotebookSet.ready[0]
        s.week = true; s.parts[1] = nil
        return s
    }

    func reschedule() {
        #if os(iOS)
        guard !AMSPackingApp.testing else { return }
        let on = UserDefaults.standard.bool(forKey: Self.onKey), before = last
        let time = (UserDefaults.standard.string(forKey: Self.timeKey).flatMap(Library.cleanTime) ?? Self.defaultTime).split(separator: ":").compactMap { Int($0) }
        last = Task { await before?.value; let ok = await Self.put(on ? time : []); if failed == ok { failed = !ok } }
        #endif
    }

    /// `time` empty: off.
    nonisolated private static func put(_ time: [Int]) async -> Bool {
        let center = UNUserNotificationCenter.current(), id = "notebook-sunday"
        guard time.count == 2 else { center.removePendingNotificationRequests(withIdentifiers: [id]); return true }
        let content = UNMutableNotificationContent()
        content.title = "Next week\u{2019}s notebook is ready"
        content.body = "Tap to look at it and print."
        content.sound = .default
        content.userInfo = ["edc": "notebook"]
        // Every Sunday (1), until he switches it off.
        let when = DateComponents(hour: time[0], minute: time[1], weekday: 1)
        do { try await center.add(UNNotificationRequest(identifier: id, content: content, trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: true))); return true } catch { return false }
    }
}

#if os(iOS)
struct SundayNotebookPart: View {
    @EnvironmentObject var model: LibraryModel
    @ObservedObject private var sunday = SundayNotebook.shared
    @AppStorage(SundayNotebook.onKey) private var on = false
    @AppStorage(SundayNotebook.timeKey) private var time = SundayNotebook.defaultTime
    @AppStorage(SundayNotebook.setKey) private var set = "week"
    @State private var blocked = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        let sets = model.library.ownNotebookSets() + NotebookSet.ready
        VStack(alignment: .leading, spacing: 6) {
            Toggle(isOn: Binding(get: { on }, set: { want in
                Task {
                    let ok = want ? await PackingReminders.shared.askToShow() : false
                    on = want && ok; blocked = want && !ok
                    sunday.reschedule()
                }
            })) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Next week\u{2019}s, every Sunday").font(.system(.callout)).foregroundStyle(Theme.ink)
                    Text("A reminder opens it with the week on part 1.").font(.system(.footnote)).foregroundStyle(Theme.muted)
                }
            }
            .tint(AppSection.events.color).accessibilityIdentifier("notebook-sunday")
            if on {
                HStack(spacing: 6) {
                    Text("At").font(.system(.callout)).foregroundStyle(Theme.ink)
                    DatePicker("", selection: Binding(get: { LeaveTimes.date(time) }, set: { time = LeaveTimes.words($0) }), displayedComponents: .hourAndMinute)
                        .labelsHidden().datePickerStyle(.compact).fixedSize().accessibilityIdentifier("notebook-sunday-time")
                }
                DropDown(title: "Its parts", heading: .beside, options: sets.map { ($0.id, $0.name) }, selected: sets.contains { $0.id == set } ? set : "week",
                         id: "notebook-sunday-set", tint: AppSection.home.color) { set = $0 }
            }
            if blocked || sunday.failed {
                Text(blocked ? "This iPhone does not allow the app to remind you. Allow it in the iPhone\u{2019}s Settings, under Notifications."
                             : "The iPhone did not take the reminder. Switch it off and on again.")
                    .font(.system(.footnote, weight: .semibold)).foregroundStyle(EDCLook.alarm).fixedSize(horizontal: false, vertical: true).accessibilityIdentifier("notebook-sunday-refused")
            }
        }
        .task { await lookUp() }
        .onChange(of: scenePhase) { _, phase in if phase == .active { Task { await lookUp() } } }
        .onChange(of: time) { _, _ in sunday.reschedule() }
    }

    private func lookUp() async { let now = await PackingReminders.shared.permission(); blocked = on && now == .refused }
}
#endif
