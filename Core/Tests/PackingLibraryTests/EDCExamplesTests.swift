import XCTest
import PackingCore
@testable import PackingLibrary

final class EDCExamplesTests: XCTestCase {
    /// Four filled pouches; his own thing is used and keeps what it has; what he makes his stays his,
    /// and only Remove takes an example away.
    func testTheFourPouchesAreFilledAndHisThingsStayHis() throws {
        var lib = Library()
        let today = "2026-12-27", passport = try XCTUnwrap(lib.addThing(name: "passport")).id
        _ = lib.updateThing(id: passport) { $0.maintenance = Maintenance(notes: "Mine", intervalDays: 365, lastDone: today) }
        var asked = Set<String>()
        lib.setUpEDCsWithExamples(today: today) { asked.insert($0); return Data($0.utf8) }
        let p = lib.edcPouches()
        XCTAssertEqual(p.map(\.contents.count), [8, 8, 8, 10])
        XCTAssertTrue(p.allSatisfy { $0.photos.count == 3 })
        let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("../../../App/Resources/EDCExamples")
        for f in asked { XCTAssertTrue(FileManager.default.fileExists(atPath: folder.appendingPathComponent(f + ".jpg").path), f) }

        let mine = try XCTUnwrap(lib.items.first { $0.id == passport })
        XCTAssertEqual(mine.name, "passport"); XCTAssertEqual(mine.maintenance?.notes, "Mine")
        XCTAssertEqual(mine.photos.count, 1); XCTAssertFalse(Library.isEDCExample(mine))
        XCTAssertEqual(lib.items.filter { normName($0.name) == "passport" }.count, 1)
        let things = lib.items.filter { $0.extra[EDC_KEY] == nil }
        XCTAssertEqual(things.count, 33)
        XCTAssertEqual(Set(things.map(Library.labelCode)).count, 33)
        XCTAssertEqual(things.filter(Library.isEDCExample).count, 32)
        XCTAssertEqual(p.map { lib.edcStatus(id: $0.id, today: today).careDue }, [0, 0, 0, 0])

        // A second time nothing comes twice.
        let was = lib
        lib.setUpEDCsWithExamples(today: today) { Data($0.utf8) }
        XCTAssertEqual(lib.items, was.items)

        // His: renamed, "I have it", bought, his own photo (the drawing goes), merged with his own.
        func item(_ i: String) -> Item? { lib.items.first { $0.id == i } }
        func id(_ n: String) -> String { lib.items.first { $0.name == n }?.id ?? "" }
        let pen = id("Pen"), keys = id("Keys"), comb = id("Comb"), light = id("Flashlight"), whistle = id("Whistle"), bank = id("Power bank")
        XCTAssertTrue(lib.renameThing(id: pen, to: "My pen"))
        lib.ownEDCExample(thingId: keys)
        let line = try XCTUnwrap(lib.addToBuyList(thing: try XCTUnwrap(item(comb))))
        XCTAssertTrue(lib.setActionDone(true, id: line.id))
        let photo = try XCTUnwrap(lib.addThingPhoto(id: light, jpeg: Data("mine".utf8)))
        XCTAssertEqual(item(light)?.photos, [photo.id])
        let own = try XCTUnwrap(lib.addThing(name: "Whistle of mine")).id
        XCTAssertTrue(lib.mergeThing(keep: own, from: whistle))
        // Merged INTO an example: both his photos stay, the drawing goes.
        let two = try XCTUnwrap(lib.addThing(name: "Compass of mine")).id, compass = id("Compass")
        let shots = try ["a", "b"].map { try XCTUnwrap(lib.addThingPhoto(id: two, jpeg: Data($0.utf8))).id }
        let drawing = try XCTUnwrap(item(compass)?.photos.first)
        XCTAssertTrue(lib.mergeThing(keep: compass, from: two))
        XCTAssertEqual(item(compass)?.photos, shots)
        XCTAssertTrue(shots.allSatisfy { s in lib.photos.contains { $0.id == s } })
        XCTAssertFalse(lib.photos.contains { $0.id == drawing })
        for i in [pen, keys, comb, light, own, compass] {
            XCTAssertFalse(Library.isEDCExample(try XCTUnwrap(item(i))))
            XCTAssertFalse(lib.removeEDCExample(thingId: i, today: today))
        }
        // Two examples: one drawing stays, and it still makes room for his photo.
        let pad = id("Sticky notes")
        XCTAssertTrue(lib.mergeThing(keep: pad, from: id("Travel adapter")))
        XCTAssertEqual(item(pad)?.photos.count, 1)
        let his = try XCTUnwrap(lib.addThingPhoto(id: pad, jpeg: Data("his".utf8)))
        XCTAssertEqual(item(pad)?.photos, [his.id])
        // Taken out of a pouch it stays; Remove takes an example out of both its pouches.
        XCTAssertTrue(lib.removeEDCExample(thingId: bank, today: today))
        XCTAssertNil(item(bank)); XCTAssertFalse(lib.edcPouches().contains { $0.contents.contains(bank) })
        let q = try XCTUnwrap(lib.edcPouches().first), opened = q.contents.map { t in (id: t, name: item(t)?.name ?? "") }
        let count = lib.items.count
        XCTAssertEqual(lib.saveEDC(id: q.id, name: q.name, icon: q.icon, colour: q.colour, rows: [], opened: opened, today: today), "")
        XCTAssertEqual(lib.items.count, count)
    }
}
