import SwiftUI
import PackingCore
import PackingLibrary

// The care of all pouches on one page, and care day (0.140, his picks 40 and 41); on a thing's page how to do
// its care, its date and when it was done (39, 44, 45).

/// On Home's EDC frame, beside Charge tonight; not there while nothing in the pouches has care or a date.
struct EDCCareDoor: View {
    let press: () -> Void
    @EnvironmentObject var model: LibraryModel
    var body: some View {
        let all = model.library.edcAllCare(today: Today.local)
        if !all.isEmpty {
            // Things, as the pouches count them; one with two tasks is one.
            let due = Set(all.filter(\.due).map(\.item.id)).count
            Button(action: press) { HStack(spacing: 4) { EDCBadge(kind: .care, size: 20).frame(height: EDCLook.pill); Text(due == 0 ? "Care" : "Care: \(due)") } }
                .buttonStyle(SmallOutlineButtonStyle(tint: due == 0 ? EDCLook.go : EDCLook.care)).focusEffectDisabled()
                .accessibilityLabel(due == 0 ? "All care, nothing due" : "All care, \(due) due")
                .accessibilityIdentifier("edc-all-care")
        }
    }
}

struct EDCCareScreen: View {
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    @State private var thing: Opened?
    @State private var dating: Opened?
    private struct Opened: Identifiable { let id: String }

    var body: some View {
        let today = Today.local
        let all = model.library.edcAllCare(today: today)
        let isDay = model.library.edcCareDay(onOrAfter: today) == today
        let until = addDays(today, 91)
        let due = all.filter(\.due), never = all.filter { $0.next.isEmpty }
        let coming = all.filter { !$0.due && !$0.next.isEmpty }
        let soon = isDay ? coming.filter { $0.next < until } : [], later = isDay ? coming.filter { $0.next >= until } : coming
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                EDCBadge(kind: .care, size: 28)
                Text("All care").font(.system(.title2, weight: .bold)).foregroundStyle(EDCLook.care).lineLimit(1).accessibilityIdentifier("edc-care-title")
                Spacer(minLength: 4)
                Button("Done") { dismiss() }.buttonStyle(HeaderButtonStyle(tint: EDCLook.careFill)).focusEffectDisabled()
                    .keyboardShortcut(.cancelAction).commandS { dismiss() }.accessibilityIdentifier("edc-care-close")
            }
            .padding(16)
            KeyboardAwayScroll {
                VStack(alignment: .leading, spacing: 8) {
                    if isDay {
                        Text("Today is care day.").font(.system(.body, weight: .semibold)).foregroundStyle(EDCLook.care).accessibilityIdentifier("edc-care-today")
                    }
                    if all.isEmpty { quiet("Nothing in your pouches has care or a date.") }
                    else if due.isEmpty && soon.isEmpty { quiet("Nothing is due.") }
                    part("Due now", due, all)
                    part("Before the next care day, \(Library.dayWords(until))", soon, all)
                    part(isDay ? "Later" : "Coming", later, all)
                    part("Not done yet, so no day is known", never, all)
                    Text("Care day").font(.system(.headline)).foregroundStyle(EDCLook.care).padding(.top, 6)
                    EDCCareDayPart().environmentObject(model).padding(.vertical, 8).edcCard()
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .sheet(item: $thing) { EDCThingScreen(thingId: $0.id).environmentObject(model) }
        .background { Color.clear.sheet(item: $dating) { EDCDateScreen(thingId: $0.id).environmentObject(model) } }
        .accessibilityElement(children: .contain).accessibilityIdentifier("edc-care-page")
        #if os(macOS)
        .frame(minWidth: 500, minHeight: 480)
        #endif
    }

    private func quiet(_ w: String) -> some View {
        Text(w).font(.system(.callout)).foregroundStyle(Theme.muted).frame(minHeight: Metrics.row).accessibilityIdentifier("edc-care-none")
    }

    @ViewBuilder private func part(_ title: String, _ rows: [EDCCareEntry], _ all: [EDCCareEntry]) -> some View {
        if !rows.isEmpty {
            Text(title).font(.system(.headline)).foregroundStyle(EDCLook.care).fixedSize(horizontal: false, vertical: true)
            VStack(spacing: 0) {
                ForEach(rows) { e in
                    row(e, all.firstIndex { $0.id == e.id } ?? 0)
                    if e.id != rows.last?.id { Theme.line.frame(height: 1) }
                }
            }
            .edcCard(10)
        }
    }

    private func row(_ e: EDCCareEntry, _ n: Int) -> some View {
        HStack(spacing: 8) {
            Button { thing = Opened(id: e.item.id) } label: {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 5) {
                        Text(e.item.name).font(.system(.body, weight: .medium)).foregroundStyle(Theme.ink)
                        ForEach(e.pouches) { p in IconMark(path: EDCLook.icon(p.icon), size: 16).foregroundStyle(EDCLook.tint(p.colour)).accessibilityLabel(p.short) }
                    }
                    Text(e.next.isEmpty ? e.what : "\(e.what)\(e.task == nil ? "" : ",") \(Library.dayWords(e.next))")
                        .font(.system(.footnote, weight: e.due ? .semibold : .regular)).foregroundStyle(e.due ? EDCLook.care : Theme.muted)
                }
                .multilineTextAlignment(.leading).padding(.vertical, 3)
                .frame(maxWidth: .infinity, minHeight: Metrics.row + 4, alignment: .leading).contentShape(Rectangle())
            }
            .buttonStyle(.plain).focusEffectDisabled().accessibilityIdentifier("edc-allcare-\(n)")
            if let task = e.task {
                Button("Done today") { model.change(named: "Care of \(e.item.name)") { $0.edcCareDone(thingId: e.item.id, tasks: [task], today: Today.local) } }
                    .buttonStyle(SmallOutlineButtonStyle(tint: EDCLook.care)).focusEffectDisabled().accessibilityIdentifier("edc-allcare-done-\(n)")
            } else {
                Button("New date") { dating = Opened(id: e.item.id) }
                    .buttonStyle(SmallOutlineButtonStyle(tint: EDCLook.care)).focusEffectDisabled().accessibilityIdentifier("edc-allcare-date-\(n)")
            }
        }
    }
}

// MARK: - Care day (41)

struct EDCCareDayPart: View {
    @EnvironmentObject var model: LibraryModel
    @ObservedObject private var reminder = EDCCareDay.shared
    @State private var blocked = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        let next = model.library.edcCareDay(onOrAfter: Today.local), on = !next.isEmpty
        VStack(alignment: .leading, spacing: 6) {
            Toggle(isOn: Binding(get: { on }, set: { want in
                let first = Library.careSundays(today: Today.local).first ?? ""
                model.change(named: "Care day") { $0.setEDCCareDay(want ? first : "") }
                #if os(iOS)
                if want { Task { blocked = !(await PackingReminders.shared.askToShow()); reminder.reschedule(model.library) } } else { blocked = false }
                #endif
            })) {
                Text("One Sunday every three months").font(.system(.body, weight: .semibold)).foregroundStyle(Theme.ink)
            }
            .tint(EDCLook.careFill).accessibilityIdentifier("edc-careday")
            if on {
                HStack(spacing: 6) {
                    Text("Next").font(.system(.callout)).foregroundStyle(Theme.ink)
                    Menu {
                        ForEach(Library.careSundays(today: Today.local), id: \.self) { d in Button(Library.dayWords(d)) { model.change(named: "Care day") { $0.setEDCCareDay(d) } } }
                    } label: {
                        HStack(spacing: 3) {
                            Text("Sunday \(Library.dayWords(next))").font(.system(.callout, weight: .semibold))
                            IconMark(path: "M6 9l6 6 6-6", size: 13, weight: 2.4)
                        }
                        .foregroundStyle(EDCLook.care).frame(minHeight: Metrics.compact).contentShape(Rectangle())
                    }
                    .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden).fixedSize().accessibilityIdentifier("edc-careday-next")
                }
                let words = model.library.edcCareNotice(day: next)
                Text(words.isEmpty ? "Nothing to do that day so far." : "That day: \(words)").font(.system(.footnote, weight: .semibold)).foregroundStyle(EDCLook.care)
                    .fixedSize(horizontal: false, vertical: true).accessibilityIdentifier("edc-careday-words")
            }
            Text("That day this page shows everything due until the next care day, and the iPhone reminds you once, at \(EDCCareDay.time).")
                .font(.system(.footnote)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
            if on, blocked || reminder.failed {
                Text(blocked ? "This iPhone does not allow the app to remind you. Allow it in the iPhone\u{2019}s Settings, under Notifications." : "The iPhone did not take the reminder. Switch it off and on again.")
                    .font(.system(.footnote, weight: .semibold)).foregroundStyle(EDCLook.alarm).fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("edc-careday-refused")
            }
        }
        #if os(iOS)
        .task { await lookUp() }
        .onChange(of: scenePhase) { _, phase in if phase == .active { Task { await lookUp() } } }
        #endif
    }
    #if os(iOS)
    private func lookUp() async {
        // Switched on from the Mac: this iPhone was never asked. Asked here once, then planned.
        if !model.library.edcCareDay(onOrAfter: Today.local).isEmpty, await PackingReminders.shared.permission() == .notAskedYet {
            if await PackingReminders.shared.askToShow() { reminder.reschedule(model.library) }
        }
        blocked = await PackingReminders.shared.permission() != .allowed
    }
    #endif
}

// MARK: - On a thing's page (39, 44, 45)

/// Inside the care field, under its tasks: how to do it, its date, and every day it was done.
struct EDCCareMore: View {
    let thing: Item
    let tasks: Bool
    @EnvironmentObject var model: LibraryModel
    @State private var steps = false
    @State private var dating = false
    @State private var allDays = false

    var body: some View {
        let list = Library.careSteps(thing), past = Library.datePast(thing, today: Today.local), soon = !Library.dateSoon(thing, today: Today.local).isEmpty
        let days = Library.careHistory(thing)
        if tasks || !list.isEmpty {
            line("How to do it", list.isEmpty ? "Not written yet" : "", false, "Write how to do its care", "edc-steps-edit") { steps = true }
            ForEach(Array(list.enumerated()), id: \.offset) { n, s in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text("\(n + 1)").font(.system(.footnote, weight: .bold)).foregroundStyle(.white).frame(width: 20, height: 20).background(Circle().fill(EDCLook.careFill))
                    Text(s).font(.system(.callout)).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true)
                }
                .padding(.vertical, 4).accessibilityElement(children: .combine).accessibilityIdentifier("edc-step-\(n)")
            }
        }
        line("Best before", isYMD(thing.expiry) ? Library.dayWords(thing.expiry) + (past ? ", over" : "") : "No date", past || soon, "Set its date", "edc-date-edit") { dating = true }
        if !days.isEmpty {
            Theme.line.frame(height: 1)
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text("Done on").font(.system(.callout)).foregroundStyle(Theme.ink)
                    Spacer()
                    if days.count > 3 {
                        Button(allDays ? "Fewer" : "All \(days.count)") { allDays.toggle() }.buttonStyle(SmallOutlineButtonStyle(tint: EDCLook.care)).focusEffectDisabled()
                            .accessibilityIdentifier("edc-history-all")
                    }
                }
                .frame(minHeight: Metrics.compact)
                ForEach(Array((allDays ? days : Array(days.prefix(3))).enumerated()), id: \.offset) { n, d in
                    HStack(spacing: 8) {
                        Text(Library.dayWords(d.day)).monospacedDigit(); Spacer(minLength: 8); Text(d.what).lineLimit(1)
                    }
                    .font(.system(.footnote)).foregroundStyle(Theme.muted)
                    .accessibilityElement(children: .combine).accessibilityIdentifier("edc-history-\(n)")
                }
            }
            .padding(.vertical, 6)
        }
        Color.clear.frame(height: 0)
            .sheet(isPresented: $steps) { EDCStepsEdit(thingId: thing.id).environmentObject(model) }
            .background { Color.clear.sheet(isPresented: $dating) { EDCDateScreen(thingId: thing.id).environmentObject(model) } }
    }

    private func line(_ what: String, _ value: String, _ strong: Bool, _ label: String, _ id: String, _ press: @escaping () -> Void) -> some View {
        HStack(spacing: 8) {
            Text(what).font(.system(.callout)).foregroundStyle(Theme.ink)
            Spacer(minLength: 8)
            Text(value).font(.system(.footnote, weight: strong ? .semibold : .regular)).foregroundStyle(strong ? EDCLook.care : Theme.muted)
                .accessibilityIdentifier("\(id)-value")
            EDCIconButton(path: EDCMark.pen, label: label, id: id, tint: EDCLook.care, press: press)
        }
        .frame(minHeight: Metrics.row)
        .overlay(alignment: .top) { Theme.line.frame(height: 1) }
    }
}

/// How to do the care: one step a line.
struct EDCStepsEdit: View {
    let thingId: String
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var start: String?
    @State private var problem = ""
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            EDCEditBar(title: "How to do the care", id: "edc-steps", tint: EDCLook.care, fill: EDCLook.careFill, cancel: { dismiss() }, save: save)
                .needsLine($problem, typed: text, id: "edc-steps-problem")
            Text("One step on each line.").font(.system(.footnote)).foregroundStyle(Theme.muted)
            TextEditor(text: $text).font(.system(.body)).scrollContentBackground(.hidden)
                .padding(8).background(RoundedRectangle(cornerRadius: 10).fill(Theme.card))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.line, lineWidth: 1))
                .accessibilityIdentifier("edc-steps-text")
        }
        .padding(16).background(Theme.bg.ignoresSafeArea())
        .onAppear {
            guard start == nil, let it = model.library.items.first(where: { $0.id == thingId }) else { return }
            text = Library.careSteps(it).joined(separator: "\n"); start = text
        }
        .asksBeforeDiscarding(start != nil && text != start) { dismiss() }
        #if os(macOS)
        .frame(minWidth: 440, minHeight: 380)
        #endif
    }
    private func save() {
        guard text != start else { dismiss(); return }
        if model.change(named: "How to do the care", { _ = $0.updateThing(id: thingId) { Library.setCareSteps(&$0, text: text) } }) { dismiss() }
        else { problem = "Not saved. Try again." }
    }
}
