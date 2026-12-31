import Foundation
import CoreGraphics
import PackingCore

// 0.140 (his picks 66, 70, 71, 72 and 74 of 28 Dec 2026): a pouch on a trip, the card for lost and
// found, labels with a code, the pouch as a page, and the emergency page.

// MARK: - 66. A pouch on a trip

/// A trip's line that is a pouch: ONE line, never its things. The pouch is itself a thing, so the line is
/// that thing's own line, made as every other one; nothing is written on the pouch, and never `kitContents`.
public struct EDCTripLine: Equatable, Sendable {
    public var pouch: EDCPouch
    /// How it stands now; nil once the trip is reviewed: now says nothing about then.
    public var status: EDCStatus?
    /// Things in the pouch that are lines of their own on this trip too. Only said.
    public var also: [String]
    /// What has no weight yet, so the bag's weight goes without it. Only said.
    public var noWeight: [String] = []
    /// All of the things in it have none.
    public var noneWeighed = false
    public var weightWords: String {
        if noneWeighed { return "The weight of what is in it is not known." }
        if noWeight.isEmpty { return "" }
        let more = noWeight.count - 3
        return "Weight counted without: " + noWeight.prefix(3).joined(separator: ", ") + (more > 0 ? " and \(more) more" : "")
    }
    public var alsoWords: String { also.isEmpty ? "" : "Also a line of its own: \(also.joined(separator: ", "))" }
}

extension Library {
    /// The same id on both devices: put on the trip on each of them, it is one record in iCloud and one line.
    static func edcLineId(_ pouchId: String) -> String { "edc-\(pouchId)" }

    /// Is this line that thing? By the thing it came from; one typed or sent has none, so by its name.
    private static func line(_ line: Item, is thing: Item) -> Bool {
        let source = line.sourceItemId ?? ""
        return source.isEmpty ? normName(line.name) == normName(thing.name) : source == thing.id
    }

    /// The pouch's line on a trip, set aside or not.
    public func edcLine(tripId: String, pouchId: String) -> Item? {
        guard let pouch = items.first(where: { $0.id == pouchId }) else { return nil }
        return trips.first { $0.id == tripId }?.entries.first { Library.line($0, is: pouch) }
    }

    /// On the trip as one line. false: it is there already, or the pouch or the trip is gone.
    @discardableResult
    public mutating func addEDCToTrip(id: String, tripId: String) -> Bool {
        guard edcPouch(id: id) != nil, edcLine(tripId: tripId, pouchId: id) == nil else { return false }
        return addOwnThing(tripId: tripId, itemId: id) != nil
    }

    /// The pouch a typed name means.
    public func edcPouch(named name: String) -> EDCPouch? {
        let n = normName(name)
        return n.isEmpty ? nil : edcPouches().first { normName($0.name) == n }
    }

    /// The trips a pouch can go on: under way or coming up, the soonest first.
    public func edcTrips(today: String) -> [TripEvent] {
        sortEventsForList(trips, today).filter { Library.tripWhen($0, today: today) != .been }
    }

    /// A trip's pouches, by line id. Read once for the whole list.
    public func edcLines(tripId: String, today: String) -> [String: EDCTripLine] {
        guard let trip = trips.first(where: { $0.id == tripId }) else { return [:] }
        let on = edcOnTrip(trip)
        guard !on.isEmpty else { return [:] }
        let kits = kitIndex()
        var out: [String: EDCTripLine] = [:]
        for l in trip.entries where !isSetAside(l) {
            guard let p = on.pouch[l.id] else { continue }
            // Been and reviewed: what is in it now says nothing about then.
            if Library.isReviewed(trip) { out[l.id] = EDCTripLine(pouch: p, status: nil, also: []); continue }
            let own = p.contents.compactMap { on.things[$0] }.filter(on.own)
            var line = EDCTripLine(pouch: p, status: edcStatus(id: p.id, today: today), also: own.map(\.name))
            let inside = insideEDC(l, on: on, index: kits).compactMap { $0.sourceItemId.flatMap { on.things[$0] } }
            line.noWeight = inside.filter { !($0.weight > 0) }.map(\.name)
            line.noneWeighed = !inside.isEmpty && line.noWeight.count == inside.count
            out[l.id] = line
        }
        return out
    }
}

/// A trip's pouches, read once for a whole check (`edcOnTrip`) and handed on. Empty when no line is a pouch.
struct EDCOnTrip {
    /// By line id.
    var pouch: [String: EDCPouch] = [:]
    var things: [String: Item] = [:]
    /// The pouches of the lines not set aside, in the trip's order.
    var packed: [EDCPouch] = []
    /// What the trip has as lines of their own: things, and names of lines that are no thing.
    var ownIds: Set<String> = [], ownNames: Set<String> = []
    var isEmpty: Bool { pouch.isEmpty }
    func own(_ t: Item) -> Bool { ownIds.contains(t.id) || ownNames.contains(normName(t.name)) }
}

// What is in a pouch counts for the airport, the dates and the weight. Read only: no line is made, nothing is written.
extension Library {
    func edcOnTrip(_ trip: TripEvent) -> EDCOnTrip {
        var on = EDCOnTrip()
        let all = edcPouches()
        guard !all.isEmpty else { return on }
        let byId = Dictionary(all.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let byName = Dictionary(all.map { (normName($0.name), $0) }, uniquingKeysWith: { a, _ in a })
        for l in trip.entries {
            let source = l.sourceItemId ?? "", aside = isSetAside(l)
            if let p = source.isEmpty ? byName[normName(l.name)] : byId[source] {
                on.pouch[l.id] = p
                if !aside { on.packed.append(p) }
            }
            if !aside { if source.isEmpty { on.ownNames.insert(normName(l.name)) } else { on.ownIds.insert(source) } }
        }
        if !on.isEmpty { on.things = Dictionary(items.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a }) }
        return on
    }

    /// What is in a pouch's line, as lines for the checks (`insideLines` does it for a kit); not what is left behind this
    /// time. A thing counts once on a trip: not here when it, or the kit that holds it, is a line of its own; in two pouches
    /// on the trip, in the one it is in now, else in the first.
    /// Nor what is marked broken: the pouch does not ask for it, so it is taken not to come along. `broken`: with it, for what
    /// there is to buy.
    func insideEDC(_ l: Item, on: EDCOnTrip, index: KitIndex, broken: Bool = false) -> [Item] {
        guard let mine = on.pouch[l.id] else { return [] }
        return mine.contents.flatMap { id -> [Item] in
            guard !mine.aside.contains(id), let t = on.things[id], !t.retired, !Library.isGone(t), !on.own(t),
                  broken || !Library.isOut(t) else { return [] }
            let holding = on.packed.filter { $0.contents.contains(id) && !$0.aside.contains(id) }.map(\.id)
            let now = t.extra[EDC_NOW_KEY]?.stringValue ?? ""
            guard (holding.contains(now) ? now : holding.first) == mine.id else { return [] }
            if let kit = index.holder[id], let k = on.things[kit], on.own(k) || (broken || !Library.isOut(k)) && on.packed.contains(where: { $0.contents.contains(kit) && !$0.aside.contains(kit) && !$0.aside.contains(id) }),
               index.contents[kit]?.contains(where: { $0.thing.id == id && !$0.takenOut }) == true { return [] }
            var c = l
            c.id = "\(l.id)|\(id)"; c.name = "\(t.name), in \(mine.name)"; c.sourceItemId = id
            c.restricted = t.restricted; c.liquid = t.liquid; c.expiry = t.expiry; c.category = t.category; c.retired = t.retired
            c.extra[BATTERY_KEY] = Library.hasBattery(t) ? .bool(true) : nil
            // Of a kit in the pouch: neither what is a line of its own, nor what he left behind, nor what is broken.
            return [c] + insideLines(c, index: index).filter { k in
                guard let kid = k.sourceItemId, let thing = on.things[kid] else { return true }
                return !on.own(thing) && !mine.aside.contains(kid) && (broken || !Library.isOut(thing))
            }
        }
    }

    /// The grams of what is in a pouch's line.
    private func edcGrams(_ l: Item, on: EDCOnTrip, index: KitIndex) -> Double {
        insideEDC(l, on: on, index: index).reduce(0) { sum, c in
            guard let t = c.sourceItemId.flatMap({ on.things[$0] }), t.weight.isFinite, t.weight > 0 else { return sum }
            return sum + t.weight * effectiveQty(t, 0)
        }
    }

    /// A trip's lines, each pouch with what is in it: now, and on a reviewed trip as it was at the review.
    func withEDCWeights(_ lines: [Item], trip: TripEvent) -> [Item] {
        let on = edcOnTrip(trip)
        guard !on.isEmpty else { return lines }
        let been = Library.isReviewed(trip), index = been ? KitIndex() : kitIndex()
        return lines.map { l in
            guard on.pouch[l.id] != nil else { return l }
            var out = l
            out.weight += been ? l.extra[EDC_GRAMS_KEY]?.finiteNumber ?? 0 : edcGrams(l, on: on, index: index)
            return out
        }
    }

    /// The first review: each pouch's line keeps what the things in it weighed.
    mutating func keepEDCWeights(trip t: Int) {
        guard !Library.kitsKept(trips[t]) else { return }
        let on = edcOnTrip(trips[t])
        guard !on.isEmpty else { return }
        let index = kitIndex()
        for e in trips[t].entries.indices where on.pouch[trips[t].entries[e].id] != nil {
            trips[t].entries[e].extra[EDC_GRAMS_KEY] = .number(edcGrams(trips[t].entries[e], on: on, index: index))
        }
    }

    /// A pouch renamed: its line on trips still ahead, where it is not ticked, not changed and still has the old name.
    mutating func renameEDCLines(id: String, from old: String) {
        guard let it = items.first(where: { $0.id == id }), it.extra[EDC_KEY] != nil, it.name != old else { return }
        let today = Library.localToday()
        for t in trips.indices where tripStillAhead(trips[t], today: today) {
            for e in trips[t].entries.indices {
                let l = trips[t].entries[e]
                guard l.sourceItemId == id, l.name == old, !l.checked, !l.edited else { continue }
                trips[t].entries[e].name = it.name
                trips[t].updatedAt = nowISO()
            }
        }
    }
}

/// On a reviewed trip's pouch line: the grams of what was in it.
let EDC_GRAMS_KEY = "edcGrams"

// MARK: - Twins: made on two devices before either saw the other's

/// What this device last knew each pair of rows to say (`Library.mergeEDCTwins`), kept on the device between starts.
public typealias EDCTwinsKnown = [String: String]

extension Library {
    static func isEDCTwin(_ id: RecordID) -> Bool {
        id.table == .entries ? id.key.contains("|edc-") : id.table == .meta && id.key == medicalKey
    }

    /// Not chosen between but merged, the same on both devices (`settleDuplicates`): the words of the emergency page keep
    /// every line of each, a pouch's line on a trip is packed when either says so. nil: no such record.
    ///
    /// The two rows stay and are changed together, and iCloud can bring one before the other. Then the row still as this
    /// device last knew the pair (`known`) is the old copy, no second opinion: the newest is taken as it is, or a line he
    /// removed there would come back.
    static func mergeEDCTwins(_ twins: [StoredRecord], known: EDCTwinsKnown = [:]) -> StoredRecord? {
        let ordered = twins.sorted { $0.beats($1) }
        // One row more than it knew is a real second opinion: merged.
        if let old = known[edcTwinName(ordered.first)], twins.count <= edcTwinRows(old),
           twins.contains(where: { edcTwinPrint($0, rows: edcTwinRows(old)) == old }) { return ordered.first }
        guard var out = ordered.first, isEDCTwin(out.id) else { return nil }
        if out.table == .meta {
            out.json = .string(ordered.dropFirst().reduce(out.json.stringValue ?? "") { bothTexts($0, $1.json.stringValue ?? "") })
        } else if let packed = ordered.first(where: { $0.json["checked"]?.boolValue == true }), var o = out.json.objectValue {
            o["checked"] = .bool(true)
            o[TICKED_AT_KEY] = o[TICKED_AT_KEY] ?? packed.json[TICKED_AT_KEY]
            out.json = .object(o)
        }
        return out
    }

    private static func edcTwinName(_ r: StoredRecord?) -> String { r.map { "\($0.table.rawValue)/\($0.key)" } ?? "" }
    /// What a row says, as a number: his words are not kept anywhere else.
    private static func edcTwinPrint(_ r: StoredRecord, rows: Int) -> String {
        let text = r.json.text()
        return "\(rows)-\(fnv1a(text))-\(fnv1a(String(text.reversed())))-\(text.utf8.count)"
    }

    private static func edcTwinRows(_ print: String) -> Int { Int(print.prefix { $0 != "-" }) ?? 0 }

    /// After a read: the pairs in the store, each with what it was settled to. A single row is not one: a twin of it that
    /// turns up later is a real second opinion.
    static func edcTwinsKnown(_ rows: [StoredRecord], settled: [StoredRecord]) -> EDCTwinsKnown {
        var count: [RecordID: Int] = [:]
        for r in rows where isEDCTwin(r.id) { count[r.id, default: 0] += 1 }
        var out: EDCTwinsKnown = [:]
        for r in settled {
            if let n = count[r.id], n > 1 { out[edcTwinName(r)] = edcTwinPrint(r, rows: n) }
        }
        return out
    }

    /// After a save here, which writes both rows of a pair, or takes both away.
    public static func edcTwinsSaved(_ known: EDCTwinsKnown, _ changes: RecordChanges) -> EDCTwinsKnown {
        guard !known.isEmpty else { return known }
        var out = known
        for id in changes.deletes { out["\(id.table.rawValue)/\(id.key)"] = nil }
        for r in changes.puts where isEDCTwin(r.id) {
            if let old = out[edcTwinName(r)] { out[edcTwinName(r)] = edcTwinPrint(r, rows: edcTwinRows(old)) }
        }
        return out
    }

    static func textLines(_ t: String) -> [String] { t.split(whereSeparator: \.isNewline).map { jsTrim(String($0)) }.filter { !$0.isEmpty } }

    /// Every line of both, the first one's first. The same lines: as he wrote it.
    static func bothTexts(_ a: String, _ b: String) -> String {
        let have = textLines(a), new = textLines(b).filter { !have.contains($0) }
        return new.isEmpty ? a : (have + new).joined(separator: "\n")
    }
}

// MARK: - A label whose pouch was merged into another, or is gone

/// The codes of the look-alikes merged into a thing: their printed labels go on opening it.
public let LABEL_CODES_TOO_KEY = "labelCodesToo"

extension Library {
    static func labelCodesToo(_ it: Item) -> [String] { (it.extra[LABEL_CODES_TOO_KEY]?.arrayValue ?? []).compactMap(\.stringValue) }

    static func mergeLabelCodes(_ it: inout Item, from o: Item) {
        let own = labelCode(it)
        let all = unique(labelCodesToo(it) + [labelCode(o)] + labelCodesToo(o)).filter { !$0.isEmpty && $0 != own }
        it.extra[LABEL_CODES_TOO_KEY] = all.isEmpty ? nil : JSONValue(all)
    }

    /// Said when a label opens nothing.
    public static func labelGoneWords(stillComing: Bool, device: String) -> String {
        stillComing ? "This label\u{2019}s pouch is not here yet: iCloud is still working. Scan it again in a while."
                    : "This label\u{2019}s pouch or thing is not on this \(device). If you have just printed it, scan again in a minute."
    }
}

// MARK: - 70 and 71. What is printed small

public enum EDCCardLanguage: String, CaseIterable, Sendable, Identifiable {
    case english, swedish, spanish
    public var id: String { rawValue }
    public var title: String { rawValue.capitalized }
    public var words: String {
        switch self {
        case .english: return "Please call if you find this."
        case .swedish: return "Ring g\u{E4}rna om du hittar den h\u{E4}r."
        case .spanish: return "Por favor, llame si encuentra esto."
        }
    }
    /// The ones he picked, as the device keeps them ("english,spanish"), always in this order.
    public static func picked(_ raw: String) -> [EDCCardLanguage] {
        let on = Set(raw.split(separator: ",").map(String.init))
        return allCases.filter { on.contains($0.rawValue) }
    }
}

public enum EDCLabelSize: String, CaseIterable, Sendable, Identifiable {
    case small, medium, large
    public var id: String { rawValue }
    /// Millimetres.
    public var size: CGSize {
        switch self {
        case .small: return CGSize(width: 40, height: 18)
        case .medium: return CGSize(width: 60, height: 25)
        case .large: return CGSize(width: 90, height: 40)
        }
    }
    public var title: String { "\(rawValue.capitalized)\n\(Int(size.width)) \u{00D7} \(Int(size.height)) mm" }
}

/// Pieces of one size on A4, edge to edge, so one cut parts two of them.
public struct EDCSheet: Equatable, Sendable {
    public static let point: CGFloat = 72 / 25.4
    public static let page = CGSize(width: 595, height: 842)
    /// A credit card, in millimetres.
    public static let card = CGSize(width: 85.6, height: 54)
    /// One piece, in points.
    public let piece: CGSize
    public let columns: Int, rows: Int
    public var each: Int { columns * rows }

    /// `mm`: one piece. No printer reaches the outer 10 mm.
    public init(mm: CGSize) {
        piece = CGSize(width: mm.width * EDCSheet.point, height: mm.height * EDCSheet.point)
        let edge = 10 * EDCSheet.point
        columns = max(1, Int((EDCSheet.page.width - 2 * edge) / piece.width))
        rows = max(1, Int((EDCSheet.page.height - 2 * edge) / piece.height))
    }

    /// Where the n-th piece of a page lies, from the top left.
    public func frame(_ n: Int) -> CGRect {
        let left = (EDCSheet.page.width - CGFloat(columns) * piece.width) / 2, top = 10 * EDCSheet.point
        return CGRect(x: left + CGFloat(n % columns) * piece.width, y: top + CGFloat(n / columns) * piece.height,
                      width: piece.width, height: piece.height)
    }

    public func pages<T>(_ all: [T]) -> [[T]] {
        stride(from: 0, to: all.count, by: each).map { Array(all[$0..<min($0 + each, all.count)]) }
    }
}

// MARK: - 74. The emergency page

/// 🚨 In `meta`, ONE record for each part, so two devices changing two parts keep both:
///   emergency.contact.<id>  {name, phone, order}
///   emergency.medical       his own words
///   emergency.aid           the id of the thing or pouch that is the first aid kit
/// A backup carries them all under `prefs.emergency`.
public let EMERGENCY_META = "emergency."

public struct EmergencyContact: Equatable, Sendable, Identifiable {
    public var id: String
    public var name: String
    public var phone: String
    public var order: Double
    public init(id: String = PackingEnv.makeId(), name: String = "", phone: String = "", order: Double = 0) {
        self.id = id; self.name = name; self.phone = phone; self.order = order
    }
    /// What the iPhone dials.
    public var dial: String { EmergencyContact.dial(phone) }
    /// Said beside the number when that is not simply what he typed, and always after a "/".
    public var dialWords: String {
        let typed = String(phone.unicodeScalars.filter { ("0"..."9").contains($0) || $0 == "+" || CharacterSet.letters.contains($0) || ",;*#".unicodeScalars.contains($0) })
        return dial.isEmpty || (typed == dial && !phone.contains("/")) ? "" : "Calls \(dial)"
    }

    /// One number out of what is typed: "+46 (0)70 000 00 00" loses its (0), "(+46) 70" keeps its +, and it ends where a second
    /// number or words begin. A "/" after an area code ("0664/123 45 67") is part of the number.
    static func dial(_ typed: String) -> String {
        var s = Substring(typed)
        // "Tel. +46": words in front are no number. (So are the unseen marks Contacts puts there.)
        while let c = s.first, !(c.isASCII && c.isNumber), c != "+", c != "(" { s = s.dropFirst() }
        if let end = s.firstIndex(where: { $0 == "," || $0 == ";" || $0.isLetter }) { s = s[..<end] }
        func digits(_ t: Substring) -> String { t.filter { $0.isASCII && $0.isNumber } }
        if let slash = s.firstIndex(of: "/") {
            let next = s[s.index(after: slash)...], second = next.firstIndex(of: "/") ?? next.endIndex
            // What starts with 0 or + is a number of its own: "112 / 070 000 00 00".
            let first = next.first { $0 == "+" || ($0.isASCII && $0.isNumber) }, another = first == "0" || first == "+"
            s = !another && digits(s[..<slash]).count <= 7 && digits(next[..<second]).count >= 5 ? s[..<second] : s[..<slash]
        }
        let plus = s.first { $0 == "+" || ($0.isASCII && $0.isNumber) } == "+"
        var text = String(s)
        if plus || digits(s).hasPrefix("00") { text = text.replacingOccurrences(of: "\\(\\s*0\\s*\\)", with: "", options: .regularExpression) }
        let number = digits(Substring(text))
        return number.isEmpty ? "" : (plus ? "+" : "") + number
    }
}

public struct EmergencyInfo: Equatable, Sendable {
    public var contacts: [EmergencyContact]
    public var medical: String
    public var aid: String
    public init(contacts: [EmergencyContact] = [], medical: String = "", aid: String = "") {
        self.contacts = contacts; self.medical = medical; self.aid = aid
    }
    public var isEmpty: Bool { contacts.isEmpty && medical.isEmpty && aid.isEmpty }
}

/// The first aid kit, as the page shows it.
public struct EmergencyAid: Equatable, Sendable {
    public var name: String
    public var place: String
    public var things: [String]
    /// "First aid kit: Red pouch"; a thing called First aid kit says it already.
    public var title: String { normName(name).contains("first aid") ? name : "First aid kit: \(name)" }
    /// The one he picked is gone or not in use: said, never silently left out. "" = it is there.
    public var gone = ""
    public init(name: String, place: String, things: [String], gone: String = "") {
        self.name = name; self.place = place; self.things = things; self.gone = gone
    }
}

extension Library {
    static let contactKey = EMERGENCY_META + "contact.", medicalKey = EMERGENCY_META + "medical", aidKey = EMERGENCY_META + "aid"

    public func emergency() -> EmergencyInfo {
        var contacts: [EmergencyContact] = []
        for (k, v) in meta where k.hasPrefix(Library.contactKey) {
            guard let o = v.objectValue else { continue }
            let order = o["order"]?.numberValue ?? 0
            contacts.append(EmergencyContact(id: String(k.dropFirst(Library.contactKey.count)), name: o["name"]?.stringValue ?? "",
                                             phone: o["phone"]?.stringValue ?? "", order: order.isFinite ? order : 0))
        }
        contacts.sort { ($0.order, $0.id) < ($1.order, $1.id) }
        return EmergencyInfo(contacts: contacts, medical: meta[Library.medicalKey]?.stringValue ?? "", aid: meta[Library.aidKey]?.stringValue ?? "")
    }

    /// Edit, saved: only what HE changed since the page opened goes in. Returns what is wrong ("" = saved); then nothing was changed.
    public mutating func saveEmergency(_ typed: EmergencyInfo, opened: EmergencyInfo) -> String {
        var list = typed.contacts
        for n in list.indices { list[n].name = jsTrim(list[n].name); list[n].phone = jsTrim(list[n].phone) }
        list.removeAll { $0.name.isEmpty && $0.phone.isEmpty }
        for c in list {
            if c.name.isEmpty { return "Give the number \(c.phone) a name first." }
            if c.dial.isEmpty { return "Type a phone number for \(c.name) first." }
        }
        let before = Dictionary(opened.contacts.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let stayed = list.map(\.id).filter { before[$0] != nil }
        let moved = stayed != opened.contacts.map(\.id).filter(stayed.contains)
            // A new one dragged up among the others.
            || list.drop { before[$0.id] != nil }.contains { before[$0.id] != nil }
        var last = emergency().contacts.map(\.order).max() ?? -1
        for (n, c) in list.enumerated() {
            let key = Library.contactKey + c.id, was = before[c.id]
            guard was == nil || moved || was?.name != c.name || was?.phone != c.phone else { continue }
            // Removed on the other device meanwhile: a new order does not bring it back. What he typed in it here does.
            if meta[key] == nil, let was, was.name == c.name, was.phone == c.phone { continue }
            // Keys of a newer version stay, and a field the other device changed meanwhile.
            var o = meta[key]?.objectValue ?? [:]
            if was?.name != c.name || o["name"] == nil { o["name"] = .string(c.name) }
            if was?.phone != c.phone || o["phone"] == nil { o["phone"] = .string(c.phone) }
            if moved { o["order"] = .number(Double(n)) } else if o["order"] == nil { last += 1; o["order"] = .number(last) }
            meta[key] = .object(o)
        }
        for c in opened.contacts where !list.contains(where: { $0.id == c.id }) { meta[Library.contactKey + c.id] = nil }

        let mine = jsTrim(typed.medical), was = jsTrim(opened.medical), now = jsTrim(emergency().medical)
        if mine != was {
            // Changed on the other device too while the page was open: every line of both. Here nothing may get lost.
            let text = now == was ? mine : Library.bothTexts(now, mine)
            meta[Library.medicalKey] = text.isEmpty ? nil : .string(text)
        }
        if typed.aid != opened.aid { meta[Library.aidKey] = typed.aid.isEmpty ? nil : .string(typed.aid) }
        return ""
    }

    /// What is in the first aid kit he picked: a pouch's things, what a thing holds, or the names written in it.
    /// nil = none picked.
    public func emergencyAid(today: String) -> EmergencyAid? {
        let id = emergency().aid
        guard !id.isEmpty else { return nil }
        guard let it = items.first(where: { $0.id == id }) else {
            return EmergencyAid(name: "First aid kit", place: "", things: [], gone: "The one chosen is not in the app any more.")
        }
        if it.retired || Library.isGone(it) {
            return EmergencyAid(name: it.name, place: "", things: [], gone: "\(it.name) is not in use any more.")
        }
        // What does not work, or is too old, is said beside its name: never dropped, never shown as if it were good.
        func named(_ t: Item) -> String {
            let broken = Library.brokenWords(t)
            let lent = Library.lentLine(t)
            let not = [broken.isEmpty ? "" : "b" + broken.dropFirst(), lent.isEmpty ? "" : "l" + lent.dropFirst(), Library.datePast(t, today: today) ? "past its best before date, \(Library.shortDay(t.expiry, today))" : ""]
                .filter { !$0.isEmpty }.joined(separator: ", ")
            return not.isEmpty ? t.name : "\(t.name) (\(not))"
        }
        var things = edcRows(id: id, today: today).map { named($0.item) }
        if things.isEmpty { things = kitContents(kitId: id).filter { !$0.takenOut }.map { named($0.thing) } }
        if things.isEmpty { things = it.sub }
        let now = edcsOf(thingId: id).now
        let place = [edcPouch(id: now).map { "Now in \($0.name)" } ?? "", jsTrim(it.storage).isEmpty ? "" : "Kept at home: \(jsTrim(it.storage))"]
        return EmergencyAid(name: named(it), place: Library.lent(it) != nil ? "" : place.filter { !$0.isEmpty }.joined(separator: " \u{00B7} "), things: things)
    }

    /// What can be the first aid kit: with nothing typed his pouches and the things that hold things; else every thing in use with those words.
    public func emergencyAidChoices(matching query: String) -> [Item] {
        let q = normName(query), kits = kitIndex()
        return ownThings()
            .filter { it in
                guard !it.retired, !Library.isGone(it), it.itemType != "reminder" else { return false }
                return q.isEmpty ? it.extra[EDC_KEY] != nil || kits.isKit(it.id) : normName(it.name).contains(q)
            }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    /// The page as `Block.emergency` compares it: contact by contact, the words line by line, not the order.
    var emergencyValue: JSONValue {
        let e = emergency()
        return .object(["contacts": .object(Dictionary(e.contacts.map { ($0.id, .object(["name": .string($0.name), "phone": .string($0.phone)])) },
                                                       uniquingKeysWith: { a, _ in a })),
                        "medical": JSONValue(Library.textLines(e.medical)), "aid": .string(e.aid)])
    }

    /// A restore of a backup that holds nothing of the emergency page leaves the one that is here.
    func keepingEmergency(of current: Library) -> Library {
        guard emergencyPrefs == nil else { return self }
        var lib = self
        lib.takeEmergencyPrefs(current.emergencyPrefs)
        return lib
    }

    /// For a backup, and out of one.
    var emergencyPrefs: JSONValue? {
        let mine = meta.filter { $0.key.hasPrefix(EMERGENCY_META) }
        return mine.isEmpty ? nil : .object(mine)
    }
    mutating func takeEmergencyPrefs(_ v: JSONValue?) {
        for (k, x) in v?.objectValue ?? [:] where k.hasPrefix(EMERGENCY_META) { meta[k] = x }
    }
}
