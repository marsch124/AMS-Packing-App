import SwiftUI
import PackingCore
import PackingLibrary
#if os(iOS)
import ContactsUI
#endif

// The emergency page (0.140, his pick 74): 112, his contacts, what a helper must know, and what is in the
// first aid kit. Everything is in his own library, so it opens without the internet. What is empty is not shown.

enum EmergencyLook {
    /// Under white words, day and night. Red is for the alarm alone.
    static let fill = Color(hex: 0xc4282e)
    static let tint = Color(light: 0xc4282e, dark: 0xff7a7e)
    static let number = "112"
    /// Gold and brown: violet is Charge, green is All Systems Go.
    static let medical = Color(light: 0x806200, dark: 0xe3bf4d), aid = Color(light: 0x7a4e2d, dark: 0xd0a27c)
}

/// While Edit holds something he has typed, what comes from outside (a label, a tapped reminder, a Shortcut) waits
/// until he has saved or cancelled: opening it would close the page and lose his words.
@MainActor
enum EmergencyHold {
    static var typing = false
    private static var waiting: [() -> Void] = []

    static func run(_ go: @escaping () -> Void) {
        guard typing else { go(); return }
        waiting.append(go)
        SaveNote.shared.show("Save or cancel first. Then it opens.", id: "emergency-waits", seconds: 5)
    }
    /// Edit has closed.
    static func release() {
        typing = false
        let all = waiting; waiting = []
        guard !all.isEmpty else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { for go in all { run(go) } }
    }
}

extension SyncWatch {
    /// Is iCloud still bringing his things to this device? Not looked yet counts as yes.
    @MainActor static func stillComing(_ model: LibraryModel, _ seen: Seen?) -> Bool {
        guard on(model) else { return false }
        guard let seen else { return true }
        guard seen.on else { return false }
        let light = SyncCheck.light(usesICloud: true, check: seen.check, now: seen.now, awake: awake)
        return light != .inSync && light != .off
    }
}

/// The door in Home's EDC frame: the whole word where it fits.
struct EmergencyDoor: View {
    @EnvironmentObject var model: LibraryModel
    @State private var open = false
    @State private var key = UUID()
    var body: some View {
        ViewThatFits(in: .horizontal) { button("Emergency"); button(EmergencyLook.number) }
            .sheet(isPresented: $open) { EmergencyScreen().environmentObject(model) }
            // A label scanned or a reminder tapped while it is up: Home closes it first, as every page over a tab.
            .onChange(of: open) { _, now in if now { RootPages.opened(key) { open = false } } else { RootPages.closed(key) } }
    }
    private func button(_ words: String) -> some View {
        Button(words) { open = true }
            .buttonStyle(SmallOutlineButtonStyle(tint: EmergencyLook.tint)).focusEffectDisabled()
            .accessibilityLabel("Emergency page").accessibilityIdentifier("edc-emergency")
    }
}

struct EmergencyScreen: View {
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var editing = false
    @State private var abroad = false
    @State private var problem = ""
    @State private var paper: EDCPaper?
    @State private var seen: SyncWatch.Seen? = SyncWatch.last

    private struct Facts: Equatable { var info: EmergencyInfo; var aid: EmergencyAid? }

    var body: some View {
        let facts = Facts(info: model.library.emergency(), aid: model.library.emergencyAid(today: Today.local))
        let red = EmergencyLook.tint
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Text("Emergency").font(.system(.title2, weight: .bold)).foregroundStyle(red)
                Spacer(minLength: 4)
                Button("Edit") { editing = true }
                    .buttonStyle(HeaderButtonStyle(tint: AppSection.home.color, filled: false)).focusEffectDisabled().accessibilityIdentifier("emergency-edit")
                Button("Done") { dismiss() }
                    .buttonStyle(HeaderButtonStyle(tint: AppSection.home.color)).focusEffectDisabled()
                    .keyboardShortcut(.cancelAction).commandS { dismiss() }.accessibilityIdentifier("emergency-done")
            }
            .padding(16)
            KeyboardAwayScroll {
                VStack(alignment: .leading, spacing: 10) {
                    big
                    if !problem.isEmpty {
                        Text(problem).font(.system(.subheadline, weight: .semibold)).foregroundStyle(red).accessibilityIdentifier("emergency-problem")
                    }
                    Button { abroad = true } label: { Text("In another language") }
                        .buttonStyle(SmallOutlineButtonStyle(tint: AppSection.home.color)).focusEffectDisabled().accessibilityIdentifier("emergency-abroad")
                    if !facts.info.contacts.isEmpty {
                        heading("Call for me", AppSection.home.color)
                        EDCCardsBox {
                            ForEach(Array(facts.info.contacts.enumerated()), id: \.element.id) { n, c in
                                contact(c, n)
                                if n < facts.info.contacts.count - 1 { Theme.line.frame(height: 1) }
                            }
                        }
                    }
                    if !facts.info.medical.isEmpty {
                        heading("Allergies and medicines", EmergencyLook.medical)
                        EDCCardsBox {
                            Text(facts.info.medical).font(.system(.body)).foregroundStyle(Theme.ink).textSelection(.enabled)
                                .fixedSize(horizontal: false, vertical: true).padding(.vertical, 6).accessibilityIdentifier("emergency-medical")
                        }
                    }
                    if let aid = facts.aid {
                        heading(aid.title, EmergencyLook.aid).accessibilityIdentifier("emergency-aid")
                        EDCCardsBox {
                            if !aid.place.isEmpty {
                                Text(aid.place).font(.system(.footnote, weight: .semibold)).foregroundStyle(Theme.muted).padding(.vertical, 4)
                            }
                            ForEach(Array(aid.things.enumerated()), id: \.offset) { n, t in
                                Text(t).font(.system(.callout)).foregroundStyle(Theme.ink).padding(.vertical, 3).accessibilityIdentifier("emergency-aid-\(n)")
                            }
                            if !aid.gone.isEmpty {
                                Text("\(aid.gone) Press Edit to choose another.").font(.system(.callout, weight: .semibold)).foregroundStyle(EDCLook.care)
                                    .fixedSize(horizontal: false, vertical: true).padding(.vertical, 5).accessibilityIdentifier("emergency-aid-gone")
                            } else if aid.things.isEmpty { Text("Nothing is written in it yet.").font(.system(.callout)).foregroundStyle(Theme.muted).padding(.vertical, 4) }
                        }
                    }
                    if facts.info.isEmpty || facts.aid?.gone.isEmpty == false, SyncWatch.stillComing(model, seen) {
                        Text("iCloud is still working. What you wrote on your other device may not be here yet: wait before you write it again.")
                            .font(.system(.footnote, weight: .semibold)).foregroundStyle(EDCLook.care).fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("emergency-still-coming")
                    }
                    if facts.info.isEmpty {
                        Text("Press Edit to add who to call, allergies and medicines, and your first aid kit.")
                            .font(.system(.callout)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true).accessibilityIdentifier("emergency-empty")
                    } else {
                        EDCPaperButtons(paper: paper, needs: "", id: "emergency").padding(.top, 4)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .task { if SyncWatch.on(model) { await SyncWatch.keepLooking(model) { seen = $0 } } }
        .onChange(of: facts, initial: true) { _, f in paper = EDCPaper.make("Emergency", EmergencyScreen.pages(f)) }
        .sheet(isPresented: $editing) { EmergencyEditScreen().environmentObject(model) }
        .sheet(isPresented: $abroad) { EmergencyAbroadScreen().environmentObject(model) }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("emergency-page")
        #if os(macOS)
        .frame(minWidth: 480, minHeight: 560)
        #endif
    }

    private func heading(_ s: String, _ tint: Color) -> some View { Text(s).font(.system(.headline)).foregroundStyle(tint).padding(.top, 2) }

    /// On the iPhone the system asks before it calls.
    @ViewBuilder private var big: some View {
        let words = VStack(spacing: 0) {
            Text(EmergencyLook.number).font(.system(size: 54, weight: .heavy))
            #if os(iOS)
            Text("Tap to call").font(.system(.callout, weight: .semibold))
            #else
            Text("Call it from your phone").font(.system(.callout, weight: .semibold))
            #endif
        }
        .foregroundStyle(.white).padding(.vertical, 8).frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 14).fill(EmergencyLook.fill)).contentShape(Rectangle())
        #if os(iOS)
        Button { call(EmergencyLook.number) } label: { words }
            .buttonStyle(.plain).accessibilityLabel("Call 112").accessibilityIdentifier("emergency-112")
        #else
        words.accessibilityElement(children: .combine).accessibilityIdentifier("emergency-112")
        #endif
    }

    @ViewBuilder private func contact(_ c: EmergencyContact, _ n: Int) -> some View {
        let words = HStack(spacing: 8) {
            Text(c.name).font(.system(.body, weight: .medium)).foregroundStyle(Theme.ink).multilineTextAlignment(.leading)
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 0) {
                Text(c.phone).font(.system(.body, weight: .semibold)).foregroundStyle(AppSection.home.color).multilineTextAlignment(.trailing)
                if !c.dialWords.isEmpty { Text(c.dialWords).font(.system(.footnote)).foregroundStyle(Theme.muted) }
            }
        }
        .frame(minHeight: Metrics.row).contentShape(Rectangle())
        #if os(iOS)
        Button { call(c.dial) } label: { words }
            .buttonStyle(.plain).accessibilityLabel("Call \(c.name), \(c.dial)").accessibilityIdentifier("emergency-contact-\(n)")
        #else
        words.textSelection(.enabled).accessibilityElement(children: .combine).accessibilityIdentifier("emergency-contact-\(n)")
        #endif
    }

    private func call(_ number: String) {
        problem = ""
        guard let url = URL(string: "tel:\(number)") else { problem = "This number cannot be called: \(number)"; return }
        openURL(url) { ok in if !ok { problem = "This device cannot call. Call \(number) from a phone." } }
    }

    // MARK: On paper

    private static func pages(_ f: Facts) -> [AnyView] {
        // What is long goes on: the first aid kit in columns of its own page when it does not fit beside the rest.
        let lines = f.info.medical.split(whereSeparator: \.isNewline).reduce(0) { $0 + 1 + $1.count / 70 }
        let used = 190 + f.info.contacts.count * 26 + lines * 18
        // A name with "broken" or an old date beside it takes two lines: never cut off.
        let long = f.aid?.things.filter { $0.count > 45 }.count ?? 0
        let rows = ((f.aid?.things.count ?? 0) + 1) / 2 + long
        let fits = f.aid == nil || used + 70 + rows * 18 < 700
        var out = [AnyView(EmergencyPaper(info: f.info, aid: fits ? f.aid : nil, top: true))]
        if !fits, let aid = f.aid {
            let each = long > 0 ? 36 : 72, n = max(1, (aid.things.count + each - 1) / each)
            for k in 0..<n {
                let some = Array(aid.things.dropFirst(k * each).prefix(each))
                out.append(AnyView(EmergencyPaper(info: EmergencyInfo(), aid: EmergencyAid(name: aid.name, place: aid.place, things: some), top: false)))
            }
        }
        return out
    }
}

private struct EmergencyPaper: View {
    let info: EmergencyInfo
    let aid: EmergencyAid?
    let top: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if top {
                HStack(alignment: .center) {
                    Text("Emergency").font(.system(size: 28, weight: .bold)).foregroundStyle(EDCInk.red)
                    Spacer()
                    Text(EmergencyLook.number).font(.system(size: 44, weight: .heavy)).foregroundStyle(.white)
                        .padding(.horizontal, 22).padding(.vertical, 6).background(RoundedRectangle(cornerRadius: 12).fill(EDCInk.red))
                }
            }
            if !info.contacts.isEmpty {
                part("Call for me") {
                    ForEach(info.contacts) { c in
                        HStack { Text(c.name); Spacer(); Text(c.phone).fontWeight(.bold) }.font(.system(size: 15)).lineLimit(1).minimumScaleFactor(0.6)
                    }
                }
            }
            if !info.medical.isEmpty {
                part("Allergies and medicines") { Text(info.medical).font(.system(size: 14)).minimumScaleFactor(0.4) }
            }
            if let aid {
                part(aid.title) {
                    if !aid.gone.isEmpty { Text(aid.gone).font(.system(size: 12)) }
                    if !aid.place.isEmpty { Text(aid.place).font(.system(size: 11, weight: .semibold)).foregroundStyle(EDCInk.grey) }
                    let half = (aid.things.count + 1) / 2
                    HStack(alignment: .top, spacing: 20) {
                        ForEach(0..<2, id: \.self) { side in
                            VStack(alignment: .leading, spacing: 4) {
                                let some = Array(side == 0 ? aid.things.prefix(half) : aid.things.dropFirst(half))
                                ForEach(some.indices, id: \.self) { n in Text(some[n]).font(.system(size: 12)).lineLimit(2).minimumScaleFactor(0.6).fixedSize(horizontal: false, vertical: true) }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(EDCInk.ink)
        .padding(40)
        .frame(width: EDCSheet.page.width, height: EDCSheet.page.height, alignment: .topLeading)
    }

    private func part<C: View>(_ title: String, @ViewBuilder _ c: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.system(size: 13, weight: .bold)).foregroundStyle(EDCInk.grey)
            c()
            EDCInk.line.frame(height: 1).padding(.top, 4)
        }
    }
}

// MARK: - Edit

struct EmergencyEditScreen: View {
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    @State private var typed = EmergencyInfo()
    @State private var opened: EmergencyInfo?
    @State private var problem = ""
    @State private var choosing = false
    @State private var picking = false
    @State private var carried: ReorderDrag?
    @State private var heights: [String: CGFloat] = [:]
    @FocusState private var focus: String?

    private var changed: Bool { opened != nil && typed != opened }

    var body: some View {
        let blue = AppSection.home.color
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Button("Cancel") { dismiss() }
                    .buttonStyle(BarCancelStyle(tint: blue)).focusEffectDisabled().keyboardShortcut(.cancelAction).accessibilityIdentifier("emergency-cancel")
                Spacer()
                Text("Emergency").font(.system(.headline)).foregroundStyle(Theme.ink)
                Spacer()
                Button("Save") { save() }
                    .buttonStyle(HeaderButtonStyle(tint: blue)).focusEffectDisabled().commandS { save() }.accessibilityIdentifier("emergency-save")
            }
            .needsLine($problem, typed: typed, id: "emergency-needs")
            .padding(16)
            KeyboardAwayScroll {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Call for me").font(.system(.headline)).foregroundStyle(blue)
                    ForEach(Array(typed.contacts.enumerated()), id: \.element.id) { n, c in
                        row(n, c.id)
                        if !c.dialWords.isEmpty {
                            Text(c.dialWords).font(.system(.footnote)).foregroundStyle(Theme.muted)
                                .frame(maxWidth: .infinity, alignment: .trailing).accessibilityIdentifier("emergency-dials-\(n)")
                        }
                    }
                    HStack(spacing: 8) {
                        Button("Type a contact") {
                            let c = EmergencyContact(); typed.contacts.append(c); focus = c.id
                        }
                        .buttonStyle(SmallOutlineButtonStyle(tint: blue)).focusEffectDisabled().accessibilityIdentifier("emergency-type")
                        #if os(iOS)
                        Button("From Contacts") { picking = true }
                            .buttonStyle(SmallOutlineButtonStyle(tint: blue)).focusEffectDisabled().accessibilityIdentifier("emergency-pick")
                        #endif
                    }
                    Text("Allergies and medicines").font(.system(.headline)).foregroundStyle(EmergencyLook.medical).padding(.top, 6)
                    TextEditor(text: $typed.medical).font(.system(.body)).scrollContentBackground(.hidden)
                        .frame(height: 96).padding(6)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Theme.card))
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.line, lineWidth: 1))
                        .accessibilityIdentifier("emergency-medical-text")
                    Text("First aid kit").font(.system(.headline)).foregroundStyle(EmergencyLook.aid).padding(.top, 6)
                    HStack(spacing: 8) {
                        Text(aidName).font(.system(.callout)).foregroundStyle(typed.aid.isEmpty ? Theme.muted : Theme.ink).lineLimit(2)
                            .accessibilityIdentifier("emergency-aid-name")
                        Spacer(minLength: 8)
                        if !typed.aid.isEmpty {
                            Button("None") { typed.aid = "" }
                                .buttonStyle(SmallOutlineButtonStyle(tint: Theme.muted)).focusEffectDisabled().accessibilityIdentifier("emergency-aid-none")
                        }
                        Button("Choose") { choosing = true }
                            .buttonStyle(SmallOutlineButtonStyle(tint: EmergencyLook.aid)).focusEffectDisabled().accessibilityIdentifier("emergency-aid-choose")
                    }
                    Text("What you leave empty is not shown. It all stays in your own iCloud.")
                        .font(.system(.footnote)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true).padding(.top, 6)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .onAppear { if opened == nil { typed = model.library.emergency(); opened = typed } }
        .asksBeforeDiscarding(changed) { dismiss() }
        .onChange(of: changed) { _, now in EmergencyHold.typing = now }
        .onDisappear { EmergencyHold.release() }
        .sheet(isPresented: $choosing) { EmergencyAidPicker { typed.aid = $0 }.environmentObject(model) }
        #if os(iOS)
        .background { ContactPick(shown: $picking) { name, phone in typed.contacts.append(EmergencyContact(name: name, phone: phone)) } }
        #else
        .frame(minWidth: 480, minHeight: 560)
        #endif
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("emergency-edit-page")
    }

    private var aidName: String {
        guard !typed.aid.isEmpty else { return "None chosen" }
        guard let it = model.library.items.first(where: { $0.id == typed.aid }) else { return "The one you chose is not in the app any more. Choose another." }
        return it.retired || Library.isGone(it) ? "\(it.name) is not in use any more. Choose another." : it.name
    }

    private func row(_ n: Int, _ id: String) -> some View {
        HStack(spacing: 4) {
            if typed.contacts.count > 1 {
                ReorderGrip(id: "emergency-grip-\(n)", label: "Move \(typed.contacts[n].name)", key: id, step: (heights[id] ?? Metrics.tap) + 8,
                            drag: $carried, canMove: { can(id, $0) }, move: { move(id, $0) })
                    .padding(.leading, -8)
            }
            field("Name", id, \.name, "emergency-name-\(n)").focused($focus, equals: id)
            field("Phone", id, \.phone, "emergency-phone-\(n)")
                #if os(iOS)
                .keyboardType(.phonePad)
                #endif
            if ReorderArrows.shown {
                EDCEditScreen.arrow("M6 14l6-6 6 6", "Move up", on: can(id, -1)) { move(id, -1) }
                EDCEditScreen.arrow("M6 10l6 6 6-6", "Move down", on: can(id, 1)) { move(id, 1) }
            }
            EDCEditScreen.arrow("M7 7L17 17M17 7L7 17", "Remove \(typed.contacts[n].name)", on: true) { typed.contacts.removeAll { $0.id == id } }
                .accessibilityIdentifier("emergency-remove-\(n)")
        }
        .reorderStep(id, into: $heights)
        .reorderLift(carried, key: id, tint: AppSection.home.color)
    }

    private func field(_ prompt: String, _ id: String, _ part: WritableKeyPath<EmergencyContact, String>, _ name: String) -> some View {
        TextField(prompt, text: Binding(get: { typed.contacts.first { $0.id == id }?[keyPath: part] ?? "" },
                                        set: { v in if let k = typed.contacts.firstIndex(where: { $0.id == id }) { typed.contacts[k][keyPath: part] = v } }))
            .textFieldStyle(.plain).font(.system(.body)).foregroundStyle(Theme.ink).autocorrectionDisabled()
            .padding(.horizontal, 10).frame(minHeight: Metrics.tap)
            .background(RoundedRectangle(cornerRadius: 8).fill(Theme.card))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.line, lineWidth: 1))
            .accessibilityIdentifier(name)
    }

    private func can(_ id: String, _ by: Int) -> Bool { typed.contacts.firstIndex { $0.id == id }.map { typed.contacts.indices.contains($0 + by) } ?? false }
    private func move(_ id: String, _ by: Int) {
        guard can(id, by), let n = typed.contacts.firstIndex(where: { $0.id == id }) else { return }
        typed.contacts.swapAt(n, n + by)
    }

    private func save() {
        guard changed, let opened else { dismiss(); return }
        var said = ""
        let kept = model.change(named: "Edit Emergency") { said = $0.saveEmergency(typed, opened: opened) }
        if said.isEmpty, kept { dismiss() } else { problem = said.isEmpty ? "Not saved. Try again." : said }
    }
}

/// Which thing or pouch is the first aid kit.
private struct EmergencyAidPicker: View {
    let pick: (String) -> Void
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    var body: some View {
        let found = model.library.emergencyAidChoices(matching: query)
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("First aid kit").font(.system(.title3, weight: .bold)).foregroundStyle(EmergencyLook.aid)
                Spacer()
                Button("Cancel") { dismiss() }
                    .buttonStyle(BarCancelStyle(tint: AppSection.home.color)).focusEffectDisabled().keyboardShortcut(.cancelAction).accessibilityIdentifier("emergency-aid-cancel")
            }
            TextField("Find one of your things", text: $query).textFieldStyle(.plain).font(.system(.body)).foregroundStyle(Theme.ink)
                .clearButton($query, id: "emergency-aid-search")
                .padding(.horizontal, 10).frame(minHeight: Metrics.tap)
                .background(RoundedRectangle(cornerRadius: 10).fill(Theme.card))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.line, lineWidth: 1))
            ScrollView {
                LazyVStack(spacing: 0) {
                    if found.isEmpty {
                        Text(query.isEmpty ? "Type its name." : "No thing of yours is called that.").font(.system(.callout)).foregroundStyle(Theme.muted)
                            .frame(maxWidth: .infinity, minHeight: Metrics.row, alignment: .leading)
                    }
                    ForEach(Array(found.enumerated()), id: \.element.id) { n, it in
                        Button { pick(it.id); dismiss() } label: {
                            HStack(spacing: 8) {
                                if let p = model.library.edcPouch(id: it.id) { IconMark(path: EDCLook.icon(p.icon), size: 20).foregroundStyle(EDCLook.tint(p.colour)) }
                                Text(it.name).font(.system(.body)).foregroundStyle(Theme.ink).lineLimit(1)
                                Spacer(minLength: 0)
                            }
                            .frame(minHeight: Metrics.row).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain).focusEffectDisabled()
                        .overlay(alignment: .bottom) { Theme.line.frame(height: 1) }
                        .accessibilityIdentifier("emergency-aid-pick-\(n)")
                    }
                }
            }
            .scrollDismissesKeyboard(.immediately)
        }
        .padding(16)
        .background(Theme.bg.ignoresSafeArea())
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 480)
        #endif
    }
}

#if os(iOS)
/// The system's own contact page: it runs outside the app, which gets only the one number he taps. No permission is asked.
private struct ContactPick: UIViewControllerRepresentable {
    @Binding var shown: Bool
    let picked: (String, String) -> Void

    func makeUIViewController(context: Context) -> UIViewController { UIViewController() }
    func makeCoordinator() -> Coordinator { Coordinator(self) }
    func updateUIViewController(_ host: UIViewController, context: Context) {
        context.coordinator.owner = self
        guard shown, host.presentedViewController == nil else { return }
        let c = CNContactPickerViewController()
        c.delegate = context.coordinator
        c.displayedPropertyKeys = [CNContactPhoneNumbersKey]
        c.predicateForEnablingContact = NSPredicate(format: "phoneNumbers.@count > 0")
        // One number: a tap on the name takes it. Several: he taps the one he means.
        c.predicateForSelectionOfContact = NSPredicate(format: "phoneNumbers.@count == 1")
        DispatchQueue.main.async { host.present(c, animated: true) }
    }

    final class Coordinator: NSObject, CNContactPickerDelegate {
        var owner: ContactPick
        init(_ owner: ContactPick) { self.owner = owner }
        private func name(_ c: CNContact) -> String { CNContactFormatter.string(from: c, style: .fullName) ?? "" }
        func contactPickerDidCancel(_ picker: CNContactPickerViewController) { owner.shown = false }
        func contactPicker(_ picker: CNContactPickerViewController, didSelect contact: CNContact) {
            owner.shown = false
            owner.picked(name(contact), contact.phoneNumbers.first?.value.stringValue ?? "")
        }
        func contactPicker(_ picker: CNContactPickerViewController, didSelect property: CNContactProperty) {
            owner.shown = false
            owner.picked(name(property.contact), (property.value as? CNPhoneNumber)?.stringValue ?? "")
        }
    }
}
#endif
