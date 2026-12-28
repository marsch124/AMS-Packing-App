import XCTest
import PackingCore
@testable import PackingLibrary

/// EDC pouches, 0.140: headings, single examples, To buy, broken, dots, weight, wishes, best before, care.
/// Invented data only — this repository is public.
final class EDCThingsTests: XCTestCase {
    let today = "2026-12-28"
    override func setUp() { PackingEnv.freeze(at: "2026-12-28T09:00:00.000Z") }
    override func tearDown() { PackingEnv.reset() }

    /// Office: Pen, Lamp, Cream, Comb. City: Pen.
    private struct Made { var lib = Library(); var office = "", city = "", pen = "", lamp = "", cream = "", comb = "" }
    private func made() -> Made {
        var m = Made()
        m.lib.setUpEDCs()
        let p = m.lib.edcPouches()
        m.office = p[0].id; m.city = p[1].id
        func add(_ n: String) -> String { m.lib.addThing(name: n)!.id }
        m.pen = add("Pen"); m.lamp = add("Lamp"); m.cream = add("Cream"); m.comb = add("Comb")
        for t in [m.pen, m.lamp, m.cream, m.comb] { m.lib.addToEDC(id: m.office, thingId: t, today: today) }
        m.lib.addToEDC(id: m.city, thingId: m.pen, today: today)
        return m
    }
    private func item(_ l: Library, _ id: String) -> Item { l.items.first { $0.id == id }! }
    private func undone(_ before: Library, _ after: Library) throws -> Library {
        let step = try XCTUnwrap(UndoStep.make(id: 1, name: "x", from: before.records(), to: after.records(), in: after))
        return after.reverting(step, inverseId: 2).library
    }

    func testHeadingsStandAmongTheThingsAndTheListStaysPlain() throws {
        var m = made()
        let opened = m.lib.edcEditLines(id: m.office)
        func line(_ id: String) -> EDCEditLine { opened.first { $0.id == id }! }
        let before = m.lib
        let lines = [line(m.pen), EDCEditLine(id: "h1", name: "To write", isHead: true), line(m.comb), line(m.lamp),
                     EDCEditLine(id: "h2", name: "Wash", isHead: true), line(m.cream)]
        func save(_ l: [EDCEditLine], _ o: [EDCEditLine]) -> String { m.lib.saveEDC(id: m.office, name: "EDC Office", icon: "box", colour: "#c89600", lines: l, opened: o, today: today) }
        XCTAssertEqual(save(lines, opened), "")
        XCTAssertEqual(m.lib.edcPouch(id: m.office)?.contents, [m.pen, m.comb, m.lamp, m.cream], "0.138 shows the plain list")
        func shown() -> [String] { m.lib.edcGroups(id: m.office).map { "\($0.head?.words ?? "-"):\($0.things.map { item(m.lib, $0).name }.joined(separator: ","))" } }
        XCTAssertEqual(shown(), ["-:Pen", "To write:Comb,Lamp", "Wash:Cream"])
        // The first one under a heading taken out, one added: the heading keeps its place, the new one is last.
        m.lib.takeOutOfEDC(id: m.office, thingId: m.comb, today: today)
        let cap = m.lib.addThing(name: "Cap")!.id; m.lib.addToEDC(id: m.office, thingId: cap, today: today)
        XCTAssertEqual(shown(), ["-:Pen", "To write:Lamp", "Wash:Cream,Cap"])
        // A tick keeps them; a heading the other device made while Edit was open stays.
        m.lib.setEDCPacked(id: m.office, thingId: m.pen, true, today: today)
        XCTAssertEqual(shown().count, 3)
        let now = m.lib.edcEditLines(id: m.office)
        XCTAssertEqual(save(now.filter { $0.id != "h1" }, now.filter { $0.id != "h2" }), "")
        XCTAssertEqual(shown(), ["-:Pen,Lamp", "Wash:Cream,Cap"])
        XCTAssertNotEqual(save([EDCEditLine(id: "h3", name: " ", isHead: true)] + now, now), "")
        XCTAssertEqual(try undone(before, m.lib).edcGroups(id: m.office).count, 1)
    }

    func testOneExampleUsesHisOwnThingAndIsOfferedOnce() {
        var m = made()
        XCTAssertNil(m.lib.edcExampleChoices(id: m.office).first { $0.example.name == "Pen" }, "it is in the pouch")
        let stick = m.lib.addThing(name: "usb stick")!.id, count = m.lib.items.count
        XCTAssertEqual(m.lib.edcExampleChoices(id: m.office, matching: "usb st").map(\.mine), [true])
        XCTAssertTrue(m.lib.addEDCExample(id: m.office, name: "USB stick", today: today) { _ in nil })
        XCTAssertEqual(m.lib.items.count, count, "his own is used"); XCTAssertFalse(Library.isEDCExample(item(m.lib, stick)))
        XCTAssertTrue(m.lib.addEDCExample(id: m.office, name: "Earbuds", today: today) { _ in nil })
        XCTAssertFalse(m.lib.addEDCExample(id: m.office, name: "Earbuds", today: today) { _ in nil })
    }

    func testUsedUpIsOnToBuyOnceUntilBought() {
        var m = made()
        m.lib.putOnToBuy(thingId: m.cream); m.lib.putOnToBuy(thingId: m.cream)
        XCTAssertEqual(m.lib.openToBuyCount(), 1); XCTAssertTrue(m.lib.isOnToBuy(item(m.lib, m.cream)))
        _ = m.lib.setActionDone(true, id: m.lib.actions[0].id)
        XCTAssertFalse(m.lib.isOnToBuy(item(m.lib, m.cream)))
        _ = m.lib.addToBuyList(text: "comb"); m.lib.putOnToBuy(thingId: m.comb)
        XCTAssertEqual(m.lib.openToBuyCount(), 1, "the line he typed counts")
    }

    func testBrokenLeavesTheCheckUntilItIsFixed() throws {
        var m = made()
        _ = m.lib.setThingBattery(id: m.lamp, true)
        for t in [m.pen, m.cream, m.comb] { m.lib.setEDCPacked(id: m.office, thingId: t, true, today: today) }
        XCTAssertFalse(m.lib.edcStatus(id: m.office, today: today).ready)
        let before = m.lib
        m.lib.setBroken(thingId: m.lamp, words: "the switch", today: today)
        XCTAssertTrue(m.lib.edcStatus(id: m.office, today: today).ready)
        XCTAssertEqual(m.lib.edcRows(id: m.office, today: today)[1].broken, "Broken: the switch")
        XCTAssertTrue(m.lib.edcBatteries(today: today).isEmpty)
        XCTAssertFalse(m.lib.edcComingHome(id: m.office, today: today).rows.contains { $0.id == m.lamp })
        m.lib.setEDCPacked(id: m.office, thingId: m.lamp, true, today: today)
        XCTAssertEqual(m.lib.edcStatus(id: m.office, today: today).packed, 3)
        XCTAssertEqual(Library.brokenWords(m.lib.duplicateThing(id: m.lamp)!), "", "a copy is another lamp")
        XCTAssertEqual(try undone(before, m.lib).edcStatus(id: m.office, today: today).total, 4)
        m.lib.setFixed(thingId: m.lamp, today: today)
        XCTAssertFalse(m.lib.edcStatus(id: m.office, today: today).ready)
    }

    func testAYearWithoutATickIsAskedOnce() {
        var m = made()
        PackingEnv.freeze(at: "2027-12-20T09:00:00.000Z")
        m.lib.setEDCPacked(id: m.office, thingId: m.pen, true, today: "2027-12-20")
        PackingEnv.freeze(at: "2027-12-27T09:00:00.000Z")
        XCTAssertEqual(m.lib.edcNotNeeded(id: m.office, today: "2027-12-27"), [])
        PackingEnv.freeze(at: "2027-12-28T09:00:00.000Z")
        XCTAssertEqual(m.lib.edcNotNeeded(id: m.office, today: "2027-12-28").map(\.name), ["Lamp", "Cream", "Comb"])
        XCTAssertEqual(m.lib.edcNotNeeded(id: m.city, today: "2027-12-28"), [], "not used itself")
        m.lib.keepInEDC(id: m.office, thingId: m.lamp, today: "2027-12-28")
        m.lib.takeOutOfEDC(id: m.office, thingId: m.comb, today: "2027-12-28")
        XCTAssertEqual(m.lib.edcNotNeeded(id: m.office, today: "2027-12-28").map(\.name), ["Cream"])
        XCTAssertTrue(m.lib.items.contains { $0.id == m.comb }, "taken out, not deleted")
        // A pouch of 0.139 has no days: counted from the first tick.
        m.lib.writePouch(m.office, "days", nil)
        XCTAssertEqual(m.lib.edcNotNeeded(id: m.office, today: "2027-12-28"), [])
        m.lib.setEDCPacked(id: m.office, thingId: m.pen, true, today: "2027-12-28")
        XCTAssertEqual(m.lib.edcCountedSince(id: m.office), "2027-12-28")
    }

    func testWeightAddsWhatIsKnown() {
        var m = made()
        for (t, g) in [(m.pen, 12.0), (m.lamp, 80), (m.office, 150)] { _ = m.lib.updateThing(id: t) { $0.weight = g } }
        let w = m.lib.edcWeight(id: m.office, today: today)
        XCTAssertEqual(w.total, 242); XCTAssertEqual(w.known.map(\.item.name), ["EDC Office", "Lamp", "Pen"]); XCTAssertEqual(w.unknown.count, 2)
    }

    func testDotsBelongToTheirPhoto() {
        var m = made()
        m.lib.setEDCPhoto(id: m.office, .open, jpeg: Data([1]))
        m.lib.setEDCDots(id: m.office, [.init(id: m.lamp, x: 0.5, y: 2), .init(id: m.pen, x: 0.1, y: 0.2)])
        XCTAssertEqual(m.lib.edcDots(id: m.office).dots, [.init(id: m.pen, x: 0.1, y: 0.2), .init(id: m.lamp, x: 0.5, y: 1)])
        XCTAssertFalse(m.lib.edcDotsAsk(id: m.office))
        m.lib.setEDCPhoto(id: m.office, .open, jpeg: Data([2]))
        XCTAssertTrue(m.lib.edcDotsAsk(id: m.office))
        m.lib.setEDCDots(id: m.office, m.lib.edcDots(id: m.office).dots); XCTAssertFalse(m.lib.edcDotsAsk(id: m.office))
        m.lib.takeOutOfEDC(id: m.office, thingId: m.pen, today: today); XCTAssertEqual(m.lib.edcDots(id: m.office).dots.count, 1)
    }

    func testAWishIsKeptWithItsPhotoAndBecomesAThing() throws {
        var m = made()
        XCTAssertNotEqual(m.lib.saveWish(pouch: m.office, .init(name: " ")), "")
        XCTAssertEqual(m.lib.saveWish(pouch: m.office, .init(name: "Tiny stapler", words: "The grey one", link: "example.com/s"), jpeg: Data([1, 2])), "")
        let w = try XCTUnwrap(m.lib.edcWishes(id: m.office).first)
        XCTAssertTrue(m.lib.unusedPhotos(now: PackingEnv.now().addingTimeInterval(30 * 86_400)).isEmpty)
        XCTAssertTrue(Library.paperIds(item(m.lib, m.office)).contains(w.photo), "0.138 counts it as shown too")
        XCTAssertEqual(m.lib.edcStatus(id: m.office, today: today).total, 4, "a wish is never part of the check")
        // Two pouches merged keep the wishes of both.
        var merged = m.lib; XCTAssertTrue(merged.mergeThing(keep: m.city, from: m.office))
        XCTAssertEqual(merged.edcWishes(id: m.city).map(\.name), ["Tiny stapler"]); XCTAssertTrue(merged.photos.contains { $0.id == w.photo })
        XCTAssertEqual(m.lib.buyWish(pouch: m.office, wishId: w.id, today: today), "")
        let t = try XCTUnwrap(m.lib.items.first { $0.name == "Tiny stapler" })
        XCTAssertEqual([t.note, t.purchaseLink], ["The grey one", "example.com/s"]); XCTAssertEqual(t.photos, [w.photo])
        XCTAssertTrue(m.lib.photos.contains { $0.id == w.photo }); XCTAssertTrue(Library.paperIds(item(m.lib, m.office)).isEmpty)
        XCTAssertEqual(m.lib.edcPouch(id: m.office)?.contents.last, t.id); XCTAssertTrue(m.lib.edcWishes(id: m.office).isEmpty)
    }

    func testBestBeforeIsSaidAMonthAheadAndHoldsThePouchOnceOver() {
        var m = made()
        func date(_ d: String) { _ = m.lib.updateThing(id: m.cream) { $0.expiry = d } }
        date("2027-01-28"); XCTAssertEqual(Library.dateSoon(item(m.lib, m.cream), today: today), "")
        date("2027-01-27"); XCTAssertEqual(Library.dateSoon(item(m.lib, m.cream), today: today), "Best before 27 Jan 2027")
        date(today); XCTAssertEqual(m.lib.edcStatus(id: m.office, today: today).careDue, 0, "good through the day itself")
        date("2026-12-27"); XCTAssertEqual(m.lib.edcStatus(id: m.office, today: today).careDue, 1)
        XCTAssertEqual(m.lib.edcRows(id: m.office, today: today)[2].careDue, "Past its best before date, 27 Dec")
        m.lib.edcCareDone(thingId: m.cream, today: today)
        XCTAssertNil(item(m.lib, m.cream).maintenance, "a date is not care that was done")
    }

    func testAllCareInOrderAndTheHistoryIsKept() throws {
        var m = made()
        _ = m.lib.updateThing(id: m.lamp) { $0.extra[INV_CARE_KEY] = .array([.object(["id": .string("a"), "what": .string("Clean"), "everyDays": .number(30), "last": .string("2026-12-20")]),
                                                                            .object(["id": .string("b"), "what": .string("New bulb"), "everyDays": .number(365), "last": .string("")])]) }
        _ = m.lib.updateThing(id: m.pen) { $0.maintenance = Maintenance(notes: "Refill\nTurn the top\nPull it out", intervalDays: 30, lastDone: "2026-11-01") }
        _ = m.lib.updateThing(id: m.cream) { $0.expiry = "2027-01-05" }
        XCTAssertEqual(m.lib.edcAllCare(today: today).map { "\($0.item.name) \($0.what) \($0.next) \($0.due)" },
                       ["Pen Refill 2026-12-01 true", "Cream Best before 2027-01-05 false", "Lamp Clean 2027-01-19 false", "Lamp New bulb  false"])
        XCTAssertEqual(Library.careSteps(item(m.lib, m.pen)), ["Turn the top", "Pull it out"])
        let before = m.lib
        m.lib.edcCareDone(thingId: m.lamp, tasks: [0], today: today)      // before it was due
        m.lib.edcCareDone(thingId: m.pen, tasks: [0], today: today)
        XCTAssertEqual(Library.careHistory(item(m.lib, m.lamp)).map(\.day), [today, "2026-12-20"])
        XCTAssertEqual(Library.careHistory(item(m.lib, m.pen)).map(\.day), [today])
        XCTAssertEqual(m.lib.edcAllCare(today: today).first { $0.what == "New bulb" }?.next, "", "the other task is untouched")
        let back = try undone(before, m.lib)
        XCTAssertEqual(Library.careHistory(item(back, m.lamp)).map(\.day), ["2026-12-20"])
        _ = m.lib.updateThing(id: m.pen) { Library.setCareSteps(&$0, text: " One \n\nTwo") }
        XCTAssertEqual(Library.careSteps(item(m.lib, m.pen)), ["One", "Two"])
        XCTAssertEqual(item(m.lib, m.pen).maintenance?.notes, "Refill\nTurn the top\nPull it out")
    }

    func testCareDayIsASundayEveryThirteenWeeks() {
        var m = made()
        XCTAssertEqual(Library.careSundays(today: today).prefix(2), ["2027-01-03", "2027-01-10"])
        XCTAssertEqual(Library.careSundays(today: "2027-01-03").first, "2027-01-03")
        XCTAssertEqual(m.lib.edcCareDay(onOrAfter: today), "")
        m.lib.setEDCCareDay("2027-01-03")
        XCTAssertEqual(["2026-12-28", "2027-01-03", "2027-01-04", "2027-04-04", "2027-04-05"].map(m.lib.edcCareDay), ["2027-01-03", "2027-01-03", "2027-04-04", "2027-04-04", "2027-07-04"])
        XCTAssertEqual(m.lib.edcCareNotice(day: "2027-01-03"), "")
        for (t, d) in [(m.cream, "2027-04-03"), (m.comb, "2027-04-04")] { _ = m.lib.updateThing(id: t) { $0.expiry = d } }
        XCTAssertEqual(m.lib.edcCareNotice(day: "2027-01-03"), "Cream", "what comes on the next care day waits for it")
        m.lib.removeEDC(id: m.office); XCTAssertEqual(m.lib.edcCareDay(onOrAfter: today), "2027-01-03", "it is on every pouch")
        PackingEnv.freeze(at: "2026-12-28T10:00:00.000Z")
        m.lib.setEDCCareDay(""); XCTAssertEqual(m.lib.edcCareDay(onOrAfter: today), "")
    }

    // The second reviewer's points

    func testAHeadingStaysWhereItIsWhenThingsComeAndGo() {
        var m = made()
        let e = m.lib.edcEditLines(id: m.office)
        _ = m.lib.saveEDC(id: m.office, name: "EDC Office", icon: "box", colour: "#c89600",
                          lines: [e[0], .init(id: "h1", name: "To write", isHead: true), e[1], e[2], e[3], .init(id: "h2", name: "Spare", isHead: true)], opened: e, today: today)
        func shown() -> [String] { m.lib.edcGroups(id: m.office).map { "\($0.head?.words ?? "-"):\($0.things.map { item(m.lib, $0).name }.joined(separator: ","))" } }
        let cap = m.lib.addThing(name: "Cap")!.id, tape = m.lib.addThing(name: "Tape")!.id
        m.lib.addToEDC(id: m.office, thingId: cap, today: today)
        XCTAssertEqual(shown(), ["-:Pen", "To write:Lamp,Cream,Comb", "Spare:Cap"], "under the last heading, empty until now")
        m.lib.addToEDC(id: m.office, thingId: tape, today: today)
        m.lib.takeOutOfEDC(id: m.office, thingId: cap, today: today); m.lib.takeOutOfEDC(id: m.office, thingId: m.lamp, today: today)
        XCTAssertEqual(shown(), ["-:Pen", "To write:Cream,Comb", "Spare:Tape"])
        // The list in another order, by 0.138: the heading stands above the topmost of its things.
        let turned = [m.pen, m.comb, m.cream, tape]
        m.lib.change(m.office) { $0.contents = turned }
        XCTAssertEqual(shown(), ["-:Pen", "To write:Comb,Cream", "Spare:Tape"])
    }

    func testBrokenIsSaidAndNotLookedForNorHandedOn() {
        var m = made()
        for t in [m.pen, m.lamp, m.comb] { m.lib.setEDCPacked(id: m.office, thingId: t, true, today: today) }
        m.lib.setEDCAside(id: m.office, thingId: m.cream, true, today: today)
        m.lib.setEDCBack(id: m.office, thingId: m.lamp, true, today: today)
        m.lib.setBroken(thingId: m.lamp, words: "", today: today)
        XCTAssertEqual(m.lib.edcStatus(id: m.office, today: today).without, " \u{00B7} 1 left behind \u{00B7} 1 broken")
        let p = m.lib.edcPouch(id: m.office)!
        XCTAssertTrue(p.back.isEmpty && p.missing.isEmpty && p.backAt.isEmpty, "his only tick: no check any more")
        // A broken one merged into a good one: the good one stays good.
        let good = m.lib.addThing(name: "Lamp 2")!.id
        XCTAssertTrue(m.lib.mergeThing(keep: good, from: m.lamp)); XCTAssertEqual(Library.brokenWords(item(m.lib, good)), "")
        m.lib.setBroken(thingId: m.comb, words: "", today: today)
        _ = m.lib.saveWish(pouch: m.office, .init(name: "comb"))
        XCTAssertEqual(m.lib.buyWish(pouch: m.office, wishId: m.lib.edcWishes(id: m.office)[0].id, today: today), "Your Comb is marked broken. Press Fixed, or give the wish another name.")
        XCTAssertEqual(m.lib.edcWishes(id: m.office).count, 1)
    }

    func testANewDateSettlesThePouch() {
        var m = made()
        _ = m.lib.updateThing(id: m.pen) { $0.expiry = "2026-12-01" }
        m.lib.setEDCPacked(id: m.city, thingId: m.pen, true, today: today)
        XCTAssertEqual(m.lib.edcPouch(id: m.city)?.checkedAt, "")
        m.lib.setBestBefore(thingId: m.pen, "2027-12-01", today: today)
        let at = m.lib.edcPouch(id: m.city)?.checkedAt
        XCTAssertNotEqual(at, ""); XCTAssertEqual(m.lib.edcPouch(id: m.city)?.lastGo, at)
        m.lib.setBestBefore(thingId: m.pen, "2026-12-01", today: today)
        XCTAssertEqual(m.lib.edcPouch(id: m.city)?.checkedAt, ""); XCTAssertEqual(m.lib.edcPouch(id: m.city)?.lastGo, at)
    }

    func testWeightCountsAThingInACaseOnce() {
        var m = made()
        let nib = m.lib.addThing(name: "Nib")!.id, ink = m.lib.addThing(name: "Ink")!.id
        for (t, g) in [(m.pen, 10.0), (m.lamp, 80), (ink, 5)] { _ = m.lib.updateThing(id: t) { $0.weight = g } }
        _ = m.lib.updateThing(id: m.comb) { $0.extra[KIT_CONTENTS_KEY] = .array([.string(m.pen), .string(nib), .string(ink)]) }
        let w = m.lib.edcWeight(id: m.office, today: today)
        XCTAssertEqual(w.total, 95); XCTAssertEqual(w.known.map(\.item.name), ["Lamp", "Pen", "Comb"])
        XCTAssertEqual(w.unknown.map(\.name), ["EDC Office", "Cream", "Comb", "Nib"])
    }

    func testMergedThingsAndPouchesKeepTheirHeadings() {
        var m = made()
        func headings(_ id: String, _ first: [String], _ second: [String], _ a: String, _ b: String) {
            m.lib.writePouch(id, "heads", .array([(a, first), (b, second)].map { w, t in
                .object(["id": .string(w), "words": .string(w), "things": .array(t.map { .string($0) })]) }))
        }
        func shown(_ id: String) -> [String] { m.lib.edcGroups(id: id).map { "\($0.head?.words ?? "-"):\($0.things.map { item(m.lib, $0).name }.joined(separator: ","))" } }
        headings(m.office, [m.pen, m.lamp], [m.cream, m.comb], "Write", "Wash")
        XCTAssertTrue(m.lib.mergeThing(keep: m.pen, from: m.comb))
        XCTAssertEqual(shown(m.office), ["Write:Pen,Lamp", "Wash:Cream"])
        // Two pouches made one: the Pen, in both, stays where it stood in the one that is kept.
        let map = m.lib.addThing(name: "Map")!.id
        m.lib.addToEDC(id: m.city, thingId: map, today: today)
        headings(m.city, [m.pen], [map], "Pocket", "Paper")
        XCTAssertTrue(m.lib.mergeThing(keep: m.office, from: m.city))
        XCTAssertEqual(shown(m.office).filter { !$0.hasSuffix(":") }, ["Write:Pen,Lamp", "Wash:Cream", "Paper:Map"])
    }

    /// Done on the Care tab: the pouch gets its time, as after Done today.
    func testCareDoneElsewhereSettlesThePouch() {
        var m = made()
        _ = m.lib.updateThing(id: m.pen) { $0.maintenance = Maintenance(notes: "Clean it", intervalDays: 30, lastDone: "2026-11-01") }
        m.lib.setEDCPacked(id: m.city, thingId: m.pen, true, today: today)
        XCTAssertFalse(m.lib.edcStatus(id: m.city, today: today).ready)
        m.lib.logCareAndSettle(itemId: m.pen, on: today)
        XCTAssertTrue(m.lib.edcStatus(id: m.city, today: today).ready)
        XCTAssertEqual(m.lib.edcPouch(id: m.city)?.checkedAt.isEmpty, false)
    }

    func testPackingsScheduleWaitsForTheLastTaskThatIsDue() {
        var m = made()
        func task(_ id: String) -> JSONValue { .object(["id": .string(id), "what": .string(id), "everyDays": .number(30), "last": .string("2026-11-01")]) }
        _ = m.lib.updateThing(id: m.lamp) { $0.extra[INV_CARE_KEY] = .array([task("Clean"), task("Oil")]); $0.maintenance = Maintenance(notes: "Look after it", intervalDays: 30, lastDone: "2026-11-01") }
        m.lib.edcCareDone(thingId: m.lamp, tasks: [0], today: today)
        XCTAssertEqual(item(m.lib, m.lamp).maintenance?.lastDone, "2026-11-01")
        m.lib.edcCareDone(thingId: m.lamp, tasks: [1], today: today)
        XCTAssertEqual(item(m.lib, m.lamp).maintenance?.lastDone, today)
        // Done before its time: nothing was due, so Packing's own, overdue, is not said to be done.
        _ = m.lib.updateThing(id: m.lamp) { $0.maintenance = Maintenance(notes: "Look after it", intervalDays: 30, lastDone: "2026-11-01") }
        m.lib.edcCareDone(thingId: m.lamp, tasks: [0], today: today)
        XCTAssertEqual(item(m.lib, m.lamp).maintenance?.lastDone, "2026-11-01")
    }

    func testAWishPhotoIsNoPaperAndGoesWithThePouch() {
        var m = made()
        _ = m.lib.saveWish(pouch: m.office, .init(name: "Tiny stapler"), jpeg: Data([1]))
        XCTAssertTrue(m.lib.thingPapers(id: m.office).isEmpty); XCTAssertEqual(Library.papersLine(item(m.lib, m.office)), "")
        XCTAssertTrue(Library.paperIds(m.lib.duplicateThing(id: m.office)).isEmpty)
        for n in 0..<THING_PAPERS_MAX { XCTAssertNotNil(m.lib.addPaper(id: m.city, jpeg: Data([UInt8(n)]))) }
        XCTAssertTrue(m.lib.mergeThing(keep: m.city, from: m.office))
        let photo = m.lib.edcWishes(id: m.city)[0].photo
        XCTAssertTrue(Library.paperIds(item(m.lib, m.city)).contains(photo), "full of papers, and it still came along")
        m.lib.removeEDC(id: m.city); XCTAssertTrue(m.lib.thingPapers(id: m.city).contains { $0.paper.id == photo }, "no pouch any more: shown among its papers")
        XCTAssertTrue(m.lib.deleteThing(id: m.city)); XCTAssertFalse(m.lib.photos.contains { $0.id == photo })
    }

    func testAThingHeHasIsPutInAsItIs() {
        var m = made()
        let stick = m.lib.addThing(name: "USB stick")!.id, was = item(m.lib, stick)
        XCTAssertTrue(m.lib.addEDCExample(id: m.office, name: "USB stick", today: today) { _ in Data([1]) })
        XCTAssertEqual(item(m.lib, stick), was)
    }
}
