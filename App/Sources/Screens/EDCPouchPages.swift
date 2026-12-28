import SwiftUI
import PackingCore
import PackingLibrary

// The pages behind a pouch's More (0.140, his picks 29, 34, 36 and 47): its weight, the pouch itself, what he
// did not need for a year, and its wish list.

// MARK: - Weight (34)

struct EDCWeightScreen: View {
    let pouchId: String
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    @State private var thing: Opened?
    private struct Opened: Identifiable { let id: String }
    var body: some View {
        let p = model.library.edcPouch(id: pouchId), tint = EDCLook.tint(p?.colour ?? "")
        let w = model.library.edcWeight(id: pouchId, today: Today.local)
        VStack(spacing: 0) {
            EDCDoneBar(title: "Weight of \(p?.name ?? "")", id: "edc-weight", tint: tint, fill: EDCScreen.fill(p?.colour ?? "")) { dismiss() }
            KeyboardAwayScroll {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(w.known.isEmpty ? "Not known yet" : KitDashboard.kilos(w.total)).font(.system(.title, weight: .bold)).foregroundStyle(Theme.ink)
                            .accessibilityIdentifier("edc-weight-total")
                        if !w.unknown.isEmpty, !w.known.isEmpty { Text("without \(w.unknown.count) that \(w.unknown.count == 1 ? "has" : "have") no weight").font(.system(.footnote)).foregroundStyle(Theme.muted) }
                    }
                    if !w.known.isEmpty {
                        VStack(spacing: 0) { ForEach(Array(w.known.enumerated()), id: \.element.id) { n, l in row(l.item, KitDashboard.kilos(l.grams), n) } }.edcCard()
                    }
                    if !w.unknown.isEmpty {
                        Text("No weight yet").font(.system(.headline)).foregroundStyle(tint).padding(.top, 4)
                        VStack(spacing: 0) { ForEach(Array(w.unknown.enumerated()), id: \.element.id) { n, it in row(it, "", w.known.count + n) } }.edcCard()
                        Text("Tap one to write its weight.").font(.system(.footnote)).foregroundStyle(Theme.muted)
                    }
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .sheet(item: $thing) { ThingEditor(itemId: $0.id).environmentObject(model) }
        .accessibilityElement(children: .contain).accessibilityIdentifier("edc-weight-page")
        #if os(macOS)
        .frame(minWidth: 440, minHeight: 460)
        #endif
    }
    private func row(_ it: Item, _ grams: String, _ n: Int) -> some View {
        Button { thing = Opened(id: it.id) } label: {
            HStack(spacing: 8) {
                Text(it.id == pouchId ? "The pouch itself" : it.name).font(.system(.body)).foregroundStyle(Theme.ink).lineLimit(1)
                Spacer(minLength: 8)
                Text(grams).font(.system(.callout).monospacedDigit()).foregroundStyle(Theme.muted)
                IconMark(path: EDCMark.chevron, size: 14).foregroundStyle(Theme.faint)
            }
            .frame(minHeight: Metrics.row).contentShape(Rectangle())
        }
        .buttonStyle(.plain).focusEffectDisabled().accessibilityIdentifier("edc-weight-\(n)")
        .overlay(alignment: .bottom) { Theme.line.frame(height: 1) }
    }
}

// MARK: - The pouch itself (36)

/// What the pouch is: the same facts as on its page in Your things and in AMS Inventory.
struct EDCPouchCard: View {
    let pouchId: String
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    /// Brand, size, weight, price, currency, shop.
    @State private var facts = Array(repeating: "", count: 6)
    @State private var start: [String]?
    @State private var problem = ""

    var body: some View {
        let p = model.library.edcPouch(id: pouchId), tint = EDCLook.tint(p?.colour ?? "")
        VStack(spacing: 0) {
            EDCEditBar(title: "The pouch itself", id: "edc-pouch", tint: tint, fill: EDCScreen.fill(p?.colour ?? ""), cancel: { dismiss() }, save: save)
                .needsLine($problem, typed: facts, id: "edc-pouch-problem").padding(16)
            KeyboardAwayScroll {
                VStack(alignment: .leading, spacing: 8) {
                    line("Brand", 0, "edc-pouch-brand")
                    line("Size", 1, "edc-pouch-size", "For example: 18 \u{00D7} 12 cm")
                    line("Weight", 2, "edc-pouch-weight", "Grams")
                    HStack(spacing: 8) {
                        line("Price", 3, "edc-pouch-price")
                        Menu {
                            ForEach(CURRENCIES, id: \.self) { c in Button(c) { facts[4] = c } }
                        } label: {
                            HStack(spacing: 3) { Text(facts[4].isEmpty ? "SEK" : facts[4]).font(.system(.callout, weight: .semibold)); IconMark(path: "M6 9l6 6 6-6", size: 13, weight: 2.4) }
                                .foregroundStyle(tint).frame(minHeight: Metrics.tap).contentShape(Rectangle())
                        }
                        .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden).fixedSize().accessibilityIdentifier("edc-pouch-currency")
                    }
                    line("Shop", 5, "edc-pouch-shop")
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .onAppear {
            guard start == nil, let it = model.library.items.first(where: { $0.id == pouchId }) else { return }
            facts = [it.manufacturer, it.size, amountText(it.weight), amountText(it.price), it.currency, Library.shop(it)]; start = facts
        }
        .asksBeforeDiscarding(start != nil && facts != start) { dismiss() }
        .accessibilityElement(children: .contain).accessibilityIdentifier("edc-pouch-page")
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 320)
        #endif
    }

    private func line(_ what: String, _ n: Int, _ id: String, _ prompt: String = "") -> some View {
        HStack(spacing: 8) {
            Text(what).font(.system(.callout)).foregroundStyle(Theme.ink).frame(width: 58, alignment: .leading)
            EDCField(prompt: prompt, text: $facts[n], id: id)
                #if os(iOS)
                .keyboardType(n == 2 || n == 3 ? .decimalPad : .default)
                #endif
        }
    }

    /// Only what he changed: the other device may have written the rest meanwhile.
    private func save() {
        guard let start, facts != start else { dismiss(); return }
        func number(_ s: String) -> Double? { jsTrim(s).isEmpty ? 0 : readAmount(s) }
        guard let grams = number(facts[2]) else { problem = "The weight must be a number of grams, like 250."; return }
        guard let price = number(facts[3]) else { problem = "The price must be a number, like 250."; return }
        let f = facts.map { jsTrim($0) }
        let kept = model.change(named: "The pouch itself") {
            _ = $0.updateThing(id: pouchId) { it in
                if f[0] != start[0] { it.manufacturer = f[0] }
                if f[1] != start[1] { it.size = f[1] }
                if f[2] != start[2] { it.weight = grams }
                if f[3] != start[3] { it.price = price }
                if f[4] != start[4] { it.currency = f[4] }
                if f[5] != start[5] { Library.setShop(&it, f[5]) }
            }
        }
        if kept { dismiss() } else { problem = "Not saved. Try again." }
    }
}

// MARK: - Not needed for a year? (29)

struct EDCNotNeededScreen: View {
    let pouchId: String
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        let p = model.library.edcPouch(id: pouchId), tint = EDCLook.tint(p?.colour ?? "")
        let list = model.library.edcNotNeeded(id: pouchId, today: Today.local), since = model.library.edcCountedSince(id: pouchId)
        VStack(spacing: 0) {
            EDCDoneBar(title: "Not needed for a year?", id: "edc-year", tint: tint, fill: EDCScreen.fill(p?.colour ?? "")) { dismiss() }
            KeyboardAwayScroll {
                VStack(alignment: .leading, spacing: 8) {
                    if list.isEmpty {
                        Text(since.isEmpty ? "Counting starts with your next tick in this pouch." : "Nothing to ask. Counted since \(Library.dayWords(since)).")
                            .font(.system(.callout)).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("edc-year-none")
                    } else {
                        VStack(spacing: 0) {
                            ForEach(Array(list.enumerated()), id: \.element.id) { n, it in
                                HStack(spacing: 8) {
                                    Text(it.name).font(.system(.body)).foregroundStyle(Theme.ink).lineLimit(2)
                                    Spacer(minLength: 8)
                                    Button("Keep") { model.change(named: "Keep \(it.name)") { $0.keepInEDC(id: pouchId, thingId: it.id, today: Today.local) } }
                                        .buttonStyle(EDCEven(tint: tint)).focusEffectDisabled().frame(width: 84).accessibilityIdentifier("edc-year-keep-\(n)")
                                    Button("Take out") { model.change(named: "Take \(it.name) out") { $0.takeOutOfEDC(id: pouchId, thingId: it.id, today: Today.local) } }
                                        .buttonStyle(EDCEven(tint: tint)).focusEffectDisabled().frame(width: 84).accessibilityIdentifier("edc-year-out-\(n)")
                                }
                                .frame(minHeight: Metrics.row + 4)
                                .overlay(alignment: .bottom) { if n + 1 < list.count { Theme.line.frame(height: 1) } }
                            }
                        }
                        .edcCard()
                    }
                    Text("The app counts the ticks: a thing not ticked in this pouch for a year is named here, and on the pouch\u{2019}s page. Keep asks again in a year. Take out leaves the thing in Your things.")
                        .font(.system(.footnote)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .accessibilityElement(children: .contain).accessibilityIdentifier("edc-year-page")
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 340)
        #endif
    }
}

// MARK: - Wish list (47)

struct EDCWishScreen: View {
    let pouchId: String
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var editing: Edited?
    @State private var said = ""
    @State private var problem = ""
    private struct Edited: Identifiable { let wish: Library.EDCWish; var id: String { wish.id } }

    static func address(_ link: String) -> URL? {
        let t = jsTrim(link)
        guard !t.isEmpty, !t.contains(" ") else { return nil }
        let l = t.lowercased()
        guard let url = URL(string: l.hasPrefix("http://") || l.hasPrefix("https://") ? t : "https://\(t)"), url.host?.contains(".") == true else { return nil }
        return url
    }

    var body: some View {
        let p = model.library.edcPouch(id: pouchId), tint = EDCLook.tint(p?.colour ?? "")
        let list = model.library.edcWishes(id: pouchId)
        VStack(spacing: 0) {
            EDCDoneBar(title: "Wish list for \(p?.short ?? "")", id: "edc-wishes", tint: tint, fill: EDCScreen.fill(p?.colour ?? "")) { dismiss() }
            KeyboardAwayScroll {
                VStack(alignment: .leading, spacing: 8) {
                    if list.isEmpty { Text("Things you think about for this pouch. The check never asks for them.").font(.system(.callout)).foregroundStyle(Theme.muted) }
                    ForEach(Array(list.enumerated()), id: \.element.id) { n, w in row(w, n, tint) }
                    HStack {
                        if !said.isEmpty { Text(said).font(.system(.footnote, weight: .semibold)).foregroundStyle(EDCLook.go).accessibilityIdentifier("edc-wish-said") }
                        if !problem.isEmpty { Text(problem).font(.system(.footnote, weight: .semibold)).foregroundStyle(EDCLook.alarm).accessibilityIdentifier("edc-wish-problem") }
                        Spacer()
                        EDCIconButton(path: EDCMark.plus, label: "Add a wish", id: "edc-wish-add", tint: tint) { editing = Edited(wish: .init()) }
                    }
                    if !list.isEmpty {
                        Text("Bought makes it a thing in this pouch, with its words, photo and link.").font(.system(.footnote)).foregroundStyle(Theme.muted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .sheet(item: $editing) { EDCWishEdit(pouchId: pouchId, wish: $0.wish).environmentObject(model) }
        .accessibilityElement(children: .contain).accessibilityIdentifier("edc-wishes-page")
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 420)
        #endif
    }

    private func row(_ w: Library.EDCWish, _ n: Int, _ tint: Color) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Button { said = ""; problem = ""; editing = Edited(wish: w) } label: {
                HStack(alignment: .top, spacing: 8) {
                    if let photo = model.library.photos.first(where: { $0.id == w.photo }), let image = PhotoThumbs.image(photo, side: 60) {
                        Image(decorative: image, scale: 1).resizable().scaledToFill().frame(width: 52, height: 52).clipShape(RoundedRectangle(cornerRadius: 6))
                    }
                    VStack(alignment: .leading, spacing: 1) {
                        Text(w.name).font(.system(.body, weight: .medium)).foregroundStyle(Theme.ink)
                        if !w.words.isEmpty { Text(w.words).font(.system(.footnote)).foregroundStyle(Theme.muted) }
                    }
                    .multilineTextAlignment(.leading)
                    Spacer(minLength: 4)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain).focusEffectDisabled().accessibilityIdentifier("edc-wish-\(n)")
            VStack(alignment: .trailing, spacing: 6) {
                Button("Bought") {
                    problem = ""; said = ""
                    var wrong = ""
                    let kept = model.change(named: "Bought \(w.name)") { wrong = $0.buyWish(pouch: pouchId, wishId: w.id, today: Today.local) }
                    if !wrong.isEmpty { problem = wrong } else if !kept { problem = "Not saved. Try again." } else { said = "\(w.name) is in the pouch\u{2019}s list now." }
                }
                .buttonStyle(SmallOutlineButtonStyle(tint: tint)).focusEffectDisabled().accessibilityIdentifier("edc-wish-bought-\(n)")
                if let url = Self.address(w.link) {
                    Button("Open link") { openURL(url) }.buttonStyle(.plain).font(.system(.footnote, weight: .semibold)).foregroundStyle(AppSection.home.color)
                        .focusEffectDisabled().accessibilityIdentifier("edc-wish-link-\(n)")
                }
            }
        }
        .padding(.vertical, 8).edcCard(10)
    }
}

struct EDCWishEdit: View {
    let pouchId: String
    let wish: Library.EDCWish
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    @State private var draft = Library.EDCWish()
    @State private var loaded = false
    @State private var jpeg: Data?
    @State private var noPhoto = false
    @State private var problem = ""
    @State private var asking = false

    private var picture: CGImage? {
        if let jpeg { return CGImageSourceCreateWithData(jpeg as CFData, nil).flatMap { CGImageSourceCreateImageAtIndex($0, 0, nil) } }
        if noPhoto { return nil }
        return model.library.photos.first { $0.id == wish.photo }.flatMap { PhotoThumbs.image($0, side: 220) }
    }

    var body: some View {
        let p = model.library.edcPouch(id: pouchId), tint = EDCLook.tint(p?.colour ?? "")
        VStack(spacing: 0) {
            EDCEditBar(title: wish.id.isEmpty ? "New wish" : "Wish", id: "edc-wish", tint: tint, fill: EDCScreen.fill(p?.colour ?? ""), cancel: { dismiss() }, save: save)
                .needsLine($problem, typed: [draft.name, draft.words, draft.link], id: "edc-wish-needs").padding(16)
            KeyboardAwayScroll {
                VStack(alignment: .leading, spacing: 8) {
                    EDCField(prompt: "Name", text: $draft.name, id: "edc-wish-name")
                    TextField("Your words", text: $draft.words, axis: .vertical).textFieldStyle(.plain).lineLimit(3...8)
                        .font(.system(.body)).foregroundStyle(Theme.ink).padding(.horizontal, 10).padding(.vertical, 6)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Theme.card))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.line, lineWidth: 1))
                        .accessibilityIdentifier("edc-wish-words")
                    EDCField(prompt: "Link", text: $draft.link, id: "edc-wish-weblink")
                        #if os(iOS)
                        .keyboardType(.URL).textInputAutocapitalization(.never)
                        #endif
                        .autocorrectionDisabled()
                    if let picture {
                        Image(decorative: picture, scale: 1).resizable().scaledToFit().clipShape(RoundedRectangle(cornerRadius: 8)).frame(maxWidth: .infinity, maxHeight: 220)
                        Button("Remove the photo") { jpeg = nil; noPhoto = true }.buttonStyle(SmallOutlineButtonStyle(tint: Theme.muted)).focusEffectDisabled()
                            .accessibilityIdentifier("edc-wish-nophoto")
                    }
                    PhotoTakers(id: "edc-wish-photo", testTitle: "Photo of the wish", tint: tint) { if let d = $0 { jpeg = d; noPhoto = false } else { problem = "That is no picture the app can read." } }
                    if !wish.id.isEmpty { remove(tint).padding(.top, 10) }
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .onAppear { if !loaded { draft = wish; loaded = true } }
        .asksBeforeDiscarding(loaded && (draft != wish || jpeg != nil || noPhoto)) { dismiss() }
        .accessibilityElement(children: .contain).accessibilityIdentifier("edc-wish-page")
        #if os(macOS)
        .frame(minWidth: 440, minHeight: 460)
        #endif
    }

    @ViewBuilder private func remove(_ tint: Color) -> some View {
        if asking {
            VStack(alignment: .leading, spacing: 8) {
                Text("Remove this wish, with its photo?").font(.system(.callout, weight: .semibold)).foregroundStyle(Theme.ink)
                HStack(spacing: 8) {
                    Button("Keep it") { asking = false }.buttonStyle(EDCEven(tint: tint)).focusEffectDisabled()
                    Button("Remove") { if model.change(named: "Remove \(wish.name)", { $0.removeWish(pouch: pouchId, wishId: wish.id) }) { dismiss() } else { problem = "Not removed. Try again." } }
                        .buttonStyle(EDCEven(tint: AppSection.actions.color, filled: true)).focusEffectDisabled().accessibilityIdentifier("edc-wish-remove-yes")
                }
            }
            .padding(.vertical, 10).edcCard()
        } else { SmallDeleteButton(title: "Remove this wish", id: "edc-wish-remove") { asking = true } }
    }

    private func save() {
        var wrong = ""
        let kept = model.change(named: "Wish") { wrong = $0.saveWish(pouch: pouchId, draft, jpeg: jpeg, noPhoto: noPhoto) }
        if wrong.isEmpty, kept { dismiss() } else { problem = wrong.isEmpty ? "Not saved. Try again." : wrong }
    }
}
