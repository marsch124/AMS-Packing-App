import Foundation
import PackingCore

// Date by hand (0.144, his pick 3 of 30 Dec 2026): "Dentist 14 Jan 10:30" on a scanned page becomes a calendar
// entry he looks at and saves. Only a line with words AND a day or a time on a weekday counts; English and Swedish.

public struct HandDate: Equatable, Hashable, Sendable, Identifiable {
    public var title: String
    /// YYYY-MM-DD.
    public var day: String
    /// "10:30"; nil = the whole day.
    public var from: String?
    /// "11:30"; nil = an hour long.
    public var to: String?
    public var id: String { "\(day) \(from ?? "") \(title.lowercased())" }

    /// "Thu 14 Jan 2027, 10:30"
    public var when: String {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.timeZone = TimeZone(identifier: "UTC"); f.dateFormat = "yyyy-MM-dd"
        guard let d = f.date(from: day) else { return day }
        f.dateFormat = "EEE d MMM yyyy"
        return f.string(from: d) + (from.map { ", \($0)" + (to.map { "\u{2013}\($0)" } ?? "") } ?? "")
    }

    static let months: [String: Int] = {
        var m: [String: Int] = [:]
        for (n, names) in [["jan", "january", "januari"], ["feb", "february", "februari"], ["mar", "march", "mars"], ["apr", "april"], ["may", "maj"], ["jun", "june", "juni"], ["jul", "july", "juli"],
                           ["aug", "august", "augusti"], ["sep", "sept", "september"], ["oct", "okt", "october", "oktober"], ["nov", "november"], ["dec", "december"]].enumerated() { for s in names { m[s] = n + 1 } }
        return m
    }()
    /// Monday = 0.
    static let weekdays: [String: Int] = {
        var m: [String: Int] = [:]
        for (n, names) in [["mon", "monday", "mån", "måndag"], ["tue", "tues", "tuesday", "tis", "tisdag"], ["wed", "wednesday", "ons", "onsdag"], ["thu", "thur", "thurs", "thursday", "tors", "torsdag"],
                           ["fri", "friday", "fre", "fredag"], ["sat", "saturday", "lör", "lördag"], ["sun", "sunday", "sön", "söndag"]].enumerated() { for s in names { m[s] = n } }
        return m
    }()

    /// Every line of `words` that holds an entry still to come. `today`: the day the page was scanned.
    public static func find(_ words: String, today: String) -> [HandDate] {
        var seen = Set<String>()
        return words.split(separator: "\n").compactMap { read(String($0), today: today) }.filter { seen.insert($0.id).inserted }
    }

    static func read(_ line: String, today: String) -> HandDate? {
        // "14.Jan", "10:30-11:30" and "14Jan" fall apart into what they are made of.
        var tokens = line.replacingOccurrences(of: "\u{2013}", with: "-").replacingOccurrences(of: "\u{2014}", with: "-")
            .split(whereSeparator: { $0.isWhitespace || $0 == "," || $0 == ";" || $0 == "(" || $0 == ")" }).flatMap { split(String($0)) }
        guard tokens.count > 1 else { return nil }
        var month: Int?, day: Int?, year: Int?, weekday: Int?, from: String?, to: String?, slashed = false
        var used = Set<Int>()
        func plain(_ n: Int) -> String { tokens[n].lowercased().trimmingCharacters(in: CharacterSet(charactersIn: ".:!?")) }
        for n in tokens.indices { tokens[n] = figures(tokens[n]) }

        // The day: "2027-01-14", "14 Jan (2027)", "Jan 14", "14/1".
        // The figure before the month first: "Lunch with May 3 Feb".
        for behind in [false, true] { for n in tokens.indices where month == nil {
            let p = plain(n)
            let iso = p.split(separator: "-").compactMap { Int($0) }
            if iso.count == 3, p.filter({ $0 == "-" }).count == 2, iso[0] > 2000 { year = iso[0]; month = iso[1]; day = iso[2]; used.insert(n); break }
            if let m = months[p] {
                func number(_ k: Int) -> Int? {
                    guard tokens.indices.contains(k), !used.contains(k) else { return nil }
                    var s = plain(k); for end in ["st", "nd", "rd", "th", ":e"] where s.hasSuffix(end) && s.count > end.count { s = String(s.dropLast(end.count)) }
                    return Int(s).flatMap { (1...31).contains($0) ? $0 : nil }
                }
                // "May" and "Mars" are also a name and a bar: without a number beside it, it is a word.
                if !behind, let d = number(n - 1) { day = d; month = m; used.formUnion([n - 1, n]); yearAfter(n) }
                else if behind, let d = number(n + 1) { day = d; month = m; used.formUnion([n, n + 1]); yearAfter(n + 1) }
            }
        } }
        func yearAfter(_ n: Int) { if tokens.indices.contains(n + 1), let y = Int(plain(n + 1)), (2020...((parts(today)?.0 ?? 2026) + 2)).contains(y) { year = y; used.insert(n + 1) } }
        if month == nil {
            for n in tokens.indices {
                let p = plain(n).split(separator: "/", omittingEmptySubsequences: false).map(String.init)
                guard (2...3).contains(p.count), let d = Int(p[0]), let m = Int(p[1]), (1...31).contains(d), (1...12).contains(m) else { continue }
                if p.count == 3 { guard let y = Int(p[2]) else { continue }; year = y < 100 ? 2000 + y : y }
                day = d; month = m; slashed = p.count == 2; used.insert(n); if year == nil { yearAfter(n) }; break
            }
        }
        // The time: "10:30", "10.30", "10:30-11:30", "3pm", "kl 10", "at 10".
        for n in tokens.indices where from == nil && !used.contains(n) {
            let p = plain(n), before = n > 0 ? plain(n - 1) : "", said = ["kl", "at", "klockan"].contains(before)
            let halves = p.split(separator: "-").map(String.init)
            guard (1...2).contains(halves.count), let a = clock(halves[0], bare: said || halves.count == 2 && clock(halves[1], bare: false) != nil) else { continue }
            // "14.1" is a day in Swedish, "1.5" a figure: a point makes a time only with two figures behind it — `clock` says so.
            from = a; used.insert(n); if said { used.insert(n - 1) }
            if halves.count == 2 { to = clock(halves[1], bare: true) }
            else if tokens.indices.contains(n + 2), plain(n + 1) == "-", let b = clock(plain(n + 2), bare: true) { to = b; used.formUnion([n + 1, n + 2]) }
        }
        if let a = from, let b = to, b <= a { to = nil }
        for n in tokens.indices where !used.contains(n) { if let w = weekdays[plain(n)] { weekday = w; used.insert(n); break } }

        guard let now = parts(today) else { return nil }
        // "1/2 kg butter Fri 10:00": an amount, and the weekday is the day. "Mon 1/2" where that is a Monday is a date.
        func fits(_ m: Int, _ d: Int) -> Bool {
            let here = iso(now.0, m, d), next = here < today ? iso(now.0 + 1, m, d) : here
            return exists(next) && daysBetween("2026-01-05", next).map { (($0 % 7) + 7) % 7 } == weekday
        }
        if slashed, weekday != nil, from != nil, let d = day, let m = month, !fits(m, d), [[1, 2], [1, 3], [2, 3], [1, 4], [3, 4]].contains([d, m]) {
            if let n = tokens.indices.first(where: { used.contains($0) && plain($0) == "\(d)/\(m)" }) { used.remove(n) }
            day = nil; month = nil
        }
        var when: String
        if let m = month, let d = day {
            // "1/2 litre" is no first of February.
            if slashed, from == nil, weekday == nil, (d, m) == (1, 2) || (d, m) == (1, 3) || (d, m) == (2, 3) || (d, m) == (1, 4) || (d, m) == (3, 4) { return nil }
            when = iso(year ?? now.0, m, d)
            guard exists(when) else { return nil }
            // Without a year it is the next one; a day just gone by is what was, not what comes.
            if year == nil, when < today { let next = iso(now.0 + 1, m, d); guard exists(next), let far = daysBetween(today, next), far <= 300 else { return nil }; when = next }
        } else if let w = weekday, from != nil, let is0 = daysBetween("2026-01-05", today) {
            when = addDays(today, ((w - is0 % 7) + 7) % 7)
        } else { return nil }
        guard when >= today, !(when == today && from == nil) else { return nil }
        let left = tokens.indices.filter { !used.contains($0) }.map { tokens[$0] }.joined(separator: " ")
        let title = left.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines.union(CharacterSet(charactersIn: "-\u{2013}.,:;/|\u{2022}*")))
        guard title.contains(where: \.isLetter) else { return nil }
        return HandDate(title: title, day: when, from: from, to: to)
    }

    // MARK: Small tools

    private static func parts(_ iso: String) -> (Int, Int, Int)? { let p = iso.split(separator: "-").compactMap { Int($0) }; return p.count == 3 ? (p[0], p[1], p[2]) : nil }
    private static func iso(_ y: Int, _ m: Int, _ d: Int) -> String { String(format: "%04d-%02d-%02d", y, m, d) }
    private static func exists(_ s: String) -> Bool {
        guard let p = parts(s), (1...12).contains(p.1), p.0 >= 2000, p.0 < 2100 else { return false }
        return p.2 >= 1 && p.2 <= NotebookMonth.days("\(s.prefix(7))")
    }

    /// Letters a hand's figures are often read as, in a word that is otherwise a figure: "1O:3O", "l4".
    static func figures(_ s: String) -> String {
        guard s.contains(where: \.isNumber), s.allSatisfy({ $0.isNumber || "OoIl|.:-/".contains($0) }) else { return s }
        return String(s.map { "Oo".contains($0) ? "0" : "Il|".contains($0) ? "1" : $0 })
    }

    /// "14Jan" → 14, Jan; "kl10" → kl, 10; "14.Jan" → 14, Jan. "3pm" and "14th" stay whole.
    private static func split(_ s: String) -> [String] {
        let low = s.lowercased()
        for sep in [".", ""] {
            for m in months.keys where low.hasSuffix(sep + m) { let head = String(s.dropLast(m.count + sep.count)); if let n = Int(head), n <= 31 { return [head, String(s.suffix(m.count))] } }
        }
        if low.hasPrefix("kl"), let c = low.dropFirst(2).first(where: { $0 != "." }), c.isNumber { return ["kl", String(s.dropFirst(2)).trimmingCharacters(in: CharacterSet(charactersIn: "."))] }
        return [s]
    }

    /// "10:30", "10.30", "3pm", "3:15pm"; "10" only where a word says it is a time (`bare`).
    static func clock(_ s: String, bare: Bool) -> String? {
        var s = s.lowercased(), later: Bool?
        for (end, l) in [("pm", true), ("am", false)] where s.hasSuffix(end) { s = String(s.dropLast(2)); later = l }
        let p = s.split(omittingEmptySubsequences: false, whereSeparator: { $0 == ":" || $0 == "." }).map(String.init)
        guard p.allSatisfy({ !$0.isEmpty && $0.count <= 2 && $0.allSatisfy(\.isNumber) }), var h = Int(p[0]) else { return nil }
        var m = 0
        if p.count == 2 { guard p[1].count == 2, let x = Int(p[1]) else { return nil }; m = x } else if p.count != 1 || (!bare && later == nil) { return nil }
        if let later { guard (1...12).contains(h) else { return nil }; h = h % 12 + (later ? 12 : 0) }
        guard (0...23).contains(h), (0...59).contains(m) else { return nil }
        return String(format: "%02d:%02d", h, m)
    }

    /// As a calendar file, for the Mac's Calendar: his own clock, no time zone.
    public func file(id: String, stamp: String) -> String {
        func clean(_ s: String) -> String { s.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: ";", with: "\\;").replacingOccurrences(of: ",", with: "\\,") }
        func at(_ d: String, _ t: String) -> String { "\(d.replacingOccurrences(of: "-", with: ""))T\(t.replacingOccurrences(of: ":", with: ""))00" }
        var rows = ["BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:-//AMS Packing//Notebook//EN", "BEGIN:VEVENT", "UID:\(id)", "DTSTAMP:\(stamp)", "SUMMARY:\(clean(title))"]
        if let from { let e = end(from); rows += ["DTSTART:\(at(day, from))", "DTEND:\(at(e.0, e.1))"] }
        else { rows += ["DTSTART;VALUE=DATE:\(day.replacingOccurrences(of: "-", with: ""))", "DTEND;VALUE=DATE:\(addDays(day, 1).replacingOccurrences(of: "-", with: ""))"] }
        return (rows + ["END:VEVENT", "END:VCALENDAR", ""]).joined(separator: "\r\n")
    }
    /// When it ends: as written, else an hour later (after 23:00 on the next day).
    public func end(_ from: String) -> (String, String) {
        if let to { return (day, to) }
        let h = (Int(from.prefix(2)) ?? 0) + 1
        return h > 23 ? (addDays(day, 1), "00\(from.suffix(3))") : (day, String(format: "%02d", h) + from.suffix(3))
    }
}

/// A month, "2027-01".
public enum NotebookMonth {
    private static let names = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
    private static func split(_ m: String) -> (Int, Int)? {
        let p = m.split(separator: "-").compactMap { Int($0) }
        return p.count == 2 && (1...12).contains(p[1]) && p[0] > 1999 && p[0] < 2100 ? (p[0], p[1]) : nil
    }
    /// 31 when it is no month.
    public static func days(_ m: String) -> Int {
        guard let (y, n) = split(m) else { return 31 }
        return n == 2 ? (y % 4 == 0 && (y % 100 != 0 || y % 400 == 0) ? 29 : 28) : [4, 6, 9, 11].contains(n) ? 30 : 31
    }
    /// "January 2027"
    public static func title(_ m: String) -> String { split(m).map { "\(names[$0.1 - 1]) \($0.0)" } ?? m }
    /// "Jan"
    public static func short(_ m: String) -> String { split(m).map { String(names[$0.1 - 1].prefix(3)) } ?? m }
    public static func after(_ m: String, by n: Int) -> String {
        guard let (y, k) = split(m) else { return m }
        let all = y * 12 + k - 1 + n
        return String(format: "%04d-%02d", all / 12, all % 12 + 1)
    }
    /// The month a Habits page printed on `day` is for: its own, in the last week the next.
    public static func forPrint(_ day: String) -> String {
        let m = String(day.prefix(7)), d = Int(day.suffix(2)) ?? 1
        return d > days(m) - 7 ? after(m, by: 1) : m
    }
}
