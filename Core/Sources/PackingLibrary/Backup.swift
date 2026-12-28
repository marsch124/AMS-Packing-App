import Foundation
import PackingCore

// The library as a backup FILE — the same JSON the web app writes, so either app
// can read the other's file during the change-over (docs/store.md, rule 10).

extension Library {
    /// The two keys only THIS app writes into a backup: every thing, and every place
    /// on a template, exactly as stored. The web app reads neither (it reads `lists`
    /// and `things`), so its file and ours stay readable by both.
    public static let backupItemsKey = "items"
    public static let backupPlacesKey = "memberships"
    /// …and, since 0.69, the places' codes (code → place), so a label printed before a
    /// restore still opens its place after it. The web app reads none of these.
    public static let backupPlaceCodesKey = "placeCodes"

    /// Everything, as `db.exportJSON()` writes it: templates resolved with their
    /// items (each row carrying its item and membership ids, as the web app's rows
    /// do), trips with their lines, and the Settings lists — only the ones that are
    /// his own, never the factory defaults (a backup must never plant defaults on
    /// another device as data).
    ///
    /// …plus, for this app alone, the things and their places on templates as they
    /// are stored (the spec pass, 2026-10-05). A resolved row cannot say everything:
    /// it shows a place's own note OR the thing's, never which, so a restore built
    /// from rows alone moved every thing's note onto its places — and a thing on no
    /// list lost it. With these two, a restore puts back exactly what was here, and
    /// the rows are still there for the web app and for the import's own check.
    public func backupFile(exportedAt: String = nowISO()) -> BackupFile {
        var o: [String: JSONValue] = [
            "app": "ams-packing-list",
            "version": 2,
            "exportedAt": .string(exportedAt),
            "lists": .array(resolvedTemplates().map { $0.json }),
            "events": .array(trips.map { $0.json }),
            "actions": .array(actions.map { $0.json }),
            "kits": .array(kits.map { $0.json }),
            "phases": .array(phases.map { $0.json }),
            "things": .array(thingsOnNoList().map { $0.json }),
            "photos": .array(photos.map { $0.json }),
            Library.backupItemsKey: .array(items.map { $0.json }),
            Library.backupPlacesKey: .array(placesOnTemplates().map { $0.json }),
        ]
        let codes = placeCodes()
        if !codes.isEmpty { o[Library.backupPlaceCodesKey] = .object(codes.mapValues { .string($0) }) }
        var prefs: [String: JSONValue] = [:]
        let conditions = conditionsFromRows(shared)
        if !conditions.isEmpty { prefs["conditions"] = .array(conditions.map { $0.json }) }
        let people = peopleFromRows(shared)
        if !people.isEmpty { prefs["people"] = .array(people.map { $0.json }) }
        let owners = namesFromRows(shared, "owners")
        if !owners.isEmpty { prefs["owners"] = JSONValue(owners) }
        // Which owner is him (0.70) — ours, the web app has none.
        if let me = meta[Library.meKey]?.stringValue, !me.isEmpty { prefs[Library.meKey] = .string(me) }
        // His details for the lost-luggage desk (0.80, spec 07 part 18 C) — ours too.
        if let desk = meta[LOST_DESK_KEY], desk.objectValue?.isEmpty == false { prefs[LOST_DESK_KEY] = desk }
        if let emergency = emergencyPrefs { prefs["emergency"] = emergency }      // 0.140, EDCCards.swift
        // His kinds of thing, once he changed them from a thing's page (0.69) — ours too.
        if let kinds = meta[Library.categoriesKey], kinds.arrayValue?.isEmpty == false { prefs[Library.categoriesKey] = kinds }
        // His activity areas, once he changed them (0.89) — ours too; the templates in one of
        // his own carry it in their `extra`, inside their own rows.
        if let areas = meta[Library.areasKey], areas.arrayValue?.isEmpty == false { prefs[Library.areasKey] = areas }
        // His printed notebooks and own icons (0.139). The scanned pages are files on the device, not in here.
        let books = meta.filter { Library.isNotebookNote($0.key) }
        if !books.isEmpty { prefs[Library.backupNotebooksKey] = .object(books) }
        let places = orderedNamesFromRows(shared, "places")
        if !places.isEmpty { prefs["storageLocations"] = JSONValue(places) }
        let presets = presetsFromRows(shared)
        if !presets.isEmpty {
            prefs["presets"] = .array(presets.map { ["name": .string($0.name), "createdAt": .string($0.createdAt), "config": $0.config] })
        }
        // What he takes only sometimes, per list — ours, not the web app's, so it
        // rides beside the grab lists rather than inside them.
        var sometimesJSON: [String: JSONValue] = [:]
        for (listId, names) in sometimesByList() where !names.isEmpty { sometimesJSON[listId] = JSONValue(names) }
        // His own grab lists and which eight he keeps on Home — ours, kept in `meta`,
        // and carried here so a restore brings them back.
        var ours: [String: JSONValue] = [:]
        let own = ownGrabLists()
        if !own.isEmpty {
            ours["own"] = .array(own.map { list in
                ["id": .string(list.id), "label": .string(list.label), "title": .string(list.title),
                 // His headings (0.85) ride among the names, as they are stored.
                 "tone": .string(list.tone), "icon": .string(list.icon), "items": JSONValue(GrabLine.stored(list.lines))]
            })
        }
        let home = (meta[GRAB_HOME_META]?.arrayValue ?? []).compactMap { $0.stringValue }
        if !home.isEmpty { ours["home"] = JSONValue(home) }
        // …and the ones he sent off Home, or a restore would put them straight back.
        let off = offHomeIds()
        if !off.isEmpty { ours["off"] = JSONValue(off) }

        let grab = grabFromRows(shared)
        if !grab.isEmpty {
            var items: [String: JSONValue] = [:], meta: [String: JSONValue] = [:]
            for g in grab {
                items[g.id] = JSONValue(g.items)
                meta[g.id] = ["label": .string(g.label), "icon": .string(g.icon), "tone": .string(g.tone)]
            }
            var g: [String: JSONValue] = ["items": .object(items), "meta": .object(meta)]
            if !sometimesJSON.isEmpty { g["sometimes"] = .object(sometimesJSON) }
            for (key, value) in ours { g[key] = value }
            prefs["grab"] = .object(g)
        } else if !sometimesJSON.isEmpty || !ours.isEmpty {
            // Lists of his own, or marks on a list he has never otherwise edited.
            var g: [String: JSONValue] = [:]
            if !sometimesJSON.isEmpty { g["sometimes"] = .object(sometimesJSON) }
            for (key, value) in ours { g[key] = value }
            prefs["grab"] = .object(g)
        }
        if !prefs.isEmpty { o["prefs"] = .object(prefs) }
        return BackupFile(json: .object(o))
    }

    /// The file's bytes: pretty-printed JSON with its keys SORTED (Foundation's
    /// printer) — not the web app's own key order, so the two apps' files are not the
    /// same byte for byte; each reads the other's all the same.
    ///
    /// ⚠️ A full resolve of every template and every photo written out: build it when
    /// a file is wanted (Save, a rescue copy), never on a screen's redraw (the spec
    /// pass, 2026-10-05: Settings built it every time it was drawn).
    public func backupData(exportedAt: String = nowISO()) -> Data {
        Data(backupFile(exportedAt: exportedAt).json.text(pretty: true).utf8)
    }

    /// The web app's file name: ams-packing-list-backup-YYYY-MM-DD.json
    public static func backupFileName(on day: String) -> String { "ams-packing-list-backup-\(day).json" }

    /// Set a line aside for THIS trip ("not this time"): greyed, struck through,
    /// and out of the counts. On the trip's line only, never the template.
    ///
    /// Setting aside takes the tick away (the spec pass, 5 Oct 2026): a line ticked and
    /// then set aside stayed ticked underneath, so the review asked about it as packed
    /// and Your year counted it. "Not this time" means it did not go. Taking it back
    /// brings it back unticked.
    @discardableResult
    public mutating func setAside(_ aside: Bool, tripId: String, entryId: String) -> Bool {
        guard let t = trips.firstIndex(where: { $0.id == tripId }),
              let e = trips[t].entries.firstIndex(where: { $0.id == entryId }) else { return false }
        trips[t].entries[e].skipped = aside
        if aside { trips[t].entries[e].checked = false }
        // What came along with it goes (or comes back) with it (0.101, ThingReminders).
        followAside(aside, trip: t, entry: e)
        return true
    }

    /// What this device holds, table by table — so two devices can be compared by eye.
    /// The number of records `records()` writes per table, counted WITHOUT writing
    /// them (the spec pass, 2026-10-05): Settings asks on every redraw, and building
    /// the records decodes every photo. A record with an empty key is never written,
    /// so it is not counted; a trip line's key ("<trip>|<line>") is never empty.
    public var counts: [(table: Table, count: Int)] {
        func n(_ keys: [String]) -> Int { keys.reduce(0) { $0 + ($1.isEmpty ? 0 : 1) } }
        return Table.allCases.map { t in
            switch t {
            case .items: return (t, n(items.map(\.id)))
            case .memberships: return (t, n(memberships.map(\.id)))
            case .templates: return (t, n(templates.map(\.id)))
            case .trips: return (t, n(trips.map(\.id)))
            case .entries: return (t, trips.reduce(0) { $0 + $1.entries.count })
            case .actions: return (t, n(actions.map(\.id)))
            case .kits: return (t, n(kits.map(\.id)))
            case .phases: return (t, n(phases.map(\.id)))
            case .shared: return (t, n(shared.map(\.id)))
            case .photos: return (t, n(photos.map(\.id)))
            case .meta: return (t, n(Array(meta.keys)))
            }
        }
    }
}
