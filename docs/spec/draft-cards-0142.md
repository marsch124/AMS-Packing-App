# Draft for 0.140: trips and cards of the EDC pouches

Texts to move into Releases.swift, GuideTopics.swift and the spec when 0.140 is put together; then remove this file.

## What's new

New
- **Take a pouch on a trip.** On a pouch, More, Take it on a trip: a tap puts the pouch on that trip's packing list as one line, without the things in it. On the trip, + Add shows your pouches too.
- **The pouch's line on the trip** shows its icon and how it stands ("5 of 8 packed"). A tap there opens the pouch. The tick stays yours.
- **On the trip twice?** A pouch goes on a trip only once. When a thing in the pouch is also a line of its own on that trip, the pouch's line says so. Nothing is changed for you.
- **What is in the pouch counts on the trip.** The airport check, the date check and To buy look inside the pouch, and its things are in the bag's weight. A thing with no weight is named on the line. A thing that is also its own line counts once. What you left behind this time does not count.
- **A pouch with a new name** gets it on trips still ahead too, unless you ticked or changed the line.
- **Card for lost and found.** A card as big as a credit card with the pouch's name, your name, phone and mail, and "Please call if you find this" in English, Swedish and Spanish. You pick the languages and the pouches. Ten cards fit on one A4 page, with lines to cut along.
- **Labels with a code.** Three sizes on A4. The iPhone's camera opens that pouch in the app. Your 12 mm label printer is on the same page.
- **Share as a page.** The pouch as a PDF: its photos, its things with small pictures, how many, and what care is due. Share or print it; on the Mac you can also save it.
- **Emergency page.** In the EDC frame on Home, and in a pouch's More: 112, who to call for you, allergies and medicines, and what is in your first aid kit. It works without the internet and can be printed. What you leave empty is not shown. A first aid kit that is gone or not in use is said, on the page and on paper.
- **The number it calls** is shown beside a contact when it is not just what you typed: "+46 (0)70 000 00 00" calls +46700000000.
- On the iPhone you can pick a contact from your Contacts. The app gets only the number you tap.

Changed
- The details for the lost-luggage desk are now used for the card too. You type them once.
- The camera on a pouch's label opens the pouch, not the page of the thing.
- A label whose pouch is gone says so instead of doing nothing. When two pouches are merged, both printed labels open the one that stays.

## Signs in this app

- A pouch's icon under a line on a trip: this line is a pouch. The words beside it say how it stands; a tap opens it.
- A green tick beside those words: the pouch is ready (All Systems Go). It is not the trip's own tick.
- Red "Emergency" in the EDC frame: opens the emergency page.
- On the emergency page, gold is allergies and medicines, brown is the first aid kit.

## Specification

### A pouch on a trip
- The line is the pouch's own thing on the trip, made by `addOwnThing` as any thing of his: `custom`, `sourceItemId` = the pouch's id. `kitContents` is never written; the pouch never becomes a kit.
- The line's id is `edc-<pouch id>`, so a pouch put on the same trip on two devices is one record and one line.
- Never twice: `addEDCToTrip` and `addOwnThing` refuse when a line has that `sourceItemId`, or has no source and the same name. A line set aside counts as being on the trip. Typing the pouch's name in + Add says "is already on this trip".
- `edcLines(tripId:today:)` gives each pouch line its status and the names of its things that are lines of their own (set aside ones do not count). A reviewed trip shows no status, no "also a line of its own" and no word about weights: how it is now says nothing about then.
- What is in it (`insideEDC`, read only): the cabin check, the date check, To buy and the weight read the pouch's things in use, not set aside, and what a kit in it holds. A thing counts once: not here when it, or the kit that holds it, is a line of its own not set aside; in two pouches on the trip, in the one it is in now, else the first. A thing in a kit that lies in one pouch and by itself in another counts in the kit, unless the kit is left behind.
- Weight: each thing's weight times how many of it, added to the pouch's own. "Weight counted without: Pen" names up to three things with no weight, "and 2 more"; "The weight of what is in it is not known." when none has one. The first review keeps the grams on the line (`edcGrams`); a trip reviewed before 0.140 has none.
- A new name follows (`renameEDCLines`) to its line on trips still ahead that is not ticked, not changed and has the old name.
- Two records of the same `edc-` line, made before either device saw the other's: one line, ticked when either is.
- A check reads the trip's pouches once (`edcOnTrip`) and hands them on; a trip with no pouch line does no more than that.
- Two pouches merged: the line of the one that goes takes the name of the one that stays, by the same rule.
- The trips offered: under way or coming up, soonest first.
- The trip's tick and the pouch's own ticks never change each other.

### Paper
- A4 (595 x 842 points), always light, drawn into one PDF; the pages on screen are drawn from that PDF. Print, Share, and on the Mac Save. Printed at its own size on the Mac; the iPhone's print page decides itself.
- Card: 85.6 x 54 mm, 2 x 5 on a page. Labels: 40 x 18, 60 x 25 and 90 x 40 mm. The outer 10 mm stay empty.
- The card's name, phone and mail are `meta["lostDesk"]` (spec 06), in his private synced store and his backup, never in the code. Without a phone number nothing is printed and the page says why. Languages and label size are kept on each device.
- A shared page is written to a folder of its own under the temporary Share folder and removed a minute after the share is closed (at once when the Mac's share is cancelled). Each start of the app clears the whole Share folder.
- A label with no pouch or thing: once the library is read the waiting code is dropped and the app says "This label's pouch or thing is not on this iPhone. If you have just printed it, scan again in a minute." (on the Mac: "this Mac"; the code does not tell which it was). While iCloud is still working it says that the pouch is not here yet, scan again.
- A label printed on the other device a moment ago opens its thing before the code has come: with no thing holding the code, the one that would get it is meant.
- Merging two things keeps the other's code in `labelCodesToo`; both labels open the one that stays, and no new label gets such a code.
- A label's code is `AMSPACKING://T/<code>`, the link things already have; no new link was needed. The code is saved on the pouch before anything is printed.

### The emergency page
- Its door on Home is the last line of the EDC frame, under the pouches at the right; Charge tonight keeps the frame's first line. In a pouch's More the lines stand in three groups: check, take or print, emergency.
- Kept in `meta`, one record for each part, so it is in his private iCloud database and on both devices: `emergency.contact.<id>` {name, phone, order}, `emergency.medical` (his words), `emergency.aid` (the id of a thing or pouch).
- A backup carries them in `prefs.emergency`. Restoring one without them keeps the page that is on the device. Older versions keep these records but do not show them, and a backup made by an older version leaves them out.
- Save writes only what he changed since the page opened. Two devices changing two contacts keep both. When both changed the free words, every line of both stays; also when both wrote them before iCloud brought the other's (`mergeEDCTwins`: the newer one's lines first, the same on both devices).
- The two rows of such a pair (also of a pouch's line) are never deleted, only written alike: two devices editing at the same moment could otherwise each delete the other's row, and the words with them. iCloud can bring the rows one after the other, so each device remembers what it last knew a pair to say (a number made from the words, not the words; `edcTwins` in its settings). A row that still says that is the old copy: the newest row is taken as it is, and a line removed or a pouch unticked on the other device stays so. With no such memory, or with more rows than it knew, the rows are merged; a pair taken away here is forgotten.
- When the other device's save of the page replaces one made here, the app says that your emergency page was also changed there (`Block.emergency`). The order alone is not told.
- A contact removed on the other device stays removed when only the order changed here; with its name or number changed here it stays.
- An empty page, or one whose first aid kit is missing, says "iCloud is still working…" until iCloud is up to date.
- While Edit holds changes, a label, a tapped reminder or a Shortcut waits: "Save or cancel first. Then it opens." It opens after Save or Cancel.
- The number called: the digits, with a leading + (also in brackets). After + or 00 a "(0)" goes. It ends at the first comma, semicolon or letter. A "/" ends it too, except after an area code of up to 7 digits that at least 5 more follow ("0600/123 45 67" is one number); what starts with 0 or + after it is a second number. With a "/" the page always says what it calls. Words in front of the number are skipped.
- A contact needs a name and a number with digits; Save says which is missing and writes nothing.
- First aid kit: a pouch's things, or what a kit holds, or the names written in the thing. One that is gone or no longer in use is said on the page, on paper and in Edit.
- 112 and the contacts call through `tel:`; the iPhone asks first. The Mac shows the numbers only.
- Contacts are picked with the system's own page on the iPhone (no permission). On the Mac they are typed.
