import SwiftUI
import PackingLibrary

// What a part of the notebook is printed as (0.141, his ask of 30 Dec 2026): 53 templates in nine groups, each
// with its picture. A tap takes it and closes the page.

enum TemplateLook {
    /// Each group its own colour. No red: that is the alarm.
    static func tint(_ g: NotebookTemplate.Group) -> Color {
        switch g {
        case .plan: return AppSection.home.color
        case .lists: return EDCLook.go
        case .notes: return EDCLook.charge
        case .paper: return AppSection.settings.color
        case .food: return EDCLook.care
        case .way: return ShelfLook.tint
        case .sport: return EDCLook.paragon
        case .games: return Color(light: 0x3c3489, dark: 0x9d95ee)
        case .filled: return Color(light: 0x806200, dark: 0xe3bf4d)
        }
    }
}

struct NotebookTemplatePicker: View {
    /// The part it is for; 0 = all eight.
    @State var part: Int
    /// Opened by "Notebook templates": the part is chosen here (0.147). Off: by a tap on a part.
    var asksPart = false
    /// Opened by Search: the cursor is in the field.
    var search = false
    @FocusState private var typing: Bool
    let parts: [Int: NotebookTemplate]
    /// What a part holds now, in words; nil = free to write on: no template, no week, no list.
    let holds: (Int) -> String?
    let pattern: NotebookPattern
    let take: (NotebookTemplate?, _ part: Int, _ all: Bool) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var all = false
    @State private var query = ""

    var body: some View {
        let blue = AppSection.home.color, words = query.trimmingCharacters(in: .whitespaces)
        let whole = asksPart ? part == 0 : all
        let now: NotebookTemplate? = part == 0 ? nil : parts[part]
        let free = part != 0 && holds(part) == nil
        let groups = NotebookTemplate.Group.allCases.map { g in
            (group: g, templates: g.templates.filter { words.isEmpty || $0.title.localizedStandardContains(words) || g.rawValue.localizedStandardContains(words) })
        }.filter { !$0.templates.isEmpty }
        VStack(spacing: 0) {
            HStack {
                Button("Cancel") { dismiss() }
                    .buttonStyle(BarCancelStyle(tint: blue)).focusEffectDisabled().keyboardShortcut(.cancelAction).accessibilityIdentifier("template-cancel")
                Spacer()
                Text(asksPart ? "Notebook templates" : "Part \(part)").font(.system(.headline)).lineLimit(1).minimumScaleFactor(0.8).foregroundStyle(blue)
                Spacer()
                // As wide as Cancel, so the title stands in the middle.
                Button("Cancel") {}.buttonStyle(BarCancelStyle(tint: blue)).hidden().accessibilityHidden(true)
            }
            .padding(16)
            VStack(spacing: 8) {
                if asksPart {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Which part of the notebook?").font(.system(.subheadline, weight: .semibold)).foregroundStyle(blue)
                        Picker("Which part of the notebook?", selection: $part) {
                            ForEach(1...8, id: \.self) { Text("\($0)").tag($0) }
                            Text("All").tag(0)
                        }
                        .pickerStyle(.segmented).labelsHidden().accessibilityIdentifier("template-part")
                        Text(partNow).font(.system(.footnote)).foregroundStyle(Theme.muted).accessibilityIdentifier("template-part-now")
                    }
                } else {
                    Picker("Put it on", selection: $all) {
                        Text("Only part \(part)").tag(false)
                        Text("All 8 parts").tag(true)
                    }
                    .pickerStyle(.segmented).labelsHidden().accessibilityIdentifier("template-all")
                }
                TextField("Find a template", text: $query).focused($typing).textFieldStyle(.plain).font(.system(.body)).foregroundStyle(Theme.ink).autocorrectionDisabled()
                    .padding(.horizontal, 10).frame(minHeight: Metrics.tap)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Theme.card))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.line, lineWidth: 1))
                    .accessibilityIdentifier("template-search")
            }
            .padding(.horizontal, 16).padding(.bottom, 10)
            KeyboardAwayScroll {
                LazyVStack(alignment: .leading, spacing: 8) {
                    if words.isEmpty {
                        grid { tile(nil, "Free to write on", blue, on: free, whole) }
                    }
                    ForEach(groups, id: \.group) { g in
                        let tint = TemplateLook.tint(g.group)
                        Text(g.group.rawValue).font(.system(.headline)).foregroundStyle(tint).padding(.top, 4)
                        grid { ForEach(g.templates) { tile($0, $0.title, tint, on: $0 == now, whole) } }
                    }
                    if groups.isEmpty {
                        Text("No template is called \u{201C}\(words)\u{201D}.").font(.system(.callout)).foregroundStyle(Theme.muted).accessibilityIdentifier("template-none")
                    }
                }
                .padding(.horizontal, 16).padding(.top, 3).padding(.bottom, 24)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        #if os(macOS)
        .frame(minWidth: 560, minHeight: 640)
        #endif
        .task { if search, (try? await Task.sleep(for: .seconds(0.5))) != nil { typing = true } }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("template-page")
    }

    /// What the chosen part holds, so nothing is replaced unseen.
    private var partNow: String {
        if part == 0 { return (1...8).contains { holds($0) != nil } ? "Your choice takes the place of all 8 parts." : "All 8 parts are free." }
        return holds(part).map { "Part \(part) is \($0) now. Your choice takes its place." } ?? "Part \(part) is free."
    }

    private func grid<V: View>(@ViewBuilder _ what: () -> V) -> some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 104, maximum: 150), spacing: 10, alignment: .top)], alignment: .leading, spacing: 10, content: what)
    }

    private func tile(_ t: NotebookTemplate?, _ name: String, _ tint: Color, on: Bool, _ whole: Bool) -> some View {
        Button { take(t, part, whole); dismiss() } label: {
            VStack(spacing: 3) {
                TemplatePicture(template: t, pattern: pattern).equatable()
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(on ? tint : Theme.faint, lineWidth: on ? 3 : 1))
                Text(name).font(.system(.footnote, weight: on ? .bold : .regular)).foregroundStyle(on ? tint : Theme.ink)
                    .lineLimit(2, reservesSpace: true).multilineTextAlignment(.center)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain).focusEffectDisabled()
        .accessibilityLabel(name).accessibilityAddTraits(on ? .isSelected : []).accessibilityIdentifier("template-\(t?.rawValue ?? "free")")
    }
}

/// A template, small and darker than on paper; white by night too, as the paper is.
private struct TemplatePicture: View, Equatable {
    let template: NotebookTemplate?
    let pattern: NotebookPattern
    var body: some View {
        let whole = Notebook.pictureSize
        Canvas { ctx, size in
            let k = size.width / whole.width
            ctx.withCGContext { cg in
                cg.translateBy(x: 0, y: size.height); cg.scaleBy(x: k, y: -k)
                Notebook.drawPicture(template, pattern: pattern, in: cg)
            }
        }
        .aspectRatio(whole.width / whole.height, contentMode: .fit)
        .background(Color.white)
    }
}

/// One part of the next notebook as it prints. Drawn again only when `key` changes.
struct PartPicture: View, Equatable {
    let page: Int
    let sheet: NotebookSheet
    let key: String
    static func == (a: Self, b: Self) -> Bool { a.page == b.page && a.key == b.key }
    var body: some View {
        Canvas { ctx, size in
            let k = size.width / Notebook.part.width
            ctx.withCGContext { cg in
                cg.translateBy(x: 0, y: size.height); cg.scaleBy(x: k, y: -k)
                Notebook.drawPage(page, sheet, in: cg)
            }
        }
        .aspectRatio(Notebook.part.width / Notebook.part.height, contentMode: .fit)
        .background(Color.white)
    }
}
