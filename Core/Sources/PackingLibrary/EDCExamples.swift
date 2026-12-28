import Foundation
import PackingCore

// The four pouches filled with examples (0.137 — his ask of 27 Dec 2026: "create the four EDC kits with
// invented but still relevant items inside … include pictures … I will edit them later").
//
// An example is a real thing like every other, so it is in AMS Inventory at once and opens there by its
// label code. It carries one extra key, `edcExample`: the name it was made with and its picture. As long
// as both still stand it says "Example". A new name, his own photo, "I have it" or its To buy line ticked
// makes it his. NOTHING is ever deleted by itself (the review of 27 Dec 2026: every rule for "still
// untouched" could one day delete a thing of his): Remove on the example's own page does it, and he presses it.
//
// 🚨 A thing he already has with that name is USED, never doubled, and never marked: it gets a picture, a
// label code and "How to use" only where it has none. Everything else on it stays as it is.

public let EDC_EXAMPLE_KEY = "edcExample"

/// On a thing: the id of the drawing it was given. His own photo takes its place.
let EDC_DRAWING_KEY = "edcDrawing"

public struct EDCExample: Equatable, Sendable {
    public var name: String
    /// The drawing in App/Resources/EDCExamples: thing-<picture>.jpg
    public var picture: String
    var how: [String]
    var battery = false
    var care = ""
    var every = 0
}

extension Library {
    /// By the pouch's name, as `edcFirst` has it. The word after it names the pouch's own three pictures.
    static let edcExamples: [String: (pictures: String, things: [EDCExample])] = [
        "EDC Office": ("office", [
            EDCExample(name: "Pen", picture: "pen", how: ["Press the top: the tip comes out.", "Press again before it goes back in the pouch."]),
            EDCExample(name: "Pocket notebook", picture: "notebook", how: ["Date on top of each new page.", "The ribbon marks where you are."]),
            EDCExample(name: "Sticky notes", picture: "sticky", how: ["Peel from the side, not from below: it stays flat."]),
            EDCExample(name: "USB-C cable", picture: "cable", how: ["Roll it loosely, never fold it sharply."]),
            EDCExample(name: "USB-C charger", picture: "charger", how: ["Upper socket: the computer.", "Lower socket: the phone."]),
            powerBank,
            EDCExample(name: "Earbuds", picture: "earbuds", how: ["Open the case near the phone: they connect.", "Back in the case: they charge."],
                       battery: true, care: "Clean the tips with a dry cloth", every: 30),
            EDCExample(name: "USB stick", picture: "usbstick", how: ["Eject it on the Mac before you pull it out."], care: "Clear out old files", every: 182),
        ]),
        "EDC City": ("city", [
            EDCExample(name: "Keys", picture: "keys", how: ["Clip them to the loop inside the pouch."]),
            EDCExample(name: "Card wallet", picture: "wallet", how: ["Two cards and one note are enough."], care: "Take out old receipts", every: 90),
            EDCExample(name: "Flashlight", picture: "flashlight", how: ["Press once: on. Press again: off.", "Hold while on: brighter or dimmer."], battery: true),
            EDCExample(name: "Multi-tool", picture: "multitool", how: ["Open both handles fully.", "Close it with the blade away from you."], care: "Oil the hinges", every: 90),
            powerBank,
            EDCExample(name: "Folding bag", picture: "foldbag", how: ["Shake it out of its own small pocket.", "Fold in three, roll, push it back."], care: "Wash it", every: 182),
            EDCExample(name: "Folding umbrella", picture: "umbrella", how: ["Dry it open at home before it goes back."]),
            EDCExample(name: "Tissues", picture: "tissues", how: ["Start a new pack when two are left."]),
        ]),
        "EDC Hygiene": ("hygiene", [
            EDCExample(name: "Toothbrush", picture: "toothbrush", how: ["Let it dry before the cap goes on."], care: "New brush", every: 90),
            EDCExample(name: "Toothpaste", picture: "toothpaste", how: ["At most 100 ml in hand luggage."]),
            EDCExample(name: "Deodorant", picture: "deodorant", how: ["At most 100 ml in hand luggage."]),
            EDCExample(name: "Hand sanitiser", picture: "sanitiser", how: ["One press, rub until dry."], care: "Refill the bottle", every: 90),
            EDCExample(name: "Comb", picture: "comb", how: ["Rinse with warm water."]),
            EDCExample(name: "Nail clipper", picture: "clipper", how: ["Turn the lever over, then press."]),
            EDCExample(name: "Lip balm", picture: "lipbalm", how: ["Again every two hours in sun or wind."]),
            EDCExample(name: "Plasters", picture: "plasters", how: ["Clean and dry the skin first."], care: "Check the date, fill up", every: 182),
        ]),
        "EDC Travel & Hiking": ("travel", [
            EDCExample(name: "Passport", picture: "passport", how: ["Keep a photo of the first page on the phone."], care: "Check how long it is valid", every: 182),
            EDCExample(name: "First aid kit", picture: "firstaid", how: ["Plasters on top, bandage below.", "Call 112 first when it is serious."], care: "Check the dates, fill up", every: 182),
            EDCExample(name: "Headlamp", picture: "headlamp", how: ["Press once: on.", "Hold: red light, easy on the eyes at night."], battery: true),
            EDCExample(name: "Compass", picture: "compass", how: ["Hold it flat, away from the phone.", "Turn yourself until the red end is on N."]),
            EDCExample(name: "Water filter", picture: "filter", how: ["Fill the bottle, screw the filter on, drink.", "Never let it freeze."], care: "Rinse it backwards", every: 90),
            EDCExample(name: "Whistle", picture: "whistle", how: ["Six blasts in a minute, then a minute of rest: help."]),
            EDCExample(name: "Fire starter", picture: "firestarter", how: ["Scrape slowly, close to dry grass or bark.", "Only where fires are allowed."]),
            EDCExample(name: "Emergency blanket", picture: "blanket", how: ["Wrap it round the body, the head too.", "Leave the face free."]),
            EDCExample(name: "Sunscreen", picture: "sunscreen", how: ["Half an hour before the sun.", "Again every two hours."], care: "Check the date", every: 365),
            EDCExample(name: "Travel adapter", picture: "adapter", how: ["Push out the pins of the country.", "It does not change the voltage."]),
        ]),
    ]
    private static let powerBank = EDCExample(name: "Power bank", picture: "powerbank",
        how: ["Press the button: the lights show how full it is.", "On a plane: always in the hand luggage."], battery: true, care: "Charge it, even unused", every: 90)

    /// Can this pouch be filled? One of the four, with nothing in it.
    public func canFillEDC(id: String) -> Bool {
        guard let p = edcPouch(id: id) else { return false }
        return Library.edcExamples[p.name] != nil && p.contents.isEmpty
    }

    /// An example still: nobody has made it his.
    public static func isEDCExample(_ it: Item) -> Bool {
        guard case .object(let o)? = it.extra[EDC_EXAMPLE_KEY] else { return false }
        return it.name == o["name"]?.stringValue && it.photos == [o["photo"]?.stringValue ?? ""].filter { !$0.isEmpty }
    }

    /// The four pouches, those he has not, and examples in every one of them that is empty.
    /// `picture`: the bytes of a drawing by its file name, nil = go on without.
    public mutating func setUpEDCsWithExamples(today: String, picture: (String) -> Data?) {
        setUpEDCs()
        for p in edcPouches() { fillEDC(id: p.id, today: today, picture: picture) }
    }

    @discardableResult
    public mutating func fillEDC(id: String, today: String, picture: (String) -> Data?) -> Bool {
        guard canFillEDC(id: id), let p = edcPouch(id: id), let kit = Library.edcExamples[p.name] else { return false }
        for role in EDCPhoto.allCases where p.photos[role] == nil {
            if let jpeg = picture("pouch-\(kit.pictures)-\(role.rawValue)") { setEDCPhoto(id: id, role, jpeg: jpeg) }
        }
        for e in kit.things {
            guard let thing = exampleThing(e, today: today, picture: picture) else { continue }
            addToEDC(id: id, thingId: thing, today: today)
        }
        return true
    }

    /// Not put aside, given away, a pouch or a reminder.
    static func canBeExample(_ h: Item) -> Bool { !h.retired && !isGone(h) && h.extra[EDC_KEY] == nil && h.itemType != "reminder" }

    mutating func exampleThing(_ e: EDCExample, today: String, picture: (String) -> Data?) -> String? {
        let have = items.first { normName($0.name) == normName(e.name) }
        // Put aside, given away, a pouch or a reminder: left alone.
        if let h = have, !Library.canBeExample(h) { return nil }
        guard let id = have?.id ?? addThing(name: e.name)?.id else { return nil }
        if thingPhotoIds(id: id).isEmpty, let jpeg = picture("thing-\(e.picture)"), let drawn = addThingPhoto(id: id, jpeg: jpeg) {
            _ = updateThing(id: id) { $0.extra[EDC_DRAWING_KEY] = .string(drawn.id) }
        }
        giveThingLabelCode(id: id)
        _ = updateThing(id: id) { it in
            if Library.howTo(it).isEmpty { Library.setHowTo(&it, text: e.how.joined(separator: "\n")) }
            guard have == nil else { return }
            if e.battery { Library.setBattery(&it, true) }
            if e.every > 0 { it.maintenance = Maintenance(notes: e.care, intervalDays: e.every, lastDone: today) }
            it.extra[EDC_EXAMPLE_KEY] = .object(["name": .string(e.name), "photo": .string(it.photos.first ?? "")])
        }
        return id
    }

    /// "I have it": the thing is his.
    public mutating func ownEDCExample(thingId: String) {
        guard items.contains(where: { $0.id == thingId && $0.extra[EDC_EXAMPLE_KEY] != nil }) else { return }
        _ = updateThing(id: thingId) { $0.extra[EDC_EXAMPLE_KEY] = nil }
    }

    /// Remove on an example's page: out of every pouch, its line on To buy, and the thing itself.
    @discardableResult
    public mutating func removeEDCExample(thingId: String, today: String) -> Bool {
        guard let it = items.first(where: { $0.id == thingId }), Library.isEDCExample(it),
              !bags().contains(where: { $0.id == thingId }) else { return false }      // one of his bags by now: kept
        for p in items.compactMap(Library.edcPouch) where p.contents.contains(thingId) {
            change(p.id) { $0.contents.removeAll { $0 == thingId } }
            settleEDC(p.id, today: today)
        }
        actions.removeAll { $0.itemId == thingId && $0.kind == "shopping" && !$0.done }
        return deleteThing(id: thingId)
    }

    /// His own photo was just added: the drawing it was given goes.
    mutating func dropEDCDrawing(of id: String) {
        guard let it = items.first(where: { $0.id == id }), let drawing = it.extra[EDC_DRAWING_KEY]?.stringValue else { return }
        _ = updateThing(id: id) { $0.extra[EDC_DRAWING_KEY] = nil; $0.extra[EDC_EXAMPLE_KEY] = nil }
        _ = removeThingPhoto(id: id, photoId: drawing)
    }
}
