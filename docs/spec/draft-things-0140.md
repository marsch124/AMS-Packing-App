# Draft for 0.140: the things and the care of the EDC pouches

To be moved into Releases.swift (What's new), GuideTopics.swift (Signs in this app) and the EDC section of the
specification. Then this file goes.

## What's new

- **Headings in a pouch.** Before, a pouch was one long list. Now Edit has "A new heading": write it, then drag it to its place. A thing belongs to the heading above it. When everything under a heading is right, it turns green and folds; tap it to open it.
- **Single examples.** Before, the example things came all together with Set up. Now + Add shows the examples of that pouch with their pictures, and you pick one at a time. A thing you have already is used, not added twice.
- **Used up.** Hold a thing in the pouch (right-click on the Mac) and it goes on To buy. The same button is on its page. The thing says "On To buy" until the line is ticked off.
- **Broken.** The same menu, or its page: say in a word what is broken. The check leaves the thing out until you press Fixed. A new one can go on To buy.
- **Tap the photo.** The photo "Packed, open" can carry numbered dots, one for each thing. Tap a dot and that thing opens. "Put numbered dots on it" lets you place and drag them. After a new photo the app asks whether the dots still stand right.
- **Layout lines.** The iPhone's camera shows faint lines for the three photos of a pouch. On both devices, Straighten turns, enlarges and moves a photo under the same lines.
- **Best before.** A thing has a date, on its page under Care. The pouch says it a month before. Once it is over, the pouch is not ready.
- **All care on one page.** The button Care on the EDC frame shows the care of all pouches in order of date, each with Done today.
- **Care day.** Switch it on in All care: one Sunday every three months. On that day the page shows everything due until the next one, and the iPhone reminds you once, at 10:00.
- **How to do the care.** Your own steps, one a line, shown beside Done today.
- **Done on.** Every day a care was done is kept from now on. The last known day is there already.
- **Wish list for each pouch** (More): a name, your words, a link and a photo. Bought makes it a thing in the pouch. The check never asks for a wish.
- **Weight** (More): what the pouch weighs, heaviest first, and which things have no weight yet.
- **The pouch itself** (More): its brand, size, weight, price and shop.
- **Not needed for a year?** (More, and on the pouch when there is something to ask): things not ticked in that pouch for a year, each with Keep and Take out. The counting starts with this version, so the first question comes in a year.

## Signs in this app

- Numbered dot on a pouch's photo: the thing with that number; tap it to see the thing. It has the pouch's colour.
- Orange words "Best before 12 Jan": the date is within a month. "Past its best before date": care is due.
- "Broken: the zip": out of the check until it is fixed. Its circle is grey and there is no Charge and no ⊘.
- "On To buy": a line for it is open on To buy.
- Small grey heading in a pouch: yours. Its ring fills as the things under it are right. Green with a tick: all right, and folded.
- Orange care sign with a number on the EDC frame: how many things have care due. Green: nothing is due.

## Specification (EDC pouches, 0.140)

**Where it is kept.** No new kind of record. All keys are optional; older versions and AMS Inventory keep them unread.

- On the pouch, in its `edc` object: `heads` (id, words, the things under it), `dots` (the photo's id and, for each thing, its place as a part of the picture's width and height), `days` (for each thing the day it was last ticked, first added or kept).
- On the pouch: `edcWishes` (id, name, words, link, photo) and `edcCareDay` (from, at; the same on every pouch, the newest counts).
- On a thing: `edcBroken` (words, day), `careSteps`, `careLog` ("2026-12-28 Oil the hinges").
- Used again: `expiry` for Best before (the same date as Valid until), weight, brand, size, price, currency and shop.

**Headings.** The list of things in the pouch stays plain, so 0.138 shows every thing without headings. A heading stands before the first of its things still in the pouch. A thing added goes last. A heading without things shows only in Edit. A heading or a thing that the other device added while Edit was open is kept. Only what is missing: a heading with nothing missing is not shown.

**Examples.** Offered: the pouch's examples that are not in it, narrowed by what is typed. A thing of the same name in Your things is put in the pouch as it is and stays his.

**Used up.** One open line on To buy for each thing; a line he typed with the same name counts. Nothing is written on the thing: "On To buy" is read from the open line.

**Broken.** Out of the count, Charge tonight, Coming home and the care due. When every thing is broken the pouch says "All broken" and is not ready. A copy of a thing is not broken.

**Not needed for a year.** Counted from the first tick or change after 0.140. A thing is asked about when it was not ticked in this pouch for a year. A pouch not used itself for a year is not asked about. Not shown on the pouch during a check. Keep starts the year again. Take out leaves the thing in Your things.

**Dots.** At most one for each thing, numbered in the pouch's order. They hold for the photo they were placed on; after another photo the app asks: Keep them, Move them, Remove dots.

**Layout lines.** Thirds. Over the iPhone's camera they are a guide, not the exact edge of the picture. A picture that was picked, or any photo on the Mac, has Straighten: turn up to 15 degrees either way, up to three times larger, drag. No empty corner can appear, and the picture keeps its shape.

**Best before.** The last day is still good. Said 30 days before in orange. The day after it counts as care due: the pouch is not ready. In All care it has New date, not Done today.

**All care.** Every care task and date of the things in any pouch, each thing once, by date; tasks never done come last, as no day is known. Done today marks that one task. The figure on the frame counts things. Not there while no thing in a pouch has care or a date. The care of the pouch itself is not in it.

**Care day.** A Sunday, then every 13 weeks. He can choose any of the next 13 Sundays. The reminder is on the iPhone only, once, at 10:00, and not when nothing is due by the next care day. Tapped, it opens All care.

**Care history.** The day is added at every Done today in the pouches or All care. Undo takes it back. Shown newest first, three at a time, together with the last day known from before and the days in the thing's service log.

**Wishes.** The photo is also kept as a paper of the pouch, so clean-ups in 0.138 leave it alone. Bought makes a thing with the words as its note, the link as its shop link, and the photo; if a thing of that name exists, that one is used. Two pouches made one keep the wishes of both.

**Undo.** Each of these is one step.
