import SwiftUI
import ImageIO
import PackingCore
import PackingLibrary

// The pen coming back in (0.144, his picks 1, 3 and 4 of 30 Dec 2026): what is still to do from the scanned To do
// pages, the habits month after month, and a written date as a calendar entry he saves himself.

enum PenLook {
    static let list = "M4 5.5h4v4H4Z M4 14.5h4v4H4Z M11.5 7.5H20 M11.5 16.5H20"
    static let chart = "M4 19.5h16 M6.5 19.5V13 M12 19.5V6 M17.5 19.5V9.5"
    static let calendar = "M4.5 6.5h15v13h-15Z M4.5 10.5h15 M8.5 4v4 M15.5 4v4 M12 12.8v4.4 M9.8 15h4.4"
    static let task = TemplateLook.tint(.lists), taskFill = Color(hex: 0x25804f)
    static let habit = Color(light: 0x6a48c9, dark: 0xa793ea), habitFill = Color(hex: 0x6a48c9)
    static let date = AppSection.events.color

    /// "2 done, 3 to do, 1 not read"; nil = nothing.
    static func words(_ all: [PenTask]) -> String? {
        guard !all.isEmpty else { return nil }
        let done = all.filter { $0.done != nil }.count, bad = all.filter { $0.done == nil && $0.text.isEmpty }.count, open = all.count - done - bad
        return [done > 0 ? "\(done) done" : nil, open > 0 ? "\(open) to do" : nil, bad > 0 ? "\(bad) not read" : nil].compactMap { $0 }.joined(separator: ", ")
    }
    /// "January 2027: Stretch 3, Piano 1"
    static func words(_ p: HabitPage?) -> String? {
        guard let p else { return nil }
        let rows = p.habits.enumerated().filter { !$0.element.days.isEmpty || !$0.element.name.isEmpty }.map { "\($0.element.name.isEmpty ? "Habit \($0.offset + 1), no name," : $0.element.name) \($0.element.days.count)" }
        return "\(NotebookMonth.title(p.month)): \(rows.joined(separator: ", "))"
    }
}

/// What was read of a page while the scan's result is open.
/// `wordless`: the ticks are kept, the words could not be read now. `waiting`: the notebook was printed on the other device, and iCloud has not brought its note yet.
struct PenFound { enum State { case read, wordless, failed, waiting }; var words: String; var state: State }
struct PenCheck: Identifiable { let id = UUID(); let ref: NotebookRef, page: Int, habits: Bool, jpeg: Data? }

/// Kept on this device; a screen test begins without them.
enum PenKeys {
    static func fresh(_ key: String) -> String { if AMSPackingApp.testing { UserDefaults.standard.removeObject(forKey: key) }; return key }
}

/// The names of the next Habits page.
enum HabitNames {
    static let key = PenKeys.fresh("ams.notebook.habitNames")
    static func now(_ kept: String, _ library: Library) -> [String] {
        let names = kept.isEmpty ? library.habitNames() : kept.components(separatedBy: "\n")
        return (0..<Library.habitRows).map { names.indices.contains($0) ? names[$0] : "" }
    }
    static func binding(_ kept: Binding<String>, _ n: Int, _ library: Library) -> Binding<String> {
        Binding(get: { now(kept.wrappedValue, library)[n] }, set: { v in
            var names = now(kept.wrappedValue, library); names[n] = String(v.filter { !$0.isNewline }.prefix(30)); kept.wrappedValue = names.joined(separator: "\n")
        })
    }
    /// A page has been scanned: from now on its names again.
    static func follow() { UserDefaults.standard.removeObject(forKey: key) }
}

// MARK: To do

/// Everything still to do from the notebooks, or (`only`) the lines of one scanned page beside their handwriting.
struct PenTasksScreen: View {
    var only: PenCheck?
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    private struct Row: Identifiable, Equatable { let id: String; var text: String; var done: Bool; let doneOn: String?; let from: String; let number: Int }
    @State private var rows: [Row] = []
    @State private var opened: [Row] = []
    @State private var added: [Row] = []
    @State private var strips: [String: CGImage] = [:]
    @State private var loaded = false
    @State private var problem = ""
    /// Done ones shown: the last few, or all.
    @State private var all = false

    var body: some View {
        let green = PenLook.task, changed = rows != opened || added.contains { !$0.text.isEmpty }
        let open = rows.filter { r in only != nil || opened.first { $0.id == r.id }?.done == false }
        let done = only != nil ? [] : rows.filter { r in opened.first { $0.id == r.id }?.done == true }.sorted { ($0.doneOn ?? "", $0.id) > ($1.doneOn ?? "", $1.id) }
        VStack(spacing: 0) {
            HStack {
                Button("Cancel") { dismiss() }.buttonStyle(BarCancelStyle(tint: green)).focusEffectDisabled().keyboardShortcut(.cancelAction).accessibilityIdentifier("tasks-cancel")
                Spacer()
                Text(only.map { "Notebook \($0.ref.number), page \($0.page)" } ?? "Still to do").font(.system(.headline)).foregroundStyle(green).lineLimit(1)
                Spacer()
                Button("Save", action: save).buttonStyle(HeaderButtonStyle(tint: PenLook.taskFill)).focusEffectDisabled().commandS { save() }.accessibilityIdentifier("tasks-save")
            }
            .padding(16)
            KeyboardAwayScroll {
                VStack(alignment: .leading, spacing: 10) {
                    if !problem.isEmpty {
                        Text(problem).font(.system(.subheadline, weight: .semibold)).foregroundStyle(AppSection.actions.color).fixedSize(horizontal: false, vertical: true)
                    }
                    if open.isEmpty, only == nil {
                        Text("Nothing to do. Print a To do page, write on it, tick with a pen, scan it: what is open stands here and on your next To do page.")
                            .font(.system(.callout)).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true).accessibilityIdentifier("tasks-empty")
                    } else if only != nil, open.isEmpty {
                        Text("Nothing was found on this page. Write in what is missing.").font(.system(.callout)).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true)
                    }
                    ForEach(open) { line($0, $rows) }
                    if only != nil {
                        ForEach(added) { line($0, $added) }
                        Button { added.append(Row(id: "new-\(added.count)-\(UUID().uuidString)", text: "", done: false, doneOn: nil, from: "", number: 0)) } label: {
                            HStack(spacing: 6) { IconMark(path: EDCMark.plus, size: 18, weight: 2.2); Text("Add a line") }
                        }
                        .buttonStyle(SmallOutlineButtonStyle(tint: green)).focusEffectDisabled().accessibilityIdentifier("tasks-add")
                    }
                    if !done.isEmpty {
                        Text("Done").font(.system(.headline)).foregroundStyle(EDCLook.go).padding(.top, 6)
                        ForEach(all ? done : Array(done.prefix(8))) { line($0, $rows) }
                        if done.count > 8, !all { Button("Show all \(done.count)") { all = true }.buttonStyle(SmallOutlineButtonStyle(tint: green)).focusEffectDisabled() }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 16).padding(.bottom, 24)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .onAppear(perform: load)
        .task { await cut() }
        .asksBeforeDiscarding(changed) { dismiss() }
        #if os(macOS)
        .frame(minWidth: 520, minHeight: 560)
        #endif
        .accessibilityElement(children: .contain).accessibilityIdentifier("tasks-page")
    }

    private func line(_ r: Row, _ list: Binding<[Row]>) -> some View {
        let n = (opened + added).firstIndex { $0.id == r.id } ?? 0
        func set(_ body: (inout Row) -> Void) { if let k = list.wrappedValue.firstIndex(where: { $0.id == r.id }) { body(&list.wrappedValue[k]) } }
        return VStack(alignment: .leading, spacing: 4) {
            if let strip = strips[r.id] {
                Image(decorative: strip, scale: 1).resizable().scaledToFit().frame(maxWidth: .infinity, maxHeight: 44, alignment: .leading)
                    .background(Color.white).clipShape(RoundedRectangle(cornerRadius: 5))
            }
            HStack(spacing: 8) {
                Button { set { $0.done.toggle() } } label: {
                    RoundedRectangle(cornerRadius: 5).fill(r.done ? EDCLook.goFill : .clear).frame(width: 24, height: 24)
                        .overlay(RoundedRectangle(cornerRadius: 5).stroke(r.done ? EDCLook.goFill : Theme.muted, lineWidth: 1.6))
                        .overlay { if r.done { IconMark(path: EDCMark.tick, size: 18, weight: 2.6).foregroundStyle(.white) } }
                        .frame(width: 34, height: Metrics.tap).contentShape(Rectangle())
                }
                .buttonStyle(.plain).focusEffectDisabled().accessibilityLabel(r.text.isEmpty ? "Line not read" : r.text).accessibilityValue(r.done ? "Done" : "To do").accessibilityIdentifier("task-tick-\(n)")
                VStack(alignment: .leading, spacing: 2) {
                    TextField(r.id.hasPrefix("new-") ? "What to do" : "Not read. Write it here", text: Binding(get: { list.wrappedValue.first { $0.id == r.id }?.text ?? "" }, set: { v in set { $0.text = String(v.prefix(120)) } }), axis: .vertical)
                        .textFieldStyle(.plain).font(.system(.body)).foregroundStyle(r.done ? Theme.muted : Theme.ink).lineLimit(1...4)
                        .padding(.horizontal, 10).padding(.vertical, 6).frame(minHeight: Metrics.compact)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Theme.card))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.line, lineWidth: 1))
                        .accessibilityIdentifier("task-text-\(n)")
                    if !r.from.isEmpty { Text(r.from).font(.system(.footnote)).foregroundStyle(Theme.muted) }
                }
                Button("Remove") { list.wrappedValue.removeAll { $0.id == r.id } }
                    .buttonStyle(SmallOutlineButtonStyle(tint: AppSection.actions.color)).focusEffectDisabled().accessibilityLabel("Remove \(r.text)").accessibilityIdentifier("task-remove-\(n)")
            }
        }
    }

    private func load() {
        guard !loaded else { return }
        loaded = true
        let all = only.map { model.library.penTasks(notebook: $0.ref.id, page: $0.page) } ?? model.library.penTasks()
        rows = all.map { t in
            let page = t.number == 0 ? "Page \(t.page) of an earlier notebook" : "Notebook \(t.number), page \(t.page)"
            let from = only.map { t.id.hasPrefix("\($0.ref.id):\($0.page):") ? "" : t.number == 0 ? "From an earlier notebook" : "From notebook \(t.number)" } ?? (t.done.map { "Done \(Notebook.day($0)) \u{00B7} \(page)" } ?? "\(page) \u{00B7} \(Notebook.day(t.at))")
            return Row(id: t.id, text: t.text, done: t.done != nil, doneOn: t.done, from: from, number: t.number)
        }
        opened = rows
    }

    /// The handwriting beside each line.
    private func cut() async {
        guard let only, let book = model.library.printedNotebooks().first(where: { $0.id == only.ref.id }), let jpeg = only.jpeg else { return }
        let printed = book.tasks[only.page]?.map(\.id) ?? [], ref = only.ref, page = only.page
        let places = opened.compactMap { r -> (String, Int)? in
            if let n = printed.firstIndex(of: r.id) { return (r.id, n) }
            return r.id.split(separator: ":").last.flatMap { Int($0) }.map { (r.id, $0) }
        }
        strips = await Task.detached {
            guard let picture = PenPicture.open(jpeg) else { return [:] }
            var out: [String: CGImage] = [:]
            for (id, row) in places {
                guard let s = Notebook.toDoStrip(row, number: page, ref: ref, book: book) else { continue }
                let w = CGFloat(picture.width), h = CGFloat(picture.height)
                out[id] = picture.cropping(to: CGRect(x: s.minX * w, y: s.minY * h, width: s.width * w, height: s.height * h).integral)
            }
            return out
        }.value
    }

    private func save() {
        let new = added.filter { !$0.text.trimmingCharacters(in: .whitespaces).isEmpty }
        guard only != nil || rows != opened else { dismiss(); return }
        let was = opened, now = rows, only = only
        let ok = model.change(named: "Edit what is to do") { l in
            for r in was {
                guard let n = now.first(where: { $0.id == r.id }) else { l.removePenTask(r.id); continue }
                if n != r { l.setPenTask(r.id, text: n.text != r.text ? n.text : nil, done: n.done != r.done ? n.done : nil, today: Today.local) }
            }
            if only != nil { l.penChecked(now.map(\.id)) }
            if let only { for r in new { l.addPenTask(r.text, done: r.done, ref: only.ref, page: only.page, today: Today.local) } }
        }
        if ok { opened = rows; added = []; dismiss() } else { problem = "Not saved. Try again." }
    }
}

enum PenPicture {
    static func open(_ d: Data) -> CGImage? { CGImageSourceCreateWithData(d as CFData, nil).flatMap { CGImageSourceCreateImageAtIndex($0, 0, nil) } }
}

// MARK: Habits

/// Each habit: the days of its newest month, and a bar for each month before.
struct HabitsScreen: View {
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    @State private var editing: HabitPage?
    @State private var asking = ""

    var body: some View {
        let violet = PenLook.habit, charts = model.library.habitCharts(), pages = model.library.habitPages()
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                IconMark(path: PenLook.chart, size: 28).foregroundStyle(violet)
                Text("Habits").font(.system(.title2, weight: .bold)).foregroundStyle(violet)
                Spacer()
                Button("Done") { dismiss() }.buttonStyle(HeaderButtonStyle(tint: PenLook.habitFill)).focusEffectDisabled()
                    .keyboardShortcut(.cancelAction).commandS { dismiss() }.accessibilityIdentifier("habits-done")
            }
            .padding(16)
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if pages.isEmpty {
                        Text("No page yet. Print a Habits page, tick a ring each day with a pen, and scan it: the days are counted here.")
                            .font(.system(.callout)).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true).accessibilityIdentifier("habits-empty")
                    }
                    ForEach(Array(charts.enumerated()), id: \.element.id) { n, c in chart(c, n) }
                    if !pages.isEmpty {
                        Text("Scanned pages").font(.system(.headline)).foregroundStyle(ShelfLook.tint).padding(.top, 4)
                        ForEach(Array(pages.enumerated()), id: \.element.id) { n, p in page(p, n) }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 16).padding(.bottom, 24)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .sheet(item: $editing) { HabitCheck(page: $0).environmentObject(model) }
        #if os(macOS)
        .frame(minWidth: 520, minHeight: 600)
        #endif
        .accessibilityElement(children: .contain).accessibilityIdentifier("habits-page")
    }

    private func chart(_ c: HabitChart, _ n: Int) -> some View {
        let tint = [PenLook.habit, EDCLook.go, EDCLook.care, AppSection.home.color][n % 4], newest = c.months.keys.max() ?? "", days = c.months[newest] ?? [], last = NotebookMonth.days(newest)
        // Every month from the first to the newest, twelve at most; one without a page has no bar.
        let first = max(c.months.keys.min() ?? newest, NotebookMonth.after(newest, by: -11))
        let months = (0..<12).map { NotebookMonth.after(first, by: $0) }.filter { $0 <= newest }
        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(c.name).font(.system(.headline)).foregroundStyle(tint)
                Spacer(minLength: 8)
                Text("\(NotebookMonth.title(newest)): \(days.count) of \(last) days").font(.system(.subheadline, weight: .semibold)).foregroundStyle(Theme.ink)
            }
            .accessibilityElement(children: .combine).accessibilityIdentifier("habit-\(n)")
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 3), count: 11), spacing: 3) {
                ForEach(1...last, id: \.self) { d in
                    Text("\(d)").font(.system(.caption2, weight: .semibold)).monospacedDigit().foregroundStyle(days.contains(d) ? .white : Theme.muted)
                        .frame(width: 24, height: 24)
                        .background(Circle().fill(days.contains(d) ? fill(n) : .clear)).overlay(Circle().stroke(days.contains(d) ? .clear : Theme.line, lineWidth: 1))
                }
            }
            .frame(maxWidth: 340).accessibilityHidden(true)
            if months.count > 1 {
                HStack(alignment: .bottom, spacing: 6) {
                    ForEach(months, id: \.self) { m in
                        VStack(spacing: 2) {
                            if let d = c.months[m] {
                                Text("\(d.count)").font(.system(.caption, weight: .semibold)).monospacedDigit().foregroundStyle(tint)
                                RoundedRectangle(cornerRadius: 3).fill(fill(n)).frame(height: max(2, 56 * CGFloat(d.count) / CGFloat(NotebookMonth.days(m))))
                            } else { Text("\u{2013}").font(.system(.caption)).foregroundStyle(Theme.muted) }
                            Text(NotebookMonth.short(m)).font(.system(.caption2)).foregroundStyle(Theme.muted).lineLimit(1).minimumScaleFactor(0.7)
                        }
                        .frame(maxWidth: 34)
                        .accessibilityElement().accessibilityLabel("\(NotebookMonth.title(m)): \(c.months[m].map { "\($0.count) days" } ?? "no page")")
                    }
                }
            }
        }
        .padding(12).frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card)).overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: 1))
    }
    /// Under white figures, day and night.
    private func fill(_ n: Int) -> Color { [PenLook.habitFill, EDCLook.goFill, EDCLook.careFill, EDCLook.packedFill][n % 4] }

    private func page(_ p: HabitPage, _ n: Int) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(PenLook.words(p) ?? "").font(.system(.callout)).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true)
                    Text("Notebook \(p.number), page \(p.page)").font(.system(.footnote)).foregroundStyle(Theme.muted)
                }
                Spacer(minLength: 4)
                Button("Edit") { editing = p }.buttonStyle(SmallOutlineButtonStyle(tint: PenLook.habit)).focusEffectDisabled().accessibilityIdentifier("habits-edit-\(n)")
                Button("Remove") { asking = p.id }.buttonStyle(SmallOutlineButtonStyle(tint: AppSection.actions.color)).focusEffectDisabled().accessibilityIdentifier("habits-remove-\(n)")
            }
            if asking == p.id {
                HStack(spacing: 8) {
                    Text("Remove its days from the charts?").font(.system(.callout, weight: .semibold)).foregroundStyle(Theme.ink)
                    Spacer(minLength: 4)
                    Button("Keep") { asking = "" }.buttonStyle(SmallOutlineButtonStyle(tint: PenLook.habit)).focusEffectDisabled()
                    Button("Remove") { model.change(named: "Remove a Habits page") { $0.removeHabits(p.id) }; asking = "" }
                        .buttonStyle(SmallOutlineButtonStyle(tint: AppSection.actions.color)).focusEffectDisabled().accessibilityIdentifier("habits-remove-yes")
                }
            }
            Theme.line.frame(height: 1)
        }
    }
}

/// One scanned Habits page, to put right: the month, the names, the days.
struct HabitCheck: View {
    let page: HabitPage
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    @State private var month = ""
    @State private var habits: [PenHabit] = []
    @State private var problem = ""

    private var was: [PenHabit] { (0..<Library.habitRows).map { page.habits.indices.contains($0) ? page.habits[$0] : PenHabit(name: "", days: []) } }

    var body: some View {
        let violet = PenLook.habit
        VStack(spacing: 0) {
            HStack {
                Button("Cancel") { dismiss() }.buttonStyle(BarCancelStyle(tint: violet)).focusEffectDisabled().pageKey(.cancelAction).accessibilityIdentifier("habit-cancel")
                Spacer()
                Text("Notebook \(page.number), page \(page.page)").font(.system(.headline)).foregroundStyle(violet).lineLimit(1)
                Spacer()
                Button("Save", action: save).buttonStyle(HeaderButtonStyle(tint: PenLook.habitFill)).focusEffectDisabled().commandS { save() }.accessibilityIdentifier("habit-save")
            }
            .padding(16)
            KeyboardAwayScroll {
                VStack(alignment: .leading, spacing: 12) {
                    if !problem.isEmpty { Text(problem).font(.system(.subheadline, weight: .semibold)).foregroundStyle(AppSection.actions.color).fixedSize(horizontal: false, vertical: true).accessibilityIdentifier("habit-problem") }
                    DropDown(title: "Month", heading: .beside, options: (-3...2).map { NotebookMonth.after(page.month, by: $0) }.map { ($0, NotebookMonth.title($0)) }, selected: month, id: "habit-month", tint: violet) { month = $0 }
                    Text("Tap a day to change it.").font(.system(.footnote)).foregroundStyle(Theme.muted)
                    ForEach(habits.indices, id: \.self) { n in
                        TextField("Name of habit \(n + 1)", text: Binding(get: { habits[n].name }, set: { habits[n].name = String($0.filter { !$0.isNewline }.prefix(30)) }))
                            .textFieldStyle(.plain).font(.system(.body, weight: .semibold)).foregroundStyle(Theme.ink)
                            .padding(.horizontal, 10).frame(minHeight: Metrics.compact)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Theme.card)).overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.line, lineWidth: 1))
                            .accessibilityIdentifier("habit-name-\(n)")
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 8), spacing: 4) {
                            ForEach(1...NotebookMonth.days(month), id: \.self) { d in
                                let on = habits[n].days.contains(d)
                                Button { if on { habits[n].days.removeAll { $0 == d } } else { habits[n].days = (habits[n].days + [d]).sorted() } } label: {
                                    Text("\(d)").font(.system(.footnote, weight: .semibold)).monospacedDigit().foregroundStyle(on ? .white : Theme.ink)
                                        .frame(width: 34, height: 34).background(Circle().fill(on ? PenLook.habitFill : Theme.card)).overlay(Circle().stroke(on ? .clear : Theme.line, lineWidth: 1))
                                        .contentShape(Circle())
                                }
                                .buttonStyle(.plain).focusEffectDisabled().accessibilityLabel("Day \(d)").accessibilityValue(on ? "Done" : "Not done").accessibilityIdentifier("habit-\(n)-day-\(d)")
                            }
                        }
                        .frame(maxWidth: 340)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 16).padding(.bottom, 24)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .onAppear { if habits.isEmpty { habits = was; month = page.month } }
        .asksBeforeDiscarding(!habits.isEmpty && (habits != was || month != page.month)) { dismiss() }
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 600)
        #endif
        .holdsPageKeys().accessibilityElement(children: .contain).accessibilityIdentifier("habit-check")
    }

    private func save() {
        let last = NotebookMonth.days(month)
        if let n = habits.firstIndex(where: { h in h.days.contains { $0 <= last } && h.name.trimmingCharacters(in: .whitespaces).isEmpty }) { problem = "Give habit \(n + 1) a name: its days are counted under it."; return }
        guard habits != was || month != page.month else { dismiss(); return }
        let habits = habits, month = month, page = page
        if model.change(named: "Edit a Habits page", { $0.setHabits(page, month: month, habits: habits, today: Today.local) }) { HabitNames.follow(); dismiss() } else { problem = "Not saved. Try again." }
    }
}

// MARK: Dates

/// The dates written on a page, each with a button that opens a ready calendar entry.
struct HandDateRows: View {
    let words: String
    /// The day the page was scanned.
    let scanned: String
    private static let key = PenKeys.fresh("ams.notebook.inCalendar")
    @AppStorage(Self.key) private var added = ""
    @State private var open: HandDate?
    @State private var problem = ""

    var body: some View {
        let dates = HandDate.find(words, today: scanned).filter { $0.day >= Today.local }
        if !dates.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                ForEach(Array(dates.enumerated()), id: \.element.id) { n, d in
                    HStack(spacing: 8) {
                        IconMark(path: PenLook.calendar, size: 22).foregroundStyle(PenLook.date)
                        VStack(alignment: .leading, spacing: 0) {
                            Text(d.title).font(.system(.callout, weight: .semibold)).foregroundStyle(Theme.ink)
                            Text(d.when).font(.system(.footnote)).foregroundStyle(Theme.muted)
                        }
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityElement(children: .combine).accessibilityIdentifier("date-\(n)")
                        Spacer(minLength: 4)
                        if added.components(separatedBy: "\n").contains(d.id) {
                            HStack(spacing: 3) { IconMark(path: EDCMark.tick, size: 16, weight: 2.4); Text(Self.did).font(.system(.footnote, weight: .semibold)) }
                                .foregroundStyle(EDCLook.go).accessibilityElement(children: .combine).accessibilityIdentifier("date-added-\(n)")
                        } else {
                            Button("To calendar") { hand(d) }.buttonStyle(SmallOutlineButtonStyle(tint: PenLook.date)).focusEffectDisabled().accessibilityIdentifier("date-add-\(n)")
                        }
                    }
                }
                if !problem.isEmpty { Text(problem).font(.system(.footnote, weight: .semibold)).foregroundStyle(AppSection.actions.color) }
            }
            #if os(iOS)
            .sheet(item: $open) { d in
                if let t = Self.times(d) {
                    BreakEventEditor(title: d.title, notes: "", start: t.0, end: t.1, shown: Binding(get: { open != nil }, set: { if !$0 { open = nil } }), allDay: d.from == nil, alarm: false, saved: { keep(d) }).ignoresSafeArea()
                }
            }
            #endif
        }
    }

    #if os(macOS)
    private static let did = "Sent"
    #else
    private static let did = "Added"
    #endif

    private static func times(_ d: HandDate) -> (Date, Date)? {
        guard let from = d.from else { return Today.date(d.day).map { ($0, $0) } }
        let e = d.end(from)
        guard let a = Today.moment("\(d.day) \(from)"), let b = Today.moment("\(e.0) \(e.1)") else { return nil }
        return (a, b)
    }

    private func keep(_ d: HandDate) { added = (added.components(separatedBy: "\n").filter { !$0.isEmpty }.suffix(200) + [d.id]).joined(separator: "\n") }

    private func hand(_ d: HandDate) {
        problem = ""
        if AMSPackingApp.testing { keep(d); return }
        #if os(iOS)
        open = d
        #else
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Notebook \(UUID().uuidString.prefix(8)).ics")
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.timeZone = TimeZone(identifier: "UTC"); f.dateFormat = "yyyyMMdd'T'HHmmss'Z'"
        if (try? Data(d.file(id: UUID().uuidString, stamp: f.string(from: Date())).utf8).write(to: url, options: .atomic)) != nil, NSWorkspace.shared.open(url) { keep(d) }
        else { problem = "The calendar entry could not be opened." }
        #endif
    }
}
