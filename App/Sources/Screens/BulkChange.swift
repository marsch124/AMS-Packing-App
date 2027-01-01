import SwiftUI
import PackingCore
import PackingLibrary

/// Change one thing about MANY things at once — his ask: "check a number of items
/// and then, with only an easy change of condition, have all of them get changed
/// at once."
///
/// One field at a time, on purpose: a sheet that changed six fields at once would
/// be a form to fill in, and the whole point is that this takes two taps. What it
/// does is written out in full before he presses anything, and the grid keeps the
/// old values so one press puts them all back.
struct BulkChange: View {
    /// The things this will change.
    let things: [Item]
    let answers: TableColumns.Answers2
    /// Give back what to do: the change itself, and a line saying what it was.
    let change: (@escaping (inout Item) -> Void, String) -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var field = ""
    @State private var typed = ""
    /// What a press of Set was missing, said under it (never a grey button).
    @State private var needs = ""
    /// What is typed to find a field, and one of its answers (0.149).
    @State private var find = ""
    @State private var findAnswer = ""

    private var column: TableColumns.Column? {
        TableColumns.intrinsic.first { $0.id == field }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Change \(things.count) thing\(things.count == 1 ? "" : "s")")
                        .font(.system(.title3, weight: .bold)).foregroundStyle(AppSection.care.color)
                        .accessibilityIdentifier("bulk-count")
                    Text(names)
                        .font(.system(.footnote)).foregroundStyle(Theme.muted)
                        .lineLimit(2).fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                Button("Cancel") { dismiss() }
                    .buttonStyle(BarCancelStyle(tint: AppSection.care.color)).focusEffectDisabled()
                    .font(.system(.callout, weight: .semibold))
                    .keyboardShortcut(.cancelAction)            // Escape = Cancel, never Save (Escape everywhere, 5 Oct 2026)
                    .accessibilityIdentifier("bulk-cancel")
            }
            .padding(16)

            KeyboardAwayScroll {
                VStack(alignment: .leading, spacing: 0) {
                    heading("WHAT TO CHANGE")
                    let fields = TableColumns.intrinsic
                    let found = PickRows.order(find, fields.map(\.title))
                    PickSearchField(text: $find, id: "bulk-search").padding(.bottom, 4)
                    if found.isEmpty { PickNothing(typed: find, id: "bulk-nothing") }
                    ForEach(found.map { fields[$0] }) { one in
                        Button { field = one.id; typed = ""; needs = ""; findAnswer = "" } label: {
                            HStack {
                                Text(one.title)
                                    .font(.system(.callout, weight: field == one.id ? .semibold : .regular))
                                    .foregroundStyle(field == one.id ? AppSection.care.color : Theme.ink)
                                Spacer()
                                if field == one.id {
                                    Text("▾").font(.system(.footnote, weight: .semibold))
                                        .foregroundStyle(AppSection.care.color)
                                }
                            }
                            .frame(minHeight: 42)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain).focusEffectDisabled()
                        .overlay(alignment: .bottom) { Theme.line.frame(height: 1) }
                        .accessibilityIdentifier("bulk-field-\(one.id)")
                        .accessibilityAddTraits(field == one.id ? .isSelected : [])

                        if field == one.id { chooser(one) }
                    }
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("bulk-detail")
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 560)
        #endif
    }

    /// What it will be changed TO — a list of his own answers, a yes/no, or a box.
    @ViewBuilder
    private func chooser(_ one: TableColumns.Column) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            switch one.kind {
            case .choice(let path, let which):
                // The condition's id is stored and its label read (the spec pass,
                // 5 Oct 2026); for every other list the two are the same words.
                let all = answers.list(which), long = PickRows.long(all.count)
                let found = long ? PickRows.order(findAnswer, all.map(\.label)) : Array(all.indices)
                if long { PickSearchField(text: $findAnswer, id: "bulk-value-search").padding(.vertical, 4) }
                if long, found.isEmpty { PickNothing(typed: findAnswer, id: "bulk-value-nothing") }
                ForEach(found, id: \.self) { n in
                    let answer = all[n]
                    value(answer.label, id: "bulk-value-\(n)") {
                        apply(one, { it in it[keyPath: path] = answer.value }, "\(one.title) → \(answer.label)")
                    }
                }
                if !long || !PickRows.searching(findAnswer) {
                    value("Leave blank", id: "bulk-value-blank") {
                        apply(one, { it in it[keyPath: path] = "" }, "\(one.title) cleared")
                    }
                }
            case .flag(let path):
                value("Yes", id: "bulk-value-yes") {
                    apply(one, { it in it[keyPath: path] = true }, "\(one.title): yes")
                }
                value("No", id: "bulk-value-no") {
                    apply(one, { it in it[keyPath: path] = false }, "\(one.title): no")
                }
            case .words(let path):
                // Spaces alone are nothing: the button says "Leave blank", and does it.
                // (It offered "Set to “”" and then cleared the field.)
                box()
                let clean = jsTrim(typed)
                value(clean.isEmpty ? "Leave blank" : "Set to “\(clean)”", id: "bulk-apply") {
                    apply(one, { it in it[keyPath: path] = clean },
                          clean.isEmpty ? "\(one.title) cleared" : "\(one.title) → \(clean)")
                }
            case .number(let path):
                // A weight that is not a number is REFUSED, and says why — it was written
                // as 0 for every ticked thing ("Set to abc"), and a negative one did
                // nothing without a word (the spec pass, 5 Oct 2026).
                box()
                let amount = readAmount(typed)
                value(jsTrim(typed).isEmpty ? "Leave blank" : "Set to \(amount.map(amountText) ?? jsTrim(typed)) g", id: "bulk-apply") {
                    guard let amount else { needs = "Type a weight in grams, like 250 or 12,5."; return }
                    apply(one, { it in it[keyPath: path] = amount },
                          amount == 0 ? "\(one.title) cleared" : "\(one.title) → \(amountText(amount)) g")
                }
                if !needs.isEmpty {
                    Text(needs)
                        .font(.system(.subheadline, weight: .semibold)).foregroundStyle(AppSection.actions.color)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("bulk-needs")
                }
            case .onList, .perList:
                // Neither belongs to the thing itself, so neither can be set for many
                // things at once. They are not offered here.
                EmptyView()
            }
        }
        .padding(.leading, 10).padding(.bottom, 10)
    }

    private func value(_ text: String, id: String, _ go: @escaping () -> Void) -> some View {
        // The "Set to …" button of a box is the page's one confirm: ⌘S presses it (0.103).
        valueButton(text, id: id, go).commandS(when: id == "bulk-apply", go)
    }

    private func valueButton(_ text: String, id: String, _ go: @escaping () -> Void) -> some View {
        Button(action: go) {
            HStack(spacing: 8) {
                Text("→").font(.system(.footnote, weight: .semibold)).foregroundStyle(AppSection.care.color)
                Text(text).font(.system(.subheadline, weight: .semibold)).foregroundStyle(Theme.ink)
                    .lineLimit(1)
                Spacer()
            }
            .frame(minHeight: Metrics.compact)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain).focusEffectDisabled()
        .accessibilityIdentifier(id)
    }

    private func box() -> some View {
        TextField("", text: Binding(get: { typed }, set: { typed = $0; needs = "" }))
            .textFieldStyle(.plain)
            .font(.system(.subheadline)).foregroundStyle(Theme.ink)
            .padding(.horizontal, 10).frame(minHeight: Metrics.chip)
            .background(RoundedRectangle(cornerRadius: 9).fill(Theme.card))
            .overlay(RoundedRectangle(cornerRadius: 9).stroke(Theme.line, lineWidth: 1))
            .accessibilityIdentifier("bulk-text")
    }

    private func heading(_ text: String) -> some View {
        Text(text).font(.system(.caption, weight: .semibold)).foregroundStyle(Theme.muted).kerning(0.6)
            .padding(.bottom, 6)
    }

    private func apply(_ one: TableColumns.Column, _ what: @escaping (inout Item) -> Void, _ said: String) {
        change(what, said)
        dismiss()
    }

    /// The first few, so he can see he chose what he meant to.
    private var names: String {
        let some = things.prefix(3).map(\.name).joined(separator: ", ")
        return things.count > 3 ? "\(some) and \(things.count - 3) more" : some
    }
}
