import SwiftUI
import PackingCore
import PackingLibrary
import UniformTypeIdentifiers

// What the Month, the Training week, the Golf card and the packing lists take from elsewhere (0.148, his picks 16, 17, 18
// and 20 of 31 Dec 2026). The choices are kept on this device; what is printed is kept with the notebook.

@MainActor
final class NotebookPlan: ObservableObject {
    static let bigKey = "ams.notebook.big", monthKey = "ams.notebook.monthFor", festiveKey = "ams.notebook.festive"
    static let trainingKey = "ams.notebook.training", mondayKey = "ams.notebook.trainingMonday", courseKey = "ams.notebook.course"

    /// By month, and by the week's Monday; nil = not read, or it may not be.
    @Published private(set) var days: [String: [String: [String]]] = [:]
    @Published private(set) var sessions: [String: [[String]]] = [:]

    static func hasMonth(_ parts: [Int: NotebookTemplate]) -> Bool { parts.values.contains { [.month, .monthLeft, .monthRight].contains($0) } }

    /// A month that has passed is not printed.
    static func month(_ kept: String) -> String { kept >= String(Today.local.prefix(7)) ? kept : "" }
    /// The week he chose; once it has passed, this one.
    static func week(_ monday: String) -> NotebookWeek? {
        let now = NotebookWeek(today: Today.local, ahead: 0)
        guard let first = now?.dates.first, let ahead = daysBetween(first, monday), ahead > 0 else { return now }
        return NotebookWeek(today: Today.local, ahead: ahead / 7)
    }

    /// What the calendar holds now. "" = all there; else why it cannot be printed.
    func read(_ parts: [Int: NotebookTemplate], month: String, festive: Bool, training: Bool, monday: String) async -> String {
        var wrong = ""
        let month = Self.month(month)
        if festive, !month.isEmpty, Self.hasMonth(parts) {
            let got = await CalendarWeek.shared.festive(month)
            days[month] = got
            if got == nil { wrong = "\(CalendarWeek.refused) Or switch \u{201C}With birthdays and holidays\u{201D} off." }
        }
        if training, parts.values.contains(.trainingWeek), let w = Self.week(monday), let first = w.dates.first {
            let got = await CalendarWeek.shared.training(w.dates)
            sessions[first] = got
            if got == nil { wrong = "\(CalendarWeek.refused) Or switch \u{201C}With my training plan\u{201D} off." }
        }
        return wrong
    }

    func fill(_ x: inout NotebookExtras, _ parts: [Int: NotebookTemplate], _ library: Library, month: String, festive: Bool, training: Bool, monday: String, course: String) {
        let month = Self.month(month)
        if Self.hasMonth(parts), !month.isEmpty { x.month = month; if festive { x.days = days[month] ?? [:] } }
        if training, parts.values.contains(.trainingWeek), let w = Self.week(monday), let got = w.dates.first.flatMap({ sessions[$0] }), got.contains(where: { !$0.isEmpty }) {
            x.training = CalendarWords.training(got); x.trainingTitle = "Week \(w.number)"
        }
        if parts.values.contains(.golf), let c = library.golfCourses().first(where: { $0.id == course }) { x.golf = .init(name: c.name, pars: c.pars) }
    }
}

/// What they ask for on the Notebook page, when one of them is on a part.
struct NotebookPlanRows: View {
    @EnvironmentObject var model: LibraryModel
    @ObservedObject var plan: NotebookPlan
    let parts: [Int: NotebookTemplate]
    /// A problem to say at the top of the page; "" = none.
    let say: (String) -> Void
    @AppStorage(NotebookPlan.monthKey) private var month = ""
    @AppStorage(NotebookPlan.festiveKey) private var festive = false
    @AppStorage(NotebookPlan.trainingKey) private var training = false
    @AppStorage(NotebookPlan.mondayKey) private var monday = ""
    @AppStorage(NotebookPlan.courseKey) private var course = ""
    @State private var choosing = false
    @State private var brought = ""
    /// Why new courses did not come in by themselves; "" = they did.
    @State private var missed = ""
    @State private var known = GolfFile.known
    @State private var looking = false
    /// A file he chose is being read; `chosen` counts them.
    @State private var reading = false
    @State private var chosen = 0

    var body: some View {
        if NotebookPlan.hasMonth(parts) { monthRows }
        if parts.values.contains(.trainingWeek) { trainingRows }
        if parts.values.contains(.golf) { golfRows }
    }

    @ViewBuilder private var monthRows: some View {
        let blue = TemplateLook.tint(.plan), now = NotebookPlan.month(month)
        DropDown(title: "Month for", heading: .beside, options: (0..<15).map { NotebookMonth.after(String(Today.local.prefix(7)), by: $0) }.map { ($0, NotebookMonth.title($0)) },
                 selected: now, id: "notebook-month-for", tint: blue, blank: "Any month, no dates", search: false) { month = $0 }
        if !now.isEmpty {
            toggle("With birthdays and holidays", $festive, blue, "notebook-festive")
            if festive {
                let from = CalendarWeek.shared.festiveNames()
                note(!CalendarWeek.shared.allowed ? CalendarWeek.refused : from.isEmpty ? "No birthday or holiday calendar was found on this \(SyncCard.device). You can add one in Apple\u{2019}s Calendar." : "From your calendar: \(from.joined(separator: ", ")).")
            }
        }
    }

    @ViewBuilder private var trainingRows: some View {
        let tint = TemplateLook.tint(.sport)
        toggle("With my training plan", $training, tint, "notebook-training")
        if training {
            if !CalendarWeek.shared.allowed { note(CalendarWeek.refused) }
            else if !CalendarWeek.shared.hasTraining { note("There is no calendar called \u{201C}Training\u{201D} yet. In AMS Triathlon Training open Settings, Calendar, and press \u{201C}Put them in\u{201D}.") }
            else {
                let weeks = (0..<9).compactMap { n in NotebookWeek(today: Today.local, ahead: n).map { (value: $0.dates.first ?? "", label: n == 0 ? "This week, \($0.range)" : n == 1 ? "Next week, \($0.range)" : "Week \($0.number), \($0.range)") } }
                let week = NotebookPlan.week(monday)?.dates.first ?? ""
                DropDown(title: "Training in", heading: .beside, options: weeks, selected: week, id: "notebook-training-week", tint: tint, search: false) { monday = $0 }
                if let got = plan.sessions[week], !got.contains(where: { !$0.isEmpty }) { note("No session is planned in that week: the page prints empty.") }
            }
        }
    }

    @ViewBuilder private var golfRows: some View {
        let tint = TemplateLook.tint(.sport), all = model.library.golfCourses()
        if !all.isEmpty {
            DropDown(title: "Course", heading: .beside, options: all.map { ($0.id, $0.name) }, selected: all.contains { $0.id == course } ? course : "", id: "notebook-course", tint: tint, blank: "None, to fill in") { course = $0 }
            if let c = all.first(where: { $0.id == course }), !c.pars.contains(where: { $0 > 0 }) { note("No par is typed for \(c.name) in AMS Golf Companion.") }
        }
        HStack(spacing: 8) {
            Button(reading ? "Reading the file\u{2026}" : known ? "Choose the file again" : all.isEmpty ? "Bring in my courses" : "Bring them in again") { if AMSPackingApp.testing { testFile() } else { choosing = true } }
                .buttonStyle(SmallOutlineButtonStyle(tint: tint)).focusEffectDisabled().disabled(reading).accessibilityIdentifier("notebook-courses")
                .fileImporter(isPresented: $choosing, allowedContentTypes: [.json]) { r in
                    switch r {
                    case .failure(let e): say("The file could not be opened: \(e.localizedDescription)")
                    case .success(let url): Task { await chose(url) }
                    }
                }
            if !brought.isEmpty { Text(brought).font(.system(.footnote, weight: .semibold)).foregroundStyle(EDCLook.go).accessibilityIdentifier("notebook-courses-said") }
        }
        .task { await look() }
        .onReceive(NotificationCenter.default.publisher(for: Self.front)) { _ in Task { await look() } }
        if !missed.isEmpty { note(missed) }
        else if known, all.isEmpty { note("No course is here yet. Those in AMS Golf Companion come in by themselves.") }
        else if all.isEmpty { note("Choose \u{201C}golf\u{201D} in the folder AMS Golf Companion in iCloud Drive, once on this \(SyncCard.device). Only the names of the courses and their pars are taken.") }
        else { note(known ? "New courses in AMS Golf Companion come in by themselves." : "Choose the file \u{201C}golf\u{201D} once on this \(SyncCard.device), and new courses come in by themselves.") }
    }

    #if os(macOS)
    private static let front = NSApplication.didBecomeActiveNotification
    #else
    private static let front = UIApplication.didBecomeActiveNotification
    #endif

    /// Looks into the remembered file: when the Golf card is on the page, and when the app comes back to the front.
    private func look() async {
        guard known, !looking, !reading else { return }
        looking = true; defer { looking = false }
        let round = chosen, data = await GolfFile.again()
        // He chose a file while this one was read: that one counts.
        guard round == chosen else { return }
        guard let data else { brought = ""; missed = "The file of AMS Golf Companion could not be read just now, so new courses did not come in. If this stays, choose it again."; return }
        guard let got = Library.golfCourses(in: data) else { brought = ""; missed = "The file you chose is no longer the one of AMS Golf Companion. Choose it again: its name is \u{201C}golf\u{201D}."; return }
        missed = ""
        let news = model.library.golfNews(got, seen: GolfFile.seen)
        guard !(news.new + news.changed).isEmpty else { GolfFile.seen = got.map(\.mark); return }
        guard model.change(undoable: false, { $0.keepGolfCourses(news.new + news.changed) }) else { missed = "New courses could not be kept. They are looked for again the next time."; return }
        GolfFile.seen = got.map(\.mark)
        let names = news.new.map(\.name).joined(separator: ", ")
        brought = names.isEmpty ? "Brought up to date." : "New: \(names)"
    }

    private func chose(_ url: URL) async {
        brought = ""; missed = ""; chosen += 1; reading = true
        let data = await GolfFile.read(url)
        reading = false
        guard let data else { say("The file could not be read. It may still be in iCloud; try again in a moment."); return }
        guard let got = Library.golfCourses(in: data) else { say("That is not the file of AMS Golf Companion. Its name is \u{201C}golf\u{201D}."); return }
        let kept = GolfFile.remember(url); known = GolfFile.known
        if !kept { missed = "This \(SyncCard.device) does not let the app remember the file. Choose it again when there is a new course." }
        guard !got.isEmpty else { say(kept ? "" : "There is no course in AMS Golf Companion yet."); return }
        let news = model.library.golfNews(got)
        if !(news.new + news.changed).isEmpty {
            guard model.change(named: "Bring in courses", { $0.keepGolfCourses(news.new + news.changed) }) else { say("The courses could not be kept. Try again."); return }
        }
        say(""); GolfFile.seen = got.map(\.mark)
        if !model.library.golfCourses().contains(where: { $0.id == course }) { course = got[0].id }
        brought = got.count == 1 ? "1 course is here." : "\(got.count) courses are here."
    }

    /// The screen tests have no file window: a file of their own goes the same way, and gets a second course once it is remembered.
    private func testFile() {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("golf.json")
        func course(_ id: String, _ name: String) -> String { "{\"id\":\"\(id)\",\"name\":\"\(name)\",\"holes\":[" + [4, 3, 5, 4, 4, 3, 5, 4, 4].enumerated().map { "{\"number\":\($0 + 1),\"par\":\($1)}" }.joined(separator: ",") + "]}" }
        func write(_ all: [String]) { try? Data("{\"courses\":[\(all.joined(separator: ","))]}".utf8).write(to: url, options: .atomic) }
        write([course("c1", "Links by the sea")])
        Task { await chose(url); write([course("c1", "Links by the sea"), course("c2", "Dunes")]) }
    }

    /// On only once the calendar may be read.
    private func toggle(_ words: String, _ on: Binding<Bool>, _ tint: Color, _ id: String) -> some View {
        Toggle(isOn: Binding(get: { on.wrappedValue }, set: { want in
            Task {
                let ok = want ? await CalendarWeek.shared.ask() : false
                on.wrappedValue = ok; say(want && !ok ? CalendarWeek.refused : "")
            }
        })) { Text(words).font(.system(.callout)).foregroundStyle(Theme.ink) }
            .tint(tint).accessibilityIdentifier(id)
    }

    private func note(_ s: String) -> some View {
        Text(s).font(.system(.footnote)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
    }
}
