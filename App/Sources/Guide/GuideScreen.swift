import SwiftUI
import PackingCore
import PackingLibrary

/// The doors in Settings: What's new and How it works — his standing rule from the
/// web apps, missing here until 0.23 — and the first real trip in six steps, which
/// they asked to keep where they can read it again (field test, 3 Oct 2026:
/// "Please save this in the app … so that we can choose to read that later as
/// well"). They own their sheet, so Settings keeps the sheets it already has
/// (several sheets on one view is a trap met in Search).
struct GuideDoors: View {
    enum Page: String, Identifiable { case whatsNew, howItWorks, firstTrip; var id: String { rawValue } }
    @State private var page: Page?
    /// Help ▸ Keyboard Shortcuts (Mac, 0.103): How it works opens scrolled to that topic.
    @EnvironmentObject private var model: LibraryModel
    @State private var showKeys = false

    var body: some View {
        // Rows of one card in Settings, a hairline between them (0.67; until then each
        // door was a card of its own, 10 points from the next).
        VStack(spacing: 0) {
            door("What's new", Releases.all.first.map { "\($0.version) · \($0.title)" } ?? "", "settings-whatsnew") { page = .whatsNew }
            CardHairline()
            door("How it works", "The whole app in plain words, screen by screen", "settings-howitworks") { page = .howItWorks }
            CardHairline()
            door("Your first real trip", "In 6 steps, from a backup to the review", "settings-firsttrip") { page = .firstTrip }
        }
        .sheet(item: $page, onDismiss: { showKeys = false }) { p in
            switch p {
            case .whatsNew: WhatsNewScreen()
            case .howItWorks: HowItWorksScreen(showKeys: showKeys)
            case .firstTrip: FirstTripScreen()
            }
        }
        .onChange(of: model.keysToOpen, initial: true) { _, asked in
            guard asked else { return }
            model.keysToOpen = false
            showKeys = true
            page = .howItWorks
        }
    }

    private func door(_ title: String, _ line: String, _ id: String, _ open: @escaping () -> Void) -> some View {
        Button(action: open) {
            SettingsDoorLabel(title: title, line: line)
        }
        .buttonStyle(.plain).focusEffectDisabled()
        .accessibilityIdentifier(id)
    }
}

/// A sheet's top line: the title in the section's colour, and Done.
private struct GuideHeader: View {
    let title: String
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        HStack {
            Text(title).font(.system(.title3, weight: .bold)).foregroundStyle(AppSection.settings.color)
                .accessibilityIdentifier("guide-title")
            Spacer()
            // Done is the page's main button: full colour, never grey (0.132, his yes of 28 Nov 2026) — Home's
            // blue, not Settings' slate, which reads as grey.
            Button("Done") { dismiss() }
                .buttonStyle(HeaderButtonStyle(tint: AppSection.settingsMain, filled: true)).focusEffectDisabled()
                .font(.system(.body, weight: .semibold)).foregroundStyle(AppSection.settingsMain)
                .keyboardShortcut(.cancelAction)            // Escape closes it, as Done does (Escape everywhere, 5 Oct 2026)
                .commandS { dismiss() }                         // ⌘S = Done (0.103)
                .accessibilityIdentifier("guide-done")
        }
        .padding(16)
    }
}

/// Every version, newest first: what was added, changed, fixed and removed.
struct WhatsNewScreen: View {
    var body: some View {
        let here = AppInfo.marketing
        VStack(spacing: 0) {
            GuideHeader(title: "What's new")
            KeyboardAwayScroll {
                // Every card built at once (a plain VStack, 0.62): the newest entry can be
                // longer than the screen, and a lazy list then left the next card unbuilt —
                // on the Mac no scroll in the test reached it. Sixty-odd text cards are light.
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(Array(Releases.all.enumerated()), id: \.element.id) { n, r in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(alignment: .firstTextBaseline, spacing: 10) {
                                Text(r.version).font(.system(.title3, weight: .bold).monospacedDigit())
                                    .foregroundStyle(AppSection.settings.color)
                                    .accessibilityIdentifier("guide-release-\(n)-version")
                                Text(r.title).font(.system(.body, weight: .semibold)).foregroundStyle(Theme.ink)
                                Spacer(minLength: 6)
                                if r.version == here {
                                    Text("On this device").font(.system(.caption, weight: .semibold))
                                        .foregroundStyle(AppSection.events.color)
                                        .padding(.horizontal, 8).padding(.vertical, 3)
                                        .overlay(Capsule().stroke(AppSection.events.color, lineWidth: 1.2))
                                }
                            }
                            Text(r.date).font(.system(.footnote)).foregroundStyle(Theme.muted)
                            kind("New", r.new, AppSection.events.color)
                            kind("Changed", r.changed, AppSection.home.color)
                            kind("Fixed", r.fixed, AppSection.care.color)
                            kind("Removed", r.removed, Theme.muted)
                        }
                        .padding(14)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: 1))
                        .accessibilityElement(children: .contain)
                        .accessibilityIdentifier("guide-release-\(n)")
                    }
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
        }
        .background(Theme.bg)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("guide-whatsnew")
        #if os(macOS)
        .frame(minWidth: 520, minHeight: 620)
        #endif
    }

    @ViewBuilder private func kind(_ label: String, _ lines: [String], _ tint: Color) -> some View {
        if !lines.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                Text(label.uppercased()).font(.system(.caption, weight: .semibold)).kerning(0.6).foregroundStyle(tint)
                ForEach(lines, id: \.self) { line in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Circle().fill(tint).frame(width: 6, height: 6).offset(y: -2)
                        Text(line).font(.system(.callout)).foregroundStyle(Theme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }
}

/// The whole app, part by part: a picture of the real screen and a few short lines each (0.131; the parts
/// are in GuideTopics.swift, the pictures' views in GuidePictures.swift).
struct HowItWorksScreen: View {
    /// Opened from Help ▸ Keyboard Shortcuts (Mac, 0.103): scrolled to the Keyboard shortcuts topic.
    var showKeys = false
    /// What is typed in the search field at the top (0.90).
    @State private var query = ""
    @FocusState private var writing: Bool
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let searching = !GuideSearch.needle(query).isEmpty
        VStack(spacing: 0) {
            GuideHeader(title: "How it works")
            // Search (0.90, his ask of 19 Oct 2026): the app's search-field look, its ✕ empties it;
            // on the Mac ⌘F puts the cursor in it, and Escape — which a text field keeps for
            // itself — empties it, then closes How it works as Done does.
            TextField("Search How it works", text: $query)
                .textFieldStyle(.plain)
                .font(.system(.body)).foregroundStyle(Theme.ink)
                .focused($writing)
                #if os(macOS)
                .onExitCommand { if query.isEmpty { dismiss() } else { query = "" } }
                #endif
                .clearButton($query, id: "guide-search")
                .padding(.horizontal, 12).frame(minHeight: Metrics.compact)
                .background(RoundedRectangle(cornerRadius: 10).fill(Theme.card))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.line, lineWidth: 1))
                #if os(macOS)
                .background {
                    Button("Search How it works") { writing = true }
                        .keyboardShortcut("f", modifiers: .command)
                        .opacity(0).accessibilityHidden(true)
                }
                #endif
                .padding(.horizontal, 16).padding(.top, -4).padding(.bottom, 12)
            ZStack(alignment: .top) {
                // The whole guide stays built under a search, only out of sight: emptied, the
                // field gives it back exactly as it was — scrolled to where it was.
                HowItWorksGuide(showKeys: showKeys)
                    .opacity(searching ? 0 : 1)
                    .allowsHitTesting(!searching)
                    .accessibilityHidden(searching)
                if searching { GuideSearchResults(query: query) }
            }
        }
        .background(Theme.bg)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("guide-howitworks")
        #if os(macOS)
        .frame(minWidth: 520, minHeight: 620)
        #endif
    }
}

/// How it works itself, every card — a view of its own with nothing to watch, so a key
/// pressed in the search field never builds it again. 0.131: the first trip and the loop, then each part
/// with its picture and short lines, then Words and the keys; a tap on a picture opens the part bigger.
private struct HowItWorksGuide: View {
    var showKeys = false
    /// The part shown bigger (0.131), by its place in `topics`.
    @State private var bigger: Int?

    var body: some View {
        ScrollViewReader { proxy in
        KeyboardAwayScroll {
            VStack(alignment: .leading, spacing: 12) {
                FirstTripCard()
                LoopGuideCard()
                ForEach(Array(HowItWorksScreen.topics.enumerated()), id: \.offset) { n, t in
                    GuideTopicCard(n: n, topic: t) { bigger = $0 }
                }
                WordsCard()
                // Keyboard shortcuts (0.103): the last part, a card for each kind of key.
                KeysGuide()
            }
            .padding(.horizontal, 16).padding(.bottom, 24)
        }
        .onAppear {
            // From Help ▸ Keyboard Shortcuts: once the guide is laid out, to the topic.
            if showKeys { DispatchQueue.main.async { proxy.scrollTo(KeysGuide.scrollId, anchor: .top) } }
        }
        }
        .sheet(item: Binding(get: { bigger.map(BiggerPart.init) }, set: { bigger = $0?.id })) { part in
            GuideViewer(topic: HowItWorksScreen.topics[part.id])
        }
    }

    private struct BiggerPart: Identifiable { let id: Int }
}

// MARK: - Search in How it works (0.90)

/// One paragraph of How it works as its search reads and shows it: a lead — a step's, a word's
/// or a station's name, set semibold — and the words after it.
struct GuideParagraph {
    let lead: String?
    let text: String
    /// As it is searched and shown: "Kit — All your things together …".
    var said: String { lead.map { "\($0) \u{2014} \(text)" } ?? text }
}

/// One part of How it works — a card — as its search reads it: the heading the card shows, and
/// everything it says, in order.
struct GuidePart {
    enum Kind { case quickstart, loop, words, keys, topic(AppSection) }
    /// The ids' part: "quickstart", "loop", "words", "topic-<n>" (the topic's `guide-topic-<n>`), "keys".
    let key: String
    let kind: Kind
    let title: String
    let paragraphs: [GuideParagraph]

    /// The dot before each paragraph, and the card's own colour where it has one.
    var tint: Color {
        switch kind {
        case .quickstart: return AppSection.home.color
        case .loop: return AppSection.templates.color
        case .words, .keys: return AppSection.settings.color
        case .topic(let s): return s.color
        }
    }
}

extension HowItWorksScreen {
    /// Everything How it works says, card by card, in the order it says it — read from the
    /// same words the cards show (`FirstTripCard`, `LoopGuideCard`, `LoopWords`, `topics`, `Words`,
    /// `KeyGuide`), so the search can never miss a sentence the guide has. Not searched: the loop's
    /// picture (its boxes repeat the five steps' words) and the parts' pictures. A new card in How it
    /// works joins this list.
    static let parts: [GuidePart] = {
        var out = [
            GuidePart(key: "quickstart", kind: .quickstart, title: FirstTripCard.title,
                      paragraphs: FirstTripCard.steps.enumerated().map {
                          GuideParagraph(lead: "\($0.offset + 1) \u{00B7} \($0.element.title)", text: $0.element.says)
                      }),
            GuidePart(key: "loop", kind: .loop, title: LoopGuideCard.title,
                      paragraphs: [GuideParagraph(lead: nil, text: LoopGuideCard.intro)]
                        + Library.LoopStep.allCases.map { GuideParagraph(lead: $0.name, text: $0.explained) }
                        + [GuideParagraph(lead: nil, text: LoopWords.footer)]),
        ]
        for (n, t) in topics.enumerated() {
            out.append(GuidePart(key: "topic-\(n)", kind: .topic(t.section), title: t.title,
                                 paragraphs: t.lines.map { GuideParagraph(lead: nil, text: $0.text) }))
        }
        out.append(GuidePart(key: "words", kind: .words, title: WordsCard.title,
                             paragraphs: Words.all.map { GuideParagraph(lead: $0.term, text: $0.meaning) }))
        // Keyboard shortcuts (0.103): the last part; the model (`KeyGuide.paragraphs`) says every word of it.
        out.append(GuidePart(key: "keys", kind: .keys, title: KeyGuide.title,
                             paragraphs: KeyGuide.paragraphs.map { GuideParagraph(lead: $0.lead, text: $0.text) }))
        return out
    }()

    /// The same, as the model's search takes it.
    static let searchParts = parts.map { GuideSearch.Part(title: $0.title, paragraphs: $0.paragraphs.map(\.said)) }
}

/// What How it works says about the words typed (0.90): each card that says them under its own
/// heading, with only its paragraphs that do (a card whose heading alone says them shows whole:
/// it is about them); the words marked. A count line on top ("4 places"); nothing found, one
/// calm line. Container `guide-search-results`.
private struct GuideSearchResults: View {
    let query: String

    var body: some View {
        let found = GuideSearch.find(query, in: HowItWorksScreen.searchParts)
        let needle = GuideSearch.needle(query)
        KeyboardAwayScroll {
            // Lazy: one letter typed can find most of the guide, and only the cards in sight
            // are built — the next key press is not kept waiting.
            LazyVStack(alignment: .leading, spacing: 12) {
                if found.isEmpty {
                    Text("Nothing in How it works says that.")
                        .font(.system(.callout)).foregroundStyle(Theme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("guide-search-none")
                } else {
                    Text(GuideSearch.placesWords(found))
                        .font(.system(.subheadline, weight: .semibold).monospacedDigit()).foregroundStyle(Theme.muted)
                        .accessibilityIdentifier("guide-search-count")
                    ForEach(found, id: \.part) { f in
                        GuideHitCard(part: HowItWorksScreen.parts[f.part], found: f, needle: needle)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16).padding(.bottom, 24)
        }
        .background(Theme.bg)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("guide-search-results")
    }
}

/// One card the words were found in: its heading as the guide shows it (the topic's mark, the
/// Words' "Aa", the keys' ⌘), then the paragraphs, each after a dot in the card's
/// colour. Container `guide-hit-<key>`; heading `guide-hit-<key>-title`; paragraph
/// `guide-hit-<key>-<n>` (n = its place in the card), its value how many places are marked.
private struct GuideHitCard: View {
    let part: GuidePart
    let found: GuideSearch.Found
    let needle: String
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let dark = scheme == .dark
        let heading = GuideMarks.text(part.title, lead: nil, needle: needle, style: .body, weight: .semibold, dark: dark)
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                mark
                Text(heading.text)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("guide-hit-\(part.key)-title")
                    .accessibilityValue(GuideMarks.value(heading.marks))
            }
            ForEach(found.paragraphs, id: \.self) { n in
                let said = GuideMarks.text(part.paragraphs[n].said, lead: part.paragraphs[n].lead, needle: needle,
                                           style: .callout, weight: .regular, dark: dark)
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Circle().fill(part.tint).frame(width: 6, height: 6).offset(y: -2)
                    Text(said.text)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("guide-hit-\(part.key)-\(n)")
                        .accessibilityValue(GuideMarks.value(said.marks))
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12).fill(fill))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(ring, lineWidth: ringWidth))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("guide-hit-\(part.key)")
    }

    /// The heading's mark, as the card in the guide wears it (the first-trip and loop cards wear none).
    @ViewBuilder private var mark: some View {
        switch part.kind {
        case .topic(let s):
            SectionMark(section: s, size: 24, weight: 1.9).foregroundStyle(s.color)
        case .words:
            Text("Aa").font(.system(.body, weight: .semibold)).foregroundStyle(AppSection.settings.color)
                .frame(width: 24, height: 24)
                .accessibilityHidden(true)
        case .keys:
            Image(systemName: "command").font(.system(.body, weight: .semibold)).foregroundStyle(AppSection.settings.color)
                .frame(width: 24, height: 24)
                .accessibilityHidden(true)
        case .quickstart, .loop:
            EmptyView()
        }
    }

    // The card's look, as in the guide: the first trip's blue.
    private var fill: Color {
        if case .quickstart = part.kind { return AppSection.home.color.opacity(0.08) }
        return Theme.card
    }
    private var ring: Color {
        if case .quickstart = part.kind { return AppSection.home.color }
        return Theme.line
    }
    private var ringWidth: CGFloat {
        if case .quickstart = part.kind { return 1.2 }
        return 1
    }
}

/// The words searched for, marked where they stand — semibold, in How it works' own colour (its
/// title's slate), as a found note's line marks them in Search (`NoteHitLine`), on a band of the
/// same slate: on the guide's ink a slate word alone reads lighter, not marked. At night the word
/// keeps the text's own colour on a stronger band — slate words on the dark card read dimmer than
/// the words around them (seen on the first night picture, 19 Oct 2026).
enum GuideMarks {
    static let tint = AppSection.settings.color

    /// `said` in ink, its lead semibold, and every place of `needle` marked; with how many.
    static func text(_ said: String, lead: String?, needle: String, style: Font.TextStyle,
                     weight: Font.Weight, dark: Bool) -> (text: AttributedString, marks: Int) {
        var s = AttributedString(said)
        s.font = .system(style, weight: weight)
        s.foregroundColor = Theme.ink
        if let lead, said.hasPrefix(lead),
           let r = Range(said.startIndex..<said.index(said.startIndex, offsetBy: lead.count), in: s) {
            s[r].font = .system(style, weight: .semibold)
        }
        var marks = 0
        for place in GuideSearch.ranges(of: needle, in: said) {
            guard let r = Range(place, in: s) else { continue }
            s[r].foregroundColor = dark ? Theme.ink : tint
            s[r].font = .system(style, weight: .semibold)
            s[r].backgroundColor = tint.opacity(dark ? 0.55 : 0.16)
            marks += 1
        }
        return (s, marks)
    }

    /// What VoiceOver (and a test) hears after the words: "2 places marked".
    static func value(_ marks: Int) -> String { marks == 1 ? "1 place marked" : "\(marks) places marked" }
}

/// The six steps on a page of their own, opened from Settings — the same card as at
/// the top of How it works, so the two can never say different things.
struct FirstTripScreen: View {
    var body: some View {
        VStack(spacing: 0) {
            GuideHeader(title: "First real trip")
            KeyboardAwayScroll {
                FirstTripCard()
                    .padding(.horizontal, 16).padding(.bottom, 24)
            }
        }
        .background(Theme.bg)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("guide-firsttrip")
        #if os(macOS)
        .frame(minWidth: 520, minHeight: 620)
        #endif
    }
}

/// "Your first real trip in 6 steps" — his idea 13 (2 Oct 2026), before his first real trip:
/// the whole app as one path, numbered, at the top of How it works.
struct FirstTripCard: View {
    static let title = "Your first real trip in 6 steps"
    // One sentence each since 0.131 (the guide in short lines); the longer words are in spec 08.
    static let steps: [(title: String, says: String)] = [
        ("Save a backup", "Settings \u{25B8} Save a backup now, and again once the trip is set up."),
        ("Tidy your things", "Care \u{25B8} All your things \u{00B7} table: give your things their weights and places."),
        ("Build your templates", "One per activity or need, from your things or typed new."),
        ("Create the trip", "Home \u{25B8} \u{FF0B} New trip: a name, the dates, the templates and Travelling by."),
        ("Pack", "Group by From where to fetch room by room, then Into to fill each bag."),
        ("Go, use, review", "On site keeps what you buy and leave; back home, Review what you did not use."),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(FirstTripCard.title).font(.system(.body, weight: .semibold)).foregroundStyle(Theme.ink)
                .accessibilityIdentifier("quickstart-title")
            ForEach(Array(FirstTripCard.steps.enumerated()), id: \.offset) { n, step in
                HStack(alignment: .top, spacing: 12) {
                    Text("\(n + 1)").font(.system(.body, weight: .semibold)).foregroundStyle(.white)
                        .frame(width: 30, height: 30)
                        .background(Circle().fill(AppSection.home.color))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(step.title).font(.system(.body, weight: .semibold)).foregroundStyle(Theme.ink)
                        Text(step.says).font(.system(.callout)).foregroundStyle(Theme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("quickstart-step-\(n)")
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12).fill(AppSection.home.color.opacity(0.08)))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppSection.home.color, lineWidth: 1.2))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("guide-quickstart")
    }
}

