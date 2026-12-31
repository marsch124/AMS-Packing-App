import Foundation
import PackingCore

// Pouches, 0.145 (his picks 16, 19, 20 and 21 of 30 Dec 2026): check by voice, the surprise test, lent out and the
// what-if cards. Lent out is `LentOut.swift`'s mark on the thing; here is what the pouches make of it.
//   edcTested   (a thing)  {month, answer, last, before}   the surprise test: this month's answer, and the day before it
//   edcWhatIf:<id>  (a synced note)  {title, steps, things?, gone?}   a card he changed or made himself

public let EDC_TESTED_KEY = "edcTested"

// MARK: - Lent out (20)

extension EDCRow {
    /// Why the check does not ask for it: "Broken: the zip", "Lent to Kim · 1 Dec 2026", or "".
    public var out: String { broken.isEmpty ? lent : broken }
}

extension Library {
    /// Broken or lent out: no pouch asks for it.
    static func isOut(_ it: Item) -> Bool { it.extra[EDC_BROKEN_KEY] != nil || lent(it) != nil }

    /// Given away for a while: out of every pouch's check until it is back. Its place on their lists stays.
    public mutating func lendFromEDC(thingId: String, to: String, on day: String, today: String) {
        guard let it = items.first(where: { $0.id == thingId }), it.extra[EDC_KEY] == nil, !jsTrim(to).isEmpty else { return }
        _ = updateThing(id: thingId) { Library.setLent(&$0, LentMark(to: to, on: day)) }
        lentChanged(thingId: thingId, today: today)
    }

    /// It is back home: asked for again, not ticked.
    public mutating func lentIsBack(thingId: String, today: String) {
        guard items.contains(where: { $0.id == thingId && Library.lent($0) != nil }) else { return }
        _ = updateThing(id: thingId) { Library.setLent(&$0, nil) }
        lentChanged(thingId: thingId, today: today)
    }
    /// Lent or back, on any page: in no pouch now, on no tick, and its pouches are right again, or not.
    public mutating func lentChanged(thingId: String, today: String) {
        let holding = edcPouches().filter { $0.contents.contains(thingId) }.map(\.id)
        for id in holding { change(id) { $0.takeAway(thingId) } }
        _ = updateThing(id: thingId) { $0.extra[EDC_NOW_KEY] = nil }
        for id in holding { settleEDC(id, today: today) }
    }
}

extension EDCPouch {
    /// Off its check: not packed, not charged, not left behind, not looked for on coming home. Was it the only
    /// tick there, that check is over.
    mutating func takeAway(_ thingId: String) {
        packed.remove(thingId); charged.remove(thingId); aside.remove(thingId)
        missing.remove(thingId); missingWas.remove(thingId)
        if back.remove(thingId) != nil, back.isEmpty { missing = missingWas; missingWas = []; backAt = "" }
    }
}

extension Library {
    /// Said when a sticker's pouch cannot be opened.
    public static func pouchGoneWords(stillComing: Bool, device: String) -> String {
        stillComing ? "This pouch is not here yet: iCloud is still working. Try again in a while."
                    : "This pouch is not on this \(device) any more. Choose another one in Shortcuts, under Automation."
    }
}

// MARK: - Surprise test (19)

public struct SurpriseThing: Equatable, Sendable, Identifiable {
    public enum Answer: String, Sendable { case works, broken, later }
    public var id: String { item.id }
    public var item: Item
    /// The pouch it is asked in.
    public var pouch: String
    public var question: String
    public var answer: Answer?
    /// The day it was last found working, before this month ("" = never).
    public var last: String
}

extension Library {
    public static let surpriseCount = 3

    private static func tested(_ it: Item) -> [String: JSONValue] {
        guard case .object(let o)? = it.extra[EDC_TESTED_KEY] else { return [:] }
        return o
    }

    /// What there is to try on a thing. nil = only a look at it.
    static func surpriseTry(_ it: Item) -> String? {
        let n = normName(it.name), words = Set(n.split { !$0.isLetter }.map(String.init))
        func has(_ s: String...) -> Bool { s.contains { words.contains($0) || words.contains($0 + "s") } }
        func holds(_ s: String...) -> Bool { s.contains { n.contains($0) } }
        // The case, the bag or the refill of a thing is not the thing.
        if has("case", "bag", "holder", "refill", "strap", "cover") { return nil }
        if holds("power bank", "powerbank") { return "Does it still charge a phone?" }
        if has("cable", "charger", "adapter") || Library.isPowerPlug(words) { return "Does it still charge?" }
        if holds("torch", "flashlight", "headlamp", "head torch", "lantern") || (has("lamp", "light") && !has("jacket")) { return "Does it still light?" }
        if has("pen", "pencil", "marker", "biro"), !has("insulin") { return "Does it still write?" }
        if has("lighter", "match", "matches") { return "Does it still give a flame?" }
        if holds("multitool", "multi-tool", "multi tool") || has("knife", "scissors", "scissor") { return "Does it still open, close and cut?" }
        if has("umbrella") { return "Does it still open and close?" }
        if has("pump"), !has("insulin") { return "Does it still give air?" }
        if has("bottle", "flask", "thermos") { return "Is it still tight?" }
        if has("whistle") { return "Does it still whistle?" }
        if holds("first aid", "plaster", "sunscreen", "sun cream", "ointment") || (words.contains("tablets") && !has("computer")) { return "Is it still closed and in date?" }
        return hasBattery(it) ? "Does it still switch on?" : nil
    }

    /// A plug for the wall, not one for the ear.
    static func isPowerPlug(_ words: Set<String>) -> Bool {
        words.isDisjoint(with: ["ear", "ears"]) && !words.isDisjoint(with: ["plug", "plugs"]) && !words.isDisjoint(with: ["usb", "travel", "wall", "power", "charging", "world"])
    }

    static let surpriseKey = "edcSurprise"
    /// The month's three are kept from the first answer on: a new thing changes nothing any more; one that is lent or gone makes room. Not from looking, and never fewer than three: iCloud may still be bringing the pouches.
    public mutating func keepSurprise(today: String) {
        let month = String(today.prefix(7)), ids = surpriseTest(today: today).map(\.id)
        guard isYMD(today), ids.count == Library.surpriseCount, meta[Library.surpriseKey]?["month"]?.stringValue != month else { return }
        meta[Library.surpriseKey] = .object(["month": .string(month), "ids": .array(ids.map { .string($0) })])
    }

    private static func dice(_ s: String) -> UInt64 {
        var h: UInt64 = 0xcbf29ce484222325
        for b in s.utf8 { h = (h ^ UInt64(b)) &* 0x100000001b3 }
        return h
    }

    /// The month's three: what he answered already, then the ones tested longest ago; those with something to try
    /// first. The same on every device, and the same all month. Nothing broken, lent out or only an example.
    public func surpriseTest(today: String) -> [SurpriseThing] {
        guard isYMD(today) else { return [] }
        let month = String(today.prefix(7))
        let kept: Set<String> = meta[Library.surpriseKey]?["month"]?.stringValue == month ? Set((meta[Library.surpriseKey]?["ids"]?.arrayValue ?? []).compactMap(\.stringValue)) : []
        var seen = Set<String>(), all: [(thing: SurpriseThing, tries: Bool, later: Bool)] = []
        let byId = Dictionary(items.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        for p in edcPouches() {
            for t in p.contents where seen.insert(t).inserted {
                guard let it = byId[t], !it.retired, !Library.isGone(it), !Library.isEDCExample(it) else { continue }
                let o = Library.tested(it), now = o["month"]?.stringValue == month
                let answer = now ? SurpriseThing.Answer(rawValue: o["answer"]?.stringValue ?? "") : nil
                if answer == nil, Library.isOut(it) { continue }
                let last = (now ? o["before"] : o["last"])?.stringValue ?? "", ask = Library.surpriseTry(it)
                all.append((SurpriseThing(item: it, pouch: p.name, question: ask ?? "Is it still whole and clean?", answer: answer, last: isYMD(last) ? last : ""), ask != nil, !now && o["answer"]?.stringValue == "later"))
            }
        }
        let order = all.sorted { a, b in
            if (a.thing.answer != nil) != (b.thing.answer != nil) { return a.thing.answer != nil }
            if kept.contains(a.thing.id) != kept.contains(b.thing.id) { return kept.contains(a.thing.id) }
            if a.later != b.later { return a.later }
            if a.thing.last != b.thing.last { return a.thing.last < b.thing.last }
            if a.tries != b.tries { return a.tries }
            let x = Library.dice(a.thing.id + month), y = Library.dice(b.thing.id + month)
            return (x, a.thing.id) < (y, b.thing.id)
        }
        // They stand in one order, answered or not: no line jumps under his finger.
        return order.prefix(Library.surpriseCount).map(\.thing).sorted { (Library.dice($0.id + month), $0.id) < (Library.dice($1.id + month), $1.id) }
    }

    public func surpriseWaiting(today: String) -> Int { surpriseTest(today: today).filter { $0.answer == nil }.count }

    /// nil = asked again. Works and broken count as tested today; later is not asked again this month.
    public mutating func answerSurprise(thingId: String, _ answer: SurpriseThing.Answer?, today: String) {
        guard let it = items.first(where: { $0.id == thingId }), isYMD(today) else { return }
        keepSurprise(today: today)
        let month = String(today.prefix(7)), o = Library.tested(it)
        let before = (o["month"]?.stringValue == month ? o["before"] : o["last"])?.stringValue ?? ""
        var new = o
        new["before"] = .string(before); new["last"] = .string(answer == .works || answer == .broken ? today : before)
        new["month"] = .string(month); new["answer"] = .string(answer?.rawValue ?? "")
        _ = updateThing(id: thingId) { $0.extra[EDC_TESTED_KEY] = .object(new) }
    }
}

// MARK: - What-if cards (21)

public struct WhatIfCard: Equatable, Sendable, Identifiable {
    public var id: String
    public var title: String
    public var steps: [String]
    /// The things he chose himself; nil = the app looks for them by their names.
    public var things: [String]?
    public init(id: String, title: String, steps: [String], things: [String]? = nil) { self.id = id; self.title = title; self.steps = steps; self.things = things }
}

public struct WhatIfHelp: Equatable, Sendable, Identifiable {
    public var id: String { item.id }
    public var item: Item
    /// Where it is: the pouch it is in now, else the ones it belongs to.
    public var place: String
    /// "Broken", "Lent to Kim …": it does not help now.
    public var out: String
}

extension Library {
    static let whatIfPrefix = "edcWhatIf:"

    static let whatIfReady: [(card: WhatIfCard, words: [String])] = [
        (WhatIfCard(id: "tyre", title: "Flat tyre on the bike", steps: ["Stop away from the traffic, chain on the smallest cog.", "Take the wheel out and one side of the tyre off the rim.",
            "Feel along the inside of the tyre for glass or a thorn, and take it out.", "Put in the new tube with a little air in it, or patch the hole.", "Press the tyre back by hand, then pump.", "Wheel in, brakes checked, go on."]),
         ["tube", "tyre lever", "tire lever", "tyre", "patch", "pump", "co2", "multitool", "multi-tool", "multi tool", "glove"]),
        (WhatIfCard(id: "wallet", title: "Lost wallet", steps: ["Look once more: pockets, bag, the last place you paid.", "Block the cards, in the bank\u{2019}s app or by phone.", "Call the last places you were.",
            "Report it to the police: the insurance asks for the number.", "Order new cards and a new driving licence."]),
         ["cash", "money", "spare card", "credit card", "passport", "id card", "phone", "airtag", "power bank"]),
        (WhatIfCard(id: "locked", title: "Locked out", steps: ["Try the other doors and windows.", "Call the one who has the spare key.", "Is there a key box? Take the key, and turn the numbers after.",
            "Nobody there: call a locksmith, and ask for the price first.", "Wait somewhere warm."]),
         ["spare key", "house key", "keys", "key", "phone", "power bank", "cable", "charger", "torch", "headlamp"]),
        (WhatIfCard(id: "phone", title: "Phone empty or lost", steps: ["Empty: charge it, ten minutes are enough for a call.", "Lost: call it from another phone.", "Look for it in Find My, on another device or at icloud.com/find.",
            "Not found: mark it as lost there. That locks it.", "Ask the phone company to block the SIM."]),
         ["power bank", "powerbank", "cable", "charger", "adapter", "plug", "note", "pen", "cash"]),
        (WhatIfCard(id: "cut", title: "A cut or a fall", steps: ["Danger to life, or blood that spurts or soaks through the cloth: call the emergency number at once. In Europe it is 112.", "Hit the head, passed out, or the neck or back hurts: do not move, call 112.", "A cut: press a clean cloth on it until it stops bleeding, then rinse it with clean water.",
            "Cover it with a plaster or a dressing.", "Deep, dirty, still bleeding a little after ten minutes, or an arm or leg you cannot use: see a doctor today."]),
         ["first aid", "plaster", "band-aid", "dressing", "bandage", "disinfect", "antiseptic", "wipe", "tissue", "glove", "water"]),
        (WhatIfCard(id: "late", title: "The last train is gone", steps: ["Look for a night bus or another way home.", "Tell the ones who wait for you.", "Ask at the counter: the train company may pay for a taxi when its train was late.",
            "A room for the night: something near, before midnight.", "Keep every receipt."]),
         ["power bank", "cable", "charger", "cash", "card", "jacket", "torch", "headlamp", "umbrella", "water", "toothbrush"]),
    ]

    private static func strings(_ v: JSONValue?) -> [String]? { v?.arrayValue?.compactMap(\.stringValue) }

    /// The ready ones as he changed them, then his own, A to Z. A card removed is left out.
    public func whatIfCards() -> [WhatIfCard] {
        let kept = meta.filter { $0.key.hasPrefix(Library.whatIfPrefix) }
        func card(_ id: String, _ v: JSONValue) -> WhatIfCard? {
            guard v["gone"]?.boolValue != true, let title = v["title"]?.stringValue, !title.isEmpty else { return nil }
            return WhatIfCard(id: id, title: title, steps: Library.strings(v["steps"]) ?? [], things: Library.strings(v["things"]))
        }
        let ready = Library.whatIfReady.compactMap { r -> WhatIfCard? in kept[Library.whatIfPrefix + r.card.id].map { card(r.card.id, $0) } ?? r.card }
        let ids = Set(Library.whatIfReady.map(\.card.id))
        let own = kept.compactMap { key, v -> WhatIfCard? in let id = String(key.dropFirst(Library.whatIfPrefix.count)); return ids.contains(id) ? nil : card(id, v) }
        return ready + own.sorted { ($0.title.lowercased(), $0.id) < ($1.title.lowercased(), $1.id) }
    }
    public var whatIfRemoved: Int { Library.whatIfReady.filter { meta[Library.whatIfPrefix + $0.card.id]?["gone"]?.boolValue == true }.count }

    /// Which thing in which pouch helps: what he chose, or what its name says. What is broken or lent out is said, and last.
    public func whatIfHelp(_ c: WhatIfCard) -> [WhatIfHelp] {
        let pouches = edcPouches(), names = Library.whatIfReady.first { $0.card.id == c.id }?.words ?? []
        var by: [String: Item] = [:]
        for it in items where !it.retired && !Library.isGone(it) { by[it.id] = it }
        var seen = Set<String>(), out: [WhatIfHelp] = []
        for p in pouches { for t in p.contents where !seen.contains(t) {
            guard let it = by[t] else { continue }
            let fits = c.things.map { $0.contains(t) } ?? names.contains { Library.helps(normName(it.name), $0) && !Library.onlyLooksLike(normName(it.name), $0) }
            guard fits else { continue }
            seen.insert(t)
            let now = pouches.first { $0.id == it.extra[EDC_NOW_KEY]?.stringValue && $0.contents.contains(t) }
            let place = now.map { "In \($0.name) now" } ?? "Belongs in " + pouches.filter { $0.contents.contains(t) }.map(\.name).joined(separator: ", ")
            let broken = Library.brokenWords(it)
            out.append(WhatIfHelp(item: it, place: place, out: broken.isEmpty ? Library.lentLine(it) : broken))
        } }
        return out.filter(\.out.isEmpty) + out.filter { !$0.out.isEmpty }
    }
    /// A phone holder is no phone, an Allen key opens no door.
    static func onlyLooksLike(_ name: String, _ word: String) -> Bool {
        let words = Set(name.split { !$0.isLetter }.map(String.init))
        switch word {
        case "key", "keys": return !words.isDisjoint(with: ["hex", "allen"])
        case "phone": return !words.isDisjoint(with: ["holder", "case", "cover", "stand", "mount"])
        case "pen", "pump": return words.contains("insulin")
        case "plug": return !isPowerPlug(words)
        default: return false
        }
    }
    /// "key" is in "House keys", not in "Monkey": from the beginning of a word.
    static func helps(_ name: String, _ word: String) -> Bool {
        var from = name.startIndex
        while let r = name.range(of: word, range: from..<name.endIndex) {
            let end = name[r.upperBound...].prefix { $0.isLetter }
            if r.lowerBound == name.startIndex || !name[name.index(before: r.lowerBound)].isLetter, ["", "s", "es"].contains(String(end)) || word.count > 5 { return true }
            from = r.upperBound
        }
        return false
    }

    /// What is wrong, "" = kept. `id` "" = a new card.
    public mutating func saveWhatIf(_ c: WhatIfCard) -> String {
        let title = jsTrim(c.title), steps = c.steps.map { jsTrim($0) }.filter { !$0.isEmpty }
        if title.isEmpty { return "Give the card a name first." }
        if steps.isEmpty { return "Write at least one step." }
        let key = Library.whatIfPrefix + (c.id.isEmpty ? PackingEnv.makeId() : c.id)
        var o = meta[key]?.objectValue ?? [:]
        o["title"] = .string(title); o["steps"] = .array(steps.map { .string($0) }); o["gone"] = nil
        o["things"] = c.things.map { .array($0.map { .string($0) }) }
        meta[key] = .object(o)
        return ""
    }
    public mutating func removeWhatIf(_ id: String) {
        // A ready one is remembered as removed, his own goes.
        let key = Library.whatIfPrefix + id
        if Library.whatIfReady.contains(where: { $0.card.id == id }) { meta[key] = .object(["gone": .bool(true)]) } else { meta[key] = nil }
    }
    /// The ready cards he removed, back as they were made.
    public mutating func bringBackWhatIfs() {
        for r in Library.whatIfReady where meta[Library.whatIfPrefix + r.card.id]?["gone"]?.boolValue == true { meta[Library.whatIfPrefix + r.card.id] = nil }
    }
}

// MARK: - Check by voice (16)

public enum PouchWord: String, CaseIterable, Sendable {
    case yes, missing, again, stop

    /// Every way of saying each word (as Pack by voice: `VoiceWord`). No phrase is in two lists.
    public static let accepted: [(word: PouchWord, says: [String])] = [
        (.yes, ["yes", "yeah", "yep", "yup", "yes it is", "here", "its here", "there", "got it", "have it", "ok", "okay", "check", "done", "packed", "charged", "full", "in"]),
        (.missing, ["missing", "its missing", "mission", "no", "nope", "not here", "not there", "isnt there", "isnt here", "gone", "not charged", "empty", "dont have it"]),
        (.again, ["again", "repeat", "say again", "what", "pardon", "sorry", "which one"]),
        (.stop, ["stop", "stop it", "end", "quit", "finish", "finished", "enough", "cancel", "all done", "thats it", "thats all"]),
    ]
    public static var expected: [String] { accepted.flatMap(\.says) }

    /// "It isn't charged", "nothing there", "here, no it is not": a not anywhere, and it is no yes. Only these are no not.
    static let harmless = ["no problem", "no problems", "no worries", "not a problem", "dont worry"]
    static let nots: Set<String> = ["not", "no", "nope", "isnt", "arent", "wasnt", "havent", "hasnt", "dont", "doesnt", "didnt", "cant", "cannot", "never", "nothing", "none", "without"]

    /// The first phrase in it wins, and at each place the longest ("not here" is missing, "here" alone is yes).
    public static func heard(_ text: String) -> PouchWord? {
        var words = VoiceWord.normalised(text)
        for h in harmless.map({ $0.split(separator: " ").map(String.init) }) {
            while let i = words.indices.first(where: { words[$0...].starts(with: h) }) { words.removeSubrange(i..<(i + h.count)) }
        }
        let longest = accepted.flatMap(\.says).map { $0.split(separator: " ").count }.max() ?? 1
        for i in words.indices {
            for n in stride(from: min(longest, words.count - i), through: 1, by: -1) {
                let phrase = words[i..<(i + n)].joined(separator: " ")
                if let hit = accepted.first(where: { $0.says.contains(phrase) }) {
                    return hit.word == .yes && !nots.isDisjoint(with: words) ? .missing : hit.word
                }
            }
        }
        return nots.isDisjoint(with: words) ? nil : .missing
    }
}

/// One spoken check of a pouch: each thing not ticked yet, then, for one with a battery, whether it is charged.
/// A value the page holds; the ticks are the pouch's own, one step at a time.
public struct PouchVoice: Equatable, Sendable {
    public enum Ask: Equatable, Sendable { case here, charged }
    public struct Step: Equatable, Sendable { public let thingId: String, name: String; public let ask: Ask }

    public let pouchId: String
    public private(set) var steps: [Step]
    public private(set) var at = 0
    public private(set) var missing: [String] = []
    public private(set) var empty: [String] = []
    public private(set) var stopped = false

    public init(pouchId: String, library: Library, today: String) {
        self.pouchId = pouchId
        steps = library.edcRows(id: pouchId, today: today).filter { !$0.aside && $0.out.isEmpty }.flatMap { r -> [Step] in
            (r.packed ? [] : [Step(thingId: r.id, name: jsTrim(r.item.name), ask: .here)]) + (r.charged == false ? [Step(thingId: r.id, name: jsTrim(r.item.name), ask: .charged)] : [])
        }
    }

    public var current: Step? { at < steps.count ? steps[at] : nil }
    public var isOver: Bool { stopped || at >= steps.count }

    public var question: String {
        guard let s = current else { return "" }
        return s.ask == .here ? "\(s.name)?" : "Is \(s.name) charged?"
    }
    /// "EDC City. 7 things. Keys?"
    public func opening(_ pouch: String) -> String {
        let n = Set(steps.map(\.thingId)).count
        return "\(pouch). \(n == 1 ? "1 thing" : "\(n) things"). \(question)"
    }

    /// What a yes ticks: do this first, then `answer`.
    public func apply(_ word: PouchWord, to library: inout Library, today: String) {
        guard word == .yes, let s = current, !stopped else { return }
        if s.ask == .here { library.setEDCPacked(id: pouchId, thingId: s.thingId, true, today: today) }
        else { library.setEDCCharged(id: pouchId, thingId: s.thingId, true, today: today) }
    }

    /// Moves on, and what to say next. `library`: after the step.
    public mutating func answer(_ word: PouchWord, library: Library, today: String) -> String {
        guard let s = current, !stopped else { return "" }
        switch word {
        case .again: return question
        case .stop: stopped = true; return "Stopped. " + summary(library, today)
        case .yes: break
        case .missing: if s.ask == .here { missing.append(s.name) } else { empty.append(s.name) }
        }
        at += 1
        let rows = Dictionary(library.edcRows(id: pouchId, today: today).map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        while let n = current {
            // Done meanwhile on the other device, taken out, or missing: then nobody asks whether it is charged.
            guard let r = rows[n.thingId], !r.aside, r.out.isEmpty else { at += 1; continue }
            if n.ask == .here ? r.packed : (r.charged == true || !r.packed) { at += 1; continue }
            break
        }
        return isOver ? summary(library, today) : question
    }

    /// "2 not here: Keys, Pen. 1 to charge: Torch." or "All Systems Go."
    public func summary(_ library: Library, _ today: String) -> String {
        let s = library.edcStatus(id: pouchId, today: today)
        if s.ready { return "All Systems Go." }
        func names(_ l: [String]) -> String { l.count > 5 ? l.prefix(5).joined(separator: ", ") + " and \(l.count - 5) more" : l.joined(separator: ", ") }
        var out: [String] = []
        if !missing.isEmpty { out.append("\(missing.count) not here: \(names(missing)).") }
        if !empty.isEmpty { out.append("\(empty.count) to charge: \(names(empty)).") }
        if out.isEmpty { out.append("\(s.packed) of \(s.total) packed.") }
        if s.allPacked, s.careDue > 0 { out.append("Care is due.") }
        return out.joined(separator: " ")
    }
}
