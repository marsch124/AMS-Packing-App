import Foundation
import PackingCore

// Done headings turn green and fold (0.87) — in an open grab list, a heading of HIS whose things
// are all in hand turns green with a check and folds to that one line, like the groups on a trip
// (0.82's green ring, spec 07 part 20). His yes, 15 Oct 2026, to: "Done headings turn green and
// fold: in a grab list, when everything under a heading is in hand, it turns green and folds to
// one line, like the groups on a trip. You scroll less at the door."
//
// THE RULE (decided by the build):
//   • A heading's things are "to take" unless skipped ⊘; it is DONE when at least one of them is
//     in hand and every one to take is — exactly the whole list's own "All there" rule
//     (`GrabState.isComplete`), asked of the heading's things alone. So a skipped thing counts as
//     done (it does not hold its heading open).
//   • 0.130 (his ask, 28 Nov 2026: "Fold a section when all items are either checked off or noted
//     as not this time"): a heading whose things are ALL skipped is SET ASIDE — not done (nothing
//     under it is in hand, so no green check) but it folds too, grey, and its own ⊘ (now ↻) takes
//     them all back in one tap. Until 0.130 it stayed open "so a skip can be taken back".
//     A heading folds when it is done OR set aside: everything under it is in hand or skipped.
//   • Only a heading of his folds. The things above his first heading stand under none and never
//     fold; a list without headings is one plain run, as before.
//   • Nothing still to take is ever hidden: only a done heading folds, and the moment one of its
//     things is unticked (or a skip taken back) it is no longer done and opens.
//   • A tap on a folded heading opens it (to untick something); it stays open while it is done
//     and he leaves it so. Once it is no longer done that is forgotten, so the next time
//     everything under it is in hand it folds again. A tap on an open done heading folds it.
//   • Nothing is stored: the folds follow the ticks, which are this device's own (`GrabState`);
//     a heading opened by hand is remembered only while the list is open.

/// One of his headings, as far as its things go (0.87).
public struct GrabGroupProgress: Equatable, Sendable {
    /// Its things in hand (ticked and not skipped).
    public var inHand: Int
    /// Its things to take: not skipped.
    public var toTake: Int
    /// All its things, skipped or not (0.130).
    public var things: Int

    public init(inHand: Int, toTake: Int, things: Int? = nil) {
        self.inHand = inHand; self.toTake = toTake; self.things = things ?? toTake
    }

    /// Something under it is in hand and nothing under it is left to take.
    public var done: Bool { toTake > 0 && inHand >= toTake }
    /// Every thing under it is left behind this time (0.130): nothing to take, nothing in hand.
    public var setAside: Bool { things > 0 && toTake == 0 }
    /// Nothing under it is left to take — done or set aside — so it folds (0.130).
    public var settled: Bool { done || setAside }
}

extension GrabState {
    /// How far a group is: its things, read from the list's `items` by their places.
    public func progress(of group: GrabGroup, items: [String]) -> GrabGroupProgress {
        let names = group.rows.filter { $0 >= 0 && $0 < items.count }.map { items[$0] }
        return GrabGroupProgress(inHand: inHand(names), toTake: active(names).count, things: names.count)
    }

    /// The names under a group, read from the list's `items` by their places (0.130).
    public static func names(of group: GrabGroup, items: [String]) -> [String] {
        group.rows.filter { $0 >= 0 && $0 < items.count }.map { items[$0] }
    }

    /// ⊘ on a heading (0.130, his ask of 28 Nov 2026: "Ability to set not this time for a complete
    /// section, such as the Brompton"): every thing under it is left behind just this once, its
    /// ticks cleared, as ⊘ on each would. When they are ALL left behind already, the same button
    /// (↻) takes every one of them along again, unticked.
    public func groupSkipToggled(_ names: [String], now: Date = Date()) -> GrabState {
        guard !names.isEmpty else { return self }
        var s = self; s.at = now
        if names.allSatisfy(skipped.contains) {
            s.skipped.removeAll { names.contains($0) }
        } else {
            for n in names where !s.skipped.contains(n) { s.skipped.append(n) }
            s.done.removeAll { names.contains($0) }
        }
        return s
    }
}

extension GrabDefinition {
    /// Can this group fold now — one of his headings, and done or (0.130) set aside?
    public func folds(_ g: Int, _ state: GrabState) -> Bool {
        let all = groups
        guard g >= 0, g < all.count, !all[g].heading.isEmpty else { return false }
        return state.progress(of: all[g], items: items).settled
    }

    /// The groups (by their place in `groups`) shown folded: each done heading of his, but those
    /// he opened again by a tap.
    public func foldedGroups(_ state: GrabState, opened: Set<Int>) -> Set<Int> {
        Set(groups.indices.filter { folds($0, state) && !opened.contains($0) })
    }

    /// What stays opened by hand after a change: only the groups still done — one that is not
    /// done any more is forgotten, so it folds again the next time everything under it is in hand.
    public func keptOpen(_ opened: Set<Int>, _ state: GrabState) -> Set<Int> {
        opened.filter { folds($0, state) }
    }
}
