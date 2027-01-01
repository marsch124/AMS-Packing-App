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

    var body: some View {
        if NotebookPlan.hasMonth(parts) { monthRows }
        if parts.values.contains(.trainingWeek) { trainingRows }
        if parts.values.contains(.golf) { golfRows }
    }

    @ViewBuilder private var monthRows: some View {
        let blue = TemplateLook.tint(.plan), now = NotebookPlan.month(month)
        DropDown(title: "Month for", heading: .beside, options: (0..<15).map { NotebookMonth.after(String(Today.local.prefix(7)), by: $0) }.map { ($0, NotebookMonth.title($0)) },
                 selected: now, id: "notebook-month-for", tint: blue, blank: "Any month, no dates") { month = $0 }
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
                DropDown(title: "Training in", heading: .beside, options: weeks, selected: week, id: "notebook-training-week", tint: tint) { monday = $0 }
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
            Button(all.isEmpty ? "Bring in my courses" : "Bring them in again") { if AMSPackingApp.testing { took(Data(Self.test.utf8)) } else { choosing = true } }
                .buttonStyle(SmallOutlineButtonStyle(tint: tint)).focusEffectDisabled().accessibilityIdentifier("notebook-courses")
                .fileImporter(isPresented: $choosing, allowedContentTypes: [.json]) { r in
                    switch r {
                    case .failure(let e): say("The file could not be opened: \(e.localizedDescription)")
                    case .success(let url):
                        let granted = url.startAccessingSecurityScopedResource()
                        defer { if granted { url.stopAccessingSecurityScopedResource() } }
                        if let data = try? Data(contentsOf: url) { took(data) } else { say("The file could not be read. It may still be in iCloud; try again in a moment.") }
                    }
                }
            if !brought.isEmpty { Text(brought).font(.system(.footnote, weight: .semibold)).foregroundStyle(EDCLook.go).accessibilityIdentifier("notebook-courses-said") }
        }
        if all.isEmpty { note("Choose \u{201C}golf\u{201D} in the folder AMS Golf Companion in iCloud Drive. Only the names of the courses and their pars are taken.") }
    }

    private static let test = #"{"courses":[{"id":"c1","name":"Links by the sea","holes":[{"number":1,"par":4},{"number":2,"par":3},{"number":3,"par":5},{"number":4,"par":4},{"number":5,"par":4},{"number":6,"par":3},{"number":7,"par":5},{"number":8,"par":4},{"number":9,"par":4}]}]}"#

    private func took(_ data: Data) {
        brought = ""
        guard let got = Library.golfCourses(in: data) else { say("That is not the file of AMS Golf Companion. Its name is \u{201C}golf\u{201D}."); return }
        guard !got.isEmpty else { say("There is no course in AMS Golf Companion yet."); return }
        guard model.change(named: "Bring in courses", { $0.keepGolfCourses(got) }) else { say("The courses could not be kept. Try again."); return }
        say("")
        if !model.library.golfCourses().contains(where: { $0.id == course }) { course = got[0].id }
        brought = got.count == 1 ? "1 course is here." : "\(got.count) courses are here."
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
