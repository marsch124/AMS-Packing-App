import SwiftUI
import PackingLibrary
import UniformTypeIdentifiers
#if os(iOS)
import VisionKit
import MessageUI
#else
import PDFKit
#endif

// The folded notebook (0.136): one A4 in 8 parts to print, and its pages scanned back in — each goes
// by itself where the pen circled.

struct NotebookScreen: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("ams.notebook.fold") private var foldRaw = NotebookFold.booklet.rawValue
    /// Where Mail's ready mail goes, on this device only.
    @AppStorage("ams.notebook.mail") private var mailTo = ""
    @State private var scanning = false
    @State private var reading = false
    @State private var problem = ""
    @State private var scan: ScanResult?

    private var fold: NotebookFold { NotebookFold(rawValue: foldRaw) ?? .booklet }

    var body: some View {
        let blue = AppSection.home.color
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                IconMark(path: EDCMark.book, size: 28).foregroundStyle(blue)
                Text("Notebook").font(.system(.title2, weight: .bold)).foregroundStyle(blue)
                Spacer()
                Button("Done") { dismiss() }
                    .buttonStyle(HeaderButtonStyle(tint: blue)).focusEffectDisabled()
                    .keyboardShortcut(.cancelAction).commandS { dismiss() }
                    .accessibilityIdentifier("notebook-done")
            }
            .padding(16)
            KeyboardAwayScroll {
                VStack(alignment: .leading, spacing: 10) {
                    Picker("Fold", selection: $foldRaw) {
                        Text("Booklet, one cut").tag(NotebookFold.booklet.rawValue)
                        Text("Fold only").tag(NotebookFold.plain.rawValue)
                    }
                    .pickerStyle(.segmented).labelsHidden().accessibilityIdentifier("notebook-fold")
                    SheetPreview(fold: fold)
                    HStack(spacing: 8) {
                        main("Print on A4", EDCMark.printer, blue, "notebook-print") { print() }
                        main(reading ? "Reading\u{2026}" : "Scan pages", EDCMark.scan, EDCLook.goFill, "notebook-scan") { if !reading { problem = ""; startScan() } }
                    }
                    if !problem.isEmpty {
                        Text(problem).font(.system(.subheadline, weight: .semibold)).foregroundStyle(AppSection.actions.color)
                            .fixedSize(horizontal: false, vertical: true).accessibilityIdentifier("notebook-problem")
                    }
                    heading("Fold it", AppSection.templates.color)
                    steps(fold == .booklet ? ["Fold into 8 parts, then open it again.", "Cut along the solid line in the middle.",
                                              "Fold lengthwise, push the two ends together.", "Fold round, with page 1 in front."]
                                           : ["Fold in half, short side to short side.", "Fold in half the same way again.", "Fold in half once more."], AppSection.templates.color)
                    heading("Send a page", EDCLook.go)
                    steps(["With a pen, circle one or more of the four icons at the foot of the page. Keep the ring close to the icon.", "Scan the page, or the whole sheet.",
                           "It goes there by itself; Mail opens a ready mail you send."], EDCLook.goFill)
                    HStack(spacing: 8) {
                        Text("Mail goes to").font(.system(.callout)).foregroundStyle(Theme.ink)
                        TextField("your address", text: $mailTo).textFieldStyle(.plain).font(.system(.callout))
                            #if os(iOS)
                            .keyboardType(.emailAddress).textInputAutocapitalization(.never)
                            #endif
                            .autocorrectionDisabled()
                            .padding(.horizontal, 10).frame(minHeight: Metrics.compact)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Theme.card))
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.line, lineWidth: 1))
                            .accessibilityIdentifier("notebook-mail")
                    }
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .sheet(item: $scan) { ScanSheet(result: $0, mailTo: mailTo) }
        #if os(iOS)
        .fullScreenCover(isPresented: $scanning) {
            DocumentCamera { images, wrong in
                scanning = false
                if !images.isEmpty { read(images) } else if wrong { problem = "The camera could not scan. Allow it in the iPhone\u{2019}s Settings \u{25B8} Packing, then try again." }
            }
            .ignoresSafeArea()
        }
        #else
        .fileImporter(isPresented: $scanning, allowedContentTypes: [.image], allowsMultipleSelection: true) { r in
            guard case .success(let urls) = r else { return }
            read(urls.compactMap { url in
                let granted = url.startAccessingSecurityScopedResource()
                defer { if granted { url.stopAccessingSecurityScopedResource() } }
                return (try? Data(contentsOf: url)).flatMap { JPEG.make(from: $0, maxSide: 4600) }.flatMap(cgImage)
            })
        }
        .frame(minWidth: 560, minHeight: 680)
        #endif
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("notebook-page")
    }

    private func main(_ words: String, _ mark: String, _ tint: Color, _ id: String, _ press: @escaping () -> Void) -> some View {
        Button(action: press) {
            HStack(spacing: 8) {
                IconMark(path: mark, size: 22)
                Text(words).font(.system(.body, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.8)
            }
            .foregroundStyle(.white).frame(maxWidth: .infinity, minHeight: Metrics.tap)
            .background(RoundedRectangle(cornerRadius: 12).fill(tint)).contentShape(Rectangle())
        }
        .buttonStyle(.plain).focusEffectDisabled().accessibilityIdentifier(id)
    }

    private func heading(_ s: String, _ tint: Color) -> some View { Text(s).font(.system(.headline)).foregroundStyle(tint) }

    private func steps(_ list: [String], _ tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(Array(list.enumerated()), id: \.offset) { n, s in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("\(n + 1)").font(.system(.footnote, weight: .bold)).foregroundStyle(.white)
                        .frame(width: 20, height: 20).background(Circle().fill(tint))
                    Text(s).font(.system(.callout)).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    // MARK: Print

    private func print() {
        let pdf = Notebook.pdf(fold)
        #if os(iOS)
        let c = UIPrintInteractionController.shared
        let info = UIPrintInfo(dictionary: nil)
        info.jobName = "Notebook"; info.orientation = .landscape; info.outputType = .grayscale; info.duplex = .none
        c.printInfo = info
        c.printingItem = pdf
        if !c.present(animated: true) { problem = "This iPhone cannot print now." }
        #else
        let info = NSPrintInfo.shared.copy() as? NSPrintInfo ?? NSPrintInfo()
        info.paperSize = Notebook.sheet; info.orientation = .landscape
        info.topMargin = 0; info.bottomMargin = 0; info.leftMargin = 0; info.rightMargin = 0
        // Its own size: scaled to fit, the parts would no longer meet the folds.
        guard let op = PDFDocument(data: pdf)?.printOperation(for: info, scalingMode: .pageScaleNone, autoRotate: true) else { problem = "Could not print."; return }
        op.jobTitle = "Notebook"
        if let window = NSApp.keyWindow { op.runModal(for: window, delegate: nil, didRun: nil, contextInfo: nil) } else { op.run() }
        #endif
    }

    // MARK: Scan

    private func startScan() {
        if PhotoTakers.drawn { read([Notebook.sampleScan()].compactMap { $0 }); return }
        #if os(iOS)
        guard VNDocumentCameraViewController.isSupported else { problem = "This device has no scanner."; return }
        #endif
        scanning = true
    }

    private func read(_ images: [CGImage]) {
        guard !images.isEmpty else { problem = "No picture could be read."; return }
        reading = true
        Task {
            let found = await Task.detached(priority: .userInitiated) { images.flatMap(Notebook.read) }.value
            // The camera has closed before the result opens: a page opened meanwhile would be dropped.
            try? await Task.sleep(for: .milliseconds(600))
            reading = false
            if found.isEmpty {
                problem = "No notebook page found. The small square at the foot must be in the picture, flat and sharp."
            } else { scan = ScanResult(pages: found) }
        }
    }
}

/// The sheet as it prints: white paper by night too. A view of its own, so it is drawn once per fold
/// and not again at each letter typed under it.
private struct SheetPreview: View {
    let fold: NotebookFold
    var body: some View {
        Canvas { ctx, size in
            let k = size.width / Notebook.sheet.width
            ctx.withCGContext { cg in
                cg.translateBy(x: 0, y: size.height); cg.scaleBy(x: k, y: -k)
                Notebook.draw(fold, in: cg)
            }
        }
        .aspectRatio(Notebook.sheet.width / Notebook.sheet.height, contentMode: .fit)
        .background(Color.white)
        .overlay(Rectangle().stroke(Theme.faint, lineWidth: 1))
        .accessibilityElement()
        .accessibilityLabel(fold == .booklet ? "The sheet: 8 pages, one cut in the middle" : "The sheet: 8 parts")
        .accessibilityIdentifier("notebook-sheet")
    }
}

struct ScanResult: Identifiable {
    let id = UUID()
    let pages: [Notebook.Read]
    let at = Date()
}

/// What was read, each page sent where it was circled. A page with nothing circled waits for a tap.
struct ScanSheet: View {
    let result: ScanResult
    let mailTo: String
    @Environment(\.dismiss) private var dismiss
    @State private var state: [String: PageSender.Outcome] = [:]
    @State private var begun = false
    @State private var mail: MailOut?
    @State private var problem = ""

    var body: some View {
        let green = EDCLook.go
        VStack(spacing: 0) {
            HStack {
                Text(result.pages.count == 1 ? "1 page" : "\(result.pages.count) pages").font(.system(.title3, weight: .bold)).foregroundStyle(green)
                    .accessibilityIdentifier("scan-count")
                Spacer()
                Button("Done") { dismiss() }
                    .buttonStyle(HeaderButtonStyle(tint: EDCLook.goFill)).focusEffectDisabled()
                    .keyboardShortcut(.cancelAction).commandS { dismiss() }
                    .accessibilityIdentifier("scan-done")
            }
            .padding(16)
            if !problem.isEmpty {
                Text(problem).font(.system(.subheadline, weight: .semibold)).foregroundStyle(AppSection.actions.color)
                    .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 16).padding(.bottom, 8)
            }
            ScrollView {
                VStack(spacing: 8) {
                    ForEach(result.pages.indices, id: \.self) { n in page(n) }
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .task { if !begun { begun = true; await sendCircled() } }
        #if os(iOS)
        .sheet(item: $mail) { m in
            MailPage(to: mailTo, subject: m.subject, pictures: m.pictures) { sent in
                for k in m.keys { state[k] = sent ? .sent : .waiting }
                mail = nil
            }
            .ignoresSafeArea()
        }
        #else
        .frame(minWidth: 480, minHeight: 480)
        #endif
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("scan-page")
    }

    private func page(_ n: Int) -> some View {
        let p = result.pages[n]
        return HStack(alignment: .top, spacing: 12) {
            Image(decorative: p.image, scale: 1).resizable().scaledToFit().frame(width: 92)
                .overlay(Rectangle().stroke(Theme.line, lineWidth: 1))
            VStack(alignment: .leading, spacing: 6) {
                Text("Page \(p.page)").font(.system(.headline)).foregroundStyle(Theme.ink)
                Text(p.circled.isEmpty ? "Nothing circled. Send it to:" : "Circled: \(p.circled.map(\.title).joined(separator: ", "))")
                    .font(.system(.footnote)).foregroundStyle(Theme.muted)
                    .accessibilityIdentifier("scan-circled-\(n)")
                ForEach(NotebookDoor.allCases) { door in line(n, door) }
            }
            Spacer(minLength: 0)
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: 1))
    }

    private func line(_ n: Int, _ door: NotebookDoor) -> some View {
        let now = state[key(n, door)]
        let tint: Color = [.handOver: AppSection.home.color, .seedboard: EDCLook.go, .paragon: EDCLook.charge, .mail: EDCLook.care][door] ?? .primary
        return HStack(spacing: 8) {
            NotebookDoorMark(door: door).frame(width: 22, height: 22).foregroundStyle(tint)
            Text(door.title).font(.system(.callout)).foregroundStyle(Theme.ink).lineLimit(1)
            Spacer(minLength: 4)
            switch now {
            case .sent:
                HStack(spacing: 3) { IconMark(path: EDCMark.tick, size: 16, weight: 2.4); Text("Sent").font(.system(.footnote, weight: .semibold)) }
                    .foregroundStyle(EDCLook.go)
                    .accessibilityElement(children: .combine).accessibilityIdentifier("scan-sent-\(n)-\(door.rawValue)")
            case .sending: ProgressView().controlSize(.small)
            case .notConnected, .failed:
                // Never silent: what is wrong, and the way that always works.
                Text(now == .failed ? "Not sent" : "Not connected").font(.system(.footnote, weight: .semibold)).foregroundStyle(AppSection.actions.color)
                Button("Again") { Task { await send(n, door) } }
                    .buttonStyle(SmallOutlineButtonStyle(tint: tint)).focusEffectDisabled()
                if let url = PageSender.file(result.pages[n], n, of: result) {
                    ShareLink(item: url) { Text("Share") }.buttonStyle(SmallOutlineButtonStyle(tint: tint))
                }
            case .waiting, nil:
                Button("Send") { Task { await send(n, door) } }
                    .buttonStyle(SmallOutlineButtonStyle(tint: tint)).focusEffectDisabled()
                    .accessibilityIdentifier("scan-send-\(n)-\(door.rawValue)")
            }
        }
    }

    private func key(_ n: Int, _ d: NotebookDoor) -> String { "\(n)-\(d.rawValue)" }

    /// Every circle, by itself; all pages for Mail in one ready mail, last.
    private func sendCircled() async {
        for n in result.pages.indices { for d in result.pages[n].circled where d != .mail { await send(n, d) } }
        let mails = result.pages.indices.filter { result.pages[$0].circled.contains(.mail) }
        if !mails.isEmpty {
            try? await Task.sleep(for: .milliseconds(700))      // this page has come in by then
            openMail(mails)
        }
    }

    private func send(_ n: Int, _ door: NotebookDoor) async {
        if door == .mail { openMail([n]); return }
        guard state[key(n, door)] != .sending, state[key(n, door)] != .sent else { return }
        state[key(n, door)] = .sending
        let page = result.pages[n], at = result.at, share = result.id
        // The first page to Seedboard brings the new board's name.
        let first = !result.pages.indices.contains { state[key($0, .seedboard)] == .sent }
        state[key(n, door)] = await Task.detached { PageSender.send(page, to: door, at: at, share: share, names: first) }.value
    }

    private func openMail(_ ns: [Int]) {
        let files = ns.compactMap { PageSender.file(result.pages[$0], $0, of: result) }
        let subject = PageSender.title(result.at), keys = ns.map { key($0, .mail) }
        guard files.count == ns.count else { for k in keys { state[k] = .failed }; return }
        if AMSPackingApp.testing { for k in keys { state[k] = .waiting }; return }
        #if os(iOS)
        guard MFMailComposeViewController.canSendMail() else {
            for k in keys { state[k] = .notConnected }
            problem = "Apple\u{2019}s Mail has no account on this iPhone, so no ready mail can open. Use Share and pick your mail app."
            return
        }
        mail = MailOut(subject: subject, pictures: files, keys: keys)
        #else
        guard let service = NSSharingService(named: .composeEmail), service.canPerform(withItems: files) else {
            for k in keys { state[k] = .notConnected }; return
        }
        let to = mailTo.trimmingCharacters(in: .whitespaces)
        service.subject = subject; service.recipients = to.isEmpty ? [] : [to]
        service.perform(withItems: files)
        // The Mac never says whether he sent it: Send stays there.
        for k in keys { state[k] = .waiting }
        #endif
    }

    struct MailOut: Identifiable { let id = UUID(); let subject: String; let pictures: [URL]; let keys: [String] }
}

private func cgImage(_ d: Data) -> CGImage? {
    CGImageSourceCreateWithData(d as CFData, nil).flatMap { CGImageSourceCreateImageAtIndex($0, 0, nil) }
}

struct NotebookDoorMark: View {
    let door: NotebookDoor
    var body: some View {
        GeometryReader { g in
            let k = min(g.size.width, g.size.height) / 24
            Path(door.mark).applying(CGAffineTransform(scaleX: k, y: k))
                .stroke(style: StrokeStyle(lineWidth: 1.9 * k, lineCap: .round, lineJoin: .round))
        }
        .accessibilityHidden(true)
    }
}

/// Finds the other apps' folders and puts a page there.
enum PageSender {
    enum Outcome: Sendable { case waiting, sending, sent, notConnected, failed }

    #if os(macOS)
    static let group = "D24ENP83QQ.group.com.schabbauer.amspara"
    #else
    static let group = "group.com.schabbauer.amspara"
    #endif
    static let handOver = "iCloud.com.schabbauer.AMSHandOver"
    /// Only builds with the iCloud entitlements carry the right to those folders; any other never asks for them.
    static var connected: Bool { Bundle.main.object(forInfoDictionaryKey: "PackingUsesICloud") as? String == "YES" }

    static func title(_ at: Date) -> String { "Notebook \(stamp(at))" }
    private static func stamp(_ at: Date) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_GB"); f.dateFormat = "d MMM yyyy HH.mm"
        return f.string(from: at)
    }
    static func name(_ p: Notebook.Read, at: Date) -> String { "\(title(at)) page \(p.page).jpg" }

    /// The page as a file, for Mail and Share.
    static func file(_ p: Notebook.Read, _ n: Int, of scan: ScanResult) -> URL? {
        // A folder of its own per scan and picture: two scans in one minute share a name.
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("\(scan.id.uuidString)/\(n)")
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appendingPathComponent(name(p, at: scan.at))
        if FileManager.default.fileExists(atPath: url.path) { return url }
        guard let jpeg = JPEG.encode(p.image), (try? jpeg.write(to: url, options: .atomic)) != nil else { return nil }
        return url
    }

    /// Off the main thread: the iCloud folder may take a moment.
    static func send(_ p: Notebook.Read, to door: NotebookDoor, at: Date, share: UUID, names: Bool) -> Outcome {
        guard let jpeg = JPEG.encode(p.image) else { return .failed }
        let test = AMSPackingApp.testing ? FileManager.default.temporaryDirectory.appendingPathComponent("doors") : nil
        guard test != nil || connected else { return .notConnected }
        let fm = FileManager.default
        do {
            switch door {
            case .handOver:
                guard let root = test ?? fm.url(forUbiquityContainerIdentifier: handOver) else { return .notConnected }
                try ScanDoors.toHandOver(inbox: root.appendingPathComponent("Documents/Inbox"), jpeg: jpeg, name: name(p, at: at), now: at)
            case .paragon, .seedboard:
                guard let root = test ?? fm.containerURL(forSecurityApplicationGroupIdentifier: group) else { return .notConnected }
                if test != nil { try fm.createDirectory(at: root, withIntermediateDirectories: true) }
                if door == .paragon { try ScanDoors.toParagon(root: root, jpeg: jpeg, name: name(p, at: at), words: "\(title(at)), page \(p.page)", now: at) }
                else { try ScanDoors.toSeedboard(root: root, jpeg: jpeg, share: share, title: names ? title(at) : nil, now: at) }
            case .mail: return .waiting
            }
            return .sent
        } catch { return .failed }
    }
}

#if os(iOS)
/// Apple's document scanner: it finds the paper's edges and straightens it.
private struct DocumentCamera: UIViewControllerRepresentable {
    /// The pictures, and whether something went wrong (Cancel is not wrong).
    let done: ([CGImage], Bool) -> Void
    func makeCoordinator() -> Coordinator { Coordinator(done: done) }
    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let c = VNDocumentCameraViewController(); c.delegate = context.coordinator; return c
    }
    func updateUIViewController(_ c: VNDocumentCameraViewController, context: Context) {}
    final class Coordinator: NSObject, VNDocumentCameraViewControllerDelegate {
        let done: ([CGImage], Bool) -> Void
        init(done: @escaping ([CGImage], Bool) -> Void) { self.done = done }
        func documentCameraViewController(_ c: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
            done((0..<min(scan.pageCount, 16)).compactMap { upright(scan.imageOfPage(at: $0)) }, false)
        }
        func documentCameraViewControllerDidCancel(_ c: VNDocumentCameraViewController) { done([], false) }
        func documentCameraViewController(_ c: VNDocumentCameraViewController, didFailWithError error: Error) { done([], true) }
        /// The code says which way up a page is, but not whether the picture is stored turned: drawn once, it is not.
        private func upright(_ i: UIImage) -> CGImage? {
            if i.imageOrientation == .up { return i.cgImage }
            let f = UIGraphicsImageRendererFormat(); f.scale = i.scale
            return UIGraphicsImageRenderer(size: i.size, format: f).image { _ in i.draw(at: .zero) }.cgImage
        }
    }
}

private struct MailPage: UIViewControllerRepresentable {
    let to: String
    let subject: String
    let pictures: [URL]
    let done: (Bool) -> Void
    func makeCoordinator() -> Coordinator { Coordinator(done: done) }
    func makeUIViewController(context: Context) -> MFMailComposeViewController {
        let c = MFMailComposeViewController(); c.mailComposeDelegate = context.coordinator
        let to = to.trimmingCharacters(in: .whitespaces)
        if !to.isEmpty { c.setToRecipients([to]) }
        c.setSubject(subject)
        for p in pictures { if let d = try? Data(contentsOf: p) { c.addAttachmentData(d, mimeType: "image/jpeg", fileName: p.lastPathComponent) } }
        return c
    }
    func updateUIViewController(_ c: MFMailComposeViewController, context: Context) {}
    final class Coordinator: NSObject, MFMailComposeViewControllerDelegate {
        let done: (Bool) -> Void
        init(done: @escaping (Bool) -> Void) { self.done = done }
        func mailComposeController(_ c: MFMailComposeViewController, didFinishWith r: MFMailComposeResult, error: Error?) { done(r == .sent) }
    }
}
#endif
