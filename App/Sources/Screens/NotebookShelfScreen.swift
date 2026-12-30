import SwiftUI
import PackingLibrary
import ImageIO

// The shelf (0.139): the scanned notebook pages, to look through, search, share and remove. Files on this
// device (`NotebookShelf` says why).

enum ShelfLook {
    static let tint = Color(light: 0x8a5a2b, dark: 0xd9a870)
    static let fill = Color(hex: 0x8a5a2b)
    /// Three books on a board.
    static let mark = "M3.5 19.5h17 M5.5 19.5V6h3.5v13.5 M9 19.5V8.5h3.5v11 M13.6 9.2l3.3-1 3.3 11.3"
}

enum ShelfKeeper {
    static let shelf: NotebookShelf = {
        if AMSPackingApp.testing {
            let f = FileManager.default.temporaryDirectory.appendingPathComponent("notebook-shelf")
            try? FileManager.default.removeItem(at: f)                  // each test begins with an empty shelf
            return NotebookShelf(folder: f)
        }
        return NotebookShelf(folder: URL.applicationSupportDirectory.appending(path: "AMS Packing/Notebook pages"))
    }()

    /// 2000 pixels the long way: every stroke is there, in about 0.2 to 0.6 MB a page.
    static func jpeg(_ i: CGImage) -> Data? { small(i, 2000).flatMap(JPEG.encode) }

    static func small(_ i: CGImage, _ side: CGFloat) -> CGImage? {
        let k = min(1, side / CGFloat(max(i.width, i.height)))
        guard k < 1 else { return i }
        guard let ctx = CGContext(data: nil, width: Int(CGFloat(i.width) * k), height: Int(CGFloat(i.height) * k), bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
        ctx.interpolationQuality = .high
        ctx.draw(i, in: CGRect(x: 0, y: 0, width: ctx.width, height: ctx.height))
        return ctx.makeImage()
    }

    static func image(_ id: String, side: Int) -> CGImage? {
        guard let s = CGImageSourceCreateWithURL(shelf.picture(id) as CFURL, nil) else { return nil }
        return CGImageSourceCreateThumbnailAtIndex(s, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: side,
                                                         kCGImageSourceCreateThumbnailWithTransform: true] as CFDictionary)
    }

    static func stamp(_ d: Date, _ format: String = "d MMM yyyy, HH:mm") -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = format; return f.string(from: d)
    }

    /// A copy with a name that says what it is, for Share.
    static func copy(_ p: ShelfPage) -> URL? {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("shelf-\(p.id)")
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appendingPathComponent("\(Notebook.pageName(number: p.lost ? nil : p.ref?.number, page: p.lost ? 0 : p.page, stamp: stamp(p.at, "d MMM yyyy HH.mm"))).jpg")
        if FileManager.default.fileExists(atPath: url.path) { return url }
        return (try? FileManager.default.copyItem(at: shelf.picture(p.id), to: url)) == nil ? nil : url
    }
}

/// Reads the handwriting of pages not read yet, one after the other, on this device.
@MainActor final class ShelfReader: ObservableObject {
    static let shared = ShelfReader()
    @Published private(set) var reading = false
    /// Goes up when a page has been read: the shelf looks again.
    @Published private(set) var done = 0
    /// Pages tried without success; tried again when the shelf opens.
    @Published private(set) var failed = Set<String>()
    private var again = false
    /// What the pages were printed as, by notebook: their printed words are no handwriting.
    private var printed: [String: PrintedNotebook] = [:]

    func readNew(_ library: Library) {
        printed = Dictionary(library.printedNotebooks().map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        guard !reading else { again = true; return }
        reading = true
        Task {
            var tried = Set<String>()
            repeat {
                again = false
                let new = ((try? ShelfKeeper.shelf.pages()) ?? []).filter { $0.words == nil && !tried.contains($0.id) }
                for p in new {
                    tried.insert(p.id)
                    let book = p.ref.flatMap { printed[$0.id] }, template = book?.parts[p.page], fill = NotebookFill(language: book?.language ?? "es"), events = book?.events ?? []
                    // Not read now: it stays "not read yet" and is tried again when the shelf opens.
                    let words = await Task.detached(priority: .utility) { ShelfKeeper.image(p.id, side: 2000).flatMap { Notebook.handwriting($0, number: p.page, ref: p.ref, template: template, fill: fill, events: events) } }.value
                    if let words, (try? ShelfKeeper.shelf.setWords(p.id, words)) != nil { failed.remove(p.id); done += 1 } else { failed.insert(p.id) }
                }
            } while again
            reading = false
        }
    }
}

struct ShelfScreen: View {
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var reader = ShelfReader.shared
    @AppStorage("ams.notebook.shelf.by") private var by = "notebook"
    @State private var pages: [ShelfPage] = []
    @State private var problem = ""
    @State private var query = ""
    @State private var folder = ""
    @State private var open: Look?

    struct Look: Identifiable { let id: String; let pages: [ShelfPage] }
    private struct Part: Identifiable { let id: String; let title: String; let pages: [ShelfPage] }

    var body: some View {
        let folders = folderList, here = pages.filter { folder.isEmpty || $0.folders[folder] != nil }
        let found = NotebookShelf.find(query, in: here, names: Dictionary(folders.map { ($0.value, $0.label) }, uniquingKeysWith: { a, _ in a }))
        // Without a language to read in, the foot of the page says so.
        let unread = query.isEmpty || Self.languages.isEmpty ? nil : NotebookShelf.notRead(here, failed: reader.failed)
        let parts = parts(found)
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                IconMark(path: ShelfLook.mark, size: 28).foregroundStyle(ShelfLook.tint)
                Text("Notebook shelf").font(.system(.title2, weight: .bold)).foregroundStyle(ShelfLook.tint).lineLimit(1).minimumScaleFactor(0.8)
                Spacer()
                Button("Done") { dismiss() }
                    .buttonStyle(HeaderButtonStyle(tint: ShelfLook.fill)).focusEffectDisabled()
                    .keyboardShortcut(.cancelAction).commandS { dismiss() }
                    .accessibilityIdentifier("shelf-done")
            }
            .padding(16)
            if !problem.isEmpty {
                Text(problem).font(.system(.subheadline, weight: .semibold)).foregroundStyle(AppSection.actions.color)
                    .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 16).padding(.bottom, 8).accessibilityIdentifier("shelf-problem")
            }
            KeyboardAwayScroll {
                VStack(alignment: .leading, spacing: 10) {
                    if pages.isEmpty, problem.isEmpty {
                        Text("No pages yet. Scan a page of a notebook and it is kept here.").font(.system(.callout)).foregroundStyle(Theme.ink)
                            .fixedSize(horizontal: false, vertical: true).accessibilityIdentifier("shelf-empty")
                    } else if !pages.isEmpty {
                        TextField("Search your handwriting", text: $query).textFieldStyle(.plain)
                            .font(.system(.body)).foregroundStyle(Theme.ink).autocorrectionDisabled()
                            .clearButton($query, id: "shelf-search")
                            .padding(.horizontal, 10).frame(minHeight: Metrics.tap)
                            .background(RoundedRectangle(cornerRadius: 10).fill(Theme.card))
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.line, lineWidth: 1))
                        Picker("Show", selection: $by) {
                            Text("By notebook").tag("notebook")
                            Text("By date").tag("date")
                        }
                        .pickerStyle(.segmented).labelsHidden().accessibilityIdentifier("shelf-by")
                        if !folders.isEmpty {
                            DropDown(title: "Folder", heading: .beside, options: folders, selected: folder, id: "shelf-folder", tint: ShelfLook.tint, blank: "All pages") { folder = $0 }
                        }
                        if found.isEmpty {
                            Text(query.isEmpty ? "No page in this folder." : "Nothing found. \(unread.map { $0 + " " } ?? "")Handwriting is not always read right: look through the pages too.")
                                .font(.system(.callout)).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true).accessibilityIdentifier("shelf-none")
                        }
                    }
                    ForEach(parts) { part in
                        Text(part.title).font(.system(.headline)).foregroundStyle(ShelfLook.tint)
                            .fixedSize(horizontal: false, vertical: true).padding(.top, 4)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 92, maximum: 130), spacing: 10)], alignment: .leading, spacing: 10) {
                            ForEach(part.pages) { p in
                                Button { open = Look(id: p.id, pages: parts.flatMap(\.pages)) } label: { ShelfTile(page: p, byDate: by == "date") }
                                    .buttonStyle(.plain).focusEffectDisabled()
                                    .accessibilityIdentifier("shelf-page-\(found.firstIndex { $0.id == p.id } ?? 0)")
                            }
                        }
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        if !found.isEmpty, let unread { Text(unread).foregroundStyle(Theme.ink).accessibilityIdentifier("shelf-unread") }
                        if reader.reading { Text("Reading the handwriting\u{2026}") }
                        Text("Kept on this \(SyncCard.device) only: not on your other devices, and not in Packing\u{2019}s backup file. \(Self.gone)")
                        Text(reads)
                    }
                    .font(.system(.footnote)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 6)
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .onAppear { load(); ShelfReader.shared.readNew(model.library) }
        .onChange(of: reader.done) { load() }
        #if os(iOS)
        .fullScreenCover(item: $open, onDismiss: load) { ShelfPageScreen(pages: $0.pages, at: $0.id).environmentObject(model) }
        #else
        .sheet(item: $open, onDismiss: load) { ShelfPageScreen(pages: $0.pages, at: $0.id).environmentObject(model) }
        .frame(minWidth: 560, minHeight: 640)
        #endif
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("shelf-screen")
    }

    #if os(macOS)
    private static let gone = "Removing the app leaves them on this Mac."
    #else
    private static let gone = "Removing the app removes them."
    #endif
    private static let languages = Notebook.languages()
    private var reads: String {
        let what = Self.languages.isEmpty ? "This \(SyncCard.device) cannot read handwriting: the search finds folders and notebook numbers only."
            : Self.languages.contains("sv-SE") ? "Your handwriting is read on this \(SyncCard.device), in English and Swedish, and never sent anywhere."
            : "Your handwriting is read on this \(SyncCard.device), in English only, and never sent anywhere."
        return Self.languages.isEmpty ? what : what + " It is not always read right."
    }

    private func load() {
        do {
            pages = try ShelfKeeper.shelf.pages(); problem = ""
            if !folder.isEmpty, !pages.contains(where: { $0.folders[folder] != nil }) { folder = "" }
        } catch { problem = "The shelf cannot be read now: \(error.localizedDescription) Your pages are not gone; try again." }
    }

    /// The folders with pages in them, as his icons are called now, else as they were.
    private var folderList: [(value: String, label: String)] {
        var names: [String: String] = [:]
        for p in pages.reversed() { names.merge(p.folders) { _, new in new } }
        return names.map { (value: $0.key, label: model.library.notebookIcon(id: $0.key)?.name ?? $0.value) }.sorted { ($0.label.lowercased(), $0.value) < ($1.label.lowercased(), $1.value) }
    }

    private func parts(_ found: [ShelfPage]) -> [Part] {
        if by == "date" {
            return Dictionary(grouping: found) { ShelfKeeper.stamp($0.at, "yyyy-MM-dd") }.sorted { $0.key > $1.key }
                .map { Part(id: $0.key, title: ShelfKeeper.stamp($0.value[0].at, "EEE d MMM yyyy"), pages: $0.value) }
        }
        let known = model.library.printedNotebooks()
        let onShelf = Set(pages.compactMap(\.ref))
        return NotebookShelf.byNotebook(found).map { g in
            if g.lost { return Part(id: g.id, title: "Its number could not be read", pages: g.pages) }
            guard let r = g.ref else { return Part(id: g.id, title: "Printed before notebooks had numbers", pages: g.pages) }
            var title = "Notebook \(r.number) \u{00B7} \(Notebook.day(r.start))"
            // Two devices printed the same number before they had synced: where each came from tells them apart.
            if known.contains(where: { $0.ref.number == r.number && $0.id != r.id }) || onShelf.contains(where: { $0.number == r.number && $0.id != r.id }) {
                title += known.first { $0.id == r.id }.map { " \u{00B7} printed on the \($0.device)" } ?? " \u{00B7} printed on another device"
            }
            return Part(id: g.id, title: title, pages: g.pages)
        }
    }
}

private struct ShelfTile: View {
    let page: ShelfPage
    let byDate: Bool
    @State private var image: CGImage?
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Color.white.aspectRatio(Notebook.part.width / Notebook.part.height, contentMode: .fit)
                .overlay { if let image { Image(decorative: image, scale: 1).resizable().scaledToFit() } }
                .overlay(Rectangle().stroke(Theme.faint, lineWidth: 1))
            Text(page.lost ? "No number" : byDate ? page.ref.map { "\($0.number), page \(page.page)" } ?? "Page \(page.page)" : "Page \(page.page)")
                .font(.system(.footnote, weight: .semibold)).foregroundStyle(Theme.ink)
            Text(byDate ? ShelfKeeper.stamp(page.at, "HH:mm") : ShelfKeeper.stamp(page.at, "d MMM yyyy")).font(.system(.caption)).foregroundStyle(Theme.muted)
        }
        .lineLimit(1).contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(page.lost ? "Its number could not be read" : "\(page.ref.map { "Notebook \($0.number), " } ?? "")page \(page.page)"), \(ShelfKeeper.stamp(page.at))")
        .task(id: page.id) {
            let id = page.id
            image = await Task.detached { ShelfKeeper.image(id, side: 400) }.value
        }
    }
}

/// One page over the whole screen; the next and the one before by a swipe, or by the arrows.
struct ShelfPageScreen: View {
    @State var pages: [ShelfPage]
    @State var at: String
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    @State private var asking = false
    @State private var problem = ""

    private var n: Int { pages.firstIndex { $0.id == at } ?? 0 }

    var body: some View {
        let p = pages.indices.contains(n) ? pages[n] : nil
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(p.map { p in p.lost ? "Its number could not be read" : p.ref.map { "Notebook \($0.number), page \(p.page)" } ?? "Page \(p.page)" } ?? "").font(.system(.headline)).foregroundStyle(Theme.ink)
                        .accessibilityIdentifier("shelf-page-title")
                    Text(p.map { "Scanned \(ShelfKeeper.stamp($0.at))" } ?? "").font(.system(.footnote)).foregroundStyle(Theme.muted)
                }
                .lineLimit(1).minimumScaleFactor(0.8)
                Spacer(minLength: 4)
                Button("Done") { dismiss() }
                    .buttonStyle(HeaderButtonStyle(tint: ShelfLook.fill)).focusEffectDisabled()
                    .keyboardShortcut(.cancelAction).commandS { dismiss() }.accessibilityIdentifier("shelf-page-done")
            }
            .padding(.horizontal, 16).padding(.vertical, 10)
            #if os(iOS)
            // Only this page and the ones beside it hold their picture.
            let near = Set((n - 1...n + 1).filter(pages.indices.contains).map { pages[$0].id })
            TabView(selection: $at) { ForEach(pages) { ShelfPicture(id: $0.id, near: near.contains($0.id)).tag($0.id) } }
                .tabViewStyle(.page(indexDisplayMode: .never))
            #else
            ShelfPicture(id: at).id(at)
            #endif
            if let p {
                VStack(alignment: .leading, spacing: 8) {
                    if !p.folders.isEmpty {
                        Text("In \(p.folders.map { model.library.notebookIcon(id: $0.key)?.name ?? $0.value }.sorted().joined(separator: ", "))")
                            .font(.system(.footnote, weight: .semibold)).foregroundStyle(ShelfLook.tint)
                    }
                    if let w = p.words {
                        Text(w.isEmpty ? "No handwriting could be read." : "Read as: \(w.replacingOccurrences(of: "\n", with: " \u{00B7} "))")
                            .font(.system(.footnote)).foregroundStyle(Theme.muted).lineLimit(3).textSelection(.enabled).accessibilityIdentifier("shelf-page-words")
                    }
                    if !problem.isEmpty { Text(problem).font(.system(.footnote, weight: .semibold)).foregroundStyle(AppSection.actions.color) }
                    if asking {
                        Text("Remove this page? It cannot be brought back.").font(.system(.body, weight: .semibold)).foregroundStyle(Theme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                        HStack {
                            Button("Keep it") { asking = false }.buttonStyle(SmallOutlineButtonStyle(tint: ShelfLook.tint)).focusEffectDisabled()
                            Spacer()
                            Button("Remove the page") { remove(p) }
                                .buttonStyle(HeaderButtonStyle(tint: AppSection.actions.color)).focusEffectDisabled().accessibilityIdentifier("shelf-remove-yes")
                        }
                    } else {
                        HStack(spacing: 8) {
                            if let url = ShelfKeeper.copy(p) {
                                ShareLink(item: url) { Text("Share") }.buttonStyle(HeaderButtonStyle(tint: ShelfLook.fill)).focusEffectDisabled()
                                    .accessibilityIdentifier("shelf-share")
                            }
                            Spacer()
                            step("M15 6l-6 6 6 6", "Page before", -1).keyboardShortcut(.leftArrow, modifiers: [])
                            Text("\(n + 1) of \(pages.count)").font(.system(.footnote)).monospacedDigit().foregroundStyle(Theme.muted)
                            step(EDCMark.chevron, "Next page", 1).keyboardShortcut(.rightArrow, modifiers: [])
                            Spacer()
                            Button("Remove") { asking = true }
                                .buttonStyle(SmallOutlineButtonStyle(tint: AppSection.actions.color)).focusEffectDisabled().accessibilityIdentifier("shelf-remove")
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16).padding(.vertical, 10)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .onChange(of: at) { asking = false; problem = "" }
        #if os(macOS)
        .frame(minWidth: 620, minHeight: 760)
        #endif
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("shelf-page-screen")
    }

    private func step(_ mark: String, _ says: String, _ by: Int) -> some View {
        let can = pages.indices.contains(n + by)
        return Button { if can { at = pages[n + by].id } } label: {
            IconMark(path: mark, size: 22).foregroundStyle(can ? ShelfLook.tint : Theme.line).frame(width: 34, height: Metrics.tap).contentShape(Rectangle())
        }
        .buttonStyle(.plain).focusEffectDisabled().disabled(!can).accessibilityLabel(says).accessibilityIdentifier(by > 0 ? "shelf-next" : "shelf-before")
    }

    private func remove(_ p: ShelfPage) {
        do {
            try ShelfKeeper.shelf.remove(p.id)
            let k = n
            var left = pages; left.remove(at: k)
            asking = false
            guard !left.isEmpty else { dismiss(); return }
            at = left[min(k, left.count - 1)].id; pages = left
        } catch { asking = false; problem = "Not removed: \(error.localizedDescription)" }
    }
}

/// The page itself; two fingers or a double tap make it larger.
private struct ShelfPicture: View {
    let id: String
    /// Off: the picture is let go, for a big page takes about 11 MB.
    var near = true
    @State private var image: CGImage?
    @State private var missing = false
    @State private var zoom: CGFloat = 1
    @GestureState private var pinch: CGFloat = 1
    var body: some View {
        GeometryReader { g in
            let now = min(5, max(1, zoom * pinch))
            ScrollView(now > 1 ? [.horizontal, .vertical] : []) {
                Group {
                    if let image { Image(decorative: image, scale: 1).resizable().scaledToFit() }
                    else if missing { Text("The picture cannot be opened.").font(.system(.callout)).foregroundStyle(Theme.ink) }
                    else { ProgressView() }
                }
                .frame(width: g.size.width * now, height: g.size.height * now)
            }
            .scrollIndicators(.hidden)
            .gesture(MagnifyGesture().updating($pinch) { v, s, _ in s = v.magnification }.onEnded { zoom = min(5, max(1, zoom * $0.magnification)) })
            .onTapGesture(count: 2) { zoom = zoom > 1 ? 1 : 2.5 }
        }
        .accessibilityElement().accessibilityLabel("The scanned page").accessibilityIdentifier("shelf-picture")
        .task(id: near) {
            guard near else { image = nil; zoom = 1; return }
            guard image == nil else { return }
            let id = id, big = await Task.detached { ShelfKeeper.image(id, side: 2000) }.value
            // Swiped past meanwhile: not kept.
            if !Task.isCancelled { image = big; missing = big == nil }
        }
    }
}
