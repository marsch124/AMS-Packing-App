import SwiftUI
import PackingCore
import PackingLibrary

// What a pouch's page and the page of two pouches share (0.139): the three figures and a thing's line.

extension EDCRow {
    /// Still something to do: not packed, not charged, or care due. Left behind is nothing to do.
    var needsHim: Bool { waits }
}

/// Packed, charge, care: how it stands.
struct EDCGauges: View {
    let s: EDCStatus
    let id: String
    var body: some View {
        HStack(spacing: 8) {
            gauge(.packed, "\(s.packed) of \(s.total)", "packed", s.allPacked, "\(id)-gauge-packed")
            gauge(.charge, s.batteries == 0 ? "None" : "\(s.charged) of \(s.batteries)", s.batteries == 0 ? "to charge" : "charged",
                  s.charged == s.batteries, "\(id)-gauge-charged")
            gauge(.care, s.careDue == 0 ? "OK" : "\(s.careDue) due", "care", s.careDue == 0, "\(id)-gauge-care")
        }
    }

    private func gauge(_ kind: EDCBadge.Kind, _ figure: String, _ word: String, _ right: Bool, _ id: String) -> some View {
        let tint: Color = [.packed: EDCLook.packedFill, .charge: EDCLook.chargeFill, .care: EDCLook.careFill][kind] ?? EDCLook.packedFill
        return HStack(spacing: 6) {
            EDCBadge(kind: kind)
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 3) {
                    Text(figure).font(.system(.callout, weight: .semibold)).foregroundStyle(Theme.ink).lineLimit(1).minimumScaleFactor(0.8)
                    // Right: a green tick beside it; the icon keeps its own colour.
                    if right { IconMark(path: EDCMark.tick, size: 14, weight: 3).foregroundStyle(EDCLook.go) }
                }
                Text(word).font(.system(.caption)).foregroundStyle(Theme.muted).lineLimit(1).minimumScaleFactor(0.8)
            }
        }
        .padding(.vertical, 5).frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 10).fill(tint.opacity(0.13)))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(id)
    }
}

/// One thing: its tick, its photo and name (they open it), Charge or Move here, and \u{2298}. `id` starts the
/// names of its parts: "edc" on a pouch's page, "both" on the page of two.
struct EDCRowView: View {
    let row: EDCRow
    let n: Int
    let id: String
    let tint: Color
    let pictures: Bool
    /// The pouches it belongs to, on the page of two.
    var pouches: [EDCPouch] = []
    let tick: () -> Void
    let charge: () -> Void
    let aside: () -> Void
    let open: () -> Void

    var body: some View {
        let r = row
        HStack(spacing: 8) {
            // Left behind: the tap takes it back first, as in a grab list.
            Button { if !r.broken.isEmpty { open() } else if r.aside { aside() } else { tick() } } label: {
                TickCircle(on: r.packed, tint: tint, ring: r.aside || !r.broken.isEmpty ? Theme.line : nil).scaleEffect(1.15)
                    .frame(width: 28).frame(minHeight: Metrics.row + 4).contentShape(Rectangle())
            }
            .buttonStyle(.plain).focusEffectDisabled()
            .accessibilityIdentifier("\(id)-tick-\(n)")
            .accessibilityLabel(!r.broken.isEmpty ? "\(r.item.name), \(r.broken)" : r.aside ? "\(r.item.name), not this time" : r.packed ? "\(r.item.name), packed" : "\(r.item.name), not packed")
            .accessibilityAddTraits(r.packed ? .isSelected : [])
            if pictures { ThingPhotoThumb(item: r.item, id: "\(id)-thing-\(n)-photo", big: true, open: open) }
            Button(action: open) {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 5) {
                        Text(r.item.name).font(.system(.body, weight: .medium)).foregroundStyle(r.aside || !r.broken.isEmpty ? Theme.muted : Theme.ink)
                            .strikethrough(r.aside, pattern: .solid, color: Theme.muted)
                            .lineLimit(2).multilineTextAlignment(.leading)
                        ForEach(pouches) { p in IconMark(path: EDCLook.icon(p.icon), size: 16).foregroundStyle(EDCLook.tint(p.colour)).accessibilityLabel(p.short) }
                    }
                    if r.aside {
                        Text("not this time").font(.system(.footnote, weight: .semibold)).foregroundStyle(Theme.muted)
                    }
                    if Library.isEDCExample(r.item) {
                        Text("Example").font(.system(.footnote)).foregroundStyle(Theme.muted)
                    }
                    EDCThingNotes(thing: r.item, broken: r.broken, quiet: r.aside)
                    if !r.elsewhere.isEmpty {
                        Text("Now in \(r.elsewhere)").font(.system(.footnote, weight: .semibold)).foregroundStyle(AppSection.home.color)
                    }
                    if r.charged == false, !r.aside { EDCChargedLine(thing: r.item) }
                    if !r.careDue.isEmpty, !r.aside {
                        HStack(spacing: 4) {
                            EDCBadge(kind: .care, size: 18)
                            Text(r.careDue).font(.system(.footnote, weight: .semibold)).foregroundStyle(EDCLook.care)
                                .multilineTextAlignment(.leading)
                        }
                    }
                }
                .frame(maxWidth: .infinity, minHeight: Metrics.row + 4, alignment: .leading).contentShape(Rectangle())
            }
            .buttonStyle(.plain).focusEffectDisabled()
            .accessibilityIdentifier("\(id)-thing-\(n)")
            if r.aside {
                EmptyView()
            } else if !r.elsewhere.isEmpty {
                Button("Move here", action: tick)
                    .buttonStyle(SmallOutlineButtonStyle(tint: tint)).focusEffectDisabled()
                    .accessibilityIdentifier("\(id)-move-\(n)")
            } else if let charged = r.charged {
                Button(action: charge) {
                    HStack(spacing: 4) {
                        EDCBadge(kind: .charge, size: 20)
                        Text(charged ? "Charged" : "Charge")
                    }
                }
                .buttonStyle(SmallOutlineButtonStyle(tint: charged ? EDCLook.go : EDCLook.charge)).focusEffectDisabled()
                .accessibilityIdentifier("\(id)-charge-\(n)")
                .accessibilityValue(charged ? "Charged" : "Not charged")
            }
            if r.broken.isEmpty {
                Button(action: aside) {
                    AsideMark(back: r.aside).onGrid(Metrics.glyph)
                        .frame(width: Metrics.lineButton - 8).frame(minHeight: Metrics.row + 4).contentShape(Rectangle())
                }
                .buttonStyle(.plain).focusEffectDisabled()
                .accessibilityIdentifier("\(id)-aside-\(n)")
                .accessibilityLabel(r.aside ? "Take \(r.item.name) along after all" : "Leave \(r.item.name) behind, just this time")
            }
        }
        .padding(.vertical, 2)
    }
}

/// "Charged 24 Dec" under a battery's name; after three months "Resting, charged 24 Sep".
struct EDCChargedLine: View {
    let thing: Item
    var body: some View {
        let words = Library.chargedWords(thing, today: Today.local)
        if Library.isResting(thing, today: Today.local) {
            Text("Resting, \(words.prefix(1).lowercased() + words.dropFirst())")
                .font(.system(.footnote, weight: .semibold)).foregroundStyle(EDCLook.charge).multilineTextAlignment(.leading)
        } else if !words.isEmpty {
            Text(words).font(.system(.footnote)).foregroundStyle(Theme.muted)
        }
    }
}
