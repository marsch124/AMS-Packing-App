import XCTest
import PackingCore
@testable import PackingLibrary

/// EDC pouches, 0.145: lent out, the surprise test, what-if cards, check by voice. Invented data only — this repository is public.
final class EDCMoreTests: XCTestCase {
    let today = "2027-01-10"
    override func setUp() { PackingEnv.freeze(at: "2027-01-10T09:00:00.000Z") }
    override func tearDown() { PackingEnv.reset() }

    private func made(_ names: [String]) -> (lib: Library, pouch: String, other: String, ids: [String]) {
        var lib = Library(); lib.setUpEDCs()
        let p = lib.edcPouches(), ids = names.map { lib.addThing(name: $0)!.id }
        for t in ids { lib.addToEDC(id: p[0].id, thingId: t, today: today) }
        return (lib, p[0].id, p[1].id, ids)
    }
    private func item(_ l: Library, _ id: String) -> Item { l.items.first { $0.id == id }! }

    /// The one or two words on Home's small button (0.150).
    func testTheShortWordsOnHome() {
        var s = EDCStatus(); XCTAssertEqual(s.short, "Empty")
        s.lent = 1; XCTAssertEqual(s.short, "All out"); s.lent = 0
        s.total = 8; XCTAssertEqual(s.short, "0/8")
        s.packed = 8; s.batteries = 3; s.charged = 1; XCTAssertEqual(s.short, "Charge 2")
        s.charged = 3; s.careDue = 1; XCTAssertEqual(s.short, "Care due")
        s.careDue = 0; XCTAssertEqual(s.short, "Go")
        s.aside = 1; s.broken = 1; XCTAssertEqual(s.short, "Go, 2 out")
    }

    func testLentOutIsNotAskedForUntilItIsBack() {
        var (lib, pouch, other, t) = made(["Pen", "Torch", "Comb"])
        lib.addToEDC(id: other, thingId: t[1], today: today)
        _ = lib.updateThing(id: t[1]) { $0.extra[BATTERY_KEY] = .bool(true) }
        lib.setEDCPacked(id: pouch, thingId: t[0], true, today: today); lib.setEDCPacked(id: pouch, thingId: t[1], true, today: today); lib.setEDCPacked(id: pouch, thingId: t[2], true, today: today)
        XCTAssertFalse(lib.edcStatus(id: pouch, today: today).ready, "not charged")
        lib.lendFromEDC(thingId: t[1], to: "  ", on: today, today: today); XCTAssertNil(Library.lent(item(lib, t[1])), "lent to nobody")
        lib.lendFromEDC(thingId: t[1], to: "Kim", on: "2027-01-09", today: today)
        let s = lib.edcStatus(id: pouch, today: today)
        XCTAssertTrue(s.ready); XCTAssertEqual([s.total, s.lent, s.aside, s.broken], [2, 1, 0, 0]); XCTAssertEqual(s.fullWords, "All Systems Go \u{00B7} 1 lent out")
        XCTAssertEqual(lib.edcStatus(id: other, today: today).words, "All lent out")
        let row = lib.edcRows(id: pouch, today: today)[1]; XCTAssertTrue(row.out.contains("Kim")); XCTAssertFalse(row.waits)
        lib.setEDCPacked(id: pouch, thingId: t[1], true, today: today); XCTAssertFalse(lib.edcRows(id: pouch, today: today)[1].packed)
        XCTAssertTrue(lib.edcBatteries(today: today).isEmpty); XCTAssertFalse(lib.edcComingHome(id: pouch, today: today).rows.contains { $0.item.id == t[1] })
        XCTAssertEqual(lib.edcPouch(id: pouch)?.contents, t, "its place on the list is kept")
        // Broken as well while it is away: one count, the broken one. Fixed: still lent.
        lib.setBroken(thingId: t[1], words: "the switch", today: today); XCTAssertEqual(lib.edcStatus(id: pouch, today: today).without, " \u{00B7} 1 broken")
        lib.setFixed(thingId: t[1], today: today); XCTAssertEqual(lib.edcStatus(id: pouch, today: today).without, " \u{00B7} 1 lent out")
        XCTAssertFalse(lib.edcWeight(id: pouch, today: today).unknown.contains { $0.id == t[1] }, "weighed though it is away")
        XCTAssertNil(Library.lent(lib.duplicateThing(id: t[1])!), "a copy is not lent")
        // Marked on its own page, or on an older version, with its tick still there: back is never ticked.
        var old = lib; old.lentIsBack(thingId: t[1], today: today); old.setEDCPacked(id: pouch, thingId: t[1], true, today: today)
        _ = old.updateThing(id: t[1]) { $0.extra[LENT_KEY] = .object(["to": .string("Kim"), "on": .string(today)]) }
        old.lentIsBack(thingId: t[1], today: today); XCTAssertFalse(old.edcRows(id: pouch, today: today)[1].packed); XCTAssertEqual(old.lentToNames(), ["Kim"])
        lib.lentIsBack(thingId: t[1], today: today)
        XCTAssertFalse(lib.edcStatus(id: pouch, today: today).ready); XCTAssertEqual(lib.edcStatus(id: pouch, today: today).words, "2 of 3 packed")
    }

    func testTheSurpriseTestPicksThreeAndTheNextMonthOthers() {
        var (lib, pouch, _, t) = made(["Torch", "Pen", "Pen case", "Comb", "Umbrella", "Lighter", "Keys"])
        func names() -> Set<String> { Set(lib.surpriseTest(today: today).map(\.item.name)) }
        let first = lib.surpriseTest(today: today)
        XCTAssertEqual(first.count, 3); XCTAssertEqual(lib.surpriseWaiting(today: today), 3); XCTAssertEqual(lib.surpriseTest(today: "2027-01-28").map(\.id), first.map(\.id), "the same all month")
        XCTAssertTrue(first.allSatisfy { ["Torch", "Pen", "Umbrella", "Lighter"].contains($0.item.name) }, "those with something to try come first")
        XCTAssertEqual(Library.surpriseTry(item(lib, t[0])), "Does it still light?"); XCTAssertNil(Library.surpriseTry(item(lib, t[2])))
        lib.answerSurprise(thingId: first[0].id, .works, today: today)
        // Broken there: it stays on the list as answered, though the pouch does not ask for it.
        lib.setBroken(thingId: first[1].id, words: "", today: today); lib.answerSurprise(thingId: first[1].id, .broken, today: today)
        lib.answerSurprise(thingId: first[2].id, .later, today: today)
        XCTAssertEqual(lib.surpriseTest(today: today).map(\.id), first.map(\.id)); XCTAssertEqual(lib.surpriseWaiting(today: today), 0)
        lib.answerSurprise(thingId: first[2].id, nil, today: today); XCTAssertEqual(lib.surpriseWaiting(today: today), 1)
        let next = lib.surpriseTest(today: "2027-02-01")
        XCTAssertEqual(next.count, 3); XCTAssertFalse(next.contains { $0.id == first[0].id || $0.id == first[1].id }, "tested last month, or broken")
        XCTAssertTrue(next.contains { $0.id == first[2].id }, "put off: asked again"); XCTAssertEqual(names().count, 3)
        // Once looked at, the month's three stay, whatever is added.
        var kept = lib; kept.keepSurprise(today: "2027-02-01"); let lamp = kept.addThing(name: "Head torch")!.id; kept.addToEDC(id: pouch, thingId: lamp, today: "2027-02-02")
        XCTAssertEqual(kept.surpriseTest(today: "2027-02-20").map(\.id), next.map(\.id)); XCTAssertTrue(kept.surpriseTest(today: "2027-03-01").count == 3)
        for (n, ask) in [("Ear plugs", nil), ("Travel ear plugs", nil), ("Light jacket", nil), ("Insulin pen", nil), ("USB charger", "Does it still charge?"), ("iPad charger", "Does it still charge?"), ("Travel plug", "Does it still charge?"), ("Tablet computer", nil)] as [(String, String?)] { XCTAssertEqual(Library.surpriseTry(Item(id: "x", name: n)), ask, n) }
        // Lent out is not here to test; an empty app has nothing.
        // One of the three lent: another takes its place. Fewer than three things: nothing is fixed yet.
        var less = kept; let gone = next[0].id; less.lendFromEDC(thingId: gone, to: "Kim", on: "2027-02-03", today: "2027-02-03")
        XCTAssertEqual(less.surpriseTest(today: "2027-02-20").count, 3); XCTAssertFalse(less.surpriseTest(today: "2027-02-20").contains { $0.id == gone })
        XCTAssertTrue(Set(next.map(\.id)).subtracting([gone]).isSubset(of: Set(less.surpriseTest(today: "2027-02-20").map(\.id))))
        var (few, _, _, f) = made(["Pen"]); few.answerSurprise(thingId: f[0], .works, today: today); XCTAssertNil(few.meta[Library.surpriseKey])
        lib.lendFromEDC(thingId: first[2].id, to: "Kim", on: today, today: today); XCTAssertFalse(lib.surpriseTest(today: "2027-02-01").contains { $0.id == first[2].id })
        XCTAssertTrue(Library().surpriseTest(today: today).isEmpty); _ = pouch
    }

    func testWhatIfCardsKnowWhatHelpsAndWhereItIs() {
        var (lib, pouch, _, t) = made(["Spare key", "Monkey toy", "Power bank", "Tyre levers", "Glue"])
        func card(_ id: String) -> WhatIfCard { lib.whatIfCards().first { $0.id == id }! }
        XCTAssertEqual(lib.whatIfCards().count, 6)
        lib.setEDCPacked(id: pouch, thingId: t[0], true, today: today)
        XCTAssertEqual(lib.whatIfHelp(card("locked")).map(\.item.name), ["Spare key", "Power bank"]); XCTAssertEqual(lib.whatIfHelp(card("locked"))[0].place, "In EDC Office now")
        XCTAssertEqual(lib.whatIfHelp(card("tyre")).map(\.item.name), ["Tyre levers"]); XCTAssertEqual(lib.whatIfHelp(card("tyre"))[0].place, "Belongs in EDC Office")
        lib.lendFromEDC(thingId: t[0], to: "Kim", on: today, today: today)
        XCTAssertEqual(lib.whatIfHelp(card("locked")).map(\.item.name), ["Power bank", "Spare key"], "what is lent out comes last"); XCTAssertTrue(lib.whatIfHelp(card("locked"))[1].out.contains("Kim"))
        for (n, w, helps) in [("Multitool with hex keys", "multitool", true), ("Hex keys", "key", false), ("Key ring", "key", true), ("Card holder", "card", true), ("Phone holder", "phone", false), ("Ear plugs", "plug", false), ("USB plug", "plug", true)] {
            XCTAssertEqual(Library.helps(normName(n), w) && !Library.onlyLooksLike(normName(n), w), helps, n)
        }
        // Two of one thing become one: that it is lent is not lost, and it is on no tick.
        var two = lib; let twin = two.addThing(name: "Spare key two")!.id; two.addToEDC(id: pouch, thingId: twin, today: today); two.setEDCPacked(id: pouch, thingId: twin, true, today: today)
        XCTAssertTrue(two.mergeThing(keep: twin, from: t[0])); XCTAssertEqual(Library.lent(item(two, twin))?.to, "Kim"); XCTAssertFalse(two.edcRows(id: pouch, today: today).first { $0.id == twin }!.packed)
        // His own words and things; removed and brought back; a card of his own.
        var mine = card("tyre"); mine.title = "Puncture"; mine.things = [t[4]]; XCTAssertEqual(lib.saveWhatIf(mine), "")
        XCTAssertEqual(lib.whatIfCards()[0].title, "Puncture"); XCTAssertEqual(lib.whatIfHelp(card("tyre")).map(\.item.name), ["Glue"])
        XCTAssertNotEqual(lib.saveWhatIf(WhatIfCard(id: "", title: " ", steps: ["a"])), ""); XCTAssertNotEqual(lib.saveWhatIf(WhatIfCard(id: "", title: "A", steps: [" "])), "")
        XCTAssertEqual(lib.saveWhatIf(WhatIfCard(id: "", title: "Rain", steps: ["Go in", " "])), ""); XCTAssertEqual(lib.whatIfCards().last?.steps, ["Go in"])
        lib.removeWhatIf("tyre"); XCTAssertEqual(lib.whatIfCards().count, 6); XCTAssertEqual(lib.whatIfRemoved, 1)
        lib.bringBackWhatIfs(); XCTAssertEqual(lib.whatIfCards()[0].title, "Flat tyre on the bike"); lib.removeWhatIf(lib.whatIfCards().last!.id); XCTAssertEqual(lib.whatIfCards().count, 6)
        XCTAssertTrue(Library.isNotebookNote("edcWhatIf:tyre"), "in the backup and the sync")
    }

    func testTheVoiceAsksForWhatIsNotTicked() {
        var (lib, pouch, _, t) = made(["Keys", "Torch", "Pen"])
        _ = lib.updateThing(id: t[1]) { $0.extra[BATTERY_KEY] = .bool(true) }
        lib.setEDCPacked(id: pouch, thingId: t[0], true, today: today)
        for (s, w) in [("yes", PouchWord.yes), ("Yeah it's here", .yes), ("not here", .missing), ("No", .missing), ("it's missing", .missing), ("say again", .again), ("stop", .stop), ("It isn\u{2019}t charged", .missing), ("not packed", .missing), ("I haven't got it", .missing), ("nothing there", .missing), ("not in", .missing), ("it is packed", .yes), ("Yes, no problem", .yes), ("here, don't worry", .yes), ("yes, no, it is not", .missing)] { XCTAssertEqual(PouchWord.heard(s), w, s) }
        XCTAssertNil(PouchWord.heard("banana")); XCTAssertEqual(Set(PouchWord.expected).count, PouchWord.expected.count, "a phrase in two lists")
        var v = PouchVoice(pouchId: pouch, library: lib, today: today)
        XCTAssertEqual(v.opening("City"), "City. 2 things. Torch?")
        func say(_ w: PouchWord) -> String { let now = v; now.apply(w, to: &lib, today: today); return v.answer(w, library: lib, today: today) }
        XCTAssertEqual(say(.again), "Torch?"); XCTAssertEqual(say(.yes), "Is Torch charged?"); XCTAssertEqual(say(.missing), "Pen?")
        XCTAssertEqual(say(.missing), "1 not here: Pen. 1 to charge: Torch."); XCTAssertTrue(v.isOver)
        // Missing is not asked whether it is charged; all there: All Systems Go.
        lib.startEDCCheck(id: pouch); v = PouchVoice(pouchId: pouch, library: lib, today: today)
        _ = say(.yes); XCTAssertEqual(say(.missing), "Pen?"); _ = say(.stop); XCTAssertTrue(v.stopped)
        v = PouchVoice(pouchId: pouch, library: lib, today: today); _ = say(.yes); _ = say(.yes); XCTAssertEqual(say(.yes), "All Systems Go.")
        XCTAssertTrue(PouchVoice(pouchId: pouch, library: lib, today: today).isOver)
    }
}
