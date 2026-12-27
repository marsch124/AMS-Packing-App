import Foundation

// A scanned notebook page, put where another AMS app takes things in by itself (0.136). Each writes
// exactly what that app's own share page writes — read from their code on 27 Dec 2026, spec 07:
// if one of them changes its waiting list, this file follows.
public enum ScanDoors {

    /// PARAGON's Inbox: the picture in `capture-files/<id>/0/`, then ONE line at the end of
    /// `capture-outbox.jsonl`. `root`: PARAGON's shared folder. Filed when PARAGON is next in front.
    public static func toParagon(root: URL, jpeg: Data, name: String, words: String, now: Date) throws {
        let id = UUID().uuidString, relative = "\(id)/0/\(name)"
        let file = root.appendingPathComponent("capture-files").appendingPathComponent(relative)
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try jpeg.write(to: file, options: .atomic)
        var line = try JSONSerialization.data(withJSONObject: [
            "id": id, "text": words, "target": ["inbox": [String: String]()], "asTask": false,
            "createdAt": ISO8601DateFormatter().string(from: now), "files": [relative],
        ] as [String: Any], options: [.withoutEscapingSlashes])
        line.append(0x0A)
        // O_APPEND: a line PARAGON's share page writes at the same moment is not lost.
        let fd = open(root.appendingPathComponent("capture-outbox.jsonl").path, O_WRONLY | O_APPEND | O_CREAT, 0o644)
        guard fd >= 0 else { throw CocoaError(.fileWriteUnknown) }
        let handle = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
        defer { try? handle.close() }
        try handle.write(contentsOf: line)
    }

    /// Seedboard has no inbox: its waiting list, for a NEW board. `share`: pages of one scan share it,
    /// and so land on one board; the first of them brings the board's name. Taken in when Seedboard is
    /// next in front.
    public static func toSeedboard(root: URL, jpeg: Data, share: UUID, title: String?, now: Date) throws {
        let folder = root.appendingPathComponent("Seedboard/arrivals"), pictures = folder.appendingPathComponent("pictures")
        try FileManager.default.createDirectory(at: pictures, withIntermediateDirectories: true)
        let id = UUID().uuidString, picture = "\(id).jpg"
        try jpeg.write(to: pictures.appendingPathComponent(picture), options: .atomic)
        let when = now.timeIntervalSinceReferenceDate
        var rows: [[String: Any]] = []
        if let title { rows.append(["id": UUID().uuidString, "share": share.uuidString, "board": "new", "kind": "text", "words": title, "when": when]) }
        rows.append(["id": id, "share": share.uuidString, "board": "new", "kind": "picture", "words": "", "picture": picture, "when": when])
        var add = Data()
        for r in rows { add.append(try JSONSerialization.data(withJSONObject: r)); add.append(0x0A) }
        var kept = false, problem: NSError?
        NSFileCoordinator().coordinate(writingItemAt: folder.appendingPathComponent("arrivals.jsonl"), options: [], error: &problem) { url in
            var all = Data()
            if FileManager.default.fileExists(atPath: url.path) {
                // A list that cannot be read is left alone, never written over.
                guard let have = try? Data(contentsOf: url) else { return }
                all = have
                if let last = all.last, last != 0x0A { all.append(0x0A) }
            }
            all.append(add)
            kept = (try? all.write(to: url, options: .atomic)) != nil
        }
        if !kept {
            try? FileManager.default.removeItem(at: pictures.appendingPathComponent(picture))
            throw problem ?? CocoaError(.fileWriteUnknown)
        }
    }

    /// Hand Over's Inbox in iCloud Drive (`inbox`): what it is first, then the finished file — the Mac
    /// app takes it by itself.
    public static func toHandOver(inbox: URL, jpeg: Data, name: String, now: Date) throws {
        let fm = FileManager.default
        try fm.createDirectory(at: inbox, withIntermediateDirectories: true)
        let base = (name as NSString).deletingPathExtension
        var free = name, n = 2
        while ["", ".handover-meta", ".receipt"].contains(where: { fm.fileExists(atPath: inbox.appendingPathComponent(free + $0).path) }) {
            free = "\(base) \(n).jpg"; n += 1
        }
        let meta = inbox.appendingPathComponent(free + ".handover-meta")
        try JSONSerialization.data(withJSONObject: ["kind": "file", "createdAt": ISO8601DateFormatter().string(from: now)]).write(to: meta, options: .atomic)
        var kept = false, problem: NSError?
        NSFileCoordinator().coordinate(writingItemAt: inbox.appendingPathComponent(free), options: .forReplacing, error: &problem) { url in
            kept = (try? jpeg.write(to: url, options: .atomic)) != nil
        }
        if !kept { try? fm.removeItem(at: meta); throw problem ?? CocoaError(.fileWriteUnknown) }
    }
}
