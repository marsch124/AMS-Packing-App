import XCTest

/// The search of every long list (0.149). SearchPick.swift and PickRows.swift in this folder are links to the app's own
/// two files: one copy, read here as it ships. Invented names only.
final class SearchPickTests: XCTestCase {
    private let names = ["Zürich note", "Alpha", "Beta", "Alpine tent", "Crème", "Øre", "New Alpha"] + (1...60).map { "Thing \($0)" }

    func testSearchPickFindsAndOrders() {
        let sample = [PickItem(id: -1, name: "None", pinned: true)] + names.enumerated().map { i, n in
            PickItem(id: i, name: n, detail: i == 2 ? "garden" : "", section: i < 7 ? "First" : "Many", symbol: "tag")
        }
        let n = { (t: String) in PickSearch.hits(t, in: sample).map(\.name) }
        XCTAssertEqual(n("alp"), ["Alpha", "Alpine tent", "New Alpha"])
        XCTAssertEqual(n("creme"), ["Crème"]); XCTAssertEqual(n("ore"), ["Øre"]); XCTAssertEqual(n("GARDEN"), ["Beta"])
        XCTAssertEqual(n("tent alp"), ["Alpine tent"]); XCTAssertEqual(n("  ").first, "None"); XCTAssertEqual(n("qqq"), [])
        XCTAssertNil(PickSearch.newName("alpha ", in: sample)); XCTAssertEqual(PickSearch.newName(" Gamma ", in: sample), "Gamma")
    }

    /// His lists as rows: the "none" row on top with the id "", a doubled id once, the area as the heading.
    func testHisListsBecomeRows() {
        let bags = PickRows.items([("Duffel", "Duffel"), ("Backpack", "Backpack"), ("Duffel", "Duffel")], none: "No bag")
        XCTAssertEqual(bags.map(\.id), ["", "Duffel", "Backpack"])
        XCTAssertEqual(bags.map(\.pinned), [true, false, false])
        let templates = PickRows.items([("a", "Hiking"), ("", "No template")], section: "Goal")
        XCTAssertEqual(templates.map(\.section), ["Goal", ""])
        XCTAssertEqual(PickSearch.hits("", in: templates).map(\.name), ["No template", "Hiking"])
    }

    /// A drop-down's rows keep their places: nothing typed = his own order, typed = the places of what is found.
    func testADropDownsRowsAreFoundByPlace() {
        XCTAssertFalse(PickRows.long(10)); XCTAssertTrue(PickRows.long(11))
        XCTAssertEqual(PickRows.order(" ", ["Not said", "Shed", "Garage"]), [0, 1, 2])
        XCTAssertEqual(PickRows.order("sh", ["Not said", "Garage", "Tool shed", "Shed"]), [3, 2])
        XCTAssertEqual(PickRows.order("boat", ["Not said", "Garage"]), [])
        XCTAssertNil(PickRows.newName("garage", ["Not said", "Garage"]))
        XCTAssertEqual(PickRows.newName(" Boat house", ["Garage"]), "Boat house")
    }

    /// The lit row is kept by its key: rows that come, go or change places never put another under Return.
    func testTheLitRowIsKeptByValue() {
        let lit = PickLit(place: 1, in: ["hall", "shed", "loft"])
        XCTAssertEqual(lit, .row("shed"))
        XCTAssertEqual(lit?.place(in: ["attic", "hall", "loft", "shed"]), 3)
        XCTAssertNil(lit?.place(in: ["hall", "loft"]), "the row is gone, yet another is lit in its place")
        XCTAssertEqual(PickLit(place: 3, in: ["hall", "shed", "loft"]), .offer)
        XCTAssertEqual(PickLit.offer.place(in: ["hall"]), 1)
        XCTAssertNil(PickLit(place: -1, in: ["hall"])); XCTAssertNil(PickLit(place: 5, in: ["hall"]))
    }

    /// A search on a page stays while it has text, also when what it narrows has become a short list.
    func testASearchWithTextInItStays() {
        XCTAssertTrue(PickRows.field(11, "")); XCTAssertFalse(PickRows.field(10, ""))
        XCTAssertTrue(PickRows.field(10, "du")); XCTAssertTrue(PickRows.field(0, " "))
    }

    /// What Return takes: the first found — but where new names are allowed the very name only, else the new one.
    func testReturnNeverTakesAPartOfAName() {
        let names = ["Not said", "Bathroom", "Hall closet", "Hall"]
        XCTAssertNil(PickRows.marked(" ", names, takesNew: true))
        XCTAssertEqual(PickRows.marked("bath", names, takesNew: false), 1)
        XCTAssertEqual(PickRows.marked("bath", names, takesNew: true), 4, "a part of a name took the row")
        XCTAssertEqual(PickRows.marked("hall ", names, takesNew: true), 3)
        XCTAssertNil(PickRows.marked("qqq", names, takesNew: false))
    }
}
