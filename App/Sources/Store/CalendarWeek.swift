import Foundation
import EventKit
import SwiftUI
import PackingLibrary

/// His calendar for the notebook's week page (0.143, his pick 8). Read only, on this device, and only once he switches
/// "With my calendar" on. What it holds goes on the paper; the lines that were printed are kept with the printed
/// notebook, so a scan does not take them for handwriting.
@MainActor
final class CalendarWeek {
    static let shared = CalendarWeek()
    static let onKey = "ams.notebook.calendar", offKey = "ams.notebook.calendarsOff"
    static var refused: String { "Your calendar cannot be read. Allow it in the \(SyncCard.device)\u{2019}s Settings, under Privacy, Calendars." }
    private let store = EKEventStore()

    struct One: Identifiable { let id: String, name: String, from: String, color: Color }

    var allowed: Bool { AMSPackingApp.testing || EKEventStore.authorizationStatus(for: .event) == .fullAccess }

    /// The system asks once; after a no the page says where to allow it.
    func ask() async -> Bool {
        if allowed { return true }
        guard (try? await store.requestFullAccessToEvents()) == true else { return false }
        store.reset()
        return true
    }

    func calendars() -> [One] {
        if AMSPackingApp.testing { return [One(id: "a", name: "Home", from: "Test", color: .blue), One(id: "b", name: "Choir", from: "Test", color: .orange)] }
        guard allowed else { return [] }
        return store.calendars(for: .event)
            .map(Self.one)
            .sorted { ($0.from.lowercased(), $0.name.lowercased(), $0.id) < ($1.from.lowercased(), $1.name.lowercased(), $1.id) }
    }

    /// The ones he took off, a line for each: id, account and name. The system may give a calendar a new id, so the
    /// account and the name count once that id is gone (`ids` = those there are now): one he took off never comes back by itself.
    static func isOff(_ kept: String, _ c: One, _ ids: Set<String>) -> Bool {
        kept.split(separator: "\n").contains { let p = $0.components(separatedBy: "\t"); return p[0] == c.id || !ids.contains(p[0]) && p.dropFirst() == [clean(c.from), clean(c.name)] }
    }
    static func set(_ kept: String, _ c: One, on: Bool, _ ids: Set<String>) -> String {
        let rest = kept.split(separator: "\n").map(String.init).filter { !isOff($0, c, ids) }
        return (on ? rest : rest + [[c.id, clean(c.from), clean(c.name)].joined(separator: "\t")]).joined(separator: "\n")
    }
    private static func clean(_ s: String) -> String { s.split(whereSeparator: \.isWhitespace).joined(separator: " ") }

    private static func one(_ c: EKCalendar) -> One { One(id: c.calendarIdentifier, name: c.title, from: c.source?.title ?? "", color: Color(cgColor: c.cgColor ?? CGColor(gray: 0.5, alpha: 1))) }

    /// A line for each entry, day by day; nil = it may not be read.
    func events(_ dates: [String]) async -> [[String]]? {
        guard allowed else { return nil }
        if AMSPackingApp.testing { return dates.indices.map { $0 == 0 ? ["09:00 Dentist", "18:30 Choir"] : $0 == 3 ? ["Holiday"] : [] } }
        let kept = UserDefaults.standard.string(forKey: Self.offKey) ?? "", all = store.calendars(for: .event), ids = Set(all.map(\.calendarIdentifier)), use = all.filter { !Self.isOff(kept, Self.one($0), ids) }
        guard !use.isEmpty else { return dates.map { _ in [] } }                    // none chosen would mean all of them
        let days = dates.compactMap(Self.day)
        guard days.count == dates.count, let first = days.first, let last = days.last, let end = Calendar.current.date(byAdding: .day, value: 1, to: last) else { return nil }
        let box = Box(store: store, ask: store.predicateForEvents(withStart: first, end: end, calendars: use))
        return await Task.detached(priority: .userInitiated) { Self.lines(box.store.events(matching: box.ask), days) }.value
    }

    /// The names on each day of these calendars, without the times (0.148).
    private func names(_ dates: [String], in use: [EKCalendar]) async -> [[String]]? {
        guard !use.isEmpty else { return dates.map { _ in [] } }
        let days = dates.compactMap(Self.day)
        guard days.count == dates.count, let first = days.first, let last = days.last, let end = Calendar.current.date(byAdding: .day, value: 1, to: last) else { return nil }
        let box = Box(store: store, ask: store.predicateForEvents(withStart: first, end: end, calendars: use))
        return await Task.detached(priority: .userInitiated) { Self.lines(box.store.events(matching: box.ask), days, times: false) }.value
    }

    /// The device's own birthday calendar and the holidays it follows.
    private var festive: [EKCalendar] {
        let words = ["holiday", "feiertag", "helgdag", "festivo", "feria", "f\u{00E9}ri\u{00E9}", "festivit\u{00E0}"]
        return store.calendars(for: .event).filter { c in c.type == .birthday || words.contains { c.title.localizedStandardContains($0) } }
    }
    func festiveNames() -> [String] { AMSPackingApp.testing ? ["Birthdays", "Holidays"] : allowed ? festive.map(\.title) : [] }
    /// Birthdays and holidays of a month by its day, "6": Epiphany; nil = it may not be read.
    func festive(_ month: String) async -> [String: [String]]? {
        guard allowed else { return nil }
        if AMSPackingApp.testing { return ["6": ["Epiphany"], "20": ["Kim Example 50"]] }
        let dates = (1...NotebookMonth.days(month)).map { String(format: "%@-%02d", month, $0) }
        guard let got = await names(dates, in: festive) else { return nil }
        var out: [String: [String]] = [:]
        for (n, day) in got.enumerated() where !day.isEmpty { out["\(n + 1)"] = day.map(CalendarWords.birthday) }
        return out
    }

    /// The calendar AMS Triathlon Training writes its sessions into.
    static let trainingName = "Training"
    private var training: [EKCalendar] { store.calendars(for: .event).filter { $0.title == Self.trainingName } }
    var hasTraining: Bool { AMSPackingApp.testing || (allowed && !training.isEmpty) }
    /// The plan of these seven days; nil = it may not be read.
    func training(_ dates: [String]) async -> [[String]]? {
        guard allowed else { return nil }
        if AMSPackingApp.testing { return [["Swim 40"], ["Bike 1h30min"], ["Run 35"], ["Rest day"], ["Strength 45"], ["Bike 3h"], ["Run 1h10min"]] }
        return await names(dates, in: training)
    }
    /// A day's first moment, also where the clocks change at midnight and there is no 00:00.
    private static func day(_ iso: String) -> Date? {
        let p = iso.split(separator: "-").compactMap { Int($0) }
        guard p.count == 3 else { return nil }
        var cal = Calendar(identifier: .gregorian); cal.timeZone = .current
        return cal.date(from: DateComponents(year: p[0], month: p[1], day: p[2], hour: 12)).map(cal.startOfDay)
    }
    /// The store may be read from any thread.
    private struct Box: @unchecked Sendable { let store: EKEventStore; let ask: NSPredicate }

    nonisolated private static func lines(_ all: [EKEvent], _ days: [Date], times: Bool = true) -> [[String]] {
        let clock = DateFormatter(); clock.locale = Locale(identifier: "en_GB"); clock.dateFormat = "HH:mm"
        // Cancelled, or he said no.
        let mine = all.filter { e in e.status != .canceled && e.attendees?.first(where: \.isCurrentUser)?.participantStatus != .declined }
        return days.map { day in
            let next = Calendar.current.date(byAdding: .day, value: 1, to: day) ?? day.addingTimeInterval(86_400)
            var rows: [(Bool, Date, String)] = []
            for e in mine {
                guard let start = e.startDate, let end = e.endDate, start < next, end > day || (start >= day && end >= start) else { continue }
                let name = (e.title ?? "").split(whereSeparator: \.isWhitespace).joined(separator: " "), says = name.isEmpty ? "No title" : name
                // All day, or begun on a day before: no time.
                let whole = e.isAllDay || start < day
                rows.append((!whole, start, whole || !times ? says : "\(clock.string(from: start)) \(says)"))
            }
            rows.sort { ($0.0 ? 1 : 0, $0.1, $0.2) < ($1.0 ? 1 : 0, $1.1, $1.2) }
            var seen = Set<String>()                        // the same entry in two calendars
            return rows.map(\.2).filter { seen.insert($0).inserted }
        }
    }
}

/// Which calendars are printed; all, until he takes one off.
struct CalendarChoice: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage(CalendarWeek.offKey) private var kept = ""

    var body: some View {
        let blue = AppSection.home.color, all = CalendarWeek.shared.calendars(), ids = Set(all.map(\.id))
        VStack(spacing: 0) {
            HStack {
                Text("Which calendars").font(.system(.title3, weight: .bold)).foregroundStyle(blue)
                Spacer()
                Button("Done") { dismiss() }.buttonStyle(HeaderButtonStyle(tint: blue)).focusEffectDisabled()
                    .keyboardShortcut(.cancelAction).commandS { dismiss() }.accessibilityIdentifier("calendars-done")
            }
            .padding(16)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if all.isEmpty { Text("No calendar was found.").font(.system(.callout)).foregroundStyle(Theme.muted) }
                    ForEach(Array(all.enumerated()), id: \.element.id) { n, c in
                        Toggle(isOn: Binding(get: { !CalendarWeek.isOff(kept, c, ids) }, set: { kept = CalendarWeek.set(kept, c, on: $0, ids) })) {
                            HStack(spacing: 8) {
                                Circle().fill(c.color).frame(width: 12, height: 12)
                                VStack(alignment: .leading, spacing: 0) {
                                    Text(c.name).font(.system(.body)).foregroundStyle(Theme.ink)
                                    Text(c.from).font(.system(.footnote)).foregroundStyle(Theme.muted)
                                }
                            }
                        }
                        .tint(AppSection.events.color).padding(.vertical, 5).accessibilityIdentifier("calendar-\(n)")
                        Theme.line.frame(height: 1)
                    }
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 440)
        #endif
        .accessibilityElement(children: .contain).accessibilityIdentifier("calendars-page")
    }
}
