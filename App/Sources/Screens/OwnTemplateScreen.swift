import SwiftUI
import Vision
import CoreImage
import CoreImage.CIFilterBuiltins
import PackingCore
import PackingLibrary

// A notebook template of his own (0.149, his picks 6, 7 and 8 of 31 Dec 2026): sections he puts together, a ready one with
// his words, or a form from a photo. The page beside it shows what prints, while he types.

struct OwnTemplateScreen: View {
    let opened: OwnTemplate
    let pattern: NotebookPattern
    /// Its name, once it is saved.
    let done: (String) -> Void
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    /// "" = his own sections, "photo", or a ready one.
    @State private var from = ""
    @State private var name = ""
    @State private var rows: [Row] = []
    /// His words for the ready ones, by template, so changing his mind loses nothing.
    @State private var words: [String: [String: String]] = [:]
    @State private var lines: [String: [String: String]] = [:]
    @State private var photo: Data?
    @State private var picture: CGImage?
    @State private var working = false
    @State private var problem = ""
    @State private var began: Typed?
    @State private var carried: ReorderDrag?
    @State private var heights: [String: CGFloat] = [:]
    @FocusState private var naming: Bool

    struct Row: Identifiable, Equatable { let id = UUID().uuidString; var block: OwnBlock, text: String }
    private struct Typed: Equatable { let from: String, name: String, rows: [Row], words: [String: [String: String]], lines: [String: [String: String]], photo: Data? }
    private static let photoKey = "photo"
    private var typed: Typed { Typed(from: from, name: name, rows: rows, words: words, lines: lines, photo: photo) }
    private var tint: Color { TemplateLook.tint(.mine) }

    /// Only the ready ones with words or lines of their own.
    private static let ready: [(value: String, label: String)] = NotebookTemplate.Group.allCases.flatMap(\.templates).filter { !$0.changeable.isEmpty }
        .map { (value: $0.rawValue, label: $0.title) }.sorted { $0.label < $1.label }

    var body: some View {
        let draft = draft
        VStack(spacing: 0) {
            HStack {
                Button("Cancel") { dismiss() }.buttonStyle(BarCancelStyle(tint: tint)).focusEffectDisabled().pageKey(.cancelAction).accessibilityIdentifier("own-cancel")
                Spacer()
                Text(opened.id.isEmpty ? "Your own template" : "Change \(opened.name)").font(.system(.headline)).foregroundStyle(tint).lineLimit(1).minimumScaleFactor(0.8)
                Spacer()
                Button("Save", action: save).buttonStyle(HeaderButtonStyle(tint: tint)).focusEffectDisabled().commandS(save).accessibilityIdentifier("own-save")
            }
            .padding(16)
            KeyboardAwayScroll {
                VStack(alignment: .leading, spacing: 10) {
                    if !problem.isEmpty {
                        Text(problem).font(.system(.subheadline, weight: .semibold)).foregroundStyle(AppSection.actions.color).fixedSize(horizontal: false, vertical: true).accessibilityIdentifier("own-problem")
                    }
                    HStack(spacing: 8) {
                        Text("Its name").font(.system(.callout)).foregroundStyle(Theme.ink).frame(width: 84, alignment: .leading)
                        TextField("Garden", text: $name).focused($naming).textFieldStyle(.seen).font(.system(.body))
                            .onChange(of: name) { _, v in problem = ""; if v.count > OwnTemplate.longest { name = String(v.prefix(OwnTemplate.longest)) } }
                            .accessibilityIdentifier("own-name")
                    }
                    DropDown(title: "Made from", heading: .beside, options: [(value: Self.photoKey, label: "A photo or a form")] + Self.ready, selected: from, id: "own-from", tint: tint, blank: "My own sections") { from = $0; problem = "" }
                    HStack { Spacer(); preview(draft); Spacer() }
                    if from.isEmpty { sections } else if from == Self.photoKey { photoPart } else { readyPart }
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 16).padding(.bottom, 24)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .onAppear(perform: start)
        .asksBeforeDiscarding(began != nil && typed != began) { dismiss() }
        #if os(macOS)
        .frame(minWidth: 560, minHeight: 680)
        #endif
        .holdsPageKeys().accessibilityElement(children: .contain).accessibilityIdentifier("own-page")
    }

    private func preview(_ draft: OwnTemplate) -> some View {
        var fill = NotebookFill(); fill.extras.own["new"] = draft
        if let picture { fill.photos["new"] = picture }
        let ref = NotebookRef(id: "SHOW", number: 1, start: Today.local, size: .a4, pattern: pattern, icons: [])
        return PartPicture(page: 2, sheet: NotebookSheet(fold: .booklet, ref: ref, parts: [2: .own("new")], fill: fill), key: "\(draft) \(photo?.count ?? 0) \(picture == nil)").equatable()
            .frame(width: 190).overlay(Rectangle().stroke(Theme.faint)).accessibilityLabel("How it prints").accessibilityIdentifier("own-preview")
    }

    // MARK: His own sections (6)

    @ViewBuilder private var sections: some View {
        ForEach(Array(rows.enumerated()), id: \.element.id) { n, r in section(n, r) }
        if rows.count < OwnTemplate.mostBlocks {
            Button(rows.isEmpty ? "Add the first section" : "Add a section") { rows.append(Row(block: OwnBlock(.ticks), text: "")); problem = "" }
                .buttonStyle(HeaderButtonStyle(tint: tint, filled: rows.isEmpty)).focusEffectDisabled().accessibilityIdentifier("own-add")
        } else { note("Six sections are the most a page can hold.") }
    }

    private func section(_ n: Int, _ r: Row) -> some View {
        let kind = r.block.kind
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 4) {
                if rows.count > 1 {
                    ReorderGrip(id: "own-grip-\(n)", label: "Move section \(n + 1)", key: r.id, step: (heights[r.id] ?? 200) + 10, drag: $carried, canMove: { can(r.id, $0) }, move: { move(r.id, $0) }, tint: tint).padding(.leading, -8)
                }
                Text("Section \(n + 1)").font(.system(.subheadline, weight: .semibold)).foregroundStyle(tint)
                Spacer(minLength: 4)
                if ReorderArrows.shown, rows.count > 1 {
                    EDCEditScreen.arrow("M6 14l6-6 6 6", "Move up", on: can(r.id, -1)) { move(r.id, -1) }
                    EDCEditScreen.arrow("M6 10l6 6 6-6", "Move down", on: can(r.id, 1)) { move(r.id, 1) }
                }
                Button("Remove") { rows.removeAll { $0.id == r.id } }
                    .buttonStyle(SmallOutlineButtonStyle(tint: AppSection.actions.color)).focusEffectDisabled().accessibilityLabel("Remove section \(n + 1)").accessibilityIdentifier("own-remove-\(n)")
            }
            DropDown(title: "With", heading: .beside, options: OwnBlock.Kind.allCases.map { ($0.rawValue, $0.title) }, selected: kind.rawValue, id: DropDownIds(stringLiteral: "own-kind-\(n)"), tint: tint) { v in
                change(r.id) { $0.block.kind = OwnBlock.Kind(rawValue: v) ?? .lines }
            }
            HStack(spacing: 8) {
                Text("Heading").font(.system(.callout)).foregroundStyle(Theme.ink).frame(width: 84, alignment: .leading)
                TextField("none", text: bind(r.id, \.block.heading, "")).textFieldStyle(.seen).font(.system(.callout)).accessibilityIdentifier("own-heading-\(n)")
            }
            if let asks = kind.asks {
                Text("\(asks), one on each line. Leave it empty to write by hand.").font(.system(.footnote)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
                box(bind(r.id, \.text, ""), "own-words-\(n)")
                let typed = Self.each(r.text).filter { !jsTrim($0).isEmpty }.count
                if kind == .columns || kind == .boxes, typed > kind.most { Text("Only the first \(kind.most) print.").font(.system(.footnote, weight: .semibold)).foregroundStyle(EDCLook.care).accessibilityIdentifier("own-most-\(n)") }
            }
            if rows.count > 1 {
                HStack(spacing: 8) {
                    Text("Its size").font(.system(.callout)).foregroundStyle(Theme.ink).frame(width: 84, alignment: .leading)
                    Picker("Its size", selection: bind(r.id, \.block.size, 2)) { Text("Small").tag(1); Text("Middle").tag(2); Text("Large").tag(3) }
                        .pickerStyle(.segmented).labelsHidden().accessibilityIdentifier("own-size-\(n)")
                }
            }
        }
        .padding(10).background(RoundedRectangle(cornerRadius: 12).fill(Theme.card)).overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: 1))
        .reorderStep(r.id, into: $heights)
        .reorderLift(carried, key: r.id, tint: tint)
    }

    private func change(_ id: String, _ what: (inout Row) -> Void) { if let n = rows.firstIndex(where: { $0.id == id }) { what(&rows[n]) } }
    private func bind<V>(_ id: String, _ part: WritableKeyPath<Row, V>, _ none: V) -> Binding<V> {
        Binding(get: { rows.first { $0.id == id }?[keyPath: part] ?? none }, set: { v in problem = ""; change(id) { $0[keyPath: part] = v } })
    }
    private func can(_ id: String, _ by: Int) -> Bool { rows.firstIndex { $0.id == id }.map { rows.indices.contains($0 + by) } ?? false }
    private func move(_ id: String, _ by: Int) { if can(id, by), let n = rows.firstIndex(where: { $0.id == id }) { rows.swapAt(n, n + by) } }

    // MARK: A ready one with his words (7)

    @ViewBuilder private var readyPart: some View {
        let all = NotebookTemplate(rawValue: from)?.changeable ?? []
        note("Write your own words over the printed ones. Empty: the word is left away.")
        ForEach(Array(all.enumerated()), id: \.element.id) { n, w in
            VStack(alignment: .leading, spacing: 6) {
                if w.printed {
                    HStack(spacing: 8) {
                        Text(w.word).font(.system(.callout)).foregroundStyle(Theme.ink).frame(width: 96, alignment: .leading).lineLimit(2)
                        TextField("left away", text: Binding(get: { words[from]?[w.word] ?? w.word }, set: { words[from, default: [:]][w.word] = $0 == w.word ? nil : $0 }))
                            .textFieldStyle(.seen).font(.system(.callout)).accessibilityLabel(w.word).accessibilityIdentifier("own-word-\(n)")
                    }
                }
                if w.rows > 0 {
                    Text(w.printed ? "On the \(w.rows) lines under it, one each" : "On the \(w.rows) lines, one each").font(.system(.footnote)).foregroundStyle(Theme.muted)
                    box(Binding(get: { lines[from]?[w.word] ?? "" }, set: { lines[from, default: [:]][w.word] = $0.isEmpty ? nil : $0 }), "own-lines-\(n)")
                }
            }
        }
    }

    // MARK: From a photo (8)

    @ViewBuilder private var photoPart: some View {
        PhotoTakers(id: "own-photo", testTitle: "Photo of a form", tint: tint) { jpeg in
            guard let jpeg else { problem = "That is no picture the app can read."; return }
            problem = ""; working = true
            Task {
                let made = await Task.detached(priority: .userInitiated) { FormPhoto.page(jpeg) }.value
                working = false
                guard let made, let image = CGImageSourceCreateWithData(made as CFData, nil).flatMap({ CGImageSourceCreateImageAtIndex($0, 0, nil) }) else { problem = "That picture could not be made into a page."; return }
                photo = made; picture = image
            }
        }
        if picture == nil, !opened.photo.isEmpty { note("Its photo is not on this \(SyncCard.device) yet. It comes with iCloud; you can change the name meanwhile.") }
        if working { Text("Making the page\u{2026}").font(.system(.callout)).foregroundStyle(tint) }
        note("The app finds the paper, straightens it and prints it in grey. What you write on such a page is kept as a picture; the search does not read it.")
    }

    private func box(_ text: Binding<String>, _ id: String) -> some View {
        TextEditor(text: text).font(.system(.callout)).scrollContentBackground(.hidden).frame(height: 84).modifier(SeenBox()).accessibilityIdentifier(id)
    }
    private func note(_ s: String) -> some View { Text(s).font(.system(.footnote)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true) }

    // MARK: Opening and saving

    private func start() {
        guard began == nil else { return }
        let o = opened
        name = o.name
        from = o.photo.isEmpty ? o.base : Self.photoKey
        rows = o.blocks.map { Row(block: $0, text: $0.words.joined(separator: "\n")) }
        if !o.base.isEmpty { words[o.base] = o.words; lines[o.base] = o.lines.mapValues { $0.joined(separator: "\n") } }
        picture = OwnPhoto.image(o.photo, model.library)
        began = typed
    }

    private static func each(_ s: String) -> [String] { s.components(separatedBy: .newlines) }

    /// As it prints now: only what belongs to the way it is made.
    private var draft: OwnTemplate {
        var o = OwnTemplate(id: opened.id, name: name.isEmpty ? "Its name" : name)
        if from.isEmpty { o.blocks = rows.map { var b = $0.block; b.words = Self.each($0.text); return b } }
        else if from == Self.photoKey { o.photo = opened.photo.isEmpty ? (picture == nil ? "" : "new") : opened.photo }
        else { o.base = from; o.words = words[from] ?? [:]; o.lines = (lines[from] ?? [:]).mapValues(Self.each) }
        return o
    }

    private func save() {
        guard !working else { return }
        var o = draft
        o.name = name
        if from == Self.photoKey {
            if picture == nil, opened.photo.isEmpty { problem = "Take or choose a photo first."; return }
            if photo != nil { o.photo = opened.photo }
        }
        let wrong = model.library.wrong(with: o, photo: photo != nil && from == Self.photoKey)
        if !wrong.isEmpty { problem = wrong; if jsTrim(name).isEmpty { naming = true }; return }
        if opened.id.isEmpty == false, typed == began { dismiss(); return }
        var id: String?
        let kept = model.change(named: opened.id.isEmpty ? "Make a notebook template" : "Change a notebook template") { id = $0.saveOwnTemplate(o, photo: from == Self.photoKey ? photo : nil) }
        guard kept, id != nil else { problem = "Not saved. Try again."; return }
        done(String(jsTrim(name).prefix(OwnTemplate.longest))); dismiss()
    }
}

/// The paper in a photo: found, straightened, its shadows evened out, in grey.
enum FormPhoto {
    static func page(_ jpeg: Data) -> Data? {
        guard let source = CIImage(data: jpeg, options: [.applyOrientationProperty: true]) else { return nil }
        var page = source
        let ask = VNDetectDocumentSegmentationRequest()
        try? VNImageRequestHandler(ciImage: source).perform([ask])
        if let r = ask.results?.first, r.confidence > 0.6 {
            let e = source.extent
            func at(_ p: CGPoint) -> CGPoint { CGPoint(x: e.minX + p.x * e.width, y: e.minY + p.y * e.height) }
            let f = CIFilter.perspectiveCorrection()
            f.inputImage = source; f.topLeft = at(r.topLeft); f.topRight = at(r.topRight); f.bottomLeft = at(r.bottomLeft); f.bottomRight = at(r.bottomRight)
            if let out = f.outputImage, out.extent.width > 60, out.extent.height > 60 { page = out }
        }
        let clean = CIFilter.documentEnhancer(); clean.inputImage = page; clean.amount = 1
        let grey = CIFilter.colorControls(); grey.inputImage = clean.outputImage ?? page; grey.saturation = 0
        guard var out = grey.outputImage, !out.extent.isInfinite, !out.extent.isEmpty else { return nil }
        let k = min(1, 1400 / max(out.extent.width, out.extent.height))
        out = out.transformed(by: CGAffineTransform(scaleX: k, y: k))
        return CIContext().createCGImage(out, from: out.extent.integral).flatMap(JPEG.encode)
    }
}
