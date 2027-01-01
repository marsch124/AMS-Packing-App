import SwiftUI
import PackingCore
import PackingLibrary

// The app's own openers and search field round SearchPick (0.149, his ask of 1 Jan 2027: a search in every long list).

/// Opens the searchable list from a button that keeps the look it had where it stands (a table's cell, a pill,
/// "Give it a room"). The button's identifier is `key`; the list's parts are named from it, as SearchPick says.
struct PickOpener<Face: View>: View {
    /// Made only when the list opens.
    let items: () -> [PickItem<String>]
    var chosen: Set<String> = []
    var several = false
    var tint: Color = .accentColor
    let key: String
    /// The page's own word on whether the list is open: its Escape and its Save wait for it.
    var open: Binding<Bool>? = nil
    var add: ((String) -> Void)? = nil
    let pick: (String) -> Void
    @ViewBuilder let face: () -> Face
    @State private var own = false

    var body: some View {
        let shown = open ?? $own
        Button { shown.wrappedValue = true } label: { face() }
            .buttonStyle(.plain).focusEffectDisabled()
            .accessibilityIdentifier(key)
            .searchPick(isPresented: shown, items: items(), chosen: chosen, several: several, tint: tint, key: key, add: add, pick: pick)
            .onDisappear { open?.wrappedValue = false }
    }
}

/// The face of an opener among pills: a pill in the list's colour, its words and a small ▾.
struct PickPill: View {
    let words: String
    let tint: Color
    var body: some View {
        HStack(spacing: 4) {
            Text(words).lineLimit(1).truncationMode(.tail)
            IconMark(path: "M6 9l6 6 6-6", size: 12, weight: 2.4).accessibilityHidden(true)
        }
        .font(.system(.subheadline, weight: .semibold)).foregroundStyle(tint)
        .padding(.horizontal, 12).frame(minHeight: Metrics.chip)
        .overlay(Capsule().stroke(tint, lineWidth: 1.4))
        .contentShape(Capsule())
    }
}

/// The search field of SearchPick, for a list that stays on its page or in its own drop-down.
struct PickSearchField: View {
    @Binding var text: String
    let id: String
    /// The cursor is in the field as soon as it shows.
    var starts = false
    /// Typed from the page's keys (Mac): the field is drawn as the one in use.
    var ring: Color? = nil
    var submit: () -> Void = {}
    /// ↓ (1) and ↑ (−1); nil = the arrows are the field's own.
    var move: ((Int) -> Void)? = nil
    @Environment(\.colorScheme) private var scheme
    // The field's own: one that lives on the page under a sheet does not reach into the sheet.
    @FocusState private var focused: Bool

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary).accessibilityHidden(true)
            field
            if !text.isEmpty {
                Button { text = "" } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary).contentShape(Rectangle())
                }
                .buttonStyle(.plain).focusEffectDisabled()
                .accessibilityLabel("Clear").accessibilityIdentifier("\(id)-clear")
            }
        }
        .font(.body)
        .padding(.horizontal, 8).padding(.vertical, 5)
        .background(scheme == .dark ? Color.white.opacity(0.10) : Color.white, in: RoundedRectangle(cornerRadius: 7))
        .overlay(RoundedRectangle(cornerRadius: 7)
            .strokeBorder(ring ?? Color.primary.opacity(scheme == .dark ? 0.38 : 0.28), lineWidth: ring == nil ? 1 : 2)
            .allowsHitTesting(false))
        .onAppear { if starts { focused = true } }
    }

    private var field: some View {
        TextField("Search by name", text: $text)
            .textFieldStyle(.plain).autocorrectionDisabled().foregroundStyle(Theme.ink)
            .onSubmit { submit(); focused = true }      // as SearchPick: Return keeps the cursor here
            .submitScope()                              // …and the page's own Return = save never hears it
            .onKeyPress(.downArrow) { guard let move else { return .ignored }; move(1); return .handled }
            .onKeyPress(.upArrow) { guard let move else { return .ignored }; move(-1); return .handled }
            .accessibilityIdentifier(id)
            .focused($focused)
    }
}

/// "Nothing has "xyz" in it." under a search field that found nothing.
struct PickNothing: View {
    let typed: String
    let id: String
    var body: some View {
        Text(PickWords.english.nothing(typed.trimmingCharacters(in: .whitespaces)))
            .font(.system(.subheadline)).foregroundStyle(Theme.muted)
            .frame(maxWidth: .infinity, minHeight: Metrics.tap, alignment: .leading)
            .accessibilityIdentifier(id)
    }
}

/// The templates of a trip when there are more than ten (New trip, Trip settings): one button that opens them all,
/// searchable and tickable, under their activity areas. The ones picked stay on the page as pills, each in its area.
struct TemplateFinder: View {
    let choices: [(group: ActivityGroup, lists: [PackList])]
    let chosen: Set<String>
    /// The pills' prefix: `trip-activity`, `tripset-activity`.
    let id: String
    let open: Binding<Bool>
    let toggle: (String) -> Void

    static func long(_ choices: [(group: ActivityGroup, lists: [PackList])]) -> Bool {
        PickRows.long(choices.reduce(0) { $0 + $1.lists.count })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HeadingTitle(title: "Templates", tint: AppSection.templates.color, id: "\(id)-heading")
            PickOpener(items: {
                choices.flatMap { c in
                    PickRows.items(c.lists.map { ($0.id, $0.name) },
                                   section: Library.areaWords(ActivityArea(id: c.group.id, name: c.group.label)))
                }
            }, chosen: chosen, several: true, tint: AppSection.templates.color, key: id, open: open, pick: toggle) {
                PickPill(words: chosen.isEmpty ? "Choose templates\u{2026}" : "Add or remove\u{2026}", tint: AppSection.templates.color)
            }
        }
    }
}
