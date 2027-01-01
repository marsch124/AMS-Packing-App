import SwiftUI
import PackingLibrary
import PackingCore
import UniformTypeIdentifiers
import EventKit
#if os(iOS)
import VisionKit
import MessageUI
#else
import PDFKit
#endif

// The folded notebook (0.136, 0.139): a paper in 8 parts to print, and its pages scanned back in — each goes
// by itself where the pen circled, and is kept on the shelf.

struct NotebookScreen: View {
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    // His last choices, on this device: the page opens ready to print.
    @AppStorage("ams.notebook.fold") private var foldRaw = NotebookFold.booklet.rawValue
    @AppStorage("ams.notebook.size") private var sizeRaw = NotebookSize.a4.rawValue
    /// A5 and A6: several on one A4, to cut apart. Off: on paper of their own size.
    @AppStorage("ams.notebook.onA4") private var onA4 = true
    @AppStorage("ams.notebook.pattern") private var patternRaw = NotebookPattern.dots.rawValue
    /// The pouch whose things are printed on part 8 ("" = none).
    @AppStorage("ams.notebook.pouch") private var pouchId = ""
    /// The week on part 1, counted from this one ("" = none).
    @AppStorage("ams.notebook.week") private var weekAhead = ""
    /// What the eight parts are printed as (names with commas between; empty = free to write on).
    @AppStorage("ams.notebook.parts") private var partsKept = ""
    @State private var choosing: Part?
    /// Opened by the Sunday reminder: next week is put on once.
    var sunday = false
    @State private var sundayDone = false
    /// Opened by "Notebook templates" on Home or the Templates tab: the templates open at once.
    var templates = false
    /// … with the cursor in the search field.
    var search = false
    /// … and this typed in it already (Home's big search).
    var query = ""
    @State private var templatesDone = false
    /// His calendar on the week's page, and what it holds, by the week's first day.
    @AppStorage(CalendarWeek.onKey) private var withCalendar = false
    @AppStorage(CalendarWeek.offKey) private var calendarsOff = ""
    @State private var events: [String: [[String]]] = [:]
    /// Printing waits for the calendar.
    @State private var preparing = false
    @AppStorage("ams.notebook.language") private var language = "es"
    @AppStorage(CoverPage.titleKey) private var coverTitle = ""
    @State private var cover: CGImage?
    /// Goes up with a new photo: the pictures are drawn again.
    @State private var coverTurn = 0
    @State private var country = ""
    /// What is still open goes on the To do pages (0.144).
    @AppStorage("ams.notebook.openTasks") private var withTasks = true
    /// The habits' names as he wrote them here, a line each; "" = those of the last page scanned.
    @AppStorage(HabitNames.key) private var habitsKept = ""
    /// Another month than the one the date suggests.
    @State private var month = ""
    /// The Monday of the week he chose: once it is here, "Next week" is this week.
    @AppStorage("ams.notebook.weekMonday") private var weekMonday = ""
    // What the new ones take from elsewhere (0.148): NotebookPlan.
    @StateObject private var plan = NotebookPlan()
    @AppStorage(NotebookPlan.bigKey) private var big = false
    @AppStorage(NotebookPlan.monthKey) private var planMonth = ""
    @AppStorage(NotebookPlan.festiveKey) private var festive = false
    @AppStorage(NotebookPlan.trainingKey) private var training = false
    @AppStorage(NotebookPlan.mondayKey) private var trainingMonday = ""
    @AppStorage(NotebookPlan.courseKey) private var course = ""
    /// What the line beside "Put the old one back" says.
    @State private var beforeSays = ""
    /// As it was before a ready-made notebook was taken.
    @State private var before: Kept?
    @State private var taken = ""
    private struct Kept: Equatable { let parts: String, week: String, pouch: String, big: Bool }
    private var asItIs: Kept { Kept(parts: partsKept, week: weekAhead, pouch: pouchId, big: big) }
    @AppStorage("ams.notebook.keep") private var keep = true
    /// Where Mail's ready mail goes, on this device only.
    @AppStorage("ams.notebook.mail") private var mailTo = ""
    @State private var scanning = false
    @State private var reading = false
    /// "3 of 12" while more than one picture is read.
    @State private var step = ""
    /// Reading for so long that he may stop it; a picture still in iCloud can hang.
    @State private var slow = false
    @State private var turn = ReadingTurn()
    @State private var problem = ""
    @State private var said = ""
    @State private var scan: ScanResult?
    @State private var page: Page?
    /// Pages on the shelf, and the highest notebook number among them (nil = the shelf cannot be read).
    @State private var kept: Int? = 0
    @State private var highest = 0
    #if os(macOS)
    @State private var printed: PrintEnd?
    #endif

    struct Part: Identifiable { let id: Int; var asks = false, search = false, query = "" }
    enum Page: String, Identifiable { case shelf, folds, icons, sets, calendars, tasks, habits; var id: String { rawValue } }

    private var fold: NotebookFold { NotebookFold(rawValue: foldRaw) ?? .booklet }
    private var size: NotebookSize { NotebookSize(rawValue: sizeRaw) ?? .a4 }
    private var pattern: NotebookPattern { NotebookPattern(rawValue: patternRaw) ?? .dots }
    /// One of his own, or a packing template, that was removed since leaves its part free.
    private var parts: [Int: NotebookTemplate] { NotebookTemplate.parts(partsKept).filter { model.library.has($0.value) } }
    private var cutA4: Bool { size != .a4 && onA4 }

    var body: some View {
        let blue = AppSection.home.color
        let library = model.library
        let pouches = library.edcPouches(), icons = library.notebookIcons()
        let refs = next(library)
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                IconMark(path: EDCMark.book, size: 28).foregroundStyle(blue)
                Text("Notebook").font(.system(.title2, weight: .bold)).foregroundStyle(blue)
                Spacer()
                Button("Done") { dismiss() }
                    .buttonStyle(HeaderButtonStyle(tint: blue)).focusEffectDisabled()
                    .pageKey(.cancelAction).commandS(when: !reading) { dismiss() }
                    .disabled(reading)
                    .accessibilityIdentifier("notebook-done")
            }
            .padding(16)
            KeyboardAwayScroll {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        main("Print on \(cutA4 ? "A4" : size.title)", EDCMark.printer, blue, "notebook-print") { if !reading, !preparing { startPrint() } }
                        main(reading ? "Reading\(step)\u{2026}" : "Scan pages", EDCMark.scan, EDCLook.goFill, "notebook-scan") { if !reading { problem = ""; startScan() } }
                    }
                    if reading, slow {
                        Button("Stop reading") { turn.stop() }.buttonStyle(SmallOutlineButtonStyle(tint: EDCLook.go)).focusEffectDisabled()
                            .frame(maxWidth: .infinity, alignment: .trailing).accessibilityIdentifier("notebook-stop")
                    }
                    if !problem.isEmpty {
                        Text(problem).font(.system(.subheadline, weight: .semibold)).foregroundStyle(AppSection.actions.color)
                            .fixedSize(horizontal: false, vertical: true).accessibilityIdentifier("notebook-problem")
                    }
                    if !said.isEmpty {
                        Text(said).font(.system(.subheadline, weight: .semibold)).foregroundStyle(EDCLook.go)
                            .fixedSize(horizontal: false, vertical: true).accessibilityIdentifier("notebook-said")
                    }
                    let sheets = sheets(refs, library)
                    // First on the page since 0.147: he could not find them further down.
                    HStack {
                        heading("Notebook templates", blue).fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 8)
                        NotebookSearchButton(id: "notebook-search") { choosing = Part(id: firstFree, asks: true, search: true) }
                            .disabled(reading).opacity(reading ? 0.45 : 1)
                    }
                    .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                    // Side by side; the largest text sizes: one under the other.
                    ViewThatFits(in: .horizontal) { HStack(spacing: 8) { ways(blue) }; VStack(alignment: .leading, spacing: 8) { ways(blue) } }
                        .disabled(reading).opacity(reading ? 0.45 : 1).dynamicTypeSize(...DynamicTypeSize.accessibility1)
                    note("Or tap one of the 8 parts.")
                    if let before {
                        HStack {
                            Text(taken.isEmpty ? beforeSays : "\u{201C}\(taken)\u{201D} is on.").font(.system(.subheadline, weight: .semibold)).foregroundStyle(EDCLook.go).accessibilityIdentifier("notebook-taken")
                            Spacer(minLength: 8)
                            Button("Put the old one back") { partsKept = before.parts; weekAhead = before.week; pouchId = before.pouch; big = before.big; self.before = nil; said = "" }
                                .buttonStyle(SmallOutlineButtonStyle(tint: blue)).focusEffectDisabled().accessibilityIdentifier("notebook-put-back")
                        }
                    }
                    if let first = sheets.first { partTiles(first, icons).disabled(reading).opacity(reading ? 0.45 : 1) }
                    underTiles(sheets.first).disabled(reading).opacity(reading ? 0.45 : 1)
                    filled
                    NotebookPlanRows(plan: plan, parts: parts) { problem = $0 }
                    penParts(sheets.first)

                    HStack(spacing: 8) {
                        door("Shelf", kept == nil ? "Cannot be read" : kept == 1 ? "1 page" : "\(kept ?? 0) pages", ShelfLook.mark, ShelfLook.tint, "notebook-shelf") { page = .shelf }
                        door("How to fold", "In pictures", NotebookFolds.mark, AppSection.templates.color, "notebook-folds") { page = .folds }
                    }
                    .disabled(reading).opacity(reading ? 0.45 : 1)
                    HStack(spacing: 8) {
                        let open = library.openTasks().count
                        door("Still to do", open == 0 ? "Nothing open" : open == 1 ? "1 thing" : "\(open) things", PenLook.list, PenLook.task, "notebook-tasks") { page = .tasks }
                        door("Habits", library.habitPages().first.map { NotebookMonth.title($0.month) } ?? "No page yet", PenLook.chart, PenLook.habit, "notebook-habits") { page = .habits }
                    }
                    .disabled(reading).opacity(reading ? 0.45 : 1)

                    heading("The next one", blue)
                    SheetPreview(sheets: sheets, cutA4: cutA4, key: "\(refs) \(foldRaw) \(cutA4) \(icons) \(sheets.first?.list?.names ?? []) \(pouchId) \(sheets.first?.week?.days ?? []) \(partsKept) \(sheets.first.map(fillKey) ?? "")").equatable()
                    Text(refs.count == 1 ? "Notebook \(refs[0].number)" : "Notebooks \(refs[0].number) to \(refs[refs.count - 1].number), \(refs.count) on one A4")
                        .font(.system(.footnote)).foregroundStyle(Theme.muted).accessibilityIdentifier("notebook-number")
                    choice("Paper") {
                        Picker("Paper", selection: $sizeRaw) { ForEach(NotebookSize.allCases, id: \.rawValue) { Text($0.title).tag($0.rawValue) } }
                            .pickerStyle(.segmented).labelsHidden().accessibilityIdentifier("notebook-size")
                    }
                    if size != .a4 {
                        choice("Print on") {
                            Picker("Print on", selection: $onA4) {
                                Text("A4, cut in \(Notebook.onA4(size))").tag(true)
                                Text("\(size.title) paper").tag(false)
                            }
                            .pickerStyle(.segmented).labelsHidden().accessibilityIdentifier("notebook-on")
                        }
                        note(size == .a5 ? "One page is 5 \u{00D7} 7 cm." : "One page is 3.7 \u{00D7} 5 cm, very small: circle with a thin pen.")
                    }
                    choice("Fold") {
                        Picker("Fold", selection: $foldRaw) {
                            Text("Booklet, one cut").tag(NotebookFold.booklet.rawValue)
                            Text("Fold only").tag(NotebookFold.plain.rawValue)
                        }
                        .pickerStyle(.segmented).labelsHidden().accessibilityIdentifier("notebook-fold")
                    }
                    choice("To write on") {
                        HStack(spacing: 8) { ForEach(NotebookPattern.allCases, id: \.rawValue) { tile($0) } }
                    }
                    DropDown(title: "Part 1: week", heading: .beside, options: weeks, selected: weekAhead, id: "notebook-week", tint: blue, blank: "None") { said = ""; before = nil; weekAhead = $0; if !$0.isEmpty { put(nil, on: 1) } }
                    if !weekAhead.isEmpty { calendarRow }
                    DropDown(title: "Part 8: list of", heading: .beside, options: pouches.map { ($0.id, $0.name) },
                             selected: pouches.contains { $0.id == pouchId } ? pouchId : "", id: "notebook-pouch", tint: blue, blank: "None") { said = ""; before = nil; pouchId = $0; if !$0.isEmpty { put(nil, on: 8) } }
                    if let n = sheets.first?.list?.names.count, n > Notebook.listHolds(size, icons: icons.count) {
                        note("\(Notebook.listHolds(size, icons: icons.count) - 1) of its \(n) things fit; the page says how many more there are.")
                    }
                    ownIcons(icons).disabled(reading).opacity(reading ? 0.45 : 1)

                    #if os(iOS)
                    SundayNotebookPart().environmentObject(model)
                    #endif

                    heading("Send a page", EDCLook.go)
                    steps(["With a pen, circle one or more of the icons at the foot of the page. Keep the ring close to the icon.",
                           cutA4 ? "Cut the notebooks apart, then scan a page or a whole sheet." : "Scan the page, or the whole sheet.",
                           "It goes there by itself; Mail opens a ready mail you send. Your own icon keeps it on the shelf in its folder."], EDCLook.goFill)
                    Toggle(isOn: $keep) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Keep scanned pages on the shelf").font(.system(.callout)).foregroundStyle(Theme.ink)
                            Text("On this \(SyncCard.device) only.").font(.system(.footnote)).foregroundStyle(Theme.muted)
                        }
                    }
                    .tint(AppSection.events.color).accessibilityIdentifier("notebook-keep")
                    HStack(spacing: 8) {
                        Text("Mail goes to").font(.system(.callout)).foregroundStyle(Theme.ink)
                        TextField("your address", text: $mailTo).textFieldStyle(.plain).font(.system(.callout))
                            #if os(iOS)
                            .keyboardType(.emailAddress).textInputAutocapitalization(.never)
                            #endif
                            .autocorrectionDisabled()
                            .padding(.horizontal, 10).frame(minHeight: Metrics.compact)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Theme.card))
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.line, lineWidth: 1))
                            .accessibilityIdentifier("notebook-mail")
                    }
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .onAppear {
            count()
            if cover == nil { cover = CoverPage.photo() }
            country = EmergencyPlace.now
            if let ahead = Int(weekAhead), ahead > 0, let days = daysBetween(NotebookWeek(today: Today.local, ahead: 0)?.dates.first ?? "", weekMonday) {
                weekAhead = "\(min(ahead, max(0, days / 7)))"
            }
            if templates, !templatesDone {
                templatesDone = true
                // Once the page itself has come up: a sheet asked for earlier can be passed over.
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { if choosing == nil, page == nil, scan == nil, !scanning, !reading, !preparing { choosing = Part(id: firstFree, asks: true, search: search, query: query) } }
            }
            guard sunday, !sundayDone else { return }
            sundayDone = true
            take(SundayNotebook.set(model.library), week: sundayNotebookWeek(today: Today.local))
        }
        .onChange(of: weekAhead, initial: weekMonday.isEmpty) { _, w in weekMonday = Int(w).flatMap { NotebookWeek(today: Today.local, ahead: $0)?.dates.first } ?? "" }
        .onChange(of: reading || scan != nil) { _, r in SundayNotebook.shared.reading = r }      // until what was read is dealt with, too
        .onDisappear { SundayNotebook.shared.reading = false }
        .task(id: "\(weekAhead) \(withCalendar) \(calendarsOff)") { await readCalendar() }
        .task(id: "\(partsKept) \(planMonth) \(festive) \(training) \(trainingMonday)") { await readPlan() }
        .onReceive(NotificationCenter.default.publisher(for: .EKEventStoreChanged)) { _ in Task { await readCalendar(); await readPlan() } }
        // A scan is not lost by a swipe: the page stays until every picture is read.
        .interactiveDismissDisabled(reading)
        .task(id: reading) {
            slow = false
            guard reading, (try? await Task.sleep(for: .seconds(ScanSheet.long))) != nil else { return }
            slow = true
        }
        .sheet(item: $scan, onDismiss: count) { ScanSheet(result: $0, mailTo: mailTo).environmentObject(model) }
        .sheet(item: $page, onDismiss: count) { p in
            switch p {
            case .shelf: ShelfScreen().environmentObject(model)
            case .folds: FoldGuide(fold: fold, cut: cutA4 ? Notebook.onA4(size) : 1)
            case .icons: NotebookIconsScreen().environmentObject(model)
            case .sets: NotebookSetsScreen(now: NotebookSet(id: "", name: "", parts: parts, week: !weekAhead.isEmpty, pouch: pouchId, own: true)) { take($0, week: $0.comingWeek) }.environmentObject(model)
            case .calendars: CalendarChoice()
            case .tasks: PenTasksScreen().environmentObject(model)
            case .habits: HabitsScreen().environmentObject(model)
            }
        }
        .sheet(item: $choosing) { p in
            NotebookTemplatePicker(part: p.id, asksPart: p.asks, search: p.search, query: p.query, parts: parts, holds: holds, pattern: pattern, fold: fold, big: big, several: placing) { took($0, asked: p.asks) }
                .environmentObject(model)
        }
        #if os(iOS)
        .fullScreenCover(isPresented: $scanning) {
            DocumentCamera { source, wrong in
                scanning = false
                if let source { read(source) } else if wrong { problem = "The camera could not scan. Allow it in the iPhone\u{2019}s Settings \u{25B8} Packing, then try again." }
            }
            .ignoresSafeArea()
        }
        #else
        .fileImporter(isPresented: $scanning, allowedContentTypes: [.image], allowsMultipleSelection: true) { r in
            switch r {
            case .failure(let e): problem = "The pictures could not be opened: \(e.localizedDescription)"
            case .success(let urls):
                read(ScanSource(count: urls.count, name: { urls[$0].lastPathComponent }) { n in
                    let url = urls[n], granted = url.startAccessingSecurityScopedResource()
                    defer { if granted { url.stopAccessingSecurityScopedResource() } }
                    return (try? Data(contentsOf: url)).flatMap { JPEG.make(from: $0, maxSide: 4600) }.flatMap(cgImage)
                })
            }
        }
        .frame(minWidth: 560, minHeight: 680)
        #endif
        .holdsPageKeys().accessibilityElement(children: .contain)
        .accessibilityIdentifier("notebook-page")
    }

    // MARK: The next notebook

    /// The numbers the next print carries. The ids are for show: a print makes its own.
    private func next(_ library: Library) -> [NotebookRef] {
        library.nextNotebooks(cutA4 ? Notebook.onA4(size) : 1, seen: highest, today: Today.local, size: size, pattern: pattern)
            .enumerated().map { n, r in var r = r; r.id = "SHO\(n)"; return r }
    }

    private func sheets(_ refs: [NotebookRef], _ library: Library) -> [NotebookSheet] {
        let icons = library.notebookIcons().map { NotebookSheet.Icon(id: $0.id, name: $0.name, mark: SVGPath.path(EDCLook.icon($0.icon)).cgPath) }
        var list: (String, [String])?
        if let p = library.edcPouch(id: pouchId), library.edcPouches().contains(where: { $0.id == pouchId }) {
            list = (p.name, library.edcRows(id: pouchId, today: Today.local).map(\.item.name))
        }
        var week = Int(weekAhead).flatMap { NotebookWeek(today: Today.local, ahead: $0) }
        if withCalendar, let first = week?.dates.first { week?.events = events[first] ?? [] }
        var out = refs.map { NotebookSheet(fold: fold, ref: $0, icons: icons, list: list, week: week, parts: parts, fill: fill(library)) }
        for n in out.indices {
            // Only on the first of several on one A4: a thing to do is there once.
            if n == 0, withTasks { out[n].tasks = library.tasksToPrint(parts: out[n].parts, size: size, icons: out[n].icons.count, big: big).on.mapValues { $0.map(\.text) } }
            if out[n].parts.values.contains(.habits) { out[n].habits = HabitNames.now(habitsKept, library); out[n].month = habitMonth }
        }
        return out
    }

    private func fill(_ library: Library) -> NotebookFill {
        var out = NotebookFill(language: language, card: library.emergencyCard(country: country), coverTitle: coverTitle, coverPhoto: cover), x = NotebookExtras()
        x.big = big; x.own = library.owns(on: parts); x.packs = library.packs(on: parts)
        x.week = parts[1] == nil && !weekAhead.isEmpty; x.pouch = parts[8] == nil ? pouchId : ""
        plan.fill(&x, parts, library, month: planMonth, festive: festive, training: training, monday: trainingMonday, course: course)
        for (id, o) in x.own { out.photos[id] = OwnPhoto.image(o.photo, library) }
        out.extras = x
        return out
    }
    private var habitMonth: String { month.isEmpty ? NotebookMonth.forPrint(Today.local) : month }

    /// What the To do pages and the Habits page take from the pages scanned before (0.144).
    @ViewBuilder private func penParts(_ s: NotebookSheet?) -> some View {
        if let s, s.parts.values.contains(where: \.isToDo) {
            let open = model.library.openTasks().filter { !$0.text.isEmpty }.count, on = s.tasks.values.map(\.count).reduce(0, +)
            if open > 0 {
                Toggle(isOn: $withTasks) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Print what is still to do").font(.system(.callout)).foregroundStyle(Theme.ink)
                        Text(!withTasks ? "The To do pages are empty." : on < open ? "\(on) of \(open) fit; the rest waits in the app." : on == 1 ? "1 thing from your last pages." : "\(on) things from your last pages.")
                            .font(.system(.footnote)).foregroundStyle(Theme.muted)
                    }
                }
                .tint(PenLook.taskFill).accessibilityIdentifier("notebook-open")
            }
        }
        if let s, s.parts.values.contains(.habits) {
            DropDown(title: "Habits for", heading: .beside, options: (0..<3).map { NotebookMonth.after(String(Today.local.prefix(7)), by: $0) }.map { ($0, NotebookMonth.title($0)) },
                     selected: habitMonth, id: "notebook-month", tint: PenLook.habit) { month = $0 }
            ForEach(0..<Library.habitRows, id: \.self) { n in
                HStack(spacing: 8) {
                    Text("Habit \(n + 1)").font(.system(.callout)).foregroundStyle(Theme.ink).frame(width: 84, alignment: .leading)
                    TextField("write it here, or on paper", text: HabitNames.binding($habitsKept, n, model.library)).textFieldStyle(.plain).font(.system(.callout))
                        .padding(.horizontal, 10).frame(minHeight: Metrics.compact)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Theme.card))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.line, lineWidth: 1))
                        .accessibilityIdentifier("notebook-habit-\(n)")
                }
            }
        }
    }

    /// What a picture of a part depends on beside its template.
    private func fillKey(_ s: NotebookSheet) -> String {
        "\(language) \(coverTitle) \(coverTurn) \(cover == nil) \(s.week?.events ?? []) \(s.tasks) \(s.habits) \(s.month) \(s.fill.extras) \(s.fill.photos.keys.sorted()) \(s.parts.values.contains(.emergency) ? "\(String(describing: s.fill.card))" : "")"
    }

    /// All eight parts at once; what was there can be put back while the page is open.
    private func take(_ s: NotebookSet, week: Int) {
        if before == nil || taken.isEmpty { before = asItIs }
        taken = s.name; said = ""
        partsKept = NotebookTemplate.kept(s.parts); weekAhead = s.week ? "\(week)" : ""
        weekMonday = s.week ? NotebookWeek(today: Today.local, ahead: week)?.dates.first ?? "" : ""      // also when "1" stays "1": last Sunday's Monday must go
        pouchId = model.library.edcPouches().contains { $0.id == s.pouch } ? s.pouch : ""
    }

    /// The notebook he printed last, once more (13).
    private func again(_ s: NotebookSet) {
        take(s, week: s.comingWeek)
        big = model.library.printedNotebooks().max { ($0.ref.start, $0.ref.number, $0.id) < ($1.ref.start, $1.ref.number, $1.id) }?.extras.big ?? big
        if model.library.lastNotebookIsOld() { said = "It was printed with an older version, which did not keep its week and its list. Choose them again if it had them." }
    }

    /// Nothing on any part (15).
    private func emptyAll() {
        let old = asItIs
        partsKept = ""; weekAhead = ""; pouchId = ""
        before = old; taken = ""; beforeSays = "The 8 parts are empty."; said = ""; problem = ""
    }

    private func pages(_ id: String) -> Int { model.library.packPages(id, size, icons: model.library.notebookIcons().count, big: big) }
    private func placing(_ all: [NotebookTemplate]) -> Notebook.Placed { Notebook.several(all, parts: parts, fold: fold, free: { holds($0) == nil }, pages: pages) }

    /// A choice from the templates; what it took the place of can be put back with one press.
    private func took(_ choice: NotebookTemplatePicker.Choice, asked: Bool) {
        let old = asItIs, names: [String], placed: Notebook.Placed, held = (1...8).filter { holds($0) != nil }
        switch choice {
        case .one(let t, let n, let all):
            placed = Notebook.choose(t, on: n, all: all, parts: parts, fold: fold, free: { holds($0) == nil }, pages: pages)
            names = [t.map(model.library.templateChoiceName) ?? "Free to write on"]
        case .several(let all):
            placed = placing(all); names = all.filter { !placed.left.contains($0) }.map(model.library.templateChoiceName)
        }
        partsKept = NotebookTemplate.kept(placed.parts)
        // The last choice counts: one on part 1 takes the week's place, one on part 8 the list's.
        if placed.on.contains(1) || placed.anew { weekAhead = "" }
        if placed.on.contains(8) || placed.anew { pouchId = "" }
        taken = ""; problem = ""; beforeSays = "Something else was there."
        let replaced = placed.anew || placed.on.contains(where: held.contains)
        before = replaced && old != asItIs ? old : nil
        // The part he pressed is not always the one: a pair or a long list may need others.
        var moved = false
        if case .one(_, let n, false) = choice { moved = placed.on != [n] }
        let list = names.map { "\u{201C}\($0)\u{201D}" }.joined(separator: ", ")
        said = asked || moved || names.count != 1 ? "\(list) \(names.count == 1 ? "is" : "are") on \(NotebookTemplatePicker.names(placed.on)). Print it, or choose the next one." : ""
    }

    private func readPlan() async { _ = await plan.read(parts, month: planMonth, festive: festive, training: training, monday: trainingMonday) }

    /// Right under the eight parts: bigger words, and all of them empty.
    @ViewBuilder private func underTiles(_ s: NotebookSheet?) -> some View {
        let used = (1...8).contains { holds($0) != nil }
        HStack(spacing: 10) {
            Toggle(isOn: $big) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Bigger writing").font(.system(.callout)).foregroundStyle(Theme.ink)
                    Text("Larger words and wider rows on the templates.").font(.system(.footnote)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
                }
            }
            .tint(AppSection.home.color).accessibilityIdentifier("notebook-big")
        }
        if used {
            Button("Empty all 8 parts", action: emptyAll).buttonStyle(SmallOutlineButtonStyle(tint: AppSection.home.color)).focusEffectDisabled().accessibilityIdentifier("notebook-empty")
        }
        let apart = Notebook.apart(parts, fold)
        if !apart.isEmpty {
            Text("Parts \(apart.map(String.init).joined(separator: " and ")) do not lie side by side with this fold: choose the one over two parts again, or the other fold.")
                .font(.system(.subheadline, weight: .semibold)).foregroundStyle(EDCLook.care).fixedSize(horizontal: false, vertical: true).accessibilityIdentifier("notebook-apart")
        }
        ForEach((s?.fill.extras.packs ?? [:]).sorted { $0.key < $1.key }, id: \.key) { id, p in
            let holds = Notebook.packHolds(size, icons: s?.icons.count ?? 0, big: big) * p.pages
            let needs = pages(id)
            if p.pages > needs { note("\u{201C}\(p.title)\u{201D} needs only \(needs == 1 ? "1 part" : "\(needs) parts") now; the rest of its parts print empty.") }
            if p.names.count > holds { note("\(holds - 1) of the \(p.names.count) things of \u{201C}\(p.title)\u{201D} fit; the page says how many more there are. Choose it again to give it more parts.") }
        }
    }

    private func readCalendar() async {
        guard withCalendar, let week = Int(weekAhead).flatMap({ NotebookWeek(today: Today.local, ahead: $0) }), let first = week.dates.first else { return }
        if let got = await CalendarWeek.shared.events(week.dates) { events[first] = got } else { events[first] = nil }
    }

    /// What the words, the emergency page and the front page still ask for, when they are on a part.
    @ViewBuilder private var filled: some View {
        let on = Set(parts.values), gold = TemplateLook.tint(.filled)
        if on.contains(.words) {
            DropDown(title: "Ten words in", heading: .beside, options: LearnWords.languages.map { ($0.code, $0.name) }, selected: language, id: "notebook-language", tint: gold) { language = $0 }
            note("Fold the outer half of that page back: the English is behind it. The next notebook has the next ten.")
        }
        if on.contains(.emergency) {
            DropDown(title: "Emergency in", heading: .beside, options: EmergencyAbroad.choices.map { ($0.code, $0.name) }, selected: country, id: "notebook-country", tint: gold, blank: country.isEmpty ? "Choose the country" : nil) { country = $0; EmergencyPlace.keep($0) }
            if model.library.emergency().isEmpty { note("Your emergency page is empty: only the number and the call for help are printed. Fill it in on Home, EDC, Emergency.") }
        }
        if on.contains(.cover) {
            HStack(spacing: 8) {
                Text("Front page").font(.system(.callout)).foregroundStyle(Theme.ink)
                TextField("its title", text: $coverTitle).textFieldStyle(.plain).font(.system(.callout))
                    .padding(.horizontal, 10).frame(minHeight: Metrics.compact)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Theme.card))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.line, lineWidth: 1))
                    .accessibilityIdentifier("notebook-cover-title")
            }
            PhotoTakers(id: "notebook-cover-photo", testTitle: "Photo for the front page", tint: gold) { jpeg in
                guard let jpeg else { problem = "That is no picture the app can read."; return }
                if CoverPage.keep(jpeg) { problem = ""; cover = CoverPage.photo(); coverTurn += 1 } else { problem = "The photo could not be kept. Try again." }
            }
            if cover != nil {
                Button("Remove the photo") { CoverPage.remove(); cover = nil; coverTurn += 1 }
                    .buttonStyle(SmallOutlineButtonStyle(tint: AppSection.actions.color)).focusEffectDisabled().accessibilityIdentifier("notebook-cover-remove")
            }
        }
    }

    @ViewBuilder private var calendarRow: some View {
        HStack(spacing: 8) {
            Toggle(isOn: Binding(get: { withCalendar }, set: { want in
                Task {
                    let ok = want ? await CalendarWeek.shared.ask() : false
                    withCalendar = ok; problem = want && !ok ? CalendarWeek.refused : ""
                }
            })) { Text("With my calendar").font(.system(.callout)).foregroundStyle(Theme.ink) }
                .tint(AppSection.events.color).accessibilityIdentifier("notebook-calendar")
            if withCalendar {
                Button("Which") { page = .calendars }
                    .buttonStyle(SmallOutlineButtonStyle(tint: AppSection.home.color)).focusEffectDisabled()
                    .accessibilityLabel("Which calendars").accessibilityIdentifier("notebook-calendars")
            }
        }
        if withCalendar, !CalendarWeek.shared.allowed { note(CalendarWeek.refused) }
    }

    /// A pouch removed since then prints no list, so part 8 is free again.
/// What a part holds now, in words; nil = free to write on.
    private func holds(_ n: Int) -> String? {
        if let t = parts[n] { return "\u{201C}\(model.library.templateName(t))\u{201D}" }
        if n == 1, !weekAhead.isEmpty { return "the week" }
        if n == 8, let p = model.library.edcPouches().first(where: { $0.id == pouchId }) { return "the list of \(p.name)" }
        return nil
    }
    /// The first free part; all taken: the first.
    private var firstFree: Int { (1...8).first { holds($0) == nil } ?? 1 }

    private func put(_ t: NotebookTemplate?, on n: Int) { var p = parts; p[n] = t; partsKept = NotebookTemplate.kept(p) }

    /// The eight parts, upright and in order, as they print; a tap chooses what a part is.
    private func partTiles(_ s: NotebookSheet, _ icons: [NotebookIcon]) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
            ForEach(1...8, id: \.self) { n in
                let t = s.parts[n], name = t.map(model.library.templateName) ?? (n == 1 ? s.week.map { "Week \($0.number)" } : n == 8 ? s.list?.title : nil)
                let tint = t.map { TemplateLook.tint($0.group) } ?? (name == nil ? Theme.muted : AppSection.home.color)
                Button { choosing = Part(id: n) } label: {
                    VStack(spacing: 3) {
                        PartPicture(page: n, sheet: s, key: "\(partsKept) \(patternRaw) \(sizeRaw) \(s.ref?.number ?? 0) \(icons) \(s.week?.days ?? []) \(s.list?.title ?? "") \(s.list?.names ?? []) \(fillKey(s))").equatable()
                            .overlay(Rectangle().stroke(name == nil ? Theme.faint : tint, lineWidth: name == nil ? 1 : 2))
                        Text("\(n)  \(name ?? "Free")").font(.system(.footnote, weight: name == nil ? .regular : .semibold)).foregroundStyle(tint)
                            .lineLimit(2, reservesSpace: true).multilineTextAlignment(.center).minimumScaleFactor(0.85)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain).focusEffectDisabled()
                .accessibilityLabel("Part \(n): \(name ?? "free to write on"). Change").accessibilityIdentifier("notebook-part-\(n)")
            }
        }
        .frame(maxWidth: 520)
    }

    private var weeks: [(value: String, label: String)] {
        (0..<9).compactMap { n in
            NotebookWeek(today: Today.local, ahead: n).map { ("\(n)", n == 0 ? "This week, \($0.range)" : n == 1 ? "Next week, \($0.range)" : "Week \($0.number), \($0.range)") }
        }
    }

    private func count() {
        do {
            let pages = try ShelfKeeper.shelf.pages()
            kept = pages.count; highest = pages.compactMap(\.ref?.number).max() ?? 0
        } catch { kept = nil }
    }

    // MARK: Parts of the page

    private func choice<V: View>(_ title: String, @ViewBuilder _ what: () -> V) -> some View {
        HStack(spacing: 10) {
            Text(title).font(.system(.callout)).foregroundStyle(Theme.ink).frame(width: 84, alignment: .leading)
            what()
        }
    }

    @ViewBuilder private func ways(_ blue: Color) -> some View {
        Button("All templates") { choosing = Part(id: firstFree, asks: true) }
            .buttonStyle(HeaderButtonStyle(tint: blue)).focusEffectDisabled().accessibilityIdentifier("notebook-templates")
        Button("Ready-made") { page = .sets }
            .buttonStyle(HeaderButtonStyle(tint: blue, filled: false)).focusEffectDisabled().accessibilityIdentifier("notebook-sets")
        if let last = model.library.lastNotebook() {
            Button("As last time") { again(last) }
                .buttonStyle(HeaderButtonStyle(tint: blue, filled: false)).focusEffectDisabled().accessibilityLabel("The same as last time").accessibilityIdentifier("notebook-last")
        }
    }

    private func note(_ s: String) -> some View {
        Text(s).font(.system(.footnote)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
    }

    private func tile(_ p: NotebookPattern) -> some View {
        let on = p == pattern, blue = AppSection.home.color
        return Button { patternRaw = p.rawValue } label: {
            VStack(spacing: 3) {
                PatternPicture(pattern: p).frame(height: 34).clipShape(RoundedRectangle(cornerRadius: 5))
                    .overlay(RoundedRectangle(cornerRadius: 5).stroke(on ? blue : Theme.faint, lineWidth: on ? 2.5 : 1))
                Text(p.title).font(.system(.footnote, weight: on ? .semibold : .regular)).foregroundStyle(on ? blue : Theme.ink)
            }
            .frame(maxWidth: .infinity).contentShape(Rectangle())
        }
        .buttonStyle(.plain).focusEffectDisabled()
        .accessibilityLabel(p.title).accessibilityAddTraits(on ? .isSelected : []).accessibilityIdentifier("notebook-pattern-\(p.rawValue)")
    }

    private func ownIcons(_ icons: [NotebookIcon]) -> some View {
        HStack(spacing: 10) {
            Text("Your own icons").font(.system(.callout)).foregroundStyle(Theme.ink)
            if icons.isEmpty { Text("None").font(.system(.callout)).foregroundStyle(Theme.muted) }
            ForEach(icons) { i in
                HStack(spacing: 4) {
                    IconMark(path: EDCLook.icon(i.icon), size: 20)
                    Text(i.name).font(.system(.footnote)).lineLimit(1)
                }
                .foregroundStyle(ShelfLook.tint)
            }
            Spacer(minLength: 0)
            Button("Edit") { page = .icons }
                .buttonStyle(SmallOutlineButtonStyle(tint: AppSection.home.color)).focusEffectDisabled()
                .accessibilityLabel("Edit your own icons").accessibilityIdentifier("notebook-icons")
        }
    }

    private func door(_ title: String, _ sub: String, _ mark: String, _ tint: Color, _ id: String, _ open: @escaping () -> Void) -> some View {
        Button(action: open) {
            HStack(spacing: 8) {
                IconMark(path: mark, size: 26).foregroundStyle(tint)
                VStack(alignment: .leading, spacing: 0) {
                    Text(title).font(.system(.callout, weight: .semibold)).foregroundStyle(tint)
                    Text(sub).font(.system(.footnote)).foregroundStyle(Theme.muted)
                }
                .lineLimit(1).minimumScaleFactor(0.8)
                Spacer(minLength: 0)
                IconMark(path: EDCMark.chevron, size: 16).foregroundStyle(Theme.faint)
            }
            .padding(.horizontal, 10).padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain).focusEffectDisabled().accessibilityElement(children: .combine).accessibilityIdentifier(id)
    }

    private func main(_ words: String, _ mark: String, _ tint: Color, _ id: String, _ press: @escaping () -> Void) -> some View {
        Button(action: press) {
            HStack(spacing: 8) {
                IconMark(path: mark, size: 22)
                Text(words).font(.system(.body, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.8)
            }
            .foregroundStyle(.white).frame(maxWidth: .infinity, minHeight: Metrics.tap)
            .background(RoundedRectangle(cornerRadius: 12).fill(tint)).contentShape(Rectangle())
        }
        .buttonStyle(.plain).focusEffectDisabled().accessibilityIdentifier(id)
    }

    private func heading(_ s: String, _ tint: Color) -> some View { Text(s).font(.system(.headline)).foregroundStyle(tint) }

    private func steps(_ list: [String], _ tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(Array(list.enumerated()), id: \.offset) { n, s in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("\(n + 1)").font(.system(.footnote, weight: .bold)).foregroundStyle(.white)
                        .frame(width: 20, height: 20).background(Circle().fill(tint))
                    Text(s).font(.system(.callout)).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    // MARK: Print

    /// The calendar is read again first: what prints is what it holds now.
    private func startPrint() {
        problem = ""; said = ""
        if parts.values.contains(.emergency), country.isEmpty { problem = "Not printed. Choose the country of the emergency page first."; return }
        if let o = model.library.owns(on: parts).values.first(where: { !$0.photo.isEmpty && OwnPhoto.image($0.photo, model.library) == nil }) {
            problem = "Not printed. The photo of \u{201C}\(o.name)\u{201D} is not on this \(SyncCard.device) yet. It comes with iCloud; or choose its photo again."; return
        }
        let week = withCalendar ? Int(weekAhead).flatMap({ NotebookWeek(today: Today.local, ahead: $0) }) : nil
        preparing = true
        Task {
            let wrong = await plan.read(parts, month: planMonth, festive: festive, training: training, monday: trainingMonday)
            guard wrong.isEmpty else { preparing = false; problem = "Not printed. \(wrong)"; return }
            guard let week, let first = week.dates.first else { preparing = false; print(); return }
            events[first] = await CalendarWeek.shared.events(week.dates)
            preparing = false
            if events[first] == nil { problem = "Not printed. \(CalendarWeek.refused) Or switch \u{201C}With my calendar\u{201D} off." } else { print() }
        }
    }

    private func print() {
        let library = model.library
        let refs = library.nextNotebooks(cutA4 ? Notebook.onA4(size) : 1, seen: highest, today: Today.local, size: size, pattern: pattern)
        let sheets = sheets(refs, library), parts = sheets.first?.parts ?? [:], events = sheets.first.map(Notebook.printedEvents) ?? [], language = language, pen = penPrinted(sheets.first, library), extras = sheets.first?.fill.extras ?? NotebookExtras()          // as they are now, whatever he taps while it prints
        let pdf = Notebook.pdf(sheets, cutA4: cutA4)
        guard !pdf.isEmpty else { problem = "The page could not be made."; return }
        let paper = Notebook.paper(size, cutA4: cutA4).size
        // A screen test never opens a printer's window.
        if AMSPackingApp.testing { keepPrint(refs, parts, language, events, pen, extras); return }
        #if os(iOS)
        let c = UIPrintInteractionController.shared
        let info = UIPrintInfo(dictionary: nil)
        info.jobName = "Notebook"; info.orientation = paper.width > paper.height ? .landscape : .portrait; info.outputType = parts.values.contains(.cover) && cover != nil ? .general : .grayscale; info.duplex = .none
        c.printInfo = info
        // Each notebook has its own number: a second copy would be a second notebook with the same one.
        c.showsNumberOfCopies = false
        c.printingItem = pdf
        PaperChooser.shared.want = CGSize(width: min(paper.width, paper.height), height: max(paper.width, paper.height))
        c.delegate = PaperChooser.shared
        let up = c.present(animated: true) { c, done, wrong in
            c.showsNumberOfCopies = true
            if done { keepPrint(refs, parts, language, events, pen, extras) } else if let wrong { problem = "Not printed: \(wrong.localizedDescription)" }
        }
        if !up { problem = "This iPhone cannot print now." }
        #else
        let info = NSPrintInfo.shared.copy() as? NSPrintInfo ?? NSPrintInfo()
        info.paperSize = paper; info.orientation = paper.width > paper.height ? .landscape : .portrait
        info.topMargin = 0; info.bottomMargin = 0; info.leftMargin = 0; info.rightMargin = 0
        // The print window first, by itself, then the print: in between the copies are set to one again, for
        // each notebook has its own number and a preset can bring its own count. The page above shows the paper.
        let panel = NSPrintPanel(), window = NSApp.keyWindow
        panel.options = []
        func go() {
            let settings = OpaquePointer(info.pmPrintSettings())
            PMSetCopies(settings, 1, false)
            info.updateFromPMPrintSettings()
            info.dictionary()[NSPrintInfo.AttributeKey.copies] = 1
            // Another printer or a preset brings its own paper; the notebook has only this one.
            info.paperSize = paper; info.orientation = paper.width > paper.height ? .landscape : .portrait
            info.topMargin = 0; info.bottomMargin = 0; info.leftMargin = 0; info.rightMargin = 0
            // Its own size: scaled to fit, the parts would no longer meet the folds.
            guard let op = PDFDocument(data: pdf)?.printOperation(for: info, scalingMode: .pageScaleNone, autoRotate: true) else { problem = "Could not print."; return }
            op.jobTitle = "Notebook"; op.showsPrintPanel = false
            if let window {
                let end = PrintEnd { done in
                    if done { keepPrint(refs, parts, language, events, pen, extras) } else { problem = "Not printed." }
                    printed = nil
                }
                printed = end                                       // held until the print says how it went
                op.runModal(for: window, delegate: end, didRun: #selector(PrintEnd.ran(_:success:info:)), contextInfo: nil)
            } else if op.run() { keepPrint(refs, parts, language, events, pen, extras) } else { problem = "Not printed." }
        }
        if let window {
            // The next turn: the print window has gone by then, and another can come up.
            panel.beginSheet(using: info, on: window) { r in if r == .printed { DispatchQueue.main.async { go() } } }
        } else if panel.runModal(with: info) == NSApplication.ModalResponse.OK.rawValue { go() }
        #endif
    }

    /// Printed: only now are the numbers taken, so a print he cancels leaves no gap.
    private struct PenPrinted { var tasks: [Int: [PrintedTask]] = [:], habits: [String] = [], month: String? }
    private func penPrinted(_ s: NotebookSheet?, _ library: Library) -> PenPrinted {
        guard let s else { return PenPrinted() }
        return PenPrinted(tasks: withTasks ? library.tasksToPrint(parts: s.parts, size: size, icons: s.icons.count, big: big).on : [:], habits: s.habits, month: s.month.isEmpty ? nil : s.month)
    }

    private func keepPrint(_ refs: [NotebookRef], _ parts: [Int: NotebookTemplate], _ language: String, _ events: [[String]], _ pen: PenPrinted, _ extras: NotebookExtras) {
        let ok = model.change(undoable: false) { $0.keepPrinted(refs, device: SyncCard.device, parts: parts, language: language, events: events, tasks: pen.tasks, habits: pen.habits, month: pen.month, extras: extras) }
        if ok { said = refs.count == 1 ? "Notebook \(refs[0].number) printed." : "Notebooks \(refs[0].number) to \(refs[refs.count - 1].number) printed." }
        else { problem = "Printed, but its number could not be kept: the next one will carry it too. Their pages stay apart all the same." }
    }

    // MARK: Scan

    private func startScan() {
        if PhotoTakers.drawn {
            // As he would: a sheet with his own icons once he has some, else one from before 0.139.
            let library = model.library
            let book = library.printedNotebooks().last
            var sheet = library.notebookIcons().isEmpty && book?.parts.isEmpty != false ? nil : book.flatMap { sheets([$0.ref], library).first }
            if let book { sheet?.tasks = book.tasks.mapValues { $0.map(\.text) }; sheet?.habits = book.habits; sheet?.month = book.month ?? "" }
            // A day that is always still to come.
            let p = addDays(Today.local, 20).split(separator: "-").compactMap { Int($0) }, date = "Dentist \(p[2]) \(NotebookMonth.short("\(p[0])-\(p[1])")) 10:30", s = sheet
            read(ScanSource(count: 1) { _ in s.map { Notebook.sampleScan($0, also: date) } ?? Notebook.sampleScan() }); return
        }
        #if os(iOS)
        guard VNDocumentCameraViewController.isSupported else { problem = "This device has no scanner."; return }
        #endif
        scanning = true
    }

    /// Picture by picture: each one's pages are on the shelf before the next is looked at, and only small
    /// pictures stay in memory, so a scan may be as long as he likes.
    private func read(_ source: ScanSource) {
        guard source.count > 0, !reading else { return }
        reading = true; problem = ""; said = ""
        let keep = keep, at = Date(), turn = ReadingTurn()
        self.turn = turn
        KeepAwake.on(true)
        Task {
            var pages: [ScanPage] = [], report = ScanReport(), wrong: String?
            for n in 0..<source.count {
                step = source.count == 1 ? "" : " \(n + 1) of \(source.count)"
                guard case .read(let got) = await turn.wait({ ScanPage.read(source, n, keep: keep) }) else { report.notRead(source.count - n); break }
                guard let got else { report.couldNotOpen(source.name(n)); continue }
                report.add(got.map { ($0.page.ref, $0.page.page) }, room: source.cut ? got.first?.room ?? 0 : 0)
                for g in got {
                    var p = g.page
                    if keep || !p.own.isEmpty {
                        do {
                            guard let jpeg = g.shelf else { throw CocoaError(.fileWriteUnknown) }
                            let names = p.own.map { ($0, model.library.notebookIcon(id: $0)?.name ?? "Your own icon") }
                            p.shelved = try ShelfKeeper.shelf.add(jpeg: jpeg, page: p.page, ref: p.ref, folders: Dictionary(names, uniquingKeysWith: { a, _ in a }), at: at)
                        } catch { p.unkept = true; wrong = error.localizedDescription }
                    }
                    pages.append(p)
                }
            }
            ShelfReader.shared.readNew(model.library)
            // The camera has closed before the result opens: a page opened meanwhile would be dropped.
            try? await Task.sleep(for: .milliseconds(600))
            reading = false; step = ""; count()
            KeepAwake.on(false)
            if pages.isEmpty {
                let none = "No notebook page found. The small square at the foot must be in the picture, flat and sharp." + (cutA4 ? " Cut the notebooks apart first." : "")
                problem = (report.unopenedWords + (report.pictures > 0 ? [none] : [])).joined(separator: " ")
            } else { scan = ScanResult(pages: pages, at: at, missed: report.words, wrong: wrong) }
        }
    }
}

/// One picture at a time, and a way out when it hangs: what comes after a stop is let go.
@MainActor
final class ReadingTurn {
    typealias Pages = [(page: ScanPage, shelf: Data?, room: Double)]?
    enum End { case read(Pages), stopped }
    private var waiting: CheckedContinuation<End, Never>?
    private var stopped = false
    private var work: Task<Pages, Never>?

    func wait(_ work: @escaping @Sendable () -> Pages) async -> End {
        if stopped { return .stopped }
        return await withCheckedContinuation { c in
            waiting = c
            let run = Task.detached(priority: .userInitiated) { work() }
            self.work = run
            Task { let got = await run.value; finish(.read(got)) }
        }
    }
    func stop() { stopped = true; work?.cancel(); finish(.stopped) }
    private func finish(_ end: End) { let c = waiting; waiting = nil; c?.resume(returning: end) }
}

/// The iPhone does not lock itself while a scan is read and sent: the pictures not read yet are only in memory.
@MainActor
enum KeepAwake {
    static func on(_ on: Bool) {
        #if os(iOS)
        UIApplication.shared.isIdleTimerDisabled = on
        #endif
    }
}

/// The pictures of a scan, each opened only when it is its turn.
struct ScanSource: @unchecked Sendable {
    let count: Int
    /// Cut to the paper's edges, as Apple's scanner does: only then its size says how much of a sheet it shows.
    var cut = false
    var name: (Int) -> String = { _ in "" }
    let picture: (Int) -> CGImage?
}

/// A page read, small enough to hold many: a little picture to show and the whole one packed.
struct ScanPage: Sendable {
    let page: Int
    let circled: [NotebookDoor]
    let ref: NotebookRef?
    let own: [String]
    let small: CGImage?
    let jpeg: Data?
    /// The page on the shelf; `unkept`: it could not be written.
    var shelved: ShelfPage?
    var unkept = false

    /// nil: the picture could not be opened. `shelf`: as the shelf keeps it.
    static func read(_ source: ScanSource, _ n: Int, keep: Bool) -> [(page: ScanPage, shelf: Data?, room: Double)]? {
        autoreleasepool {
            source.picture(n).map { picture in
                Notebook.read(picture).map { r in
                    (ScanPage(page: r.page, circled: r.circled, ref: r.ref, own: r.own, small: ShelfKeeper.small(r.image, 420), jpeg: JPEG.encode(r.image)),
                     keep || !r.own.isEmpty ? ShelfKeeper.jpeg(r.image) : nil, r.room)
                }
            }
        }
    }
}

/// The paper as it prints: white by night too. Drawn again only when `key` changes, not at each letter
/// typed under it.
private struct SheetPreview: View, Equatable {
    let sheets: [NotebookSheet]
    let cutA4: Bool
    let key: String
    static func == (a: Self, b: Self) -> Bool { a.key == b.key }
    var body: some View {
        let paper = Notebook.paper(sheets.first?.ref?.size ?? .a4, cutA4: cutA4).size
        Canvas { ctx, size in
            let k = size.width / paper.width
            ctx.withCGContext { cg in
                cg.translateBy(x: 0, y: size.height); cg.scaleBy(x: k, y: -k)
                Notebook.draw(sheets, cutA4: cutA4, in: cg)
            }
        }
        .aspectRatio(paper.width / paper.height, contentMode: .fit)
        .background(Color.white)
        .overlay(Rectangle().stroke(Theme.faint, lineWidth: 1))
        .frame(maxHeight: 420).frame(maxWidth: .infinity)
        .accessibilityElement()
        .accessibilityLabel(sheets.count > 1 ? "The paper: \(sheets.count) notebooks to cut apart" : sheets.first?.fold == .booklet ? "The sheet: 8 pages, one cut in the middle" : "The sheet: 8 parts")
        .accessibilityIdentifier("notebook-sheet")
    }
}

/// Dots, lines or squares as they look on paper.
private struct PatternPicture: View {
    let pattern: NotebookPattern
    var body: some View {
        Canvas { ctx, size in
            let step: CGFloat = 8, grey = GraphicsContext.Shading.color(Color(hex: 0x8a959a))
            for y in stride(from: step / 2, to: size.height, by: step) {
                if pattern == .dots {
                    for x in stride(from: step / 2, to: size.width, by: step) { ctx.fill(Path(ellipseIn: CGRect(x: x - 0.8, y: y - 0.8, width: 1.6, height: 1.6)), with: grey) }
                } else { ctx.stroke(Path { $0.move(to: CGPoint(x: 0, y: y)); $0.addLine(to: CGPoint(x: size.width, y: y)) }, with: grey, lineWidth: 0.7) }
            }
            if pattern == .squares {
                for x in stride(from: step / 2, to: size.width, by: step) { ctx.stroke(Path { $0.move(to: CGPoint(x: x, y: 0)); $0.addLine(to: CGPoint(x: x, y: size.height)) }, with: grey, lineWidth: 0.7) }
            }
        }
        .background(Color.white)
    }
}

#if os(iOS)
/// The printer's paper nearest to the notebook's own.
private final class PaperChooser: NSObject, UIPrintInteractionControllerDelegate {
    static let shared = PaperChooser()
    var want = CGSize(width: 595.28, height: 841.89)
    func printInteractionController(_ c: UIPrintInteractionController, choosePaper list: [UIPrintPaper]) -> UIPrintPaper {
        UIPrintPaper.bestPaper(forPageSize: want, withPapersFrom: list)
    }
}
#else
/// How the print window ended.
final class PrintEnd: NSObject {
    let done: (Bool) -> Void
    init(_ done: @escaping (Bool) -> Void) { self.done = done }
    @objc func ran(_ op: NSPrintOperation, success: Bool, info: UnsafeMutableRawPointer?) { done(success) }
}
#endif

struct ScanResult: Identifiable {
    let id = UUID()
    let pages: [ScanPage]
    let at: Date
    /// What the scan did not give, in words.
    var missed: [String] = []
    /// Why a page could not be kept.
    var wrong: String?
}

/// What was read, each page sent where it was circled. A page with nothing circled waits for a tap.
struct ScanSheet: View {
    let result: ScanResult
    let mailTo: String
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    @State private var state: [String: PageSender.Outcome] = [:]
    /// The page on the shelf, by its place in the scan; `unkept`: it could not be written.
    @State private var shelved: [Int: ShelfPage] = [:]
    @State private var unkept = Set<Int>()
    @State private var putting = Set<Int>()
    @State private var begun = false
    /// The circled ones are on their way; `slow`: for so long that he may close the page all the same.
    @State private var sending = true
    @State private var slow = false
    /// Every door but Mail is through.
    @State private var sent = false
    @State private var mail: MailOut?
    @State private var problem = ""
    /// What the pen says, page by page (0.144).
    @State private var pens: [Int: PenFound] = [:]
    @State private var checking: PenCheck?

    init(result: ScanResult, mailTo: String) {
        self.result = result; self.mailTo = mailTo
        var on: [Int: ShelfPage] = [:], off = Set<Int>()
        for (n, p) in result.pages.enumerated() { on[n] = p.shelved; if p.unkept { off.insert(n) } }
        _shelved = State(initialValue: on); _unkept = State(initialValue: off)
        _problem = State(initialValue: off.isEmpty ? "" : Self.notKept(off.count, result.wrong ?? ""))
    }

    private static func notKept(_ n: Int, _ why: String) -> String { "\(n == 1 ? "A page" : "\(n) pages") could not be kept on the shelf: \(why)" }
    /// The pages whose boxes are being read: closed now, their ticks would be lost.
    @State private var penning = Set<Int>()
    private var moving: Bool { sending || !putting.isEmpty || state.values.contains(.sending) }
    private var busy: Bool { moving || !penning.isEmpty }

    var body: some View {
        let green = EDCLook.go
        VStack(spacing: 0) {
            HStack {
                Text(result.pages.count == 1 ? "1 page" : "\(result.pages.count) pages").font(.system(.title3, weight: .bold)).foregroundStyle(green)
                    .accessibilityIdentifier("scan-count")
                Spacer()
                Button("Done") { dismiss() }
                    .buttonStyle(HeaderButtonStyle(tint: EDCLook.goFill)).focusEffectDisabled()
                    .keyboardShortcut(.cancelAction).commandS(when: !busy) { dismiss() }
                    .disabled(busy)
                    .accessibilityIdentifier("scan-done")
            }
            .padding(16)
            if busy {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) { ProgressView().controlSize(.small); Text(moving ? "Keeping and sending\u{2026}" : "Reading your pen\u{2026}").font(.system(.subheadline, weight: .semibold)).foregroundStyle(green) }
                        .accessibilityElement(children: .combine).accessibilityIdentifier("scan-busy")
                    if slow {
                        Text("This takes long. If you close now, " + (moving ? "a page without \u{201C}Sent\u{201D} may not arrive." : "the ticks that are not read yet are lost.")).font(.system(.footnote)).foregroundStyle(Theme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                        Button("Close anyway") { dismiss() }.buttonStyle(SmallOutlineButtonStyle(tint: green)).focusEffectDisabled().accessibilityIdentifier("scan-close")
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 16).padding(.bottom, 8)
            }
            if !result.missed.isEmpty {
                Text(result.missed.joined(separator: "\n")).font(.system(.subheadline, weight: .semibold)).foregroundStyle(Theme.ink)
                    .fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16).padding(.bottom, 8).accessibilityIdentifier("scan-missed")
            }
            if !problem.isEmpty {
                Text(problem).font(.system(.subheadline, weight: .semibold)).foregroundStyle(AppSection.actions.color)
                    .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 16).padding(.bottom, 8)
            }
            ScrollView {
                VStack(spacing: 8) {
                    ForEach(result.pages.indices, id: \.self) { n in page(n) }
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .task {
            guard !begun else { return }
            begun = true
            readPens()
            await sendCircled()
        }
        // Its note came in from the other device: read now.
        .onChange(of: model.library.printedNotebooks().map(\.id)) { _, _ in
            for n in result.pages.indices where pens[n]?.state == .waiting { Task { await readPen(n) } }
        }
        .task(id: busy) {
            slow = false
            guard busy, (try? await Task.sleep(for: .seconds(Self.long))) != nil else { return }
            slow = true
        }
        .interactiveDismissDisabled(busy)
        .sheet(item: $checking) { c in
            if c.habits { HabitCheck(page: model.library.habitPage(ref: c.ref, page: c.page)).environmentObject(model) }
            else { PenTasksScreen(only: c).environmentObject(model) }
        }
        .onChange(of: busy, initial: true) { _, busy in KeepAwake.on(busy) }
        .onDisappear { KeepAwake.on(false) }
        #if os(iOS)
        .sheet(item: $mail) { m in
            MailPage(to: mailTo, subject: m.subject, pictures: m.pictures) { sent in
                for k in m.keys { state[k] = sent ? .sent : .waiting }
                mail = nil
            }
            .ignoresSafeArea()
        }
        #else
        .frame(minWidth: 480, minHeight: 480)
        #endif
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("scan-page")
    }

    private func page(_ n: Int) -> some View {
        let p = result.pages[n]
        return HStack(alignment: .top, spacing: 12) {
            if let small = p.small {
                Image(decorative: small, scale: 1).resizable().scaledToFit().frame(width: 92)
                    .overlay(Rectangle().stroke(Theme.line, lineWidth: 1))
            }
            VStack(alignment: .leading, spacing: 6) {
                Text(p.ref.map { "Notebook \($0.number), page \(p.page)" } ?? "Page \(p.page)").font(.system(.headline)).foregroundStyle(Theme.ink)
                Text(p.circled.isEmpty && p.own.isEmpty ? "Nothing circled. Send it to:"
                     : "Circled: \((p.circled.map(\.title) + p.own.map { icon($0).name }).joined(separator: ", "))")
                    .font(.system(.footnote)).foregroundStyle(Theme.muted)
                    .accessibilityIdentifier("scan-circled-\(n)")
                penPart(n)
                ForEach(NotebookDoor.allCases) { door in line(n, door) }
                ForEach(p.ref?.icons ?? [], id: \.self) { id in
                    let own = icon(id)
                    keepLine(n, EDCLook.icon(own.icon), own.name, on: shelved[n]?.folders[id] != nil, "scan-own-\(n)-\(id)") { Task { await put(n, [id]) } }
                }
                keepLine(n, ShelfLook.mark, "Shelf", on: shelved[n] != nil, "scan-shelf-\(n)") { Task { await put(n, []) } }
            }
            Spacer(minLength: 0)
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: 1))
    }

    /// To do or Habits as read, each with Check; and the dates written on it.
    @ViewBuilder private func penPart(_ n: Int) -> some View {
        let p = result.pages[n], found = pens[n], library = model.library
        if found?.state == .waiting {
            Text("This notebook has not come from your other device yet. Its ticks are read as soon as it is here, while this page is open.")
                .font(.system(.footnote)).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true).accessibilityIdentifier("scan-wait-\(n)")
            again(n, PenLook.task)
        } else if let ref = p.ref, let t = library.printedNotebooks().first(where: { $0.id == ref.id })?.parts[p.page], t.isToDo || t == .habits {
            let habits = t == .habits, tint = habits ? PenLook.habit : PenLook.task
            HStack(spacing: 8) {
                IconMark(path: habits ? PenLook.chart : PenLook.list, size: 22).foregroundStyle(tint)
                switch found?.state {
                case nil: Text("Reading your pen\u{2026}").font(.system(.footnote)).foregroundStyle(Theme.muted); Spacer(minLength: 0); ProgressView().controlSize(.small)
                case .failed, .waiting:
                    Text("Not read").font(.system(.footnote, weight: .semibold)).foregroundStyle(AppSection.actions.color); Spacer(minLength: 0)
                    again(n, tint)
                case .read, .wordless:
                    let says = habits ? PenLook.words(library.habitPages().first { $0.id == "\(ref.id):\(p.page)" }) : PenLook.words(library.penTasks(notebook: ref.id, page: p.page))
                    Text(says ?? "Nothing found on it").font(.system(.footnote, weight: .semibold)).foregroundStyle(says == nil ? Theme.muted : tint)
                        .fixedSize(horizontal: false, vertical: true).accessibilityIdentifier("scan-pen-\(n)")
                    Spacer(minLength: 0)
                    if found?.state == .wordless {
                        Text("Words not read").font(.system(.footnote, weight: .semibold)).foregroundStyle(AppSection.actions.color)
                        again(n, tint)
                    }
                    Button("Check") { checking = PenCheck(ref: ref, page: p.page, habits: habits, jpeg: p.jpeg) }
                        .buttonStyle(SmallOutlineButtonStyle(tint: tint)).focusEffectDisabled().accessibilityIdentifier("scan-check-\(n)")
                }
            }
        }
        else if found?.state == .failed || found?.state == .wordless {
            HStack(spacing: 8) {
                Text("Handwriting not read").font(.system(.footnote, weight: .semibold)).foregroundStyle(AppSection.actions.color); Spacer(minLength: 0)
                again(n, PenLook.task)
            }
        }
        if let found { HandDateRows(words: found.words, scanned: Today.iso(result.at)) }
    }
    private func again(_ n: Int, _ tint: Color) -> some View {
        Button("Again") { Task { await readPen(n) } }.buttonStyle(SmallOutlineButtonStyle(tint: tint)).focusEffectDisabled().accessibilityIdentifier("scan-again-\(n)")
    }

    /// The pages that are read with boxes first; what they say is kept at once, and Check puts it right.
    private func readPens() {
        let books = model.library.printedNotebooks()
        func first(_ n: Int) -> Bool { let p = result.pages[n]; return books.first { $0.id == p.ref?.id }?.parts[p.page].map { $0.isToDo || $0 == .habits } ?? false }
        let order = result.pages.indices.filter(first) + result.pages.indices.filter { !first($0) }
        penning = Set(result.pages.indices.filter(first))
        Task { for n in order { await readPen(n) } }
    }
    private func readPen(_ n: Int) async {
        let p = result.pages[n], book = model.library.printedNotebooks().first { $0.id == p.ref?.id }
        let boxes = book?.parts[p.page].map { $0.isToDo || $0 == .habits } ?? false
        pens[n] = nil
        if boxes { penning.insert(n) }
        defer { penning.remove(n) }
        let got = await Task.detached(priority: .userInitiated) { () -> (words: String?, pen: PenPage?)? in
            guard let picture = p.jpeg.flatMap(cgImage) else { return nil }
            var pen: PenPage?
            if let ref = p.ref, let book { pen = Notebook.pen(picture, number: p.page, ref: ref, book: book) }
            guard pen != nil || !boxes else { return nil }
            return (Notebook.handwriting(picture, number: p.page, ref: p.ref, book: book), pen)
        }.value
        guard let got else { pens[n] = PenFound(words: "", state: .failed); return }
        var ok = true
        if let ref = p.ref, let pen = got.pen {
            ok = model.change(named: "Scan a page") { l in
                switch pen {
                case .tasks(let lines): l.keepPen(lines, ref: ref, page: p.page, today: Today.local)
                case .habits(let habits): l.keepHabits(habits, ref: ref, page: p.page, today: Today.local)
                }
            }
            // Only once there is a page with names to follow: an empty one scanned leaves what he typed.
            if case .habits = pen, ok, model.library.habitPages().first(where: { $0.id == "\(ref.id):\(p.page)" })?.habits.contains(where: { !$0.name.isEmpty }) == true { HabitNames.follow() }
        }
        let missing = p.ref != nil && book == nil
        pens[n] = PenFound(words: got.words ?? "", state: !ok ? .failed : missing ? .waiting : got.words == nil ? .wordless : .read)
        // Its note came in while this was read: once more, now with it.
        if missing, model.library.printedNotebooks().contains(where: { $0.id == p.ref?.id }) { await readPen(n) }
    }

    private func line(_ n: Int, _ door: NotebookDoor) -> some View {
        let now = state[key(n, door)]
        let tint: Color = [.handOver: AppSection.home.color, .seedboard: EDCLook.go, .paragon: EDCLook.paragon, .mail: EDCLook.care][door] ?? .primary
        return HStack(spacing: 8) {
            NotebookDoorMark(door: door).frame(width: 22, height: 22).foregroundStyle(tint)
            Text(door.title).font(.system(.callout)).foregroundStyle(Theme.ink).lineLimit(1)
            Spacer(minLength: 4)
            switch now {
            case .sent:
                HStack(spacing: 3) { IconMark(path: EDCMark.tick, size: 16, weight: 2.4); Text("Sent").font(.system(.footnote, weight: .semibold)) }
                    .foregroundStyle(EDCLook.go)
                    .accessibilityElement(children: .combine).accessibilityIdentifier("scan-sent-\(n)-\(door.rawValue)")
            case .sending: ProgressView().controlSize(.small)
            case .notConnected, .failed:
                // Never silent: what is wrong, and the way that always works.
                Text(now == .failed ? "Not sent" : "Not connected").font(.system(.footnote, weight: .semibold)).foregroundStyle(AppSection.actions.color)
                Button("Again") { Task { await send(n, door) } }
                    .buttonStyle(SmallOutlineButtonStyle(tint: tint)).focusEffectDisabled()
                if let url = PageSender.file(result.pages[n], n, of: result) {
                    ShareLink(item: url) { Text("Share") }.buttonStyle(SmallOutlineButtonStyle(tint: tint))
                }
            case .waiting, nil:
                Button("Send") { Task { await send(n, door) } }
                    .buttonStyle(SmallOutlineButtonStyle(tint: tint)).focusEffectDisabled()
                    .accessibilityIdentifier("scan-send-\(n)-\(door.rawValue)")
            }
        }
    }

    /// His own icon as it is called now, else as printed. Neither known here: the notebook's note has not come yet.
    private func icon(_ id: String) -> NotebookIcon { model.library.notebookIcon(id: id) ?? NotebookIcon(id: id, name: "Your own icon", icon: "notebook") }

    private func keepLine(_ n: Int, _ mark: String, _ name: String, on: Bool, _ id: String, _ press: @escaping () -> Void) -> some View {
        HStack(spacing: 8) {
            IconMark(path: mark, size: 22).foregroundStyle(ShelfLook.tint)
            Text(name).font(.system(.callout)).foregroundStyle(Theme.ink).lineLimit(1)
            Spacer(minLength: 4)
            if on {
                HStack(spacing: 3) { IconMark(path: EDCMark.tick, size: 16, weight: 2.4); Text("Kept").font(.system(.footnote, weight: .semibold)) }
                    .foregroundStyle(EDCLook.go)
                    .accessibilityElement(children: .combine).accessibilityIdentifier("\(id)-kept")
            } else {
                if unkept.contains(n) { Text("Not kept").font(.system(.footnote, weight: .semibold)).foregroundStyle(AppSection.actions.color) }
                Button(unkept.contains(n) ? "Again" : "Keep", action: press)
                    .buttonStyle(SmallOutlineButtonStyle(tint: ShelfLook.tint)).focusEffectDisabled().accessibilityIdentifier(id)
            }
        }
    }

    /// On the shelf, once a page, and in the folders of his own icons.
    private func put(_ n: Int, _ icons: [String]) async {
        guard putting.insert(n).inserted else { return }
        defer { putting.remove(n) }
        let p = result.pages[n]
        do {
            if var have = shelved[n] {
                for id in icons { try ShelfKeeper.shelf.put(have.id, in: id, named: icon(id).name); have.folders[id] = icon(id).name }
                shelved[n] = have
            } else {
                guard let jpeg = await Task.detached(operation: { p.jpeg.flatMap { JPEG.make(from: $0, maxSide: 2000) } }).value else { throw CocoaError(.fileWriteUnknown) }
                shelved[n] = try ShelfKeeper.shelf.add(jpeg: jpeg, page: p.page, ref: p.ref, folders: Dictionary((icons + p.own).map { ($0, icon($0).name) }, uniquingKeysWith: { a, _ in a }), at: result.at)
            }
            if unkept.remove(n) != nil { problem = unkept.isEmpty ? "" : Self.notKept(unkept.count, result.wrong ?? "") }
            ShelfReader.shared.readNew(model.library)
        } catch {
            unkept.insert(n)
            problem = Self.notKept(unkept.count, error.localizedDescription)
        }
    }

    private func key(_ n: Int, _ d: NotebookDoor) -> String { "\(n)-\(d.rawValue)" }

    /// Every circle, by itself; all pages for Mail in one ready mail, last.
    private func sendCircled() async {
        let others = Task {
            for n in result.pages.indices { for d in result.pages[n].circled where d != .mail { await send(n, d) } }
            sent = true
        }
        let mails = result.pages.indices.filter { result.pages[$0].circled.contains(.mail) }
        if !mails.isEmpty {
            // A door that hangs does not hold up the mail for ever.
            let until = Date().addingTimeInterval(Self.long)
            while !sent, Date() < until, !Task.isCancelled { try? await Task.sleep(for: .milliseconds(100)) }
            try? await Task.sleep(for: .milliseconds(700))      // this page has come in by then
            openMail(mails)
        }
        await others.value
        sending = false
    }
    /// Seconds after which waiting is no longer asked of him.
    static let long = 10.0

    private func send(_ n: Int, _ door: NotebookDoor) async {
        if door == .mail { openMail([n]); return }
        guard state[key(n, door)] != .sending, state[key(n, door)] != .sent else { return }
        state[key(n, door)] = .sending
        let page = result.pages[n], at = result.at, share = result.id
        // The first page to Seedboard brings the new board's name.
        let first = !result.pages.indices.contains { state[key($0, .seedboard)] == .sent }
        state[key(n, door)] = await Task.detached { PageSender.send(page, to: door, at: at, share: share, names: first) }.value
    }

    private func openMail(_ ns: [Int]) {
        let files = ns.compactMap { PageSender.file(result.pages[$0], $0, of: result) }
        let subject = PageSender.title(result.at), keys = ns.map { key($0, .mail) }
        guard files.count == ns.count else { for k in keys { state[k] = .failed }; return }
        if AMSPackingApp.testing { for k in keys { state[k] = .waiting }; return }
        #if os(iOS)
        guard MFMailComposeViewController.canSendMail() else {
            for k in keys { state[k] = .notConnected }
            problem = "Apple\u{2019}s Mail has no account on this iPhone, so no ready mail can open. Use Share and pick your mail app."
            return
        }
        mail = MailOut(subject: subject, pictures: files, keys: keys)
        #else
        guard let service = NSSharingService(named: .composeEmail), service.canPerform(withItems: files) else {
            for k in keys { state[k] = .notConnected }; return
        }
        let to = mailTo.trimmingCharacters(in: .whitespaces)
        service.subject = subject; service.recipients = to.isEmpty ? [] : [to]
        service.perform(withItems: files)
        // The Mac never says whether he sent it: Send stays there.
        for k in keys { state[k] = .waiting }
        #endif
    }

    struct MailOut: Identifiable { let id = UUID(); let subject: String; let pictures: [URL]; let keys: [String] }
}

private func cgImage(_ d: Data) -> CGImage? {
    CGImageSourceCreateWithData(d as CFData, nil).flatMap { CGImageSourceCreateImageAtIndex($0, 0, nil) }
}

struct NotebookDoorMark: View {
    let door: NotebookDoor
    var body: some View {
        GeometryReader { g in
            let k = min(g.size.width, g.size.height) / 24
            Path(door.mark).applying(CGAffineTransform(scaleX: k, y: k))
                .stroke(style: StrokeStyle(lineWidth: 1.9 * k, lineCap: .round, lineJoin: .round))
        }
        .accessibilityHidden(true)
    }
}

/// Finds the other apps' folders and puts a page there.
enum PageSender {
    enum Outcome: Sendable { case waiting, sending, sent, notConnected, failed }

    #if os(macOS)
    static let group = "D24ENP83QQ.group.com.schabbauer.amspara"
    #else
    static let group = "group.com.schabbauer.amspara"
    #endif
    static let handOver = "iCloud.com.schabbauer.AMSHandOver"
    /// Only builds with the iCloud entitlements carry the right to those folders; any other never asks for them.
    static var connected: Bool { Bundle.main.object(forInfoDictionaryKey: "PackingUsesICloud") as? String == "YES" }

    static func title(_ at: Date) -> String { "Notebook \(stamp(at))" }
    private static func stamp(_ at: Date) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_GB"); f.dateFormat = "d MMM yyyy HH.mm"
        return f.string(from: at)
    }
    static func words(_ p: ScanPage, at: Date) -> String { Notebook.pageName(number: p.ref?.number, page: p.page, stamp: stamp(at)) }
    static func name(_ p: ScanPage, at: Date) -> String { "\(words(p, at: at)).jpg" }

    /// The page as a file, for Mail and Share.
    static func file(_ p: ScanPage, _ n: Int, of scan: ScanResult) -> URL? {
        // A folder of its own per scan and picture: two scans in one minute share a name.
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("\(scan.id.uuidString)/\(n)")
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appendingPathComponent(name(p, at: scan.at))
        if FileManager.default.fileExists(atPath: url.path) { return url }
        guard let jpeg = p.jpeg, (try? jpeg.write(to: url, options: .atomic)) != nil else { return nil }
        return url
    }

    /// Off the main thread: the iCloud folder may take a moment.
    static func send(_ p: ScanPage, to door: NotebookDoor, at: Date, share: UUID, names: Bool) -> Outcome {
        guard let jpeg = p.jpeg else { return .failed }
        let test = AMSPackingApp.testing ? FileManager.default.temporaryDirectory.appendingPathComponent("doors") : nil
        guard test != nil || connected else { return .notConnected }
        let fm = FileManager.default
        do {
            switch door {
            case .handOver:
                guard let root = test ?? fm.url(forUbiquityContainerIdentifier: handOver) else { return .notConnected }
                try ScanDoors.toHandOver(inbox: root.appendingPathComponent("Documents/Inbox"), jpeg: jpeg, name: name(p, at: at), now: at)
            case .paragon, .seedboard:
                guard let root = test ?? fm.containerURL(forSecurityApplicationGroupIdentifier: group) else { return .notConnected }
                if test != nil { try fm.createDirectory(at: root, withIntermediateDirectories: true) }
                if door == .paragon { try ScanDoors.toParagon(root: root, jpeg: jpeg, name: name(p, at: at), words: words(p, at: at), now: at) }
                else { try ScanDoors.toSeedboard(root: root, jpeg: jpeg, share: share, title: names ? title(at) : nil, now: at) }
            case .mail: return .waiting
            }
            return .sent
        } catch { return .failed }
    }
}

#if os(iOS)
/// Apple's document scanner: it finds the paper's edges and straightens it.
private struct DocumentCamera: UIViewControllerRepresentable {
    /// The pictures, and whether something went wrong (Cancel is not wrong).
    let done: (ScanSource?, Bool) -> Void
    func makeCoordinator() -> Coordinator { Coordinator(done: done) }
    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let c = VNDocumentCameraViewController(); c.delegate = context.coordinator; return c
    }
    func updateUIViewController(_ c: VNDocumentCameraViewController, context: Context) {}
    final class Coordinator: NSObject, VNDocumentCameraViewControllerDelegate {
        let done: (ScanSource?, Bool) -> Void
        init(done: @escaping (ScanSource?, Bool) -> Void) { self.done = done }
        func documentCameraViewController(_ c: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
            // One at a time, when it is read: a long scan does not fit in memory at once.
            done(scan.pageCount == 0 ? nil : ScanSource(count: scan.pageCount, cut: true) { Self.upright(scan.imageOfPage(at: $0)) }, false)
        }
        func documentCameraViewControllerDidCancel(_ c: VNDocumentCameraViewController) { done(nil, false) }
        func documentCameraViewController(_ c: VNDocumentCameraViewController, didFailWithError error: Error) { done(nil, true) }
        /// The code says which way up a page is, but not whether the picture is stored turned: drawn once, it is not.
        private static func upright(_ i: UIImage) -> CGImage? {
            if i.imageOrientation == .up { return i.cgImage }
            let f = UIGraphicsImageRendererFormat(); f.scale = i.scale
            return UIGraphicsImageRenderer(size: i.size, format: f).image { _ in i.draw(at: .zero) }.cgImage
        }
    }
}

private struct MailPage: UIViewControllerRepresentable {
    let to: String
    let subject: String
    let pictures: [URL]
    let done: (Bool) -> Void
    func makeCoordinator() -> Coordinator { Coordinator(done: done) }
    func makeUIViewController(context: Context) -> MFMailComposeViewController {
        let c = MFMailComposeViewController(); c.mailComposeDelegate = context.coordinator
        let to = to.trimmingCharacters(in: .whitespaces)
        if !to.isEmpty { c.setToRecipients([to]) }
        c.setSubject(subject)
        for p in pictures { if let d = try? Data(contentsOf: p) { c.addAttachmentData(d, mimeType: "image/jpeg", fileName: p.lastPathComponent) } }
        return c
    }
    func updateUIViewController(_ c: MFMailComposeViewController, context: Context) {}
    final class Coordinator: NSObject, MFMailComposeViewControllerDelegate {
        let done: (Bool) -> Void
        init(done: @escaping (Bool) -> Void) { self.done = done }
        func mailComposeController(_ c: MFMailComposeViewController, didFinishWith r: MFMailComposeResult, error: Error?) { done(r == .sent) }
    }
}
#endif
