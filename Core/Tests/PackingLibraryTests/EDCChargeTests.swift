import XCTest
import PackingCore
@testable import PackingLibrary

/// EDC pouches, 0.139: the day of a charge, Charge tonight, the evening reminder, two pouches together, coming
/// home, a task for PARAGON. Invented data only — this repository is public.
final class EDCChargeTests: XCTestCase {
    let today = "2026-12-28"
    override func setUp() { at("2026-12-28T09:00:00.000Z") }
    override func tearDown() { PackingEnv.reset() }
    private func at(_ iso: String) { PackingEnv.freeze(at: iso) }

    /// Office: Keys, Power bank, Lamp. City: Keys, Power bank, Umbrella. Two batteries.
    private struct Made { var lib = Library(); var office = "", city = "", keys = "", bank = "", lamp = "", umbrella = "" }
    private func made() -> Made {
        var m = Made()
        m.lib.setUpEDCs()
        let p = m.lib.edcPouches()
        m.office = p[0].id; m.city = p[1].id
        func add(_ n: String) -> String { m.lib.addThing(name: n)!.id }
        m.keys = add("Keys"); m.bank = add("Power bank"); m.lamp = add("Lamp"); m.umbrella = add("Umbrella")
        for b in [m.bank, m.lamp] { _ = m.lib.setThingBattery(id: b, true) }
        for t in [m.keys, m.bank, m.lamp] { m.lib.addToEDC(id: m.office, thingId: t, today: today) }
        for t in [m.keys, m.bank, m.umbrella] { m.lib.addToEDC(id: m.city, thingId: t, today: today) }
        return m
    }
    private func item(_ m: Made, _ id: String) -> Item { m.lib.items.first { $0.id == id }! }
    private func days(_ m: Made, _ id: String, _ d: [String]) -> Library {
        var lib = m.lib
        _ = lib.updateThing(id: id) { $0.extra[EDC_CHARGE_DAYS_KEY] = .array(d.map { .string($0) }) }
        return lib
    }

    func testChargeTonightListsEachBatteryOnceAndTicksEveryPouch() {
        var m = made()
        XCTAssertEqual(m.lib.edcBatteries(today: today).map(\.item.name), ["Power bank", "Lamp"])
        XCTAssertEqual(m.lib.edcBatteries(today: today)[0].pouches.map(\.short), ["Office", "City"])
        m.lib.setEDCChargedEverywhere(thingId: m.bank, true, today: today)
        for p in [m.office, m.city] { XCTAssertEqual(m.lib.edcRows(id: p, today: today).first { $0.id == m.bank }?.charged, true) }
        XCTAssertEqual(Library.chargeDays(item(m, m.bank)), [today], "one charge, however many pouches")
        m.lib.setEDCAside(id: m.office, thingId: m.lamp, true, today: today)
        XCTAssertEqual(m.lib.edcBatteries(today: today).map(\.item.name), ["Power bank"], "left behind is still listed")
    }

    func testTheDayStaysWhenTheTicksClearAndAMistakeTakesItBack() throws {
        var m = made()
        m.lib = days(m, m.bank, ["2026-12-24"])
        XCTAssertEqual(Library.chargedWords(item(m, m.bank), today: today), "Charged 24 Dec")
        m.lib.setEDCCharged(id: m.office, thingId: m.bank, true, today: today)
        m.lib.setEDCCharged(id: m.city, thingId: m.bank, true, today: today)
        m.lib.setEDCCharged(id: m.city, thingId: m.bank, false, today: today)
        XCTAssertEqual(Library.lastCharged(item(m, m.bank)), today, "still ticked in Office")
        m.lib.setEDCCharged(id: m.office, thingId: m.bank, false, today: today)
        XCTAssertEqual(Library.lastCharged(item(m, m.bank)), "2026-12-24")
        let before = m.lib
        m.lib.setEDCCharged(id: m.office, thingId: m.bank, true, today: today)
        let step = try XCTUnwrap(UndoStep.make(id: 1, name: "Charged", from: before.records(), to: m.lib.records(), in: m.lib))
        XCTAssertEqual(Library.lastCharged(m.lib.reverting(step, inverseId: 2).library.items.first { $0.id == m.bank }!), "2026-12-24")
        // Cleared after six hours: the day stays. A second tick that evening is the same charge; taken back, it leaves the day.
        at("2026-12-28T19:00:00.000Z")
        XCTAssertFalse(m.lib.edcBatteries(today: today)[0].charged)
        m.lib.setEDCChargedEverywhere(thingId: m.bank, true, today: today)
        XCTAssertEqual(Library.chargeDays(item(m, m.bank)), ["2026-12-24", today])
        m.lib.setEDCChargedEverywhere(thingId: m.bank, false, today: today)
        XCTAssertEqual(Library.lastCharged(item(m, m.bank)), today)
        // A copy is another battery; two look-alikes merged keep the days of both.
        XCTAssertEqual(Library.lastCharged(try XCTUnwrap(m.lib.duplicateThing(id: m.bank))), "")
        m.lib = days(m, m.lamp, ["2026-12-01", today])
        XCTAssertTrue(m.lib.mergeThing(keep: m.bank, from: m.lamp))
        XCTAssertEqual(Library.chargeDays(item(m, m.bank)), ["2026-12-01", "2026-12-24", today])
    }

    func testRestingIsThreeMonthsAndNeverAnUnknownDay() {
        var m = made()
        XCTAssertFalse(Library.isResting(item(m, m.bank), today: today))
        m.lib = days(m, m.bank, ["2026-09-30"]); XCTAssertFalse(Library.isResting(item(m, m.bank), today: today))
        m.lib = days(m, m.bank, ["2026-09-29"]); XCTAssertTrue(m.lib.edcBatteries(today: today)[0].resting)
    }

    func testTheEveningReminderGoesByTheLastDay() {
        var m = made()
        func evening(_ day: String, _ n: Int) -> String {
            m.lib.edcChargeNotice(day: day, at: ISO8601DateFormatter().date(from: "\(day)T19:00:00Z")!, after: n)
        }
        XCTAssertEqual(evening(today, 7), "Power bank (EDC Office), Lamp (EDC Office)", "never ticked charged")
        m.lib.setEDCChargedEverywhere(thingId: m.lamp, true, today: today)
        m.lib = days(m, m.bank, ["2026-12-22"])
        XCTAssertEqual(evening(today, 7), "", "six days is not yet seven")
        XCTAssertEqual(evening("2026-12-29", 7), "Power bank (EDC Office)")
        XCTAssertEqual(evening("2027-01-04", 7), "Power bank (EDC Office), Lamp (EDC Office)")
        // Left behind tonight is quiet tonight, not next week.
        for p in [m.office, m.city] { m.lib.setEDCAside(id: p, thingId: m.bank, true, today: today) }
        at("2026-12-28T15:00:00.000Z")
        for p in [m.office, m.city] { m.lib.setEDCAside(id: p, thingId: m.bank, true, today: today) }
        m.lib.setEDCPacked(id: m.city, thingId: m.umbrella, true, today: today)
        m.lib.setEDCPacked(id: m.office, thingId: m.keys, true, today: today)
        XCTAssertEqual(evening(today, 1), ""); XCTAssertEqual(evening("2026-12-29", 7), "Power bank (EDC Office)")
    }

    func testTheLastAllSystemsGoStays() {
        var m = made()
        for t in [m.keys, m.bank, m.umbrella] { m.lib.setEDCPacked(id: m.city, thingId: t, true, today: today) }
        m.lib.setEDCCharged(id: m.city, thingId: m.bank, true, today: today)
        let right = m.lib.edcPouch(id: m.city)!.checkedAt
        XCTAssertFalse(right.isEmpty)
        at("2026-12-29T09:00:00.000Z")
        m.lib.setEDCPacked(id: m.city, thingId: m.keys, true, today: "2026-12-29")
        XCTAssertEqual(m.lib.edcPouch(id: m.city)?.checkedAt, ""); XCTAssertEqual(m.lib.edcPouch(id: m.city)?.lastGo, right)
        // Right again on a device with 0.138, which writes `checkedAt` only: the later one counts.
        _ = m.lib.updateThing(id: m.city) { it in
            guard case .object(var o)? = it.extra[EDC_KEY] else { return }
            o["checkedAt"] = .string("2026-12-29T08:00:00.000Z"); it.extra[EDC_KEY] = .object(o)
        }
        XCTAssertEqual(m.lib.edcPouch(id: m.city)?.lastGo, "2026-12-29T08:00:00.000Z")
    }

    func testTwoPouchesTogetherAskOnceForAThingInBoth() {
        var m = made()
        func rows() -> [EDCRow] { m.lib.edcTogether(m.office, m.city, today: today) }
        XCTAssertEqual(rows().map(\.item.name), ["Keys", "Power bank", "Lamp", "Umbrella"])
        m.lib.setEDCPacked(id: m.city, thingId: m.keys, true, today: today)
        XCTAssertTrue(rows()[0].packed); XCTAssertEqual(rows()[0].elsewhere, "")
        for t in [m.bank, m.lamp, m.umbrella] { m.lib.setTogetherPacked(m.office, m.city, thingId: t, true, today: today) }
        XCTAssertEqual(Library.edcStatus(rows()).words, "2 to charge")
        for b in [m.bank, m.lamp] { m.lib.setEDCCharged(ids: m.lib.edcPouchesOf(b, m.office, m.city), thingId: b, true, today: today) }
        XCTAssertTrue(Library.edcStatus(rows()).ready)
        let shared = m.lib.edcShared(m.office, m.city, today: today)
        XCTAssertEqual(shared.map(\.inside.short), ["Office", "City"]); XCTAssertEqual(shared.map { $0.things.map(\.name) }, [["Power bank"], ["Keys"]])
        m.lib.setTogetherGo(m.office, m.city, today: today)
        XCTAssertEqual([m.office, m.city].map { m.lib.edcPouch(id: $0)!.lastGo }, [nowISO(), nowISO()])
        m.lib.setTogetherPacked(m.office, m.city, thingId: m.keys, false, today: today)
        XCTAssertFalse(rows()[0].packed)
    }

    func testComingHomeNamesWhatIsNotBackUntilItIs() {
        var m = made()
        func home() -> EDCComingHome { m.lib.edcComingHome(id: m.city, today: today) }
        m.lib.setEDCPacked(id: m.city, thingId: m.keys, true, today: today)
        m.lib.setEDCAside(id: m.city, thingId: m.umbrella, true, today: today)
        at("2026-12-28T17:00:00.000Z")                       // home after eight hours: the packed ticks are gone
        XCTAssertEqual(home().rows.map(\.item.name), ["Keys", "Power bank"]); XCTAssertEqual(home().left.map(\.name), ["Umbrella"])
        XCTAssertTrue(home().missing.isEmpty)
        m.lib.setEDCBack(id: m.city, thingId: m.keys, true, today: today)
        XCTAssertEqual(home().missing.map(\.name), ["Power bank"])
        XCTAssertEqual(m.lib.edcStatus(id: m.city, today: today).packed, 0, "a tick for coming home packed it")
        // Next day the ticks are gone, the missing one is still named; ticking it back alone starts no new check.
        at("2026-12-29T17:00:00.000Z")
        XCTAssertFalse(home().running); XCTAssertEqual(home().missing.map(\.name), ["Power bank"])
        let still = m.lib
        m.lib.setEDCBack(id: m.city, thingId: m.bank, true, today: today)
        XCTAssertTrue(home().missing.isEmpty); XCTAssertFalse(home().running)
        m.lib = still
        m.lib.setEDCBack(id: m.city, thingId: m.bank, true, anew: true, today: today)
        XCTAssertEqual(home().rows.map(\.back), [false, true]); XCTAssertEqual(home().missing.map(\.name), ["Keys"])
        // Packed again, in the other pouch even: it is back.
        m.lib = still
        m.lib.setEDCPacked(id: m.office, thingId: m.bank, true, today: today)
        XCTAssertTrue(home().missing.isEmpty)
    }

    /// Ticked in the evening, cleared overnight, ticked again in the morning: one charge. Only the tick that wrote a
    /// day takes it back.
    func testTheSameChargeTickedAgainInTheMorningIsOneDay() {
        var m = made()
        let next = "2026-12-29"
        func tick(_ on: Bool, _ day: String) { m.lib.setEDCChargedEverywhere(thingId: m.bank, on, today: day) }
        at("2026-12-28T22:00:00.000Z"); tick(true, today)
        at("2026-12-29T07:00:00.000Z"); tick(true, next)
        XCTAssertEqual(Library.chargeDays(item(m, m.bank)), [today])
        tick(false, next); XCTAssertEqual(Library.chargeDays(item(m, m.bank)), [today], "the morning's tick wrote no day")
        at("2026-12-29T14:01:00.000Z"); tick(true, next)
        XCTAssertEqual(Library.chargeDays(item(m, m.bank)), [today, next], "sixteen hours later it is another charge")
        at("2026-12-30T00:10:00.000Z"); tick(false, "2026-12-30")
        XCTAssertEqual(Library.chargeDays(item(m, m.bank)), [today, next], "run out: nothing to take back")
        at("2026-12-30T23:50:00.000Z"); tick(true, "2026-12-30")
        at("2026-12-31T00:10:00.000Z"); tick(false, "2026-12-31")
        XCTAssertEqual(Library.chargeDays(item(m, m.bank)), [today, next], "its own tick, set before midnight")
    }

    /// A trip's To charge writes the day too, once with the pouches', and takes it back; and what that evening's
    /// trip message names is left out of the pouches' reminder.
    func testATripsToChargeKeepsTheDay() throws {
        var m = made()
        let trip = m.lib.createTrip(newEvent(name: "Weekend", startDate: "2026-12-29", endDate: "2026-12-30")).id
        XCTAssertNotNil(m.lib.addOwnThing(tripId: trip, itemId: m.bank))
        let row = try XCTUnwrap(m.lib.toCharge(tripId: trip).first)
        func evening(_ trips: Bool) -> String { m.lib.edcChargeNotice(day: today, at: PackingEnv.now(), after: 7, trips: trips) }
        XCTAssertEqual([evening(true), evening(false)], ["Lamp (EDC Office)", "Power bank (EDC Office), Lamp (EDC Office)"])
        func mark(_ on: Bool) { m.lib.setCharged(on, tripId: trip, lineId: row.lineId, today: today) }
        mark(true); XCTAssertEqual(Library.chargeDays(item(m, m.bank)), [today])
        m.lib.setEDCCharged(id: m.office, thingId: m.bank, true, today: today)
        m.lib.setEDCCharged(id: m.office, thingId: m.bank, false, today: today)
        XCTAssertEqual(Library.chargeDays(item(m, m.bank)), [today], "still charged on the trip")
        mark(false); XCTAssertEqual(Library.chargeDays(item(m, m.bank)), [])
    }

    /// A tick lasts 6 hours; after that its charge was real, and taking a trip's tick off keeps the day.
    func testALaterUntickKeepsTheDayAndAnOldTripTickKeepsNoMistake() throws {
        var m = made()
        let trip = m.lib.createTrip(newEvent(name: "Weekend", startDate: "2026-12-29", endDate: "2027-01-08")).id
        XCTAssertNotNil(m.lib.addOwnThing(tripId: trip, itemId: m.bank))
        let line = try XCTUnwrap(m.lib.toCharge(tripId: trip).first).lineId
        func days() -> [String] { Library.chargeDays(item(m, m.bank)) }
        at("2026-12-28T20:00:00.000Z"); m.lib.setCharged(true, tripId: trip, lineId: line, today: today)
        let evening = m.lib
        at("2026-12-29T19:00:00.000Z"); m.lib.setCharged(false, tripId: trip, lineId: line, today: "2026-12-29")
        XCTAssertEqual(days(), [today], "charged for real the evening before")
        // The trip's tick still stands days later: a wrong tick in a pouch is taken back all the same.
        m.lib = evening
        at("2027-01-02T12:00:00.000Z"); m.lib.setEDCCharged(id: m.office, thingId: m.bank, true, today: "2027-01-02")
        XCTAssertEqual(days(), [today, "2027-01-02"])
        m.lib.setEDCCharged(id: m.office, thingId: m.bank, false, today: "2027-01-02"); XCTAssertEqual(days(), [today])
        // Its day was undone but the tick's note stayed: the next tick writes the day again.
        m.lib = evening
        _ = m.lib.updateThing(id: m.bank) { $0.extra["edcChargeDays"] = nil }; XCTAssertEqual(days(), [])
        at("2026-12-28T21:00:00.000Z"); m.lib.setEDCCharged(id: m.office, thingId: m.bank, true, today: today)
        XCTAssertEqual(days(), [today])
    }

    /// Left behind this morning: neither a later charge tick nor Start a new check makes it "not back".
    func testLeftBehindIsNotMissedAfterALaterTap() {
        var m = made()
        func left() -> [String] { m.lib.edcComingHome(id: m.city, today: today).left.map(\.name) }
        m.lib.setEDCAside(id: m.city, thingId: m.umbrella, true, today: today)
        at("2026-12-28T17:00:00.000Z")
        m.lib.setEDCChargedEverywhere(thingId: m.bank, true, today: today); XCTAssertEqual(left(), ["Umbrella"])
        m.lib.startEDCCheck(id: m.city); XCTAssertEqual(left(), ["Umbrella"])
        m.lib.setEDCBack(id: m.city, thingId: m.keys, true, today: today)
        XCTAssertEqual(m.lib.edcComingHome(id: m.city, today: today).missing.map(\.name), ["Power bank"])
        m.lib.setEDCPacked(id: m.city, thingId: m.keys, true, today: today); XCTAssertEqual(left(), [], "a new round")
    }

    func testComingHomeTakenBackStartedAgainAndPackedAgain() {
        var m = made()
        func home() -> EDCComingHome { m.lib.edcComingHome(id: m.city, today: today) }
        func back(_ t: String, _ on: Bool, anew: Bool = false) { m.lib.setEDCBack(id: m.city, thingId: t, on, anew: anew, today: today) }
        back(m.keys, true); back(m.keys, false)
        XCTAssertFalse(home().running); XCTAssertTrue(home().missing.isEmpty, "one tick taken back is no check")
        for t in [m.keys, m.bank] { back(t, true) }
        XCTAssertEqual(home().missing.map(\.name), ["Umbrella"])
        m.lib.endEDCBack(id: m.city)
        XCTAssertFalse(home().running); XCTAssertFalse(home().rows.contains(where: \.back)); XCTAssertEqual(home().missing.map(\.name), ["Umbrella"])
        back(m.umbrella, true, anew: true); back(m.umbrella, false)
        XCTAssertEqual(home().missing.map(\.name), ["Umbrella"], "missing before, missing again")
        for t in [m.umbrella, m.keys, m.bank] { back(t, true, anew: true) }
        XCTAssertTrue(home().missing.isEmpty)
        m.lib.setEDCPacked(id: m.city, thingId: m.keys, true, today: today)
        XCTAssertFalse(home().running, "packed again: the old check is over"); XCTAssertFalse(home().rows.contains(where: \.back))
        XCTAssertFalse(Library(records: m.lib.records()).edcComingHome(id: m.city, today: today).running)
    }

    /// The other device's save took this one's cable and charge day away: it is said.
    func testALostChargeDayIsTold() {
        var m = made(), saves = RecentSaves()
        let before = m.lib
        m.lib.setEDCChargedEverywhere(thingId: m.bank, true, today: today)
        _ = m.lib.updateThing(id: m.bank) { Library.setCable(&$0, "USB-C") }
        saves.note(before: before, after: m.lib)
        var theirs = m.lib
        _ = theirs.updateThing(id: m.bank) { it in it = before.items.first { $0.id == m.bank }!; it.storage = "Shelf" }
        XCTAssertEqual(saves.arrived(theirs), [.battery(m.bank)])
        XCTAssertEqual(m.lib.words(for: .battery(m.bank)), "The battery of the Power bank")
    }

    /// Undo of the first tick of a new coming home check: no old tick of an earlier one comes back as fresh.
    func testUndoBringsNoOldBackTicks() throws {
        var m = made()
        m.lib.setEDCBack(id: m.city, thingId: m.keys, true, today: today)
        at("2026-12-29T17:00:00.000Z")
        let old = m.lib
        m.lib.setEDCBack(id: m.city, thingId: m.umbrella, true, today: today)          // found: no new check
        m.lib.setEDCBack(id: m.city, thingId: m.keys, true, today: today)
        let step = try XCTUnwrap(UndoStep.make(id: 1, name: "Back", from: old.records(), to: m.lib.records(), in: m.lib))
        at("2026-12-29T17:01:00.000Z")
        m.lib.setEDCBack(id: m.city, thingId: m.bank, true, today: today)              // the other device
        let back = m.lib.reverting(step, inverseId: 2).library.edcComingHome(id: m.city, today: today)
        XCTAssertEqual(back.rows.filter(\.back).map(\.item.name), ["Power bank"])
    }

    /// What a page of 0.138 does not know is kept by a change it makes; the new keys survive a save and a read.
    func testNewKeysSurviveTheStore() {
        var m = made()
        _ = m.lib.updateThing(id: m.bank) { Library.setCable(&$0, " USB-C "); Library.setLasts(&$0, "3 days") }
        m.lib.setEDCBack(id: m.city, thingId: m.keys, true, today: today)
        m.lib.setEDCChargedEverywhere(thingId: m.bank, true, today: today)
        let read = Library(records: m.lib.records())
        let bank = read.items.first { $0.id == m.bank }!
        XCTAssertEqual([Library.edcCable(bank), Library.edcLasts(bank), Library.lastCharged(bank)], ["USB-C", "3 days", today])
        XCTAssertEqual(read.edcComingHome(id: m.city, today: today).missing.count, 2)
        var it = bank; Library.setCable(&it, ""); XCTAssertNil(it.extra[EDC_CABLE_KEY])
    }

    /// Read as PARAGON's own `CaptureItem` reads it: id, text, target, asTask, createdAt, and no files.
    func testATaskLineForParagon() throws {
        struct Line: Decodable { enum Target: Codable, Equatable { case inbox, today, note(path: String) }
            let id: UUID, text: String, target: Target, asTask: Bool, createdAt: Date, files: [String]? }
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        XCTAssertThrowsError(try ParagonTask.add(root: root, words: "x", now: Date()), "no folder, yet no word of it")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        for w in [ParagonTask.words(thing: "Power bank", pouch: "EDC Office"), "Two\nlines"] { try ParagonTask.add(root: root, words: w, now: Date(timeIntervalSince1970: 1_800_000_000)) }
        let d = JSONDecoder(); d.dateDecodingStrategy = .iso8601
        let lines = try Data(contentsOf: root.appendingPathComponent("capture-outbox.jsonl")).split(separator: 0x0A).map { try d.decode(Line.self, from: $0) }
        XCTAssertEqual(lines.map(\.text), ["Power bank (EDC Office)", "Two lines"])
        XCTAssertTrue(lines.allSatisfy { $0.asTask && $0.target == .inbox && $0.files == nil })
    }
}
