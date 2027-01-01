import Foundation

// Which lists get a search, and how his own lists become the rows of SearchPick (0.149). No screen in here:
// the tests of the Core package read this file and SearchPick.swift through links.
enum PickRows {
    /// A list with more rows than this has a search.
    static let limit = 10
    static func long(_ count: Int) -> Bool { count > limit }

    /// Whether a list on its page shows its search: while it is long, and as long as something is typed — a list that gets
    /// short while he picks from it must never hide the words that narrow it.
    static func field(_ count: Int, _ typed: String) -> Bool { long(count) || !typed.isEmpty }

    /// The rows in their own order. One with the id "" ("No template", "No bag") is the "none" row: on top, and gone
    /// while something else is typed; `none` adds one. A second row with the same id is left out, as ids must differ.
    static func items(_ rows: [(id: String, name: String)], section: String = "", none: String? = nil) -> [PickItem<String>] {
        var seen = Set<String>()
        let all = (none.map { [(id: "", name: $0)] } ?? []) + rows
        return all.compactMap { r in
            guard seen.insert(r.id).inserted else { return nil }
            return PickItem(id: r.id, name: r.name, section: r.id.isEmpty ? "" : section, pinned: r.id.isEmpty)
        }
    }

    /// The places of the names that answer what is typed, the best first; nothing typed: all, in their own order.
    static func order(_ typed: String, _ names: [String]) -> [Int] {
        guard searching(typed) else { return Array(names.indices) }
        return PickSearch.hits(typed, in: names.enumerated().map { PickItem(id: $0.offset, name: $0.element) }).map(\.id)
    }

    /// The name a new entry would get: nil when nothing is typed or it is one of the names already.
    static func newName(_ typed: String, _ names: [String]) -> String? {
        PickSearch.newName(typed, in: names.enumerated().map { PickItem(id: $0.offset, name: $0.element) })
    }

    /// The row Return takes, as a place in `names`; `names.count` = the new entry on offer. Where new names are allowed
    /// only the very name takes a row, never one that merely has the letters ("bath" is not Bathroom).
    static func marked(_ typed: String, _ names: [String], takesNew: Bool) -> Int? {
        guard searching(typed) else { return nil }
        if takesNew {
            if newName(typed, names) != nil { return names.count }
            return PickSearch.exact(typed, in: names.enumerated().map { PickItem(id: $0.offset, name: $0.element) })?.id
        }
        return order(typed, names).first
    }

    static func searching(_ typed: String) -> Bool { !PickSearch.fold(typed).isEmpty }
}

/// What Return takes in an open drop-down: a row, kept by its own key and never by its place (rows come, go and change
/// places under an open list, from another device too), or the offer of a new entry after the last row.
enum PickLit: Equatable {
    case row(String), offer

    /// The one at a place among the rows' keys; one past the last = the offer.
    init?(place: Int, in keys: [String]) {
        if keys.indices.contains(place) { self = .row(keys[place]) } else if place == keys.count { self = .offer } else { return nil }
    }
    /// Its place now; nil once its row is gone.
    func place(in keys: [String]) -> Int? {
        switch self { case .row(let key): return keys.firstIndex(of: key); case .offer: return keys.count }
    }
}
