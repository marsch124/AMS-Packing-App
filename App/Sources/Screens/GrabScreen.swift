import SwiftUI
import PackingCore
import PackingLibrary

/// The six tones a grab list can wear — the web app's, mid-tones on purpose so
/// they read on the light card and the dark one alike.
enum GrabTone {
    static func color(_ tone: String) -> Color {
        switch tone {
        case "blue": return Color(hex: 0x3a86d4)
        case "yellow": return Color(hex: 0xc99700)
        case "green": return Color(hex: 0x2e9e6b)
        case "red": return Color(hex: 0xcf5b52)
        case "purple": return Color(hex: 0x8a63c9)
        case "teal": return Color(hex: 0x17969b)
        default: return Color(hex: 0x64748b)
        }
    }
}

/// The web app's own doodles — swim, bike, run, each with or without the sun —
/// read straight from their path data, so they are the same drawings.
struct GrabDoodle: View {
    let icon: String
    var size: Double = 40
    /// A list of his own has no hand-drawn mark: it wears its INITIAL, the way he
    /// chose template covers to work (2026-09-22). The app never adds stock art.
    var initial: String = ""

    static let swim = "M35,16.6 C38.2,16.4 40.8,19 40.7,22.1 C40.6,25.3 38,27.8 34.8,27.7 C31.7,27.6 29.2,25 29.3,21.9 C29.4,18.9 31.9,16.7 35.5,16.9 M40,24 C45.5,18 51.5,15.5 56.5,17 C58.7,17.8 59.7,19.8 59.4,22 M29.5,24.5 C24,27 19,31 15.5,35.5 M6,42.5 C11,40 16,45 21,42.5 C26,40 31,45 36,42.5 C41,40 46,45 51,42.5 C54.5,40.8 58,43.5 60,42.8 M10,51.5 C15,49 20,54 25,51.5 C30,49 35,54 40,51.5 C45,49 50,54 55,51.5"
    static let bike = "M15,35.4 C20.6,35 25.3,39.6 25,45.2 C24.7,50.6 20.1,54.9 14.7,54.6 C9.4,54.3 5.2,49.7 5.5,44.4 C5.8,39.2 10.2,35.2 15.9,35.8 M49,35.2 C54.7,35 59.2,39.5 58.9,45 C58.6,50.5 54,54.8 48.6,54.4 C43.3,54 39.2,49.5 39.5,44.2 C39.8,39 44.3,35 49.8,35.7 M15,45 C18.5,38.5 22.5,32 27,27.5 M27,27.5 C29.5,33 31.5,38.5 33,43.5 M15,45 C21,44.6 27,44.2 33,43.8 M27.5,27.2 C33,26.2 38.5,25.8 43.6,26.2 M49,45 C47.5,38.6 46,32.3 44.3,26.3 M44.3,26.3 C43.5,23.2 41,21.6 38.4,22.3 M23.5,25.6 C26,24.8 28.6,24.8 30.8,25.5"
    static let runBody = "M38,7.6 C41.2,7.4 43.8,10 43.7,13.1 C43.6,16.3 41,18.8 37.8,18.7 C34.7,18.6 32.2,16 32.3,12.9 C32.4,9.9 34.9,7.7 38.5,7.9 M36,19.5 C33.5,25.5 31.5,30.5 29.5,36 M34,24 C38.5,26 42.5,28.5 46,32 M33.5,25 C29.5,26.5 25.5,26 22,24 M29.5,36 C33.5,39 37.5,43 40,48.5 M40,48.5 C41.5,50 43.5,50.8 45.5,50.6 M30,36.5 C26,38.5 22.8,42.3 21.5,47 M21.5,47 C20.2,48.8 18,49.6 15.8,49.3"
    static let runLineTop = "M8,20 C10,19.6 12,19.5 14,19.7"
    static let runLines = "M6,27.5 C8.4,27.4 10.8,27.4 13,27.6 M8,35 C10,34.8 12,34.9 14,35.2"

    /// The sun, drawn at (x, y) at scale s — the web app's GRAB_SUN.
    static func sun(_ x: Double, _ y: Double, _ s: Double = 1) -> String {
        func f(_ v: Double) -> String { String(format: "%.2f", v) }
        var d = "M\(f(x)),\(f(y - 4.2*s)) C\(f(x + 2.4*s)),\(f(y - 4.4*s)) \(f(x + 4.4*s)),\(f(y - 2.4*s)) \(f(x + 4.3*s)),\(f(y)) C\(f(x + 4.2*s)),\(f(y + 2.4*s)) \(f(x + 2.2*s)),\(f(y + 4.3*s)) \(f(x - 0.2*s)),\(f(y + 4.2*s)) C\(f(x - 2.5*s)),\(f(y + 4.1*s)) \(f(x - 4.4*s)),\(f(y + 2.1*s)) \(f(x - 4.3*s)),\(f(y - 0.1*s)) C\(f(x - 4.2*s)),\(f(y - 2.3*s)) \(f(x - 2.3*s)),\(f(y - 4.1*s)) \(f(x + 0.4*s)),\(f(y - 4*s))"
        let rays: [(Double, Double, Double, Double)] = [
            (-0.1, -9.6, 0.2, -6.9), (6.7, -6.7, 4.9, -4.9), (9.5, 0.2, 6.8, 0), (6.5, 6.8, 4.8, 5),
            (-6.8, -6.5, -5, -4.8), (-9.4, 0.1, -6.7, -0.1), (-6.4, 6.7, -4.8, 4.9), (0.1, 9.4, -0.1, 6.7),
        ]
        for r in rays { d += " M\(f(x + r.0*s)),\(f(y + r.1*s)) L\(f(x + r.2*s)),\(f(y + r.3*s))" }
        return d
    }

    static func path(_ icon: String) -> String {
        switch icon {
        case "swim": return swim
        case "bike": return bike
        case "run": return runBody + " " + runLineTop + " " + runLines
        // A BIGGER sun, his ask. Its rays reach 9.6 units from the middle at scale
        // 1, so growing it means moving the middle inwards too — or it clips the
        // edge of the 64-unit box — and keeping it clear of the swimmer's head
        // (x from 29), the bike's frame (from 27) and the runner's speed lines
        // (y 27.5).
        case "swim-sun": return swim + " " + sun(12, 12, 1.2)
        case "bike-sun": return bike + " " + sun(11.5, 11.5, 1.2)
        case "run-sun": return runBody + " " + runLines + " " + sun(11, 12, 1.15)
        default: return runBody + " " + runLineTop + " " + runLines
        }
    }

    var body: some View {
        let k = size / 64
        if let d = GrabDoodle.templatePath(icon) {
            // A template icon he chose for the list (0.108): its 24-point drawing, a little inside
            // the doodle's box (the doodles reach its edges), one stroke as on a template's cover.
            let t = size * 0.88 / 24
            SVGPath.path(d)
                .applying(CGAffineTransform(scaleX: t, y: t))
                .stroke(style: StrokeStyle(lineWidth: 1.9 * t, lineCap: .round, lineJoin: .round))
                .frame(width: size * 0.88, height: size * 0.88)
                .frame(width: size, height: size)
        } else if icon.isEmpty, !initial.isEmpty {
            Text(initial.prefix(1).uppercased())
                .font(.system(size: size * 0.5, weight: .heavy))
                .frame(width: size, height: size)
        } else {
            SVGPath.path(GrabDoodle.path(icon))
                .applying(CGAffineTransform(scaleX: k, y: k))
                .stroke(style: StrokeStyle(lineWidth: 4.5 * k, lineCap: .round, lineJoin: .round))
                .frame(width: size, height: size)
        }
    }
}

extension GrabDoodle {
    /// A template icon chosen for the list (0.108, "icon:<key>"): its 24-point drawing; nil = the
    /// list's doodle or its initial. Outside the struct, so `tools/grab-icons.sh` (which copies the
    /// struct alone) can give it the drawings itself.
    static func templatePath(_ icon: String) -> String? { Library.grabTemplateIcon(icon)?.path }
}

/// This device's ticks and skips, list by list. In a UI test they live in memory
/// only, so one test's ticks cannot reach the next.
final class GrabStore {
    static let shared = GrabStore(persistent: !ProcessInfo.processInfo.arguments.contains { $0.hasPrefix("-uiTesting") })
    private let persistent: Bool
    private var memory: [String: GrabState] = [:]
    init(persistent: Bool) { self.persistent = persistent }

    /// What this device holds for a list, RAW — the library decides what a new
    /// session should look like (the "only sometimes" defaults).
    func held(_ id: String) -> GrabState? {
        if persistent, let data = UserDefaults.standard.data(forKey: "ams.grab.\(id)") {
            return try? JSONDecoder().decode(GrabState.self, from: data)
        }
        return memory[id]
    }
    func save(_ id: String, _ s: GrabState) {
        memory[id] = s
        if persistent, let data = try? JSONEncoder().encode(s) { UserDefaults.standard.set(data, forKey: "ams.grab.\(id)") }
    }
    /// A deleted list's ticks go with it.
    func forget(_ id: String) {
        memory[id] = nil
        if persistent { UserDefaults.standard.removeObject(forKey: "ams.grab.\(id)") }
    }
}

/// The Home buttons — four in a row, two rows (his ask, 2 Oct 2026: "compress the
/// buttons a bit so they are thinner … four on each row … two rows"; was 3 × 2).
/// Plain rows, not a lazy grid: the Mac builds only what is on screen.
struct GrabButtons: View {
    let lists: [GrabDefinition]
    var prefix = "grab"
    /// The tiles' fill: the card's, or (0.91, Home's Grab and go frame) the page's — the
    /// controls inside a card are `Theme.bg`, as on Create new trip.
    var fill: Color = Theme.card
    let open: (GrabDefinition) -> Void
    private let perRow = 4
    /// The doodle beside the name, and the tile: a standard button's height
    /// (`Metrics.tap`, 36 / 26). Until 0.67 the doodle sat ABOVE the name, 24 points
    /// (20 on the Mac), in a tile 50 points tall (40 on the Mac).
    #if os(macOS)
    static let doodle: CGFloat = 18
    #else
    static let doodle: CGFloat = 22
    #endif
    static let height: CGFloat = Metrics.tap

    var body: some View {
        let rows = stride(from: 0, to: lists.count, by: perRow).map { Array(lists.enumerated())[$0..<min($0 + perRow, lists.count)] }
        // Small tiles (his word, 5 Oct 2026: "You can even make the grab lists buttons
        // smaller"; 6 Oct, testing 0.63: "Far too big buttons"): one line each, the
        // doodle beside the name.
        VStack(spacing: 6) {
            ForEach(rows.indices, id: \.self) { r in
                HStack(spacing: 6) {
                    ForEach(Array(rows[r]), id: \.element.id) { n, d in
                        Button { open(d) } label: {
                            HStack(spacing: 4) {
                                GrabDoodle(icon: d.icon, size: GrabButtons.doodle, initial: d.label).foregroundStyle(GrabTone.color(d.tone))
                                Text(d.label).font(.system(.caption, weight: .semibold)).foregroundStyle(Theme.ink)
                                    .lineLimit(1).minimumScaleFactor(0.7)
                            }
                            .padding(.horizontal, 4)
                            .frame(maxWidth: .infinity, minHeight: GrabButtons.height)
                            .background(RoundedRectangle(cornerRadius: 10).fill(fill))
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(GrabTone.color(d.tone).opacity(0.5), lineWidth: 1.2))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain).focusEffectDisabled()
                        .accessibilityIdentifier("\(prefix)-\(n)")
                        .accessibilityLabel(d.title)
                    }
                    // A short last row keeps the same button width as the full ones.
                    ForEach(0..<(perRow - rows[r].count), id: \.self) { _ in Color.clear.frame(maxWidth: .infinity, minHeight: 1) }
                }
            }
        }
    }
}

/// One grab list: tap each thing as you pick it up, ⊘ to leave one behind just
/// this once (0.130: ⊘ at one of his headings, everything under it); "Ready to go" refuses until
/// everything not skipped is in hand.
/// Edit: rename, move, remove and add things — and (0.85) his own headings — saved
/// for the account, so the other device has the same list.
struct GrabScreen: View {
    let listId: String
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    @State private var state = GrabState()
    @State private var message = ""
    @State private var flash = false
    @State private var editing = false
    /// The list being edited, top to bottom: things and (0.85) his headings.
    @State private var draft: [GrabLine] = []
    /// The list and its "1 in 10" marks as Edit opened (0.95): Save puts in only what the editor
    /// changed, onto the list as it is then (`saveGrabEdit(id:opened:…)`).
    @State private var draftOpened: [GrabLine] = []
    @State private var marksOpened: [String] = []
    /// One key per draft row, moved with it (0.72): the rows are followed by these, not by
    /// their place, so a row carried by its grip keeps its gesture as the others move.
    @State private var rowKeys: [Int] = []
    @State private var nextKey = 0
    @State private var carried: ReorderDrag?
    @State private var heights: [String: CGFloat] = [:]
    @State private var newThing = ""
    /// What Add was missing, said under the field (never a grey button).
    @State private var addNeeds = ""
    /// "A new heading" (0.85), and what its Add was missing.
    @State private var newHeading = ""
    @State private var headingNeeds = ""
    /// The heading row (by its key) being named — one just put above a thing by "Heading
    /// above" (0.85) has the keyboard at once.
    @FocusState private var namingHeading: Int?
    /// While editing: which names are marked "only sometimes", by their plain form.
    @State private var draftSometimes: Set<String> = []
    /// While editing (0.108): the list's icon as chosen in Icon — saved with Save, gone with Cancel.
    @State private var draftIcon = ""
    /// Icon's picker is up (0.108).
    @State private var choosingIcon = false
    /// "Delete <name>?" is up, at the foot of the editor.
    @State private var askingToDelete = false
    /// The list as it was, while its sheet slides away after Delete — so the
    /// screen does not turn into another list on the way out.
    @State private var leaving: GrabDefinition?
    /// The list as last seen. If it goes while open — deleted on the other device, or
    /// lost to a later write from there — the screen closes showing THIS, never
    /// another list: until 5 Oct 2026 it turned into Indoor swim, and the next tick
    /// was saved onto the swim list.
    @State private var lastSeen: GrabDefinition?
    /// What Save was missing, said under it (a list with nothing on it is not saved).
    @State private var saveNeeds = ""
    /// Done headings turn green and fold (0.87, `GrabFolds.swift`): the done headings he opened
    /// again by a tap, by their place in `list.groups` — only while the list is open, and only
    /// while each is still done.
    @State private var openedByHand: Set<Int> = []
    /// The groups whose things take no room now…
    @State private var folded: Set<Int> = []
    /// …and whose things cannot be seen, heard by VoiceOver or tapped. The same groups as
    /// `folded` but for a moment with Reduce Motion: the things fade out before their room goes,
    /// and the room comes back before they fade in.
    @State private var faded: Set<Int> = []
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// 0.134 (his ask, 29 Nov 2026: "animation when all packed?", an arrow from the list's icon down
    /// into the empty space under the help line): when the last thing is in hand, the icon leaves the
    /// title, flies down and lands there, big. `landed` = it stands there (the title's place is
    /// empty); `flying` = the flier is on its way (the big one waits unseen); `flierAtEnd` = where the
    /// flier is drawn. Untick one and it is back beside the name.
    @State private var landed = false
    @State private var flying = false
    @State private var flierAtEnd = false
    @State private var titleIconFrame: CGRect = .zero
    @State private var landingFrame: CGRect = .zero
    static let space = "grab-screen"
    static let landedSize: Double = 120

    private var list: GrabDefinition {
        leaving ?? model.library.grabList(id: listId) ?? lastSeen ?? GRAB_FACTORY[0]
    }
    /// One he made himself — the only kind that can be deleted. The original six
    /// can be taken off Home, never thrown away.
    private var isOwn: Bool { model.library.ownGrabLists().contains { $0.id == listId } }
    private var tint: Color { GrabTone.color(list.tone) }

    var body: some View {
        let items = list.items
        let complete = state.isComplete(items)
        VStack(spacing: 0) {
            // While editing (0.92, Cancel everywhere): Cancel throws the edit away and the list
            // is as it was; Save keeps it. Escape = Cancel, ⌘S = Save.
            // 0.128 (his ask, 22 Nov 2026): Cancel is an outlined button (was the plain word). Cancel,
            // the heading and Save stay on ONE line, as before; the icon with the name is centred on
            // the page on its own — in the middle whatever the buttons' widths ("the button is its own
            // entity, and the heading, including the icon, is centred on its own").
            ZStack {
            HStack(spacing: 8) {
                if editing {
                    Button("Cancel") { cancelEdits() }
                        .buttonStyle(HeaderButtonStyle(tint: tint, filled: false)).focusEffectDisabled()
                        .keyboardShortcut(.cancelAction)
                        .accessibilityIdentifier("grab-cancel")
                } else {
                    GrabDoodle(icon: list.icon, size: 36, initial: list.label).foregroundStyle(tint)
                        .opacity(landed ? 0 : 1)
                        .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(GrabScreen.space)) } action: { titleIconFrame = $0 }
                    Text(list.title).font(.system(.title3, weight: .bold)).foregroundStyle(Theme.ink)
                        .lineLimit(1).minimumScaleFactor(0.7)
                        .accessibilityIdentifier("grab-title")
                }
                Spacer(minLength: 4)
                Button(editing ? "Save" : "Edit") { editing ? saveEdits() : startEditing() }
                    .buttonStyle(HeaderButtonStyle(tint: tint, filled: editing)).focusEffectDisabled()
                    .font(.system(.body, weight: .semibold)).foregroundStyle(tint)
                    .keyboardShortcut(editing ? KeyboardShortcut("s", modifiers: .command) : nil)
                    .accessibilityIdentifier("grab-edit")
                if !editing {
                    // Share is no longer here: it sits at the bottom right (0.84, his "I almost
                    // never use it").
                    Button("Done") { dismiss() }
                        .buttonStyle(HeaderButtonStyle(tint: tint, filled: true)).focusEffectDisabled()
                        .font(.system(.body, weight: .semibold)).foregroundStyle(tint)
                        .keyboardShortcut(.cancelAction)            // Escape closes it, as Done does (Escape everywhere, 5 Oct 2026)
                        .commandS { dismiss() }                         // ⌘S = Done (0.103)
                        .accessibilityIdentifier("grab-done")
                }
            }
            if editing {
                // Kept clear of Cancel and Save (each ~90 pt wide) on both sides, so it stays centred.
                HStack(spacing: 8) {
                    GrabDoodle(icon: draftIcon, size: 36, initial: list.label).foregroundStyle(tint)
                    Text(list.title).font(.system(.title3, weight: .bold)).foregroundStyle(Theme.ink)
                        .lineLimit(1).minimumScaleFactor(0.6)
                        .accessibilityIdentifier("grab-title")
                }
                .padding(.horizontal, 96)
                .frame(maxWidth: .infinity)
            }
            }
            // Save pressed on a list with nothing on it says so right under it, in
            // red, and the editor stays open (5 Oct 2026: it closed and said nothing).
            .needsLine($saveNeeds, typed: draft, id: "grab-save-needs")
            .padding(16)
            // The count stays in sight while the list scrolls under it (his test B.2:
            // "When scrolling, the counter moves out of sight").
            if !editing { counter(items: items, complete: complete) }
            if editing {
                editor
                    #if os(macOS)
                    // Escape while typing in one of the editor's fields: Cancel too (a text field
                    // keeps Escape for itself otherwise).
                    .onExitCommand { cancelEdits() }
                    #endif
            } else { KeyboardAwayScroll {
                VStack(alignment: .leading, spacing: 0) {
                    if items.isEmpty {
                        // A list just made has nothing on it yet: say how to fill it.
                        Text("Nothing on this list yet. Press Edit to put things on it.")
                            .font(.system(.body, weight: .semibold)).foregroundStyle(Theme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.vertical, 5)
                            .accessibilityIdentifier("grab-empty")
                    }
                    // HIS OWN headings (0.85), grey — Title 3 since 0.127 — each over the things he put under
                    // it in Edit; what is above his first heading stands under none, and a list
                    // with no headings is one flat run, as before. His words, 15 Oct 2026: "How
                    // do I define the small headings, and how do I group the items in the
                    // various headings? I need to be able to do that, I believe." (0.84 grouped
                    // by Kind of thing by itself: "you have made the sections wrong".)
                    //
                    // A heading whose things are all in hand turns green and folds to its one line
                    // (0.87, his yes of 15 Oct 2026): "You scroll less at the door." Its things stay
                    // where they are, their room closed (`folded`) and out of sight (`faded`).
                    let groups = list.groups
                    let lead = groups.first?.heading.isEmpty == true ? 1 : 0
                    ForEach(Array(groups.enumerated()), id: \.offset) { g, group in
                        if !group.heading.isEmpty {
                            groupHeading(group, g: g, shown: g - lead, items: items, first: g == 0)
                        }
                        VStack(alignment: .leading, spacing: 0) {
                            ForEach(group.rows, id: \.self) { n in line(n, items[n]) }
                        }
                        .opacity(faded.contains(g) ? 0 : 1)
                        .frame(height: folded.contains(g) ? 0 : nil, alignment: .top)
                        .clipped()
                        .allowsHitTesting(!faded.contains(g))
                        .accessibilityHidden(faded.contains(g))
                    }
                    Button {
                        if complete { flash = true; DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { dismiss() }; return }
                        let missing = state.missing(items)
                        // An empty list is not "everything skipped" (5 Oct 2026).
                        if items.isEmpty { message = "Nothing on this list yet. Press Edit to put things on it." }
                        else if missing.isEmpty { message = "Nothing left to take — everything is skipped." }
                        else if missing.count <= 3 { message = "Still missing: \(missing.joined(separator: ", "))." }
                        else { message = "\(missing.count) things still missing." }
                    } label: {
                        // A standard button's height (`Metrics.row` until 0.67).
                        Text("Ready to go")
                            .font(.system(.body, weight: .semibold)).foregroundStyle(.white)
                            .frame(maxWidth: .infinity, minHeight: Metrics.tap)
                            .background(RoundedRectangle(cornerRadius: 12).fill(tint))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain).focusEffectDisabled()
                    .padding(.top, 12)
                    .accessibilityIdentifier("grab-ready")
                    // Start over goes back to how the list opens — what he takes only
                    // sometimes set aside again (until 5 Oct 2026 it brought those back
                    // into the count until the list was opened again). So it is offered
                    // only when the list differs from that.
                    if !state.done.isEmpty || Set(state.skipped) != Set(fresh.skipped) {
                        Button { change { _ in fresh } } label: {
                            Text("Start over").font(.system(.callout, weight: .semibold)).foregroundStyle(Theme.muted)
                                .frame(maxWidth: .infinity, minHeight: Metrics.compact).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain).focusEffectDisabled()
                        .padding(.top, 4)
                        .accessibilityIdentifier("grab-reset")
                    }
                    // The six hours run from the LAST tap — a list he is still ticking is
                    // still the same outing — and the words now say so (5 Oct 2026).
                    // Share at the right of these words, round and quiet (0.84) — his words,
                    // 15 Oct 2026: "Please move the share button down to the bottom right. I
                    // almost never use it. … can we make the share button more rounded?" It
                    // was the mark in an outlined capsule between Edit and Done until then.
                    HStack(alignment: .top, spacing: 12) {
                        Text("Tap each thing as you pick it up — or tap ⊘ to leave something behind, just this once; ⊘ at a heading leaves everything under it behind. Ticks and skips clear themselves 6 hours after your last tap.")
                            .font(.system(.subheadline)).foregroundStyle(Theme.muted)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        ShareDoor(id: "grab-share", tint: tint, round: true) {
                            ShareOffer(title: "Share \u{201C}\(list.label)\u{201D}", link: model.library.shareLink(grabId: listId))
                        }
                    }
                    .padding(.top, 8)
                    // All packed (0.134): the list's icon, landed here from beside the name.
                    if landed {
                        GrabDoodle(icon: list.icon, size: GrabScreen.landedSize, initial: list.label).foregroundStyle(tint)
                            .opacity(flying ? 0 : 1)
                            .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(GrabScreen.space)) } action: { landingFrame = $0 }
                            .frame(maxWidth: .infinity)
                            .padding(.top, 32)
                            .accessibilityElement()
                            .accessibilityLabel("All packed")
                            .accessibilityIdentifier("grab-landed")
                    }
                }
                .padding(.horizontal, 16).padding(.top, 4).padding(.bottom, 24)
            } }
        }
        .coordinateSpace(.named(GrabScreen.space))
        // The icon on its way down (0.134): drawn above everything, so the list's edge does not cut it.
        .overlay(alignment: .topLeading) {
            if flying {
                let r = flierAtEnd ? landingFrame : titleIconFrame
                GrabDoodle(icon: list.icon, size: GrabScreen.landedSize, initial: list.label).foregroundStyle(tint)
                    .scaleEffect(max(r.width, 1) / GrabScreen.landedSize)
                    .rotationEffect(.degrees(flierAtEnd ? 0 : -12))
                    .frame(width: GrabScreen.landedSize, height: GrabScreen.landedSize)
                    .position(x: r.midX, y: r.midY)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        // The moment the last thing is ticked, the whole screen blinks the list's
        // colour — you are usually at the bottom of a long list when it lands.
        .overlay { if flash { tint.opacity(0.35).ignoresSafeArea().allowsHitTesting(false) } }
        // "Not yet" in the MIDDLE of the screen, in red (his test B.4: "even more
        // distinctive — maybe a pop-up window at the center of the screen").
        .overlay { if !message.isEmpty { notYet } }
        .animation(.easeOut(duration: 0.6), value: flash)
        .onAppear {
            // Starts from what he takes only sometimes — already skipped, out of
            // the count — unless a session is already under way.
            state = model.library.openingState(listId: listId, held: GrabStore.shared.held(listId))
            GrabStore.shared.save(listId, state)
            // The four under the app icon are the four opened most recently (0.86).
            GrabQuickActions.didOpen(listId)
            // A heading already done when the list opens is folded already (0.87).
            refoldAtOnce()
            // All in hand already as it opens (0.134): the icon is down there, no flight.
            landed = state.isComplete(list.items)
        }
        // His headings changed — by his Save, or arriving from the other device: the folds are
        // read again, and what he had opened by hand is forgotten (the places may have moved).
        .onChange(of: list.groups) { _, _ in
            openedByHand = []
            refoldAtOnce()
        }
        // Gone while open (the other device deleted it, or wrote over it): close,
        // still showing it, rather than become another list.
        .onChange(of: model.library.grabList(id: listId), initial: true) { _, now in
            if let now { lastSeen = now }
            else if leaving == nil, let lastSeen { leaving = lastSeen; dismiss() }
        }
        // An edit with something changed: a swipe down asks first, and Discard closes the list
        // without it (0.92, the app's rule; spec 06 §20a). On the Mac the sheet holds still while
        // editing, so Escape is the edit's Cancel and the list stays open: the Mac's own Escape would
        // close the whole sheet (seen in the 0.92 probe).
        .asksBeforeDiscarding(editing && (draft != list.lines || draftSometimes != onlySometimes || draftIcon != list.icon),
                              holds: GrabScreen.holdsWhileEditing && editing, isPage: editing) {
            cancelEdits(); dismiss()
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("grab-detail")
        #if os(macOS)
        .frame(minWidth: 480, minHeight: 600)
        #endif
    }

    /// One line of the open list: the tick and the name, and ⊘ at the right. Lines as tall
    /// as their words (`Metrics.line`), no space between them — his words (6 Oct 2026,
    /// testing 0.63): "Far too big buttons" (46 points top to top, a 26-point circle, until
    /// 0.67). `n` is the line's place in the LIST, whatever group it is shown under.
    private func line(_ n: Int, _ name: String) -> some View {
        let ticked = state.done.contains(name)
        let skipped = state.skipped.contains(name)
        return HStack(spacing: 4) {
            Button { change { $0.tapped(name) } } label: {
                HStack(spacing: 8) {
                    TickCircle(on: ticked, tint: tint, ring: skipped ? Theme.line : nil)
                    Text(name)
                        .font(.system(.body, weight: ticked ? .regular : .semibold))
                        .foregroundStyle(skipped || ticked ? Theme.muted : Theme.ink)
                        .strikethrough(skipped, pattern: .solid, color: Theme.muted)
                    Spacer(minLength: 8)
                    if skipped {
                        Text(onlySometimes.contains(normName(name)) ? "only sometimes" : "not this time")
                            .font(.system(.footnote, weight: .semibold)).foregroundStyle(Theme.muted)
                    }
                }
                .padding(.vertical, 2).frame(minHeight: Metrics.line).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("grab-item-\(n)")
            .accessibilityAddTraits(ticked ? .isSelected : [])
            Button { change { $0.skipToggled(name) } } label: {
                AsideMark(back: skipped).onGrid(Metrics.glyph)
                    .frame(width: Metrics.lineButton, height: Metrics.line).contentShape(Rectangle())
            }
            .buttonStyle(.plain).focusEffectDisabled()
            .accessibilityIdentifier("grab-skip-\(n)")
            .accessibilityLabel(skipped ? "Take \(name) along after all" : "Leave \(name) behind, just this once")
        }
        .overlay(alignment: .bottom) { Theme.line.frame(height: 1) }
    }

    /// One of his headings over its lines, grey — his words (15 Oct 2026, on 0.84's look),
    /// "small headings in the list … maybe another colour, grey or something like that". Footnote
    /// until 0.127; since then Title 3 semibold, a size above the things' Body, his words of
    /// 22 Nov 2026 on a picture of "Hike" with its five done headings marked: "Larger headings in
    /// the grab lists." In `muted`, a hair of letter-spacing, his own spelling (no capitals: 0.62
    /// took capitals with letter-spacing out of every heading); no tick, no count in words and no
    /// line of its own — the count stays the one at the top.
    ///
    /// Done headings turn green and fold (0.87, his yes of 15 Oct 2026; `GrabFolds.swift`): beside
    /// the words, the trip's small ring (`GroupProgressMark`, 0.82) fills as its things are ticked —
    /// read against its things to take, a skipped one not among them; not drawn while all of them
    /// are skipped. Done — every thing in hand or skipped, one at least in hand — the ring is the
    /// filled green check, the words the trip's green on its soft green band, and its things fold
    /// away (`refold`). A tap on a done heading opens it, or folds it again; one not done does
    /// nothing, so nothing still to take is ever hidden.
    ///
    /// 0.130 (his ask, 28 Nov 2026: "Ability to set not this time for a complete section, such as the
    /// Brompton … Fold a section when all items are either checked off or noted as not this time"):
    /// ⊘ at the heading's right end, in the column of the things' own ⊘, leaves every thing under it
    /// behind just this once (`groupSkipToggled`); with all of them left behind it is ↻ and takes them
    /// all along again. A heading so SET ASIDE folds too, but stays grey — nothing under it is in hand,
    /// so no green check — its name struck through and "not this time" beside ↻, the words a thing
    /// left behind wears. Until 0.130 a heading had no button, and one of skips alone stayed open.
    private func groupHeading(_ group: GrabGroup, g: Int, shown: Int, items: [String], first: Bool) -> some View {
        let p = state.progress(of: group, items: items)
        let done = p.done
        let aside = p.setAside
        let names = GrabState.names(of: group, items: items)
        let folded = faded.contains(g)
        return HStack(spacing: 6) {
            Text(group.heading)
                // Larger (0.127, his ask 22 Nov 2026): headline, was footnote.
                .font(.system(.headline, weight: .semibold))
                .foregroundStyle(done ? GroupProgressMark.words(scheme) : Theme.muted)
                .strikethrough(aside, pattern: .solid, color: Theme.muted)
                .lineLimit(1).truncationMode(.tail)
                .accessibilityAddTraits(.isHeader)
                .accessibilityHint(!p.settled ? ""
                    : aside ? (folded ? "Left behind this time, folded. Tap to see its things." : "Left behind this time. Tap to fold it.")
                    : (folded ? "All in hand, folded. Tap to see its things." : "All in hand. Tap to fold it."))
                .accessibilityIdentifier("grab-group-\(shown)")
            if p.toTake > 0 {
                GroupProgressMark(packed: p.inHand, total: p.toTake, id: "grab-group-\(shown)-progress", word: "in hand")
            }
            Spacer(minLength: 0)
            if aside {
                Text("not this time")
                    .font(.system(.footnote, weight: .semibold)).foregroundStyle(Theme.muted)
                    .accessibilityIdentifier("grab-group-\(shown)-notthistime")
            }
            if !names.isEmpty {
                Button { change { $0.groupSkipToggled(names) } } label: {
                    AsideMark(back: aside).onGrid(Metrics.glyph)
                        .frame(width: Metrics.lineButton, height: Metrics.line).contentShape(Rectangle())
                }
                .buttonStyle(.plain).focusEffectDisabled()
                // The row stays as tall as its words; the press still takes the whole line's height.
                .padding(.vertical, -4)
                .accessibilityIdentifier("grab-group-\(shown)-aside")
                .accessibilityLabel(aside ? "Take \(group.heading) this time" : "Not this time for \(group.heading)")
            }
        }
        // The trip's soft green band (0.82), a little past the words on each side.
        .background {
            RoundedRectangle(cornerRadius: 8)
                .fill(AppSection.events.color.opacity(scheme == .dark ? 0.18 : 0.10))
                .padding(.horizontal, -6).padding(.vertical, -2)
                .opacity(done ? 1 : 0)
                .accessibilityHidden(true)
        }
        .animation(.easeInOut(duration: reduceMotion ? 0.2 : 0.3), value: done)
        .padding(.top, first ? 4 : 12).padding(.bottom, 2)
        .contentShape(Rectangle())
        .onTapGesture { toggleFold(g) }
    }

    // MARK: Folding (0.87)

    /// A tap on a done (or, 0.130, set-aside) heading: opens it when folded, folds it again when open.
    /// Neither: nothing.
    private func toggleFold(_ g: Int) {
        guard list.folds(g, state) else { return }
        if faded.contains(g) { openedByHand.insert(g) } else { openedByHand.remove(g) }
        showFolds(list.foldedGroups(state, opened: openedByHand))
    }

    /// After a tick or a skip: a heading no longer done opens at once; one just done folds
    /// `delay` seconds later — first the tick lands and the check springs in — if it is still
    /// done then (a quick untick keeps it open).
    private func refold(delay: Double) {
        openedByHand = list.keptOpen(openedByHand, state)
        let target = list.foldedGroups(state, opened: openedByHand)
        showFolds(target.intersection(faded))
        guard !target.isSubset(of: faded) else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            openedByHand = list.keptOpen(openedByHand, state)
            showFolds(list.foldedGroups(state, opened: openedByHand))
        }
    }

    /// The folds as they stand, with no animation — the list opening, or changed by an edit.
    private func refoldAtOnce() {
        openedByHand = list.keptOpen(openedByHand, state)
        let target = list.foldedGroups(state, opened: openedByHand)
        folded = target
        faded = target
    }

    /// Fold and open to `target`, calmly: 0.3 s, the things fading as their room closes. With
    /// Reduce Motion a fade of 0.2 s and no movement — the room goes after the things have faded,
    /// and comes back before they fade in.
    private func showFolds(_ target: Set<Int>) {
        guard target != faded || target != folded else { return }
        if reduceMotion {
            let closing = target.subtracting(folded)
            folded.formIntersection(target)
            withAnimation(.easeInOut(duration: 0.2)) { faded = target }
            guard !closing.isEmpty else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                folded.formUnion(closing.intersection(faded))
            }
        } else {
            withAnimation(.easeInOut(duration: 0.3)) {
                folded = target
                faded = target
            }
        }
    }

    // MARK: Editing

    private var editor: some View {
        VStack(spacing: 0) {
            KeyboardAwayScroll {
                VStack(alignment: .leading, spacing: 4) {
                    iconRow
                    Text(ReorderArrows.shown ? "Tap a name to change it · ≡ drag or ▲▼ move · ✕ remove. A thing goes under the heading above it. Hold a thing (right-click on the Mac) for a heading above it. Saved for both your devices."
                                             : "Tap a name to change it · hold ≡ and drag to move · ✕ remove. A thing goes under the heading above it. Hold a thing (right-click on the Mac) for a heading above it. Saved for both your devices.")
                        .font(.system(.footnote)).foregroundStyle(Theme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                    ForEach(Array(rowKeys.prefix(draft.count).enumerated()), id: \.element) { n, key in
                        // A heading of his (0.85) has a row of its own; a thing's row is as before.
                        if draft[n].isHeading { headingRow(n, key) } else {
                            HStack(spacing: 2) {
                                // The grip (0.72, his "drag and drop on the phone as well"): hold and
                                // drag; each place passed is one swap, as ▲ ▼ make (the Mac's only).
                                if draft.count > 1 {
                                    ReorderGrip(id: "grab-grip-\(n)", label: "Move \(n < draft.count ? draft[n].name : "")", key: "\(key)",
                                                step: (heights["\(key)"] ?? Metrics.tap) + 4, drag: $carried,   // a row and the gap under it
                                                canMove: { by in canSwap(key, by) }, move: { by in swapRow(key, by) })
                                        .padding(.leading, -8)
                                }
                                TextField("Name", text: Binding(get: { n < draft.count ? draft[n].name : "" },
                                                                set: { if n < draft.count { draft[n].name = $0 } }))
                                    .textFieldStyle(.plain)
                                    .font(.system(.body)).foregroundStyle(Theme.ink)
                                    .padding(.horizontal, 10).frame(minHeight: Metrics.tap)
                                    .background(RoundedRectangle(cornerRadius: 8).fill(Theme.card))
                                    // "Heading above" (0.85): hold the thing's name (right-click on the
                                    // Mac) and a heading goes in right above it, ready to be named — a
                                    // new heading from the foot goes last, a long drag away on a long
                                    // list. On the name, not the whole row: holding the grip drags.
                                    .accessibilityIdentifier("grab-rename-\(n)")
                                    #if os(iOS)
                                    .contextMenu {
                                        Button("Heading above") { insertHeading(above: key) }
                                            .accessibilityIdentifier("grab-heading-above-\(n)")
                                    }
                                    #else
                                    // 🪤 On the Mac a right-click on a text field opens the FIELD's
                                    // own menu (Cut, Copy, Paste… — GitHub's Mac, 15 Oct 2026) and a
                                    // context menu put on it never shows: a layer BEHIND the name
                                    // catches the right-click first (`RightClickMenu`).
                                    .background {
                                        RightClickMenu(title: "Heading above", id: "grab-heading-above-\(n)") { insertHeading(above: key) }
                                    }
                                    #endif
                                if ReorderArrows.shown {
                                    mark("M6 14l6-6 6 6", id: "grab-up-\(n)", enabled: n > 0, label: "Move up") { swapRow(key, -1) }
                                    mark("M6 10l6 6 6-6", id: "grab-down-\(n)", enabled: n < draft.count - 1, label: "Move down") { swapRow(key, 1) }
                                }
                                // "Only sometimes": it starts skipped every time.
                                Button {
                                    let name = n < draft.count ? draft[n].name : ""
                                    if !jsTrim(name).isEmpty { draftSometimes.formSymmetricDifference([normName(name)]) }
                                } label: {
                                    Text("1 in 10")
                                        .font(.system(.caption, weight: .semibold))
                                        .foregroundStyle(draftSometimes.contains(normName(n < draft.count ? draft[n].name : "")) ? .white : Theme.muted)
                                        .padding(.horizontal, 8).frame(minHeight: 30)
                                        .background(Capsule().fill(draftSometimes.contains(normName(n < draft.count ? draft[n].name : "")) ? tint : Theme.card))
                                        .overlay(Capsule().stroke(Theme.line, lineWidth: 1))
                                        .contentShape(Capsule())
                                }
                                .buttonStyle(.plain).focusEffectDisabled()
                                .accessibilityIdentifier("grab-sometimes-\(n)")
                                .accessibilityLabel("Take \(n < draft.count ? draft[n].name : "") only sometimes")
                                .accessibilityAddTraits(draftSometimes.contains(normName(n < draft.count ? draft[n].name : "")) ? .isSelected : [])
                                // The last THING stays (a heading or two does not make a list).
                                mark("M7 7L17 17M17 7L7 17", id: "grab-remove-\(n)", enabled: draftThings > 1, label: "Remove") { removeRow(n) }
                            }
                            #if os(macOS)
                            // …and the rest of the row (grip, 1 in 10, ✕, the gaps) the same menu.
                            .contextMenu {
                                Button("Heading above") { insertHeading(above: key) }
                                    .accessibilityIdentifier("grab-heading-above-\(n)")
                            }
                            #endif
                            .reorderStep("\(key)", into: $heights)
                            .reorderLift(carried, key: "\(key)", tint: tint)
                        }
                    }
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
            HStack(spacing: 8) {
                TextField("Add a thing", text: $newThing)
                    .textFieldStyle(.plain)
                    .font(.system(.body)).foregroundStyle(Theme.ink)
                    .padding(.horizontal, 12).frame(minHeight: Metrics.tap)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Theme.card))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.line, lineWidth: 1))
                    .onSubmit { addToDraft() }
                    .accessibilityIdentifier("grab-add-name")
                Button { addToDraft() } label: { FieldButtonLabel(title: "Add", tint: tint) }
                    .buttonStyle(.plain).focusEffectDisabled()
                    .accessibilityIdentifier("grab-add")
            }
            .needsLine($addNeeds, typed: newThing, id: "grab-add-needs")
            .padding(.horizontal, 16).padding(.top, 10).padding(.bottom, 6)
            // A heading of his own (0.85), named the way a template's new section is ("A new
            // section"): it goes last, as a new thing does; ≡ takes it where he wants it.
            HStack(spacing: 8) {
                TextField("A new heading", text: $newHeading)
                    .textFieldStyle(.plain)
                    .font(.system(.body)).foregroundStyle(Theme.ink)
                    .padding(.horizontal, 12).frame(minHeight: Metrics.tap)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Theme.card))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.line, lineWidth: 1))
                    .onSubmit { addHeadingToDraft() }
                    .accessibilityIdentifier("grab-add-heading-name")
                Button { addHeadingToDraft() } label: { FieldButtonLabel(title: "Add", tint: tint) }
                    .buttonStyle(.plain).focusEffectDisabled()
                    .accessibilityIdentifier("grab-add-heading")
            }
            .needsLine($headingNeeds, typed: newHeading, id: "grab-add-heading-needs")
            .padding(.horizontal, 16).padding(.bottom, 10)
            // Last on the screen, quiet, and it asks first — as Delete template does.
            if isOwn { deleteList.padding(.horizontal, 16).padding(.bottom, 10) }
        }
    }

    /// Icon (0.108) — his question, 2 Nov 2026: "Regarding grab lists: how do I change icons?" The
    /// first row of Edit: the icon the list wears and what it is; a tap opens the picker a template's
    /// page has (the same drawings, the same search, ⌘F on the Mac). The choice is the edit's, kept
    /// by Save and thrown away by Cancel, as the rest of the edit is.
    private var iconRow: some View {
        Button { choosingIcon = true } label: {
            HStack(spacing: 10) {
                GrabDoodle(icon: draftIcon, size: 28, initial: list.label).foregroundStyle(tint)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Icon").font(.system(.body, weight: .semibold)).foregroundStyle(Theme.ink)
                    Text(GrabIconPicker.words(draftIcon, list: list)).font(.system(.footnote)).foregroundStyle(Theme.muted)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                Text("Change").font(.system(.subheadline, weight: .semibold)).foregroundStyle(tint)
                SVGPath.path("M9 6l6 6-6 6").stroke(style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))
                    .frame(width: 16, height: 16).foregroundStyle(Theme.faint)
            }
            .padding(.horizontal, 10).padding(.vertical, 4)
            .frame(minHeight: Metrics.row)
            .background(RoundedRectangle(cornerRadius: 10).fill(Theme.card))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain).focusEffectDisabled()
        .padding(.bottom, 6)
        .accessibilityIdentifier("grab-icon")
        .accessibilityLabel("Icon")
        .accessibilityValue(GrabIconPicker.words(draftIcon, list: list))
        .sheet(isPresented: $choosingIcon) {
            GrabIconPicker(list: list, current: draftIcon) { draftIcon = $0 }
        }
    }

    /// Delete one of HIS lists (4 Oct 2026: there was no way to). It goes from Home
    /// and from Grab Lists with everything on it; nothing else in the app changes.
    @ViewBuilder private var deleteList: some View {
        if askingToDelete {
            VStack(alignment: .leading, spacing: 10) {
                Text("Delete \u{201C}\(list.label)\u{201D}?")
                    .font(.system(.body, weight: .semibold)).foregroundStyle(Theme.ink)
                    .accessibilityIdentifier("grab-delete-question")
                Text("It goes from Home and from Grab Lists, with everything on it. Your templates, things and trips stay as they are.")
                    .font(.system(.subheadline)).foregroundStyle(Theme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                HStack {
                    Button("Keep it") { askingToDelete = false }
                        .buttonStyle(.plain).focusEffectDisabled()
                        .font(.system(.callout, weight: .semibold)).foregroundStyle(Theme.ink)
                        .accessibilityIdentifier("grab-delete-no")
                    Spacer()
                    Button { deleteIt() } label: {
                        Text("Delete the grab list").font(.system(.callout, weight: .semibold)).foregroundStyle(.white)
                            .padding(.horizontal, 12).frame(minHeight: Metrics.compact)
                            .background(Capsule().fill(AppSection.actions.color))
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain).focusEffectDisabled()
                    .accessibilityIdentifier("grab-delete-yes")
                }
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppSection.actions.color, lineWidth: 1))
        } else {
            SmallDeleteButton(title: "Delete grab list", id: "grab-delete") { askingToDelete = true }
        }
    }

    private func deleteIt() {
        let id = listId
        leaving = list
        dismiss()
        model.change { _ = $0.deleteOwnGrabList(id: id) }
        GrabStore.shared.forget(id)
    }

    private func canSwap(_ key: Int, _ by: Int) -> Bool {
        guard let n = rowKeys.firstIndex(of: key), n < draft.count else { return false }
        return draft.indices.contains(n + by)
    }

    /// A row and its neighbour change places — the draft and its keys together.
    private func swapRow(_ key: Int, _ by: Int) {
        guard canSwap(key, by), let n = rowKeys.firstIndex(of: key) else { return }
        draft.swapAt(n, n + by)
        rowKeys.swapAt(n, n + by)
    }

    private func mark(_ d: String, id: String, enabled: Bool, label: String, _ act: @escaping () -> Void) -> some View {
        Button(action: act) {
            SVGPath.path(d).stroke(style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))
                .frame(width: 22, height: 22).foregroundStyle(enabled ? Theme.ink : Theme.line)
                .frame(width: 38, height: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain).focusEffectDisabled()
        .disabled(!enabled)
        .accessibilityIdentifier(id)
        .accessibilityLabel(label)
    }

    private func startEditing() {
        draftIcon = list.icon
        choosingIcon = false
        draft = list.lines
        draftOpened = list.lines
        rowKeys = Array(0..<draft.count)
        nextKey = draft.count
        marksOpened = model.library.sometimes(listId: listId)
        draftSometimes = Set(marksOpened.map(normName))
        newThing = ""
        newHeading = ""
        addNeeds = ""
        headingNeeds = ""
        saveNeeds = ""
        askingToDelete = false
        editing = true
        #if DEBUG
        // UI tests: the other device takes the list's last thing off while Edit is open (0.102).
        let id = listId
        OtherDeviceForTests.opened("grab", model) { lib in
            guard var lines = lib.grabList(id: id)?.lines, let last = lines.lastIndex(where: { !$0.isHeading }) else { return }
            lines.remove(at: last)
            _ = lib.saveGrabList(id: id, lines: lines)
        }
        #endif
    }

    /// The names he takes only sometimes, in their plain form, for the list as it
    /// stands now.
    private var onlySometimes: Set<String> {
        Set(model.library.sometimes(listId: listId).map(normName))
    }

    private func addToDraft() {
        let name = jsTrim(newThing)
        guard !name.isEmpty else { addNeeds = "Type a thing first."; return }
        if !draft.contains(where: { !$0.isHeading && normName($0.name) == normName(name) }) {
            draft.append(.thing(name))
            rowKeys.append(nextKey); nextKey += 1
        }
        newThing = ""
    }

    /// A heading of his own goes last (0.85); what he adds after it goes under it.
    private func addHeadingToDraft() {
        let name = jsTrim(newHeading)
        guard !name.isEmpty else { headingNeeds = "Type the heading\u{2019}s name first."; return }
        draft.append(.heading(name))
        rowKeys.append(nextKey); nextKey += 1
        newHeading = ""
    }

    /// "Heading above" a thing (0.85): a heading with no name yet, right above it, the keyboard
    /// on its name. One left unnamed is dropped on Save (`GrabLine.cleaned`), as a blank name
    /// always is — so it changes nothing until he names it.
    private func insertHeading(above thing: Int) {
        // By the thing's key: where it stands now, whatever moved since the menu was drawn.
        guard let n = rowKeys.firstIndex(of: thing), n < draft.count else { return }
        let key = nextKey
        nextKey += 1
        draft.insert(.heading(""), at: n)
        rowKeys.insert(key, at: n)
        // Once the menu has closed: its closing takes the focus back to where it was.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { namingHeading = key }
    }

    /// How many THINGS the draft holds — the last one cannot be removed.
    private var draftThings: Int { draft.filter { !$0.isHeading }.count }

    private func removeRow(_ n: Int) {
        guard n < draft.count else { return }
        draft.remove(at: n); rowKeys.remove(at: n)
    }

    /// A heading of his, while editing (0.85): clearly not a thing — its name in the list's
    /// colour, semibold, on no box, as a template's heading reads in Arrange; a heading's grip
    /// (bolder, on a patch of the list's colour); no "1 in 10". Tap the name to change it;
    /// ≡ (and on the Mac ▲▼) moves it like a line — a thing belongs to the heading above it;
    /// ✕ removes it, and its things stay, joining what is above.
    private func headingRow(_ n: Int, _ key: Int) -> some View {
        HStack(spacing: 2) {
            if draft.count > 1 {
                ReorderGrip(id: "grab-grip-\(n)", label: "Move the heading \(n < draft.count ? draft[n].name : "")", key: "\(key)",
                            step: (heights["\(key)"] ?? Metrics.tap) + 4, drag: $carried,
                            canMove: { by in canSwap(key, by) }, move: { by in swapRow(key, by) },
                            heading: true, tint: tint)
                    .padding(.leading, -8)
            }
            TextField("Heading", text: Binding(get: { n < draft.count ? draft[n].name : "" },
                                               set: { if n < draft.count { draft[n].name = $0 } }))
                .textFieldStyle(.plain)
                .font(.system(.headline)).foregroundStyle(tint)
                .padding(.horizontal, 10).frame(minHeight: Metrics.tap)
                .overlay(alignment: .bottom) { tint.opacity(0.45).frame(height: 1.5).padding(.horizontal, 10) }
                .focused($namingHeading, equals: key)
                .onSubmit { namingHeading = nil }
                .accessibilityIdentifier("grab-heading-\(n)")
                .accessibilityHint("A heading. The things under it, down to the next heading, are its things.")
            if ReorderArrows.shown {
                mark("M6 14l6-6 6 6", id: "grab-up-\(n)", enabled: n > 0, label: "Move up") { swapRow(key, -1) }
                mark("M6 10l6 6 6-6", id: "grab-down-\(n)", enabled: n < draft.count - 1, label: "Move down") { swapRow(key, 1) }
            }
            mark("M7 7L17 17M17 7L7 17", id: "grab-remove-\(n)", enabled: true, label: "Remove heading") { removeRow(n) }
        }
        .padding(.top, n == 0 ? 0 : 8)
        .reorderStep("\(key)", into: $heights)
        .reorderLift(carried, key: "\(key)", tint: tint)
    }

    #if os(macOS)
    static let holdsWhileEditing = true
    #else
    static let holdsWhileEditing = false
    #endif

    /// Cancel while editing (0.92): the edit is thrown away — nothing was written while it lasted —
    /// and the list is shown as it was.
    private func cancelEdits() {
        namingHeading = nil
        askingToDelete = false
        saveNeeds = ""
        editing = false
    }

    /// Save. The list or its "1 in 10" marks changed on the other device since Edit opened (0.102,
    /// warn instead of merge — his decision of 26 Oct 2026): asked first, Keep both or Keep mine
    /// (`CrossedAsk`); nothing changed meanwhile = saved at once, as before.
    private func saveEdits() {
        let lines = draft
        let sometimes = lines.filter { !$0.isHeading }.map(\.name).filter { draftSometimes.contains(normName($0)) }
        if model.library.grabEditCrosses(id: listId, opened: draftOpened, openedSometimes: marksOpened,
                                         lines: lines, sometimes: sometimes) {
            model.askCrossed([.grabList(listId)]) { keepMine in writeEdits(lines, sometimes, keepMine: keepMine) }
            return
        }
        writeEdits(lines, sometimes, keepMine: false)
    }

    /// The edit written: onto the list as it is now (Keep both, and every Save nothing crossed), or
    /// the editor's list and marks whole (Keep mine).
    private func writeEdits(_ lines: [GrabLine], _ sometimes: [String], keepMine: Bool) {
        let markedBefore = model.library.sometimes(listId: listId)
        // One door for every list, his own ones too (they were thrown away here
        // until 4 Oct 2026: the door took the original six only). The things and the
        // marks are saved together or not at all.
        var saved = false
        let opened = draftOpened, marked = marksOpened
        // The icon chosen in Icon (0.108) goes with the same Save, one change.
        let icon = draftIcon, iconWas = list.icon, listId = listId
        model.change {
            saved = keepMine ? $0.saveGrabEdit(id: listId, lines: lines, sometimes: sometimes)
                : $0.saveGrabEdit(id: listId, opened: opened, openedSometimes: marked, lines: lines, sometimes: sometimes)
            if saved, icon != iconWas { _ = $0.setGrabListIcon(id: listId, icon: icon) }
        }
        guard saved else { saveNeeds = "Put at least one thing on the list first."; return }
        #if DEBUG
        // UI tests: the other device's save of the list as Edit opened arrives after this one (0.102).
        let id = listId
        OtherDeviceForTests.saved("grab", model) { lib in
            var was = opened
            if let last = was.lastIndex(where: { !$0.isHeading }) { was.remove(at: last) }
            _ = lib.saveGrabList(id: id, lines: was)
        }
        #endif
        editing = false
        askingToDelete = false
        // Today's ticks stay (5 Oct 2026: every Save started over, even with nothing
        // changed); only what the edit changed is applied to them.
        state = model.library.stateAfterEdit(listId: listId, held: state, markedBefore: markedBefore)
        GrabStore.shared.save(listId, state)
        // The folds as the edited list stands (0.87): its headings and its ticks may have changed.
        openedByHand = []
        refoldAtOnce()
    }

    /// The list as it opens: what he takes only sometimes already set aside.
    private var fresh: GrabState { model.library.openingState(listId: listId, held: nil) }

    /// The pinned line under the title: how many are in hand, a bar that fills in
    /// the list's colour — or, when all are there, the list's colour itself.
    @ViewBuilder private func counter(items: [String], complete: Bool) -> some View {
        let active = state.active(items).count
        // Counted against the list as it stands (an edit from the other device can
        // arrive while it is open: it read "8 of 7").
        let inHand = state.inHand(items), skipped = state.skippedCount(items)
        VStack(alignment: .leading, spacing: 6) {
            if complete {
                Text("All there — go!")
                    .font(.system(.title3, weight: .bold)).foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: Metrics.row)
                    .background(RoundedRectangle(cornerRadius: 12).fill(tint))
                    .accessibilityIdentifier("grab-allthere")
            } else {
                Text("\(inHand) of \(active) in hand" + (skipped == 0 ? "" : " · \(skipped) skipped"))
                    .font(.system(.body, weight: .semibold).monospacedDigit()).foregroundStyle(Theme.ink)
                    .accessibilityIdentifier("grab-count")
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Theme.line)
                        Capsule().fill(tint)
                            .frame(width: active == 0 ? 0 : g.size.width * Double(inHand) / Double(active))
                    }
                }
                .frame(height: 8)
                .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, 16).padding(.bottom, 10)
        .overlay(alignment: .bottom) { Theme.line.frame(height: 1) }
    }

    private var notYet: some View {
        let red = AppSection.actions.color
        return ZStack {
            Color.black.opacity(0.35).ignoresSafeArea()
                .onTapGesture { message = "" }
            VStack(spacing: 12) {
                Text("!")
                    .font(.system(.title, weight: .bold)).foregroundStyle(.white)
                    .frame(width: 56, height: 56)
                    .background(Circle().fill(red))
                    .accessibilityHidden(true)
                Text("Not yet")
                    .font(.system(.title2, weight: .bold)).foregroundStyle(red)
                    .accessibilityIdentifier("grab-notyet")
                Text(message)
                    .font(.system(.body, weight: .semibold)).foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("grab-message")
                Button { message = "" } label: {
                    Text("Keep packing")
                }
                .buttonStyle(HeaderButtonStyle(tint: red, filled: true, stretch: true)).focusEffectDisabled()
                .padding(.top, 6)
                .accessibilityIdentifier("grab-message-ok")
            }
            .padding(24)
            .frame(maxWidth: 340)
            .background(RoundedRectangle(cornerRadius: 20).fill(Theme.card))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(red, lineWidth: 2))
            .shadow(color: .black.opacity(0.25), radius: 20, y: 8)
            .padding(24)
        }
    }

    private func change(_ body: (GrabState) -> GrabState) {
        let was = state.isComplete(list.items)
        state = body(state)
        message = ""
        GrabStore.shared.save(listId, state)
        refold(delay: 0.4)
        if !was && state.isComplete(list.items) {
            flash = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { flash = false }
            land()
        } else if was && !state.isComplete(list.items) {
            // One unticked: the icon is back beside the name.
            withAnimation(.easeOut(duration: 0.25)) { landed = false; flying = false; flierAtEnd = false }
        }
    }

    /// The icon flies from beside the name down to its place under the help line (0.134). It sets off
    /// once the done headings have folded (`refold(delay: 0.4)`), so its landing place stands still.
    /// With Reduce Motion it fades in there instead.
    private func land() {
        guard !landed else { return }
        if reduceMotion {
            withAnimation(.easeOut(duration: 0.4)) { landed = true }
            return
        }
        flierAtEnd = false
        flying = true
        landed = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            guard flying else { return }
            // 1.6 s: his "make it fly a bit slower" (0.9 s in the first try).
            withAnimation(.spring(duration: 1.6, bounce: 0.25)) { flierAtEnd = true } completion: { flying = false }
        }
    }
}

#if os(macOS)
/// A thing's name in a grab list's Edit, right-clicked on the Mac (0.85): a menu of one entry,
/// "Heading above". The text field takes a right-click for its own editing menu, so a SwiftUI
/// context menu on it never shows (GitHub's Mac, 15 Oct 2026: Search With Google, Cut, Copy,
/// Paste…). This view lies BEHIND the name, the name's size, and watches the window's right-clicks
/// (and control-clicks): one that lands on the part of it that can be seen opens the menu, and the
/// field never hears of it. Every other click and the typing are the field's.
///
/// 🪤 Not a layer OVER the name: one that let left clicks through still made the field "not
/// hittable" to the UI tests (and to VoiceOver's pointer) — GitHub's Mac, the same day.
struct RightClickMenu: NSViewRepresentable {
    let title: String
    let id: String
    let action: () -> Void

    func makeNSView(context: Context) -> RightClickView { RightClickView() }
    func updateNSView(_ view: RightClickView, context: Context) {
        view.title = title; view.itemId = id; view.action = action
    }
    static func dismantleNSView(_ view: RightClickView, coordinator: ()) { view.stopWatching() }

    final class RightClickView: NSView {
        var title = ""
        var itemId = ""
        var action: () -> Void = {}
        private var monitor: Any?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            stopWatching()
            guard window != nil else { return }
            monitor = NSEvent.addLocalMonitorForEvents(matching: [.rightMouseDown, .leftMouseDown]) { [weak self] event in
                guard let self, self.claims(event) else { return event }
                let menu = NSMenu()
                let item = NSMenuItem(title: self.title, action: #selector(self.choose), keyEquivalent: "")
                item.target = self
                item.identifier = NSUserInterfaceItemIdentifier(self.itemId)
                menu.addItem(item)
                NSMenu.popUpContextMenu(menu, with: event, for: self)
                return nil
            }
        }

        /// A right-click (or control-click) in this window, on the part of the name that shows.
        private func claims(_ event: NSEvent) -> Bool {
            let right = event.type == .rightMouseDown
                || (event.type == .leftMouseDown && event.modifierFlags.contains(.control))
            guard right, let window, event.window === window, !isHiddenOrHasHiddenAncestor else { return false }
            let p = convert(event.locationInWindow, from: nil)
            // 🪤 BOTH: inside SwiftUI's host `visibleRect` is the whole visible list, not this view's
            // part of it (GitHub's Mac, 15 Oct 2026: every row claimed the click, the first one won,
            // and "Heading above" went over the top thing whichever was right-clicked).
            return bounds.contains(p) && visibleRect.contains(p)
        }

        func stopWatching() {
            if let monitor { NSEvent.removeMonitor(monitor) }
            monitor = nil
        }

        deinit { if let monitor { NSEvent.removeMonitor(monitor) } }

        @objc private func choose() { action() }

        override func isAccessibilityElement() -> Bool { false }
    }
}
#endif
