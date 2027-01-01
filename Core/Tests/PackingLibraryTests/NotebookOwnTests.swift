import XCTest
import CoreGraphics
import ImageIO
import PackingCore
@testable import PackingLibrary

/// The 19 picks of 31 Dec 2026 (0.148): invented values only.
final class NotebookOwnTests: XCTestCase {
    private let today = "2027-01-01", ends = [Notebook.part.height - 74, Notebook.ownY - 23], sizes = [1, 1.15, 1.3, 1.35, 1.45, 1.55] as [CGFloat]

    /// Inside its room, no word cut and none on another.
    private func fits(_ t: NotebookTemplate, _ fill: NotebookFill, _ says: String, widen: (CGFloat, CGFloat) = (0, 0)) {
        for f in sizes { for end in ends {
            let area = Notebook.templateArea(to: end), says = "\(says) × \(f) to \(Int(end))"
            let room = CGRect(x: area.minX - widen.0 - 0.6, y: area.minY - 0.6, width: area.width + widen.0 + widen.1 + 1.2, height: area.height + 1.2)
            var words: [(String, CGRect)] = []
            for op in TemplateArt(t, in: area, f: f, fill: fill).ops {
                switch op {
                case .line(let a, let b, _): if widen == (0, 0) { XCTAssertTrue(room.contains(a) && room.contains(b), "\(says) line \(a) \(b)") }
                case .box(let r): XCTAssertTrue(room.contains(r), "\(says) box \(r)")
                case .ring(let r): if widen == (0, 0) { XCTAssertTrue(room.contains(r), "\(says) ring \(r)") }
                case .dot(let p): XCTAssertTrue(room.contains(p), "\(says) dot \(p)")
                case .word(let s, let x, let y, let size, let align, let fit):
                    let own = Notebook.measure(s, size), k = min(1, max(0.7, fit / max(own, 0.1))), wide = min(own * k, fit), r = CGRect(x: x - wide * align, y: y - size * k * 0.72, width: wide, height: size * k * 0.72)
                    XCTAssertTrue(room.contains(r), "\(says) \u{201C}\(s)\u{201D} \(r)")
                    for (o, q) in words where q.insetBy(dx: 0.2, dy: 0.2).intersects(r) { XCTFail("\(says) \u{201C}\(s)\u{201D} on \u{201C}\(o)\u{201D}") }
                    words.append((s, r))
                }
            }
        } }
    }

    func testEveryNameIsReadBack() {
        let all = NotebookTemplate.Group.allCases.flatMap(\.templates) + [.monthRight, .mindMapRight, .own("a-1"), .pack("list:7", 2)]
        for t in all { XCTAssertEqual(NotebookTemplate(rawValue: t.rawValue), t); XCTAssertFalse(t.rawValue.contains(",")); XCTAssertFalse(t.rawValue.isEmpty) }
        XCTAssertEqual(Set(all.map(\.rawValue)).count, all.count)
        for bad in ["", "own:", "pack:0:a", "pack:x:a", "pack:1:", "later"] { XCTAssertNil(NotebookTemplate(rawValue: bad), bad) }
    }

    /// Both halves inside the two parts, and the fold between two whole columns of days.
    func testTheTwoPartOnesFitAndMeet() {
        var fill = NotebookFill(); fill.extras.month = "2027-01"; fill.extras.days = ["1": ["New Year"], "15": ["Kim Example 50", "Alex", "Jo Longname-Example"]]
        for big in [false, true] { fill.extras.big = big
            fits(.month, fill, "month"); fits(.monthLeft, fill, "left", widen: (0, Notebook.margin)); fits(.monthRight, fill, "right", widen: (Notebook.margin, 0))
        }
        fits(.mindMapLeft, NotebookFill(), "map left", widen: (0, Notebook.margin)); fits(.mindMapRight, NotebookFill(), "map right", widen: (Notebook.margin, 0))
        XCTAssertEqual(Notebook.pairs(.booklet), [2, 4, 6])
        XCTAssertEqual(Notebook.pair(for: 3, .booklet) { _ in true }, 2); XCTAssertEqual(Notebook.pair(for: 1, .booklet) { $0 > 3 }, 4); XCTAssertEqual(Notebook.pair(for: 8, .plain) { _ in true }, 7)
    }

    /// 1 January 2027 is a Friday; every day once, in its column.
    func testTheMonthHasItsDays() {
        var fill = NotebookFill(); fill.extras.month = "2027-01"; fill.extras.days = ["6": ["Epiphany"]]
        func days(_ t: NotebookTemplate) -> [Int] { TemplateArt(t, in: Notebook.templateArea(to: ends[0]), f: 1, fill: fill).ops.compactMap { if case .word(let s, _, _, _, _, _) = $0 { return Int(s) }; return nil } }
        XCTAssertEqual(days(.month), Array(1...31))
        XCTAssertEqual((days(.monthLeft) + days(.monthRight)).sorted(), Array(1...31)); XCTAssertTrue(days(.monthRight).contains(1)); XCTAssertFalse(days(.monthLeft).contains(1)); XCTAssertTrue(days(.monthLeft).contains(6))
        XCTAssertEqual(NotebookMonth.first("2027-02")!.weekday, 0); XCTAssertEqual(NotebookMonth.first("2028-02")!.days, 29); XCTAssertNil(NotebookMonth.first(""))
        XCTAssertEqual(fill.extras.heading(.month), "January 2027"); XCTAssertEqual(NotebookExtras().heading(.monthRight), "Month")
    }

    func testAnOwnTemplateFitsAndSaysWhatIsLeft() {
        let long = (1...60).map { "Thing number \($0) with a longer name" }
        for kind in OwnBlock.Kind.allCases { for count in [1, 3, 6] {
            var fill = NotebookFill(); fill.extras.own["x"] = OwnTemplate(id: "x", name: "Mine", blocks: Array(repeating: OwnBlock(kind, heading: "Heading here", words: kind == .columns || kind == .boxes || kind == .fields ? ["One", "Two", "Three"] : long), count: count))
            fits(.own("x"), fill, "\(kind) \(count)")
            if kind == .ticks || kind == .lines {
                let words = TemplateArt(.own("x"), in: Notebook.templateArea(to: ends[0]), f: 1, fill: fill).ops.compactMap { if case .word(let s, _, _, _, _, _) = $0 { return s }; return nil }
                XCTAssertTrue(words.contains { $0.hasPrefix("and ") && $0.hasSuffix(" more") }, "\(kind) \(count): left out without a word")
            }
        } }
    }

    /// Every ready one that can be changed takes his words on its lines.
    func testAReadyOneTakesHisWords() {
        XCTAssertGreaterThan(NotebookTemplate.allCases.filter { !$0.changeable.isEmpty }.count, 30)
        for t in NotebookTemplate.allCases { for w in t.changeable where w.rows > 1 {
            var fill = NotebookFill(); fill.extras.own["x"] = OwnTemplate(id: "x", name: "Mine", base: t.rawValue, lines: [w.word: ["Milk", "Bread"]])
            let words = TemplateArt(.own("x"), in: Notebook.templateArea(to: ends[0]), f: 1, fill: fill).ops.compactMap { if case .word(let s, _, _, _, _, _) = $0 { return s }; return nil }
            XCTAssertTrue(words.contains("Milk") && words.contains("Bread"), "\(t) under \(w.word)")
            fits(.own("x"), fill, "\(t) under \(w.word)")
        } }
        var fill = NotebookFill(); let word = NotebookTemplate.shopping.changeable.first { $0.printed }!.word
        fill.extras.own["x"] = OwnTemplate(id: "x", name: "Mine", base: "shopping", words: [word: "Market"])
        let words = TemplateArt(.own("x"), in: Notebook.templateArea(to: ends[0]), f: 1, fill: fill).ops.compactMap { if case .word(let s, _, _, _, _, _) = $0 { return s }; return nil }
        XCTAssertTrue(words.contains("Market")); XCTAssertFalse(words.contains(word))
    }

    func testAPackingListGoesOnAndSaysWhatIsLeft() {
        for count in [1, 9, 40, 200] { for pages in [1, 2] {
            var fill = NotebookFill(); fill.extras.packs["l"] = .init(title: "Weekend", names: (1...count).map { "Thing \($0)" }, pages: pages)
            for page in 1...pages { fits(.pack("l", page), fill, "\(count) page \(page)") }
            let words = (1...pages).flatMap { p in TemplateArt(.pack("l", p), in: Notebook.templateArea(to: ends[0]), f: 1, fill: fill).ops.compactMap { op -> String? in if case .word(let s, _, _, _, _, _) = op { return s }; return nil } }
            let holds = Notebook.packHolds(.a4, icons: 0, big: false) * pages, things = words.filter { $0.hasPrefix("Thing") }.count
            XCTAssertEqual(things, count <= holds ? count : holds - 1); XCTAssertEqual(words.contains("and \(count - things) more"), count > holds)
        } }
    }

    func testTrainingBirthdaysAndGolf() throws {
        let cells = CalendarWords.training([["Swim 40", "Run 35"], ["Bike 2h30min"], ["Rest day"], [], ["Strength"], ["Run", "Massage at four"], ["Bike 3h"]])
        XCTAssertEqual(cells[0], ["40 min", "", "35 min", ""]); XCTAssertEqual(cells[1][1], "2 h 30 min"); XCTAssertEqual(cells[2][0], "Rest"); XCTAssertEqual(cells[4][3], "yes"); XCTAssertEqual(cells[5], ["", "", "yes", "Massage at four"]); XCTAssertEqual(cells[6][1], "3 h")
        for (a, b) in [("Kim Example\u{2019}s 50th Birthday", "Kim Example 50"), ("Alex's Birthday", "Alex"), ("New Year\u{2019}s Day", "New Year\u{2019}s Day"), ("Birthday", "Birthday")] { XCTAssertEqual(CalendarWords.birthday(a), b) }
        var fill = NotebookFill(); fill.extras.training = cells; fill.extras.trainingTitle = "Week 1"; fits(.trainingWeek, fill, "training")
        let file = #"{"format":1,"courses":[{"id":"c1","name":" Links ","holeCount":9,"holes":[{"number":2,"par":5},{"number":1,"par":4},{"number":9,"par":3}],"meta":{"createdAt":"2026-01-01"}},{"id":"c2","name":"Gone","holes":[],"meta":{"deletedAt":"2026-01-02"}},{"broken":true}],"rounds":[{"secret":1}]}"#
        let courses = try XCTUnwrap(Library.golfCourses(in: Data(file.utf8)))
        XCTAssertEqual(courses, [.init(id: "c1", name: "Links", pars: [4, 5, 0, 0, 0, 0, 0, 0, 3])]); XCTAssertNil(Library.golfCourses(in: Data("[]".utf8)))
        var lib = Library(); lib.keepGolfCourses(courses); XCTAssertEqual(lib.golfCourses(), courses); XCTAssertTrue(lib.isEmpty)
        // A par no hole has is none, so the same file is never "changed" each time.
        let odd = try XCTUnwrap(Library.golfCourses(in: Data(#"{"courses":[{"id":"x","name":"Odd","holes":[{"number":1,"par":12},{"number":2,"par":-1}]}]}"#.utf8)))
        var l2 = Library(); l2.keepGolfCourses(odd); XCTAssertEqual(odd[0].pars, [0, 0]); XCTAssertTrue(l2.golfNews(odd).changed.isEmpty)
        // Looked at again by itself: only what is new or other.
        let more = Library.GolfCourse(id: "c9", name: "Dunes", pars: [3]), other = Library.GolfCourse(id: "c1", name: "Links", pars: [4])
        XCTAssertTrue(lib.golfNews(courses).new.isEmpty && lib.golfNews(courses).changed.isEmpty)
        XCTAssertEqual(lib.golfNews(courses + [more]).new, [more]); XCTAssertEqual(lib.golfNews([other]).changed, [other]); XCTAssertEqual(lib.golfNews([other], seen: [other.mark]).changed, []); XCTAssertEqual(lib.golfNews([more], seen: [more.mark]).new, [more]); XCTAssertEqual(lib.golfNews([]).new, [])
        let golf = NotebookExtras.Golf(name: "Links", pars: courses[0].pars); XCTAssertEqual(golf.par(10), 5); XCTAssertNil(golf.par(2))
        fill.extras.golf = NotebookExtras.Golf(name: "The Old Course by the sea", pars: [4, 3, 5, 4, 4, 3, 5, 4, 4, 4, 3, 5, 4, 4, 3, 5, 4, 4]); fits(.golf, fill, "golf")
    }

    func testWhereAChoiceGoes() {
        func go(_ t: NotebookTemplate?, _ n: Int, all: Bool = false, _ parts: [Int: NotebookTemplate] = [:], _ fold: NotebookFold = .booklet, pages: Int = 1) -> [Int: NotebookTemplate] {
            Notebook.choose(t, on: n, all: all, parts: parts, fold: fold, free: { parts[$0] == nil }, pages: { _ in pages }).parts
        }
        XCTAssertEqual(go(.monthLeft, 3), [2: .monthLeft, 3: .monthRight]); XCTAssertEqual(go(.monthLeft, 3, [2: .day]), [2: .monthLeft, 3: .monthRight]); XCTAssertEqual(go(.monthLeft, 3, [2: .day], .plain), [2: .day, 3: .monthLeft, 4: .monthRight])
        XCTAssertEqual(go(.recipe, 3, [2: .monthLeft, 3: .monthRight]), [3: .recipe]); XCTAssertEqual(go(nil, 2, [2: .monthLeft, 3: .monthRight, 4: .day]), [4: .day])
        XCTAssertEqual(go(.mindMapLeft, 1, all: true).count, 6); XCTAssertEqual(go(.mindMapLeft, 1, all: true, [:], .plain).count, 8)
        XCTAssertEqual(go(.pack("l", 1), 3, [4: .day], pages: 3), [3: .pack("l", 1), 4: .day, 5: .pack("l", 2), 6: .pack("l", 3)])
        XCTAssertEqual(go(.pack("l", 1), 7, [2: .pack("l", 1), 3: .pack("l", 2)], pages: 3), [7: .pack("l", 1), 8: .pack("l", 2)])
        XCTAssertEqual(go(.day, 2, [2: .pack("l", 1), 3: .pack("l", 2)]), [2: .day, 3: .pack("l", 1)])
        XCTAssertEqual(Notebook.several([.pack("l", 1)], parts: [1: .pack("l", 1)], fold: .booklet, free: { $0 != 1 }, pages: { _ in 1 }).parts, [1: .pack("l", 1)])
        // A list that is on stays on, also with no part free; nothing else is taken off for it.
        let taken = Dictionary(uniqueKeysWithValues: (1...8).map { ($0, $0 == 5 ? NotebookTemplate.pack("l", 1) : .recipe) })
        let same = Notebook.several([.pack("l", 1)], parts: taken, fold: .booklet, free: { _ in false }, pages: { _ in 1 }); XCTAssertEqual(same.parts, taken); XCTAssertFalse(same.anew)
        func many(_ l: [NotebookTemplate], _ parts: [Int: NotebookTemplate] = [:], taken: Set<Int> = [], pages: Int = 1) -> Notebook.Placed { Notebook.several(l, parts: parts, fold: .booklet, free: { parts[$0] == nil && !taken.contains($0) }, pages: { _ in pages }) }
        XCTAssertEqual(many([.day, .monthLeft, .recipe]), .init(parts: [1: .day, 2: .monthLeft, 3: .monthRight, 4: .recipe], on: [1, 2, 3, 4]))
        XCTAssertEqual(many([.day, .recipe], [2: .golf], taken: [1]).parts, [2: .golf, 3: .day, 4: .recipe])
        let full = Dictionary(uniqueKeysWithValues: (1...8).map { ($0, NotebookTemplate.golf) }); XCTAssertEqual(many([.day], full), .init(parts: [1: .day], on: [1], anew: true))
        var seven = full; seven[8] = nil; XCTAssertEqual(many([.monthLeft, .day, .recipe], seven).left, [.monthLeft, .recipe])
        XCTAssertEqual(Notebook.apart([1: .monthLeft, 2: .monthRight], .booklet), [1, 2]); XCTAssertEqual(Notebook.apart([1: .monthLeft, 2: .monthRight], .plain), []); XCTAssertEqual(Notebook.apart([2: .monthLeft], .plain), [2])
    }

    func testFavouritesHiddenAndTheOrder() throws {
        var lib = Library()
        lib.setFavourite(.recipe, true); lib.setFavourite(.day, true); lib.setHidden(.recipe, true); lib.setHidden(.golf, true); lib.setHidden(.golf, false)
        XCTAssertEqual(lib.favouriteTemplates(), [.day, .recipe]); XCTAssertEqual(lib.hiddenTemplates(), [.recipe])
        XCTAssertEqual(lib.templateGroups().first, .mine); XCTAssertEqual(Set(lib.templateGroups()).count, 11)
        lib.setTemplateGroups([.games, .food]); XCTAssertEqual(lib.templateGroups().prefix(2), [.games, .food]); XCTAssertEqual(Set(lib.templateGroups()).count, 11)
        XCTAssertTrue(lib.isEmpty)
        let back = try Importer.read(lib.backupData()).library
        XCTAssertEqual(back.favouriteTemplates(), [.day, .recipe]); XCTAssertEqual(back.templateGroups(), lib.templateGroups())
        lib.setFavourite(.day, false); XCTAssertEqual(lib.favouriteTemplates(), [.recipe])
    }

    func testOtherWordsFindIt() {
        for (typed, t) in [("Cooking", NotebookTemplate.recipe), ("bike", .workout), ("bike", .trainingWeek), ("birth", .month), ("tic tac", .noughts), ("recipe", .recipe), ("food", .meals)] { XCTAssertTrue(t.fits(typed), typed) }
        for (typed, t) in [("recipe", NotebookTemplate.golf), ("ike", .workout), ("cooking golf", .recipe), ("  ", .day)] { XCTAssertFalse(t.fits(typed), typed) }
        XCTAssertTrue(NotebookTemplate.own("x").fits("gar", named: "Garden"))
    }

    func testUsedLatelyAndTheSameAsLastTime() {
        var lib = Library(); XCTAssertNil(lib.lastNotebook())
        let id = lib.saveOwnTemplate(OwnTemplate(name: "Garden", blocks: [OwnBlock(.ticks)]))!
        lib.keepPrinted(lib.nextNotebooks(1, today: "2026-12-30", size: .a4, pattern: .dots), device: "Mac", parts: [2: .day, 3: .recipe])
        var x = NotebookExtras(); x.big = true; x.week = true; x.pouch = "p1"; x.own[id] = lib.ownTemplate(id: id)
        lib.keepPrinted(lib.nextNotebooks(1, today: today, size: .a4, pattern: .dots), device: "Mac", parts: [2: .monthLeft, 3: .monthRight, 4: .own(id), 5: .recipe], extras: x)
        XCTAssertEqual(lib.recentTemplates(), [.monthLeft, .own(id), .recipe, .day])
        XCTAssertEqual(lib.printedNotebooks().first { $0.ref.start == today }?.extras, x)
        let last = lib.lastNotebook(); XCTAssertEqual(last?.parts.count, 4); XCTAssertEqual(last?.week, true); XCTAssertEqual(last?.pouch, "p1")
        lib.removeOwnTemplate(id: id)
        XCTAssertEqual(lib.recentTemplates(), [.monthLeft, .recipe, .day]); XCTAssertEqual(lib.lastNotebook()?.parts.count, 3)
        XCTAssertEqual(NotebookExtras.read(#"{"big":true,"own":7,"later":1}"#).big, true)
    }

    /// Its photo stays as long as it does, and goes with it.
    func testAnOwnTemplateIsKeptWithItsPhoto() throws {
        var lib = Library()
        XCTAssertNil(lib.saveOwnTemplate(OwnTemplate(name: " ", blocks: [OwnBlock(.lines)]))); XCTAssertNil(lib.saveOwnTemplate(OwnTemplate(name: "Empty")))
        let id = try XCTUnwrap(lib.saveOwnTemplate(OwnTemplate(name: " Form "), photo: Data([1, 2, 3]))), photo = try XCTUnwrap(lib.ownTemplate(id: id)?.photo)
        XCTAssertNil(lib.saveOwnTemplate(OwnTemplate(name: "form", blocks: [OwnBlock(.lines)])), "two with one name")
        XCTAssertTrue(lib.photoInUse(photo)); XCTAssertTrue(lib.photos.contains { $0.id == photo })
        let back = try Importer.read(lib.backupData()).library
        XCTAssertEqual(back.ownTemplates().map(\.name), ["Form"]); XCTAssertTrue(back.photos.contains { $0.id == photo })
        var o = lib.ownTemplate(id: id)!; o.name = "Form 2"; XCTAssertEqual(lib.saveOwnTemplate(o), id); XCTAssertTrue(lib.photos.contains { $0.id == photo })
        lib.removeOwnTemplate(id: id); XCTAssertTrue(lib.photos.isEmpty); XCTAssertTrue(lib.ownTemplates().isEmpty)
    }

    /// A restore of an older file keeps the template and its photo; the older version leaves wide To do pages alone.
    func testARestoreAndAnOlderVersion() {
        var now = Library(); let id = now.saveOwnTemplate(OwnTemplate(name: "Form"), photo: Data([1, 2, 3]))!
        let back = Library().keepingDeviceNotes(of: now); XCTAssertTrue(back.photos.contains { $0.id == back.ownTemplate(id: id)?.photo })
        var x = NotebookExtras(); x.big = true; let parts: [Int: NotebookTemplate] = [1: .todo, 2: .recipe, 3: .habits]
        now.keepPrinted(now.nextNotebooks(1, today: today, size: .a4, pattern: .dots), device: "Mac", parts: parts, extras: x)
        XCTAssertEqual(now.printedNotebooks().first?.parts, parts); XCTAssertEqual(now.printedNotebooks().first?.old, false)
        XCTAssertEqual(now.meta.first { $0.key.hasPrefix(Library.notebookPrefix) }?.value["parts"]?.stringValue, "todo+,recipe,habits+,,,,,")
        XCTAssertTrue(NotebookTemplate.todo.changeable.isEmpty)
        var fill = NotebookFill(); fill.extras.own["x"] = OwnTemplate(id: "x", name: "M", blocks: [OwnBlock(.ticks, words: ["A", "", "C"] + (4...90).map { "W\($0)" })])
        let words = TemplateArt(.own("x"), in: Notebook.templateArea(to: ends[0]), f: 1, fill: fill).ops.compactMap { if case .word(let s, _, _, _, _, _) = $0 { return s }; return nil }
        XCTAssertEqual(words.last, "and \(90 - words.count) more")          // one of them is the line left free
    }

    /// A sheet of the new ones, photographed: found by its codes, and nothing printed is taken for handwriting.
    func testASheetOfTheNewOnesIsReadBack() throws {
        for big in [false, true] {
            var x = NotebookExtras(); x.big = big; x.month = "2027-01"; x.days = ["6": ["Epiphany"], "20": ["Kim Example 50"]]
            x.own["a"] = OwnTemplate(id: "a", name: "Garden", blocks: [OwnBlock(.ticks, heading: "Spring", words: ["Prune the roses", "Sow tomatoes"]), OwnBlock(.columns, heading: "Harvest", words: ["What", "When"])])
            x.packs["l"] = .init(title: "Weekend", names: (1...30).map { "Warm jacket \($0)" }, pages: 1); x.training = CalendarWords.training([["Swim 40"], ["Bike 2h30min"], ["Rest day"]]); x.trainingTitle = "Week 1"
            x.golf = .init(name: "Links by the sea", pars: Array(repeating: 4, count: 18))
            let parts: [Int: NotebookTemplate] = [1: .pack("l", 1), 2: .monthLeft, 3: .monthRight, 4: .own("a"), 5: .trainingWeek, 6: .golf, 7: .mindMap, 8: .todo]
            var fill = NotebookFill(); fill.extras = x
            let ref = NotebookRef(id: big ? "N148" : "M148", number: 4, start: today, size: .a4, pattern: .dots, icons: []), k: CGFloat = 3.6, W = Int(Notebook.sheet.width * k), H = Int(Notebook.sheet.height * k)
            let ctx = try XCTUnwrap(CGContext(data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
            ctx.setFillColor(gray: 1, alpha: 1); ctx.fill(CGRect(x: 0, y: 0, width: W, height: H)); ctx.scaleBy(x: k, y: k)
            Notebook.draw([NotebookSheet(fold: .booklet, ref: ref, parts: parts, fill: fill)], cutA4: false, in: ctx)
            let scan = try XCTUnwrap(ctx.makeImage())
            if let dir = ProcessInfo.processInfo.environment["EDC_PICTURES"], let d = CGImageDestinationCreateWithURL(URL(fileURLWithPath: "\(dir)/new\(big ? "-big" : "").png") as CFURL, "public.png" as CFString, 1, nil) { CGImageDestinationAddImage(d, scan, nil); CGImageDestinationFinalize(d) }
            let read = Notebook.read(scan); XCTAssertEqual(read.map(\.page), Array(1...8))
            let book = PrintedNotebook(ref: ref, icons: [], device: "", parts: parts, extras: x)
            for r in read {
                let words = Notebook.handwriting(r.image, number: r.page, ref: r.ref, book: book) ?? ""
                XCTAssertNil(words.range(of: "[A-Za-z]{4}", options: .regularExpression), "big \(big) page \(r.page): \(words)")
            }
        }
    }
}
