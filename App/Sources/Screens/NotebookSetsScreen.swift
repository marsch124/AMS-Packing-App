import SwiftUI
import PackingLibrary
import ImageIO

// Ready-made notebooks (0.143, his pick 6): one tap fills all eight parts. Five of the app's, and his own.

extension NotebookSet {
    /// The week it is meant for: this one, from Friday on the next.
    var comingWeek: Int { (daysBetweenMonday(Today.local) >= 4) ? 1 : 0 }
    private func daysBetweenMonday(_ today: String) -> Int { NotebookWeek(today: today, ahead: 0)?.dates.firstIndex(of: today) ?? 0 }
}

/// The front page's photo and title: on this device only.
enum CoverPage {
    static let titleKey = "ams.notebook.coverTitle"
    private static let file: URL = {
        if AMSPackingApp.testing {
            let f = FileManager.default.temporaryDirectory.appendingPathComponent("notebook-cover.jpg")
            try? FileManager.default.removeItem(at: f)
            return f
        }
        return URL.applicationSupportDirectory.appending(path: "AMS Packing/Notebook front page.jpg")
    }()
    static func photo() -> CGImage? { CGImageSourceCreateWithURL(file as CFURL, nil).flatMap { CGImageSourceCreateImageAtIndex($0, 0, nil) } }
    static func keep(_ jpeg: Data) -> Bool {
        try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        return (try? jpeg.write(to: file, options: .atomic)) != nil
    }
    static func remove() { try? FileManager.default.removeItem(at: file) }
}

struct NotebookSetsScreen: View {
    /// What is on the parts now, to save as one of his own.
    let now: NotebookSet
    let take: (NotebookSet) -> Void
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var problem = ""
    @State private var asking: NotebookSet?
    @FocusState private var typing: Bool

    var body: some View {
        let blue = AppSection.home.color, own = model.library.ownNotebookSets()
        VStack(spacing: 0) {
            HStack {
                Text("Ready-made").font(.system(.title3, weight: .bold)).foregroundStyle(blue)
                Spacer()
                Button("Cancel") { dismiss() }
                    .buttonStyle(BarCancelStyle(tint: blue)).focusEffectDisabled().keyboardShortcut(.cancelAction).accessibilityIdentifier("sets-cancel")
            }
            .padding(16)
            KeyboardAwayScroll {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Tap one: it goes on all 8 parts.").font(.system(.callout)).foregroundStyle(Theme.ink)
                    ForEach(NotebookSet.ready) { card($0, blue) }
                    Text("Your own").font(.system(.headline)).foregroundStyle(EDCLook.go).padding(.top, 4)
                    ForEach(own) { s in
                        card(s, EDCLook.go)
                        if asking?.id == s.id {
                            HStack(spacing: 8) {
                                Text("Remove \u{201C}\(s.name)\u{201D}?").font(.system(.callout, weight: .semibold)).foregroundStyle(Theme.ink)
                                Spacer(minLength: 4)
                                Button("Keep") { asking = nil }.buttonStyle(SmallOutlineButtonStyle(tint: blue)).focusEffectDisabled().accessibilityIdentifier("set-keep")
                                Button("Remove") { model.change(named: "Remove \(s.name)") { $0.removeNotebookSet(id: s.id) }; asking = nil }
                                    .buttonStyle(SmallOutlineButtonStyle(tint: AppSection.actions.color)).focusEffectDisabled().accessibilityIdentifier("set-remove-yes")
                            }
                        }
                    }
                    if now.parts.isEmpty, !now.week, now.pouch.isEmpty {
                        Text("Put something on the parts first; then you can save it here under a name.").font(.system(.footnote)).foregroundStyle(Theme.muted)
                            .fixedSize(horizontal: false, vertical: true).accessibilityIdentifier("sets-nothing")
                    } else {
                        Text("Save the parts as they are now").font(.system(.callout)).foregroundStyle(Theme.ink)
                        HStack(spacing: 8) {
                            TextField("Its name", text: $name).focused($typing).textFieldStyle(.plain).font(.system(.body)).foregroundStyle(Theme.ink).onSubmit(save)
                                .padding(.horizontal, 10).frame(minHeight: Metrics.tap)
                                .background(RoundedRectangle(cornerRadius: 8).fill(Theme.card))
                                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.line, lineWidth: 1))
                                .onChange(of: name) { _, v in problem = ""; if v.count > NotebookSet.longest { name = String(v.prefix(NotebookSet.longest)) } }
                                .accessibilityIdentifier("set-name")
                            Button("Save", action: save).buttonStyle(HeaderButtonStyle(tint: EDCLook.goFill)).focusEffectDisabled().accessibilityIdentifier("set-save")
                        }
                        if !problem.isEmpty {
                            Text(problem).font(.system(.subheadline, weight: .semibold)).foregroundStyle(AppSection.actions.color)
                                .fixedSize(horizontal: false, vertical: true).accessibilityIdentifier("set-problem")
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 16).padding(.bottom, 24)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        #if os(macOS)
        .frame(minWidth: 520, minHeight: 600)
        #endif
        .accessibilityElement(children: .contain).accessibilityIdentifier("sets-page")
    }

    private func save() {
        var said = ""
        let kept = model.change(named: "Save a notebook") { said = $0.saveNotebookSet(name: name, parts: now.parts, week: now.week, pouch: now.pouch) }
        if said.isEmpty, kept { name = ""; typing = false } else { problem = said.isEmpty ? "Not saved. Try again." : said }
    }

    private func card(_ s: NotebookSet, _ tint: Color) -> some View {
        HStack(spacing: 6) {
            Button { take(s); dismiss() } label: {
                HStack(alignment: .top, spacing: 10) {
                    Text(s.name).font(.system(.callout, weight: .semibold)).foregroundStyle(tint).frame(width: 92, alignment: .leading).multilineTextAlignment(.leading)
                    Text(Self.words(s, pouch: model.library.edcPouch(id: s.pouch)?.name, name: model.library.templateName)).font(.system(.footnote)).foregroundStyle(Theme.ink)
                        .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 12).padding(.vertical, 8).frame(minHeight: Metrics.tap)
                .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: 1))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain).focusEffectDisabled().accessibilityIdentifier("set-\(s.own ? "own-\(s.name)" : s.id)")
            if s.own {
                Button("Remove") { asking = s }.buttonStyle(SmallOutlineButtonStyle(tint: AppSection.actions.color)).focusEffectDisabled()
                    .accessibilityLabel("Remove \(s.name)").accessibilityIdentifier("set-remove-\(s.name)")
            }
        }
    }

    /// "Week, To do, Dive (4), 2 free"
    static func words(_ s: NotebookSet, pouch: String?, name of: (NotebookTemplate) -> String = \.title) -> String {
        var names: [(String, Int)] = []
        for n in 1...8 {
            let name = s.parts[n].map(of) ?? (n == 1 && s.week ? "Week" : n == 8 ? pouch.map { "List of \($0)" } ?? "" : "")
            if name.isEmpty { continue }
            if let k = names.firstIndex(where: { $0.0 == name }) { names[k].1 += 1 } else { names.append((name, 1)) }
        }
        let free = 8 - names.map(\.1).reduce(0, +)
        return (names.map { $0.1 > 1 ? "\($0.0) (\($0.1))" : $0.0 } + (free > 0 ? ["\(free) free"] : [])).joined(separator: ", ")
    }
}
