import Foundation
import PackingCore

// The things of the EDC pouches (0.140 — his picks 21, 22, 26, 29, 31, 34, 46 and 47 of 28 Dec 2026).
//
// Nothing here is a new kind of record. In the pouch's own `edc` key, beside its list (0.138 and AMS Inventory
// keep them unread, and `contents` stays the plain list of things, so every version shows them all):
//   heads   [{id, words, things}]     his small headings; `things` = what stood under it; the topmost one still there is its place
//   dots    {photo, list: [{id, x, y}]}   the numbered dots on "Packed, open"; x and y are parts of the picture
//   days    {thing: "2026-12-28"}     the day it was last ticked here, put in, or answered with Keep
// On a thing of its own:
//   edcWishes  (the pouch)  [{id, name, words, link, photo, at}]
//   edcBroken  (a thing)    {words, day}
// A wish's photo is ALSO kept as a paper of the pouch, so 0.138's "photos nothing shows" never offers it either.
// It is not shown among the papers, and does not count as one (Papers.swift).

public let EDC_WISHES_KEY = "edcWishes"
public let EDC_BROKEN_KEY = "edcBroken"
/// A thing is asked about after a year, and not again for a year.
let EDC_YEAR = 365

// MARK: - Headings (22)

public struct EDCHead: Equatable, Sendable, Identifiable {
    public var id: String
    public var words: String
    /// The things under it when it was saved, first one first.
    public var things: [String]
    public init(id: String, words: String, things: [String]) { self.id = id; self.words = words; self.things = things }
}

/// One line of a pouch's Edit: a thing by its id, or a heading of his.
public struct EDCEditLine: Equatable, Sendable, Identifiable {
    public var id: String
    public var name: String
    public var isHead: Bool
    public init(id: String, name: String, isHead: Bool = false) { self.id = id; self.name = name; self.isHead = isHead }
}

/// The lines under one heading; what stands above his first heading has none.
public struct EDCGroup: Equatable, Sendable, Identifiable {
    public var id: String { head?.id ?? "" }
    public var head: EDCHead?
    public var things: [String]
}

extension EDCRow {
    /// Still something to do: not packed, not charged, or care due. Left behind and broken are nothing to do.
    public var waits: Bool { !aside && broken.isEmpty && (!packed || charged == false || !careDue.isEmpty) }
}

extension Library {
    static func edcObject(_ it: Item?) -> [String: JSONValue] {
        guard case .object(let o)? = it?.extra[EDC_KEY] else { return [:] }
        return o
    }

    /// One key of a pouch, all others left as they are.
    mutating func writePouch(_ id: String, _ key: String, _ value: JSONValue?) {
        guard edcPouch(id: id) != nil else { return }
        _ = updateThing(id: id) { it in
            var o = Library.edcObject(it); o[key] = value; it.extra[EDC_KEY] = .object(o)
        }
    }

    static func edcHeads(_ it: Item?) -> [EDCHead] {
        guard case .array(let a)? = edcObject(it)["heads"] else { return [] }
        var seen = Set<String>()
        return a.compactMap { h in
            let id = h["id"]?.stringValue ?? "", words = jsTrim(h["words"]?.stringValue ?? "")
            guard !id.isEmpty, !words.isEmpty, seen.insert(id).inserted else { return nil }
            return EDCHead(id: id, words: words, things: (h["things"]?.arrayValue ?? []).compactMap(\.stringValue))
        }
    }

    private static func headJSON(_ h: EDCHead) -> JSONValue {
        .object(["id": .string(h.id), "words": .string(h.words), "things": .array(h.things.map { .string($0) })])
    }

    /// Each thing under one heading only: two made one can be listed twice, and the lower heading would jump up.
    static func headsOnce(_ it: inout Item) {
        let was = edcHeads(it)
        var seen = Set<String>()
        let once = was.map { h in EDCHead(id: h.id, words: h.words, things: h.things.filter { seen.insert($0).inserted }) }
        guard once != was else { return }
        var o = edcObject(it); o["heads"] = .array(once.map(headJSON)); it.extra[EDC_KEY] = .object(o)
    }

    /// His list, group by group. A heading stands before the topmost of its things still in the pouch; one that
    /// has none left stands before the next heading, or last. A thing belongs to the heading above it.
    static func edcGroups(contents: [String], heads: [EDCHead]) -> [EDCGroup] {
        let at = Dictionary(contents.enumerated().map { ($1, $0) }, uniquingKeysWith: { a, _ in a })
        var places: [Int] = [], next = contents.count
        for h in heads.reversed() {
            let p = h.things.compactMap { at[$0] }.min() ?? next
            places.insert(p, at: 0); next = p
        }
        var out = [EDCGroup(head: nil, things: [])]
        for i in 0...contents.count {
            for (h, p) in zip(heads, places) where p == i { out.append(EDCGroup(head: h, things: [])) }
            if i < contents.count { out[out.count - 1].things.append(contents[i]) }
        }
        return out.filter { $0.head != nil || !$0.things.isEmpty }
    }

    /// The headings with what stands under each of them NOW, before a thing comes or goes: so none jumps when its
    /// first thing leaves. `adding` goes under the last one, as he sees it.
    mutating func keepHeads(_ id: String, adding: String? = nil) {
        let was = Library.edcHeads(items.first { $0.id == id })
        guard !was.isEmpty else { return }
        var heads = edcGroups(id: id).compactMap { g in g.head.map { EDCHead(id: $0.id, words: $0.words, things: g.things) } }
        if let adding { heads[heads.count - 1].things.append(adding) }
        if heads != was { writePouch(id, "heads", .array(heads.map(Library.headJSON))) }
    }

    public func edcGroups(id: String) -> [EDCGroup] {
        guard let p = edcPouch(id: id) else { return [] }
        return Library.edcGroups(contents: p.contents, heads: Library.edcHeads(items.first { $0.id == id }))
    }

    /// The lines of Edit, headings among the things. What is given away or put aside is there too: Save must
    /// not drop it unseen.
    public func edcEditLines(id: String) -> [EDCEditLine] {
        edcGroups(id: id).flatMap { g -> [EDCEditLine] in
            (g.head.map { [EDCEditLine(id: $0.id, name: $0.words, isHead: true)] } ?? [])
                + g.things.compactMap { t in items.first { $0.id == t }.map { EDCEditLine(id: t, name: $0.name) } }
        }
    }

    /// Edit, saved with its headings: `saveEDC` for the pouch and its things, then the headings if he changed
    /// their words or what stands where. One the other device made meanwhile stays.
    public mutating func saveEDC(id: String, name: String, icon: String, colour: String,
                                 lines: [EDCEditLine], opened: [EDCEditLine], today: String) -> String {
        if lines.contains(where: { $0.isHead && jsTrim($0.name).isEmpty }) { return "A heading has no words. Type them, or remove it with \u{2715}." }
        var next = self
        let said = next.saveEDC(id: id, name: name, icon: icon, colour: colour,
                                rows: lines.filter { !$0.isHead }.map { ($0.id, $0.name) },
                                opened: opened.filter { !$0.isHead }.map { ($0.id, $0.name) }, today: today)
        guard said.isEmpty else { return said }
        let words = { (l: [EDCEditLine]) in l.filter(\.isHead).map { [$0.id, jsTrim($0.name)] } }
        if lines.map(\.id) != opened.map(\.id) || words(lines) != words(opened) {
            var heads: [EDCHead] = []
            for l in lines {
                if l.isHead { heads.append(EDCHead(id: l.id, words: jsTrim(l.name), things: [])) }
                else if !heads.isEmpty { heads[heads.count - 1].things.append(l.id) }
            }
            // Put in on the other device meanwhile: it stands last.
            let mine = Set(lines.map(\.id))
            if !heads.isEmpty { heads[heads.count - 1].things += (next.edcPouch(id: id)?.contents ?? []).filter { !mine.contains($0) } }
            let known = Set((lines + opened).filter(\.isHead).map(\.id))
            heads += Library.edcHeads(next.items.first { $0.id == id }).filter { !known.contains($0.id) }
            if !heads.isEmpty || Library.edcObject(next.items.first { $0.id == id })["heads"] != nil {
                next.writePouch(id, "heads", .array(heads.map(Library.headJSON)))
            }
        }
        self = next
        return ""
    }

    // MARK: - Single examples (21)

    /// The examples of this pouch's kit that are not in it yet. `mine`: a thing of his by that name is used.
    public func edcExampleChoices(id: String, matching query: String = "") -> [(example: EDCExample, mine: Bool)] {
        guard let p = edcPouch(id: id), let kit = Library.edcKit(p.name) else { return [] }
        let there = Set(p.contents.compactMap { t in items.first { $0.id == t }.map { normName($0.name) } }), q = normName(query)
        return kit.compactMap { e in
            let n = normName(e.name)
            guard !there.contains(n), q.isEmpty || n.contains(q) else { return nil }
            let have = items.first { normName($0.name) == n }
            if let h = have, !Library.canBeExample(h) { return nil }
            return (e, have != nil)
        }
    }

    private static func edcKit(_ name: String) -> [EDCExample]? {
        let n = normName(name)
        return edcExamples.first { normName($0.key) == n || normName(String($0.key.dropFirst(4))) == n }?.value.things
    }

    /// One example into the pouch. A thing of his by that name is only put in: nothing is written on it.
    @discardableResult
    public mutating func addEDCExample(id: String, name: String, today: String, picture: (String) -> Data?) -> Bool {
        guard let c = edcExampleChoices(id: id).first(where: { $0.example.name == name }) else { return false }
        let his = c.mine ? items.first { normName($0.name) == normName(name) }?.id : nil
        guard let thing = his ?? exampleThing(c.example, today: today, picture: picture) else { return false }
        return addToEDC(id: id, thingId: thing, today: today)
    }

    // MARK: - To buy (26, 46)

    /// Is it on To buy, not bought yet? A line he typed himself with its name counts.
    public func isOnToBuy(_ it: Item) -> Bool {
        actions.contains { $0.kind == "shopping" && !$0.done && ($0.itemId == it.id || ($0.itemId.isEmpty && normName($0.text) == normName(it.name))) }
    }

    /// Used up, or a replacement for a broken one: onto To buy, once.
    public mutating func putOnToBuy(thingId: String) {
        guard let it = items.first(where: { $0.id == thingId }), !isOnToBuy(it) else { return }
        _ = addToBuyList(thing: it)
    }

    // MARK: - Broken (46)

    /// "Broken: the zip", "Broken", or "" = it is not.
    public static func brokenWords(_ it: Item) -> String {
        guard case .object(let o)? = it.extra[EDC_BROKEN_KEY] else { return "" }
        let w = jsTrim(o["words"]?.stringValue ?? "")
        return w.isEmpty ? "Broken" : "Broken: \(w)"
    }
    public static func brokenDay(_ it: Item) -> String { it.extra[EDC_BROKEN_KEY]?["day"]?.stringValue ?? "" }

    /// Broken: out of every pouch's check, until he says it is fixed. It stays on their lists.
    public mutating func setBroken(thingId: String, words: String, today: String) {
        guard let it = items.first(where: { $0.id == thingId }), it.extra[EDC_KEY] == nil else { return }
        let since = Library.brokenDay(it)
        let holding = edcPouches().filter { $0.contents.contains(thingId) }.map(\.id)
        for id in holding {
            change(id) { p in
                p.packed.remove(thingId); p.charged.remove(thingId); p.aside.remove(thingId)
                // Not looked for on coming home either. Was it the only tick there, that check is over.
                p.missing.remove(thingId); p.missingWas.remove(thingId)
                if p.back.remove(thingId) != nil, p.back.isEmpty { p.missing = p.missingWas; p.missingWas = []; p.backAt = "" }
            }
        }
        _ = updateThing(id: thingId) {
            $0.extra[EDC_NOW_KEY] = nil
            $0.extra[EDC_BROKEN_KEY] = .object(["words": .string(jsTrim(words)), "day": .string(since.isEmpty ? today : since)])
        }
        for id in holding { settleEDC(id, today: today) }
    }

    public mutating func setFixed(thingId: String, today: String) {
        guard items.contains(where: { $0.id == thingId && $0.extra[EDC_BROKEN_KEY] != nil }) else { return }
        _ = updateThing(id: thingId) { $0.extra[EDC_BROKEN_KEY] = nil }
        for p in edcPouches() where p.contents.contains(thingId) { settleEDC(p.id, today: today) }
    }

    // MARK: - Not needed for a year? (29)

    /// The days counted in a pouch: by thing, the last one it was ticked there, put in, or kept.
    static func edcDays(_ it: Item?) -> [String: String] {
        guard case .object(let o)? = edcObject(it)["days"] else { return [:] }
        return o.compactMapValues { v in v.stringValue.flatMap { isYMD($0) ? $0 : nil } }
    }

    /// Counted from today for these, and for every thing of the pouch that has no day yet.
    mutating func countDays(_ id: String, _ things: [String], today: String) {
        guard let p = edcPouch(id: id), isYMD(today) else { return }
        let was = Library.edcDays(items.first { $0.id == id })
        var days = was.filter { p.contents.contains($0.key) }
        for t in p.contents where days[t] == nil || things.contains(t) { days[t] = today }
        if days != was { writePouch(id, "days", .object(days.mapValues { .string($0) })) }
    }

    /// The first day anything was counted here, "" = with the next tick.
    public func edcCountedSince(id: String) -> String { Library.edcDays(items.first { $0.id == id }).values.min() ?? "" }

    /// Not ticked here for a year. Never while a check is under way, and never for a pouch he has not used
    /// himself for a year: then nothing says which of its things he does not need.
    public func edcNotNeeded(id: String, today: String) -> [Item] {
        guard let p = edcPouch(id: id), !Library.edcFresh(p.tickedAt) else { return [] }
        let limit = addDays(today, -EDC_YEAR)
        guard p.tickedAt.prefix(10) > limit else { return [] }
        let days = Library.edcDays(items.first { $0.id == id })
        return edcRows(id: id, today: today).filter { $0.broken.isEmpty && (days[$0.id].map { $0 <= limit } ?? false) }.map(\.item)
    }

    public mutating func keepInEDC(id: String, thingId: String, today: String) { countDays(id, [thingId], today: today) }

    /// Off this pouch's list. The thing itself stays his.
    public mutating func takeOutOfEDC(id: String, thingId: String, today: String) {
        guard edcPouch(id: id)?.contents.contains(thingId) == true else { return }
        if items.first(where: { $0.id == thingId })?.extra[EDC_NOW_KEY]?.stringValue == id { _ = updateThing(id: thingId) { $0.extra[EDC_NOW_KEY] = nil } }
        keepHeads(id)
        change(id) { $0.contents.removeAll { $0 == thingId } }
        settleEDC(id, today: today)
    }

    // MARK: - Weight (34)

    public struct EDCWeight: Equatable, Sendable {
        public struct Line: Equatable, Sendable, Identifiable {
            public var id: String { item.id }
            public var item: Item
            public var grams: Double
        }
        /// Heaviest first; the pouch itself is one of them when its weight is known.
        public var known: [Line]
        /// No weight written on them, what a case holds too.
        public var unknown: [Item]
        public var total: Double { known.reduce(0) { $0 + $1.grams } }
    }

    /// Everything on its list, left behind or not, and the pouch itself. One that holds things counts with them,
    /// but each thing once: one that is on the list as well has its own line.
    public func edcWeight(id: String, today: String) -> EDCWeight {
        guard let pouch = items.first(where: { $0.id == id }) else { return EDCWeight(known: [], unknown: []) }
        func grams(_ it: Item) -> Double { it.weight.isFinite ? max(0, it.weight) * max(1, effectiveQty(it, 0)) : 0 }
        let list = [pouch] + edcRows(id: id, today: today).map(\.item)
        var counted = Set(list.map(\.id)), lines: [EDCWeight.Line] = [], unknown = list.filter { grams($0) <= 0 }
        for it in list {
            let out = Set(Library.kitIds(it.extra[KIT_OUT_KEY]))
            let inside = Library.listedContents(it).filter { !out.contains($0) && counted.insert($0).inserted }
                .compactMap { c in items.first { $0.id == c && !$0.retired && !Library.isGone($0) } }
            unknown += inside.filter { grams($0) <= 0 }
            lines.append(EDCWeight.Line(item: it, grams: inside.reduce(grams(it)) { $0 + grams($1) }))
        }
        return EDCWeight(known: lines.filter { $0.grams > 0 }.stableSorted(by: { $0.grams > $1.grams }), unknown: unknown)
    }

    // MARK: - Dots on the photo (31)

    public struct EDCDot: Equatable, Sendable, Identifiable {
        /// The thing it stands for.
        public var id: String
        /// From the left and from the top, as a part of the picture (0…1): right on any screen.
        public var x: Double, y: Double
        public init(id: String, x: Double, y: Double) {
            self.id = id; self.x = min(1, max(0, x.isFinite ? x : 0.5)); self.y = min(1, max(0, y.isFinite ? y : 0.5))
        }
    }

    /// The dots of things still in the pouch, in its order, and the photo they were placed on.
    public func edcDots(id: String) -> (photo: String, dots: [EDCDot]) {
        guard let p = edcPouch(id: id), case .object(let o)? = Library.edcObject(items.first { $0.id == id })["dots"] else { return ("", []) }
        var by: [String: EDCDot] = [:]
        for d in o["list"]?.arrayValue ?? [] {
            guard let t = d["id"]?.stringValue, by[t] == nil else { continue }
            by[t] = EDCDot(id: t, x: d["x"]?.numberValue ?? 0.5, y: d["y"]?.numberValue ?? 0.5)
        }
        let here = Set(edcRows(id: id, today: "").map(\.id))
        return (o["photo"]?.stringValue ?? "", p.contents.filter(here.contains).compactMap { by[$0] })
    }

    /// The photo was replaced since: he is asked whether they still stand right.
    public func edcDotsAsk(id: String) -> Bool {
        let d = edcDots(id: id)
        guard !d.dots.isEmpty, let now = edcPouch(id: id)?.photos[.open] else { return false }
        return d.photo != now
    }

    /// Placed on the photo as it is now. None = no dots.
    public mutating func setEDCDots(id: String, _ dots: [EDCDot]) {
        guard let photo = edcPouch(id: id)?.photos[.open] else { return }
        let list = dots.map { JSONValue.object(["id": .string($0.id), "x": .number($0.x), "y": .number($0.y)]) }
        writePouch(id, "dots", list.isEmpty ? nil : .object(["photo": .string(photo), "list": .array(list)]))
    }

    // MARK: - Wish list (47)

    public struct EDCWish: Equatable, Sendable, Identifiable {
        public var id: String
        public var name: String
        public var words: String
        public var link: String
        public var photo: String
        var at = ""
        public init(id: String = "", name: String = "", words: String = "", link: String = "", photo: String = "") {
            self.id = id; self.name = name; self.words = words; self.link = link; self.photo = photo
        }
    }

    public static func edcWishes(_ it: Item?) -> [EDCWish] {
        guard case .array(let a)? = it?.extra[EDC_WISHES_KEY] else { return [] }
        return a.compactMap { w in
            guard let id = w["id"]?.stringValue, !id.isEmpty else { return nil }
            var out = EDCWish(id: id, name: w["name"]?.stringValue ?? "", words: w["words"]?.stringValue ?? "",
                              link: w["link"]?.stringValue ?? "", photo: w["photo"]?.stringValue ?? "")
            out.at = w["at"]?.stringValue ?? ""
            return out
        }
    }
    static func wishPhotoIds(_ it: Item) -> [String] { edcWishes(it).map(\.photo).filter { !$0.isEmpty } }

    public func edcWishes(id: String) -> [EDCWish] { Library.edcWishes(items.first { $0.id == id }) }

    static func setWishes(_ it: inout Item, _ list: [EDCWish]) {
        it.extra[EDC_WISHES_KEY] = list.isEmpty ? nil : .array(list.map { w in
            .object(["id": .string(w.id), "name": .string(w.name), "words": .string(w.words), "link": .string(w.link), "photo": .string(w.photo), "at": .string(w.at)])
        })
    }

    /// A wish, new (id "") or changed. `jpeg`: a new photo; `noPhoto`: the one it had goes. What is wrong, "" = kept.
    public mutating func saveWish(pouch id: String, _ wish: EDCWish, jpeg: Data? = nil, noPhoto: Bool = false) -> String {
        guard let pouch = items.first(where: { $0.id == id }), pouch.extra[EDC_KEY] != nil else { return "This pouch was removed on your other device." }
        var w = wish
        w.name = jsTrim(w.name); w.words = jsTrim(w.words); w.link = jsTrim(w.link)
        if w.name.isEmpty { return "Give it a name first." }
        var list = Library.edcWishes(pouch)
        let old = list.first { $0.id == w.id }
        if !w.id.isEmpty, old == nil { return "This wish was removed on your other device." }
        w.photo = old?.photo ?? ""; w.at = old?.at ?? nowISO()
        if w.id.isEmpty { w.id = PackingEnv.makeId() }
        let before = w.photo
        if let jpeg, !jpeg.isEmpty {
            let photo = PhotoRecord(id: PackingEnv.makeId(), data: "data:image/jpeg;base64,\(jpeg.base64EncodedString())", createdAt: nowISO())
            photos.append(photo); w.photo = photo.id
        } else if noPhoto { w.photo = "" }
        if let n = list.firstIndex(where: { $0.id == w.id }) { list[n] = w } else { list.append(w) }
        _ = updateThing(id: id) { it in
            Library.setWishes(&it, list)
            guard w.photo != before else { return }
            var papers = Library.papers(it).filter { $0.id != before || before.isEmpty }
            if !w.photo.isEmpty { papers.append(Paper(id: w.photo, kind: .other, at: nowISO())) }
            Library.setPapers(&it, papers)
        }
        if w.photo != before { dropPhotos(of: [before]) }
        return ""
    }

    public mutating func removeWish(pouch id: String, wishId: String) {
        guard let w = edcWishes(id: id).first(where: { $0.id == wishId }) else { return }
        _ = updateThing(id: id) { it in
            Library.setWishes(&it, Library.edcWishes(it).filter { $0.id != wishId })
            if !w.photo.isEmpty { Library.setPapers(&it, Library.papers(it).filter { $0.id != w.photo }) }
        }
        dropPhotos(of: [w.photo])
    }

    /// Bought: a real thing in the pouch, with its words, link and photo. One he has by that name is used, and
    /// keeps what it has. What is wrong, "" = done.
    public mutating func buyWish(pouch id: String, wishId: String, today: String) -> String {
        guard let w = edcWishes(id: id).first(where: { $0.id == wishId }) else { return "This wish was removed on your other device." }
        let have = items.first { normName($0.name) == normName(w.name) }
        if let h = have, h.retired || Library.isGone(h) || h.extra[EDC_KEY] != nil || h.itemType == "reminder" {
            return "You have \u{201C}\(h.name)\u{201D} already, and it is not in use. Give the wish another name first."
        }
        if let h = have, h.extra[EDC_BROKEN_KEY] != nil {
            return "Your \(h.name) is marked broken. Press Fixed, or give the wish another name."
        }
        guard let thing = have?.id ?? addThing(name: w.name)?.id else { return "Give it a name first." }
        _ = updateThing(id: thing) { it in
            if !w.words.isEmpty, !it.note.contains(w.words) { it.note = jsTrim(it.note).isEmpty ? w.words : it.note + "\n" + w.words }
            if jsTrim(it.purchaseLink).isEmpty { it.purchaseLink = w.link }
        }
        var moved = w.photo.isEmpty
        if !moved, photos.contains(where: { $0.id == w.photo }) {
            dropEDCDrawing(of: thing)                       // an example's drawing makes room for his photo
            if takesThingPhoto(id: thing) { _ = updateThing(id: thing) { $0.photos.append(w.photo) }; moved = true }
        }
        _ = updateThing(id: id) { it in
            Library.setWishes(&it, Library.edcWishes(it).filter { $0.id != wishId })
            // No room on the thing for it: his photo stays among the pouch's papers.
            if moved { Library.setPapers(&it, Library.papers(it).filter { $0.id != w.photo }) }
        }
        addToEDC(id: id, thingId: thing, today: today)
        return ""
    }

    // MARK: - Two look-alikes made one

    /// What `mergeEDC` does not know: headings, dots, days, wishes, and the days its care was done.
    static func mergeEDCThings(_ kept: inout Item, from old: Item, had: [String]) {
        let log = unique(careLog(kept) + careLog(old)).sorted()
        if !log.isEmpty { kept.extra[CARE_LOG_KEY] = .array(log.map { .string($0) }) }
        let mine = edcWishes(kept)
        let wishes = mine + edcWishes(old).filter { w in !mine.contains { $0.id == w.id } }
        if !wishes.isEmpty { setWishes(&kept, wishes) }
        guard old.extra[EDC_KEY] != nil, kept.extra[EDC_KEY] != nil else { return }
        var o = edcObject(kept)
        // What this pouch had already stays where it stood here.
        let a = edcHeads(kept), b = edcHeads(old).map { h in EDCHead(id: h.id, words: h.words, things: h.things.filter { !had.contains($0) }) }
        if !b.isEmpty { o["heads"] = .array((a + b.filter { h in !a.contains { $0.id == h.id } }).map(headJSON)) }
        if o["dots"] == nil { o["dots"] = edcObject(old)["dots"] }
        let days = edcDays(kept).merging(edcDays(old)) { max($0, $1) }
        if !days.isEmpty { o["days"] = .object(days.mapValues { .string($0) }) }
        kept.extra[EDC_KEY] = .object(o)
    }
}
