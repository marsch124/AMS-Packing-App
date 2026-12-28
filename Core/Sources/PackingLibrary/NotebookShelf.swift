import Foundation
import PackingCore

// The shelf (0.141): scanned notebook pages, each a picture and a small text file beside it in ONE folder on
// this device. 🚨 Not in the synced store, on purpose: every tick there reads all pictures again, AMS
// Inventory offers a picture that belongs to no thing for removal, and one refused record stops the whole
// sync. So nothing of the library — a restore, a clean-up, the other device — can touch a page.

public struct ShelfPage: Equatable, Sendable, Identifiable {
    public var id: String
    /// 1…8; 0 when only the picture is left.
    public var page: Int
    public var at: Date
    /// nil: a sheet printed before notebooks had numbers.
    public var ref: NotebookRef?
    /// His own icons circled on it: id → its name then.
    public var folders: [String: String]
    /// What was read of the handwriting; nil = not read yet.
    public var words: String?
}

public struct NotebookShelf: Sendable {
    public let folder: URL
    public init(folder: URL) { self.folder = folder }

    public func picture(_ id: String) -> URL { folder.appendingPathComponent("\(id).jpg") }
    private func note(_ id: String) -> URL { folder.appendingPathComponent("\(id).json") }

    /// The picture first, then its note: closed in between, the page is still there.
    public func add(jpeg: Data, page: Int, ref: NotebookRef?, folders: [String: String] = [:], at: Date) throws -> ShelfPage {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let p = ShelfPage(id: UUID().uuidString, page: page, at: at, ref: ref, folders: folders, words: nil)
        try jpeg.write(to: picture(p.id), options: .atomic)
        do { try write(p) } catch { try? FileManager.default.removeItem(at: picture(p.id)); throw error }
        return p
    }

    private func write(_ p: ShelfPage) throws {
        var o = (try? Data(contentsOf: note(p.id))).flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] } ?? [:]
        o["page"] = p.page; o["at"] = p.at.timeIntervalSince1970; o["folders"] = p.folders
        if let w = p.words { o["words"] = w }
        if let r = p.ref {
            o["notebook"] = ["id": r.id, "number": r.number, "start": r.start, "size": r.size.rawValue, "pattern": r.pattern.rawValue, "icons": r.icons, "week": r.week, "list": r.list] as [String: Any]
        }
        try JSONSerialization.data(withJSONObject: o, options: [.sortedKeys]).write(to: note(p.id), options: .atomic)
    }

    /// Every page, newest first. A picture whose note is missing or broken is shown all the same.
    /// Throws when the folder is there but cannot be read: an empty shelf would be a lie.
    public func pages() throws -> [ShelfPage] {
        guard FileManager.default.fileExists(atPath: folder.path) else { return [] }
        return try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.creationDateKey])
            .filter { $0.pathExtension == "jpg" }.map(read)
            .sorted { ($0.at, $1.page, $0.id) > ($1.at, $0.page, $1.id) }
    }

    private func read(_ url: URL) -> ShelfPage {
        let id = url.deletingPathExtension().lastPathComponent
        let o = (try? Data(contentsOf: note(id))).flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] } ?? [:]
        var ref: NotebookRef?
        if let n = o["notebook"] as? [String: Any], let nid = n["id"] as? String, let number = n["number"] as? Int {
            ref = NotebookRef(id: nid, number: number, start: n["start"] as? String ?? "", size: NotebookSize(rawValue: n["size"] as? String ?? "") ?? .a4,
                              pattern: NotebookPattern(rawValue: n["pattern"] as? String ?? "") ?? .dots, icons: n["icons"] as? [String] ?? [],
                              week: n["week"] as? Bool ?? false, list: n["list"] as? Bool ?? false)
        }
        let at = (o["at"] as? Double).map(Date.init(timeIntervalSince1970:)) ?? (try? url.resourceValues(forKeys: [.creationDateKey]))?.creationDate
        return ShelfPage(id: id, page: o["page"] as? Int ?? 0, at: at ?? .distantPast, ref: ref, folders: o["folders"] as? [String: String] ?? [:], words: o["words"] as? String)
    }

    public func setWords(_ id: String, _ words: String) throws { try change(id) { $0.words = words } }
    /// Into a folder of his own icon.
    public func put(_ id: String, in icon: String, named name: String) throws { try change(id) { $0.folders[icon] = name } }

    private func change(_ id: String, _ body: (inout ShelfPage) -> Void) throws {
        // Removed meanwhile: not written back.
        guard FileManager.default.fileExists(atPath: picture(id).path) else { return }
        var p = read(picture(id))
        body(&p); try write(p)
    }

    public func remove(_ id: String) throws {
        if FileManager.default.fileExists(atPath: picture(id).path) { try FileManager.default.removeItem(at: picture(id)) }
        try? FileManager.default.removeItem(at: note(id))
    }

    // MARK: Looking

    /// Every word typed must be in the page: its handwriting, its folders or its notebook's number.
    public static func find(_ query: String, in pages: [ShelfPage]) -> [ShelfPage] {
        func plain(_ s: String) -> String { s.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en_US_POSIX")) }
        let asked = plain(query).split(whereSeparator: \.isWhitespace)
        guard !asked.isEmpty else { return pages }
        return pages.filter { p in
            let all = plain([p.words ?? "", p.folders.values.joined(separator: " "), p.ref.map { "notebook \($0.number)" } ?? ""].joined(separator: " "))
            return asked.allSatisfy { all.contains($0) }
        }
    }

    public struct Group: Equatable, Sendable, Identifiable {
        public var id: String
        public var ref: NotebookRef?
        public var pages: [ShelfPage]
    }

    /// By notebook, the newest scan's first; in each, pages 1 to 8, the newest scan of a page first.
    public static func byNotebook(_ pages: [ShelfPage]) -> [Group] {
        var order: [String] = [], groups: [String: Group] = [:]
        for p in pages.sorted(by: { $0.at > $1.at }) {
            let key = p.ref?.id ?? ""
            if groups[key] == nil { order.append(key); groups[key] = Group(id: key, ref: p.ref, pages: []) }
            groups[key]!.pages.append(p)
        }
        return order.map { k in
            var g = groups[k]!; g.pages.sort { ($0.page, $1.at) < ($1.page, $0.at) }; return g
        }
    }
}
