import Foundation

/// A task for PARAGON's Inbox (0.139, his ask): ONE line at the end of its waiting list, `capture-outbox.jsonl` in
/// PARAGON's shared folder. Read from PARAGON's own code on 28 Dec 2026 (`CaptureItem`, `Vault.capture`): with
/// `asTask` true and no `files` it files "- [ ] words" when it is next in front. Spec 02 section 18.
public enum ParagonTask {
    /// `root`: PARAGON's shared folder. Throws when the line could not be written.
    public static func add(root: URL, words: String, now: Date) throws {
        let clean = words.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }.joined(separator: " ")
        guard !clean.isEmpty else { throw CocoaError(.fileWriteUnknown) }
        var line = try JSONSerialization.data(withJSONObject: [
            "id": UUID().uuidString, "text": clean, "target": ["inbox": [String: String]()], "asTask": true,
            "createdAt": ISO8601DateFormatter().string(from: now),
        ] as [String: Any], options: [.withoutEscapingSlashes])
        line.append(0x0A)
        // O_APPEND: a line PARAGON's share page writes at the same moment is not lost.
        let fd = open(root.appendingPathComponent("capture-outbox.jsonl").path, O_WRONLY | O_APPEND | O_CREAT, 0o644)
        guard fd >= 0 else { throw CocoaError(.fileWriteUnknown) }
        let handle = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
        defer { try? handle.close() }
        try handle.write(contentsOf: line)
    }

    /// The words the window opens with: "Power bank (EDC Office)".
    public static func words(thing: String, pouch: String) -> String { pouch.isEmpty ? thing : "\(thing) (\(pouch))" }
}
