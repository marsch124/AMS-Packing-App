import SwiftUI
import PackingCore

// A drop-down: a field-like button that opens its choices as a list beside it, a
// popover on the iPhone as on the Mac. His word (6 Oct 2026), after Kept at home was
// made one: "I like the dropdown for 'kept in'. Well done. Can we please make these
// kinds of drop-downs everywhere? I think it would lend itself perfectly for 'usually
// packed in', 'Kind of thing' etc." So every PICK-ONE list on the thing's page and on
// a template's row is one of these; lists where several may be picked stay pills.
//
// Long ones are searched (0.149, his ask of 1 Jan 2027): with more than ten rows the open list has a search field on
// top, ready to type in, with SearchPick's look and matching (`PickSearch.hits`). Every row keeps its place's id, its
// pen and its Remove while something is typed; only the order of his (grip, ↑ ↓) waits until the field is empty.

/// The names a drop-down gives its parts, for the tests and VoiceOver. Made from one
/// prefix they are the ids its pills had, so a test that named a pill still finds the
/// same row: the field `<prefix>`, the open list `<prefix>-list`, its rows
/// `<prefix>-<n>` (and `-none`, `-other`, `-new`, `-add`, `-add-needs`), the heading
/// `<prefix>-title`. Kept at home names its parts its own way (they came first).
struct DropDownIds: ExpressibleByStringLiteral {
    var field: String
    var list: String
    var row: String
    var title: String

    init(field: String, list: String, row: String, title: String) {
        self.field = field; self.list = list; self.row = row; self.title = title
    }

    init(stringLiteral prefix: String) {
        self.init(field: prefix, list: "\(prefix)-list", row: prefix, title: "\(prefix)-title")
    }
}

/// A new entry typed at the foot of the list — Kept at home's "A new place", a row's
/// "A new section". Add with nothing typed says `needs` under the field (never a grey
/// button); otherwise `add` gets the words, trimmed, and the list closes.
struct DropDownNew {
    let placeholder: String
    var button = "Add"
    let needs: String
    let add: (String) -> Void
}

/// Tools on the rows of a list whose rows are themselves changed — a thing's Section on
/// each template (0.68, his ask with a picture of that list open: "I would like to be able
/// to Rename, Change and Delete Sections from this here as well"). Each row it `applies`
/// to gets a pen (rename: the row becomes a field; Return takes the name, Esc leaves it),
/// a grip ≡ and, on the Mac only (0.72), two small arrows (its place in the order), and a
/// quiet red Remove at the far right,
/// which asks inside the list first. The page holds every change until it is saved and
/// gives the list its options as they stand; a removed row is struck out, with Put back.
struct DropDownRowTools {
    /// The rows that take tools (by value).
    let applies: (String) -> Bool
    /// A new name for a row: "" when taken, otherwise what is wrong with it.
    let rename: (_ value: String, _ name: String) -> String
    /// One place up (−1) or down (1); and whether there is a place to go.
    let move: (_ value: String, _ by: Int) -> Void
    let canMove: (_ value: String, _ by: Int) -> Bool
    let isRemoved: (String) -> Bool
    let remove: (String) -> Void
    let putBack: (String) -> Void
    /// The question before a row is removed ("Remove Nutrition from Business trip? …").
    let question: (String) -> String
    /// Whether the rows have an order of his to set: no ↑ ↓ on a list that has its own
    /// (Whose it is, A–Z — 0.69).
    var orders = true
    /// Why a row cannot be removed, said inside the list instead of the question — what
    /// still uses it (Your choices' own words) — nil = it may go. (0.69: his lists.)
    var refusal: (String) -> String? = { _ in nil }
    /// A way on from a refusal: a bag in use is removed on its own page, which asks where
    /// its things go — "Open the bag" (0.69). nil = none.
    var open: DropDownOpen? = nil
    /// The grey words of a row's name field.
    var nameHint = "Section name"
    /// Remove asked on the PAGE, not inside the list (0.107 — a kind of thing his things still have:
    /// the card that says how many and where they go). Answers true when the page took the question;
    /// the list then closes. nil, or false, = asked inside the list as before.
    var asksOnPage: ((String) -> Bool)? = nil
}

/// A button under a refusal that opens the page where the row can be dealt with.
struct DropDownOpen {
    let title: String
    let open: (String) -> Void
}

/// One tool of a row, in the order Tab reaches them (Mac) and they stand on the row.
private enum DropDownTool { case rename, up, down, remove, putBack, yes, keep, open }

/// How a drop-down's heading reads. A band of its own over the field (the thing's
/// page, a template's row); a heading inside a block that already has one (a thing's
/// Section on each of its templates, under "On these templates"); or a word to the
/// LEFT of the field on the same line (the trip's Sorting — his marks of 2026-09-25,
/// "Sorting" on the left, kept when its pills became a drop-down, 6 Oct 2026).
/// `inline` (0.111): the heading and the choice as words in a floating bar — "Group by When ▾" — no field's
/// frame round it (a trip's bottom bar, B).
enum DropDownHeading { case band, title, beside, inline }

struct DropDown: View {
    let title: String?
    let heading: DropDownHeading
    let options: [(value: String, label: String)]
    let selected: String
    let ids: DropDownIds
    let tint: Color
    /// A first row that means "nothing said" (value ""), named `<row>-none`. Kept at
    /// home has one, and a thing's Section on each template ("No section", 0.64 — no
    /// pills came before it, so its sections are counted from 0); elsewhere such a row
    /// is simply the first option, as its pill was.
    let blank: String?
    /// A chosen value that is none of the rows (kept from before, or from the web app)
    /// gets a row of its own at the end, `<row>-other`, ticked — so it is seen and can
    /// be left as it is. For lists whose values are words; an id would read as nonsense.
    let other: Bool
    /// What a chosen value that is none of the rows reads as, for a list whose values are IDS
    /// (0.97, his check 6: a line naming a section its template had lost showed "mvho3cjj-0-r6dbge").
    /// nil: the value itself — a word or a number of his reads as it is.
    let unknown: String?
    /// When two values are the same choice: exact, unless the list says otherwise
    /// (his places compare as names, ignoring capitals and spaces).
    let same: (String, String) -> Bool
    let newEntry: DropDownNew?
    /// Rename, move and remove on its rows (a thing's Section list, 0.68); nil = none.
    let tools: DropDownRowTools?
    /// The 2-point ring of the field in focus on a thing's page (Mac, 0.68); nil = none.
    let ring: Color?
    /// Whether a long list has a search: not for months and weeks, which are read in their order.
    let search: Bool
    /// What is shown as chosen is only the app's guess: picking that row stores it. Otherwise it changes nothing.
    let guessed: Bool
    let choose: (String) -> Void

    @State private var open = false
    @State private var typed = ""
    @State private var needs = ""
    /// The row being renamed (its value), what its field says, and what was wrong.
    @State private var renaming: String?
    @State private var newName = ""
    @State private var nameNeeds = ""
    @FocusState private var naming: Bool
    /// The row whose removal is being asked (its value).
    @State private var asking: String?
    /// The row being carried by its grip (0.70), and each row's height — one place.
    @State private var carried: ReorderDrag?
    @State private var heights: [String: CGFloat] = [:]
    /// The open list has a search (decided as it opens, so a row made or removed in it never changes its shape).
    @State private var long = false
    @State private var find = ""
    /// The row (its value) to show once the search is emptied by a rename.
    @State private var goTo: String?
    /// The row Return takes: the one the arrows are on, an index into `keyRows`; one past the last = the offer of a
    /// new entry (Mac keys). In a searched list also the first row found.
    private var lit: Int? {
        get { litAt?.place(in: keyed.map(\.id)) }
        nonmutating set { litAt = newValue.flatMap { PickLit(place: $0, in: keyed.map(\.id)) } }
    }
    /// …kept by the row's own key, so it stays on ITS row when rows come, go or change places.
    @State private var litAt: PickLit?
    #if os(macOS)
    /// The Mac's keys on a thing's page (0.68): given by the page; nil elsewhere.
    @Environment(\.dropDownKeys) private var keys
    /// The letters typed, and when the last came: a pause of a second starts afresh.
    @State private var ahead = ""
    @State private var aheadAt = Date.distantPast
    /// Words typed that are none of the rows, on a list that takes a new entry: offered
    /// as "A new place: …" at the list's foot.
    @State private var offer = ""
    /// The list was opened by the keys: its foot offers what is typed instead of a field.
    @State private var byKeys = false
    /// The tool of the lit row that Tab has reached (`tool(for:)`), nil = the row itself.
    @State private var tool: Int?
    /// A Section's name being changed from the keys (Tab to its pen, Space): the page's keys
    /// type it here — the list's own window never got the keys from the keyboard alone
    /// (GitHub's Mac, 7 Oct 2026: the field opened and the letters went nowhere). `fresh`:
    /// the name stands as if selected, so the first letter replaces it, as Tab's arrival does.
    @State private var namingByKeys = false
    @State private var fresh = false
    #endif

    init(title: String?, heading: DropDownHeading = .band, options: [(value: String, label: String)],
         selected: String, id: DropDownIds,
         tint: Color = AppSection.care.color, blank: String? = nil, other: Bool = false, unknown: String? = nil,
         same: @escaping (String, String) -> Bool = { $0 == $1 }, newEntry: DropDownNew? = nil,
         tools: DropDownRowTools? = nil, ring: Color? = nil, search: Bool = true, guessed: Bool = false, choose: @escaping (String) -> Void) {
        self.title = title; self.heading = heading
        self.options = options; self.selected = selected; self.ids = id
        self.tint = tint; self.blank = blank; self.other = other; self.unknown = unknown; self.same = same
        self.newEntry = newEntry; self.tools = tools; self.ring = ring; self.search = search; self.guessed = guessed; self.choose = choose
    }

    /// The words of the choice that stands — what the field shows and says.
    private var shown: String {
        if blank != nil, same("", selected) { return blank ?? "" }
        if let hit = options.first(where: { same($0.value, selected) }) { return hit.label }
        return selected.isEmpty ? "Not said" : (unknown ?? selected)
    }

    /// The chosen value is none of the rows, and the list shows it on a row of its own.
    private var otherRow: Bool {
        other && !same("", selected) && !options.contains { same($0.value, selected) }
    }

    @ViewBuilder var body: some View {
        switch heading {
        case .inline:
            HStack(spacing: 4) {
                if let title {
                    Text(title)
                        .font(.system(.subheadline)).foregroundStyle(Theme.ink)
                        .lineLimit(1).fixedSize()
                        .accessibilityIdentifier(ids.title)
                }
                field
            }
        case .beside:
            HStack(spacing: 10) {
                if let title {
                    Text(title)
                        .font(.system(.subheadline, weight: .semibold)).foregroundStyle(Theme.muted)
                        .lineLimit(1).fixedSize()
                        .accessibilityIdentifier(ids.title)
                }
                field
            }
        case .band, .title:
            VStack(alignment: .leading, spacing: 6) {
                if let title {
                    if heading == .title { HeadingTitle(title: title, tint: tint, id: ids.title) }
                    else { HeadingBand(title: title, tint: tint, id: ids.title) }
                }
                field
            }
        }
    }

    /// The field: the choice in words and a ▾, looking like the text fields around it.
    /// A blank choice ("Not said", "Same as the thing …") is in grey, as a field's own
    /// grey words are.
    private var field: some View {
        Button {
            putKeyboardAway()
            #if os(macOS)
            keys?.clicked?(ids.field)
            #endif
            long = search && PickRows.long(keyRows.count)
            open = true
        } label: {
            if heading == .inline {
                HStack(spacing: 3) {
                    Text(shown).font(.system(.subheadline, weight: .semibold)).foregroundStyle(tint).lineLimit(1).fixedSize()
                    SVGPath.path("M6 9l6 6 6-6")
                        .stroke(style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                        .frame(width: 14, height: 14).foregroundStyle(tint)
                        .accessibilityHidden(true)
                }
                .frame(minHeight: Metrics.tap).contentShape(Rectangle())
            } else {
            HStack(spacing: 8) {
                Text(shown)
                    .font(.body).foregroundStyle(same("", selected) ? Theme.muted : Theme.ink)
                    .lineLimit(1)
                Spacer(minLength: 8)
                SVGPath.path("M6 9l6 6 6-6")
                    .stroke(style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))
                    .frame(width: 16, height: 16).foregroundStyle(Theme.muted)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 12).frame(minHeight: Metrics.tap)
            .background(RoundedRectangle(cornerRadius: 10).fill(Theme.card))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(ring ?? Theme.line, lineWidth: ring == nil ? 1 : 2))
            .contentShape(Rectangle())
            }
        }
        .buttonStyle(.plain).focusEffectDisabled()
        // Read as "Kind of thing, Electronics": the heading names it, the value is the choice.
        .accessibilityLabel(title ?? shown)
        .accessibilityValue(shown)
        .accessibilityIdentifier(ids.field)
        // No arrow edge given: the system puts the list above or below its field, wherever
        // it fits — a field near the top opens downwards. (Kept at home's list was fixed ABOVE
        // its field, and on a row's Bag, near the top, it was squeezed to three rows.)
        .popover(isPresented: $open) {
            // A searched list is a sheet on the iPhone, as SearchPick is: beside its field the keyboard would leave it three rows.
            list.presentationCompactAdaptation(long ? .sheet : .popover)
        }
        .preference(key: ListOpenKey.self, value: open)      // the page's Escape waits (`holdsPageKeys`)
        .onChange(of: open) { _, now in
            if !now { typed = ""; needs = ""; renaming = nil; asking = nil; nameNeeds = ""; find = ""; goTo = nil }
            #if os(iOS)
            if !now { lit = nil }
            #else
            if now {
                if lit == nil { lit = chosenIndex }
            } else {
                lit = nil; ahead = ""; offer = ""; byKeys = false
            }
            keys?.opened(now ? ids.field : (keys?.open == ids.field ? nil : keys?.open), byKeys: now && byKeys)
            #endif
        }
        #if os(macOS)
        .background {
            if let keys { DropDownKeyAnswer(keys: keys, id: ids.field, answer: answer) }
        }
        // A Section's name clicked into has every key but Esc (one started from the keys
        // is typed by the page's keys instead).
        .onChange(of: renaming) { _, now in keys?.typingInList = now != nil && !namingByKeys }
        #endif
    }

    private var list: some View {
        VStack(spacing: 0) {
            if long { searchBar }
            rows
        }
        // A list with row tools is wider (0.70): the grip joined the pen, ↑ ↓ and Remove, and
        // a name squeezed between them broke into a word a line ("Com / fort / & / misc").
        #if os(iOS)
        .frame(minWidth: 280, idealWidth: tools == nil ? 320 : 370, maxWidth: long ? .infinity : nil, maxHeight: long ? .infinity : 440)
        #else
        .frame(minWidth: 280, idealWidth: tools == nil ? 320 : 370, maxHeight: 440)
        #endif
        .background(Theme.bg.ignoresSafeArea(edges: long ? .all : []))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(ids.list)
    }

    private var rows: some View {
        let all = keyed, order = shownRows, at = lit
        let fresh = long && newEntry != nil ? PickRows.newName(find, keyRows.map(\.label)) : nil
        return ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    // The new name on offer stands above what is found, where Return's mark is seen.
                    if searching, let newEntry, let fresh { offerOf(newEntry, fresh) }
                    if searching, order.isEmpty { PickNothing(typed: find, id: "\(ids.row)-nothing") }
                    // Each row followed by its VALUE (by its place until 0.70): a row carried by
                    // its grip keeps its gesture while the rows around it change places.
                    ForEach(order.map { all[$0] }) { k in
                        row(k.label, value: k.value, id: k.row, n: k.n, arrows: at == k.n)
                    }
                    if let newEntry {
                        #if os(macOS)
                        if byKeys { if !searching { offerRow(newEntry) } }
                        else if !searching { foot(newEntry) }
                        #else
                        if !searching { foot(newEntry) }
                        #endif
                    }
                }
                .padding(.horizontal, 12).padding(.bottom, 12).padding(.top, long ? 4 : 12)
            }
            .scrollDismissesKeyboard(.immediately)
            // A long list opens at the choice that stands, so the tick is seen — or, once a rename
            // has emptied the search, at the row renamed.
            .onAppear {
                guard !searching else { return }
                if let at = goTo.flatMap({ v in keyRows.first { $0.value == v }?.id }) ?? chosenRowId { proxy.scrollTo(at, anchor: .center) }
                goTo = nil
            }
            // …and the arrows' row stays in sight as they move. 🪤 Only a row the list HAS (24 Oct 2026,
            // crash B — 0.87's two crash reports of 18 Oct, still in 0.99: ↑ on another row put the
            // light at −1, and asking for row −1 shut the app with "Index out of range").
            .onChange(of: lit) { _, _ in          // the place: a row moved with its ↑ ↓ tools is followed too
                guard let n = lit else { return }
                let rows = keyRows
                if rows.indices.contains(n) { proxy.scrollTo(rows[n].id) }
                else if n == rows.count { proxy.scrollTo("\(ids.row)-offer") }
            }
            .id(find)                                     // every new search starts at the top
        }
    }

    // MARK: The search of a long list (0.149)

    private var searching: Bool { long && PickRows.searching(find) }

    /// The rows in sight, as places in `keyRows`: all of them in their order, or what the search finds.
    private var shownRows: [Int] {
        searching ? PickRows.order(find, keyRows.map(\.label)) : Array(keyRows.indices)
    }

    private var searchBar: some View {
        HStack(spacing: 10) {
            PickSearchField(text: $find, id: "\(ids.row)-search", starts: !openedByTheKeys, ring: searchRing,
                            submit: submitSearch, move: step)
            #if os(iOS)
            Button("Cancel") { open = false }.tint(tint).keyboardShortcut(.cancelAction).accessibilityIdentifier("\(ids.row)-cancel")
            #endif
        }
        .padding(10)
        .overlay(alignment: .bottom) { Theme.line.frame(height: 1) }
        #if os(macOS)
        .onExitCommand { open = false }
        #endif
        .onChange(of: find) { _, now in
            guard open else { return }
            // A name half changed, or a question, belongs to a row that may be gone now.
            if renaming != nil { leaveName() }
            asking = nil
            light(now)
        }
    }

    /// The row Return takes after what is typed (`PickRows.marked`): the first found; on a list that takes new entries
    /// the row of that very name, else the new entry offered. Nothing typed: on
    /// the Mac the ticked row, as when the list opened.
    private func light(_ typed: String) {
        keyTool(nil)
        if PickRows.searching(typed) {
            lit = PickRows.marked(typed, keyRows.map(\.label), takesNew: newEntry != nil)
        } else {
            #if os(macOS)
            lit = chosenIndex
            #else
            lit = nil
            #endif
        }
    }

    /// ↑ ↓ through the rows in sight, and onto the offer of a new entry above them where there is one.
    private func step(_ by: Int) {
        keyTool(nil)
        asking = nil
        var places = shownRows
        if newEntry != nil, searching, PickRows.newName(find, keyRows.map(\.label)) != nil { places.insert(keyRows.count, at: 0) }
        guard !places.isEmpty else { return }
        if let n = lit, let at = places.firstIndex(of: n) { lit = places[min(max(at + by, 0), places.count - 1)] }
        else { lit = by > 0 ? places.first : places.last }
    }

    /// Return in the search field: the lit row, or the new entry when that is what is lit.
    private func submitSearch() {
        guard open else { return }
        let all = keyRows
        if let n = lit, all.indices.contains(n), shownRows.contains(n) {
            guard !struckOut(all[n].value) else { return }
            take(all[n].value)
            open = false
        } else if lit == all.count, let newEntry, let name = PickRows.newName(find, all.map(\.label)) {
            newEntry.add(name)
            open = false
        }
    }

    @ViewBuilder private func offerOf(_ new: DropDownNew, _ name: String) -> some View {
        #if os(macOS)
        if byKeys { offerRow(new) } else { addRow(new, name) }
        #else
        addRow(new, name)
        #endif
    }

    /// "Add “Shed”": what is typed is none of the rows, and the list takes new ones.
    private func addRow(_ new: DropDownNew, _ name: String) -> some View {
        Button { new.add(name); open = false } label: {
            HStack(spacing: 6) {
                Image(systemName: "plus.circle").accessibilityHidden(true)
                Text(PickWords.english.add(name)).lineLimit(2).multilineTextAlignment(.leading)
                Spacer(minLength: 8)
            }
            .font(.body).foregroundStyle(tint)
            .padding(.vertical, 6).frame(minHeight: Metrics.tap)
            .background(lit == keyRows.count ? AnyShapeStyle(tint.opacity(0.18)) : AnyShapeStyle(Color.clear))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain).focusEffectDisabled()
        .accessibilityIdentifier("\(ids.row)-offer")
        .id("\(ids.row)-offer")
    }

    /// A row struck out (removed, its Put back beside it) is never chosen: not by a tap, Return or letters.
    private func struckOut(_ value: String) -> Bool { tools?.applies(value) == true && tools?.isRemoved(value) == true }

    /// A row picked. The one that stands already changes nothing, as in SearchPick.
    private func take(_ value: String) { if guessed || !same(value, selected) { choose(value) } }

    private var openedByTheKeys: Bool {
        #if os(macOS)
        return byKeys
        #else
        return false
        #endif
    }

    /// Typed from the page's keys, the field is drawn as the one in use (it has no cursor of its own then).
    private var searchRing: Color? { openedByTheKeys ? tint : nil }

    /// Every row in order, with a key each: the value, or — should two rows share one — the value and its place.
    private var keyed: [KeyedRow] {
        var seen = Set<String>()
        return keyRows.enumerated().map { n, r in
            KeyedRow(id: seen.insert(r.value).inserted ? r.value : "\(r.value)#\(n)", n: n, value: r.value, label: r.label, row: r.id)
        }
    }

    private struct KeyedRow: Identifiable {
        let id: String
        let n: Int
        let value: String
        let label: String
        /// The row's own id, by its place among the options.
        let row: String
    }

    /// The list's rows in order, as the arrows, the letters and the search see them.
    private var keyRows: [(label: String, value: String, id: String)] {
        var out: [(label: String, value: String, id: String)] = []
        if let blank { out.append((blank, "", "\(ids.row)-none")) }
        for (n, o) in options.enumerated() { out.append((o.label, o.value, "\(ids.row)-\(n)")) }
        if otherRow { out.append((selected, selected, "\(ids.row)-other")) }
        return out
    }

    /// The id of the row that is ticked, to scroll to.
    private var chosenRowId: String? {
        if blank != nil, same("", selected) { return "\(ids.row)-none" }
        if let n = options.firstIndex(where: { same($0.value, selected) }) { return "\(ids.row)-\(n)" }
        return otherRow ? "\(ids.row)-other" : nil
    }

    /// One choice: a tap takes it and closes the list. Filled and shaped as a whole
    /// row — on the Mac a slim whole-row plain button with nothing behind its words
    /// once took no clicks.
    @ViewBuilder private func row(_ label: String, value: String, id: String, n: Int, arrows: Bool) -> some View {
        if let tools, tools.applies(value) {
            toolRow(tools, label, value: value, id: id, n: n, arrows: arrows)
        } else {
            plainRow(label, value: value, id: id, arrows: arrows)
        }
    }

    private func plainRow(_ label: String, value: String, id: String, arrows: Bool) -> some View {
        let on = same(value, selected)
        return Button { take(value); open = false } label: {
            HStack(spacing: 8) {
                Text(label).font(.body).foregroundStyle(value.isEmpty ? Theme.muted : Theme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                if on {
                    Tick().stroke(tint, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                        .frame(width: 18, height: 18)
                        .accessibilityHidden(true)
                }
            }
            .padding(.vertical, 6).frame(minHeight: Metrics.tap)
            // The row the arrows are on (Mac keys): lit in the list's colour, as a menu's.
            .background(arrows ? AnyShapeStyle(tint.opacity(0.18)) : AnyShapeStyle(Theme.bg))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain).focusEffectDisabled()
        .overlay(alignment: .bottom) { Theme.line.frame(height: 1) }
        .accessibilityIdentifier(id)
        .accessibilityAddTraits(on ? .isSelected : [])
        .id(id)
    }

    /// A row with its tools — or its name being changed, or its removal being asked.
    @ViewBuilder private func toolRow(_ tools: DropDownRowTools, _ label: String, value: String, id: String, n: Int, arrows: Bool) -> some View {
        if renaming == value {
            VStack(alignment: .leading, spacing: 4) {
                TextField(tools.nameHint, text: Binding(get: { newName }, set: { newName = $0; nameNeeds = "" }))
                    .textFieldStyle(.plain)
                    .font(.body).foregroundStyle(Theme.ink)
                    .padding(.horizontal, 10).frame(minHeight: Metrics.tap)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Theme.card))
                    .overlay(RoundedRectangle(cornerRadius: 8)
                        .stroke(nameNeeds.isEmpty ? tint : AppSection.actions.color, lineWidth: typedByKeys ? 2 : 1.5))
                    .focused($naming)
                    .onSubmit { takeName(tools, value) }
                    #if os(macOS)
                    .onExitCommand { leaveName() }          // a text field keeps Escape for itself
                    #endif
                    .accessibilityIdentifier("\(id)-name")
                if !nameNeeds.isEmpty {
                    Text(nameNeeds).font(.system(.subheadline, weight: .semibold)).foregroundStyle(AppSection.actions.color)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("\(id)-name-needs")
                }
            }
            .padding(.vertical, 6)
            .overlay(alignment: .bottom) { Theme.line.frame(height: 1) }
            .id(id)
        } else if asking == value {
            // Asked inside the list, as a thing's Delete asks on its page. An entry still in
            // use is not asked about: the list says what uses it, as Your choices does (0.69).
            let refused = tools.refusal(value)
            let have = toolsOf(tools, value)
            VStack(alignment: .leading, spacing: 8) {
                Text(refused ?? tools.question(value))
                    .font(.system(.subheadline)).foregroundStyle(Theme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier(refused == nil ? "\(id)-ask" : "\(id)-refused")
                HStack(spacing: 12) {
                    if refused == nil {
                        Button { tools.remove(value); asking = nil; keyTool(nil) } label: {
                            Text("Remove").font(.system(.subheadline, weight: .semibold)).foregroundStyle(.white)
                                .padding(.horizontal, 12).frame(minHeight: Metrics.compact)
                                .background(Capsule().fill(AppSection.actions.color))
                                .contentShape(Capsule())
                        }
                        .buttonStyle(.plain).focusEffectDisabled()
                        .focusRing(toolLit(n, have, .yes), tint: tint, radius: 12, gap: 2)
                        .accessibilityIdentifier("\(id)-remove-yes")
                    }
                    Button { asking = nil; keyTool(nil) } label: {
                        Text(refused == nil ? "Keep" : "OK").font(.system(.subheadline, weight: .semibold)).foregroundStyle(Theme.ink)
                            .padding(.horizontal, 8).frame(minHeight: Metrics.compact)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain).focusEffectDisabled()
                    .focusRing(toolLit(n, have, .keep), tint: tint, radius: 6, gap: 2)
                    .accessibilityIdentifier("\(id)-remove-no")
                    if refused != nil, let way = tools.open {
                        Button { asking = nil; keyTool(nil); open = false; way.open(value) } label: {
                            Text(way.title).font(.system(.subheadline, weight: .semibold)).foregroundStyle(tint)
                                .padding(.horizontal, 8).frame(minHeight: Metrics.compact)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain).focusEffectDisabled()
                        .focusRing(toolLit(n, have, .open), tint: tint, radius: 6, gap: 2)
                        .accessibilityIdentifier("\(id)-open")
                    }
                    Spacer(minLength: 0)
                }
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 10).fill(Theme.card))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppSection.actions.color, lineWidth: 1))
            .padding(.vertical, 4)
            .id(id)
        } else {
            let on = same(value, selected)
            let gone = tools.isRemoved(value)
            let have = toolsOf(tools, value)
            let lifted = carried?.key == value
            HStack(spacing: 2) {
                // The grip (0.70): hold and drag — each place passed is one press of ↑ or ↓.
                if tools.orders && !gone && !searching {
                    ReorderGrip(id: "\(id)-grip", label: "Move \(label)", key: value, step: heights[value] ?? Metrics.tap,
                                drag: $carried, canMove: { tools.canMove(value, $0) }, move: { move(tools, value, $0) })
                }
                Button { if !gone { take(value); open = false } } label: {
                    HStack(spacing: 8) {
                        Text(label).font(.body).strikethrough(gone)
                            .foregroundStyle(gone ? Theme.muted : Theme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                            .layoutPriority(1)              // the name before the gap after it
                        Spacer(minLength: 6)
                        if on {
                            Tick().stroke(tint, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                                .frame(width: 18, height: 18)
                                .accessibilityHidden(true)
                        }
                    }
                    .padding(.vertical, 6).frame(minHeight: Metrics.tap)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain).focusEffectDisabled()
                .accessibilityIdentifier(id)
                .accessibilityAddTraits(on ? .isSelected : [])
                if gone {
                    toolButton(id: "\(id)-putback", lit: toolLit(n, have, .putBack), label: "Put back") {
                        tools.putBack(value); keyTool(nil)
                    } face: {
                        Text("Put back").font(.system(.subheadline, weight: .semibold)).foregroundStyle(Theme.muted)
                    }
                } else {
                    toolButton(id: "\(id)-rename", lit: toolLit(n, have, .rename), label: "Rename") { startName(value, label) } face: {
                        glyph("M4 20h4L18.5 9.5a2.1 2.1 0 0 0-3-3L5 17v3zM13.5 7.5l3 3", Theme.muted)
                    }
                    // ↑ ↓ on the Mac only (0.72): the iPhone moves a row by its grip, and the
                    // name gets their room.
                    if tools.orders && ReorderArrows.shown && !searching {
                        toolButton(id: "\(id)-up", lit: toolLit(n, have, .up), label: "Move up") { move(tools, value, -1) } face: {
                            glyph("M6 15l6-6 6 6", tools.canMove(value, -1) ? tint : Theme.faint)
                        }
                        toolButton(id: "\(id)-down", lit: toolLit(n, have, .down), label: "Move down") { move(tools, value, 1) } face: {
                            glyph("M6 9l6 6 6-6", tools.canMove(value, 1) ? tint : Theme.faint)
                        }
                    }
                    toolButton(id: "\(id)-remove", lit: toolLit(n, have, .remove), label: "Remove") { ask(tools, value) } face: {
                        Text("Remove").font(.system(.subheadline, weight: .semibold)).foregroundStyle(AppSection.actions.color)
                    }
                }
            }
            .background(lifted ? AnyShapeStyle(Theme.card) : arrows ? AnyShapeStyle(tint.opacity(0.18)) : AnyShapeStyle(Theme.bg))
            .overlay(alignment: .bottom) { Theme.line.frame(height: 1) }
            .reorderStep(value, into: $heights)
            .reorderLift(carried, key: value, tint: tint)
            // The name to scroll to sits BEHIND the row, not on it: `.id` on the row itself
            // gave it a new identity each time it changed places, which dropped the drag
            // that was carrying it (it stayed lifted, half a row low — 8 Oct 2026).
            .background { Color.clear.id(id) }
        }
    }

    /// One of a row's tools: a mark or a word, pressed — never the row behind it.
    private func toolButton<Face: View>(id: String, lit: Bool, label: String, _ action: @escaping () -> Void,
                                        @ViewBuilder face: () -> Face) -> some View {
        Button(action: action) {
            face()
                .fixedSize()
                .frame(minWidth: Metrics.compact, minHeight: Metrics.tap)
                .padding(.horizontal, 2)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain).focusEffectDisabled()
        // A tool keeps its own width and leaves the rest to the name (0.70: with the grip
        // added, the tools' share of the row broke "Comfort & misc" over two lines).
        .fixedSize(horizontal: true, vertical: false)
        .focusRing(lit, tint: tint, radius: 6, gap: 1)
        .accessibilityLabel(label)
        .accessibilityIdentifier(id)
    }

    /// A small hand-drawn mark on the 24-point grid.
    private func glyph(_ d: String, _ color: Color) -> some View {
        SVGPath.path(d)
            .stroke(style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))
            .foregroundStyle(color)
            .onGrid(16)
            .accessibilityHidden(true)
    }

    private func startName(_ value: String, _ label: String, byKeys: Bool = false) {
        asking = nil
        nameNeeds = ""
        newName = label
        renaming = value
        #if os(macOS)
        namingByKeys = byKeys
        fresh = byKeys
        // Clicked: the field has the keys itself. From the keys: the page's keys type it.
        keys?.typingInList = !byKeys
        if byKeys { return }
        #endif
        DispatchQueue.main.async { naming = true }
    }

    private func takeName(_ tools: DropDownRowTools, _ value: String) {
        let said = tools.rename(value, newName)
        guard said.isEmpty else { nameNeeds = said; return }
        leaveName()
        // Found by its old name: the search is emptied, and the whole list shows the row under its new one.
        if searching { goTo = value; find = "" }
    }

    private func leaveName() {
        renaming = nil
        nameNeeds = ""
        naming = false
        #if os(macOS)
        namingByKeys = false
        keys?.typingInList = false
        tool = nil                                   // Tab starts again at the pen
        #endif
    }

    private func move(_ tools: DropDownRowTools, _ value: String, _ by: Int) {
        guard !searching, tools.canMove(value, by) else { return }
        tools.move(value, by)
        // The arrows' light stays on ITS row by itself (`litAt`). It was a place until 0.149: every ↑ had to move it
        // along, and one missed put it above the first row (24 Oct 2026, crash B: "Index out of range").
    }

    /// A name being typed from the keys (Mac): its field drawn with the 2-pt ring.
    private var typedByKeys: Bool {
        #if os(macOS)
        return namingByKeys
        #else
        return false
        #endif
    }

    /// The tools a row shows now, in the order Tab reaches them: Put back on a removed
    /// row; Remove and Keep while asked (OK, and the way on, when refused); otherwise the
    /// pen, ↑ ↓ (on a list with an order of his; the Mac's only since 0.72) and Remove.
    private func toolsOf(_ tools: DropDownRowTools, _ value: String) -> [DropDownTool] {
        if asking == value {
            return tools.refusal(value) == nil ? [.yes, .keep] : [.keep] + (tools.open == nil ? [] : [.open])
        }
        if tools.isRemoved(value) { return [.putBack] }
        return [.rename] + (tools.orders && ReorderArrows.shown && !searching ? [.up, .down] : []) + [.remove]
    }

    /// Is this tool of row `n` the one Tab has reached (Mac)?
    private func toolLit(_ n: Int, _ have: [DropDownTool], _ t: DropDownTool) -> Bool {
        #if os(macOS)
        return tool.map { have.indices.contains($0) && have[$0] == t } == true && lit == n
        #else
        return false
        #endif
    }

    /// Remove pressed: the question, or what still uses the row — with the first of its
    /// buttons lit for the keys (Remove, or OK).
    private func ask(_ tools: DropDownRowTools, _ value: String) {
        // A kind of thing in use (0.107): the page asks, over itself, with room for its own drop-down.
        if let page = tools.asksOnPage, page(value) {
            asking = nil
            keyTool(nil)
            #if os(macOS)
            close()
            #else
            open = false
            #endif
            return
        }
        asking = value
        keyTool(0)
    }

    private func keyTool(_ k: Int?) {
        #if os(macOS)
        tool = k
        #endif
    }

    private func foot(_ new: DropDownNew) -> some View {
        HStack(spacing: 8) {
            TextField(new.placeholder, text: $typed)
                .textFieldStyle(.plain)
                .font(.body).foregroundStyle(Theme.ink)
                .padding(.horizontal, 10).frame(minHeight: Metrics.tap)
                .background(RoundedRectangle(cornerRadius: 8).fill(Theme.card))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.line, lineWidth: 1))
                .onSubmit { add(new) }
                .accessibilityIdentifier("\(ids.row)-new")
            Button { add(new) } label: { FieldButtonLabel(title: new.button, tint: tint) }
                .buttonStyle(.plain).focusEffectDisabled()
                .accessibilityIdentifier("\(ids.row)-add")
        }
        .needsLine($needs, typed: typed, id: "\(ids.row)-add-needs")
        .padding(.top, 8)
    }

    #if os(macOS)
    // MARK: The Mac's keys (0.68, a thing's page)

    /// The ticked row's place in `keyRows`.
    private var chosenIndex: Int? { keyRows.firstIndex { same($0.value, selected) } }

    /// The row for what was typed (capitals ignored): first one whose name STARTS so, then
    /// one with a WORD that starts so ("hand" → "Carry-on / hand luggage"), and only when
    /// none does, one that has it inside a word ("rink" → "Food & drink"). A list that takes a
    /// new entry (Kept at home, a Section) goes by the name's start only: a new name typed
    /// there is offered as itself and never passes through another row on the way
    /// ("Workbench" once picked Bedroom wardrobe on its W — his note, 7 Oct 2026).
    private func match(_ typed: String) -> Int? {
        let t = typed.lowercased()
        guard !t.trimmingCharacters(in: .whitespaces).isEmpty else { return nil }
        let rows = keyRows.map { $0.label.lowercased() }
        if let n = rows.firstIndex(where: { $0.hasPrefix(t) }) { return n }
        if newEntry != nil { return nil }
        let words = rows.map { $0.split(whereSeparator: { !$0.isLetter && !$0.isNumber }) }
        if let n = words.firstIndex(where: { $0.contains { $0.hasPrefix(t) } }) { return n }
        return rows.firstIndex { $0.contains(t) }
    }

    /// One key from the page. Closed: letters pick the first match at once (a list that
    /// takes a new entry opens to offer what matches nothing); Space or ↓ opens. Open: ↑ ↓
    /// move, letters jump, Return chooses, Esc closes the list only. Answers whether the
    /// key was taken.
    private func answer(_ key: DropDownKey) -> Bool {
        if open, namingByKeys, let tools, let value = renaming { return name(key, tools, value) }
        switch key {
        case .open:
            openByKeys()
        case .tab(let by):
            return tab(by)
        case .letters(let s):
            tool = nil
            // An open searched list: every letter goes into its search field.
            if open, long { find += s; light(find); return true }
            let now = Date()
            // A new name being typed in the open list keeps every letter, pause or not.
            let naming = open && newEntry != nil && !offer.isEmpty
            ahead = (naming || now.timeIntervalSince(aheadAt) <= 1) ? ahead + s : s
            aheadAt = now
            if open {
                follow()
            } else if let n = match(ahead) {
                if !same(keyRows[n].value, selected), !struckOut(keyRows[n].value) { choose(keyRows[n].value) }
            } else if newEntry != nil {
                openByKeys(lit: keyRows.count)
                if long { find = ahead; light(ahead) } else { offer = ahead }
            }
        case .space:
            // In a searched list: a tool Tab reached is pressed; in the middle of words, a space is a letter.
            if open, long {
                if pressTool() { return true }
                if searching { find += " " } else { chooseLit() }
                return true
            }
            // In the middle of a name (a new place has spaces in it), a space is a letter;
            // otherwise Space opens the list, or chooses in the open one.
            let typing = !ahead.isEmpty && (Date().timeIntervalSince(aheadAt) <= 1 || (open && !offer.isEmpty))
            if newEntry != nil && typing { return answer(.letters(" ")) }
            if !open { openByKeys() } else if !pressTool() { chooseLit() }
        case .back:
            if open, long {
                if !find.isEmpty { find.removeLast(); light(find) }
                return true
            }
            guard open, !ahead.isEmpty else { return true }
            ahead.removeLast()
            aheadAt = Date()
            follow()
        case .down:
            if !open { openByKeys(); return true }
            if long { step(1); return true }
            let last = keyRows.count - (offer.isEmpty ? 1 : 0)
            guard last >= 0 else { return true }                 // a list with no row: nowhere to go
            tool = nil; asking = nil
            lit = min(max((lit ?? -1) + 1, 0), last)
        case .up:
            guard open else { return true }
            if long { step(-1); return true }
            tool = nil; asking = nil
            lit = max((lit ?? 1) - 1, 0)
        case .choose:
            guard open else { return false }
            if !pressTool() { chooseLit() }
        case .close:
            guard open else { return false }
            // Esc leaves a name being changed, or a question, before the list.
            if renaming != nil { leaveName(); return true }
            if asking != nil { asking = nil; tool = nil; return true }
            close()
        }
        return true
    }

    /// A Section's new name typed from the keys: letters and Space type (the first replaces
    /// the name), ⌫ takes one back, Return takes the name (or says what is wrong with it),
    /// Esc leaves it; the arrows and Tab wait.
    private func name(_ key: DropDownKey, _ tools: DropDownRowTools, _ value: String) -> Bool {
        switch key {
        case .letters(let s): newName = fresh ? s : newName + s; fresh = false; nameNeeds = ""
        case .space: newName = fresh ? " " : newName + " "; fresh = false; nameNeeds = ""
        case .back:
            if fresh { newName = "" } else if !newName.isEmpty { newName.removeLast() }
            fresh = false; nameNeeds = ""
        case .choose: takeName(tools, value)
        case .close: leaveName()
        default: break
        }
        return true
    }

    /// The tools of the lit row Tab steps through: its pen, ↑, ↓ and Remove (Put back once
    /// removed; Remove and Keep while asked). Answers false past the last (or before the
    /// row, going back): the page then closes the list and goes on.
    private func tab(_ by: Int) -> Bool {
        guard open, let tools, let n = lit, keyRows.indices.contains(n), tools.applies(keyRows[n].value) else { return false }
        let value = keyRows[n].value
        let count = toolsOf(tools, value).count
        guard let at = tool else {
            if by < 0 { return false }
            tool = 0
            return true
        }
        let next = at + by
        if asking == value { tool = (next + count) % count; return true }   // the question keeps Tab
        if next < 0 { tool = nil; return true }
        if next >= count { tool = nil; return false }
        tool = next
        return true
    }

    /// Space or Return on a tool Tab reached: it is pressed. False when no tool is lit.
    private func pressTool() -> Bool {
        guard let tools, let n = lit, let k = tool, keyRows.indices.contains(n), tools.applies(keyRows[n].value) else { return false }
        let value = keyRows[n].value
        let have = toolsOf(tools, value)
        guard have.indices.contains(k) else { tool = nil; return true }
        switch have[k] {
        case .yes: tools.remove(value); asking = nil; tool = nil
        case .keep: asking = nil; tool = nil
        case .open:
            asking = nil; tool = nil
            close()
            tools.open?.open(value)
        case .putBack: tools.putBack(value); tool = nil
        case .rename: startName(value, keyRows[n].label, byKeys: true)
        case .up: move(tools, value, -1)
        case .down: move(tools, value, 1)
        case .remove: ask(tools, value)
        }
        return true
    }

    private func openByKeys(lit at: Int? = nil) {
        byKeys = true
        long = search && PickRows.long(keyRows.count)
        lit = at ?? chosenIndex ?? 0
        open = true
        keys?.opened(ids.field, byKeys: true)
    }

    /// The arrows follow the letters: onto the match, or onto the offer of a new entry.
    private func follow() {
        if let n = match(ahead) {
            lit = n
            offer = ""
        } else if newEntry != nil, !jsTrim(ahead).isEmpty {
            offer = ahead
            lit = keyRows.count
        } else {
            offer = ""
            if let n = lit, n >= keyRows.count { lit = chosenIndex ?? 0 }
        }
    }

    /// The new entry the keys have typed: in a searched list what its field holds, when no row has that name.
    private var offered: String { long ? PickRows.newName(find, keyRows.map(\.label)) ?? "" : offer }

    private func chooseLit() {
        if searching, lit == nil { return }                // nothing found, nothing offered: the list stays
        if let lit, lit == keyRows.count, let newEntry, !jsTrim(offered).isEmpty {
            newEntry.add(jsTrim(offered))
        } else if let lit, keyRows.indices.contains(lit) {
            guard !struckOut(keyRows[lit].value) else { return }
            take(keyRows[lit].value)
        }
        close()
    }

    private func close() {
        open = false
        keys?.opened(nil, byKeys: false)
    }

    /// The foot of a list opened by the keys, on a list that takes a new entry: what he
    /// typed that is none of the rows — "A new place: Workbench" — lit, so Return makes it;
    /// before that, a quiet line saying how.
    @ViewBuilder private func offerRow(_ new: DropDownNew) -> some View {
        if offered.isEmpty {
            // In a searched list the field says it: what is typed there and is none of the rows is offered here.
            if !searching { Text("\(new.placeholder): type its name")
                .font(.system(.subheadline)).foregroundStyle(Theme.muted)
                .padding(.top, 8)
                .accessibilityIdentifier("\(ids.row)-offer-hint") }
        } else {
            Button { chooseLit() } label: {
                HStack(spacing: 6) {
                    Text("\(new.placeholder):").foregroundStyle(Theme.muted)
                    Text(jsTrim(offered)).foregroundStyle(Theme.ink)
                    Spacer(minLength: 8)
                }
                .font(.body).lineLimit(1)
                .padding(.vertical, 6).padding(.horizontal, 6).frame(minHeight: Metrics.tap)
                .background(RoundedRectangle(cornerRadius: 6).fill(lit == keyRows.count ? tint.opacity(0.18) : Color.clear))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain).focusEffectDisabled()
            .padding(.top, 4)
            .accessibilityIdentifier("\(ids.row)-offer")
            .id("\(ids.row)-offer")
        }
    }
    #endif

    /// A field being typed in (the weight, a new place) keeps the keyboard up on the
    /// iPhone, and a list opened under it was squeezed into the space above the keys —
    /// so opening one puts the keyboard away first, as a choice is made by tapping.
    private func putKeyboardAway() {
        #if os(iOS)
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        #endif
    }

    private func add(_ new: DropDownNew) {
        let words = jsTrim(typed)
        guard !words.isEmpty else { needs = new.needs; return }
        new.add(words)
        typed = ""
        open = false
    }
}
