import Foundation
import UserNotifications
import PackingCore
import PackingLibrary

/// Packing reminders on this device — his pre-trip idea 7 (2 Oct 2026). At nine in
/// the morning of the day a packing step falls due: the trip's name, and what is left
/// in each step due that day. Per device and off until he turns it on in Settings —
/// his iPhone and his Mac both reminding him would be the same news twice.
///
/// Under the UI tests nothing is asked of the system: the permission question is the
/// system's own window, and no test can answer it.
@MainActor
final class PackingReminders: NSObject, UNUserNotificationCenterDelegate {
    static let shared = PackingReminders()
    static let onKey = "ams.reminders"
    static let hour = 9
    private static let prefix = "packing-"

    /// Where a tapped reminder goes: the trip it is about.
    var open: ((String) -> Void)?

    static var isOn: Bool { UserDefaults.standard.bool(forKey: onKey) }

    /// UI tests only (`-pretendRemindersBlocked`): switched on here earlier, then
    /// switched off for the app in the device's Settings.
    private static var pretendBlocked: Bool { ProcessInfo.processInfo.arguments.contains("-pretendRemindersBlocked") }

    func start() {
        guard !AMSPackingApp.testing else {
            if Self.pretendBlocked { UserDefaults.standard.set(true, forKey: Self.onKey) }
            return
        }
        UNUserNotificationCenter.current().delegate = self
    }

    /// What the device says about reminders from this app NOW.
    enum Permission { case allowed, refused, notAskedYet }

    /// May reminders be shown on this device NOW? Asks the system, never him: no
    /// question appears. `refused` once they are switched off for the app in the
    /// device's Settings (or he said no when asked) — while the switch here may say
    /// either. `notAskedYet` is no refusal: the question comes when he switches on.
    func permission() async -> Permission {
        if AMSPackingApp.testing { return Self.pretendBlocked ? .refused : .allowed }
        switch await UNUserNotificationCenter.current().notificationSettings().authorizationStatus {
        case .authorized, .provisional: return .allowed
        case .denied: return .refused
        default: return .notAskedYet
        }
    }

    /// Ask once. True when reminders may be shown.
    func askToShow() async -> Bool {
        if AMSPackingApp.testing { return !Self.pretendBlocked }
        let center = UNUserNotificationCenter.current()
        switch await center.notificationSettings().authorizationStatus {
        // (Not .ephemeral: that is the iPhone's App Clips only, and the Mac has no such
        // thing — naming it broke the Mac build, 0.49 on GitHub.)
        case .authorized, .provisional: return true
        case .denied: return false
        default: return (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        }
    }

    /// The reminders still to come: today's only while it is not yet nine.
    static func upcoming(_ library: Library, now: Date = Date()) -> [Library.PackingReminder] {
        library.reminderPlan(today: Today.local).filter { r in
            guard let when = moment(r.date) else { return false }
            return when > now
        }
    }

    /// Nine in the morning of a day, on this device's clock.
    static func moment(_ ymd: String) -> Date? {
        guard var parts = day(ymd) else { return nil }
        parts.hour = hour; parts.minute = 0
        return Calendar.current.date(from: parts)
    }

    private static func day(_ ymd: String) -> DateComponents? {
        let p = ymd.split(separator: "-").compactMap { Int($0) }
        guard p.count == 3 else { return nil }
        var c = DateComponents()
        c.year = p[0]; c.month = p[1]; c.day = p[2]
        return c
    }

    /// Put the waiting reminders right for this library: every one of ours out,
    /// the plan back in. Called whenever the library settles after a change.
    func reschedule(_ library: Library) async {
        guard !AMSPackingApp.testing else { return }
        let center = UNUserNotificationCenter.current()
        let ours = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(Self.prefix) }
        center.removePendingNotificationRequests(withIdentifiers: ours)
        guard Self.isOn else { return }
        let status = await center.notificationSettings().authorizationStatus
        guard status == .authorized || status == .provisional else { return }
        for r in Self.upcoming(library) {
            guard var parts = Self.day(r.date) else { continue }
            parts.hour = Self.hour; parts.minute = 0
            let content = UNMutableNotificationContent()
            content.title = r.tripName
            content.body = r.says
            content.sound = .default
            content.userInfo = ["tripId": r.tripId]
            let request = UNNotificationRequest(identifier: "\(Self.prefix)\(r.tripId)-\(r.date)", content: content,
                                                trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false))
            try? await center.add(request)
        }
    }

    // Shown while the app is open too; a tap opens the trip. The forms WITH a completion handler, called on the
    // main thread (0.139): with the async ones iOS is answered from a background thread and the app crashes when
    // a reminder is tapped (found in AMS Stop Complaining, 26 Dec 2026).
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                            withCompletionHandler done: @escaping (UNNotificationPresentationOptions) -> Void) {
        DispatchQueue.main.async { done([.banner, .list, .sound]) }
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                            withCompletionHandler done: @escaping () -> Void) {
        let info = response.notification.request.content.userInfo.reduce(into: [String: String]()) { all, pair in
            if let key = pair.key as? String, let value = pair.value as? String { all[key] = value }
        }
        DispatchQueue.main.async {
            MainActor.assumeIsolated { Self.tapped(info) }
            done()
        }
    }

    private static func tapped(_ info: [String: String]) {
        if info["edc"] == "care" { EDCCareDay.shared.tapped = true; return }      // care day (0.140): All care
        if info["edc"] == "notebook" { SundayNotebook.shared.tapped = true; return }      // Sunday notebook (0.143)
        // The EDC pouches' evening reminder (0.139): Charge tonight.
        if info["edc"] != nil { EDCReminder.shared.tapped = true; return }
        // A warranty or care reminder (0.120): the Inventory tab.
        if let thing = info["inventory"] { InventoryReminders.shared.open?(thing); return }
        guard let id = info["tripId"] else { return }
        // A trip message (0.77): Back to packing and Have a good trip open the trip; Welcome
        // home, its review.
        if let kind = info["trip"].flatMap(TripMessage.Kind.init(rawValue:)) { TripMessages.shared.open?(id, kind); return }
        // A door check (0.69) opens its trip on just what is left; a packing reminder, the trip.
        if let door = info["door"].flatMap(DoorCheck.Kind.init(rawValue:)) { DoorChecks.shared.open?(id, door); return }
        shared.open?(id)
    }
}
