import SwiftUI
import PackingCore
import PackingLibrary

// The rarer things of a pouch (0.140): on a trip, the card for lost and found, labels with a code, the
// pouch as a page, and the emergency page. All behind one door on its page.

enum EDCCardsPage: String, Identifiable, CaseIterable {
    case trip, card, labels, page, emergency
    var id: String { rawValue }
    var title: String {
        switch self {
        case .trip: return "Take it on a trip"
        case .card: return "Card for lost and found"
        case .labels: return "Labels with a code"
        case .page: return "Share as a page"
        case .emergency: return "Emergency page"
        }
    }
}

/// The five lines, for the pouch page's More.
struct EDCCardsItems: View {
    let open: (EDCCardsPage) -> Void
    var body: some View {
        ForEach(EDCCardsPage.allCases) { p in
            Button(p.title) { open(p) }.accessibilityIdentifier("edc-more-\(p.rawValue)")
        }
    }
}

extension View {
    /// The page a line of More opened.
    func edcCards(_ page: Binding<EDCCardsPage?>, pouchId: String, model: LibraryModel) -> some View {
        sheet(item: page) { p in
            Group {
                switch p {
                case .trip: EDCTripsScreen(pouchId: pouchId)
                case .card: EDCCardScreen(pouchId: pouchId)
                case .labels: EDCLabelsScreen(pouchId: pouchId)
                case .page: EDCPageScreen(pouchId: pouchId)
                case .emergency: EmergencyScreen()
                }
            }
            .environmentObject(model)
        }
    }
}

/// The door on the pouch's page: More, with its own sheet.
struct EDCCardsDoor: View {
    let pouchId: String
    let tint: Color
    @EnvironmentObject var model: LibraryModel
    @State private var page: EDCCardsPage?
    var body: some View {
        Menu { EDCCardsItems { page = $0 } } label: {
            HStack(spacing: 3) {
                Text("More").font(.system(.footnote, weight: .semibold))
                IconMark(path: "M6 9l6 6 6-6", size: 13, weight: 2.4)
            }
            .foregroundStyle(tint).padding(.horizontal, 10).padding(.vertical, 4)
            .background(Capsule().fill(tint.opacity(0.10))).overlay(Capsule().stroke(tint.opacity(0.6), lineWidth: 1))
            .frame(minHeight: Metrics.compact).contentShape(Rectangle())
        }
        .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden).fixedSize().focusEffectDisabled()
        .accessibilityIdentifier("edc-more")
        .edcCards($page, pouchId: pouchId, model: model)
    }
}

/// The frame all these pages share: title, Done, what is on it.
struct EDCCardsFrame<Content: View>: View {
    let title: String
    let tint: Color
    let id: String
    @ViewBuilder let content: () -> Content
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(title).font(.system(.title3, weight: .bold)).foregroundStyle(tint).lineLimit(1).minimumScaleFactor(0.7)
                Spacer()
                Button("Done") { dismiss() }
                    .buttonStyle(HeaderButtonStyle(tint: AppSection.home.color)).focusEffectDisabled()
                    .keyboardShortcut(.cancelAction).commandS { dismiss() }
                    .accessibilityIdentifier("\(id)-done")
            }
            .padding(16)
            KeyboardAwayScroll {
                VStack(alignment: .leading, spacing: 10) { content() }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16).padding(.bottom, 24)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("\(id)-page")
        #if os(macOS)
        .frame(minWidth: 500, minHeight: 640)
        #endif
    }
}

/// Rows in one card with a hairline between.
struct EDCCardsBox<Content: View>: View {
    @ViewBuilder let content: () -> Content
    var body: some View {
        VStack(alignment: .leading, spacing: 0) { content() }
            .padding(.horizontal, 12).padding(.vertical, 2).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: 1))
    }
}

// MARK: - 66. On a trip

struct EDCTripsScreen: View {
    let pouchId: String
    @EnvironmentObject var model: LibraryModel
    @State private var problem = ""

    var body: some View {
        let library = model.library, p = library.edcPouch(id: pouchId), trips = library.edcTrips(today: Today.local)
        EDCCardsFrame(title: "\(p?.name ?? "") on a trip", tint: EDCLook.tint(p?.colour ?? ""), id: "edc-trips") {
            Text(trips.isEmpty ? "No trip is coming up. Make one on Home first."
                               : "The pouch goes on the packing list as one line, without the things in it.")
                .font(.system(.footnote)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("edc-trips-help")
            if !trips.isEmpty {
                EDCCardsBox {
                    ForEach(Array(trips.enumerated()), id: \.element.id) { n, t in
                        row(t, n)
                        if n < trips.count - 1 { Theme.line.frame(height: 1) }
                    }
                }
            }
            if !problem.isEmpty {
                Text(problem).font(.system(.subheadline, weight: .semibold)).foregroundStyle(AppSection.actions.color).accessibilityIdentifier("edc-trips-problem")
            }
        }
    }

    private func row(_ t: TripEvent, _ n: Int) -> some View {
        let line = model.library.edcLine(tripId: t.id, pouchId: pouchId)
        let also = line.flatMap { model.library.edcLines(tripId: t.id, today: Today.local)[$0.id]?.alsoWords } ?? ""
        return HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 0) {
                Text(t.name).font(.system(.body, weight: .medium)).foregroundStyle(Theme.ink).lineLimit(2)
                if isYMD(t.startDate) { Text(Library.dayWords(t.startDate)).font(.system(.footnote)).foregroundStyle(Theme.muted) }
                if !also.isEmpty {
                    Text(also).font(.system(.footnote)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("edc-trips-\(n)-also")
                }
            }
            Spacer(minLength: 8)
            if let line {
                HStack(spacing: 3) {
                    if !isSetAside(line) { IconMark(path: EDCMark.tick, size: 15, weight: 2.6) }
                    Text(isSetAside(line) ? "On it, not this time" : "On the trip").font(.system(.footnote, weight: .semibold))
                }
                .foregroundStyle(isSetAside(line) ? Theme.muted : EDCLook.go)
                .accessibilityElement(children: .combine).accessibilityIdentifier("edc-trips-\(n)-on")
            } else {
                Button("Put on") {
                    var on = false
                    let name = model.library.edcPouch(id: pouchId)?.name ?? "pouch"
                    let kept = model.change(named: "Put \(name) on \(t.name)") { on = $0.addEDCToTrip(id: pouchId, tripId: t.id) }
                    problem = kept && on ? "" : "Not put on the trip. Try again."
                }
                .buttonStyle(HeaderButtonStyle(tint: AppSection.events.color)).focusEffectDisabled()
                .accessibilityLabel("Put on \(t.name)").accessibilityIdentifier("edc-trips-\(n)-add")
            }
        }
        .padding(.vertical, 5)
    }
}

/// Under a pouch's line on a trip: its icon, how it stands, and a tap that opens it. The tick above stays his.
struct EDCTripPart: View {
    let line: EDCTripLine
    let n: Int
    let open: () -> Void
    var body: some View {
        let tint = EDCLook.tint(line.pouch.colour), ready = line.status?.ready == true
        VStack(alignment: .leading, spacing: 0) {
            Button(action: open) {
                HStack(spacing: 5) {
                    IconMark(path: EDCLook.icon(line.pouch.icon), size: 20).foregroundStyle(tint)
                    if ready { IconMark(path: EDCMark.tick, size: 13, weight: 2.6).foregroundStyle(EDCLook.go) }
                    Text(line.status?.words ?? "Open the pouch").foregroundStyle(ready ? EDCLook.go : tint)
                    IconMark(path: EDCMark.chevron, size: 13, weight: 2.2).foregroundStyle(Theme.faint)
                }
                .font(.system(.footnote, weight: .semibold))
                .frame(minHeight: Metrics.chip).contentShape(Rectangle())
            }
            .buttonStyle(.plain).focusEffectDisabled()
            .accessibilityLabel("Open \(line.pouch.name), \(line.status?.words ?? "")")
            .accessibilityIdentifier("trip-line-\(n)-pouch")
            if !line.also.isEmpty {
                Text(line.alsoWords).font(.system(.footnote)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("trip-line-\(n)-pouch-also")
            }
            if !line.weightWords.isEmpty {
                Text(line.weightWords).font(.system(.footnote)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("trip-line-\(n)-pouch-weight")
            }
        }
        .padding(.leading, Metrics.mark + 8).padding(.bottom, 4)
        // The lazy list keeps a row's old face otherwise.
        .id("pouch|\(line.status?.words ?? "")|\(line.alsoWords)|\(line.weightWords)")
    }
}

/// Over a trip's open Add field, while nothing is typed: his pouches not on this trip yet.
struct EDCTripChips: View {
    let tripId: String
    @EnvironmentObject var model: LibraryModel
    var body: some View {
        let left = model.library.edcPouches().filter { model.library.edcLine(tripId: tripId, pouchId: $0.id) == nil }
        if !left.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(Array(left.enumerated()), id: \.element.id) { n, p in
                        let tint = EDCLook.tint(p.colour)
                        Button { model.change(named: "Add \(p.name)") { _ = $0.addEDCToTrip(id: p.id, tripId: tripId) } } label: {
                            HStack(spacing: 4) {
                                IconMark(path: EDCLook.icon(p.icon), size: 17)
                                Text(p.name).font(.system(.subheadline, weight: .semibold)).lineLimit(1)
                            }
                            .foregroundStyle(tint).padding(.horizontal, 10).frame(minHeight: Metrics.chip)
                            .background(Capsule().fill(tint.opacity(0.10))).overlay(Capsule().stroke(tint, lineWidth: 1))
                            .contentShape(Capsule())
                        }
                        .buttonStyle(.plain).focusEffectDisabled()
                        .accessibilityLabel("Add \(p.name)").accessibilityIdentifier("trip-add-pouch-\(n)")
                    }
                }
            }
        }
    }
}

// MARK: - 70. The card for lost and found

/// Which pouches go on the sheet: a tick for each.
private struct EDCPouchPicks: View {
    @Binding var chosen: Set<String>
    let id: String
    @EnvironmentObject var model: LibraryModel
    var body: some View {
        let all = model.library.edcPouches()
        EDCCardsBox {
            ForEach(Array(all.enumerated()), id: \.element.id) { n, p in
                let on = chosen.contains(p.id)
                Button { if on { chosen.remove(p.id) } else { chosen.insert(p.id) } } label: {
                    HStack(spacing: 8) {
                        TickCircle(on: on, tint: AppSection.home.color)
                        IconMark(path: EDCLook.icon(p.icon), size: 20).foregroundStyle(EDCLook.tint(p.colour))
                        Text(p.name).font(.system(.callout)).foregroundStyle(Theme.ink).lineLimit(1)
                        Spacer(minLength: 0)
                    }
                    .frame(minHeight: Metrics.line + 2).contentShape(Rectangle())
                }
                .buttonStyle(.plain).focusEffectDisabled()
                .accessibilityAddTraits(on ? .isSelected : []).accessibilityIdentifier("\(id)-pouch-\(n)")
            }
        }
    }
}

/// A choice among a few, side by side.
private struct EDCChoice: View {
    let title: String
    let on: Bool
    let id: String
    let press: () -> Void
    var body: some View {
        let tint = AppSection.home.color
        Button(action: press) {
            Text(title).font(.system(.footnote, weight: .semibold)).multilineTextAlignment(.center)
                .foregroundStyle(on ? .white : tint)
                .padding(.horizontal, 12).padding(.vertical, 5)
                .background(RoundedRectangle(cornerRadius: 10).fill(on ? tint : tint.opacity(0.10)))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(tint.opacity(0.6), lineWidth: 1))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain).focusEffectDisabled()
        .accessibilityAddTraits(on ? .isSelected : []).accessibilityIdentifier(id)
    }
}

struct EDCCardScreen: View {
    let pouchId: String
    @EnvironmentObject var model: LibraryModel
    /// Which languages, on this device.
    @AppStorage("ams.edc.card.languages") private var languagesRaw = "english,swedish,spanish"
    @State private var chosen: Set<String> = []
    @State private var paper: EDCPaper?
    @State private var details = false

    private struct Facts: Equatable { var pouches: [EDCPouch]; var languages: [EDCCardLanguage]; var name: String; var phone: String; var mail: String }

    var body: some View {
        let desk = model.library.deskDetails(), languages = EDCCardLanguage.picked(languagesRaw)
        let facts = Facts(pouches: model.library.edcPouches().filter { chosen.contains($0.id) }, languages: languages,
                          name: model.library.deskName(), phone: desk.phone, mail: desk.email)
        let needs = facts.phone.isEmpty ? "Type your phone number first: press Edit." : chosen.isEmpty ? "Tick a pouch first."
            : languages.isEmpty ? "Pick a language first." : ""
        EDCCardsFrame(title: "Card for lost and found", tint: AppSection.home.color, id: "edc-card") {
            EDCCardsBox {
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(facts.name.isEmpty ? "No name yet" : facts.name).font(.system(.callout, weight: .semibold)).foregroundStyle(Theme.ink)
                        Text([facts.phone, facts.mail].filter { !$0.isEmpty }.joined(separator: "\n")).font(.system(.footnote)).foregroundStyle(Theme.muted)
                            .opacity(facts.phone.isEmpty && facts.mail.isEmpty ? 0 : 1)
                        if facts.phone.isEmpty { Text("No phone number yet").font(.system(.footnote, weight: .semibold)).foregroundStyle(EDCLook.care) }
                    }
                    Spacer(minLength: 8)
                    Button("Edit") { details = true }
                        .buttonStyle(SmallOutlineButtonStyle(tint: AppSection.home.color)).focusEffectDisabled()
                        .accessibilityIdentifier("edc-card-details")
                }
                .padding(.vertical, 5)
            }
            Text("The same details as for the lost-luggage desk. They stay in your own iCloud.")
                .font(.system(.footnote)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                ForEach(EDCCardLanguage.allCases) { l in
                    EDCChoice(title: l.title, on: languages.contains(l), id: "edc-card-\(l.rawValue)") {
                        languagesRaw = EDCCardLanguage.allCases.filter { languages.contains($0) != ($0 == l) }.map(\.rawValue).joined(separator: ",")
                    }
                }
            }
            EDCPouchPicks(chosen: $chosen, id: "edc-card")
            EDCPaperButtons(paper: paper, needs: needs, id: "edc-card")
            if let paper { EDCPaperView(paper: paper, label: "The sheet with the cards", id: "edc-card-sheet") }
        }
        .onAppear { if chosen.isEmpty { chosen = [pouchId] } }
        .onChange(of: facts, initial: true) { _, f in
            paper = f.pouches.isEmpty || f.phone.isEmpty || f.languages.isEmpty ? nil : EDCPaper.make("Lost and found cards", EDCCardScreen.pages(f))
        }
        .sheet(isPresented: $details) { DeskDetailsScreen(focus: .phone).environmentObject(model) }
    }

    private static func pages(_ f: Facts) -> [AnyView] {
        let sheet = EDCSheet(mm: EDCSheet.card)
        return sheet.pages(f.pouches).map { some in
            AnyView(EDCCutSheet(sheet: sheet, pieces: some.map { AnyView(card($0, f)) }))
        }
    }

    private static func card(_ p: EDCPouch, _ f: Facts) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                IconMark(path: EDCLook.icon(p.icon), size: 22).foregroundStyle(EDCScreen.fill(p.colour))
                Text(p.name).font(.system(size: 12, weight: .bold)).foregroundStyle(EDCInk.ink).lineLimit(1).minimumScaleFactor(0.6)
            }
            Spacer(minLength: 4)
            ForEach(f.languages) { l in
                Text(l.words).font(.system(size: 10.5, weight: .semibold)).foregroundStyle(EDCInk.ink).lineLimit(1).minimumScaleFactor(0.7).padding(.bottom, 2)
            }
            Spacer(minLength: 4)
            if !f.name.isEmpty { Text(f.name).font(.system(size: 11)).foregroundStyle(EDCInk.ink).lineLimit(1).minimumScaleFactor(0.6) }
            Text(f.phone).font(.system(size: 17, weight: .bold)).foregroundStyle(EDCInk.ink).lineLimit(1).minimumScaleFactor(0.5)
            if !f.mail.isEmpty { Text(f.mail).font(.system(size: 10.5)).foregroundStyle(EDCInk.ink).lineLimit(1).minimumScaleFactor(0.5) }
        }
        .padding(12)
    }
}

/// A4 with pieces and the lines to cut along: grey and thin, a little longer than the pieces.
private struct EDCCutSheet: View {
    let sheet: EDCSheet
    let pieces: [AnyView]
    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(pieces.indices, id: \.self) { n in
                let f = sheet.frame(n)
                pieces[n].frame(width: f.width, height: f.height, alignment: .leading).offset(x: f.minX, y: f.minY)
            }
            Path { p in
                for n in pieces.indices {
                    let f = sheet.frame(n), over: CGFloat = 7
                    for x in [f.minX, f.maxX] { p.move(to: CGPoint(x: x, y: f.minY - over)); p.addLine(to: CGPoint(x: x, y: f.maxY + over)) }
                    for y in [f.minY, f.maxY] { p.move(to: CGPoint(x: f.minX - over, y: y)); p.addLine(to: CGPoint(x: f.maxX + over, y: y)) }
                }
            }
            .stroke(EDCInk.line, lineWidth: 0.5)
        }
        .frame(width: EDCSheet.page.width, height: EDCSheet.page.height, alignment: .topLeading)
    }
}

// MARK: - 71. Labels with a code

struct EDCLabelsScreen: View {
    let pouchId: String
    @EnvironmentObject var model: LibraryModel
    @AppStorage("ams.edc.label.size") private var sizeRaw = EDCLabelSize.medium.rawValue
    @State private var chosen: Set<String> = []
    @State private var paper: EDCPaper?
    @State private var tape = false

    private struct Facts: Equatable { var pouches: [EDCPouch]; var codes: [String]; var size: EDCLabelSize }

    var body: some View {
        let size = EDCLabelSize(rawValue: sizeRaw) ?? .medium
        let pouches = model.library.edcPouches().filter { chosen.contains($0.id) }
        // Only a code that is KEPT is printed: a label must open the same pouch for good.
        let codes = pouches.map { p in model.library.items.first { $0.id == p.id }.map(Library.labelCode) ?? "" }
        let facts = Facts(pouches: pouches, codes: codes, size: size)
        EDCCardsFrame(title: "Labels with a code", tint: AppSection.home.color, id: "edc-labels") {
            Text("Point the iPhone\u{2019}s camera at a label: it opens that pouch here.")
                .font(.system(.footnote)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                ForEach(EDCLabelSize.allCases) { s in EDCChoice(title: s.title, on: s == size, id: "edc-labels-\(s.rawValue)") { sizeRaw = s.rawValue } }
            }
            EDCPouchPicks(chosen: $chosen, id: "edc-labels")
            EDCPaperButtons(paper: paper, needs: chosen.isEmpty ? "Tick a pouch first." : codes.contains("") ? "The code is not kept yet. Try again." : "", id: "edc-labels")
            if let paper { EDCPaperView(paper: paper, label: "The sheet with the labels", id: "edc-labels-sheet") }
            Button("For your label printer, 12 mm tape\u{2026}") { tape = true }
                .buttonStyle(SmallOutlineButtonStyle(tint: AppSection.home.color)).focusEffectDisabled()
                .accessibilityIdentifier("edc-labels-tape")
        }
        .onAppear { if chosen.isEmpty { chosen = [pouchId] } }
        .onChange(of: facts, initial: true) { _, f in
            let missing = zip(f.pouches, f.codes).filter { $0.1.isEmpty }.map(\.0.id)
            if !missing.isEmpty { model.change(undoable: false) { for id in missing { $0.giveThingLabelCode(id: id) } }; return }
            paper = f.pouches.isEmpty ? nil : EDCPaper.make("Pouch labels", EDCLabelsScreen.pages(f))
        }
        .sheet(isPresented: $tape) {
            ThingLabelPage(thingId: pouchId, name: model.library.edcPouch(id: pouchId)?.name ?? "").environmentObject(model)
        }
    }

    private static func pages(_ f: Facts) -> [AnyView] {
        let sheet = EDCSheet(mm: f.size.size)
        return sheet.pages(Array(zip(f.pouches, f.codes))).map { some in
            AnyView(EDCCutSheet(sheet: sheet, pieces: some.map { AnyView(label($0.0, $0.1, f.size)) }))
        }
    }

    private static func label(_ p: EDCPouch, _ code: String, _ size: EDCLabelSize) -> some View {
        let h = size.size.height * EDCSheet.point, k = h / (25 * EDCSheet.point)
        // The code with the four squares of white a camera wants round it.
        let side = h * 21 / 29, quiet = h * 4 / 29
        return HStack(spacing: 0) {
            CodeSquares(text: ThingLink.text(code: code)).fill(Color.black).frame(width: side, height: side).padding(quiet)
            VStack(alignment: .leading, spacing: 3 * k) {
                IconMark(path: EDCLook.icon(p.icon), size: 24 * k).foregroundStyle(EDCScreen.fill(p.colour))
                Text(p.name).font(.system(size: 11 * k, weight: .bold)).foregroundStyle(EDCInk.ink).lineLimit(2).minimumScaleFactor(0.6)
            }
            .padding(.trailing, 5 * k)
            Spacer(minLength: 0)
        }
    }
}

/// A square code as one shape, sharp at any size.
private struct CodeSquares: Shape {
    let text: String
    func path(in r: CGRect) -> Path {
        guard let rows = PlaceLabel.squares(text) else { return Path() }
        let s = r.width / CGFloat(rows.count)
        return Path { p in
            for (y, row) in rows.enumerated() {
                var x = 0
                while x < row.count {
                    var to = x
                    while to < row.count, row[to] { to += 1 }
                    // A hair over the next row, or a printer shows a white line between them.
                    if to > x { p.addRect(CGRect(x: r.minX + CGFloat(x) * s, y: r.minY + CGFloat(y) * s, width: CGFloat(to - x) * s, height: s * 1.01)) }
                    x = max(to, x + 1)
                }
            }
        }
    }
}

// MARK: - 72. The pouch as a page

struct EDCPageScreen: View {
    let pouchId: String
    @EnvironmentObject var model: LibraryModel
    @State private var paper: EDCPaper?

    private struct Facts: Equatable { var pouch: EDCPouch?; var rows: [EDCRow]; var day: String }

    var body: some View {
        let library = model.library
        let facts = Facts(pouch: library.edcPouch(id: pouchId), rows: library.edcRows(id: pouchId, today: Today.local), day: Today.local)
        EDCCardsFrame(title: "Share as a page", tint: AppSection.home.color, id: "edc-paper") {
            EDCPaperButtons(paper: paper, needs: "", id: "edc-paper", shareFirst: true)
            if let paper { EDCPaperView(paper: paper, label: "\(facts.pouch?.name ?? "The pouch") as a page", id: "edc-paper-sheet") }
        }
        .onChange(of: facts, initial: true) { _, f in
            paper = f.pouch.flatMap { EDCPaper.make($0.name, EDCPageScreen.pages($0, f.rows, model.library, day: f.day)) }
        }
    }

    static let margin: CGFloat = 40
    /// A row with a picture, and one of words only.
    static func row(_ pictures: Bool) -> CGFloat { pictures ? 48 : 34 }

    private static func pages(_ p: EDCPouch, _ rows: [EDCRow], _ library: Library, day: String) -> [AnyView] {
        let photos: [(String, CGImage)] = EDCPhoto.allCases.compactMap { role in
            p.photos[role].flatMap { id in library.photos.first { $0.id == id } }.flatMap { PhotoThumbs.image($0, side: 220) }.map { (role.title, $0) }
        }
        let thumbs = Dictionary(rows.compactMap { r in
            library.firstThingPhoto(id: r.id).flatMap { PhotoThumbs.image($0, side: 64) }.map { (r.id, $0) }
        }, uniquingKeysWith: { a, _ in a })
        // The first page holds the photos too; every page the foot.
        let room = EDCSheet.page.height - 2 * margin - 20, row = row(!thumbs.isEmpty)
        let first = max(1, Int((room - 62 - (photos.isEmpty ? 0 : 172)) / row)), more = max(1, Int((room - 40) / row))
        var parts = [Array(rows.prefix(first))], rest = Array(rows.dropFirst(first))
        while !rest.isEmpty { parts.append(Array(rest.prefix(more))); rest = Array(rest.dropFirst(more)) }
        return parts.enumerated().map { n, part in
            AnyView(EDCPagePaper(pouch: p, count: rows.count, photos: n == 0 ? photos : [], rows: part, thumbs: thumbs, day: day, number: n + 1, of: parts.count))
        }
    }
}

private struct EDCPagePaper: View {
    let pouch: EDCPouch
    let count: Int
    let photos: [(String, CGImage)]
    let rows: [EDCRow]
    let thumbs: [String: CGImage]
    let day: String
    let number: Int, of: Int

    var body: some View {
        let tint = EDCScreen.fill(pouch.colour)
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                IconMark(path: EDCLook.icon(pouch.icon), size: number == 1 ? 38 : 22).foregroundStyle(tint)
                Text(pouch.name).font(.system(size: number == 1 ? 26 : 15, weight: .bold)).foregroundStyle(tint).lineLimit(1).minimumScaleFactor(0.5)
                Spacer(minLength: 8)
                if number == 1 { Text(count == 1 ? "1 thing" : "\(count) things").font(.system(size: 13, weight: .semibold)).foregroundStyle(EDCInk.grey) }
            }
            .frame(height: number == 1 ? 50 : 28)
            if !photos.isEmpty {
                HStack(alignment: .top, spacing: 10) {
                    ForEach(photos.indices, id: \.self) { n in
                        VStack(spacing: 3) {
                            Image(decorative: photos[n].1, scale: 1).resizable().scaledToFit().clipShape(RoundedRectangle(cornerRadius: 6))
                                .frame(maxWidth: .infinity).frame(height: 142)
                            Text(photos[n].0).font(.system(size: 9.5)).foregroundStyle(EDCInk.grey)
                        }
                    }
                }
                .frame(height: 160).padding(.bottom, 12)
            }
            EDCInk.line.frame(height: 1).padding(.bottom, 4)
            if rows.isEmpty { Text("Nothing in it yet.").font(.system(size: 12)).foregroundStyle(EDCInk.grey) }
            ForEach(rows) { r in line(r) }
            Spacer(minLength: 0)
            HStack {
                Text("\(pouch.name) \u{00B7} \(Library.dayWords(day))")
                Spacer()
                if of > 1 { Text("Page \(number) of \(of)") }
            }
            .font(.system(size: 8.5)).foregroundStyle(EDCInk.grey)
        }
        .padding(EDCPageScreen.margin)
        .frame(width: EDCSheet.page.width, height: EDCSheet.page.height, alignment: .topLeading)
    }

    private func line(_ r: EDCRow) -> some View {
        let qty = jsTrim(r.item.qty)
        return HStack(spacing: 12) {
            // A place for a picture only when one of them has one.
            if !thumbs.isEmpty {
                ZStack {
                    if let t = thumbs[r.id] { Image(decorative: t, scale: 1).resizable().scaledToFit().clipShape(RoundedRectangle(cornerRadius: 5)) }
                }
                .frame(width: 42, height: 42)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(r.item.name).font(.system(size: 13, weight: .medium)).foregroundStyle(EDCInk.ink).lineLimit(1).minimumScaleFactor(0.6)
                if !r.careDue.isEmpty { Text("Care: \(r.careDue)").font(.system(size: 10, weight: .semibold)).foregroundStyle(EDCInk.care).lineLimit(1) }
            }
            Spacer(minLength: 8)
            if !qty.isEmpty, qty != "1" { Text("\u{00D7} \(qty)").font(.system(size: 13, weight: .semibold)).foregroundStyle(EDCInk.ink) }
        }
        .frame(height: EDCPageScreen.row(!thumbs.isEmpty) - 1)
        .overlay(alignment: .bottom) { EDCInk.line.opacity(0.6).frame(height: 0.5) }
        .padding(.bottom, 1)
    }
}
