import Foundation
import UserNotifications
import PackingCore
import PackingLibrary

/// Care day's reminder (0.140, his pick 41): one, at ten on that Sunday, on the iPhone only. The care day itself
/// is kept on the pouches, so both devices know it. A Sunday with nothing to do gets no reminder. The next two
/// care days are planned, and again at every change of the library (`EDCReminder.reschedule` calls it).
@MainActor
final class EDCCareDay: ObservableObject {
    static let shared = EDCCareDay()
    static let time = "10:00"
    /// A tapped one: Home opens All care.
    @Published var tapped = false
    /// iOS would not take one: said on the page.
    @Published private(set) var failed = false
    private var last: Task<Void, Never>?

    struct Day: Sendable { let day: String; let at: Date; let words: String }

    static func plan(_ library: Library, now: Date = Today.now) -> [Day] {
        var out: [Day] = [], from = Today.local
        for _ in 0..<2 {
            let day = library.edcCareDay(onOrAfter: from)
            guard !day.isEmpty, let start = Today.date(day) else { break }
            from = addDays(day, 1)
            let words = library.edcCareNotice(day: day)
            guard !words.isEmpty, let at = Calendar.current.date(bySettingHour: 10, minute: 0, second: 0, of: start), at > now else { continue }
            out.append(Day(day: day, at: at, words: words))
        }
        return out
    }

    func reschedule(_ library: Library) {
        #if os(iOS)
        // An empty library is one not read yet: what waits stays.
        guard !AMSPackingApp.testing, !library.isEmpty else { return }
        let plan = Self.plan(library), before = last
        last = Task { await before?.value; let ok = await Self.put(plan); if failed == ok { failed = !ok } }
        #endif
    }

    nonisolated private static func put(_ plan: [Day]) async -> Bool {
        let center = UNUserNotificationCenter.current()
        let ours = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix("edc-care-") }
        var wanted = Set<String>(), ok = true
        // Switched on from the Mac: the page on this iPhone asks once, and plans again; refused, it says so.
        let status = await center.notificationSettings().authorizationStatus
        if status == .authorized || status == .provisional {
            for d in plan {
                let content = UNMutableNotificationContent()
                content.title = "EDC: care day"
                content.body = d.words
                content.sound = .default
                content.userInfo = ["edc": "care"]
                let id = "edc-care-\(d.day)"
                wanted.insert(id)
                let when = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: d.at)
                do { try await center.add(UNNotificationRequest(identifier: id, content: content, trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false))) }
                catch { ok = false }
            }
        }
        let stale = ours.filter { !wanted.contains($0) }
        if !stale.isEmpty { center.removePendingNotificationRequests(withIdentifiers: stale) }
        return ok
    }
}
