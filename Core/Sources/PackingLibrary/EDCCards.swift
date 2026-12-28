import Foundation
import CoreGraphics
import PackingCore

// 0.142 (his picks 66, 70, 71, 72 and 74 of 28 Dec 2026): a pouch on a trip, the card for lost and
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
        let pouches = edcPouches()
        guard !pouches.isEmpty, let trip = trips.first(where: { $0.id == tripId }) else { return [:] }
        var things: [String: Item] = [:]
        for it in items where things[it.id] == nil { things[it.id] = it }
        var out: [String: EDCTripLine] = [:]
        for l in trip.entries where !isSetAside(l) {
            guard let p = pouches.first(where: { p in things[p.id].map { Library.line(l, is: $0) } ?? false }) else { continue }
            let own = p.contents.compactMap { things[$0] }.filter { t in trip.entries.contains { !isSetAside($0) && Library.line($0, is: t) } }
            out[l.id] = EDCTripLine(pouch: p, status: Library.isReviewed(trip) ? nil : edcStatus(id: p.id, today: today), also: own.map(\.name))
        }
        return out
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
    /// What the iPhone dials: the digits, and a + in front.
    public var dial: String {
        let p = jsTrim(phone), digits = p.filter { $0.isASCII && $0.isNumber }
        return digits.isEmpty ? "" : (p.hasPrefix("+") ? "+" : "") + digits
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
    public init(name: String, place: String, things: [String]) { self.name = name; self.place = place; self.things = things }
}

extension Library {
    private static let contactKey = EMERGENCY_META + "contact.", medicalKey = EMERGENCY_META + "medical", aidKey = EMERGENCY_META + "aid"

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
            func lines(_ t: String) -> [String] { t.split(whereSeparator: \.isNewline).map { jsTrim(String($0)) } }
            let text = now == was ? mine : (lines(now) + lines(mine).filter { !lines(now).contains($0) }).filter { !$0.isEmpty }.joined(separator: "\n")
            meta[Library.medicalKey] = text.isEmpty ? nil : .string(text)
        }
        if typed.aid != opened.aid { meta[Library.aidKey] = typed.aid.isEmpty ? nil : .string(typed.aid) }
        return ""
    }

    /// What is in the first aid kit he picked: a pouch's things, what a thing holds, or the names written in it.
    /// nil = none picked, or it is not in use any more.
    public func emergencyAid(today: String) -> EmergencyAid? {
        let id = emergency().aid
        guard !id.isEmpty, let it = items.first(where: { $0.id == id }), !it.retired, !Library.isGone(it) else { return nil }
        var things = edcRows(id: id, today: today).map(\.item.name)
        if things.isEmpty { things = kitContents(kitId: id).filter { !$0.takenOut }.map(\.thing.name) }
        if things.isEmpty { things = it.sub }
        let now = edcsOf(thingId: id).now
        let place = [edcPouch(id: now).map { "Now in \($0.name)" } ?? "", jsTrim(it.storage).isEmpty ? "" : "Kept at home: \(jsTrim(it.storage))"]
        return EmergencyAid(name: it.name, place: place.filter { !$0.isEmpty }.joined(separator: " \u{00B7} "), things: things)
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

    /// For a backup, and out of one.
    var emergencyPrefs: JSONValue? {
        let mine = meta.filter { $0.key.hasPrefix(EMERGENCY_META) }
        return mine.isEmpty ? nil : .object(mine)
    }
    mutating func takeEmergencyPrefs(_ v: JSONValue?) {
        for (k, x) in v?.objectValue ?? [:] where k.hasPrefix(EMERGENCY_META) { meta[k] = x }
    }
}
