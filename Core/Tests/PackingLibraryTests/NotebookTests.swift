import XCTest
import CoreGraphics
import CoreImage
import ImageIO
@testable import PackingCore
@testable import PackingLibrary

/// The notebook of 0.139: numbers, sizes, patterns, own icons, the shelf. Invented data only — this repository is public.
final class NotebookTests: XCTestCase {
    let today = "2026-12-28"
    private var star: CGPath { let p = CGMutablePath(); p.addLines(between: [(12, 4), (17, 20), (4, 10), (20, 10), (7, 20)].map { CGPoint(x: $0.0, y: $0.1) }); p.closeSubpath(); return p }

    private func sheet(_ fold: NotebookFold, _ size: NotebookSize, _ pattern: NotebookPattern, id: String = "K7QX", number: Int = 12) -> NotebookSheet {
        NotebookSheet(fold: fold, ref: NotebookRef(id: id, number: number, start: today, size: size, pattern: pattern, icons: ["A1", "ZZ"]),
                      icons: [.init(id: "A1", name: "Recipes", mark: star), .init(id: "ZZ", name: "Garden plans", mark: star)],
                      list: ("City", ["Flashlight", "Power bank", "Multi-tool", "USB-C cable", "Keys", "Pen", "Tissues", "Umbrella"]), week: NotebookWeek(today: today, ahead: 0))
    }

    /// Every size and pattern, printed, circled by a hand, seen by a phone: the notebook, the doors, his own icons.
    func testANewSheetIsReadBackInEverySizeAndPattern() throws {
        for (n, size) in NotebookSize.allCases.enumerated() { for (m, pattern) in NotebookPattern.allCases.enumerated() {
            let fold: NotebookFold = (n + m) % 2 == 0 ? .booklet : .plain
            let s = sheet(fold, size, pattern)
            // The scanner fills the picture with the paper, whatever its size.
            let scan = try XCTUnwrap(photo([s], cutA4: false, k: 3.6 / Notebook.scale(size), turn: [0.02, .pi / 2 - 0.03, .pi + 0.02][m]) { ring in
                ring(1, Notebook.doorX[.paragon]!, Notebook.footY); ring(3, Notebook.ownX[1], Notebook.ownY)
                ring(5, Notebook.doorX[.mail]!, Notebook.footY); ring(5, Notebook.ownX[0], Notebook.ownY); ring(8, Notebook.doorX[.seedboard]!, Notebook.footY)
            })
            save(scan, "scan-\(size.rawValue)-\(pattern.rawValue)")
            let read = Notebook.read(scan)
            XCTAssertEqual(read.map(\.page), Array(1...8), "\(size) \(pattern)")
            for r in read {
                XCTAssertEqual(r.ref, s.ref)
                XCTAssertEqual(r.circled, r.page == 1 ? [.paragon] : r.page == 5 ? [.mail] : r.page == 8 ? [.seedboard] : [], "\(size) \(pattern) page \(r.page)")
                XCTAssertEqual(r.own, r.page == 3 ? ["ZZ"] : r.page == 5 ? ["A1"] : [], "\(size) \(pattern) page \(r.page)")
            }
        } }
    }

    /// A sheet from before 0.139 still reads as it did: no number, no own icons, its circle found.
    func testAnOldSheetStillReads() throws {
        let scan = try XCTUnwrap(photo([NotebookSheet(fold: .booklet)], cutA4: false, k: 3.6, turn: 0.03) { $0(6, Notebook.doorX[.handOver]!, Notebook.footY) })
        let read = Notebook.read(scan)
        XCTAssertEqual(read.map(\.page), Array(1...8))
        XCTAssertTrue(read.allSatisfy { $0.ref == nil && $0.own.isEmpty })
        XCTAssertEqual(read.first { !$0.circled.isEmpty }.map { [$0.circled.map(\.rawValue), ["\($0.page)"]] }, [["handOver"], ["6"]])
    }

    /// Two A5 on one A4, scanned before they are cut apart: 16 pages of two notebooks, none mixed up.
    func testTwoNotebooksOnOneA4AreToldApart() throws {
        let two = [sheet(.booklet, .a5, .dots, id: "AAAA", number: 3), sheet(.booklet, .a5, .dots, id: "BBBB", number: 4)]
        let read = Notebook.read(try XCTUnwrap(photo(two, cutA4: true, k: 5, turn: 0) { _ in }))
        XCTAssertEqual(read.map { "\($0.ref?.id ?? "")\($0.page)" }, ["AAAA", "BBBB"].flatMap { id in (1...8).map { "\(id)\($0)" } })
        // Smaller in the picture, and held a little crooked: the closer look (0.146) finds what the first one passes over.
        XCTAssertEqual(Notebook.read(try XCTUnwrap(photo(two, cutA4: true, k: 4.2, turn: 0.01) { _ in })).count, 16)
        if let dir = ProcessInfo.processInfo.environment["EDC_PICTURES"] {
            let four = ["CCCC", "DDDD", "EEEE", "FFFF"].enumerated().map { sheet(.booklet, .a6, .lines, id: $1, number: 5 + $0) }
            save(try XCTUnwrap(photo(four, cutA4: true, k: 3, turn: 0) { _ in }), "a4-four-a6"); save(try XCTUnwrap(photo(two, cutA4: true, k: 3, turn: 0) { _ in }), "a4-two-a5")
            try Notebook.pdf(four, cutA4: true).write(to: URL(fileURLWithPath: dir + "/four-a6.pdf"))
            print("four A6 on one A4 read:", Notebook.read(try XCTUnwrap(photo(four, cutA4: true, k: 4.6, turn: 0) { _ in })).count, "of 32")
        }
    }

    /// The closer look alone reads a whole sheet, and its circles.
    func testTheCloserLookReadsPagesAndCircles() throws {
        let s = sheet(.booklet, .a5, .lines)
        let read = Notebook.read(try XCTUnwrap(photo([s], cutA4: false, k: 3.6 / Notebook.scale(.a5), turn: 0.02) { ring in
            ring(1, Notebook.doorX[.paragon]!, Notebook.footY); ring(3, Notebook.ownX[1], Notebook.ownY); ring(8, Notebook.doorX[.mail]!, Notebook.footY)
        }), onlyCloser: true)
        XCTAssertEqual(read.map(\.page), Array(1...8))
        for r in read { XCTAssertEqual(r.circled, r.page == 1 ? [.paragon] : r.page == 8 ? [.mail] : [], "page \(r.page)"); XCTAssertEqual(r.own, r.page == 3 ? ["ZZ"] : [], "page \(r.page)") }
    }

    /// The closer look is only for a picture with room for a page that was not found.
    func testWhenToLookCloser() throws {
        let dot = try XCTUnwrap(CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)?.makeImage())
        func found(_ pages: ClosedRange<Int>, room: Double, id: String = "AAAA") -> [Notebook.Read] {
            pages.map { Notebook.Read(page: $0, circled: [], ref: NotebookRef(id: id, number: 1, start: today, size: .a4, pattern: .dots, icons: []), own: [], image: dot, room: room) }
        }
        XCTAssertTrue(Notebook.missing([])); XCTAssertTrue(Notebook.missing(found(2...8, room: 8.4))); XCTAssertFalse(Notebook.missing(found(1...8, room: 14))); XCTAssertTrue(Notebook.missing(found(2...8, room: 7.8))); XCTAssertFalse(Notebook.missing(found(1...8, room: 7.8)))
        XCTAssertFalse(Notebook.missing(found(3...3, room: 1.4))); XCTAssertTrue(Notebook.missing(found(1...8, room: 17)))
        XCTAssertFalse(Notebook.missing(found(1...8, room: 17) + found(1...8, room: 17, id: "BBBB"))); XCTAssertTrue(Notebook.missing(found(1...8, room: 17) + found(1...7, room: 17, id: "BBBB")))
    }

    func testTheCodeFitsTheSmallestSquareAndRefusesOthers() {
        let r = NotebookRef(id: "0Z9A", number: 1300, start: "2031-07-04", size: .a6, pattern: .squares, icons: ["Q7"], week: true, list: true)
        XCTAssertEqual(r.code(page: 8).count, 20)
        XCTAssertNotNil(Notebook.matrix(r.code(page: 8)))
        XCTAssertEqual(NotebookRef.read(r.code(page: 8))?.page, 8)
        XCTAssertEqual(NotebookRef.read(r.code(page: 8))?.ref, r)
        for bad in ["AMSPACKING-P1", "AMSN", "AMSN90K7QX00C0A0----", "AMSN1-K7QX00C0A0----", "https://example.com/ab"] { XCTAssertNil(NotebookRef.read(bad), bad) }
    }

    /// Numbers run on; the other device's notebook with the same number stays another; a backup and a restore keep both.
    func testNumbersRunOnAndSurviveARestore() throws {
        var lib = Library()
        lib.setNotebookIcons([NotebookIcon(id: "A1", name: "  Recipes for the whole year ", icon: "book")])
        XCTAssertEqual(lib.notebookIcons().first?.name.count, NotebookIcon.longest)
        lib.keepPrinted(lib.nextNotebooks(2, today: today, size: .a5, pattern: .lines), device: "Mac")
        var phone = lib                                                    // both print before they have synced
        lib.keepPrinted(lib.nextNotebooks(1, today: today, size: .a4, pattern: .dots), device: "Mac")
        phone.keepPrinted(phone.nextNotebooks(1, today: today, size: .a4, pattern: .dots), device: "iPhone")
        for (k, v) in phone.meta { lib.meta[k] = v }
        XCTAssertEqual(lib.printedNotebooks().map(\.ref.number), [1, 2, 3, 3])
        XCTAssertEqual(Set(lib.printedNotebooks().map(\.id)).count, 4)
        XCTAssertEqual(lib.nextNotebooks(1, today: today, size: .a4, pattern: .dots).first?.number, 4)
        XCTAssertEqual(lib.nextNotebooks(1, seen: 9, today: today, size: .a4, pattern: .dots).first?.number, 10)
        XCTAssertTrue(lib.isEmpty, "a printed notebook must not shut the first-run doors")
        // Taken away: a printed sheet still knows its name.
        lib.setNotebookIcons([])
        XCTAssertEqual(lib.notebookIcon(id: "A1")?.name, "Recipes for th")
        XCTAssertNotEqual(lib.newNotebookIcon().id, "A1")
        let back = try Importer.read(lib.backupData()).library
        XCTAssertEqual(back.printedNotebooks(), lib.printedNotebooks())
        XCTAssertEqual(Library().keepingDeviceNotes(of: lib).printedNotebooks().count, 4, "an older file took the numbers back")
    }

    func testTheWeekStartsOnMonday() {
        let w = NotebookWeek(today: today, ahead: 0)
        XCTAssertEqual(w?.number, 53); XCTAssertEqual(w?.days.first, "Mon 28 Dec"); XCTAssertEqual(w?.range, "28 Dec \u{2013} 3 Jan")
        XCTAssertEqual(NotebookWeek(today: "2027-01-03", ahead: 1)?.days.first, "Mon 4 Jan")
    }

    /// Kept, grouped, found, put in a folder, removed; a picture alone is still shown.
    func testTheShelfKeepsFindsAndRemoves() throws {
        let shelf = NotebookShelf(folder: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
        defer { try? FileManager.default.removeItem(at: shelf.folder) }
        XCTAssertEqual(try shelf.pages(), [])
        let ref = NotebookRef(id: "K7QX", number: 12, start: today, size: .a4, pattern: .dots, icons: ["A1"], week: true), t = Date(timeIntervalSince1970: 1_798_000_000)
        let a = try shelf.add(jpeg: Data([1]), page: 2, ref: ref, folders: ["A1": "Recipes"], at: t)
        let b = try shelf.add(jpeg: Data([2]), page: 1, ref: ref, at: t.addingTimeInterval(5))
        let old = try shelf.add(jpeg: Data([3]), page: 4, ref: nil, at: t.addingTimeInterval(-90))
        try shelf.setWords(a.id, "Räksmörgås\nand lemon"); try shelf.put(b.id, in: "A1", named: "Recipes")
        let all = try shelf.pages()
        XCTAssertEqual(all.map(\.id), [b.id, a.id, old.id]); XCTAssertEqual(all[0].ref, ref)
        XCTAssertEqual(NotebookShelf.byNotebook(all).map { $0.pages.map(\.page) }, [[1, 2], [4]])
        XCTAssertEqual(NotebookShelf.find("LEMON raksmorgas", in: all).map(\.id), [a.id])
        XCTAssertEqual(NotebookShelf.find("recipes", in: all).count, 2)
        XCTAssertEqual(NotebookShelf.find("notebook 12", in: all).count, 2)
        XCTAssertNil(all[0].words, "not read yet must stay different from nothing found")
        try shelf.remove(a.id); try shelf.setWords(a.id, "late")
        XCTAssertEqual(try shelf.pages().map(\.id), [b.id, old.id])
        try Data([9]).write(to: shelf.picture("LONELY"))
        XCTAssertEqual(try shelf.pages().count, 3)
        // Renamed: found by the name it has now, and by the one it was kept under.
        XCTAssertEqual(NotebookShelf.find("cooking", in: all, names: ["A1": "Cooking"]).count, 2)
        XCTAssertEqual(NotebookShelf.find("recipes", in: all, names: ["A1": "Cooking"]).count, 2)
    }

    /// A damaged note: the page has its own title, and the note is put aside, not written over.
    func testADamagedNoteIsPutAside() throws {
        let shelf = NotebookShelf(folder: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
        defer { try? FileManager.default.removeItem(at: shelf.folder) }
        let p = try shelf.add(jpeg: Data([1]), page: 3, ref: nil, at: Date(timeIntervalSince1970: 1_798_000_000))
        XCTAssertFalse(try shelf.pages()[0].lost)
        try Data("half a no".utf8).write(to: shelf.folder.appendingPathComponent("\(p.id).json"))
        try shelf.setWords(p.id, "lamp")
        let now = try shelf.pages()[0]
        XCTAssertTrue(now.lost, "it reads as an old page"); XCTAssertEqual(now.words, "lamp"); XCTAssertTrue(NotebookShelf.byNotebook([now])[0].lost)
        func files() throws -> [URL] { try FileManager.default.contentsOfDirectory(at: shelf.folder, includingPropertiesForKeys: nil) }
        let old = try XCTUnwrap(files().first { $0.lastPathComponent.contains("damaged") })
        XCTAssertEqual(try String(contentsOf: old, encoding: .utf8), "half a no")
        try shelf.remove(p.id); XCTAssertEqual(try files(), [])
    }

    func testPagesNotReadAreSaid() {
        func page(_ id: String, _ words: String?) -> ShelfPage { ShelfPage(id: id, page: 1, at: .distantPast, ref: nil, folders: [:], words: words) }
        XCTAssertNil(NotebookShelf.notRead([page("a", "")], failed: ["a"]))
        XCTAssertEqual(NotebookShelf.notRead([page("a", nil), page("b", nil), page("c", "x")], failed: []), "2 pages are not read yet.")
        XCTAssertEqual(NotebookShelf.notRead([page("a", nil), page("b", nil)], failed: ["b"]),
                       "1 page is not read yet. 1 page could not be read; it is tried again when the shelf opens.")
    }

    /// Pictures without a page, files that do not open, and the pages missing from a whole sheet.
    func testAScanSaysWhatIsMissing() {
        let ref = NotebookRef(id: "K7QX", number: 12, start: today, size: .a4, pattern: .dots, icons: [])
        var r = ScanReport()
        r.add([(ref, 1)]); r.add([(ref, 2), (ref, 3)]); XCTAssertEqual(r.words, [], "an open booklet is no whole sheet")
        r.add([1, 2, 4, 5, 8].map { (ref, $0) }); XCTAssertEqual(r.words, ["Not in this scan: pages 6 and 7 of Notebook 12."])
        r.add([(ref, 6), (ref, 7)]); XCTAssertEqual(r.words, [], "scanned again in the same scan")
        r.add([]); r.couldNotOpen("beach.heic")
        XCTAssertEqual(r.words, ["1 picture could not be opened: beach.heic.", "1 of 5 pictures had no page that could be read."])
        var one = ScanReport(); one.add([(nil, 4)], room: 8)
        XCTAssertEqual(one.words, ["Not in this scan: pages 1, 2, 3, 5, 6, 7 and 8 of the sheet."])
        // Two uncut A5, one of them blurred; and a reading he stopped.
        let small = NotebookRef(id: "K7QY", number: 13, start: today, size: .a5, pattern: .dots, icons: [])
        var two = ScanReport(); two.add((1...8).map { (small, $0) }, room: 16); two.notRead(3)
        XCTAssertEqual(two.words, ["3 pictures were not read.", "There may be another notebook in the picture that could not be read. Cut them apart and scan again."])
        var four = ScanReport(); four.add((0..<24).map { (NotebookRef(id: "K7Q\($0 / 8)", number: $0 / 8 + 1, start: today, size: .a6, pattern: .dots, icons: []), $0 % 8 + 1) }, room: 32)
        XCTAssertTrue(four.roomy, "three of four A6 read")
        var cut = ScanReport(); cut.add((1...8).map { (small, $0) }, room: 8); XCTAssertEqual(cut.words, [])
    }

    func testAPageIsCalledByItsNotebook() {
        XCTAssertEqual(Notebook.pageName(number: 12, page: 3, stamp: "28 Dec 2026 18.20"), "Notebook 12 page 3, 28 Dec 2026 18.20")
        XCTAssertEqual(Notebook.pageName(number: nil, page: 3, stamp: "28 Dec 2026 18.20"), "Notebook page 3, 28 Dec 2026 18.20")
    }

    func testHandwritingIsRead() throws {
        let s = sheet(.plain, .a4, .lines)
        let page = try XCTUnwrap(Notebook.read(try XCTUnwrap(Notebook.sampleScan(NotebookSheet(fold: .plain, ref: s.ref, icons: s.icons, week: s.week)))).first)
        XCTAssertEqual(page.page, 1); XCTAssertEqual(page.room, 8, accuracy: 1, "a whole sheet has room for 8 parts")
        let words = try XCTUnwrap(Notebook.handwriting(page.image, number: 1, ref: page.ref))
        XCTAssertTrue(words.lowercased().contains("lamp"), words)
        for printed in ["Week", "Thu", "Dec", "Heading", "Mail", "PARAGON", "Notebook"] { XCTAssertFalse(words.contains(printed), words) }
    }

    // MARK: A phone's picture of the paper

    private func photo(_ sheets: [NotebookSheet], cutA4: Bool, k: CGFloat, turn: Double, _ pen: ((Int, CGFloat, CGFloat) -> Void) -> Void) -> CGImage? {
        let size = sheets[0].size, paper = Notebook.paper(size, cutA4: cutA4).size
        let square = turn != 0, side = max(paper.width, paper.height) * 1.23 * k
        let W = Int(square ? side : paper.width * k), H = Int(square ? side : paper.height * k)
        guard let ctx = CGContext(data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
        ctx.setFillColor(gray: 0.93, alpha: 1); ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
        ctx.translateBy(x: CGFloat(W) / 2, y: CGFloat(H) / 2); ctx.rotate(by: turn); ctx.scaleBy(x: k, y: k)
        ctx.translateBy(x: -paper.width / 2, y: -paper.height / 2)
        Notebook.draw(sheets, cutA4: cutA4, in: ctx)
        ctx.setStrokeColor(red: 0.1, green: 0.2, blue: 0.6, alpha: 1)
        let s = Notebook.scale(size), part = Notebook.part
        ctx.setLineWidth(max(1, 1.3 * s))                              // a pen is no thinner on small paper
        pen { page, x, y in
            let at = Notebook.place(page, sheets[0].fold)
            var p = CGPoint(x: part.width / 2 + x, y: y)
            if at.turned { p = CGPoint(x: part.width - p.x, y: part.height - p.y) }
            p.x += CGFloat(at.col) * part.width; p.y += CGFloat(at.row) * part.height
            // A hand's circle: not round, not closed, not centred.
            for n in 0...40 {
                let a = 0.4 + Double(n) / 40 * 5.7, r = 15.5 + 1.8 * sin(a * 2)
                let q = CGPoint(x: (p.x + 1.5 + cos(a) * r) * s, y: (Notebook.sheet.height - p.y - 1 + sin(a) * r * 0.95) * s)
                if n == 0 { ctx.move(to: q) } else { ctx.addLine(to: q) }
            }
            ctx.strokePath()
        }
        guard let sharp = ctx.makeImage() else { return nil }
        return CIContext().createCGImage(CIImage(cgImage: sharp).applyingGaussianBlur(sigma: 1.3), from: CGRect(x: 0, y: 0, width: W, height: H))
    }

    private func save(_ i: CGImage, _ name: String) {
        guard let dir = ProcessInfo.processInfo.environment["EDC_PICTURES"],
              let d = CGImageDestinationCreateWithURL(URL(fileURLWithPath: "\(dir)/\(name).png") as CFURL, "public.png" as CFString, 1, nil) else { return }
        CGImageDestinationAddImage(d, i, nil); CGImageDestinationFinalize(d)
    }
}

/// The templates of 0.141.
final class NotebookTemplateTests: XCTestCase {
    /// On every paper, with and without own icons: inside the part, and no two printed words on each other.
    func testEveryTemplateFitsItsPart() {
        XCTAssertEqual(NotebookTemplate.allCases.count, 53)
        XCTAssertEqual(NotebookTemplate.Group.allCases.flatMap(\.templates).count, 55)          // and two over two parts
        XCTAssertEqual(Set(NotebookTemplate.allCases.map(\.title)).count, 53)
        for t in NotebookTemplate.allCases { for f in [1, 1.15, 1.3, 1.35, 1.45, 1.55] as [CGFloat] { for end in [Notebook.part.height - 74, Notebook.ownY - 23] {
            let area = Notebook.templateArea(to: end), room = area.insetBy(dx: -0.6, dy: -0.6), ops = TemplateArt(t, in: area, f: f, fill: NotebookFill(card: info("Asthma", 1).emergencyCard(country: "ES"))).ops, says = "\(t) × \(f) to \(Int(end))"
            XCTAssertGreaterThan(ops.count, t == .emergency ? 3 : 5, says)
            var words: [(String, CGRect)] = []
            for op in ops {
                switch op {
                case .line(let a, let b, _): XCTAssertTrue(room.contains(a) && room.contains(b), "\(says) line \(a) \(b)")
                case .box(let r), .ring(let r): XCTAssertTrue(room.contains(r), "\(says) box \(r)")
                case .dot(let p): XCTAssertTrue(room.contains(p), "\(says) dot \(p)")
                case .word(let s, let x, let y, let size, let align, let fit):
                    let own = Notebook.measure(s, size)
                    XCTAssertGreaterThanOrEqual(fit, own * 0.7 - 0.01, "\(says) \u{201C}\(s)\u{201D} is cut: \(own) in \(fit)")
                    let k = min(1, fit / max(own, 0.1)), r = CGRect(x: x - own * k * align, y: y - size * k * 0.72, width: own * k, height: size * k * 0.72)
                    XCTAssertTrue(room.contains(r), "\(says) \u{201C}\(s)\u{201D} \(r)")
                    for (o, q) in words where q.insetBy(dx: 0.2, dy: 0.2).intersects(r) { XCTFail("\(says) \u{201C}\(s)\u{201D} on \u{201C}\(o)\u{201D}") }
                    words.append((s, r))
                }
            }
        } } }
    }

    func testASudokuHasOneAnswerAndIsAlwaysTheSame() {
        for seed in [9, 16, 97, 8_000] {
            let p = Sudoku.puzzle(seed)
            XCTAssertEqual(Sudoku.answers(p, 2), 1); XCTAssertEqual(p, Sudoku.puzzle(seed)); XCTAssertLessThan(p.filter { $0 > 0 }.count, 40)
        }
        XCTAssertNotEqual(Sudoku.puzzle(9), Sudoku.puzzle(17))
    }

    /// Kept with the notebook, through a backup too; a name from a newer version is left out, a week and a list come first.
    func testThePartsAreKeptWithTheNotebook() throws {
        let parts: [Int: NotebookTemplate] = [1: .month, 3: .recipe, 8: .sudoku]
        XCTAssertEqual(NotebookTemplate.parts(NotebookTemplate.kept(parts)), parts)
        XCTAssertEqual(NotebookTemplate.parts("month,fromTheFuture,recipe"), [1: .month, 3: .recipe]); XCTAssertEqual(NotebookTemplate.parts(""), [:])
        var lib = Library()
        lib.keepPrinted(lib.nextNotebooks(1, today: "2026-12-30", size: .a4, pattern: .dots), device: "Mac", parts: parts)
        XCTAssertEqual(lib.printedNotebooks().first?.parts, parts)
        XCTAssertEqual(try Importer.read(lib.backupData()).library.printedNotebooks().first?.parts, parts)
        let s = NotebookSheet(fold: .plain, list: ("City", ["Pen"]), week: NotebookWeek(today: "2026-12-30", ahead: 0), parts: parts)
        XCTAssertEqual(s.parts, [3: .recipe])
    }

    /// All of them on paper: every page still found by its code, nothing taken for a pen's circle, no printed word taken for handwriting.
    func testASheetOfTemplatesIsReadBack() throws {
        let all = NotebookTemplate.allCases
        for (n, from) in stride(from: 0, to: all.count, by: 8).enumerated() {
            let parts = Dictionary(uniqueKeysWithValues: (0..<8).map { ($0 + 1, all[(from + $0) % all.count]) })
            let ref = NotebookRef(id: "T00\(n)", number: n + 1, start: "2026-12-30", size: .a4, pattern: .dots, icons: [])
            let k: CGFloat = 3.6, W = Int(Notebook.sheet.width * k), H = Int(Notebook.sheet.height * k)
            let ctx = try XCTUnwrap(CGContext(data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
            ctx.setFillColor(gray: 1, alpha: 1); ctx.fill(CGRect(x: 0, y: 0, width: W, height: H)); ctx.scaleBy(x: k, y: k)
            Notebook.draw([NotebookSheet(fold: .plain, ref: ref, parts: parts)], cutA4: false, in: ctx)
            let scan = try XCTUnwrap(ctx.makeImage())
            if let dir = ProcessInfo.processInfo.environment["EDC_PICTURES"],
               let d = CGImageDestinationCreateWithURL(URL(fileURLWithPath: "\(dir)/templates-\(n + 1).png") as CFURL, "public.png" as CFString, 1, nil) { CGImageDestinationAddImage(d, scan, nil); CGImageDestinationFinalize(d) }
            if let dir = ProcessInfo.processInfo.environment["EDC_PICTURES"] {
                // The tightest: A6 with own icons.
                let mark = CGPath(ellipseIn: CGRect(x: 5, y: 5, width: 14, height: 14), transform: nil), own = NotebookRef(id: "T00\(n)", number: n + 1, start: "2026-12-30", size: .a6, pattern: .dots, icons: ["A1"])
                try Notebook.pdf([NotebookSheet(fold: .plain, ref: own, icons: [.init(id: "A1", name: "Recipes", mark: mark)], parts: parts)]).write(to: URL(fileURLWithPath: "\(dir)/tight-\(n + 1).pdf"))
            }
            let read = Notebook.read(scan)
            XCTAssertEqual(read.map(\.page), Array(1...8)); XCTAssertTrue(read.allSatisfy { $0.circled.isEmpty && $0.ref == ref })
            for r in read {
                let words = try XCTUnwrap(Notebook.handwriting(r.image, number: r.page, ref: ref, book: PrintedNotebook(ref: ref, icons: [], device: "", parts: parts)))
                XCTAssertNil(words.range(of: "[A-Za-z]{4}", options: .regularExpression), "\(parts[r.page]!): \(words)")
            }
        }
    }

    // MARK: 0.143 — filled in by the app, ready-made, next week

    private func info(_ medical: String, _ contacts: Int) -> Library {
        var lib = Library()
        XCTAssertEqual(lib.saveEmergency(EmergencyInfo(contacts: (0..<contacts).map { EmergencyContact(name: "Kim Example-Longname \($0)", phone: "+46 70 000 00 0\($0)") }, medical: medical), opened: EmergencyInfo()), "")
        return lib
    }

    /// Every language and ten, every country, the longest his page may get: inside the part, no word on another, none cut.
    func testWhatIsFilledInFits() {
        for s in LearnWords.sets { XCTAssertEqual(s.rows.count, 10); for r in s.rows { XCTAssertEqual(r.split(separator: "|").count, 7, r) } }
        for m in EmergencyAbroad.medical { XCTAssertEqual(m.is.split(separator: "|").count, 15, m.his[0]) }
        XCTAssertEqual(Set((1...8).map { LearnWords.set(5 * 8 + $0) }).count, 8, "two parts of one notebook with the same words")
        XCTAssertNotEqual(LearnWords.set(5 * 8 + 1), LearnWords.set(6 * 8 + 1))
        let short = info("Allergic to nuts", 1), long = info((0..<30).map { "Medicine \($0): twice a day with a glass of water, never with grapefruit juice" }.joined(separator: "\n"), 4)
        var pages: [(String, NotebookTemplate, NotebookFill, Int)] = []
        for l in LearnWords.languages { for n in 0..<10 { pages.append(("\(l.code) \(n)", .words, NotebookFill(language: l.code), (n + 1) * 8 + 1 + n % 2)) } }
        for c in EmergencyAbroad.choices { for lib in [short, long] { pages.append((c.name, .emergency, NotebookFill(card: lib.emergencyCard(country: c.code)), 9)) } }
        for (name, t, fill, seed) in pages { for f in [1, 1.3] as [CGFloat] { for end in [Notebook.part.height - 74, Notebook.ownY - 23] {
            let area = Notebook.templateArea(to: end), room = area.insetBy(dx: -0.6, dy: -0.6), says = "\(name) \(f) \(Int(end))"
            var words: [(String, CGRect)] = []
            for case .word(let s, let x, let y, let size, let align, let fit) in TemplateArt(t, in: area, f: f, seed: seed, fill: fill).ops {
                let own = Notebook.measure(s, size), k = min(1, fit / max(own, 0.1)), r = CGRect(x: x - own * k * align, y: y - size * k * 0.72, width: own * k, height: size * k * 0.72)
                XCTAssertGreaterThanOrEqual(fit, own * 0.7 - 0.01, "\(says) \u{201C}\(s)\u{201D} is cut")
                XCTAssertTrue(room.contains(r), "\(says) \u{201C}\(s)\u{201D} \(r)")
                for (o, q) in words where q.insetBy(dx: 0.2, dy: 0.2).intersects(r) { XCTFail("\(says) \u{201C}\(s)\u{201D} on \u{201C}\(o)\u{201D}") }
                words.append((s, r))
            }
            if t == .emergency, fill.card!.medical.count > 20 { XCTAssertTrue(words.contains { $0.0.contains("more in the app") }, "\(says): cut without a word") }
        } } }
    }

    func testTheEmergencyPageAbroad() {
        let lib = info("Allergic to NUTS, bee stings\nPeanuts too. No asthma-spray", 1), es = lib.emergencyCard(country: "ES")!
        XCTAssertEqual(es.numbers.map(\.number), ["112"]); XCTAssertEqual(es.medical.first, "Allergic to NUTS, bee stings")
        XCTAssertEqual(es.known, ["peanuts = cacahuetes", "nuts = frutos secos", "bee stings = picadura de abeja"])
        XCTAssertEqual(lib.emergencyCard(country: "NO")!.numbers.map { "\($0.name) \($0.number)" }, ["Ambulanse 113", "Politi 112", "Brann 110"])
        XCTAssertEqual(info("Doughnuts, a fishing trip", 0).emergencyCard(country: "FR")!.known, [])
        for s in ["No nut allergy", "Inte allergisk mot nötter", "Keine Allergie gegen Nüsse", "Nut free"] { XCTAssertEqual(info(s, 0).emergencyCard(country: "ES")!.known, [], s) }
        XCTAssertEqual(lib.emergencyCard(country: "CH")!.others.count, 2)
        for z in ["America/Indiana/Indianapolis", "America/Boise", "America/Adak"] { XCTAssertEqual(EmergencyAbroad.country(zone: z), "US") }
        XCTAssertEqual(EmergencyAbroad.country(zone: "America/Moncton"), "CA"); XCTAssertEqual(EmergencyAbroad.country(zone: "America/Chihuahua"), "MX"); XCTAssertEqual(EmergencyAbroad.country(zone: "Asia/Ho_Chi_Minh"), "")
        let all = EmergencyAbroad.countries.flatMap(\.zones); XCTAssertEqual(Set(all).count, all.count, "a time zone in two countries")
        XCTAssertNil(lib.emergencyCard(country: "MA"), "a country the sources do not agree on")
        XCTAssertEqual(EmergencyAbroad.country(zone: "Atlantic/Canary"), "ES"); XCTAssertEqual(EmergencyAbroad.country(zone: "Australia/Perth"), "AU"); XCTAssertEqual(EmergencyAbroad.country(zone: "Africa/Casablanca"), "")
        for c in EmergencyAbroad.countries { XCTAssertNotNil(EmergencyAbroad.words[c.language]); XCTAssertTrue(c.three.count == 3 || !c.all.isEmpty) }
    }

    func testReadyMadeAndOwnNotebooks() throws {
        var lib = Library()
        XCTAssertEqual(lib.saveNotebookSet(name: "  ", parts: [:], week: false), "Give it a name first.")
        XCTAssertEqual(lib.saveNotebookSet(name: "Garden", parts: [2: .todo], week: true), "")
        XCTAssertNotEqual(lib.saveNotebookSet(name: "garden", parts: [:], week: false), ""); XCTAssertNotEqual(lib.saveNotebookSet(name: "Golf day", parts: [:], week: false), "")
        XCTAssertTrue(lib.isEmpty)
        let back = try Importer.read(lib.backupData()).library
        XCTAssertEqual(back.ownNotebookSets().map(\.name), ["Garden"]); XCTAssertEqual(back.ownNotebookSets()[0].parts, [2: .todo]); XCTAssertTrue(back.ownNotebookSets()[0].week)
        XCTAssertEqual(lib.printedNotebooks().count, 0, "a set is no printed notebook")
        lib.removeNotebookSet(id: lib.ownNotebookSets()[0].id); XCTAssertEqual(lib.ownNotebookSets(), [])
        for s in NotebookSet.ready { XCTAssertFalse(s.week && s.parts[1] != nil, s.name) }
        XCTAssertEqual(sundayNotebookWeek(today: "2027-01-03"), 1); XCTAssertEqual(sundayNotebookWeek(today: "2027-01-04"), 0); XCTAssertEqual(sundayNotebookWeek(today: "2027-01-02"), 0)
    }

    /// The filled ones on paper: read back by their codes, and nothing printed is taken for handwriting.
    func testAFilledSheetIsReadBack() throws {
        var week = try XCTUnwrap(NotebookWeek(today: "2026-12-30", ahead: 1))
        XCTAssertEqual(week.dates.first, "2027-01-04")
        week.events = [["09:00 Dentist", "12:30 Lunch with Kim", "18:00 Choir", "20:00 Film"], [], ["Holiday"], ["07:15 Swim"], [], [], ["10:00 Long ride with the whole club to the lighthouse and back"]]
        let photo = try XCTUnwrap(Notebook.sampleScan()), lib = info("Allergic to nuts and penicillin\nAsthma", 2)
        let parts: [Int: NotebookTemplate] = [2: .words, 3: .words, 4: .emergency, 5: .cover]
        let fill = NotebookFill(language: "fr", card: lib.emergencyCard(country: "CH"), coverTitle: "Summer by the sea", coverPhoto: photo)
        let ref = NotebookRef(id: "F143", number: 4, start: "2026-12-30", size: .a4, pattern: .dots, icons: []), s = NotebookSheet(fold: .booklet, ref: ref, week: week, parts: parts, fill: fill)
        let k: CGFloat = 3.6, W = Int(Notebook.sheet.width * k), H = Int(Notebook.sheet.height * k)
        let ctx = try XCTUnwrap(CGContext(data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
        ctx.setFillColor(gray: 1, alpha: 1); ctx.fill(CGRect(x: 0, y: 0, width: W, height: H)); ctx.scaleBy(x: k, y: k)
        Notebook.draw([s], cutA4: false, in: ctx)
        let scan = try XCTUnwrap(ctx.makeImage())
        if let dir = ProcessInfo.processInfo.environment["EDC_PICTURES"],
           let d = CGImageDestinationCreateWithURL(URL(fileURLWithPath: "\(dir)/filled.png") as CFURL, "public.png" as CFString, 1, nil) { CGImageDestinationAddImage(d, scan, nil); CGImageDestinationFinalize(d) }
        let read = Notebook.read(scan)
        XCTAssertEqual(read.map(\.page), Array(1...8)); XCTAssertTrue(read.allSatisfy { $0.circled.isEmpty })
        for r in read {
            let words = try XCTUnwrap(Notebook.handwriting(r.image, number: r.page, ref: r.ref, book: PrintedNotebook(ref: ref, icons: [], device: "", parts: parts, language: "fr", events: week.events)))
            XCTAssertNil(words.range(of: "[A-Za-z]{4}", options: .regularExpression), "page \(r.page): \(words)")
        }
        // Only what stood on the paper is kept, and it is masked the same.
        let shown = Notebook.printedEvents(s)
        XCTAssertEqual(shown[0], ["09:00 Dentist", "12:30 Lunch with Kim", "2 more"])
        XCTAssertNil(Notebook.handwriting(read[0].image, number: 1, ref: read[0].ref, book: PrintedNotebook(ref: ref, icons: [], device: "", events: shown))?.range(of: "[A-Za-z]{4}", options: .regularExpression))
        var kept = Library(); kept.keepPrinted([ref], device: "Mac", parts: parts, language: "fr", events: shown)
        XCTAssertEqual(kept.printedNotebooks()[0].events, shown); XCTAssertEqual(kept.printedNotebooks()[0].language, "fr")
    }
}
