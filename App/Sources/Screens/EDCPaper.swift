import SwiftUI
import UniformTypeIdentifiers
import PackingCore
import PackingLibrary
#if os(macOS)
import PDFKit
#endif

// What the EDC pages print (0.140): A4 pages drawn into one PDF, always light, shown as they print, with
// Print and Share, and on the Mac Save.

@MainActor
struct EDCPaper {
    let name: String
    let data: Data
    /// The pages as pictures, drawn from the PDF itself: what he sees is what prints.
    let pages: [CGImage]

    /// nil = it could not be drawn; the page says so.
    static func make(_ name: String, _ views: [AnyView]) -> EDCPaper? {
        let data = NSMutableData()
        var box = CGRect(origin: .zero, size: EDCSheet.page)
        guard !views.isEmpty, let to = CGDataConsumer(data: data), let pdf = CGContext(consumer: to, mediaBox: &box, nil) else { return nil }
        for v in views {
            let r = ImageRenderer(content: v.frame(width: EDCSheet.page.width, height: EDCSheet.page.height, alignment: .topLeading)
                .background(Color.white).environment(\.colorScheme, .light).environment(\.dynamicTypeSize, .large))
            r.proposedSize = ProposedViewSize(EDCSheet.page)
            r.render { _, draw in pdf.beginPDFPage(nil); draw(pdf); pdf.endPDFPage() }
        }
        pdf.closePDF()
        guard let from = CGDataProvider(data: data), let doc = CGPDFDocument(from), doc.numberOfPages == views.count else { return nil }
        let k: CGFloat = 2
        let pages: [CGImage] = (1...doc.numberOfPages).compactMap { n in
            guard let page = doc.page(at: n),
                  let c = CGContext(data: nil, width: Int(EDCSheet.page.width * k), height: Int(EDCSheet.page.height * k), bitsPerComponent: 8, bytesPerRow: 0,
                                    space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
            c.setFillColor(red: 1, green: 1, blue: 1, alpha: 1); c.fill(CGRect(x: 0, y: 0, width: c.width, height: c.height))
            c.scaleBy(x: k, y: k); c.drawPDFPage(page)
            return c.makeImage()
        }
        return EDCPaper(name: name, data: data as Data, pages: pages)
    }

    /// The system's print page. Returns what is wrong ("" = it opened).
    func print() -> String {
        #if os(iOS)
        let c = UIPrintInteractionController.shared
        let info = UIPrintInfo(dictionary: nil)
        info.jobName = name; info.orientation = .portrait; info.outputType = .general; info.duplex = .none
        c.printInfo = info
        c.printingItem = data
        return c.present(animated: true) ? "" : "This iPhone cannot print now."
        #else
        let info = NSPrintInfo.shared.copy() as? NSPrintInfo ?? NSPrintInfo()
        info.paperSize = EDCSheet.page; info.orientation = .portrait
        info.topMargin = 0; info.bottomMargin = 0; info.leftMargin = 0; info.rightMargin = 0
        // Its own size: a card is a card's size, and a code stays sharp.
        guard let op = PDFDocument(data: data)?.printOperation(for: info, scalingMode: .pageScaleNone, autoRotate: false) else { return "Could not print." }
        op.jobTitle = name
        if let window = NSApp.keyWindow { op.runModal(for: window, delegate: nil, didRun: nil, contextInfo: nil) } else { op.run() }
        return ""
        #endif
    }
}

extension ShareFiles {
    /// What a share an earlier time left behind (0.140): his phone number and allergies do not stay in a temporary folder.
    static func clearOnce() { _ = cleared }
    private static let cleared: Void = {
        try? FileManager.default.removeItem(at: FileManager.default.temporaryDirectory.appendingPathComponent("Share", isDirectory: true))
    }()

    /// A file for one share, in a folder of its own, to be taken away after it.
    static func once(_ data: Data, name: String) -> URL? {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("Share/\(UUID().uuidString)", isDirectory: true)
        let url = folder.appendingPathComponent(name.replacingOccurrences(of: "/", with: "-"))
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try data.write(to: url, options: .atomic)
            return url
        } catch { return nil }
    }
    static func done(_ url: URL) { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
}

#if os(macOS)
/// Hears when the Mac's share is over: its file goes, a minute later for an app that still reads it.
private final class ShareWatch: NSObject, NSSharingServicePickerDelegate, NSSharingServiceDelegate {
    private let url: URL
    private static var on: [URL: ShareWatch] = [:]
    init(_ url: URL) { self.url = url; super.init(); ShareWatch.on[url] = self }
    private func over(after seconds: Double) {
        let url = url
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { ShareFiles.done(url); ShareWatch.on[url] = nil }
    }
    func sharingServicePicker(_ picker: NSSharingServicePicker, delegateFor service: NSSharingService) -> NSSharingServiceDelegate? { self }
    func sharingServicePicker(_ picker: NSSharingServicePicker, didChoose service: NSSharingService?) { if service == nil { over(after: 0) } }
    func sharingService(_ service: NSSharingService, didShareItems items: [Any]) { over(after: 60) }
    func sharingService(_ service: NSSharingService, didFailToShareItems items: [Any], error: Error) { over(after: 0) }
}
#endif

/// Ink on paper: the same by day and by night.
enum EDCInk {
    static let ink = Color(red: 0.09, green: 0.14, blue: 0.16), grey = Color(red: 0.37, green: 0.44, blue: 0.47)
    static let line = Color(red: 0.80, green: 0.83, blue: 0.85)
    static let red = Color(red: 0.77, green: 0.16, blue: 0.18), care = Color(red: 0.71, green: 0.33, blue: 0.06)
}

/// The pages, small, as they print.
struct EDCPaperView: View {
    let paper: EDCPaper
    let label: String
    let id: String
    var body: some View {
        VStack(spacing: 8) {
            ForEach(Array(paper.pages.enumerated()), id: \.offset) { n, p in
                Image(decorative: p, scale: 1).resizable().scaledToFit()
                    .frame(maxWidth: 420)
                    .overlay(Rectangle().stroke(Theme.faint, lineWidth: 1))
                    .accessibilityElement()
                    .accessibilityLabel(paper.pages.count > 1 ? "\(label), page \(n + 1) of \(paper.pages.count)" : label)
                    .accessibilityIdentifier("\(id)-\(n)")
            }
        }
        .frame(maxWidth: .infinity)
    }
}

/// Print and Share; on the Mac Save between them. The main one is filled. `needs`: what is still missing, said at a press.
struct EDCPaperButtons: View {
    let paper: EDCPaper?
    let needs: String
    let id: String
    var shareFirst = false
    @State private var says = ""
    #if os(iOS)
    @State private var sharing: File?
    @State private var shared: URL?
    private struct File: Identifiable { let url: URL; var id: String { url.path } }
    #else
    @State private var anchor = ShareAnchorBox()
    @State private var saving: PDFPaper?
    #endif

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                if shareFirst { share; other } else { print; other; }
            }
            if !says.isEmpty {
                Text(says).font(.system(.subheadline, weight: .semibold)).foregroundStyle(AppSection.actions.color)
                    .fixedSize(horizontal: false, vertical: true).accessibilityIdentifier("\(id)-says")
            }
        }
        .onChange(of: needs) { says = "" }
        #if os(iOS)
        // Gone a minute after the share: an app that took it may still read it.
        .sheet(item: $sharing, onDismiss: { if let url = shared { DispatchQueue.main.asyncAfter(deadline: .now() + 60) { ShareFiles.done(url) } } }) {
            ShareSheet(url: $0.url).presentationDetents([.medium, .large])
        }
        #else
        .fileExporter(isPresented: Binding(get: { saving != nil }, set: { if !$0 { saving = nil } }), document: saving,
                      contentType: .pdf, defaultFilename: (paper?.name ?? "Page").replacingOccurrences(of: "/", with: "-")) { r in
            if case .failure = r { says = "Not saved. Try again." }
        }
        #endif
    }

    @ViewBuilder private var other: some View {
        #if os(macOS)
        button("Save\u{2026}", nil, false, "save") { saving = PDFPaper(data: $0.data) }
        #endif
        if shareFirst { print } else { share }
    }
    private var print: some View { button("Print", EDCMark.printer, !shareFirst, "print") { says = $0.print() } }
    private var share: some View {
        button("Share", "M12 15V4.5M8 8.5l4-4 4 4M6.5 11.5H5.5v8h13v-8h-1", shareFirst, "share") { p in
            guard let url = ShareFiles.once(p.data, name: "\(p.name).pdf") else { says = "Not shared. Try again."; return }
            #if os(iOS)
            shared = url; sharing = File(url: url)
            #else
            guard let view = anchor.view else { ShareFiles.done(url); says = "Not shared. Try again."; return }
            let picker = NSSharingServicePicker(items: [url])
            picker.delegate = ShareWatch(url)
            picker.show(relativeTo: view.bounds, of: view, preferredEdge: .minY)
            #endif
        }
        #if os(macOS)
        .background(ShareAnchor(box: anchor))
        #endif
    }

    private func button(_ words: String, _ mark: String?, _ main: Bool, _ key: String, _ press: @escaping (EDCPaper) -> Void) -> some View {
        let tint = AppSection.home.color
        return Button {
            if !needs.isEmpty { says = needs } else if let paper { says = ""; press(paper) } else { says = "The page could not be drawn. Try again." }
        } label: {
            HStack(spacing: 6) {
                if let mark { IconMark(path: mark, size: 18) }
                Text(words)
            }
        }
        .buttonStyle(HeaderButtonStyle(tint: tint, filled: main)).focusEffectDisabled()
        .accessibilityIdentifier("\(id)-\(key)")
    }
}

#if os(macOS)
struct PDFPaper: FileDocument {
    static var readableContentTypes: [UTType] { [.pdf] }
    var data: Data
    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws { data = configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}
#endif
