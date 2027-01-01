import SwiftUI
import PackingCore
import PackingLibrary

/// What a column of the things table IS: which field it shows, how wide, and how
/// it is edited. Keeping this beside the screen means a new column is one line
/// here and nothing anywhere else.
enum TableColumns {
    /// His ask (6 Oct 2026, a picture of the Mac's table): "Please take away all the air
    /// in between the lines." A row is as tall as its words and no taller; the tick boxes
    /// and the open arrow shrink with it. (34 on both until 0.65.)
    #if os(macOS)
    static let rowHeight: CGFloat = 22
    static let box: CGFloat = 14
    /// A drawn mark in a cell (0.86, Battery), on the icons' 24-point grid: a battery's body is
    /// 15 of those wide and 9 tall, so at 20 it is about as wide as a tick box and fits the row.
    static let mark: CGFloat = 20
    #else
    static let rowHeight: CGFloat = 28
    static let box: CGFloat = 18
    static let mark: CGFloat = 24
    #endif

    /// Where a choice column gets its list of answers — his own Settings lists,
    /// never a list this app invented.
    enum Answers { case places, bags, owners, people, conditions }

    enum Kind {
        case number(WritableKeyPath<Item, Double>)
        case words(WritableKeyPath<Item, String>)
        case choice(WritableKeyPath<Item, String>, Answers)
        case flag(WritableKeyPath<Item, Bool>)
        /// A tick per list: on means the thing is on that list.
        case onList(String)
        /// An answer that belongs to the thing's place ON A LIST, not to the thing:
        /// how many of it that list wants, and which section of that list it sits in.
        /// Only answerable when the thing is on exactly one list — with two, there
        /// are two answers and the row cannot show which is meant.
        case perList(PerList)
    }

    enum PerList { case qty, section }

    struct Column: Identifiable {
        let id: String
        let title: String
        /// Its own width, or the one he dragged it to (0.66, `widths`).
        var width: CGFloat
        let kind: Kind
        /// Which heading band it sits under.
        var group = "The thing itself"
        /// A yes/no column that shows a drawn MARK when yes and nothing when no, instead of
        /// the filled box — Battery (0.86): the battery mark of To charge and a thing's page.
        var mark: String? = nil
    }

    /// A run of neighbouring columns that share a band, so the band is drawn over
    /// exactly the columns he is showing.
    struct Band: Identifiable {
        let id: String
        let title: String
        let width: CGFloat
        /// How far from the left of the grid this run of columns begins, so its
        /// title can hold still inside it while the grid travels.
        let start: CGFloat
    }

    /// His own column widths (his ask, 6 Oct 2026: "Please make it possible to adjust the
    /// column width"), dragged at a heading's right edge and kept on the device as
    /// "id=points;id=points" — "name" for the Thing column. A column he never dragged
    /// keeps its own width; a double tap on the line forgets his.
    static func widths(_ stored: String) -> [String: CGFloat] {
        var out: [String: CGFloat] = [:]
        for part in stored.split(separator: ";") {
            let pair = part.split(separator: "=", maxSplits: 1)
            if pair.count == 2, let points = Double(pair[1]), points.isFinite, points > 0 {
                out[String(pair[0])] = CGFloat(points)
            }
        }
        return out
    }

    static func store(_ widths: [String: CGFloat]) -> String {
        widths.keys.sorted().map { "\($0)=\(Int(widths[$0]!.rounded()))" }.joined(separator: ";")
    }

    /// How narrow and how wide a column may be dragged: a tick column still shows its
    /// box, and the Thing column its name's first letters beside the box and arrow.
    static func clamp(_ points: CGFloat, name: Bool = false) -> CGFloat {
        min(600, max(name ? 120 : 44, points))
    }

    static func bands(_ columns: [Column]) -> [Band] {
        var out: [Band] = []
        var x: CGFloat = 0
        for column in columns {
            if let last = out.last, last.title == column.group {
                out[out.count - 1] = Band(id: last.id, title: last.title,
                                          width: last.width + column.width, start: last.start)
            } else {
                out.append(Band(id: "\(out.count)-\(column.group)", title: column.group,
                                width: column.width, start: x))
            }
            x += column.width
        }
        return out
    }

    /// Everything about the thing itself — changing one of these changes the thing
    /// on every list it is on.
    static let intrinsic: [Column] = [
        Column(id: "weight", title: "Weight", width: 74, kind: .number(\Item.weight)),
        Column(id: "storage", title: "Storage", width: 150, kind: .choice(\Item.storage, .places)),
        Column(id: "container", title: "Packed in", width: 140, kind: .choice(\Item.container, .bags)),
        Column(id: "ownedBy", title: "Owner", width: 110, kind: .choice(\Item.ownedBy, .owners)),
        Column(id: "packer", title: "Packed by", width: 110, kind: .choice(\Item.packer, .people)),
        Column(id: "condition", title: "Condition", width: 120, kind: .choice(\Item.condition, .conditions)),
        Column(id: "color", title: "Colour", width: 100, kind: .words(\Item.color)),
        Column(id: "size", title: "Size", width: 84, kind: .words(\Item.size)),
        Column(id: "manufacturer", title: "Maker", width: 120, kind: .words(\Item.manufacturer)),
        Column(id: "model", title: "Model", width: 120, kind: .words(\Item.model)),
        Column(id: "serial", title: "Serial", width: 120, kind: .words(\Item.serial)),
        Column(id: "note", title: "Note", width: 180, kind: .words(\Item.note)),
        Column(id: "liquid", title: "Liquid", width: 62, kind: .flag(\Item.liquid)),
        // Has a battery (0.86, his "Battery column: yes", 15 Oct 2026): the drawn battery mark
        // when it has one, an empty cell when not. Beside Charges — the web app's "needs
        // charging or a charging cable", which a cable carries too — so the two read together.
        Column(id: "battery", title: "Battery", width: 68, kind: .flag(\Item.hasBattery), mark: ToChargeCard.battery),
        Column(id: "charging", title: "Charges", width: 68, kind: .flag(\Item.charging)),
        Column(id: "restricted", title: "Restricted", width: 78, kind: .flag(\Item.restricted)),
        Column(id: "consumable", title: "Runs out", width: 72, kind: .flag(\Item.consumable)),
        Column(id: "perNight", title: "Per night", width: 74, kind: .flag(\Item.perNight)),
    ]

    /// What belongs to the thing's PLACE on a list rather than to the thing. Kept
    /// apart from `intrinsic` on purpose: changing one of these for many things at
    /// once has no meaning, so the batch sheet — which offers `intrinsic` — cannot
    /// offer them.
    static let perListColumns: [Column] = [
        Column(id: "listQty", title: "How many", width: 92, kind: .perList(.qty), group: "On this template"),
        Column(id: "listSection", title: "Section", width: 140, kind: .perList(.section), group: "On this template"),
    ]

    /// One tick column per list of his, so a thing joins or leaves a list here.
    /// Taking it off a list drops only that list's own answers for it — the thing,
    /// its weight, its care and its photos stay. Never his bag list: a tick there
    /// made the thing a bag, and an untick dropped a bag without asking where its
    /// things go (the spec pass, 5 Oct 2026) — a bag is made and deleted on Your bags.
    static func listColumns(_ library: Library) -> [Column] {
        library.templatesForThings().map { list in
            Column(id: "list:\(list.id)", title: library.shownName(list), width: 100,
                   kind: .onList(list.id), group: "On these templates")
        }
    }

    static func all(_ library: Library) -> [Column] { intrinsic + perListColumns + listColumns(library) }

    /// What he sees before he has chosen anything: the gaps he actually has — and, since 0.86,
    /// which things have a battery (his "Battery column: yes"), after the thing's own columns.
    static let startingColumns = ["weight", "storage", "container", "ownedBy", "packer", "condition", "battery", "listQty"]

    /// A column that is new in this version, put among the columns he has CHOSEN once (0.86,
    /// Battery): right after the last of his columns about the thing itself, so it sits under
    /// that band — at the front when he shows none. Nothing when he has chosen nothing (the
    /// starting columns hold it) or shows it already. Hidden afterwards, it stays hidden: the
    /// table asks this once per device (`ams.table.batteryArrived`).
    static func arriving(_ id: String, into stored: String, library: Library) -> String {
        guard !stored.isEmpty else { return stored }
        var order = ids(stored, library: library)
        guard !order.contains(id) else { return stored }
        let own = Set(intrinsic.map(\.id))
        let at = order.lastIndex { own.contains($0) }.map { $0 + 1 } ?? 0
        order.insert(id, at: at)
        return order.joined(separator: ",")
    }

    /// His chosen columns' ids, in his order. Ids that are no longer columns (a
    /// template he deleted) fall away HERE, before anything counts them: they kept
    /// invisible places in the Columns order, so an arrow could move a ghost and every
    /// real column could be hidden (the spec pass, 5 Oct 2026). None left = the start.
    static func ids(_ stored: String, library: Library) -> [String] {
        let known = Set(all(library).map(\.id))
        let mine = stored.split(separator: ",").map(String.init).filter { known.contains($0) }
        return mine.isEmpty ? startingColumns : mine
    }

    /// His chosen columns, in his order.
    static func chosen(_ stored: String, library: Library) -> [Column] {
        let byId = Dictionary(all(library).map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        return ids(stored, library: library).compactMap { byId[$0] }
    }

    /// His Settings lists and which things are on which list, worked out ONCE per
    /// redraw and handed to every cell.
    ///
    /// 🪤 Each cell used to ask the library itself: a screenful is twenty rows, so
    /// five dropdown columns meant a hundred walks of his Settings rows per frame,
    /// and a tick column meant twenty rescans of all 538 memberships. One test went
    /// from 21 seconds to 151. Working it out once costs nothing.
    struct Answers2: Equatable {
        /// One answer in a menu: what is STORED, and what he reads. The same for
        /// every list but the conditions, whose id is stored and label read.
        struct Choice: Equatable, Hashable { let value: String; let label: String }

        var places: [String] = []
        var bags: [String] = []
        var owners: [String] = []
        var people: [String] = []
        var conditions: [Choice] = []
        /// A stored condition → its label: by id, and by label (compared as names
        /// are) for a thing still holding one the old way.
        var conditionShown: [String: String] = [:]
        /// "itemId|listId" for every membership there is.
        var onLists: Set<String> = []
        /// Every membership a thing has, so a per-list answer knows whether there is
        /// exactly one of it and which list it belongs to.
        var byThing: [String: [Membership]] = [:]
        /// A list's own sections, by list id.
        var sectionsOf: [String: [TemplateSection]] = [:]
        /// A list's name, for saying which one a per-list answer belongs to.
        var listNamed: [String: String] = [:]

        init() {}
        init(_ library: Library) {
            places = library.storagePlaces()
            // His own bags too — `containerNames(library.templates)` saw only the
            // shells and offered the built-in names alone (the spec pass, 5 Oct 2026).
            bags = library.bagNames()
            // Every owner he uses, as the thing's page offers them — the Settings list
            // alone can be empty while things already name owners (same pass).
            owners = library.ownerChoices()
            people = library.people().map(\.name)
            // The condition's ID is stored, its label is read: the menu stored the
            // label, which To buy, the thing's page and Your choices never recognised.
            for c in library.conditions() {
                conditions.append(Choice(value: c.id, label: c.label))
                conditionShown[c.id] = c.label
                if conditionShown[normName(c.label)] == nil { conditionShown[normName(c.label)] = c.label }
            }
            onLists = Set(library.memberships.map { "\($0.itemId)|\($0.templateId)" })
            byThing = Dictionary(grouping: library.memberships, by: \.itemId)
            for list in library.templates {
                sectionsOf[list.id] = list.sections
                listNamed[list.id] = library.shownName(list)
            }
        }

        func list(_ which: Answers) -> [Choice] {
            switch which {
            case .places: return places.map { Choice(value: $0, label: $0) }
            case .bags: return bags.map { Choice(value: $0, label: $0) }
            case .owners: return owners.map { Choice(value: $0, label: $0) }
            case .people: return people.map { Choice(value: $0, label: $0) }
            case .conditions: return conditions
            }
        }

        /// What a cell shows for what is stored.
        func shown(_ which: Answers, _ stored: String) -> String {
            guard which == .conditions, !stored.isEmpty else { return stored }
            return conditionShown[stored] ?? conditionShown[normName(stored)] ?? stored
        }
    }
}

/// One cell: shows the field and changes it where it stands.
struct Cell: View {
    let thing: Item
    let n: Int
    let column: TableColumns.Column
    let answers: TableColumns.Answers2
    @EnvironmentObject var model: LibraryModel
    @State private var typed = ""
    @FocusState private var writing: Bool

    private var id: String { "table-\(n)-\(column.id)" }

    var body: some View {
        Group {
            switch column.kind {
            case .number(let path):
                // A kit (0.70): its weight with what is inside it, not typed here — its own
                // weight is set on its page (ThingKitPart).
                if column.id == "weight", !Library.listedContents(thing).isEmpty, model.library.isKit(thing.id) {
                    kitWeight(model.library.packedWeight(thing))
                } else {
                    box(text: amountText(thing[keyPath: path]),
                        blank: thing[keyPath: path] <= 0, number: true) { commitNumber($0, path) }
                }
            case .words(let path): box(text: thing[keyPath: path], blank: false) { commitWords($0, path) }
            case .choice(let path, let which): choice(path, which)
            case .flag(let path):
                if let mark = column.mark {
                    marked(thing[keyPath: path], mark) { on in
                        model.change { _ = $0.updateThing(id: thing.id) { it in it[keyPath: path] = on } }
                    }
                } else {
                    tick(thing[keyPath: path]) { on in
                        model.change { _ = $0.updateThing(id: thing.id) { it in it[keyPath: path] = on } }
                    }
                }
            case .onList(let listId): tick(onList(listId)) { on in
                    model.change { _ = $0.setOnTemplate(itemId: thing.id, templateId: listId, on: on) }
                }
            case .perList(let which): perList(which)
            }
        }
        .frame(width: column.width, height: TableColumns.rowHeight)
        .overlay(alignment: .trailing) { Theme.line.frame(width: 1) }
    }

    /// A kit's weight: what it weighs with what is inside it, in the kit colour of Care,
    /// read only (0.70).
    private func kitWeight(_ grams: Double) -> some View {
        Text(amountText(grams))
            .font(.system(.footnote, weight: .semibold).monospacedDigit()).foregroundStyle(AppSection.care.color)
            .lineLimit(1).minimumScaleFactor(0.75)
            .padding(.horizontal, 7)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .help("With what is inside it. Its own weight is on its page.")
            .accessibilityElement(children: .ignore)
            .accessibilityIdentifier(id)
            .accessibilityLabel("Weight with what is inside")
            .accessibilityValue(amountText(grams))
    }

    // A box he types in. It takes the change when he presses Return or leaves it.
    // A number box that holds no number turns red: what he typed is not taken, and
    // the colour says so (it used to be dropped without a word).
    private func box(text: String, blank: Bool, number: Bool = false, commit: @escaping (String) -> Void) -> some View {
        let wrong = number && readAmount(typed) == nil
        return TextField("", text: $typed)
            .textFieldStyle(.plain)
            .font(.system(.footnote)).foregroundStyle(Theme.ink)
            .padding(.horizontal, 7)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(wrong ? AppSection.actions.color.opacity(0.18)
                        : blank && !writing ? AppSection.care.color.opacity(0.10) : Color.clear)
            .focused($writing)
            .onSubmit { commit(typed) }
            .onChange(of: writing) { _, nowWriting in if !nowWriting { commit(typed) } }
            .onAppear { typed = text }
            .onChange(of: text) { _, fresh in if !writing { typed = fresh } }
            .accessibilityIdentifier(id)
    }

    private func choice(_ path: WritableKeyPath<Item, String>, _ which: TableColumns.Answers) -> some View {
        let now = answers.shown(which, jsTrim(thing[keyPath: path]))
        let rows = answers.list(which).map { (id: $0.value, name: $0.label) }
        return answer(rows, blank: "Leave blank", chosen: jsTrim(thing[keyPath: path])) { value in
            model.change { _ = $0.updateThing(id: thing.id) { it in it[keyPath: path] = value } }
        } face: {
            Text(now.isEmpty ? "—" : now)
                .font(.system(.footnote, weight: now.isEmpty ? .semibold : .regular))
                .foregroundStyle(now.isEmpty ? AppSection.care.color : Theme.ink)
                .lineLimit(1).minimumScaleFactor(0.75)
                .padding(.horizontal, 7)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                .background(now.isEmpty ? AppSection.care.color.opacity(0.10) : Color.clear)
                .contentShape(Rectangle())
        }
        .accessibilityValue(now)
    }

    /// A cell's answers: a menu, or the searchable list once there are more than ten (0.149) — his places always are.
    @ViewBuilder
    private func answer<Face: View>(_ rows: [(id: String, name: String)], blank: String, chosen: String,
                                    _ set: @escaping (String) -> Void, @ViewBuilder face: @escaping () -> Face) -> some View {
        if PickRows.long(rows.count) {
            PickOpener(items: { PickRows.items(rows, none: blank) }, chosen: [chosen], tint: AppSection.care.color, key: id, pick: set, face: face)
        } else {
            Menu {
                ForEach(rows, id: \.id) { row in Button(row.name) { set(row.id) } }
                Divider()
                Button(blank) { set("") }
            } label: { face() }
            .menuStyle(.borderlessButton)
            .accessibilityIdentifier(id)
        }
    }

    private func tick(_ on: Bool, _ set: @escaping (Bool) -> Void) -> some View {
        Button { set(!on) } label: {
            // Filled = on, the same as the box that ticks a row. No mark inside it:
            // the colour is the message.
            RoundedRectangle(cornerRadius: 5)
                .fill(on ? AppSection.care.color : Theme.card)
                .overlay(RoundedRectangle(cornerRadius: 5)
                    .stroke(on ? AppSection.care.color : Theme.line, lineWidth: 1))
                .frame(width: TableColumns.box, height: TableColumns.box)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain).focusEffectDisabled()
        .accessibilityIdentifier(id)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    /// A yes/no shown as a drawn mark (0.86, Battery): the mark when yes — orange, as a ticked
    /// box is — and an EMPTY cell when no, so the things that have one stand out down the
    /// column. Changed where it stands, as every cell is: a tap (a click) turns it round.
    private func marked(_ on: Bool, _ mark: String, _ set: @escaping (Bool) -> Void) -> some View {
        Button { set(!on) } label: {
            ZStack {
                if on {
                    IconMark(path: mark, size: TableColumns.mark).foregroundStyle(AppSection.care.color)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain).focusEffectDisabled()
        .help("\(column.title): \(on ? "yes" : "no") \u{2014} click to change it")
        .accessibilityIdentifier(id)
        .accessibilityLabel(column.title)
        .accessibilityValue(on ? "yes" : "no")
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    /// An answer that belongs to the thing's place on a list. With exactly one
    /// membership it is edited here; with several there is no single answer, so it
    /// says how many lists and points at the thing itself — the same rule the web
    /// app follows, and for the same reason.
    @ViewBuilder
    private func perList(_ which: TableColumns.PerList) -> some View {
        let mine = answers.byThing[thing.id] ?? []
        if mine.count == 1, let only = mine.first {
            switch which {
            case .qty:
                box(text: only.qty, blank: jsTrim(only.qty).isEmpty) { typed in
                    let clean = jsTrim(typed)
                    model.change { _ = $0.updateMembership(memId: only.id) { $0.qty = clean } }
                }
            case .section:
                let sections = answers.sectionsOf[only.templateId] ?? []
                let now = sections.first { $0.id == only.section }?.name ?? ""
                answer(sections.map { (id: $0.id, name: $0.name) }, blank: "No section", chosen: only.section) { value in
                    model.change { _ = $0.updateMembership(memId: only.id) { $0.section = value } }
                } face: {
                    Text(now.isEmpty ? (sections.isEmpty ? "—" : "Where?") : now)
                        .font(.system(.footnote, weight: now.isEmpty ? .semibold : .regular))
                        .foregroundStyle(now.isEmpty ? (sections.isEmpty ? Theme.muted : AppSection.care.color) : Theme.ink)
                        .lineLimit(1).minimumScaleFactor(0.75)
                        .padding(.horizontal, 7)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .accessibilityValue(now)
            }
        } else {
            Text(mine.isEmpty ? "—" : "\(mine.count) templates")
                .font(.system(.caption)).foregroundStyle(Theme.muted)
                .lineLimit(1)
                .padding(.horizontal, 7)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                .accessibilityIdentifier(id)
                .accessibilityValue(mine.isEmpty ? "" : "\(mine.count) templates")
                .help(mine.isEmpty ? "On no template" : "Different on each template — open the thing to set it")
        }
    }

    private func onList(_ listId: String) -> Bool {
        answers.onLists.contains("\(thing.id)|\(listId)")
    }

    /// Only a real change is written: leaving the box used to write its rounded
    /// text back, so tapping into 88.7 g and out again made it 89.
    private func commitNumber(_ text: String, _ path: WritableKeyPath<Item, Double>) {
        guard let value = readAmount(text), value != thing[keyPath: path] else { return }
        model.change { _ = $0.updateThing(id: thing.id) { it in it[keyPath: path] = value } }
    }

    private func commitWords(_ text: String, _ path: WritableKeyPath<Item, String>) {
        let clean = jsTrim(text)
        guard clean != jsTrim(thing[keyPath: path]) else { return }
        model.change { _ = $0.updateThing(id: thing.id) { it in it[keyPath: path] = clean } }
    }
}

/// Which columns he wants, and in which order.
struct ColumnPicker: View {
    @Binding var chosen: String
    let library: Library
    @Environment(\.dismiss) private var dismiss
    /// The column carried by its grip, and each row's height — one place (0.72).
    @State private var carried: ReorderDrag?
    @State private var heights: [String: CGFloat] = [:]

    /// What is typed to find a column that is not showing (0.149).
    @State private var find = ""

    private var ids: [String] { TableColumns.ids(chosen, library: library) }

    var body: some View {
        let all = TableColumns.all(library)
        let shown = ids
        VStack(spacing: 0) {
            HStack {
                Text("Columns").font(.system(.title3, weight: .bold)).foregroundStyle(AppSection.care.color)
                Spacer()
                Button("Done") { dismiss() }
                    .buttonStyle(HeaderButtonStyle(tint: AppSection.care.color, filled: true)).focusEffectDisabled()
                    .font(.system(.body, weight: .semibold)).foregroundStyle(AppSection.care.color)
                    .keyboardShortcut(.cancelAction)            // Escape closes it, as Done does (Escape everywhere, 5 Oct 2026)
                    .commandS { dismiss() }                         // ⌘S = Done (0.103)
                    .accessibilityIdentifier("columns-done")
            }
            .padding(16)

            KeyboardAwayScroll {
                VStack(alignment: .leading, spacing: 0) {
                    Text("SHOWING, IN THIS ORDER")
                        .font(.system(.caption, weight: .semibold)).foregroundStyle(Theme.muted).kerning(0.6)
                        .padding(.top, 4).padding(.bottom, 6)
                    ForEach(Array(shown.enumerated()), id: \.element) { n, id in
                        if let column = all.first(where: { $0.id == id }) {
                            HStack(spacing: 4) {
                                // The grip (0.72, his "drag and drop on the phone as well"): hold
                                // and drag; each place passed is one swap, as ▲ ▼ make (the Mac's only).
                                if shown.count > 1 {
                                    ReorderGrip(id: "columns-\(TableKeys.safe(column.id, library))-grip", label: "Move \(column.title)",
                                                key: id, step: heights[id] ?? Metrics.tap, drag: $carried,
                                                canMove: { by in canStep(id, by) }, move: { by in step(id, by) })
                                        .padding(.leading, -8)
                                }
                                Text(column.title)
                                    .font(.system(.callout, weight: .semibold)).foregroundStyle(Theme.ink)
                                Spacer()
                              if ReorderArrows.shown {
                                Button { move(n, by: -1) } label: { arrow("M18 15l-6-6-6 6") }
                                    .buttonStyle(.plain).focusEffectDisabled().disabled(n == 0)
                                    .accessibilityIdentifier("columns-\(TableKeys.safe(column.id, library))-up")
                                Button { move(n, by: 1) } label: { arrow("M6 9l6 6 6-6") }
                                    .buttonStyle(.plain).focusEffectDisabled().disabled(n == shown.count - 1)
                                    .accessibilityIdentifier("columns-\(TableKeys.safe(column.id, library))-down")
                              }
                                Button { hide(id) } label: {
                                    Text("Hide").font(.system(.subheadline, weight: .semibold))
                                        .foregroundStyle(AppSection.actions.color)
                                        .frame(minWidth: 52, minHeight: Metrics.fingertip)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain).focusEffectDisabled()
                                .accessibilityIdentifier("columns-\(TableKeys.safe(column.id, library))-hide")
                            }
                            .frame(minHeight: Metrics.tap)
                            .overlay(alignment: .bottom) { Theme.line.frame(height: 1) }
                            .reorderStep(id, into: $heights)
                            .reorderLift(carried, key: id, tint: AppSection.care.color)
                        }
                    }

                    Text("NOT SHOWING")
                        .font(.system(.caption, weight: .semibold)).foregroundStyle(Theme.muted).kerning(0.6)
                        .padding(.top, 18).padding(.bottom, 6)
                    let hidden = all.filter { !shown.contains($0.id) }
                    let found = PickRows.order(find, hidden.map(\.title))
                    if PickRows.field(hidden.count, find) { PickSearchField(text: $find, id: "columns-search").padding(.bottom, 4) }
                    if found.isEmpty, !hidden.isEmpty { PickNothing(typed: find, id: "columns-nothing") }
                    ForEach(found.map { hidden[$0] }) { column in
                        Button { show(column.id) } label: {
                            HStack {
                                Text(column.title)
                                    .font(.system(.callout)).foregroundStyle(Theme.muted)
                                Spacer()
                                Text("Show").font(.system(.footnote, weight: .semibold))
                                    .foregroundStyle(AppSection.care.color)
                            }
                            .frame(minHeight: Metrics.tap)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain).focusEffectDisabled()
                        .overlay(alignment: .bottom) { Theme.line.frame(height: 1) }
                        .accessibilityIdentifier("columns-\(TableKeys.safe(column.id, library))-show")
                    }
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("columns-detail")
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 540)
        #endif
    }

    /// The arrow drawn at 22, pressed anywhere in a 44 × 44 square around it — his
    /// ask (4 Oct 2026): "These arrows are rather difficult to hit."
    private func arrow(_ path: String) -> some View {
        SVGPath.path(path)
            .stroke(style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
            .frame(width: 22, height: 22).foregroundStyle(Theme.muted)
            .frame(width: Metrics.fingertip, height: Metrics.fingertip)
            .contentShape(Rectangle())
    }

    private func move(_ n: Int, by step: Int) {
        var order = ids
        let to = n + step
        guard order.indices.contains(n), order.indices.contains(to) else { return }
        order.swapAt(n, to)
        chosen = order.joined(separator: ",")
    }

    private func canStep(_ id: String, _ by: Int) -> Bool {
        guard let n = ids.firstIndex(of: id) else { return false }
        return ids.indices.contains(n + by)
    }

    private func step(_ id: String, _ by: Int) {
        guard let n = ids.firstIndex(of: id) else { return }
        move(n, by: by)
    }

    private func hide(_ id: String) {
        var order = ids
        order.removeAll { $0 == id }
        // An empty list would mean "he has chosen nothing" and bring the starting
        // columns back, so the last column stays.
        guard !order.isEmpty else { return }
        chosen = order.joined(separator: ",")
    }

    private func show(_ id: String) {
        var order = ids
        guard !order.contains(id) else { return }
        order.append(id)
        chosen = order.joined(separator: ",")
    }
}
