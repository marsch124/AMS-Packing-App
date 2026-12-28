import XCTest
import CoreGraphics
import PackingCore
@testable import PackingLibrary

/// A pouch on a trip, the printed sheets, the emergency page (0.142). Invented data only: this repository is public.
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
}
