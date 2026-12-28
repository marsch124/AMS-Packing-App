import XCTest
import CoreGraphics
import PackingCore
@testable import PackingLibrary

/// A pouch on a trip, the printed sheets, the emergency page (0.140). Invented data only: this repository is public.
final class EDCCardsTests: XCTestCase {
    let today = "2026-12-28"
    override func setUp() { PackingEnv.freeze(at: "2026-12-28T09:00:00.000Z") }
    override func tearDown() { PackingEnv.reset() }

    private func made() -> (Library, city: String, passport: String, trip: String) {
        var lib = Library()
        lib.setUpEDCs()
        let city = lib.edcPouches()[1].id
        let passport = lib.addThing(name: "Passport")!.id, pen = lib.addThing(name: "Pen")!.id
        for t in [passport, pen] { lib.addToEDC(id: city, thingId: t, today: today) }
        var trip = newEvent(name: "Weekend in the hills")
        trip.startDate = "2027-01-08"; trip.endDate = "2027-01-10"
        lib.trips.append(trip)
        return (lib, city, passport, trip.id)
    }

    func testAPouchIsOneLineOnATripOnceAndNeverAKit() {
        var (lib, city, passport, trip) = made()
        XCTAssertEqual(lib.edcTrips(today: today).map(\.id), [trip])
        XCTAssertTrue(lib.addEDCToTrip(id: city, tripId: trip))
        XCTAssertFalse(lib.addEDCToTrip(id: city, tripId: trip), "twice on one trip")
        XCTAssertNil(lib.addOwnThing(tripId: trip, itemId: city), "twice, by + Add")
        XCTAssertEqual(lib.trips[0].entries.map(\.name), ["EDC City"], "one line, not its things")
        XCTAssertNil(lib.items.first { $0.id == city }!.extra[KIT_CONTENTS_KEY])
        lib.setEDCPacked(id: city, thingId: passport, true, today: today)
        let line = lib.trips[0].entries[0].id
        XCTAssertEqual(lib.edcLines(tripId: trip, today: today)[line]?.status?.words, "1 of 2 packed")
        XCTAssertEqual(lib.edcLines(tripId: trip, today: today)[line]?.also, [])
        XCTAssertFalse(lib.trips[0].entries[0].checked, "the trip's tick is his")
        // Its own line too: said, nothing taken away. A rebuild keeps both.
        lib.addOwnThing(tripId: trip, itemId: passport)
        XCTAssertEqual(lib.edcLines(tripId: trip, today: today)[line]?.also, ["Passport"])
        XCTAssertEqual(lib.regenerated(lib.trips[0]).map(\.name), ["EDC City", "Passport"])
        // Put on the same trip on the other device: the same record, so one line.
        var (other, _, _, _) = (lib, city, passport, trip)
        other.trips[0].entries = []
        other.addEDCToTrip(id: city, tripId: trip)
        XCTAssertEqual(other.trips[0].entries[0].id, line)
    }

    func testTheSheetsHoldTheirPiecesInsideThePage() {
        let card = EDCSheet(mm: EDCSheet.card)
        XCTAssertEqual([card.columns, card.rows], [2, 5])
        for sheet in [card] + EDCLabelSize.allCases.map({ EDCSheet(mm: $0.size) }) {
            let frames = (0..<sheet.each).map(sheet.frame), page = CGRect(origin: .zero, size: EDCSheet.page).insetBy(dx: 28, dy: 28)
            XCTAssertTrue(frames.allSatisfy(page.contains))
            for (n, f) in frames.enumerated() { XCTAssertFalse(frames.dropFirst(n + 1).contains { $0.insetBy(dx: 0.1, dy: 0.1).intersects(f) }) }
            XCTAssertEqual(sheet.pages(Array(0...sheet.each)).map(\.count), [sheet.each, 1])
        }
        XCTAssertEqual(EDCCardLanguage.picked("spanish,english"), [.english, .spanish])
    }

    func testTheEmergencyPageKeepsWhatBothDevicesChanged() throws {
        var (lib, city, _, _) = made()
        func save(_ l: inout Library, _ opened: EmergencyInfo, _ change: (inout EmergencyInfo) -> Void) -> String {
            var t = opened; change(&t); return l.saveEmergency(t, opened: opened)
        }
        XCTAssertEqual(save(&lib, lib.emergency()) { $0.contacts = [EmergencyContact(id: "a", name: "Kim Example")] }, "Type a phone number for Kim Example first.")
        XCTAssertTrue(lib.emergency().isEmpty, "a refused Save wrote something")
        XCTAssertEqual(save(&lib, lib.emergency()) {
            $0.contacts = [EmergencyContact(id: "a", name: "Kim Example", phone: "+46 70-000 00 00"), EmergencyContact(id: "b", name: "Robin Example", phone: "070 000 00 01"), EmergencyContact()]
            $0.medical = "Allergic to nuts"; $0.aid = city
        }, "")
        XCTAssertEqual(lib.emergency().contacts.map(\.dial), ["+46700000000", "0700000001"])
        XCTAssertEqual(lib.emergencyAid(today: today)?.things, ["Passport", "Pen"])
        XCTAssertEqual(lib.emergencyAid(today: today)?.title, "First aid kit: EDC City")
        // The page is open here while the other device's changes arrive.
        let opened = lib.emergency()
        lib.meta["emergency.contact.a"] = .object(["name": "Kim Example", "phone": "+46 70 000 00 09", "order": 0, "later": "kept"])
        lib.meta["emergency.contact.c"] = .object(["name": "Sam Example", "phone": "112233", "order": 2])
        lib.meta["emergency.medical"] = "Allergic to nuts\nBlood thinner"
        XCTAssertEqual(save(&lib, opened) { $0.contacts[0].name = "Kim"; $0.contacts.swapAt(0, 1); $0.medical = "Allergic to nuts\nAsthma" }, "")
        XCTAssertEqual(lib.emergency().contacts.map(\.name), ["Robin Example", "Kim", "Sam Example"])
        XCTAssertEqual(lib.emergency().contacts[1].phone, "+46 70 000 00 09", "the other device's number was put back")
        XCTAssertEqual(lib.meta["emergency.contact.a"]?["later"], "kept")
        XCTAssertEqual(lib.emergency().medical, "Allergic to nuts\nBlood thinner\nAsthma")
        // Stored, and in a backup.
        XCTAssertEqual(Library(records: lib.records()).emergency(), lib.emergency())
        XCTAssertEqual(try Importer.read(lib.backupData()).library.emergency(), lib.emergency())
    }

    // MARK: The second reviewer's points (0.140)

    func testTwinsOfTheEmergencyWordsAndOfAPouchLineAreMerged() {
        func twin(_ t: Table, _ key: String, _ json: JSONValue, _ at: Double, parent: String = "") -> StoredRecord {
            StoredRecord(table: t, key: key, parent: parent, json: json, updatedAt: Date(timeIntervalSince1970: at))
        }
        let words = [twin(.meta, "emergency.medical", "Allergic to nuts\nAsthma", 1), twin(.meta, "emergency.medical", "Asthma\nBlood thinner", 2)]
        for order in [words, words.reversed()] {
            XCTAssertEqual(settleDuplicates(order).kept.map(\.json), ["Asthma\nBlood thinner\nAllergic to nuts"])
        }
        let lines = [twin(.entries, "trip|edc-c", ["id": "edc-c", "checked": true, "tickedAt": "2026-12-28T08:00:00.000Z"], 1, parent: "trip"),
                     twin(.entries, "trip|edc-c", ["id": "edc-c", "note": "mine"], 2, parent: "trip")]
        for order in [lines, lines.reversed()] {
            XCTAssertEqual(settleDuplicates(order).kept.map(\.json), [["id": "edc-c", "note": "mine", "checked": true, "tickedAt": "2026-12-28T08:00:00.000Z"]])
        }
    }

    func testAnEmergencyPageWrittenOverByTheOtherDeviceIsTold() {
        var before = Library(), recent = RecentSaves()
        before.meta["emergency.medical"] = "Asthma"
        var mine = before, theirs = before
        mine.meta["emergency.medical"] = "Asthma\nAllergic to nuts"; theirs.meta["emergency.medical"] = "Asthma\nBlood thinner"
        XCTAssertEqual(Library.blocksChanged(before, mine), [.emergency])
        recent.note(before: before, after: mine)
        XCTAssertEqual(recent.arrived(theirs), [.emergency])
        XCTAssertEqual(theirs.words(for: .emergency), "Your emergency page")
        recent.note(before: before, after: mine)
        theirs.meta["emergency.medical"] = "Asthma\nBlood thinner\nAllergic to nuts"
        XCTAssertEqual(recent.arrived(theirs), [], "told though nothing was lost")
    }

    func testTheNumberThatIsDialled() {
        let cases = ["+46 (0)70 000 00 00": "+46700000000", "(+46) 70 000 00 00": "+46700000000", "+46 ( 0 ) 70-000 00 00": "+46700000000",
                     "0046 (0)70 000 00 00": "0046700000000", "(070) 000 00 00": "0700000000", "(0)70 000 00 00": "0700000000",
                     "070 000 00 00, 070 000 00 01": "0700000000", "070 000 00 00; work": "0700000000", "070 000 00 00 / 070 000 00 01": "0700000000",
                     "070 000 00 00 ext 5": "0700000000", "Tel. +46 70 000 00 00": "+46700000000", "\u{202A}+46 70 000 00 00\u{202C}": "+46700000000",
                     "0600/123 45 67": "06001234567", "112/911": "112", "112 / 070 000 00 00": "112", "070/+46 70 000 00 00": "070", "112": "112", "ask Robin": ""]
        for (typed, dial) in cases { XCTAssertEqual(EmergencyContact(phone: typed).dial, dial, typed) }
        XCTAssertEqual(EmergencyContact(phone: "+46 (0)70 000 00 00").dialWords, "Calls +46700000000")
        XCTAssertEqual(EmergencyContact(phone: "0600/123 45 67").dialWords, "Calls 06001234567", "a / is always answered")
        for plain in ["+46 70-000 00 00", "(+46) 70 000 00 00", ""] { XCTAssertEqual(EmergencyContact(phone: plain).dialWords, "", plain) }
    }

    func testAFirstAidKitThatIsGoneIsSaid() {
        var (lib, city, passport, _) = made()
        XCTAssertNil(lib.emergencyAid(today: today))
        lib.meta["emergency.aid"] = .string(passport)
        _ = lib.updateThing(id: passport) { $0.retired = true }
        XCTAssertEqual(lib.emergencyAid(today: today)?.gone, "Passport is not in use any more.")
        lib.deleteThing(id: passport)
        XCTAssertEqual(lib.emergencyAid(today: today)?.gone, "The one chosen is not in the app any more.")
        lib.meta["emergency.aid"] = .string(city)
        XCTAssertEqual(lib.emergencyAid(today: today)?.gone, "")
    }

    func testWhatIsInAPouchCountsForTheAirportTheDatesAndTheWeight() {
        var (lib, city, passport, trip) = made()
        let bag = lib.addBag(name: "Suitcase")!
        let bank = lib.addThing(name: "Power bank")!.id
        _ = lib.updateThing(id: bank) { Library.setBattery(&$0, true); $0.weight = 200; $0.qty = "2" }
        _ = lib.updateThing(id: passport) { $0.expiry = "2027-01-09"; $0.weight = 50 }
        _ = lib.updateThing(id: city) { $0.weight = 100; $0.container = bag.name }
        lib.addToEDC(id: city, thingId: bank, today: today)
        // In a second pouch on the trip as well: still once.
        let office = lib.edcPouches()[0].id
        lib.addToEDC(id: office, thingId: bank, today: today)
        lib.trips[0].transport = "Plane"
        lib.addEDCToTrip(id: city, tripId: trip); lib.addEDCToTrip(id: office, tripId: trip)
        for n in lib.trips[0].entries.indices { lib.trips[0].entries[n].container = bag.name }
        let kept = lib
        XCTAssertEqual(lib.cabinCheck(tripId: trip).map(\.line.name), ["Power bank, in EDC City"])
        XCTAssertEqual(lib.dateCheck(tripId: trip, todayISO: today).map(\.line.name), ["Passport, in EDC City"])
        func grams() -> Double? { lib.weighedBags(tripId: trip).first { $0.load.container == bag.name }?.load.grams }
        XCTAssertEqual(grams(), 100 + 50 + 400)
        XCTAssertEqual(lib.edcLines(tripId: trip, today: today)["edc-\(city)"]?.weightWords, "Weight counted without: Pen")
        XCTAssertEqual(lib, kept, "reading wrote something")
        // Its own line too: its own line counts, once.
        lib.addOwnThing(tripId: trip, itemId: passport)
        lib.trips[0].entries[2].container = bag.name
        XCTAssertEqual(grams(), 550)
        XCTAssertEqual(lib.dateCheck(tripId: trip, todayISO: today).map(\.line.name), ["Passport"])
        // Been and reviewed: the weight of then, and not a word about now.
        lib.saveReview(tripId: trip, unused: [], missed: [], when: "2027-01-11T09:00:00.000Z")
        _ = lib.updateThing(id: bank) { $0.weight = 900 }
        XCTAssertEqual(grams(), 550)
        let line = lib.edcLines(tripId: trip, today: today)["edc-\(city)"]
        XCTAssertNil(line?.status); XCTAssertEqual(line?.alsoWords, ""); XCTAssertEqual(line?.weightWords, "")
    }

    /// Broken: the pouch does not ask for it, so the trip does not weigh or check it. To buy still knows it.
    func testWhatIsBrokenIsSaidAndNotTakenAlong() {
        var (lib, city, passport, trip) = made()
        let bank = lib.addThing(name: "Power bank")!.id
        _ = lib.updateThing(id: bank) { $0.weight = 200; $0.expiry = "2026-12-01" }
        lib.addToEDC(id: city, thingId: bank, today: today)
        lib.addEDCToTrip(id: city, tripId: trip)
        func inside(_ broken: Bool) -> Set<String> {
            Set(lib.insideEDC(lib.trips[0].entries[0], on: lib.edcOnTrip(lib.trips[0]), index: lib.kitIndex(), broken: broken).compactMap(\.sourceItemId))
        }
        XCTAssertTrue(inside(false).contains(bank)); XCTAssertTrue(lib.dateCheck(tripId: trip, todayISO: today).contains { $0.line.name.hasPrefix("Power bank") })
        _ = lib.updateThing(id: bank) { $0.extra[EDC_BROKEN_KEY] = .object(["words": .string("the switch"), "day": .string(today)]) }
        XCTAssertFalse(inside(false).contains(bank)); XCTAssertTrue(inside(true).contains(bank)); XCTAssertTrue(inside(false).contains(passport))
        XCTAssertFalse(lib.dateCheck(tripId: trip, todayISO: today).contains { $0.line.name.hasPrefix("Power bank") })
        // In a case that is in the pouch too: the case does not bring it back.
        var cased = lib
        let box = cased.addThing(name: "Tech case")!.id
        Library.writeKit(&cased.items[cased.items.firstIndex { $0.id == box }!], contents: [bank], out: [])
        cased.addToEDC(id: city, thingId: box, today: today)
        let there = cased.insideEDC(cased.trips[0].entries[0], on: cased.edcOnTrip(cased.trips[0]), index: cased.kitIndex()).compactMap(\.sourceItemId)
        XCTAssertTrue(there.contains(box)); XCTAssertFalse(there.contains(bank))
        // The first aid kit says it, and the date that is over.
        lib.meta[Library.aidKey] = .string(city)
        XCTAssertEqual(lib.emergencyAid(today: today)?.things.last, "Power bank (broken: the switch, past its best before date, \(Library.shortDay("2026-12-01", today)))")
        // A copy gets no printed label of the original.
        _ = lib.updateThing(id: city) { $0.extra[LABEL_CODE_KEY] = .string("abc") }
        XCTAssertNil(lib.duplicateThing(id: city)?.extra[LABEL_CODE_KEY])
    }

    func testARestoreWithoutAnEmergencyPageKeepsTheOneHere() {
        let (file, _, _, _) = made()
        var here = Library(); here.meta["emergency.medical"] = "Asthma"
        XCTAssertEqual(Importer.restoring(file, over: here).emergency().medical, "Asthma")
        var newer = file; newer.meta["emergency.medical"] = "Allergic to nuts"
        XCTAssertEqual(Importer.restoring(newer, over: here).emergency().medical, "Allergic to nuts")
    }

    func testARenamedPouchRenamesItsOpenLinesAhead() {
        var (lib, city, _, trip) = made()
        lib.addEDCToTrip(id: city, tripId: trip)
        var others = [lib.trips[0], lib.trips[0], lib.trips[0]]
        others[0].id = "ticked"; others[0].entries[0].checked = true
        others[1].id = "edited"; others[1].entries[0].edited = true
        others[2].id = "been"; others[2].startDate = "2026-11-01"; others[2].endDate = "2026-11-02"
        lib.trips += others
        XCTAssertTrue(lib.renameThing(id: city, to: "Town pouch"))
        XCTAssertEqual(lib.trips.map { $0.entries[0].name }, ["Town pouch", "EDC City", "EDC City", "EDC City"])
    }

    func testAMergedPouchKeepsTheOtherLabelsCode() {
        var (lib, city, _, _) = made()
        let office = lib.edcPouches()[0].id
        let gone = lib.giveThingLabelCode(id: office)!, own = lib.giveThingLabelCode(id: city)!
        XCTAssertTrue(lib.mergeThing(keep: city, from: office))
        XCTAssertEqual(lib.thingWithLabel(gone)?.id, city)
        XCTAssertEqual(lib.thingWithLabel(own)?.id, city)
        XCTAssertNil(lib.thingWithLabel("ZZZZ"))
        XCTAssertTrue(Library.labelGoneWords(stillComing: false, device: "Mac").contains("not on this Mac"))
    }

    func testALabelPrintedOnTheOtherDeviceOpensBeforeItsCodeArrives() {
        let (here, city, _, _) = made()
        var mac = here
        let code = mac.giveThingLabelCode(id: city)!
        XCTAssertEqual(here.thingWithLabel(code.lowercased())?.id, city)
        XCTAssertTrue(here.items.allSatisfy { Library.labelCode($0).isEmpty }, "reading gave it a code")
    }

    func testAMergedPouchRenamesTheOthersOpenLine() {
        var (lib, city, _, trip) = made()
        let office = lib.edcPouches()[0].id
        lib.addEDCToTrip(id: office, tripId: trip)
        XCTAssertTrue(lib.mergeThing(keep: city, from: office))
        XCTAssertEqual(lib.trips[0].entries.map(\.name), ["EDC City"])
    }

    func testWhatIsLeftBehindDoesNotCount() {
        var (lib, city, passport, trip) = made()
        let bag = lib.addBag(name: "Suitcase")!
        _ = lib.updateThing(id: passport) { $0.expiry = "2027-01-09"; $0.weight = 50; Library.setBattery(&$0, true) }
        lib.trips[0].transport = "Plane"
        lib.addEDCToTrip(id: city, tripId: trip)
        lib.trips[0].entries[0].container = bag.name
        XCTAssertEqual(lib.weighedBags(tripId: trip).first?.load.grams, 50)
        XCTAssertEqual(lib.toBuyBeforeStart(tripId: trip, today: today).count, 1)
        lib.setEDCAside(id: city, thingId: passport, true, today: today)
        XCTAssertTrue(lib.cabinCheck(tripId: trip).isEmpty)
        XCTAssertTrue(lib.dateCheck(tripId: trip, todayISO: today).isEmpty)
        XCTAssertTrue(lib.toBuyBeforeStart(tripId: trip, today: today).isEmpty)
        XCTAssertEqual(lib.weighedBags(tripId: trip).first?.load.grams ?? 0, 0)
        lib.saveReview(tripId: trip, unused: [], missed: [], when: "2027-01-11T09:00:00.000Z")
        XCTAssertEqual(lib.trips[0].entries[0].extra[EDC_GRAMS_KEY], 0)
    }

    /// iCloud brings the two rows of a pair one after the other: what he removed or unticked there stays so.
    func testTheOldRowOfAPairDoesNotBringBackWhatWasTakenAway() throws {
        func row(_ words: String, _ at: Double) -> StoredRecord {
            StoredRecord(table: .meta, key: "emergency.medical", json: .string(words), updatedAt: Date(timeIntervalSince1970: at))
        }
        let store = StoreTests.TwinStore(named: [("phone", row("Asthma", 1)), ("mac", row("Allergic to nuts", 2))])
        var twins: EDCTwinsKnown = [:]
        var (lib, held) = try StoreSession.load(store, twins: &twins)
        XCTAssertEqual(lib.emergency().medical, "Allergic to nuts\nAsthma", "a real second opinion is kept")
        XCTAssertEqual(store.deleted, [], "neither row goes")
        // Removed on the Mac: its first row is here, the second still as it was. Also after a new start of the app.
        store.rows[1].record = row("Asthma", 3)
        lib = try StoreSession.load(store, twins: &twins).library
        XCTAssertEqual(lib.emergency().medical, "Asthma")
        XCTAssertEqual(store.records.map(\.json), ["Asthma", "Asthma"], "the pair does not say the same")
        // The same after a change made here, with no read between.
        held = lib.records()
        lib.meta["emergency.medical"] = "Asthma\nBlood thinner"
        twins = Library.edcTwinsSaved(twins, try StoreSession.saveReturningChanges(lib, held: held, to: store)!.changes)
        store.rows[0].record = row("Blood thinner", Date().timeIntervalSince1970 + 9)
        XCTAssertEqual(try StoreSession.load(store, twins: &twins).library.emergency().medical, "Blood thinner")
        // A pouch's line, ticked in both rows, unticked in the one that came first.
        func line(_ on: Bool, _ at: Double) -> StoredRecord {
            StoredRecord(table: .entries, key: "trip|edc-c", parent: "trip", json: ["id": "edc-c", "checked": .bool(on)], updatedAt: Date(timeIntervalSince1970: at))
        }
        let before = [line(true, 1), line(true, 1)]
        let known = Library.edcTwinsKnown(before, settled: [before[0]])
        XCTAssertEqual(settleDuplicates([line(true, 1), line(false, 2)], known: known).kept.map(\.json), [line(false, 2).json])
        XCTAssertEqual(settleDuplicates([line(true, 1), line(false, 2)]).kept.first?.json["checked"], true, "with no pair known: merged")
    }

    func testANewOrderDoesNotBringBackARemovedContact() {
        var lib = Library()
        let all = ["a", "b", "c"].enumerated().map { EmergencyContact(id: $1, name: $1.uppercased(), phone: "11\($0)", order: Double($0)) }
        XCTAssertEqual(lib.saveEmergency(EmergencyInfo(contacts: all), opened: EmergencyInfo()), "")
        let opened = lib.emergency()
        lib.meta["emergency.contact.b"] = nil                    // removed on the other device
        var typed = opened; typed.contacts.reverse()
        XCTAssertEqual(lib.saveEmergency(typed, opened: opened), "")
        XCTAssertEqual(lib.emergency().contacts.map(\.id), ["c", "a"])
    }

    func testAThirdRowIsMergedAndAPairTakenAwayIsForgotten() throws {
        func row(_ words: String, _ at: Double) -> StoredRecord {
            StoredRecord(table: .meta, key: "emergency.medical", json: .string(words), updatedAt: Date(timeIntervalSince1970: at))
        }
        let pair = [row("Asthma", 1), row("Asthma", 1)]
        let known = Library.edcTwinsKnown(pair, settled: [pair[0]])
        XCTAssertEqual(settleDuplicates(pair + [row("Allergic to nuts", 2)], known: known).kept.map(\.json), ["Allergic to nuts\nAsthma"])

        // Emptied, then written anew: one row again, and a second one that turns up is a second opinion.
        let store = StoreTests.TwinStore(pair)
        var twins: EDCTwinsKnown = [:]
        store.rows = [("phone", pair[0]), ("mac", pair[1])]
        var (lib, held) = try StoreSession.load(store, twins: &twins)
        XCTAssertEqual(twins.count, 1)
        lib.meta["emergency.medical"] = nil
        let gone = try StoreSession.saveReturningChanges(lib, held: held, to: store)!
        twins = Library.edcTwinsSaved(twins, gone.changes); held = gone.records
        XCTAssertTrue(twins.isEmpty)
        lib.meta["emergency.medical"] = "Asthma"
        twins = Library.edcTwinsSaved(twins, try StoreSession.saveReturningChanges(lib, held: held, to: store)!.changes)
        store.rows.append(("mac-2", row("Allergic to nuts", 2)))
        XCTAssertEqual(try StoreSession.load(store, twins: &twins).library.emergency().medical, "Asthma\nAllergic to nuts")
    }

    func testAThingInAKitInAnotherPouchCountsOnce() {
        var (lib, city, passport, trip) = made()
        let office = lib.edcPouches()[0].id, case1 = lib.addThing(name: "Case")!.id
        _ = lib.updateThing(id: passport) { $0.expiry = "2027-01-09" }
        XCTAssertTrue(lib.addToKit(kitId: case1, thingId: passport))
        lib.addToEDC(id: office, thingId: case1, today: today)
        lib.addEDCToTrip(id: city, tripId: trip); lib.addEDCToTrip(id: office, tripId: trip)
        XCTAssertEqual(lib.dateCheck(tripId: trip, todayISO: today).count, 1)
        // The case left behind: the passport is in the other pouch by itself.
        lib.setEDCAside(id: office, thingId: case1, true, today: today)
        XCTAssertEqual(lib.dateCheck(tripId: trip, todayISO: today).map(\.line.name), ["Passport, in EDC City"])
    }
}
