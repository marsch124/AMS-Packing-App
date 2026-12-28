import SwiftUI
import PackingLibrary

/// His own icons at the foot of a page (0.141): a name and a drawing, two at most. Circled, one keeps the
/// page on the shelf in a folder of its name.
struct NotebookIconsScreen: View {
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    @State private var rows: [NotebookIcon] = []
    @State private var opened: [NotebookIcon] = []
    @State private var loaded = false
    @State private var problem = ""
    @State private var picking: Picking?
    private struct Picking: Identifiable { let id: String }

    var body: some View {
        let blue = AppSection.home.color
        VStack(spacing: 0) {
            HStack {
                Button("Cancel") { dismiss() }
                    .buttonStyle(BarCancelStyle(tint: blue)).focusEffectDisabled().keyboardShortcut(.cancelAction).accessibilityIdentifier("own-cancel")
                Spacer()
                Text("Your own icons").font(.system(.headline)).foregroundStyle(blue)
                Spacer()
                Button("Save", action: save).buttonStyle(HeaderButtonStyle(tint: blue)).focusEffectDisabled().commandS { save() }.accessibilityIdentifier("own-save")
            }
            .padding(16)
            KeyboardAwayScroll {
                VStack(alignment: .leading, spacing: 10) {
                    Text("They are printed above the four. Circle one on a page: the scan is kept on the shelf, in a folder of that name.")
                        .font(.system(.callout)).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true)
                    ForEach(Array(rows.enumerated()), id: \.element.id) { n, r in
                        HStack(spacing: 8) {
                            Button { picking = Picking(id: r.id) } label: {
                                HStack(spacing: 4) {
                                    IconMark(path: EDCLook.icon(r.icon), size: 26).foregroundStyle(ShelfLook.tint)
                                    Text("Change").font(.system(.footnote, weight: .semibold)).foregroundStyle(blue)
                                }
                                .padding(.horizontal, 8).frame(minHeight: Metrics.tap)
                                .background(RoundedRectangle(cornerRadius: 8).fill(Theme.card))
                                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.line, lineWidth: 1))
                            }
                            .buttonStyle(.plain).focusEffectDisabled().accessibilityLabel("Change the icon of \(r.name)").accessibilityIdentifier("own-icon-\(n)")
                            TextField("Its name, such as Recipes", text: name(r.id)).textFieldStyle(.plain).font(.system(.body)).foregroundStyle(Theme.ink)
                                .padding(.horizontal, 10).frame(minHeight: Metrics.tap)
                                .background(RoundedRectangle(cornerRadius: 8).fill(Theme.card))
                                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.line, lineWidth: 1))
                                .accessibilityIdentifier("own-name-\(n)")
                            Button("Remove") { rows.removeAll { $0.id == r.id }; problem = "" }
                                .buttonStyle(SmallOutlineButtonStyle(tint: AppSection.actions.color)).focusEffectDisabled().accessibilityIdentifier("own-remove-\(n)")
                        }
                    }
                    if rows.count < NotebookIcon.most {
                        Button { rows.append(model.library.newNotebookIcon(besides: rows)); problem = "" } label: {
                            HStack(spacing: 6) { IconMark(path: EDCMark.plus, size: 18, weight: 2.2); Text(rows.isEmpty ? "Add an icon" : "Add a second icon") }
                        }
                        .buttonStyle(HeaderButtonStyle(tint: ShelfLook.fill)).focusEffectDisabled().accessibilityIdentifier("own-add")
                    }
                    if !problem.isEmpty {
                        Text(problem).font(.system(.subheadline, weight: .semibold)).foregroundStyle(AppSection.actions.color)
                            .fixedSize(horizontal: false, vertical: true).accessibilityIdentifier("own-problem")
                    }
                    Text("Up to \(NotebookIcon.longest) letters. Sheets already printed keep the icons they have, and pages stay in their folder.")
                        .font(.system(.footnote)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .onAppear { if !loaded { loaded = true; rows = model.library.notebookIcons(); opened = rows } }
        .asksBeforeDiscarding(rows != opened) { dismiss() }
        .sheet(item: $picking) { p in
            EDCIconPicker(current: rows.first { $0.id == p.id }?.icon ?? "", colour: "#8a5a2b") { key in
                if let n = rows.firstIndex(where: { $0.id == p.id }) { rows[n].icon = key }
            }
        }
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 360)
        #endif
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("own-page")
    }

    private func name(_ id: String) -> Binding<String> {
        Binding(get: { rows.first { $0.id == id }?.name ?? "" },
                set: { v in if let n = rows.firstIndex(where: { $0.id == id }) { rows[n].name = String(v.prefix(NotebookIcon.longest)); problem = "" } })
    }

    private func save() {
        guard rows != opened else { dismiss(); return }
        let names = rows.map { $0.name.trimmingCharacters(in: .whitespaces).lowercased() }
        guard !names.contains("") else { problem = "Give each icon a name, or remove it."; return }
        guard Set(names).count == names.count else { problem = "Two icons need two names."; return }
        let icons = rows
        if model.change(named: "Edit your own icons", { $0.setNotebookIcons(icons) }) { dismiss() } else { problem = "Not saved. Try again." }
    }
}
