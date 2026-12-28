import Foundation

/// What a scan did not give (0.139): nothing that failed is passed over in silence.
public struct ScanReport: Equatable, Sendable {
    /// Pictures looked at.
    public private(set) var pictures = 0
    /// Of them, those without one page that could be read.
    public private(set) var empty = 0
    /// Pictures that could not be opened, by name ("" = it has none).
    public private(set) var unopened: [String] = []
    /// Pictures left when he stopped the reading.
    public private(set) var unread = 0
    /// A picture with room for more small notebooks than were found in it.
    public private(set) var roomy = false
    private struct Sheet: Equatable { var number: Int?; var whole = false; var pages = Set<Int>() }
    private var sheets: [String: Sheet] = [:]
    private var order: [String] = []

    public init() {}

    public mutating func couldNotOpen(_ name: String) { unopened.append(name) }
    public mutating func notRead(_ n: Int) { unread += n }

    /// `room`: how many parts of this size the picture has room for, when it is cut to the paper's edges; else 0.
    public mutating func add(_ found: [(ref: NotebookRef?, page: Int)], room: Double = 0) {
        pictures += 1
        guard !found.isEmpty else { empty += 1; return }
        var here: [String: Set<Int>] = [:]
        for f in found {
            // Sheets without a number cannot be told apart: each picture counts by itself.
            let key = f.ref?.id ?? "-\(pictures)"
            if sheets[key] == nil { order.append(key); sheets[key] = Sheet(number: f.ref?.number) }
            sheets[key]!.pages.insert(f.page); here[key, default: []].insert(f.page)
        }
        // A5 or A6, uncut: a whole notebook can go unread beside one that was.
        if found.contains(where: { $0.ref.map { $0.size != .a4 } == true }), room >= 8 * Double(here.count) + 4 { roomy = true }
        // One page, or two side by side in the open booklet, is no whole sheet; three are.
        for (key, pages) in here where pages.count > 2 || room >= 6 { sheets[key]!.whole = true }
    }

    /// Pages of a whole sheet found in none of the scan's pictures.
    public var missing: [(number: Int?, pages: [Int])] {
        order.compactMap { key in
            guard let s = sheets[key], s.whole else { return nil }
            let gone = (1...8).filter { !s.pages.contains($0) }
            return gone.isEmpty ? nil : (s.number, gone)
        }
    }

    /// In plain words, a line for each thing; empty = everything was read.
    public var words: [String] {
        var out = unopenedWords
        if empty > 0 { out.append(empty == 1 ? "1 of \(pictures) pictures had no page that could be read." : "\(empty) of \(pictures) pictures had no page that could be read.") }
        for m in missing {
            let list = m.pages.count == 1 ? "page \(m.pages[0])" : "pages \(m.pages.dropLast().map(String.init).joined(separator: ", ")) and \(m.pages.last!)"
            out.append("Not in this scan: \(list) of \(m.number.map { "Notebook \($0)" } ?? "the sheet").")
        }
        if roomy { out.append("There may be another notebook in the picture that could not be read. Cut them apart and scan again.") }
        return out
    }

    public var unopenedWords: [String] {
        let left = unread == 0 ? [] : [unread == 1 ? "1 picture was not read." : "\(unread) pictures were not read."]
        guard !unopened.isEmpty else { return left }
        let names = unopened.filter { !$0.isEmpty }
        return ["\(unopened.count == 1 ? "1 picture" : "\(unopened.count) pictures") could not be opened\(names.isEmpty ? "" : ": " + names.joined(separator: ", "))."] + left
    }
}

extension Notebook {
    /// What a page is called as a file and in PARAGON. `page` 0: not known.
    public static func pageName(number: Int?, page: Int, stamp: String) -> String {
        "Notebook\(number.map { " \($0)" } ?? "")\(page > 0 ? " page \(page)" : ""), \(stamp)"
    }
}
