import SwiftUI
import PackingLibrary

// What a part of the notebook is printed as (0.141, his ask of 30 Dec 2026): the templates in their groups, each with its
// picture. A tap takes it and closes the page. Since 0.148 (his 19 picks) also: favourites, the ones used lately, several
// at once, a large picture, his own order, and templates he makes himself.

enum TemplateLook {
    /// Each group its own colour. No red: that is the alarm.
    static func tint(_ g: NotebookTemplate.Group) -> Color {
        switch g {
        case .plan: return AppSection.home.color
        case .lists: return EDCLook.go
        case .notes: return EDCLook.charge
        case .paper: return AppSection.settings.color
        case .food: return EDCLook.care
        case .way: return ShelfLook.tint
        case .sport: return EDCLook.paragon
        case .games: return Color(light: 0x3c3489, dark: 0x9d95ee)
        case .filled: return Color(light: 0x806200, dark: 0xe3bf4d)
        case .mine: return Color(light: 0x8a3ab9, dark: 0xcf9bef)
        case .packing: return AppSection.templates.color
        }
    }
    /// The favourites' star, on white paper and off it.
    static let star = Color(hex: 0xb07d00), starOff = Color(hex: 0x8b919b)

    /// What a picture of `t` needs: his own words, a packing list's names.
    @MainActor static func fill(_ t: NotebookTemplate?, _ library: Library, big: Bool) -> NotebookFill {
        var out = NotebookFill()
        out.extras.big = big
        switch t {
        case .own(let id)?:
            if let o = library.ownTemplate(id: id) { out.extras.own[id] = o; out.photos[id] = OwnPhoto.image(o.photo, library) }
        case .pack(let id, _)?: out.extras.packs = library.packs(on: [1: .pack(id, 1)])
        default: break
        }
        return out
    }
}

/// The pictures of his own templates, read once.
@MainActor enum OwnPhoto {
    private final class Held { let image: CGImage; init(_ i: CGImage) { image = i } }
    private static let held: NSCache<NSString, Held> = { let c = NSCache<NSString, Held>(); c.countLimit = 12; return c }()
    static func image(_ id: String, _ library: Library) -> CGImage? {
        guard !id.isEmpty else { return nil }
        if let h = held.object(forKey: id as NSString) { return h.image }
        guard let p = library.photos.first(where: { $0.id == id }), let i = JPEG.image(dataURL: p.data) else { return nil }
        held.setObject(Held(i), forKey: id as NSString)
        return i
    }
}

struct NotebookTemplatePicker: View {
    enum Choice { case one(NotebookTemplate?, part: Int, all: Bool), several([NotebookTemplate]) }

    @EnvironmentObject var model: LibraryModel
    /// The part it is for; 0 = all eight.
    @State var part: Int
    /// Opened by "Notebook templates": the part is chosen here (0.147). Off: by a tap on a part.
    var asksPart = false
    /// Opened by Search: the cursor is in the field. `query`: typed already, from Home's search.
    var search = false
    @State var query = ""
    @FocusState private var typing: Bool
    let parts: [Int: NotebookTemplate]
    /// What a part holds now, in words; nil = free to write on: no template, no week, no list.
    let holds: (Int) -> String?
    let pattern: NotebookPattern
    let fold: NotebookFold
    let big: Bool
    /// Where several would go, before they do.
    let several: ([NotebookTemplate]) -> Notebook.Placed
    let take: (Choice) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var all = false
    /// Ticking several (12), in order.
    @State private var ticking = false
    @State private var ticked: [NotebookTemplate] = []
    @State private var none = false
    @State private var page: Page?
    @State private var notice: Notice?

    /// What the library has for this page, made once for each change of the library and not at each letter he types.
    private struct Stock { var shelves: [Shelf] = [], hidden: Set<NotebookTemplate> = [], stars: [NotebookTemplate] = [], lately: [NotebookTemplate] = [] }
    @State private var stock = Stock()
    private func takeStock(_ library: Library) {
        stock = Stock(shelves: everything(library), hidden: library.hiddenTemplates(), stars: library.favouriteTemplates(), lately: library.recentTemplates())
    }

    private enum Page: Identifiable {
        case large(NotebookTemplate), arrange, make(OwnTemplate)
        var id: String { switch self { case .large(let t): return "large \(t.rawValue)"; case .arrange: return "arrange"; case .make(let o): return "make \(o.id) \(o.base)" } }
    }
    private enum Notice { case hidden(NotebookTemplate), asking(NotebookTemplate), made(String), wrong(String) }
    private struct Shelf: Identifiable { let id: String, title: String, tint: Color, templates: [NotebookTemplate] }

    private var whole: Bool { asksPart ? part == 0 : all }

    var body: some View {
        let blue = AppSection.home.color, words = query.trimmingCharacters(in: .whitespaces), library = model.library
        let hidden = stock.hidden, stars = stock.stars
        let found = shelves(library, words, hidden, stars)
        let unseen = words.isEmpty ? [] : stock.shelves.flatMap(\.templates).filter { hidden.contains($0) && $0.fits(words, named: library.templateChoiceName($0)) }
        VStack(spacing: 0) {
            HStack {
                Button("Cancel") { dismiss() }
                    .buttonStyle(BarCancelStyle(tint: blue)).focusEffectDisabled().keyboardShortcut(.cancelAction).accessibilityIdentifier("template-cancel")
                Spacer()
                Text(asksPart || ticking ? "Notebook templates" : "Part \(part)").font(.system(.headline)).lineLimit(1).minimumScaleFactor(0.8).foregroundStyle(blue)
                Spacer()
                // As wide as Cancel, so the title stands in the middle.
                Button("Cancel") {}.buttonStyle(BarCancelStyle(tint: blue)).hidden().accessibilityHidden(true)
            }
            .padding(16)
            VStack(alignment: .leading, spacing: 8) {
                if ticking {
                    Text("Tap the ones you want, in order. They go on the free parts.").font(.system(.subheadline, weight: .semibold)).foregroundStyle(blue)
                        .fixedSize(horizontal: false, vertical: true).accessibilityIdentifier("template-several-says")
                } else if asksPart {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Which part of the notebook?").font(.system(.subheadline, weight: .semibold)).foregroundStyle(blue)
                        Picker("Which part of the notebook?", selection: $part) {
                            ForEach(1...8, id: \.self) { Text("\($0)").tag($0) }
                            Text("All").tag(0)
                        }
                        .pickerStyle(.segmented).labelsHidden().accessibilityIdentifier("template-part")
                        Text(partNow).font(.system(.footnote)).foregroundStyle(Theme.muted).accessibilityIdentifier("template-part-now")
                    }
                } else {
                    Picker("Put it on", selection: $all) {
                        Text("Only part \(part)").tag(false)
                        Text("All 8 parts").tag(true)
                    }
                    .pickerStyle(.segmented).labelsHidden().accessibilityIdentifier("template-all")
                }
                FlowRow(spacing: 8) {
                    Button(ticking ? "One only" : "Several") { ticking.toggle(); ticked = []; none = false }
                        .buttonStyle(SmallOutlineButtonStyle(tint: blue)).focusEffectDisabled().accessibilityIdentifier("template-several")
                    Button("Make your own") { page = .make(OwnTemplate()) }
                        .buttonStyle(SmallOutlineButtonStyle(tint: TemplateLook.tint(.mine))).focusEffectDisabled().accessibilityIdentifier("template-make")
                    Button("Arrange") { page = .arrange }
                        .buttonStyle(SmallOutlineButtonStyle(tint: blue)).focusEffectDisabled().accessibilityIdentifier("template-arrange")
                }
                TextField("Find a template", text: $query).focused($typing).textFieldStyle(.seen).font(.system(.body)).foregroundStyle(Theme.ink).autocorrectionDisabled()
                    .accessibilityIdentifier("template-search")
                message
            }
            .padding(.horizontal, 16).padding(.bottom, 10)
            KeyboardAwayScroll {
                LazyVStack(alignment: .leading, spacing: 8) {
                    if words.isEmpty {
                        Text(Self.hint).font(.system(.footnote)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
                        if !ticking { grid { free(blue) } }
                    }
                    ForEach(found) { s in
                        Text(s.title).font(.system(.headline)).foregroundStyle(s.tint).padding(.top, 4)
                        grid { ForEach(s.templates) { tile($0, library, s.tint, s.id, stars.contains($0)) } }
                    }
                    if found.isEmpty, unseen.isEmpty, !words.isEmpty {
                        Text("No template is called \u{201C}\(words)\u{201D}.").font(.system(.callout)).foregroundStyle(Theme.muted).accessibilityIdentifier("template-none")
                    }
                    if !unseen.isEmpty {
                        Text("Hidden: \(unseen.map(library.templateChoiceName).joined(separator: ", ")). Arrange shows \(unseen.count == 1 ? "it" : "them") again.")
                            .font(.system(.callout)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true).accessibilityIdentifier("template-unseen")
                    }
                }
                .padding(.horizontal, 16).padding(.top, 3).padding(.bottom, 24)
            }
            if ticking { severalBar(blue, library) }
        }
        .background(Theme.bg.ignoresSafeArea())
        #if os(macOS)
        .frame(minWidth: 560, minHeight: 640)
        #endif
        .onAppear { takeStock(model.library) }
        .onReceive(model.$library.dropFirst()) { takeStock($0) }
        .task { if search, (try? await Task.sleep(for: .seconds(0.5))) != nil { typing = true } }
        .sheet(item: $page) { p in
            switch p {
            case .large(let t): TemplateLarge(template: t, name: library.templateChoiceName(t), fill: TemplateLook.fill(t, library, big: big), pattern: pattern, part: goes(t), button: goesOn(t)) { choose(t) }
            case .arrange: TemplateArrange().environmentObject(model)
            case .make(let o): OwnTemplateScreen(opened: o, pattern: pattern) { notice = .made($0); query = "" }.environmentObject(model)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("template-page")
    }

    #if os(macOS)
    private static let hint = "Right-click a template to see it large, change it or hide it. The star makes it a favourite."
    #else
    private static let hint = "Hold a template to see it large, change it or hide it. The star makes it a favourite."
    #endif

    // MARK: What stands where

    private func everything(_ library: Library) -> [Shelf] {
        library.templateGroups().map { g in
            let all = g == .mine ? library.ownTemplates().map { NotebookTemplate.own($0.id) } : g == .packing ? library.packingTemplates() : g.templates
            return Shelf(id: "", title: g.rawValue, tint: TemplateLook.tint(g), templates: all)
        }.enumerated().map { Shelf(id: "\($0.offset)", title: $0.element.title, tint: $0.element.tint, templates: $0.element.templates) }
    }
    private func shelves(_ library: Library, _ words: String, _ hidden: Set<NotebookTemplate>, _ stars: [NotebookTemplate]) -> [Shelf] {
        let groups = stock.shelves.map { s in
            Shelf(id: s.id, title: s.title, tint: s.tint, templates: s.templates.filter { !hidden.contains($0) && (words.isEmpty || $0.fits(words, named: library.templateChoiceName($0))) })
        }
        guard words.isEmpty else { return groups.filter { !$0.templates.isEmpty } }
        let first = [Shelf(id: "fav", title: "Favourites", tint: TemplateLook.tint(.filled), templates: stars.filter { !hidden.contains($0) }),
                     Shelf(id: "last", title: "Used lately", tint: AppSection.home.color, templates: stock.lately.filter { !hidden.contains($0) })]
        return (first + groups).filter { !$0.templates.isEmpty }
    }

    /// What the chosen part holds, so nothing is replaced unseen.
    private var partNow: String {
        if part == 0 { return (1...8).contains { holds($0) != nil } ? "Your choice takes the place of all 8 parts." : "All 8 parts are free." }
        return holds(part).map { "Part \(part) is \($0) now. Your choice takes its place." } ?? "Part \(part) is free."
    }
    /// The part it goes on; one over two parts: the left one.
    private func goes(_ t: NotebookTemplate) -> Int {
        let n = whole ? 2 : part
        return t.halves == nil ? n : Notebook.pair(for: n, fold, free: { holds($0) == nil })
    }
    private func goesOn(_ t: NotebookTemplate) -> String {
        if t.halves != nil { return whole ? "Put it wherever it fits" : "Put it on parts \(goes(t)) and \(goes(t) + 1)" }
        return whole ? "Put it on all 8 parts" : "Put it on part \(part)"
    }

    private func choose(_ t: NotebookTemplate?) { take(.one(t, part: part, all: whole)); dismiss() }

    // MARK: Parts of the page

    /// What just happened to a template, with the way back.
    @ViewBuilder private var message: some View {
        let blue = AppSection.home.color
        switch notice {
        case .hidden(let t)?:
            said("\u{201C}\(model.library.templateChoiceName(t))\u{201D} is hidden.", "template-said") {
                Button("Show it again") { model.change(named: "Show a template") { $0.setHidden(t, false) }; notice = nil }
                    .buttonStyle(SmallOutlineButtonStyle(tint: blue)).focusEffectDisabled().accessibilityIdentifier("template-show")
            }
        case .asking(let t)?:
            said("Remove \u{201C}\(model.library.templateChoiceName(t))\u{201D}?", "template-ask") {
                Button("Keep") { notice = nil }.buttonStyle(SmallOutlineButtonStyle(tint: blue)).focusEffectDisabled().accessibilityIdentifier("template-keep")
                Button("Remove") {
                    if case .own(let id) = t { model.change(named: "Remove a notebook template") { $0.removeOwnTemplate(id: id) } }
                    ticked.removeAll { $0 == t }; notice = nil
                }
                .buttonStyle(SmallOutlineButtonStyle(tint: AppSection.actions.color)).focusEffectDisabled().accessibilityIdentifier("template-remove-yes")
            }
        case .made(let name)?: said("\u{201C}\(name)\u{201D} is under \u{201C}Your own\u{201D}. Tap it to use it.", "template-said") { EmptyView() }
        case .wrong(let s)?: Text(s).font(.system(.subheadline, weight: .semibold)).foregroundStyle(AppSection.actions.color).accessibilityIdentifier("template-wrong")
        case nil: EmptyView()
        }
    }
    private func said<V: View>(_ s: String, _ id: String, @ViewBuilder _ buttons: () -> V) -> some View {
        HStack(spacing: 8) {
            Text(s).font(.system(.subheadline, weight: .semibold)).foregroundStyle(EDCLook.go).fixedSize(horizontal: false, vertical: true).accessibilityIdentifier(id)
            Spacer(minLength: 4)
            buttons()
        }
    }

    private func severalBar(_ blue: Color, _ library: Library) -> some View {
        let plan = several(ticked)
        return VStack(alignment: .leading, spacing: 6) {
            if ticked.isEmpty ? none : plan.anew || !plan.left.isEmpty {
                let left = plan.left.map(library.templateChoiceName).joined(separator: ", ")
                Text(ticked.isEmpty ? "Tap a template first." : (plan.anew ? "All 8 parts are taken: these take their place." : "") + (plan.left.isEmpty ? "" : "\(plan.anew ? " " : "")No room for \(left)."))
                    .font(.system(.footnote, weight: .semibold)).foregroundStyle(EDCLook.care).fixedSize(horizontal: false, vertical: true).accessibilityIdentifier("template-several-note")
            }
            Button {
                if ticked.isEmpty { none = true } else { take(.several(ticked)); dismiss() }
            } label: {
                Text(ticked.isEmpty ? "Put them on the free parts" : Self.onParts(plan.on)).font(.system(.body, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.8).foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: Metrics.tap).background(RoundedRectangle(cornerRadius: 12).fill(blue)).contentShape(Rectangle())
            }
            .buttonStyle(.plain).focusEffectDisabled().accessibilityIdentifier("template-several-put")
        }
        .padding(.horizontal, 16).padding(.vertical, 10).background(Theme.card)
        .overlay(alignment: .top) { Theme.line.frame(height: 1) }
    }
    /// "Put them on parts 2, 4 and 5"
    static func onParts(_ on: [Int]) -> String { "Put \(on.count == 1 ? "it" : "them") on \(names(on))" }
    static func names(_ on: [Int]) -> String {
        let n = on.sorted().map(String.init)
        return n.count == 8 ? "all 8 parts" : n.count == 1 ? "part \(n[0])" : "parts \(n.dropLast().joined(separator: ", ")) and \(n.last ?? "")"
    }

    private func grid<V: View>(@ViewBuilder _ what: () -> V) -> some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 104, maximum: 150), spacing: 10, alignment: .top)], alignment: .leading, spacing: 10, content: what)
    }

    private func free(_ blue: Color) -> some View {
        let on = part != 0 && holds(part) == nil
        return Button { choose(nil) } label: { face(nil, "Free to write on", NotebookFill(), "", blue, on: on) }
            .buttonStyle(.plain).focusEffectDisabled()
            .accessibilityLabel("Free to write on").accessibilityAddTraits(on ? .isSelected : []).accessibilityIdentifier("template-free")
    }

    private func tile(_ t: NotebookTemplate, _ library: Library, _ tint: Color, _ shelf: String, _ star: Bool) -> some View {
        let name = library.templateChoiceName(t), fill = TemplateLook.fill(t, library, big: big)
        let now = part == 0 ? nil : parts[part], on = ticking ? ticked.contains(t) : now == t || (now?.halves?.left == t && t.halves != nil)
        let from = shelf == "fav" || shelf == "last" ? "\(shelf)-" : ""
        return Button {
            if !ticking { choose(t) } else if let n = ticked.firstIndex(of: t) { ticked.remove(at: n) } else { ticked.append(t); none = false }
        } label: { face(t, name, fill, "\(name) \(fill.extras) \(fill.photos.count)", tint, on: on, number: ticked.firstIndex(of: t).map { $0 + 1 }) }
            .buttonStyle(.plain).focusEffectDisabled()
            .accessibilityLabel(name).accessibilityAddTraits(on ? .isSelected : []).accessibilityIdentifier("template-\(from)\(t.rawValue)")
            .contextMenu { menu(t, star, "template-menu") } preview: { preview(t, name, fill) }
            .overlay(alignment: .topTrailing) {
                Button { model.change(named: star ? "Take a favourite out" : "Make a favourite") { $0.setFavourite(t, !star) } } label: {
                    ZStack {
                        if star { SVGPath.path(EDCMark.star).applying(CGAffineTransform(scaleX: 20 / 24, y: 20 / 24)).fill(TemplateLook.star).frame(width: 20, height: 20) }
                        IconMark(path: EDCMark.star, size: 20).foregroundStyle(star ? TemplateLook.star : TemplateLook.starOff)
                    }
                    .padding(5).background(UnevenRoundedRectangle(bottomLeadingRadius: 10, topTrailingRadius: 6).fill(Color.white)).padding(on ? 3 : 1).contentShape(Rectangle())
                }
                .buttonStyle(.plain).focusEffectDisabled()
                .accessibilityLabel(star ? "\(name) is a favourite. Take it out" : "Make \(name) a favourite").accessibilityIdentifier("template-star-\(from)\(t.rawValue)")
            }
    }

    @ViewBuilder private func menu(_ t: NotebookTemplate, _ star: Bool, _ id: String) -> some View {
        if !ticking { Button(goesOn(t)) { choose(t) } }
        #if os(macOS)
        Button("See it large") { page = .large(t) }
        #endif
        Button(star ? "Take out of Favourites" : "Add to Favourites") { model.change(named: star ? "Take a favourite out" : "Make a favourite") { $0.setFavourite(t, !star) } }
        if case .own(let id) = t {
            Button("Change it") { if let o = model.library.ownTemplate(id: id) { page = .make(o) } }
            Button("Remove\u{2026}") { notice = .asking(t) }
        } else if !t.changeable.isEmpty {
            Button("Change it and keep it as your own") { page = .make(OwnTemplate(base: t.rawValue)) }
        }
        Button("Hide it") {
            if model.change(named: "Hide a template", { $0.setHidden(t, true) }) { notice = .hidden(t); ticked.removeAll { $0 == t } } else { notice = .wrong("Not hidden. Try again.") }
        }
    }

    private func preview(_ t: NotebookTemplate, _ name: String, _ fill: NotebookFill) -> some View {
        TemplatePages(template: t, fill: fill, pattern: pattern, part: goes(t)).frame(width: t.halves == nil ? 300 : 360).padding(8).background(Color.white)
    }

    private func face(_ t: NotebookTemplate?, _ name: String, _ fill: NotebookFill, _ key: String, _ tint: Color, on: Bool, number: Int? = nil) -> some View {
        VStack(spacing: 3) {
            TemplatePicture(template: t, pattern: pattern, fill: fill, key: key).equatable()
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(on ? tint : Theme.faint, lineWidth: on ? 3 : 1))
                .overlay(alignment: .topLeading) {
                    if let number { Text("\(number)").font(.system(.footnote, weight: .bold)).foregroundStyle(.white).frame(width: 24, height: 24).background(Circle().fill(EDCLook.goFill)).padding(4) }
                }
            Text(name).font(.system(.footnote, weight: on ? .bold : .regular)).foregroundStyle(on ? tint : Theme.ink)
                .lineLimit(2, reservesSpace: true).multilineTextAlignment(.center)
        }
        .contentShape(Rectangle())
    }
}

/// A template, small and darker than on paper; white by night too, as the paper is. One over two parts: both, side by side.
private struct TemplatePicture: View, Equatable {
    let template: NotebookTemplate?
    let pattern: NotebookPattern
    let fill: NotebookFill
    let key: String
    static func == (a: Self, b: Self) -> Bool { a.template == b.template && a.pattern == b.pattern && a.key == b.key }
    var body: some View {
        let whole = Notebook.pictureSize
        Canvas { ctx, size in
            let shown: [NotebookTemplate?] = template?.halves.map { [$0.left, $0.right] } ?? [template]
            let wide = size.width / CGFloat(shown.count), k = wide / whole.width, high = whole.height * k
            for (n, t) in shown.enumerated() {
                ctx.withCGContext { cg in
                    cg.translateBy(x: CGFloat(n) * wide, y: (size.height + high) / 2); cg.scaleBy(x: k, y: -k)
                    cg.clip(to: CGRect(origin: .zero, size: whole))
                    Notebook.drawPicture(t, pattern: pattern, fill: fill, in: cg)
                }
            }
        }
        .aspectRatio(whole.width / whole.height, contentMode: .fit)
        .background(Color.white)
    }
}

/// The whole page as it prints, or the two beside each other.
struct TemplatePages: View {
    let template: NotebookTemplate
    let fill: NotebookFill
    let pattern: NotebookPattern
    /// Its number on the page: the part it would go on.
    let part: Int
    var body: some View {
        let on = template.halves.map { [part: $0.left, part + 1: $0.right] } ?? [part: template]
        let ref = NotebookRef(id: "SHOW", number: 1, start: Today.local, size: .a4, pattern: pattern, icons: [])
        let sheet = NotebookSheet(fold: .booklet, ref: ref, parts: on, fill: fill)
        HStack(spacing: 0) {
            ForEach(on.keys.sorted(), id: \.self) { n in PartPicture(page: n, sheet: sheet, key: "\(n) \(template.rawValue) \(fill.extras) \(fill.photos.count)").equatable() }
        }
    }
}

/// One template large (4), before it is chosen; on the Mac, where there is no holding.
private struct TemplateLarge: View {
    let template: NotebookTemplate
    let name: String
    let fill: NotebookFill
    let pattern: NotebookPattern
    let part: Int
    let button: String
    let take: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let blue = AppSection.home.color
        VStack(spacing: 12) {
            HStack {
                Button("Back") { dismiss() }.buttonStyle(BarCancelStyle(tint: blue)).focusEffectDisabled().keyboardShortcut(.cancelAction).accessibilityIdentifier("template-large-back")
                Spacer()
                Text(name).font(.system(.headline)).foregroundStyle(blue).lineLimit(1)
                Spacer()
                Button(button) { dismiss(); DispatchQueue.main.async(execute: take) }.buttonStyle(HeaderButtonStyle(tint: blue)).focusEffectDisabled().keyboardShortcut(.defaultAction).accessibilityIdentifier("template-large-take")
            }
            TemplatePages(template: template, fill: fill, pattern: pattern, part: part).overlay(Rectangle().stroke(Theme.faint)).frame(maxHeight: 620)
        }
        .padding(16).background(Theme.bg.ignoresSafeArea())
        #if os(macOS)
        .frame(minWidth: 520, minHeight: 560)
        #endif
        .accessibilityElement(children: .contain).accessibilityIdentifier("template-large")
    }
}

/// His order of the groups (10), and the hidden ones back (9).
struct TemplateArrange: View {
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    @State private var groups: [NotebookTemplate.Group] = []
    @State private var opened: [NotebookTemplate.Group] = []
    @State private var back: Set<NotebookTemplate> = []
    @State private var problem = ""
    @State private var carried: ReorderDrag?
    @State private var heights: [String: CGFloat] = [:]

    var body: some View {
        let blue = AppSection.home.color, library = model.library
        let hidden = library.hiddenTemplates().filter(library.has).sorted { library.templateChoiceName($0) < library.templateChoiceName($1) }
        VStack(spacing: 0) {
            HStack {
                Button("Cancel") { dismiss() }.buttonStyle(BarCancelStyle(tint: blue)).focusEffectDisabled().keyboardShortcut(.cancelAction).accessibilityIdentifier("arrange-cancel")
                Spacer()
                Text("Arrange").font(.system(.headline)).foregroundStyle(blue)
                Spacer()
                Button("Save", action: save).buttonStyle(HeaderButtonStyle(tint: blue)).focusEffectDisabled().commandS(save).accessibilityIdentifier("arrange-save")
            }
            .padding(16)
            ScrollView {
                VStack(alignment: .leading, spacing: 4) {
                    if !problem.isEmpty { Text(problem).font(.system(.subheadline, weight: .semibold)).foregroundStyle(AppSection.actions.color) }
                    Text("The groups").font(.system(.headline)).foregroundStyle(blue)
                    Text("Hold the lines beside a name and drag it up or down.").font(.system(.footnote)).foregroundStyle(Theme.muted)
                    ForEach(groups) { g in row(g) }
                    Text("Hidden templates").font(.system(.headline)).foregroundStyle(blue).padding(.top, 10)
                    if hidden.isEmpty { Text("None.").font(.system(.callout)).foregroundStyle(Theme.muted).accessibilityIdentifier("arrange-none") }
                    ForEach(hidden) { t in
                        HStack(spacing: 8) {
                            Text(library.templateChoiceName(t)).font(.system(.body)).foregroundStyle(TemplateLook.tint(t.group)).lineLimit(2)
                            Spacer(minLength: 8)
                            if back.contains(t) { Text("Shown again").font(.system(.footnote, weight: .semibold)).foregroundStyle(EDCLook.go) }
                            Button(back.contains(t) ? "Hide" : "Show again") { if back.contains(t) { back.remove(t) } else { back.insert(t) } }
                                .buttonStyle(SmallOutlineButtonStyle(tint: blue)).focusEffectDisabled().accessibilityLabel("\(back.contains(t) ? "Hide" : "Show again"): \(library.templateChoiceName(t))").accessibilityIdentifier("arrange-show-\(t.rawValue)")
                        }
                        .frame(minHeight: Metrics.tap)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 16).padding(.bottom, 24)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .onAppear { if groups.isEmpty { groups = library.templateGroups(); opened = groups } }
        .asksBeforeDiscarding(groups != opened || !back.isEmpty) { dismiss() }
        #if os(macOS)
        .frame(minWidth: 440, minHeight: 620)
        #endif
        .accessibilityElement(children: .contain).accessibilityIdentifier("arrange-page")
    }

    private func row(_ g: NotebookTemplate.Group) -> some View {
        HStack(spacing: 6) {
            ReorderGrip(id: "arrange-grip-\(g.rawValue)", label: "Move \(g.rawValue)", key: g.id, step: (heights[g.id] ?? Metrics.tap) + 4, drag: $carried, canMove: { can(g, $0) }, move: { move(g, $0) }, tint: TemplateLook.tint(g))
                .padding(.leading, -8)
            Text(g.rawValue).font(.system(.body, weight: .semibold)).foregroundStyle(TemplateLook.tint(g)).accessibilityIdentifier("arrange-\(groups.firstIndex(of: g) ?? 0)")
            Spacer(minLength: 0)
            if ReorderArrows.shown {
                EDCEditScreen.arrow("M6 14l6-6 6 6", "Move \(g.rawValue) up", on: can(g, -1)) { move(g, -1) }.accessibilityIdentifier("arrange-up-\(g.rawValue)")
                EDCEditScreen.arrow("M6 10l6 6 6-6", "Move \(g.rawValue) down", on: can(g, 1)) { move(g, 1) }
            }
        }
        .frame(minHeight: Metrics.tap)
        .reorderStep(g.id, into: $heights)
        .reorderLift(carried, key: g.id, tint: TemplateLook.tint(g))
    }
    private func can(_ g: NotebookTemplate.Group, _ by: Int) -> Bool { groups.firstIndex(of: g).map { groups.indices.contains($0 + by) } ?? false }
    private func move(_ g: NotebookTemplate.Group, _ by: Int) { if can(g, by), let n = groups.firstIndex(of: g) { groups.swapAt(n, n + by) } }

    private func save() {
        guard groups != opened || !back.isEmpty else { dismiss(); return }
        let ok = model.change(named: "Arrange the notebook templates") { lib in
            if groups != opened { lib.setTemplateGroups(groups) }
            for t in back { lib.setHidden(t, false) }
        }
        if ok { dismiss() } else { problem = "Not saved. Try again." }
    }
}

/// One part of the next notebook as it prints. Drawn again only when `key` changes.
struct PartPicture: View, Equatable {
    let page: Int
    let sheet: NotebookSheet
    let key: String
    static func == (a: Self, b: Self) -> Bool { a.page == b.page && a.key == b.key }
    var body: some View {
        Canvas { ctx, size in
            let k = size.width / Notebook.part.width
            ctx.withCGContext { cg in
                cg.translateBy(x: 0, y: size.height); cg.scaleBy(x: k, y: -k)
                Notebook.drawPage(page, sheet, in: cg)
            }
        }
        .aspectRatio(Notebook.part.width / Notebook.part.height, contentMode: .fit)
        .background(Color.white)
    }
}
