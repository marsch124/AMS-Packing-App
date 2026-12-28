# Draft for 0.141: the notebook

Texts to move into `Releases.swift` (What's new), `GuideTopics.swift` (Signs in this app) and section 18 of
`02-home-grab-lists.md`. Then delete this file.

## What's new (plain words)

- New: **Notebook shelf.** Every page you scan is kept, by notebook or by date. Tap a page to see it over the whole screen, share it or remove it. A switch turns the keeping off.
- The shelf stays on the device you scan with. It is not on your other devices and not in Packing's backup file.
- New: **Search your handwriting** on the shelf, in English and Swedish. It is read on your device and never sent anywhere. Handwriting is not always read right.
- New: **Your own icons.** Up to two, each with a name and one of the app's drawings, printed above the four. Circle one: the page is kept on the shelf in a folder of that name.
- New: **Running number.** Each printed notebook has its number and date, small on every page. The shelf groups by it.
- New: **Lines, dots or squares** to write on.
- New: **A5 and A6 notebooks**, on their own paper or two and four on one A4 to cut apart, each with its own number.
- New: **Your week** on page 1: seven small days with their dates, for the week you pick.
- New: **A pouch's list** on page 8, to tick with a pen.
- New: **How to fold**, drawn step by step, for the booklet and for folding only.
- Changed: the page remembers your last choices and opens ready to print, with Print and Scan at the top.
- Sheets you printed before still scan as they did.

## Signs in this app

- Three books on a board, brown: the notebook shelf; also what your own icons do.
- A sheet with a folded corner, violet: how to fold the notebook.
- In the folding pictures: dashed line = a fold, thick line = the cut, violet = what your hands do.
- Green tick with "Kept": the page is on the shelf. Green tick with "Sent": it is in the other app.

## Spec text (section 18, Notebook)

**Files.** `Notebook.swift` (drawing, reading, handwriting), `NotebookRegister.swift` (numbers, own icons, the code, the week),
`NotebookShelf.swift` (the pages kept), `NotebookScreen.swift`, `NotebookShelfScreen.swift`, `NotebookIconsScreen.swift`, `NotebookFolds.swift`.

**The paper.** One design, a part of 210 × 298 points (A4 / 8), made smaller for A5 (× 0.707) and A6 (× 0.5); words shrink less
(× 1.15 and 1.3 of that). The same 8 parts, so a page is 74 × 105 mm on A4, 52 × 74 on A5, 37 × 52 on A6. A5 and A6 are printed on
A4 (two on it upright, four on it lying, thick lines to cut along, each notebook its own number) or on paper of their own size.
The iPhone asks the printer for the paper nearest to that. To write on: dots or squares every 5 mm on every size, or lines every 6 mm (5 on A6).
Part 1 may be a week (Monday first, ISO week number, the weeks from this one to eight ahead; kept as "so many weeks ahead", so
"This week" is always this week). Part 8 may be a pouch's list: its things as on its page, one or two columns; more than fit end in "and N more", and the page says so before printing.

**The code.** 20 signs, the most a 21 × 21 square code holds: `AMSN`, page 1–8, one sign for size, pattern, week and list, the notebook's id
(4 signs), its number (3, base 36), its start day (3, days since 1 Jan 2026, base 36), the ids of his own icons (2 + 2, `--` = none).
The foot is where it was; his own icons stand in a row 42 points above it. A sheet printed until 0.140 carries `AMSPACKING-P<page>` and
reads as before: no number, no own icons. Versions before 0.141 cannot read the new sheets.

**Numbers.** One above the highest known here, from the printed ones (synced) and the pages on this device's shelf. Taken only when
the printer says it printed; a print cancelled leaves no gap. The hidden id, not the number, tells notebooks apart: two
devices printing before they have synced may both print a 7, their pages never mix, and the shelf then adds where each was printed.
Kept in the library's notes (`meta`): `notebook:<id>` {number, start, size, pattern, device, icons}, one note a notebook, and
`notebookIcons` [{id, name, icon}]. Both are in the backup (`prefs.notebooks`); a restore keeps the numbers an older file does not have.
They do not count as "something in the library" for the first-run doors.

**Own icons.** Two at most, a name of 14 letters, a drawing from the template icons. Circled, the page is shelved in a folder of that
name, also with the switch off. The folder is known by the icon's id: renamed, the folder's name follows; removed, its pages and
folder stay. A printed sheet keeps its icons.

**The shelf.** One folder on the device, `Application Support/AMS Packing/Notebook pages`: `<id>.jpg` (2000 pixels the long way, quality
0.75, about 0.2 to 0.6 MB) and `<id>.json` (page, time, notebook, folders, words; unknown keys stay). Not in the synced store, on purpose: every
change there reads all pictures again, AMS Inventory and Worth a look offer a picture that belongs to no thing for removal, and one refused
record stops the whole sync. So it is on one device only, not in Packing's backup file, and gone when the app is removed; the
app says so on the shelf. The picture is written first, then its note; a picture without a note is still shown. A folder that cannot be
read says so and never looks empty. Remove asks, then deletes the file: there is no undo. Scanning a page again keeps both.

**Handwriting.** Apple's text recognition on the device (`VNRecognizeTextRequest`, accurate, en-US and sv-SE, those the device
has). The printed words of the page are covered first, all but the names on a pouch's list. Read one page after another after a scan; a page not read yet is tried again when the shelf opens. The search
wants every word typed, ignores capitals and accents, and looks in the words, the folders and "notebook 12".

**Limits.** Four A6 notebooks on an uncut A4 are too small to scan at once: cut them apart first. One scan of two uncut A5 works.
A page of an A6 is 37 × 52 mm; its icons are 3 mm.

**Tests.** `NotebookTests` (8); screen test `testNotebookShelf` (`-uiTestingEDC`; there Print takes the number without a printer).
