# Draft for 0.142: trips and cards of the EDC pouches

Texts to move into Releases.swift, GuideTopics.swift and the spec when 0.142 is put together; then remove this file.

## What's new

New
- **Take a pouch on a trip.** On a pouch, More, Take it on a trip: a tap puts the pouch on that trip's packing list as one line, without the things in it. On the trip, + Add shows your pouches too.
- **The pouch's line on the trip** shows its icon and how it stands ("5 of 8 packed"). A tap there opens the pouch. The tick stays yours.
- **On the trip twice?** A pouch goes on a trip only once. When a thing in the pouch is also a line of its own on that trip, the pouch's line says so. Nothing is changed for you.
- **Card for lost and found.** A card as big as a credit card with the pouch's name, your name, phone and mail, and "Please call if you find this" in English, Swedish and Spanish. You pick the languages and the pouches. Ten cards fit on one A4 page, with lines to cut along.
- **Labels with a code.** Three sizes on A4. The iPhone's camera opens that pouch in the app. Your 12 mm label printer is on the same page.
- **Share as a page.** The pouch as a PDF: its photos, its things with small pictures, how many, and what care is due. Share or print it; on the Mac you can also save it.
- **Emergency page.** In the EDC frame on Home, and in a pouch's More: 112, who to call for you, allergies and medicines, and what is in your first aid kit. It works without the internet and can be printed. What you leave empty is not shown.
- On the iPhone you can pick a contact from your Contacts. The app gets only the number you tap.

Changed
- The details for the lost-luggage desk are now used for the card too. You type them once.
- The camera on a pouch's label opens the pouch, not the page of the thing.

## Signs in this app

- A pouch's icon under a line on a trip: this line is a pouch. The words beside it say how it stands; a tap opens it.
- A green tick beside those words: the pouch is ready (All Systems Go). It is not the trip's own tick.
- Red "Emergency" in the EDC frame: opens the emergency page.

## Specification

### A pouch on a trip
- The line is the pouch's own thing on the trip, made by `addOwnThing` as any thing of his: `custom`, `sourceItemId` = the pouch's id. `kitContents` is never written; the pouch never becomes a kit.
- The line's id is `edc-<pouch id>`, so a pouch put on the same trip on two devices is one record and one line.
- Never twice: `addEDCToTrip` and `addOwnThing` refuse when a line has that `sourceItemId`, or has no source and the same name. A line set aside counts as being on the trip. Typing the pouch's name in + Add says "is already on this trip".
- `edcLines(tripId:today:)` gives each pouch line its status and the names of its things that are lines of their own (set aside ones do not count). A reviewed trip shows no status: how it stands now says nothing about then.
- The trips offered: under way or coming up, soonest first.
- The trip's tick and the pouch's own ticks never change each other.

### Paper
- A4 (595 x 842 points), always light, drawn into one PDF; the pages on screen are drawn from that PDF. Print, Share, and on the Mac Save. Printed at its own size on the Mac; the iPhone's print page decides itself.
- Card: 85.6 x 54 mm, 2 x 5 on a page. Labels: 40 x 18, 60 x 25 and 90 x 40 mm. The outer 10 mm stay empty.
- The card's name, phone and mail are `meta["lostDesk"]` (spec 06), in his private synced store and his backup, never in the code. Without a phone number nothing is printed and the page says why. Languages and label size are kept on each device.
- A label's code is `AMSPACKING://T/<code>`, the link things already have; no new link was needed. The code is saved on the pouch before anything is printed.

### The emergency page
- Kept in `meta`, one record for each part, so it is in his private iCloud database and on both devices: `emergency.contact.<id>` {name, phone, order}, `emergency.medical` (his words), `emergency.aid` (the id of a thing or pouch).
- A backup carries them in `prefs.emergency`. Older versions keep these records but do not show them, and a backup made by an older version leaves them out.
- Save writes only what he changed since the page opened. Two devices changing two contacts keep both. When both changed the free words, every line of both stays.
- A contact needs a name and a number with digits; Save says which is missing and writes nothing.
- First aid kit: a pouch's things, or what a kit holds, or the names written in the thing. One that is no longer in use is not shown, and Edit says so.
- 112 and the contacts call through `tel:`; the iPhone asks first. The Mac shows the numbers only.
- Contacts are picked with the system's own page on the iPhone (no permission). On the Mac they are typed.
