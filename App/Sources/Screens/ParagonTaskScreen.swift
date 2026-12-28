import SwiftUI
import PackingLibrary

/// A small window: a task for PARAGON's Inbox, its words filled in and his to change (0.139, his ask).
struct ParagonTaskScreen: View {
    let words: String
    /// Once the line is written: the page under this window says so.
    let saved: () -> Void
    static let sent = "On its way to PARAGON\u{2019}s Inbox. It is there when you next open PARAGON."

    @Environment(\.dismiss) private var dismiss
    @State private var text: String
    @State private var problem = ""
    /// Written, or being written: a second press of Save sends no second task.
    @State private var sent = false
    @FocusState private var typing: Bool

    init(words: String, saved: @escaping () -> Void) {
        self.words = words; self.saved = saved
        _text = State(initialValue: words)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Button("Cancel") { dismiss() }
                    .buttonStyle(BarCancelStyle(tint: EDCLook.paragon)).focusEffectDisabled()
                    .keyboardShortcut(.cancelAction).accessibilityIdentifier("paragon-task-cancel")
                Spacer()
                Text("Task in PARAGON").font(.system(.headline)).foregroundStyle(Theme.ink)
                Spacer()
                Button("Save") { save() }
                    .buttonStyle(HeaderButtonStyle(tint: EDCLook.paragonFill)).focusEffectDisabled()
                    .commandS { save() }.accessibilityIdentifier("paragon-task-save")
            }
            .needsLine($problem, typed: text, id: "paragon-task-problem")
            TextField("What is to be done", text: $text, axis: .vertical).textFieldStyle(.plain)
                .font(.system(.body)).foregroundStyle(Theme.ink).lineLimit(1...5).focused($typing)
                .padding(.horizontal, 10).padding(.vertical, 7)
                .background(RoundedRectangle(cornerRadius: 8).fill(Theme.card))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.line, lineWidth: 1))
                .accessibilityIdentifier("paragon-task-text")
            Text("It goes to PARAGON\u{2019}s Inbox as a task.").font(.system(.footnote)).foregroundStyle(Theme.muted)
            Spacer(minLength: 0)
        }
        .padding(16)
        .background(Theme.bg.ignoresSafeArea())
        .onAppear { typing = true }
        .asksBeforeDiscarding(text != words) { dismiss() }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("paragon-task-page")
        #if os(macOS)
        .frame(width: 420, height: 170)
        #else
        .presentationDetents([.medium])
        #endif
    }

    private func save() {
        guard !sent else { return }
        guard text.contains(where: { !$0.isWhitespace }) else { problem = "Type the task first."; return }
        let fm = FileManager.default
        let root: URL?
        if AMSPackingApp.testing {
            root = ProcessInfo.processInfo.arguments.contains("-noParagon") ? nil : fm.temporaryDirectory.appendingPathComponent("doors")
            if let root { try? fm.createDirectory(at: root, withIntermediateDirectories: true) }
        } else {
            root = PageSender.connected ? fm.containerURL(forSecurityApplicationGroupIdentifier: PageSender.group) : nil
        }
        guard let root else { problem = "Not saved: PARAGON\u{2019}s folder cannot be reached from this app."; return }
        sent = true
        do {
            try ParagonTask.add(root: root, words: text, now: Date())
            saved(); dismiss()
        } catch { sent = false; problem = "Not saved: PARAGON\u{2019}s waiting list could not be written. Try again." }
    }
}
