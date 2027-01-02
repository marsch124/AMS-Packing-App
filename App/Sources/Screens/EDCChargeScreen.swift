import SwiftUI
import PackingCore
import PackingLibrary

// The batteries of the EDC pouches (0.139, his picks 1, 2, 3, 6, 7, 9, 10): Charge tonight from Home, a battery's
// part on a thing's page, and the evening reminder.

/// On Home's EDC frame, beside its heading; not there when no pouch holds a battery.
struct EDCChargeDoor: View {
    let press: () -> Void
    @EnvironmentObject var model: LibraryModel
    var body: some View {
        let all = model.library.edcBatteries(today: Today.local)
        if !all.isEmpty {
            let left = all.filter { !$0.charged }.count
            ViewThatFits(in: .horizontal) {
                button(left == 0 ? "All charged" : "Charge tonight: \(left)", left)
                button(left == 0 ? "Charged" : "Charge: \(left)", left)
            }
        }
    }
    private func button(_ words: String, _ left: Int) -> some View {
        Button(action: press) {
            HStack(spacing: 4) { EDCBadge(kind: .charge, size: 20).frame(height: EDCLook.pill); Text(words) }
        }
        .buttonStyle(SmallOutlineButtonStyle(tint: left == 0 ? EDCLook.go : EDCLook.charge)).focusEffectDisabled()
        .accessibilityIdentifier("edc-charge-tonight")
    }
}

/// Every battery of the pouches that is not charged, each once. A tick there is a tick in the pouches.
struct EDCChargeScreen: View {
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    /// Charged already when the page opened: listed last. One ticked here keeps its place, to be unticked.
    @State private var done: Set<String>?
    @State private var thing: Opened?
    @State private var minute = Date()
    private struct Opened: Identifiable { let id: String }

    var body: some View {
        let _ = minute
        let all = model.library.edcBatteries(today: Today.local)
        let before = done ?? Set(all.filter(\.charged).map(\.id))
        let charged = all.filter { $0.charged && before.contains($0.id) }
        // The place of one ticked here must not jump: it was resting until a moment ago.
        let open = all.filter { !($0.charged && before.contains($0.id)) }
        let resting = open.filter { rested.contains($0.id) || $0.resting }
        let tonight = open.filter { b in !resting.contains { $0.id == b.id } }
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                EDCBadge(kind: .charge, size: 28)
                Text("Charge tonight").font(.system(.title2, weight: .bold)).foregroundStyle(EDCLook.charge)
                    .lineLimit(1).minimumScaleFactor(0.7).accessibilityIdentifier("edc-charge-title")
                Spacer(minLength: 4)
                Button("Done") { dismiss() }
                    .buttonStyle(HeaderButtonStyle(tint: EDCLook.chargeFill)).focusEffectDisabled()
                    .keyboardShortcut(.cancelAction).commandS { dismiss() }
                    .accessibilityIdentifier("edc-charge-done")
            }
            .padding(16)
            KeyboardAwayScroll {
                VStack(alignment: .leading, spacing: 8) {
                    if all.isEmpty { quiet("No battery in your pouches.") }
                    else if all.allSatisfy(\.charged) { quiet("Every battery is charged.") }
                    if !tonight.isEmpty { list(tonight, all) }
                    if !resting.isEmpty {
                        heading("Resting: not charged for three months")
                        list(resting, all)
                    }
                    if !charged.isEmpty {
                        heading("Charged")
                        list(charged, all)
                    }
                    if !all.isEmpty {
                        Text("A tick here is a tick in every pouch that holds it. It clears itself after 6 hours; the day it was charged stays.")
                            .font(.system(.footnote)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
                    }
                    #if os(iOS)
                    heading("Evening reminder").padding(.top, 6)
                    EDCReminderPart().environmentObject(model)
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: 1))
                    #endif
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .onAppear {
            guard done == nil else { return }
            done = Set(all.filter(\.charged).map(\.id)); rested = Set(all.filter(\.resting).map(\.id))
        }
        .onReceive(Timer.publish(every: 60, on: .main, in: .common).autoconnect()) { minute = $0 }
        .sheet(item: $thing) { EDCThingScreen(thingId: $0.id).environmentObject(model) }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("edc-charge-page")
        #if os(macOS)
        .frame(minWidth: 480, minHeight: 460)
        #endif
    }
    @State private var rested: Set<String> = []

    private func quiet(_ words: String) -> some View {
        Text(words).font(.system(.callout)).foregroundStyle(Theme.muted).frame(minHeight: Metrics.row).accessibilityIdentifier("edc-charge-none")
    }
    private func heading(_ words: String) -> some View {
        Text(words).font(.system(.headline)).foregroundStyle(EDCLook.charge).fixedSize(horizontal: false, vertical: true)
    }

    private func list(_ rows: [EDCBattery], _ all: [EDCBattery]) -> some View {
        VStack(spacing: 0) {
            ForEach(rows) { b in
                row(b, all.firstIndex { $0.id == b.id } ?? 0)
                if b.id != rows.last?.id { Theme.line.frame(height: 1).padding(.leading, 36) }
            }
        }
        .padding(.horizontal, 10)
        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: 1))
    }

    private func row(_ b: EDCBattery, _ n: Int) -> some View {
        let cable = Library.edcCable(b.item), lasts = Library.edcLasts(b.item)
        let when = Library.chargedWords(b.item, today: Today.local)
        return HStack(spacing: 8) {
            Button {
                model.change(named: b.charged ? "Not charged" : "Charged") { $0.setEDCChargedEverywhere(thingId: b.id, !b.charged, today: Today.local) }
            } label: {
                TickCircle(on: b.charged, tint: EDCLook.chargeFill).scaleEffect(1.15)
                    .frame(width: 28).frame(minHeight: Metrics.row + 4).contentShape(Rectangle())
            }
            .buttonStyle(.plain).focusEffectDisabled()
            .accessibilityIdentifier("edc-tonight-\(n)")
            .accessibilityLabel(b.charged ? "\(b.item.name), charged" : "\(b.item.name), not charged")
            .accessibilityAddTraits(b.charged ? .isSelected : [])
            Button { thing = Opened(id: b.id) } label: {
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(b.item.name).font(.system(.body, weight: .medium)).foregroundStyle(Theme.ink)
                        Text(b.pouches.map(\.short).joined(separator: ", ")).font(.system(.footnote)).foregroundStyle(Theme.muted)
                        if !when.isEmpty || !lasts.isEmpty {
                            Text([when, lasts.isEmpty ? "" : "lasts about \(lasts)"].filter { !$0.isEmpty }.joined(separator: " \u{00B7} "))
                                .font(.system(.footnote)).foregroundStyle(Theme.muted)
                        }
                    }
                    .multilineTextAlignment(.leading)
                    Spacer(minLength: 8)
                    if !cable.isEmpty {
                        HStack(spacing: 4) {
                            IconMark(path: EDCMark.cable, size: 18)
                            Text(cable).font(.system(.footnote, weight: .semibold)).multilineTextAlignment(.trailing)
                        }
                        .foregroundStyle(Theme.ink)
                    }
                }
                .padding(.vertical, 3)
                .frame(minHeight: Metrics.row + 4).contentShape(Rectangle())
            }
            .buttonStyle(.plain).focusEffectDisabled()
            .accessibilityIdentifier("edc-tonight-thing-\(n)")
        }
    }
}

// MARK: - On a thing's page

struct EDCBatteryPart: View {
    let thing: Item
    let edit: () -> Void

    var body: some View {
        let days = Library.chargeDays(thing), last = Library.chargedWords(thing, today: Today.local)
        let cable = Library.edcCable(thing), lasts = Library.edcLasts(thing)
        HStack {
            Text("Battery").font(.system(.headline)).foregroundStyle(EDCLook.charge).padding(.top, 4)
            Spacer()
            EDCIconButton(path: EDCMark.pen, label: "Which cable, and how long it lasts", id: "edc-battery-edit", tint: EDCLook.charge, press: edit)
        }
        VStack(alignment: .leading, spacing: 0) {
            line("Last charged", last.isEmpty ? "Not known yet" : String(last.dropFirst("Charged ".count)), "edc-battery-last")
            if Library.isResting(thing, today: Today.local) { note("Resting: not charged for three months.", EDCLook.charge, "edc-battery-resting") }
            line("Cable", cable.isEmpty ? "Not set" : cable, "edc-battery-cable")
            line("Lasts about", lasts.isEmpty ? "Not set" : lasts, "edc-battery-lasts")
            line("Charged on", days.isEmpty ? "Counted from now on" : "\(days.count) \(days.count == 1 ? "day" : "days") since \(Library.dayWords(days[0]))", "edc-battery-count")
            if days.count >= Library.edcOldFrom { note("Getting old: it may not last as long as it did.", Theme.muted, "edc-battery-old") }
        }
        .padding(.horizontal, 12).padding(.vertical, 6).frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: 1))
    }

    private func line(_ what: String, _ value: String, _ id: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(what).font(.system(.callout)).foregroundStyle(Theme.ink)
            Spacer(minLength: 8)
            Text(value).font(.system(.footnote)).foregroundStyle(Theme.muted).multilineTextAlignment(.trailing)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine).accessibilityIdentifier(id)
    }
    private func note(_ words: String, _ tint: Color, _ id: String) -> some View {
        Text(words).font(.system(.footnote, weight: .semibold)).foregroundStyle(tint).fixedSize(horizontal: false, vertical: true)
            .padding(.vertical, 3).accessibilityIdentifier(id)
    }
}

/// Which cable (picked, not typed) and how long it lasts (his own words).
struct EDCBatteryEditScreen: View {
    let thingId: String
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    private static let other = "Other"
    @State private var pick = ""
    @State private var own = ""
    @State private var lasts = ""
    /// The cable and the note as the page opened.
    @State private var start: [String]?
    @State private var problem = ""

    private var cable: String { pick == Self.other ? jsTrim(own) : pick }
    private var changed: Bool { start.map { $0 != [cable, jsTrim(lasts)] || (pick == Self.other && cable.isEmpty) } ?? false }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Button("Cancel") { dismiss() }
                    .buttonStyle(BarCancelStyle(tint: EDCLook.charge)).focusEffectDisabled()
                    .keyboardShortcut(.cancelAction).accessibilityIdentifier("edc-battery-cancel")
                Spacer()
                Text("Battery").font(.system(.headline)).foregroundStyle(Theme.ink)
                Spacer()
                Button("Save") { save() }
                    .buttonStyle(HeaderButtonStyle(tint: EDCLook.chargeFill)).focusEffectDisabled()
                    .commandS { save() }.accessibilityIdentifier("edc-battery-save")
            }
            .needsLine($problem, typed: [pick, own, lasts], id: "edc-battery-problem")
            Text("Which cable").font(.system(.headline)).foregroundStyle(EDCLook.charge)
            FlowRow(spacing: 6) {
                ForEach(Array((["Not set"] + Library.edcCables + [Self.other]).enumerated()), id: \.offset) { n, c in
                    let value = n == 0 ? "" : c, on = pick == value
                    Button { pick = value } label: {
                        Text(c).font(.system(.callout, weight: on ? .semibold : .regular))
                            .foregroundStyle(on ? .white : Theme.ink)
                            .padding(.horizontal, 10).frame(minHeight: Metrics.chip)
                            .background(Capsule().fill(on ? EDCLook.chargeFill : Theme.card))
                            .overlay(Capsule().stroke(on ? EDCLook.chargeFill : Theme.line, lineWidth: 1))
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain).focusEffectDisabled()
                    .accessibilityAddTraits(on ? .isSelected : [])
                    .accessibilityIdentifier("edc-cable-\(n)")
                }
            }
            if pick == Self.other { field("Which one", $own, "edc-cable-own") }
            Text("Lasts about").font(.system(.headline)).foregroundStyle(EDCLook.charge).padding(.top, 4)
            field("For example: 3 days", $lasts, "edc-lasts")
            Spacer(minLength: 0)
        }
        .padding(16)
        .background(Theme.bg.ignoresSafeArea())
        .onAppear {
            guard start == nil, let it = model.library.items.first(where: { $0.id == thingId }) else { return }
            let now = Library.edcCable(it)
            if now.isEmpty || Library.edcCables.contains(now) { pick = now } else { pick = Self.other; own = now }
            lasts = Library.edcLasts(it); start = [now, lasts]
        }
        .asksBeforeDiscarding(changed) { dismiss() }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("edc-battery-page")
        #if os(macOS)
        .frame(minWidth: 440, minHeight: 300)
        #endif
    }

    private func field(_ prompt: String, _ text: Binding<String>, _ id: String) -> some View {
        TextField(prompt, text: text).textFieldStyle(.plain)
            .font(.system(.body)).foregroundStyle(Theme.ink)
            .padding(.horizontal, 10).frame(minHeight: Metrics.tap)
            .background(RoundedRectangle(cornerRadius: 8).fill(Theme.card))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.line, lineWidth: 1))
            .accessibilityIdentifier(id)
    }

    /// Only what he changed goes in: the other device may have written the rest meanwhile.
    private func save() {
        if pick == Self.other, cable.isEmpty { problem = "Type which cable, or pick another one."; return }
        guard let start, changed else { dismiss(); return }
        let cable = cable, lasts = jsTrim(lasts)
        let kept = model.change(named: "Battery") {
            _ = $0.updateThing(id: thingId) { it in
                if cable != start[0] { Library.setCable(&it, cable) }
                if lasts != start[1] { Library.setLasts(&it, lasts) }
            }
        }
        if kept { dismiss() } else { problem = "Not saved. Try again." }
    }
}

// MARK: - The evening reminder

#if os(iOS)
/// Off until he switches it on; the time and the number of days are this iPhone's own.
struct EDCReminderPart: View {
    @EnvironmentObject var model: LibraryModel
    @ObservedObject private var evening = EDCReminder.shared
    @AppStorage(EDCReminder.onKey) private var on = false
    @AppStorage(EDCReminder.timeKey) private var time = EDCReminder.defaultTime
    @AppStorage(EDCReminder.daysKey) private var days = EDCReminder.defaultDays
    @State private var blocked = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Toggle(isOn: Binding(get: { on }, set: { want in
                Task {
                    let ok = want ? await PackingReminders.shared.askToShow() : false
                    on = want && ok; blocked = want && !ok
                    evening.reschedule(model.library)
                }
            })) {
                Text("Remind me to charge").font(.system(.body, weight: .semibold)).foregroundStyle(Theme.ink)
            }
            .tint(AppSection.events.color)
            .accessibilityIdentifier("edc-reminder")
            if on {
                HStack(spacing: 6) {
                    Text("At").font(.system(.callout)).foregroundStyle(Theme.ink)
                    DatePicker("", selection: Binding(get: { LeaveTimes.date(time) }, set: { time = LeaveTimes.words($0) }), displayedComponents: .hourAndMinute)
                        .labelsHidden().datePickerStyle(.compact).fixedSize()
                        .accessibilityIdentifier("edc-reminder-time")
                    Spacer(minLength: 4)
                    Text("Not charged for").font(.system(.callout)).foregroundStyle(Theme.ink)
                    Menu {
                        ForEach(EDCReminder.dayChoices, id: \.self) { n in Button(Self.words(n)) { days = n } }
                    } label: {
                        HStack(spacing: 3) {
                            Text(Self.words(days)).font(.system(.callout, weight: .semibold))
                            IconMark(path: "M6 9l6 6 6-6", size: 13, weight: 2.4)
                        }
                        .foregroundStyle(EDCLook.charge).frame(minHeight: Metrics.compact).contentShape(Rectangle())
                    }
                    .accessibilityIdentifier("edc-reminder-days")
                }
                let next = EDCReminder.plan(model.library, time: time, days: days).first
                Text(next.map { "Next: \(CountdownCard.shortDay($0.day)) \(time) \u{00B7} \($0.words)" } ?? "Nothing to charge in the next 14 evenings.")
                    .font(.system(.footnote, weight: .semibold)).foregroundStyle(EDCLook.charge).fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("edc-reminder-next")
            }
            Text("On this iPhone, every evening on which a battery was not ticked charged for that long, or never was. It stops once you tick it. Open the app at least every two weeks, or the reminders stop.")
                .font(.system(.footnote)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
            if blocked || evening.failed {
                Text(blocked ? "This iPhone does not allow the app to remind you. Allow it in the iPhone\u{2019}s Settings, under Notifications."
                             : "The iPhone did not take the reminder. Switch it off and on again.")
                    .font(.system(.footnote, weight: .semibold)).foregroundStyle(EDCLook.alarm).fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("edc-reminder-refused")
            }
        }
        .task { await lookUp() }
        .onChange(of: scenePhase) { _, phase in if phase == .active { Task { await lookUp() } } }
        .onChange(of: [time, "\(days)"]) { _, _ in evening.reschedule(model.library) }
    }

    private static func words(_ n: Int) -> String { n == 1 ? "1 day" : "\(n) days" }
    private func lookUp() async {
        var now = await PackingReminders.shared.permission()
        // On, yet never asked: an iPhone set up from a backup.
        if on, now == .notAskedYet {
            _ = await PackingReminders.shared.askToShow()
            now = await PackingReminders.shared.permission()
            evening.reschedule(model.library)
        }
        blocked = on && now == .refused
    }
}
#endif

// MARK: - In Settings

/// The EDC pouches' choices of this device: the evening reminder (iPhone) and the sound of All Systems Go.
struct EDCSettingsCard: View {
    @EnvironmentObject var model: LibraryModel
    @AppStorage(GoSound.key) private var sound = GoSound.rising.rawValue

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("EDC pouches").font(.system(.headline)).foregroundStyle(AppSection.home.color)
            #if os(iOS)
            EDCReminderPart().environmentObject(model)
            Theme.line.frame(height: 1).padding(.vertical, 2)
            #endif
            Text("Sound of All Systems Go").font(.system(.body, weight: .semibold)).foregroundStyle(Theme.ink)
            Text("Tap one to hear it. The last one you tap is used on this device.").font(.system(.footnote)).foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
            FlowRow(spacing: 6) {
                ForEach(GoSound.allCases) { s in
                    let on = sound == s.rawValue
                    Button { sound = s.rawValue; GoSound.play(s) } label: {
                        Text(s.title).font(.system(.footnote, weight: .semibold))
                            .foregroundStyle(on ? .white : Theme.ink)
                            .padding(.horizontal, 10).frame(minHeight: Metrics.chip)
                            .background(Capsule().fill(on ? EDCLook.goFill : Theme.bg))
                            .overlay(Capsule().stroke(on ? EDCLook.goFill : Theme.line, lineWidth: 1))
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain).focusEffectDisabled()
                    .accessibilityAddTraits(on ? .isSelected : [])
                    .accessibilityIdentifier("edc-sound-\(s.rawValue)")
                }
            }
            #if os(macOS)
            Text("The evening reminder to charge is on the iPhone.").font(.system(.footnote)).foregroundStyle(Theme.muted)
            #endif
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: 1))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("settings-edc-card")
    }
}
