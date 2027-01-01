import SwiftUI
import PackingLibrary

// The emergency page in the language of the country he is in (0.143, his pick 22). All of it is in the app, so it
// opens without the internet. His own words are never translated: they stand as he wrote them, and beside them only
// what the app knows for sure ("nuts = frutos secos").

/// The country: the one he chose himself while the time zone is the same, else by the device's time zone. "" = not known:
/// then he is asked. 🚨 Never another country's number in its place.
enum EmergencyPlace {
    static let key = "ams.emergency.country", zoneKey = "ams.emergency.countryZone"
    private static var zone: String { AMSPackingApp.testing ? (ProcessInfo.processInfo.arguments.contains("-unknownCountry") ? "Asia/Ho_Chi_Minh" : "Europe/Madrid") : TimeZone.current.identifier }
    static var here: String { EmergencyAbroad.country(zone: zone) }
    static var now: String {
        let d = UserDefaults.standard, mine = d.string(forKey: key) ?? ""
        return !EmergencyAbroad.name(mine).isEmpty && d.string(forKey: zoneKey) == zone ? mine : here
    }
    static func keep(_ code: String) { UserDefaults.standard.set(code, forKey: key); UserDefaults.standard.set(zone, forKey: zoneKey) }
}

struct EmergencyAbroadScreen: View {
    @EnvironmentObject var model: LibraryModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var country = EmergencyPlace.now
    @State private var problem = ""
    @State private var paper: EDCPaper?

    var body: some View {
        let red = EmergencyLook.tint, card = model.library.emergencyCard(country: country)
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Text(card?.title ?? "Emergency").font(.system(.title2, weight: .bold)).foregroundStyle(red).lineLimit(1).minimumScaleFactor(0.7)
                Spacer(minLength: 4)
                Button("Done") { dismiss() }
                    .buttonStyle(HeaderButtonStyle(tint: AppSection.home.color)).focusEffectDisabled()
                    .pageKey(.cancelAction).commandS { dismiss() }.accessibilityIdentifier("abroad-done")
            }
            .padding(16)
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    DropDown(title: "Country", heading: .beside, options: EmergencyAbroad.choices.map { ($0.code, $0.name) }, selected: country, id: "abroad-country", tint: AppSection.home.color, blank: country.isEmpty ? "Choose the country" : nil) {
                        country = $0; EmergencyPlace.keep($0); problem = ""
                    }
                    if card == nil {
                        Text("The app does not know which country you are in. Choose it above.").font(.system(.callout, weight: .semibold)).foregroundStyle(Theme.ink)
                            .fixedSize(horizontal: false, vertical: true).accessibilityIdentifier("abroad-unknown")
                        Text("Not in the list? The app has no checked number for it. In many countries a mobile phone reaches help on 112.").font(.system(.callout)).foregroundStyle(Theme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if let card {
                        Text(EmergencyPlace.here == country ? "Your \(SyncCard.device)\u{2019}s time is \(card.country)\u{2019}s. In \(card.language)." : "In \(card.language).")
                            .font(.system(.footnote)).foregroundStyle(Theme.muted).accessibilityIdentifier("abroad-language")
                        HStack(spacing: 8) { ForEach(Array(card.numbers.enumerated()), id: \.offset) { n, x in number(x, ["Ambulance", "Police", "Fire"][n], single: card.numbers.count == 1, n) } }
                        if !problem.isEmpty { Text(problem).font(.system(.subheadline, weight: .semibold)).foregroundStyle(red).accessibilityIdentifier("abroad-problem") }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(card.help).font(.system(.title3, weight: .semibold)).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true).accessibilityIdentifier("abroad-help")
                            ForEach(card.others, id: \.self) { Text($0).font(.system(.body, weight: .semibold)).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true) }
                            if !card.speaks.isEmpty {
                                Text(card.speaks).font(.system(.title3)).foregroundStyle(Theme.ink)
                                Text("I need a doctor. Please call an ambulance. I speak English.").font(.system(.footnote)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        if !card.contacts.isEmpty {
                            heading(card.callTitle, AppSection.home.color)
                            EDCCardsBox {
                                ForEach(card.contacts) { c in
                                    HStack { Text(c.name).foregroundStyle(Theme.ink); Spacer(minLength: 8); Text(c.phone).fontWeight(.semibold).foregroundStyle(AppSection.home.color) }
                                        .font(.system(.body)).padding(.vertical, 6).textSelection(.enabled)
                                }
                            }
                        }
                        if !card.medical.isEmpty {
                            heading(card.medicalTitle, EmergencyLook.medical)
                            EDCCardsBox {
                                VStack(alignment: .leading, spacing: 4) {
                                    ForEach(Array(card.medical.enumerated()), id: \.offset) { Text($1).font(.system(.body)).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true) }
                                    ForEach(Array(card.known.enumerated()), id: \.offset) { n, s in
                                        Text(s).font(.system(.body, weight: .semibold)).foregroundStyle(EmergencyLook.medical).fixedSize(horizontal: false, vertical: true).accessibilityIdentifier("abroad-known-\(n)")
                                    }
                                }
                                .padding(.vertical, 6)
                            }
                            if card.language != "English" {
                                Text("Your own words are not translated. Below them are the ones the app knows for sure.").font(.system(.footnote)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        if card.language == "English" {
                            Text("This page is in English for \(card.country).").font(.system(.footnote)).foregroundStyle(Theme.muted)
                        }
                        EDCPaperButtons(paper: paper, needs: "", id: "abroad").padding(.top, 4)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 16).padding(.bottom, 24)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .onChange(of: card, initial: true) { _, c in paper = c.flatMap { EDCPaper.make("Emergency \($0.country)", [AnyView(AbroadPaper(card: $0))]) } }
        .holdsPageKeys().accessibilityElement(children: .contain).accessibilityIdentifier("abroad-page")
        #if os(macOS)
        .frame(minWidth: 480, minHeight: 560)
        #endif
    }

    private func heading(_ s: String, _ tint: Color) -> some View { Text(s).font(.system(.headline)).foregroundStyle(tint).padding(.top, 2) }

    /// On the iPhone a tap calls; the system asks first.
    @ViewBuilder private func number(_ n: EmergencyCard.Number, _ english: String, single: Bool, _ k: Int) -> some View {
        let words = VStack(spacing: 0) {
            if !single { Text(n.name).font(.system(.footnote, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.6) }
            Text(n.number).font(.system(size: single ? 48 : 30, weight: .heavy)).lineLimit(1).minimumScaleFactor(0.6)
            if !single { Text(english).font(.system(.footnote)) }
        }
        .foregroundStyle(.white).padding(.vertical, 8).padding(.horizontal, 4).frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 14).fill(EmergencyLook.fill)).contentShape(Rectangle())
        #if os(iOS)
        Button {
            problem = ""
            guard let url = URL(string: "tel:\(n.number)") else { return }
            openURL(url) { ok in if !ok { problem = "This device cannot call. Call \(n.number) from a phone." } }
        } label: { words }
            .buttonStyle(.plain).accessibilityLabel(single ? "Call \(n.number)" : "\(english), call \(n.number)").accessibilityIdentifier("abroad-number-\(k)")
        #else
        words.accessibilityElement(children: .combine).accessibilityIdentifier("abroad-number-\(k)")
        #endif
    }
}

private struct AbroadPaper: View {
    let card: EmergencyCard
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack { Text(card.title).font(.system(size: 30, weight: .bold)).foregroundStyle(EDCInk.red); Spacer(); Text(card.country).font(.system(size: 18, weight: .semibold)) }
            HStack(spacing: 12) {
                ForEach(Array(card.numbers.enumerated()), id: \.offset) { _, n in
                    VStack(spacing: 0) {
                        if !n.name.isEmpty { Text(n.name).font(.system(size: 13, weight: .semibold)) }
                        Text(n.number).font(.system(size: 40, weight: .heavy))
                    }
                    .foregroundStyle(.white).padding(.horizontal, 20).padding(.vertical, 6).background(RoundedRectangle(cornerRadius: 12).fill(EDCInk.red))
                }
            }
            Text(card.help).font(.system(size: 20, weight: .semibold))
            ForEach(card.others, id: \.self) { Text($0).font(.system(size: 16, weight: .semibold)) }
            if !card.speaks.isEmpty { Text(card.speaks).font(.system(size: 18)) }
            if !card.contacts.isEmpty {
                part(card.callTitle) {
                    ForEach(card.contacts) { c in HStack { Text(c.name); Spacer(); Text(c.phone).fontWeight(.bold) }.font(.system(size: 15)).lineLimit(1).minimumScaleFactor(0.6) }
                }
            }
            if !card.medical.isEmpty {
                part(card.medicalTitle) {
                    Text(card.medical.joined(separator: "\n")).font(.system(size: 15)).minimumScaleFactor(0.4)
                    if !card.known.isEmpty { Text(card.known.joined(separator: "\n")).font(.system(size: 15, weight: .bold)).minimumScaleFactor(0.4).layoutPriority(1) }
                }
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(EDCInk.ink).padding(40)
        .frame(width: EDCSheet.page.width, height: EDCSheet.page.height, alignment: .topLeading)
    }
    private func part<C: View>(_ title: String, @ViewBuilder _ c: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.system(size: 13, weight: .bold)).foregroundStyle(EDCInk.grey); c(); EDCInk.line.frame(height: 1).padding(.top, 4)
        }
    }
}
