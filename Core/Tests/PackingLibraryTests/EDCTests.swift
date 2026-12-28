import XCTest
import CoreGraphics
import CoreImage
import ImageIO
import PackingCore
@testable import PackingLibrary

/// EDC pouches and the notebook (0.136). Invented data only — this repository is public.
final class EDCTests: XCTestCase {
    let today = "2026-12-27"
    override func setUp() { PackingEnv.freeze(at: "2026-12-27T09:00:00.000Z") }
    override func tearDown() { PackingEnv.reset() }

    private func made() -> (Library, office: String, city: String, keys: String, bank: String) {
        var lib = Library()
        lib.setUpEDCs()
        let p = lib.edcPouches()
        XCTAssertEqual(p.map(\.short), ["Office", "City", "Hygiene", "Travel & Hiking"])
        let keys = lib.addThing(name: "Keys")!.id, bank = lib.addThing(name: "Power bank")!.id
        _ = lib.updateThing(id: bank) { Library.setBattery(&$0, true) }
        for pouch in p.prefix(2) { for t in [keys, bank] { XCTAssertTrue(lib.addToEDC(id: pouch.id, thingId: t, today: today)) } }
        return (lib, p[0].id, p[1].id, keys, bank)
    }

    func testAllSystemsGoNeedsPackedChargedAndCare() {
        var (lib, office, city, keys, bank) = made()
        XCTAssertEqual(lib.edcStatus(id: office, today: today).words, "0 of 2 packed")
        lib.setEDCPacked(id: office, thingId: keys, true, today: today)
        lib.setEDCPacked(id: office, thingId: bank, true, today: today)
        XCTAssertEqual(lib.edcStatus(id: office, today: today).words, "1 to charge")
        lib.setEDCCharged(id: office, thingId: bank, true, today: today)
        XCTAssertTrue(lib.edcStatus(id: office, today: today).ready)
        XCTAssertFalse(lib.edcPouch(id: office)!.checkedAt.isEmpty)
        // Inventory's care, overdue: not ready until Done today.
        _ = lib.updateThing(id: keys) { $0.extra["invCare"] = .array([.object(["id": "c1", "what": "Oil the clip", "everyDays": 30, "last": "2026-11-01"])]) }
        XCTAssertEqual(lib.edcStatus(id: office, today: today).words, "Care due")
        lib.edcCareDone(thingId: keys, today: today)
        XCTAssertTrue(lib.edcStatus(id: office, today: today).ready)
        // Moved to City: gone from Office, its charge comes along.
        lib.setEDCPacked(id: city, thingId: bank, true, today: today)
        XCTAssertEqual(lib.edcRows(id: office, today: today)[1].elsewhere, "EDC City")
        XCTAssertFalse(lib.edcStatus(id: office, today: today).ready)
        XCTAssertEqual(lib.edcPouch(id: office)!.checkedAt, "")
        XCTAssertEqual(lib.edcRows(id: city, today: today)[1].charged, true)
        lib.startEDCCheck(id: city)
        XCTAssertEqual(lib.edcStatus(id: city, today: today).packed, 0)
        XCTAssertNil(lib.kitHolding(thingId: keys), "a pouch must never be a kit: a kit takes a thing's place on trips")
    }

    /// 0.138: left behind this time, and everything gone six hours after the last tap.
    func testLeftBehindAndSixHours() {
        var (lib, office, city, keys, bank) = made()
        func at(_ iso: String) { PackingEnv.freeze(at: iso) }
        lib.setEDCPacked(id: office, thingId: keys, true, today: today)
        lib.setEDCPacked(id: office, thingId: bank, true, today: today)
        lib.setEDCAside(id: office, thingId: bank, true, today: today)
        var s = lib.edcStatus(id: office, today: today)
        XCTAssertTrue(s.ready); XCTAssertEqual([s.total, s.batteries, s.aside], [1, 0, 1])
        XCTAssertEqual(lib.edcsOf(thingId: bank).now, "", "left behind, yet still in the pouch")
        lib.setEDCAside(id: office, thingId: keys, true, today: today)
        XCTAssertEqual(lib.edcStatus(id: office, today: today).words, "All left behind")
        lib.setEDCPacked(id: office, thingId: keys, true, today: today)
        XCTAssertFalse(lib.edcRows(id: office, today: today)[0].aside)
        lib.setEDCAside(id: office, thingId: bank, false, today: today)
        XCTAssertEqual(lib.edcStatus(id: office, today: today).words, "1 of 2 packed")

        at("2026-12-27T13:00:00.000Z")
        lib.setEDCPacked(id: office, thingId: bank, true, today: today)
        lib.setEDCCharged(id: office, thingId: bank, true, today: today)
        at("2026-12-27T18:59:00.000Z")                       // ten hours after the first tap, six after the last
        XCTAssertTrue(lib.edcStatus(id: office, today: today).ready)
        at("2026-12-27T19:01:00.000Z")
        s = lib.edcStatus(id: office, today: today)
        XCTAssertEqual([s.total, s.packed, s.charged], [2, 0, 0])
        XCTAssertEqual(lib.edcPouch(id: office)?.checkedAt, "")
        // The first tick of the next round brings nothing old back, and no old charge moves along.
        lib.setEDCPacked(id: office, thingId: keys, true, today: today)
        XCTAssertEqual(lib.edcStatus(id: office, today: today).packed, 1)
        lib.setEDCPacked(id: city, thingId: bank, true, today: today)
        XCTAssertEqual(lib.edcRows(id: city, today: today)[1].charged, false)
    }

    /// The second reviewer's cases for 0.138.
    func testOldTicksNeverComeBackAsFresh() throws {
        var (lib, office, _, keys, bank) = made()
        lib.setEDCPacked(id: office, thingId: keys, true, today: today)
        lib.setEDCCharged(id: office, thingId: bank, true, today: today)
        // A later tap of the other device alone is no "also changed there".
        PackingEnv.freeze(at: "2026-12-27T09:05:00.000Z")
        var other = lib
        other.setEDCPacked(id: office, thingId: keys, false, today: today)
        other.setEDCPacked(id: office, thingId: keys, true, today: today)
        XCTAssertFalse(Library.blocksChanged(lib, other).contains(.pouch(office)))
        // Run out; one new tick here, one there, then Undo here: only the other's stays.
        PackingEnv.freeze(at: "2026-12-27T16:00:00.000Z")
        let old = lib
        lib.setEDCPacked(id: office, thingId: keys, true, today: today)
        let step = try XCTUnwrap(UndoStep.make(id: 1, name: "Tick", from: old.records(), to: lib.records(), in: lib))
        PackingEnv.freeze(at: "2026-12-27T16:01:00.000Z")
        lib.setEDCPacked(id: office, thingId: bank, true, today: today)
        let back = lib.reverting(step, inverseId: 2).library
        XCTAssertEqual(back.edcRows(id: office, today: today).map(\.packed), [false, true])
        XCTAssertEqual(back.edcRows(id: office, today: today)[1].charged, false, "a charge that had run out is back")
    }

    /// Undo of a change that is no tap leaves the other device's new round alone; so does one inside a round.
    func testUndoLeavesTheOtherDevicesTicks() throws {
        var (lib, office, _, keys, bank) = made()
        func undone(_ before: Library, _ after: Library, on now: Library) throws -> Library {
            now.reverting(try XCTUnwrap(UndoStep.make(id: 1, name: "x", from: before.records(), to: after.records(), in: after)), inverseId: 2).library
        }
        for t in [keys, bank] { lib.setEDCPacked(id: office, thingId: t, true, today: today) }
        PackingEnv.freeze(at: "2026-12-27T16:00:00.000Z")
        var renamed = lib
        XCTAssertTrue(renamed.renameThing(id: office, to: "Desk"))
        var now = renamed
        for t in [keys, bank] { now.setEDCPacked(id: office, thingId: t, true, today: today) }
        var back = try undone(lib, renamed, on: now)
        XCTAssertEqual(back.edcPouch(id: office)?.name, "EDC Office")
        XCTAssertEqual(back.edcStatus(id: office, today: today).packed, 2)

        // A new colour, and one thing ticked there: only that one is packed after Undo.
        var coloured = lib
        let rows = [(id: keys, name: "Keys"), (id: bank, name: "Power bank")]
        XCTAssertEqual(coloured.saveEDC(id: office, name: "EDC Office", icon: "box", colour: "#2f9e63", rows: rows, opened: rows, today: today), "")
        var one = coloured
        one.setEDCPacked(id: office, thingId: keys, true, today: today)
        back = try undone(lib, coloured, on: one)
        XCTAssertEqual(back.edcPouch(id: office)?.colour, "#c89600")
        XCTAssertEqual(back.edcPouch(id: office)?.packed, [keys])

        // Unticked at 17:00, a tick there at 21:50, undone at 22:10: still one round.
        let full = now
        PackingEnv.freeze(at: "2026-12-27T17:00:00.000Z")
        now.setEDCPacked(id: office, thingId: bank, false, today: today)
        let unticked = now
        PackingEnv.freeze(at: "2026-12-27T21:50:00.000Z")
        now.setEDCCharged(id: office, thingId: bank, true, today: today)
        PackingEnv.freeze(at: "2026-12-27T22:10:00.000Z")
        back = try undone(full, unticked, on: now)
        XCTAssertEqual(back.edcPouch(id: office)?.packed, [keys, bank])
    }

    /// A new round is no "also changed there"; one finished on 0.137 keeps its other ticks when one goes.
    func testANewRoundAndAPouchFinishedOn0137() throws {
        var (lib, office, city, keys, bank) = made()
        for t in [keys, bank] { lib.setEDCPacked(id: office, thingId: t, true, today: today) }
        lib.setEDCCharged(id: office, thingId: bank, true, today: today)
        var old = lib
        _ = old.updateThing(id: office) { it in
            guard case .object(var o)? = it.extra[EDC_KEY] else { return }
            o["tickedAt"] = nil; o["aside"] = nil; it.extra[EDC_KEY] = .object(o)
        }
        old.setEDCPacked(id: city, thingId: bank, true, today: today)
        XCTAssertEqual(old.edcRows(id: office, today: today).map(\.packed), [true, false])

        PackingEnv.freeze(at: "2026-12-27T16:00:00.000Z")
        guard case .object(let o)? = lib.value(of: .pouch(office)) else { return XCTFail("no pouch") }
        XCTAssertEqual(o["packed"], .array([])); XCTAssertEqual(o["charged"], .array([]))
    }

    /// Care done or a thing taken out makes it right, but is no tap: the six hours run on.
    func testOnlyATapStartsTheSixHoursAgain() {
        var (lib, office, _, keys, bank) = made()
        for t in [keys, bank] { lib.setEDCPacked(id: office, thingId: t, true, today: today) }
        PackingEnv.freeze(at: "2026-12-27T14:55:00.000Z")
        XCTAssertEqual(lib.saveEDC(id: office, name: "EDC Office", icon: "box", colour: "", rows: [(keys, "Keys")],
                                   opened: [(keys, "Keys"), (bank, "Power bank")], today: today), "")
        XCTAssertTrue(lib.edcStatus(id: office, today: today).ready)
        PackingEnv.freeze(at: "2026-12-27T15:01:00.000Z")
        XCTAssertEqual(lib.edcStatus(id: office, today: today).packed, 0)
    }

    func testEditKeepsWhatTheOtherDeviceDid() {
        var (lib, office, _, keys, bank) = made()
        let opened = [(id: keys, name: "Keys"), (id: bank, name: "Power bank")]
        let pen = lib.addThing(name: "Pen")!.id
        lib.addToEDC(id: office, thingId: pen, today: today)                 // the other device, meanwhile
        XCTAssertEqual(lib.saveEDC(id: office, name: "Desk", icon: "box", colour: "#2f9e63",
                                   rows: [(bank, "Battery pack"), (keys, "Keys")], opened: opened, today: today), "")
        XCTAssertEqual(lib.edcRows(id: office, today: today).map(\.item.name), ["Battery pack", "Keys", "Pen"])
        XCTAssertEqual(lib.edcPouch(id: office)?.name, "Desk")
        // A name that is taken: said, and nothing changed.
        let before = lib
        XCTAssertFalse(lib.saveEDC(id: office, name: "Bag", icon: "box", colour: "", rows: [(bank, "Pen")], opened: opened, today: today).isEmpty)
        XCTAssertEqual(lib.items, before.items)
        // Removed: the pouch and the things stay.
        lib.removeEDC(id: office)
        XCTAssertEqual(lib.edcPouches().count, 3)
        XCTAssertTrue(lib.items.contains { $0.name == "Desk" } && lib.items.contains { $0.name == "Pen" })
    }

    func testPhotosHaveThreePlaces() {
        var (lib, office, _, _, _) = made()
        XCTAssertTrue(lib.setEDCPhoto(id: office, .open, jpeg: Data([1])))
        XCTAssertTrue(lib.setEDCPhoto(id: office, .open, jpeg: Data([2])))
        XCTAssertTrue(lib.setEDCPhoto(id: office, .empty, jpeg: Data([3])))
        XCTAssertEqual(lib.photos.count, 2, "the old photo went")
        XCTAssertEqual(lib.edcPouch(id: office)?.photos.count, 2)
        var it = lib.items.first { $0.id == office }!
        Library.setHowTo(&it, text: "Hold the button\n\n  Wait for the light ")
        XCTAssertEqual(Library.howTo(it), ["Hold the button", "Wait for the light"])
    }

    /// The second reviewer's cases: gone in Inventory, two of the same pouch merged, a copy, a crossing.
    func testAPouchSurvivesGoneMergeCopyAndCrossing() throws {
        var lib = Library()
        let today = "2026-12-27"
        func add(_ n: String) throws -> String { try XCTUnwrap(lib.addThing(name: n)?.id) }
        let keys = try add("Keys"), pen = try add("Pen"), old = try add("Old lamp")
        let a = try XCTUnwrap(lib.addEDC(name: "EDC City")), b = try XCTUnwrap(lib.addEDC(name: "EDC Citys"))
        for t in [keys, old] { lib.addToEDC(id: a, thingId: t, today: today) }
        lib.setEDCPacked(id: a, thingId: keys, true, today: today)
        _ = lib.updateThing(id: old) { $0.extra["gone"] = .object(["how": .string("sold"), "on": .string(today)]) }
        XCTAssertTrue(lib.edcStatus(id: a, today: today).ready, "a thing sold is still asked for")

        lib.addToEDC(id: b, thingId: pen, today: today)
        for role in EDCPhoto.allCases { XCTAssertTrue(lib.setEDCPhoto(id: b, role, jpeg: Data([1]))) }
        let copy = try XCTUnwrap(lib.duplicateThing(id: a))
        XCTAssertNil(lib.edcPouch(id: copy.id), "a copy is a second pouch")

        let before = lib
        lib.setEDCPacked(id: b, thingId: pen, true, today: today)
        XCTAssertTrue(Library.blocksChanged(before, lib).contains(.pouch(b)))

        XCTAssertTrue(lib.mergeThing(keep: a, from: b))
        let p = try XCTUnwrap(lib.edcPouch(id: a))
        XCTAssertEqual(p.contents, [keys, old, pen])
        XCTAssertEqual(p.photos.count, 3)
        XCTAssertEqual(lib.photos.count, 3)
        XCTAssertTrue(lib.edcRows(id: a, today: today).allSatisfy(\.packed), "where a thing is now did not follow")
    }

    /// What the other apps' own code reads: the same names, kinds and dates.
    func testAPageLandsInTheOtherAppsWaitingLists() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let now = Date(timeIntervalSinceReferenceDate: 820_000_000), jpeg = Data([1, 2, 3]), share = UUID()
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        for _ in 0..<2 { try ScanDoors.toParagon(root: root, jpeg: jpeg, name: "Page 1.jpg", words: "Notebook", now: now) }
        try ScanDoors.toSeedboard(root: root, jpeg: jpeg, share: share, title: "Notebook", now: now)
        try ScanDoors.toSeedboard(root: root, jpeg: jpeg, share: share, title: nil, now: now)
        func rows(_ path: String) throws -> [[String: Any]] {
            try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8).split(separator: "\n").map {
                try XCTUnwrap(JSONSerialization.jsonObject(with: Data($0.utf8)) as? [String: Any]) }
        }
        let p = try rows("capture-outbox.jsonl")
        XCTAssertEqual(p.count, 2)
        XCTAssertNotNil((p[0]["target"] as? [String: Any])?["inbox"])
        let file = try XCTUnwrap((p[0]["files"] as? [String])?.first)
        XCTAssertEqual(try Data(contentsOf: root.appendingPathComponent("capture-files/" + file)), jpeg)
        let s = try rows("Seedboard/arrivals/arrivals.jsonl")
        XCTAssertEqual(s.map { $0["kind"] as? String }, ["text", "picture", "picture"])
        XCTAssertEqual(Set(s.map { $0["share"] as? String }).count, 1)
        XCTAssertEqual(s[0]["when"] as? Double, 820_000_000)
        XCTAssertTrue(FileManager.default.fileExists(atPath: root.appendingPathComponent("Seedboard/arrivals/pictures/\(s[1]["picture"] as! String)").path))
        let inbox = root.appendingPathComponent("Inbox")
        for _ in 0..<2 { try ScanDoors.toHandOver(inbox: inbox, jpeg: jpeg, name: "Page 1.jpg", now: now) }
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: inbox.path).sorted(),
                       ["Page 1 2.jpg", "Page 1 2.jpg.handover-meta", "Page 1.jpg", "Page 1.jpg.handover-meta"])
    }

    /// Print, circle with a pen, scan the whole sheet turned and a little noisy: the right door on the right page.
    func testACircledIconIsReadFromAScan() throws {
        for (fold, turn) in [(NotebookFold.booklet, 0.02), (.booklet, .pi / 2 + 0.03), (.plain, .pi - 0.02)] {
            let scan = try XCTUnwrap(sheet(fold, turn: turn, circles: [(1, .paragon), (5, .mail), (5, .handOver)]))
            if let dir = ProcessInfo.processInfo.environment["EDC_PICTURES"], turn < 1 { save(scan, dir + "/scan.png") }
            let read = Notebook.read(scan)
            XCTAssertEqual(read.map(\.page), Array(1...8), "\(fold) \(turn)")
            guard read.count == 8 else { continue }
            for r in read {
                let want: [NotebookDoor] = r.page == 1 ? [.paragon] : r.page == 5 ? [.handOver, .mail] : []
                XCTAssertEqual(r.circled, want, "page \(r.page), \(fold), turned \(turn)")
            }
            if let dir = ProcessInfo.processInfo.environment["EDC_PICTURES"], turn < 1 { save(read[4].image, dir + "/page5.png") }
        }
    }

    private func sheet(_ fold: NotebookFold, turn: Double, circles: [(Int, NotebookDoor)]) -> CGImage? {
        let k: CGFloat = 3.6, side = Int(1040 * k)                   // about what the iPhone's scanner gives for an A4
        guard let ctx = CGContext(data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
        ctx.setFillColor(gray: 0.93, alpha: 1); ctx.fill(CGRect(x: 0, y: 0, width: side, height: side))
        ctx.translateBy(x: CGFloat(side) / 2, y: CGFloat(side) / 2); ctx.rotate(by: turn); ctx.scaleBy(x: k, y: k)
        ctx.translateBy(x: -Notebook.sheet.width / 2, y: -Notebook.sheet.height / 2)
        Notebook.draw(fold, in: ctx)
        ctx.setStrokeColor(red: 0.1, green: 0.2, blue: 0.6, alpha: 1); ctx.setLineWidth(1.3)
        for (page, door) in circles {
            let at = Notebook.place(page, fold)
            var p = CGPoint(x: Notebook.part.width / 2 + Notebook.doorX[door]!, y: Notebook.footY)
            if at.turned { p = CGPoint(x: Notebook.part.width - p.x, y: Notebook.part.height - p.y) }
            p.x += CGFloat(at.col) * Notebook.part.width; p.y += CGFloat(at.row) * Notebook.part.height
            // A hand's circle: not round, not closed, not centred.
            let c = CGPoint(x: p.x + 1.5, y: Notebook.sheet.height - p.y - 1)
            for n in 0...40 {
                let a = 0.4 + Double(n) / 40 * 5.7, r = 15.5 + 1.8 * sin(a * 2)
                let q = CGPoint(x: c.x + cos(a) * r, y: c.y + sin(a) * r * 0.95)
                if n == 0 { ctx.move(to: q) } else { ctx.addLine(to: q) }
            }
            ctx.strokePath()
        }
        // As a phone sees it: a little soft.
        guard let sharp = ctx.makeImage() else { return nil }
        let soft = CIImage(cgImage: sharp).applyingGaussianBlur(sigma: 1.3)
        return CIContext().createCGImage(soft, from: CGRect(x: 0, y: 0, width: side, height: side))
    }

    private func save(_ i: CGImage, _ path: String) {
        guard let d = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, "public.png" as CFString, 1, nil) else { return }
        CGImageDestinationAddImage(d, i, nil); CGImageDestinationFinalize(d)
    }
}
