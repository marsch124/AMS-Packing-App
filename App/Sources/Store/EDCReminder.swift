import Foundation
import UserNotifications
import PackingCore
import PackingLibrary

/// The evening reminder of the EDC pouches (0.139, his pick 6): off until he switches it on, on the iPhone only —
/// the Mac would say the same thing a second time. WHAT it says is the model's (`Library.edcChargeNotice`): a
/// battery whose last charge is so many days ago, or that was never ticked charged. Evenings with nothing to
/// charge get none.
///
/// The next 14 evenings are planned, and planned again at every change of the library and whenever the app comes
/// to the front: a charge ticked on the Mac counts here once iCloud has brought it.
@MainActor
final class EDCReminder: ObservableObject {
    static let shared = EDCReminder()
    static let onKey = "ams.edc.reminder", timeKey = "ams.edc.reminderTime", daysKey = "ams.edc.reminderDays"
    /// Not the minute of a trip's own messages (19:00 and 20:00).
    static let defaultTime = "19:30", defaultDays = 7
    static let dayChoices = [1, 2, 3, 5, 7, 14, 30]
    private static let evenings = 14

    /// A tapped one: Home opens Charge tonight.
    @Published var tapped = false
    /// iOS would not take one: said beside the switch.
    @Published private(set) var failed = false
    private var last: Task<Void, Never>?

    static var isOn: Bool { UserDefaults.standard.bool(forKey: onKey) }
    static var time: String { UserDefaults.standard.string(forKey: timeKey).flatMap(Library.cleanTime) ?? defaultTime }
    static var days: Int { let n = UserDefaults.standard.integer(forKey: daysKey); return n > 0 ? n : defaultDays }

    struct Evening: Sendable { let day: String; let at: Date; let words: String }

    /// The reminders still to come.
    static func plan(_ library: Library, time: String, days: Int, now: Date = Today.now) -> [Evening] {
        let parts = time.split(separator: ":").compactMap { Int($0) }
        guard parts.count == 2 else { return [] }
        return (0..<evenings).compactMap { n in
            let day = addDays(Today.local, n)
            guard let start = Today.date(day), let at = Calendar.current.date(bySettingHour: parts[0], minute: parts[1], second: 0, of: start),
                  at > now else { return nil }
            let words = library.edcChargeNotice(day: day, at: at, after: days, trips: TripMessages.movesOn)
            return words.isEmpty ? nil : Evening(day: day, at: at, words: words)
        }
    }

    func reschedule(_ library: Library) {
        EDCCareDay.shared.reschedule(library)
        #if os(iOS)
        // An empty library is one not read yet: what waits stays.
        guard !AMSPackingApp.testing, !library.isEmpty || !Self.isOn else { return }
        let plan = Self.isOn ? Self.plan(library, time: Self.time, days: Self.days) : []
        let before = last
        // One after the other: two plans at once would take each other's out.
        last = Task { await before?.value; let ok = await Self.put(plan); if failed == ok { failed = !ok } }
        #endif
    }

    /// Off the main thread. What is wanted is put first (the same name replaces it), then only the others go.
    nonisolated private static func put(_ plan: [Evening]) async -> Bool {
        let center = UNUserNotificationCenter.current()
        let ours = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix("edc-charge-") }
        var wanted = Set<String>(), ok = true
        for e in plan {
            let content = UNMutableNotificationContent()
            content.title = "EDC: charge tonight"
            content.body = e.words
            content.sound = .default
            content.userInfo = ["edc": "charge"]
            let id = "edc-charge-\(e.day)"
            wanted.insert(id)
            let when = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: e.at)
            do { try await center.add(UNNotificationRequest(identifier: id, content: content, trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false))) }
            catch { ok = false }
        }
        let stale = ours.filter { !wanted.contains($0) }
        if !stale.isEmpty { center.removePendingNotificationRequests(withIdentifiers: stale) }
        return ok
    }
}
