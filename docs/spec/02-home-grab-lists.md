# Home, grab lists, Shortcuts, packing reminders and Search

> Verified against the code on 5 Oct 2026 (app 0.61), and brought up to date with the fixes marked 0.62.

Home is the first tab and the screen the app always opens on. In the owner's terms it has two jobs:
**"Grab and go"**, a grid of up to eight *grab lists* (short lists for a quick outing such as a swim,
a bike ride or a run, ticked as each thing is picked up), and **"Create new trip"**. Create new trip
is covered by another file. This file covers everything else on Home and everything reached from it:

- the frame of the app (the tab bar, the version marker, the work done whenever the app returns
  to the front);
- the empty-device screen (the two "doors");
- the grab lists: the tiles on Home, one open list (ticking, skipping, "Ready to go" / "Not yet",
  Start over), editing a list (and deleting one of his own), "only sometimes", the **Grab Lists** screen
  (Home's eight, the waiting ones, making a list, putting one on Home or taking it off, "Which one steps
  back?"), the Action
  button's menu **"Which grab list?"**, and sharing a grab list;
- the countdown card to the next trip;
- the **This Device** count tiles, and at the foot of its side label (0.92) the **sync dot** (section 12b);
- the three Shortcuts actions that open a place (App Intents) — a fourth, "Where is my …?" (0.69), answers in words and opens nothing (spec 06 §3b);
- (0.86) the grab lists under the app icon — held on the iPhone's Home Screen — and in the Mac's Dock icon menu (section 13b);
- packing reminders (Settings → **Remind me to pack**; its code lives in `Countdown.swift` and
  `Store/Reminders.swift`);
- **Search** (the magnifier), which opens from Home and from four other tabs.

How Home is reached: the **Home** tab (`tab-home`); app launch (the app always starts on Home); a
tapped packing reminder; any of the three Shortcuts actions (each switches to Home first); (0.86) an entry under the app
icon on the iPhone's Home Screen, or a grab list chosen in the Mac's Dock icon menu (both switch to Home first).

Source files: `App/Sources/RootView.swift`, `AMSPackingApp.swift`, `Sections.swift`, `Theme.swift`,
`Buttons.swift`, `ScreenHeader.swift` (0.67), `Screens/FirstRunView.swift`, `Screens/HomeScreen.swift` (all but Create new trip),
`Screens/Countdown.swift`, `Screens/GrabScreen.swift`, `Screens/GrabCollectionScreen.swift`,
`Screens/GrabMenu.swift`, `Screens/SearchScreen.swift`, `Screens/Share.swift` (the grab-list parts),
`Store/LibraryModel.swift` (the open-requests and test launch modes), `Store/Shortcuts.swift`, `Store/QuickActions.swift` (0.86),
`Store/Reminders.swift`, `Store/Today.swift`, `Store/ShopReminders.swift` (only its read-back on return);
model: `PackingLibrary/GrabLists.swift`, `GrabCollection.swift`, `GrabSometimes.swift`, `GrabQuickActions.swift` (0.86), `GrabHeadings.swift` (0.85; it replaced 0.84's `GrabKinds.swift`), `GrabFolds.swift` (0.87), `Countdown.swift`,
`Sharing.swift` (grab parts), `Backup.swift` / `Importer.swift` (grab parts); `PackingCore/GrabSharing.swift`,
`PackingCore/SharedRows.swift` (grab rows).

Colours are named by token; the hex values are in `docs/colours.md` (section colours: Home blue
`#2f6fe0`, Trips green `#2f9e63`, Templates violet `#7c5cd6`, Care orange `#dd7324`, To do red
`#dc3d43`, Settings slate `#64748b`; Theme `bg`, `card`, `ink`, `muted`, `line`, each a light/dark
pair). How records are stored and synced is in `docs/store.md`. This file does not repeat either.

Words used below: **factory list** = one of the six grab lists defined in code (`GRAB_FACTORY`);
**own list** = a grab list the owner made (or received by sharing), stored in `meta`; **session** =
this device's ticks and skips for one list (`GrabState`), never synced.

---

## 1. The frame: RootView, the tab bar and the version marker

**0.110 — the frame of the "B" redesign, stage 1** (his pick of 11 Nov 2026: Apple's order with his own look — his
hand-drawn marks, a colour per part, tight rows, full-colour main buttons). This replaces the six-button tab bar
described below; where the text below says "six tabs", "the tab bar's sixth button" or "the version marker under the
bar", read the following instead:
- **(0.135: five tabs again, Inventory moved to AMS Inventory; 0.117: six tabs — Inventory, teal, joined between Care and To do; see spec 05 "Inventory tab". The five below are the 0.110 frame.)**
- **Five tabs**, in this order: Home (blue), Trips (green), Templates (violet), Care (orange), To do (red). The
  `AppSection` order stays; `.settings` is no longer a tab. The To do tab keeps its red count badge (to-dos and
  to-buys still open, together; none, no badge).
- **The tab bar floats** above the page (iPhone): a rounded, glass-style bar (material fill, a hairline edge) with
  space around it, over the page instead of a strip under it; the page scrolls beneath. Each tab keeps its
  hand-drawn mark (`SectionMark`, never a stock icon) in its own colour: the selected tab's mark full colour on a
  tint of that colour, the others muted. Labels: Home, Trips, Templates, Care, To do. VoiceOver reads each tab's label
  and the selected trait as before.
- **Settings** opens from the **nut** button (the hand-drawn nut, slate) at the top right of Home, as a screen pushed
  above the tab bar's page, with a "‹ Home" back button at its top left. It still opens on an empty library (state
  `.empty`) so a fresh device can restore from a file: there Home is the first-run screen (`FirstRunView`), which
  carries the same nut at its top right (`home-settings`, iPhone only; 0.127 — from 0.110 until then an empty
  iPhone could not reach Settings at all, `testSyncNowOnAnEmptyDeviceKeepsTheTwoDoors` red). On the Mac Settings is a row of the sidebar (below).
- **The version marker** (`AppInfo.version`, the "0.110 (1)" text) is no longer a row under the tab bar. It shows at
  the foot of Settings and, small and muted, under Home's nut.
- **Each tab's main screen starts with a big coloured title at the left**, in its part's colour: "Home", "Trips",
  "Your templates", "Care" (To do keeps its own header). One title line, no second heading above it.
- **The Mac** shows a **sidebar** at the left (a list, not a bar under the page): Home, Trips, Templates, Care, To do
  and Settings, each row with its mark and colour, the chosen row highlighted. The window has its normal title bar
  again — the 0.67 "header in the title-bar strip" is gone (spec 06 §21 and §24). ⌘1 to ⌘5 choose Home to To do
  and ⌘6 (or ⌘,) opens Settings — the Go menu keeps its six items. "All your things" is unchanged.
- Nothing stored changes: no new key, no change to a trip, a thing, a template or a grab list, to sync or to a backup.

**Purpose and origin.** One screen at a time with the tab bar under it, the same six sections in the
same order and colours as the web app's tab bar (`Sections.swift`). The "Actions" tab has been labelled
**"To do"** since test G.4 (2026-09-30, the owner's choice, release 0.43). The version marker has its own
thin row "so it can never sit on top of a tab's label".

**How it is reached and left.** It is the root of the only window (`WindowGroup { RootView() }`). The
selected section is `@State section: AppSection = .home`, so **every launch starts on Home**. The choice
is not remembered.

**What is on screen** (top to bottom):

1. The section's screen (`SectionScreen`), limited to **720 pt wide** (the web app's column) and centred
   in the window. The whole screen is an accessibility container named `screen-<rawValue>`
   (`screen-home`, `screen-events`, `screen-templates`, `screen-care`, `screen-actions`,
   `screen-settings`) with `.accessibilityElement(children: .contain)`.
2. The tab bar: one row of six equal-width buttons, also limited to 720 pt and centred. It has a `card`
   background that runs into the bottom safe area and a 1-pt `line` hairline along its top. It has
   6 pt padding above and 2 pt below.
3. Under the buttons, the version marker in a row of its own.

The page behind everything is `Theme.bg`, ignoring the safe area.

The tabs, in order. `rawValue` builds the identifiers and never changes when a label is reworded:

| # | case | Label | Identifier | Colour | Mark (24-unit box) |
|---|------|-------|-----------|--------|--------------------|
| 1 | `home` | "Home" | `tab-home` | blue `#2f6fe0` | a suitcase |
| 2 | `events` | "Trips" | `tab-events` | green `#2f9e63` | a calendar |
| 3 | `templates` | "Templates" | `tab-templates` | violet `#7c5cd6` | a list (three lines with dots) |
| 4 | `care` | "Care" | `tab-care` | orange `#dd7324` | a spanner |
| 5 | `actions` | "To do" | `tab-actions` | red `#dc3d43` | a ticked box |
| 6 | `settings` | "Settings" | `tab-settings` | slate `#64748b` | a hexagon nut |

The marks are stroked SVG paths (the web app's own drawings) with round caps and joins (`SectionMark`;
paths are in `AppSection.mark`).

Each tab button (`TabButtonLabel`):
- The mark at 24 pt, centred in a **46 × 30 capsule**. Active: a white mark (stroke 2.2) on a capsule
  filled with the section colour. Inactive: the mark in the section colour (stroke 1.9) on the section
  colour at 14 % opacity.
- Under it, 3 pt apart, the label: **12.5 pt**, `.heavy` and `ink` when active, `.semibold` and `muted`
  otherwise. One line, scaling down to 80 %.
- Minimum height 54. The whole rectangle is tappable. Plain button style, no focus ring
  (`.focusEffectDisabled()`). Accessibility label = the label; the active tab has the `.isSelected` trait.
- (0.101) **The To do tab's badge** — his words (26 Oct 2026): "To-do and to-buy counters on the 'To do' navigation
  pill/button". Apple's way for a tab, on the iPhone AND the Mac (the Mac has the same tab bar under its window, no
  sidebar, each tab about 100 points wide): ONE number, the open to-dos and the open to-buys together
  (`Library.toDoTabCount()` — `openToDoCount()` + `openToBuyCount()`, the same counts the To do page shows as "N to do"
  and "N to buy"; "99+" past 99; nothing open = no badge). `TabBadge`: the number in Caption 2 semibold monospaced
  white on a capsule of the To do red (`AppSection.actions.color`), at least 18 × 18 with 5 points each side, ringed
  2 points in `Theme.card` (the bar's own colour, so it stands apart from the full red capsule of the open To do tab),
  laid over the mark's 46 × 30 capsule at its top right, 9 points out and 6 up; hidden from VoiceOver. The two counts
  are said in words (`ToDoTabCount.words`, "2 to do · 1 to buy", a side with nothing open left out): the tab's
  accessibility value (VoiceOver) — in DEBUG builds "badge 3 · 2 to do · 1 to buy" ("no badge · Nothing open"), the
  tests' only way to see the badge — and, on the Mac, its tooltip (`.help`). Why one number and not "3 · 2" on the Mac
  too: Apple's own tab bars never carry two numbers, and two bare numbers on a tab need a key to be read; the split is
  in the tooltip and on the page. Other tabs: no badge, no value. Each tab is built in `TabBar.tab(_:count:)`, its
  words worked out step by step: inside the `ForEach` GitHub's Mac could not type-check it ("the compiler is unable to
  type-check this expression in reasonable time" — the first 0.101 probe; this Mac built it).

The version marker (`app-version`): text `AppInfo.version` = `"<CFBundleShortVersionString> (<CFBundleVersion>)"`,
e.g. "0.61 (130)". The short version is `MARKETING_VERSION` in `project.yml` ("0.61"); the build number is
`CURRENT_PROJECT_VERSION` ("2" for a local build), which a release overrides: one above the highest build App
Store Connect has (the fast lane, `tools/quick-release.sh`; the TestFlight workflow takes its run number when that
is higher — spec 06 §28). Each part falls back to "?" when missing. **11 pt semibold**, `muted` at 70 %
opacity, right-aligned with 8 pt trailing padding, so it sits under the Settings tab. It does not take
taps (`allowsHitTesting(false)`). Because it reads the bundle, the number on screen and the number
TestFlight shows can never disagree. `AppInfo.marketing` (the short version alone) is what What's new
marks "On this device".

**Which screen shows** (`SectionScreen`) depends on the library state and the tab:

| `model.state` | Tab | Shows |
|---|---|---|
| `.failed(why)` | any | `why` in red `#dc3d43`, 17 pt semibold, centred, 24 pt padding; id `library-problem` |
| `.empty` | Home | `FirstRunView` (section 2) |
| `.empty` | Settings | `SettingsScreen` |
| `.ready` | each | `HomeScreen`, `EventsScreen` (Trips; its to-do chip can switch to To do), `TemplatesScreen`, `CareScreen`, `ActionsScreen`, `SettingsScreen` |
| anything else (`.loading`; `.empty` on Trips/Templates/Care/To do) | — | placeholder: the section mark at 96 pt (stroke 1.6) in the section colour, then the label at 34 pt heavy `ink` (id `screen-title`), centred between spacers |

**Behaviour.** The root view does this work:
- **On appear:** sets `PackingReminders.shared.open` to a closure that switches to Home and sets
  `model.tripToOpen = id` (always, also under UI tests). Then calls `PackingReminders.shared.start()`, which
  makes the reminders object the notification delegate; under UI tests `start()` returns at once, so no
  delegate is set.
- **Whenever the library settles:** `onReceive(model.$library.debounce(for: 2 s))`. The published library
  also emits its current value on subscription, so this runs about 2 s after launch as well. Each run
  (a) reschedules the packing reminders for the new library (`PackingReminders.reschedule`, section 14) and
  (b) calls `PackingShortcuts.updateAppShortcutParameters()`, so the grab lists offered by name in
  Shortcuts/Siri follow the owner's lists, and (c) (0.86, iPhone) `GrabQuickActions.refresh(library)`, so the
  entries under the app icon follow a list added, renamed, removed or moved on Home — here or on the other
  device (section 13b).
- **Whenever the app goes to the background** (0.86, iPhone): `GrabQuickActions.refresh` again, so what he finds
  under the icon on the Home Screen is right as he gets there.
- **Whenever the app comes to the front** (`scenePhase` becomes `.active`, which includes launch):
  `PackingReminders.reschedule` (since 0.62: he may just have allowed reminders again in the device's
  Settings, and they are put back at once rather than at the next library change), and
  `ShopReminders.shared.readBack(into: model)`. This is field test 8.4 (3 Oct 2026): reminders ticked in
  Apple Reminders at the shop tick their To buy lines here. It looks only at buy lines that were sent and
  are not yet done. If there are none, or the app may not read Reminders, it does nothing and never asks
  for access. Ticked ones go through `Library.takeBought(reminderIds:)` in one `model.change`. The details
  belong to the To buy file.
- **A request to open something from outside:** `onChange(of: model.grabToOpen / model.grabMenuOpen /
  model.tripToOpen, initial: true)`. When a grab-list id, the grab menu flag or a trip id is set, the
  section switches to `.home`. HomeScreen then does the opening (section 3). `initial: true` matters: a
  request set before the view exists (a Shortcut that launched the app) is still acted on.
- **A place's printed label** (0.69, spec 05 "A place's code"): `onOpenURL` hands any link that reaches the app
  to `LibraryModel.open(_:)`, which keeps only a place's link (`AMSPACKING://P/<code>`, any case) as
  `model.placeToOpen` (the code); `onChange(of: model.placeToOpen, initial: true)` switches to `.home`.
  Under UI tests `-uiTestingOpen <link>` plays the same at launch (`LibraryModel.shared`), and (iPhone, 0.73)
  `-uiTestingOpenOnReturn <link>` each time the running app comes back to the front after being put away.
- **A thing's result tapped in Spotlight** (0.92, spec 06 §3d): `onContinueUserActivity(CSSearchableItemActionType)`
  hands the activity to `ThingSpotlight.open`, which sets `model.thingToOpen` (the thing's id) for a thing that
  exists; `onChange(of: model.thingToOpen, initial: true)` switches to `.home`. The same frame hands his things to
  this device's Spotlight (`ThingSpotlight.shared.sync`) whenever the library settles (the 2-second wait) and when
  the app comes to the front.
- **A tab asked for from inside a window** (0.62): `onChange(of: model.tabToOpen)` switches to that
  section and sets it back to nil. Search sets it to `.actions` for a to-do (section 15).
- **Under UI tests only**, when the app comes back to the front after being in the background
  (`wasAway`), `playWhatHappenedWhileAway` plays what would reach the app from outside meanwhile:
  `-openGrabOnReturn <word>` sets `grabToOpen` (as a Shortcut does), `-openNextTripOnReturn` calls
  `PackingReminders.open` with the next trip (as a tapped reminder does), `-dropOwnGrabListsOnReturn`
  removes `meta["grabOwnLists"]` (as a later write from the other device that no longer holds them), and
  (0.86, iPhone) `-quickActionOnReturn <title>` hands the entry under the app icon with that title to the
  scene's delegate, as iOS does when he taps it while the app runs (section 13b), and (0.92, iPhone)
  `-spotlightTapOnReturn <name>` hands that thing's Spotlight result to the scene's delegate (`scene(_:continue:)`).
  At launch, `-spotlightTap <name>` does the same once the result has been handed to Spotlight.
- **Mac (0.86):** on appear each window counts itself into `GrabQuickActions.mainWindows` and leaves its
  `openWindow(id: "main")` in `GrabQuickActions.openMainWindow`; on disappear it counts itself out. A Dock menu
  choice made with no window open opens one first (section 13b). Under the UI tests `-dockMenu <title>` plays
  that menu's entry once the window is up, `-dockMenuWhenClosed <title>` once the last main window has closed;
  (0.92) `-spotlightTapWhenClosed <name>` hands that thing's Spotlight result to the app's delegate then.

**Data.** Reads `model.state`, `model.library`. Writes nothing itself (the test-only
`-dropOwnGrabListsOnReturn` aside).

**iPhone vs Mac.**
- Mac: the window has **no title bar** (0.67, `.windowStyle(.hiddenTitleBar)`): each tab's header sits in the strip
  where it was, on the traffic lights' line, clear of the buttons; the empty parts of the strip move the window
  (spec 06, "The Mac: the header in the title bar strip").
- Mac: the window has `minWidth 480, idealWidth 760, minHeight 600, idealHeight 900` and
  `.defaultSize(760 × 900)`. Under UI tests (`AMSPackingApp.testing` = any launch argument starting
  `-uiTesting`) every titled window is **set** to 760 × 674 on appear, keeping its top edge. That is
  GitHub's runner size, so a control below the fold there is below the fold here too.
- Mac: a second scene, the window "All your things" (`ThingsTable`), opens only from Care, has window
  restoration disabled and is suppressed at launch. It is not part of this area.
- Mac: the `WindowGroup` can show several windows (File ▸ New Window; the UI tests press ⌘N when the Mac
  comes up with no window). Each window has its own `section`. The open-requests live on the shared model,
  so every window switches to Home. The **last** window to appear owns `PackingReminders.open`.
- Colours resolve light/dark through `NSColor(name:)` on the Mac and `UIColor { traits in … }` on the
  iPhone (`Theme.swift`).
- One keyboard shortcut only: Escape (⌘. on an iPhone keyboard) presses a sheet's Cancel, or its Done / Close
  where it has no Cancel — never a Save (`.keyboardShortcut(.cancelAction)`; trips 0.62, every other sheet
  0.62; spec 06 §20). No `onExitCommand`, no `onKeyPress`, no `.defaultAction`. Tabs are changed by click or tap.

**Tests.**
- UI `testStartsOnHomeAndNamesItsVersion`: launches on `screen-home`; `app-version` contains a digit.
- (0.101) UI `testTheToDoTabCountsWhatIsStillOpen`: the sample library has nothing open — "no badge"; two to-dos and
  one line to buy made on the To do page — "badge 3 · 2 to do · 1 to buy"; the line bought — "badge 2 · 2 to do"
  (pictures `look101-todo-badge-open` on To do, `look101-todo-badge` on Home, day and night). Red on the base 0.100:
  "XCTAssertTrue failed - the To do tab with nothing open says ''". Model
  `ShoppingListTests.testTheToDoTabCountsWhatIsOpenOnBothSides` (the two sides apart and together, the page's own
  counts, the words with a side left out, no badge when nothing is open, "99+") — red with the to-buys planted out of
  the count: `("ToDoTabCount(toDo: 2, toBuy: 0)") is not equal to ("ToDoTabCount(toDo: 2, toBuy: 1)") - the tab does
  not count what is open`. Green on the iPhone (iPhone 17 Pro, iOS 26.5) day and night and on GitHub's Mac (probe).
- UI `testEveryTabOpensItsScreen`: every `tab-*` opens `screen-*` and Home is gone behind the others;
  `tab-actions` reads "To do".
- UI `testWhatsNewStartsWithThisVersion`: the number before the space in `app-version` equals the top
  release in What's new (`guide-release-0-version`); a second release is listed; How it works opens with at
  least two topics.
- UI `testWhatWasTickedInTheShopIsTickedOnReturn` (iPhone only, `-pretendShopTicks`): Home button,
  `app.activate()`, and the To buy count reads "All bought." with no tab change; one line unticked then stays
  unticked after Home and back (0.62, its reminder is unticked too).
- **Not covered:** the `.failed` screen (`library-problem`); the placeholder for `.loading` or `.empty`
  tabs; the 2-s debounce; tab colours, sizes and the selected trait; several Mac windows.

**Traps and history.**
- 🪤 A named container must declare `.accessibilityElement(children: .contain)`, or it swallows its
  children's identifiers and the tests cannot find anything inside it (comment in `SectionScreen`).
- 🪤 `.focusEffectDisabled()` on every tab: otherwise the Mac draws a keyboard focus ring round a tab.
- The UI tests hold the Mac window at 760 × 674 because macOS restores a window's last size and ignores
  size limits on content.

---

## 2. The empty device: `FirstRunView` (the two doors)

**Purpose and origin.** `docs/store.md` rule 2: "An empty store is not a verdict." A fresh device cannot
tell "nothing has arrived yet" from "there is nothing". So it never decides by itself and never plants
starter lists. It offers two doors instead.

**How it is reached and left.** It shows on the Home tab while `model.state == .empty`, i.e.
`Library.isEmpty`: items, memberships, templates, trips, actions, kits, phases, shared rows, photos and
`meta` are all empty — a device's check-in (`syncCheck.*`, `Library.isDeviceNote`) aside (0.62). It leaves by itself when the state becomes `.ready`:
- after a successful import (`LibraryModel.importBackup` commits, and the state is recomputed); or
- when iCloud delivers records (`store.onRemoteChange` → `reload()`).

Any one record of his ends the empty state. A Sync now check-in made from Settings on this empty device, or the
other device's check-in arriving, does not (0.62; until then it did: Home showed the ordinary empty `HomeScreen`
instead of the doors and the import was refused as "already imported" — the storage file's open questions, item 3;
UI `testSyncNowOnAnEmptyDeviceKeepsTheTwoDoors`).

While empty, the Trips, Templates, Care and To do tabs show their placeholder. Settings works.

**What is on screen** (a vertical stack, 22 pt spacing, centred between spacers, 20 pt side padding):
1. The Home suitcase mark at **84 pt** (stroke 1.6) in Home blue.
2. "No templates on this device yet": 26 pt heavy, `ink`, centred.
3. Two "doors", 12 pt apart, together at most **420 pt** wide. Each door is a card: title 19 pt heavy,
   detail 16 pt medium at 85 % opacity, 16 pt padding, corner radius 14, left-aligned.
   - Door 1 (`first-run-wait`), **not a button**: outlined (`card` fill, 1-pt `line` stroke, `ink`
     text). Title "My other device has my templates". Detail "Leave this open. They arrive through
     iCloud." when `model.usesICloud`, else "This build does not use iCloud."
   - Door 2 (`first-run-import`), a button: filled Home blue with white text. Title "This is my first
     device". Detail "Bring in a backup file from the web app."
4. When an import failed, the reason (`first-run-problem`): 16 pt semibold red `#dc3d43`, centred.

**Behaviour.** Door 2 opens the system file picker (`.fileImporter`, allowed type `.json` only). The
chosen file is read under security-scoped access, then `model.importBackup(data)` runs:
- not JSON or not a backup → "That is not an AMS Packing backup file.";
- the library is not empty → "This library has already been imported into.";
- the imported library does not round-trip faithfully → "The import did not come back the same
  (N rows differ), so nothing was stored." and nothing is stored;
- any read error → its `localizedDescription`.

The problem text stays until the view goes away or the next failure replaces it (a new attempt does not
clear it first). Success replaces the view with Home: the import always writes a `meta["import"]` record, so
the library is never empty afterwards. The import itself
(`Importer.library(from:)`, the `meta` import record) belongs to the backup file.

**Data.** Reads `model.usesICloud`. Writes through `LibraryModel.importBackup`.

**iPhone vs Mac.** The same view. The file picker is the system one: Files on the iPhone, an Open panel
on the Mac.

**Tests.**
- UI `testAnEmptyDeviceShowsTheTwoDoors` (`-uiTestingEmpty`): `first-run-import` exists, no
  `count-templates` tile, and the Templates tab shows no `template-row-0` (nothing seeded).
- **Not covered:** the import itself from this screen (no test can drive the system file picker), the
  three error texts, the iCloud/no-iCloud wording of door 1, and the automatic switch to Home when
  records arrive.

**Traps.** Debug builds only: `-importFile <path>` imports a backup into an empty library at launch, so a
build can be looked at with real data without any of it entering the public repository. On the Mac
the path must lie inside the app's sandbox container (`docs/store.md`).

---

## 3. Home screen: layout and everything it opens

**0.110 — Home laid out again** (stage 1 of the "B" redesign). Home is now, top to bottom (16 pt side padding as
before; the tab bar floats over the bottom, the page leaves room for it):
1. **The title line**: "Home", big, bold, in Home's blue, at the left; at the right the **nut** button (slate, hand-drawn,
   at least `Metrics.tap` square) that opens Settings (spec 06 §1); under it the version marker, small and muted.
2. **The search field**: a field-shaped button reading "Search things and trips" with a drawn magnifier; a tap opens the
   SAME search as before (`SearchScreen`, §15), unchanged inside. It is not a text field on Home itself.
3. **Next trip**: a small coloured heading, then the countdown card (§11, unchanged: the days, the trip's name, what is
   still to pack, the from date, what is to buy; a tap opens the trip). While a trip is under way, going home or back home
   and not reviewed, the **On your trip** card (§11a, unchanged) takes its place; with no trip ahead, no card and no heading.
4. **Grab and Go** (0.128: capital G; was "Grab and go"): its heading with the small Edit Grab Lists button (0.127; small since 0.128) at the right, then the eight grab tiles (§4), exactly as before.
   Under it since 0.136 the **EDC** frame (§18).
5. **Library** (0.128, his ask 22 Nov 2026: ONE panel — "Library" and the sync dot are its top line, then the three rows with hairlines, in the same card; no frame inside a frame; before 0.128 the heading stood above the card): a heading and one card of three tight rows — **Trips**, **Things**, **Templates** — each with its drawn mark in
   its part's colour, its name and its count (as the old tiles: `library.trips.count`, the things, the templates; "This device"
   counted the same). A row opens its tab: Trips, Care (where his things live), Templates (`home-library-<section>`; the
counts keep `count-trips`, `count-things`, `count-templates`).
   Hairlines between rows, like Settings' card of doors.
6. **"＋ New trip"**: a full-colour button (the main button: never grey), full width, at the foot of Home. While away or going home (0.128) it is an outlined blue button, full width and as tall as the full-colour one (`home-create-folded`); before 0.128 it was one quiet muted line.
**What is gone from Home:** the three count tiles under "This Device" (§12 — the Library rows replace them) and the
Create new trip card with its frame. The **sync dot** (§12b) moved with the counts: it stands at the right of the Library
heading (`home-device` holds it; `home-sync-light` unchanged). The 0.109 rule stays: while away or going home (not
`backHome`) the button (0.128: an outlined blue button, full width, as tall as the full-colour one; before 0.128 ONE quiet muted line) "+ New trip" (`home-create-folded`) opens the same page; otherwise the
full-colour button (`home-new-trip`). Grab and go keeps its frame (`home-grab-frame`, his 0.91 ask).
**Create new trip as a page of its own** (0.110): "＋ New trip" opens it as a full page (a sheet on the iPhone, a sheet on the
Mac; `CreateTripPage`, `screen-new-trip`) with the title "New trip" (`home-create-heading`), **Cancel** at the top left
(`trip-create-cancel`) and **Create** at the top right (`trip-create-top`, full colour); at the foot, always in sight, the
full-colour **Create trip** (`trip-create`), with what is missing said right above it (`trip-create-needs`).
Its content is exactly what the card held (name, Full trip | Quick, the templates, Travelling by, Flights and stay, More
choices, the always-open calendar; spec 03). Cancel closes it and keeps nothing; Create makes the trip and closes it, and
the new trip opens as before. On the Mac **Escape is Cancel** and ⌘S is Create. A swipe down on the iPhone closes it when
nothing was typed; with something typed it asks first (Discard changes?), as every page.
Tests (0.110): the five tabs and Settings via the nut; Home's order of parts; Library rows open their places; "＋ New trip"
opens the page and Cancel closes it. (The 0.109 test `testOnATripCreateNewTripFoldsToOneQuietLine` is replaced: on a trip
the button is just the same button.)

**Purpose and origin.** "Home: build a trip." Since the field test of 3 Oct 2026 its two parts lead with
real headings: "the headings … dominant". They had been small and grey.

**How it is reached and left.** The Home tab with the state `.ready`. It is a vertical scroll
(`KeyboardAwayScroll`: dragging the scroll puts the keyboard away). Content is in a stack with 10 pt
spacing, 16 pt side padding and 24 pt bottom padding.

**What is on screen** (top to bottom). **0.91** (his four asks of 19 Oct 2026, with pictures of the Mac's Home):
"I would like to have all grab-and-go bags and grab bags within one frame, as the "Create New Trip" is in a frame. I
would like the "Grab and Go" heading to be inside this frame." · "I would also like to have the text "Create New Trip"
within the "Name your trip" frame." · "I would also like the "This device" area to move up directly under the trip
list." · "Could you also please broaden the two pills "Full trip" and "Quick" so that they are in line with the name
field above." (The fourth is the Create new trip file's, spec 03.)
0. **On your trip** (0.108, section 11a) — only while a trip is under way, going home, or back home and not
   reviewed (`library.onTripCard(today: Today.local, time: Today.time)`): FIRST on Home, `Metrics.screenTop` under
   the top of the page, above Grab and go — as in the picture he called "excellent" (2 Nov 2026, "1 · Under way — on
   Home, first"). Grab and go's frame then starts 10 pt under it (its own `screenTop` is dropped). Home is drawn
   again each minute (a 60-s timer, `minute`) and whenever the app comes back to the front (`scenePhase`), so the
   card turns with the clock.
   **0.109 — Create new trip folds while away** (his words, 4 Nov 2026, on a trip: "the "Create new trip" should be
   … less prominent, because I am currently on a trip. Creating a new trip could be possible, but it is not highly
   sannolikt"): while the card's moment is `underWay` or `goingHome` and "New trip" has not been tapped
   (`@State createOpen`, false each time Home is made), the whole Create new trip card is replaced by ONE line under
   This Device: a centred plain button, a drawn plus (`M12 5v14M5 12h14`, stroke 2.2, round, `Metrics.glyph`) and
   "New trip", Subheadline semibold, both `Theme.muted`, at least 28 pt tall, 4 pt extra above; id
   `home-create-folded`. A tap sets `createOpen` and the full card (below) shows. At `backHome`, or with no trip on
   the card, the full card shows as before. Test: `testOnATripCreateNewTripFoldsToOneQuietLine`.
1. **Grab and go, one frame** (`homeCard(id: "home-grab-frame")` — the SAME card as Create new trip's: padding 14,
   corner radius 14, `Theme.card` fill, a 1-pt `Theme.line` border, full width; an accessibility container named
   `home-grab-frame` whose lines keep their own ids), `Metrics.screenTop` (4 pt) under the top of the page (as
   Settings' first card). Inside, 8 pt apart:
   - **Its line** (`grabHeading`), at least `Metrics.tap` tall, everything on ONE centre line:
     - "Grab and Go" (0.128; "Grab and go" before): **Title 3 bold**, `ink`, one line (scales down to 80 %); id `home-grab-heading`.
     - A spacer (at least 8), then, 8 pt apart:
     - **On the iPhone** the magnifier `SearchButton` (`search-open`; section 15).
     - **0.136 (his ask, 27 Dec 2026): icon only** — `EDCIconButton` with the pen; id `grab-lists`, spoken name "Edit Grab Lists". What follows is its history.
     - "Edit Grab Lists" (0.127, his ask 22 Nov 2026; was the plain words "Grab Lists"): an outlined button,
       `HeaderButtonStyle(tint: Home blue, filled: false)` like the app's other Edit buttons, no focus ring. **0.128 (his ask, 22 Nov 2026): smaller** — `SmallOutlineButtonStyle` (Buttons.swift): Footnote 13 pt words in a thin Home-blue capsule outline; before 0.128 the header button style at body 17 pt, as tall as the header buttons. Before 0.127: a plain button, Footnote semibold, Home blue, no focus ring, `Metrics.tap` tall so the
       whole height takes the tap; id `grab-lists`. It opens the Grab Lists sheet (section 8). The code
       comment notes that this door opens the grab lists, not the templates ("Your templates"), and that the
       owner's note on the Mac asked for "Your Grab Lists".
   - The grab tiles (`GrabButtons(lists:, fill: Theme.bg)`, section 4) for `library.homeGrabLists()` — on the
     page's `Theme.bg` inside the card, as every control in Create new trip's card is (`fill`, 0.91; the card fill
     elsewhere). When that is empty (every list taken off Home), a button in their place instead (0.62,
     `home-grab-none`): "No grab lists on Home. They wait in Grab Lists — tap here to put one back." (16 pt
     semibold Home blue, 14 pt padding, `Theme.bg` fill since 0.91 (`card` before), radius 12, a 1.5-pt Home-blue
     stroke at 50 %). It opens Grab Lists.

   **The search.** On the iPhone it stays on Grab and go's line (where it always was — a line of its own holding
   only the magnifier would bring back the empty band of his note on 0.63, "The area above Grab and go is
   underused"). **On the Mac** it stays in the window's title bar strip (`headerOnTheMac { searchStrip }`: a
   spacer, then the magnifier, on the traffic lights' line, where every tab's search is), the strip holding nothing
   else on Home; the page — the frame first — starts 6 + 4 pt under the strip and scrolls under it.

   Until 0.91 Grab and go's line was Home's header (`ScreenHeader`): on the iPhone the page's first line, on the
   Mac pinned in the title bar strip with "Grab and go" just after the window buttons (0.67), the tiles loose under
   it 6 pt apart. 0.67 (his note on 0.63): until then the row was aligned on the heading's first text baseline with
   14 pt above it, so the 36-pt magnifier stood up from the baseline and left an empty band at the top.
2. The countdown card (section 11), only when `library.nextTrip(today: Today.local)` is not nil (4 pt extra top
   padding until 0.91; now the stack's 10).
3. **The This Device row** (section 12, `thisDevice`) — right under the countdown card, or right under Grab and
   go's frame when no trip is ahead (0.91, his "directly under the trip list" — the trip on Home is the countdown
   card). Until 0.91 it was Home's last line, under Create new trip, with 8 pt top padding.
4. **Create new trip's card** (`homeCard(id: "home-create-card")`), its heading "Create new trip" (**Headline**
   bold since 0.92 — Title 3 bold in 0.91, one step bigger; "Grab and go" stays Title 3 — in **ink grey** `Theme.inkGrey`
   since 0.92, `ink` before; `home-create-heading`) now its FIRST line, above the name (0.91; until then above the card, 8 pt top
   padding). See the Create new trip file.

**Sheets attached to Home** (all on the one `HomeScreen` view):

| Opens | Trigger | Content |
|---|---|---|
| Search | magnifier | `SearchScreen()` (no `go:` passed; see section 15) |
| A trip | countdown tap; `model.tripToOpen`; Create trip; (0.69) a place's code while the trip is being packed | `TripScreen(tripId:, place: openedPlace)` — `openedPlace` is set only by a place's code and cleared when the sheet closes or another opening (countdown, `tripToOpen`) uses it |
| A place's page (0.69) | `model.placeToOpen` when no trip is being packed | `PlaceScreen(opening:)` (spec 05) |
| Grab Lists | "Grab Lists" | `GrabCollectionScreen()` |
| Which grab list? | `model.grabMenuOpen` set (the request, cleared at once) → the local `menuShown` | `GrabMenuScreen()` |
| One grab list | a tile tap; `model.grabToOpen` | `GrabScreen(listId:)` |
| A thing's page (0.92) | `model.thingToOpen` — its result tapped in Spotlight | `ThingEditor(itemId:)` (spec 05), local `thingShown` |
| The sync dot's bubble (0.92) | a tap on the sync dot (section 12b) | a popover — one line and Details |
| Sync details (0.92) | Details in that bubble | `SyncDetailsSheet()` — attached to the dot itself (`SyncLight`), not to `HomeScreen`, and not part of `whenFree` |

Open-requests from outside are handled in `HomeScreen` with `onChange(…, initial: true)`:
- `grabToOpen`: it is set back to `nil` at once. If `library.allGrabLists()` holds that id, the list
  opens. An unknown id does nothing.
- `tripToOpen`: it is set back to `nil` at once. If `library.trips` holds that id, the trip opens. An
  unknown id does nothing.
- `grabMenuOpen`: set back to `false` at once; the menu opens unless it is already up.
- `thingToOpen` (0.92): set back to `nil` at once. If `library.items` holds that id, the thing's page opens. An
  unknown id does nothing.
- `placeToOpen` (0.69): set back to `nil` at once; `PlaceOpening.of(code:in:today:)` decides — the trip being
  packed opens on the place's lines, otherwise the place's page (also for a code nothing knows, which says so).
  On the iPhone, opening that trip also asks Pack by voice to start at the place: `whenFree` sets `voiceAsked`
  (`PlaceOpening.voiceStart`) with the trip, and the trip window's `onAppear` (`startVoiceAsked(on:)`) calls
  `VoiceStarts.shared.startVoiceAt` once — so a trip already on screen (from Trips, or Home's own, closed and
  opened again) still starts (0.73; spec 07 part 10). `voiceAsked` is cleared when it is used and when the window
  closes.
- Each opening goes through `whenFree` (0.62): if one of Home's own sheets is up (Search, a trip, Grab
  Lists, a grab list, the menu), all of them are closed first and the asked-for one opens **0.8 s** later;
  otherwise it opens at once. Until then a Shortcut or a tapped reminder that arrived while, say, Grab
  Lists was open could open nothing. Since 0.69 a place's page counts as one of Home's sheets too, and since 0.92
  a thing's page opened from Spotlight.

**iPhone vs Mac.** All of these are `.sheet`s. On the iPhone a sheet can also be swiped down (no
`interactiveDismissDisabled` anywhere here). On the Mac each sheet sets its own minimum size (given per
screen below). Escape closes each of them as its Done / Close / Cancel does (0.62; ⌘. on an iPhone keyboard).

**Tests.**
- UI `testTheEditorsLeadWithTheirHeadings` checks that `home-grab-heading` and `home-create-heading`
  exist.
- UI `testHomeHoldsGrabAndGoAndCreateNewTripInFrames` (0.91, `-uiTestingChecks`): `home-grab-frame` holds
  `home-grab-heading`, `grab-lists`, `grab-0` (and on the iPhone `search-open`), each frame inside it (±1 pt);
  the heading less than 24 pt under the frame's top and above the first tile; on the Mac `search-open` above the
  frame (in the strip). `count-trips` 0–40 pt under `home-countdown` and above `home-create-card`;
  `home-create-card` holds `home-create-heading` and `trip-name`, the heading above the name; (0.92) `home-create-heading`
  more than 1 pt LOWER than `home-grab-heading` — a tad smaller (iPhone: Headline 21 pt against Title 3's 24), and on the
  iPhone written in the ink grey (its DEBUG value `#34444c/#c4cfd2`; seen red with `ink`: `("Optional("#16232a/#e7edee")")
  is not equal to ("Optional("#34444c/#c4cfd2")") - Create new trip is not written in the ink grey`), picture
  `home92-create`; seen red with the heading back at Title 3: `XCTAssertLessThan failed: ("24.0") is not less than
  ("23.0") - Create new trip is not smaller than Grab and go: 24.0 vs 24.0 pt`; `trip-kind-track`
  starts and ends with the name's box (±1 pt) — on the iPhone `trip-name`'s frame; 🪤 the Mac reports the text field
  itself, INSIDE the 12 pt of side padding its box has, so there the box is that frame widened by 12 at each side
  (GitHub's Mac, 19 Oct 2026: field 193…814, box and track 181…826 — the first Mac probe went red on it with the
  layout right: "("181.5") is not equal to ("193.0") +/- ("1.0") - Full trip | Quick does not start with the name"). Pictures `home91-top`, `home91-create`. Seen red four ways (iPhone):
  the track capped at 300 — `XCTAssertEqualWithAccuracy failed: ("330.5") is not equal to ("372.0") +/- ("1.0")
  - Full trip | Quick does not end with the name` (the old cap of 360 is wider than the iPhone's card, so it bites
  only on the Mac); This Device back at the foot — `This Device is not right under the trip: 843.67 pt`; Grab and
  go's line outside its frame — `home-grab-heading at (16.0, 68.0, 114.0, 24.0) is outside Grab and go's frame
  (15.5, 111.5, 371.0, 107.0)`; Create new trip above its card — `Create new trip at (16.0, 432.3, 144.3, 24.0) is
  outside its card (15.5, 465.8, 371.0, 778.3)`.
- UI `testHomeLeadsWithGrabAndGoAtTheTop` (0.67; 0.91): on the iPhone, measured from the foot of the status bar,
  Grab and go's words begin less than 38 pt down (32 since 0.91: 4 to the frame and its 14 of padding; 18 in
  0.67–0.90) and not above it (−2 pt allowed), the first tile is less than 16 pt under the heading (14) and begins
  less than 80 pt down (70; 54 before). On the Mac (0.91) Grab and go is not above the strip's foot and less than
  40 pt under it (27.5 on GitHub's Mac); the first tile is less than 16 pt under it (11.5) and less than 110 pt under
  the window's top (90; until 0.91: on the window buttons' line, the first tile under 50 pt). Seen red in 0.67 with the old 14-pt top planted:
  "an empty band of 28.0 pt above Grab and go"; on 0.66 it said 39.0.
- UI `testEveryTabsHeaderIsOnOneCentreLine` (0.67, spec 06; 0.91): `grab-lists` (and on the iPhone
  `search-open`) on the centre line of `home-grab-heading`, within 1.5 pt, the heading not above the screen's top;
  on the Mac `search-open` on the window buttons' line (within 2 pt).
- UI `testAShortcutOrReminderOpensItsPlaceWhileAnotherWindowIsUp` (iPhone only): with Grab Lists open, a
  Shortcut for Bike arriving on return opens `grab-detail` and Grab Lists is gone; with Search open, a
  tapped reminder for the next trip opens `trip-detail` "Sunny weeks".
- UI `testHomeWithEveryGrabListOffSaysWhereTheyAre`: all six off → `home-grab-none`, which opens Grab
  Lists.
- **Not covered:** a request arriving while a sheet of ANOTHER tab is up (the tab switch removes that
  screen and its sheet; not seen to fail).

**Traps.** 🪤 Five sheets hang off one view. SwiftUI does not reliably present a second sheet from a view
while another is open or still closing; `SearchScreen`'s own comment records that this lost a tap on
GitHub's runner. Requests from outside therefore go through `whenFree` (above).

---

## 4. The grab tiles on Home (`GrabButtons`) and how a list is drawn

**Purpose and origin.** The grab lists are "his most-used thing on the iPhone". The tiles are four in a row in two rows, his ask of 2 Oct 2026: "compress
the buttons a bit so they are thinner … four on each row … two rows". They were 3 × 2 before
(release 0.46).

**What is on screen.**
- Rows of **4** (`perRow = 4`) with 6 pt between tiles and 6 pt between rows (8 until 0.62). Home passes at most
  **8 lists** (`GRAB_HOME_SLOTS`), so at most two rows. It can pass fewer than 8 even when he has more
  lists: a list he took off Home leaves its place free (section 5), so Home simply shows one tile fewer.
  With every list taken off, Home shows the "Grab and go" row and, instead of tiles, the
  `home-grab-none` line that leads to Grab Lists (section 3; 0.62).
- A short last row is padded with invisible equal-width spacers, so every tile has the same width.
- Each tile is a plain button, **one line** since 0.67 — his words, 6 Oct 2026, testing 0.63: "Far too
  big buttons" (and 5 Oct: "You can even make the grab lists buttons smaller"):
  - the list's drawing (`GrabDoodle`) at **22 pt** on the iPhone, **18** on the Mac (`GrabButtons.doodle`),
    in the list's tone colour, and **beside it** (4 pt between) `label` in **Caption semibold**, `ink`, one
    line, scaling to 70 % (80 % until 0.67). Until 0.67 the drawing sat ABOVE the word, 24 pt (20 on the
    Mac; 36 until 0.62), 2 pt above it;
  - 4 pt side padding, full width, minimum height **`Metrics.tap`: 36** on the iPhone, **26** on the Mac
    (`GrabButtons.height`; 50 / 40 until 0.67, 68 until 0.62), `card` fill, corner radius 10;
  - a 1.2-pt stroke in the tone colour at 50 % opacity.
- Identifier `grab-<n>`, where n is the **position** (0…7), never the name.
- Accessibility label = `title` (for example "Indoor swim"); the visible word is `label` ("Swim"). The
  two Swim tiles differ on screen only by the sun in the drawing. Each tile passes its `label` to
  `GrabDoodle` as `initial`, so a list without a drawing shows the label's first letter.
- The view takes `prefix` (default `"grab"`) so the Action-button menu can reuse it as `grab-menu-<n>`.

**Behaviour.** A tap opens that list (section 6).

**The tones** (`GrabTone.color`):

| Tone | Hex |
|---|---|
| `blue` | `#3a86d4` |
| `yellow` | `#c99700` |
| `green` | `#2e9e6b` |
| `red` | `#cf5b52` |
| `purple` | `#8a63c9` |
| `teal` | `#17969b` |
| anything else | `#64748b` |

These are mid-tones on purpose, so they read on the light card and the dark one.

**The drawings** (`GrabDoodle`): the web app's own path data in a 64-unit box, stroked at 4.5 units,
round caps and joins.

| `icon` | Drawing |
|---|---|
| `swim` | the swimmer |
| `bike` | the bike |
| `run` | the runner with three speed lines |
| `swim-sun` | the swimmer + sun at (12, 12), scale 1.2 |
| `bike-sun` | the bike + sun at (11.5, 11.5), scale 1.2 |
| `run-sun` | the runner with only the two lower speed lines + sun at (11, 12), scale 1.15 |
| `icon:<key>` (0.108) | the **template icon** of that key (`Library.grabTemplateIcon`, `TemplateIconCatalog`): its 24-point drawing scaled to 88 % of the box and centred, one round stroke 1.9 × the scale (about the doodles' weight) — `GrabDoodle.templatePath`, kept outside the struct so `tools/grab-icons.sh` can give it the drawings itself |
| `""` with a non-empty `initial` | the **first character of the label, upper-cased**, at half the size, heavy, in the tone colour |
| **any other key**, or `""` with no initial | the runner (the `default` case). Since 0.62 a received list cannot bring an unknown key (`importGrab` keeps only `GRAB_ICONS`, section 10); only a factory row written by the web app could |

The sun is the web app's GRAB_SUN: a closed curve plus 8 rays reaching 9.6 units from its middle. It was
made bigger at the owner's ask, which meant moving its middle inwards so it does not clip the box or
touch the swimmer's head, the bike frame or the speed lines. Lists of his own have no hand-drawn mark and
wear their initial, the way he chose template covers to work (2026-09-22). "The app never adds stock
art."

**iPhone vs Mac.** The same. 🪤 These are plain `HStack` rows, not a lazy grid: "the Mac builds only what
is on screen."

**Tests.**
- UI `testMoreGrabListsThanHomeHolds`: `grab-4` exists; `grab-3` is on the same row as `grab-0` (mid-Y
  within 4 pt); `grab-4` is below `grab-0`.
- UI `testATemplateAndAGrabListAreSharedAndOpenedAgain`: an imported list appears as `grab-6`.
- UI `testAGrabListTakenOffHomeStaysOff`: after On Home is switched off (`grablists-home-switch-0`, a tap on the
  switch itself — `flip`, once: the row moves away as it flips), `grab-5` no longer exists and the first tile's
  words are on no tile; put back, the list is `grab-5` (the last place).
- UI `testHisOwnGrabListIsDeletedAfterAsking`: after the delete, `grab-6` no longer exists.
- UI `testHisOwnGrabListIsFilledAndStaysFilled`, `testTicksOnHisOwnGrabListSurviveClosingIt`: a list made
  with Make opens as `grab-6`.
- UI `testHomeWithEveryGrabListOffSaysWhereTheyAre`: no `grab-0`, and `home-grab-none` instead.
- **Not covered:** tone colours, the initial letter, the runner fallback for unknown icons, the
  accessibility label being the title.

**Template icons are not used here.** The 90 template icons (`TemplateIcons.swift`, `PackingLibrary/TemplateIconCatalog.swift`,
`PackingLibrary/TemplateIcon.swift`) belong to templates only. The grab tiles, the grab screen header,
the Grab Lists rows and the menu all use `GrabDoodle`. Template icons appear on Your templates and in
Before you go (a trip's reminders due), which are other files.

---

## 5. Grab lists: the data model

**Purpose and origin.** The factory six live in the **code** (web app v163 rule; `docs/store.md` rule 1).
An account that has never edited a list stores no row. A `grab` row in the shared store carries an edited
factory list to both devices, and the web app reads the same row. His own lists, the Home arrangement (the
lists on Home and, since 0.61, the lists he sent off it) and the "only sometimes" marks live in the
library's own `meta`. The reason: PackingCore keeps only the shared-row kinds the web app knows
(`SHARED_KINDS`) and blanks anything else on the way back from storage, so a new kind would be silently
erased. The round-trip test caught that. Ticks and skips are the
device's own working state.

**`GrabDefinition`** (`PackingLibrary/GrabLists.swift`):
- `id`
- `label`: the word on the tile, e.g. "Swim"
- `title`: the screen heading, e.g. "Indoor swim"
- `tone`
- `icon`
- `lines: [GrabLine]` (0.85): the list as he arranged it in Edit, top to bottom — `.thing(name)` and
  `.heading(name)`, his own headings (sections 6 and 7). `GrabLine` (`PackingLibrary/GrabHeadings.swift`) has
  `name` (get and set; a set keeps the kind of line) and `isHeading`.
- `items: [String]`: thing names. **Plain strings, not links to things in the library.** Since 0.85 it is
  **read only**: the THINGS of `lines`, in order, never a heading. Everything that ticks, skips, counts, marks
  "1 in 10", says what is still missing, counts a list's things in Grab Lists or opens a list by Shortcut reads
  `items`, so none of it can see a heading. A list is changed through `lines` — `items = …` does not compile —
  so no change of things can drop his headings unseen (the scoped-field lesson). Two initialisers: with
  `items:` (things only — the factory six) and with `lines:`.

**The factory six** (`GRAB_FACTORY`, in Home order):

| id | label | title | tone | icon | items |
|---|---|---|---|---|---|
| `swim` | Swim | Indoor swim | blue | swim | Swim trunks, Goggles, Swim cap, Towel, Drink / water bottle, Sports watch, Flip-flops |
| `bike` | Bike | Indoor bike | yellow | bike | Headband, AirPods, Drink / water bottle, Towel, Sports watch, Shoes, Heart-rate strap |
| `run` | Run | Indoor run | green | run | Headband, AirPods, Drink / water bottle, Towel, Sports watch, Shoes, Heart-rate strap |
| `swim-out` | Swim | Outdoor swim | blue | swim-sun | Swim trunks, Goggles, Wetsuit, Safety buoy, Towel, Drink / water bottle, Sports watch |
| `bike-out` | Bike | Outdoor bike | yellow | bike-sun | Helmet, Sunglasses, Cycling gloves, Drink / water bottle, Spare tube & pump, iPhone, Sports watch |
| `run-out` | Run | Outdoor run | green | run-sun | Shoes, Cap, Sunglasses, Sunscreen, iPhone, Drink / water bottle, Sports watch |

**Functions** (`extension Library`):
- `grabLists()`: the six factory lists, each with its `grab` row laid over it where one exists. Each of
  the row's non-empty `items`, `label`, `icon` and `tone` replaces the factory value. Since 0.85 the row's
  names are read as lines (`GrabLine.lines(stored:)`, below), so his headings come back as headings; a row
  whose names hold no THING at all (headings only — no save writes one) keeps the factory things. `title` is never
  overridden (the row has no title). Always exactly six, in factory order. Rows for ids that are not
  factory ids are ignored here.
- `ownGrabLists()`: reads `meta["grabOwnLists"]`, an array of objects. Entries without a non-empty `id`
  are dropped. Missing fields default to `label ""`, `title ""`, `tone "blue"`, `icon ""`, `items []`;
  only string items are kept, and (0.85) they are read as lines — his headings among them. Nothing else is checked: an entry restored from a backup can have an empty
  title (the grab screen's heading is then blank) or repeated names.
- `allGrabLists()` = `grabLists() + ownGrabLists()`: factory first, then own lists in the order made.
  Every "waiting" order below follows this.
- `grabList(id:)` (0.61): any one list by id, factory or own = the first of `allGrabLists()` with that
  id; nil for an unknown id. The grab screen, `setSometimes` and `openingState` find their list through
  it.
- `offHomeIds()` (0.61): the string ids in `meta["grabOff"]` (`GRAB_OFF_META`), in stored order: the
  lists he left off Home when he last arranged it.
- `homeGrabLists()`: what Home shows.
  1. Take the ids in `meta["grabHome"]` that name a known list, in that order, at most 8.
  2. **Then fill the free places up to 8** from `allGrabLists()` in order, skipping lists already placed
     **and every list in `grabOff`**. So only a list that is in neither key — a list that is NEW since he
     last arranged Home (made here, made on the other device, received as a link) — takes a free place by
     itself. "NEVER one he sent to wait — that is the 'Off Home' that did nothing until 4 Oct 2026."
  3. With no arrangement saved (neither key), Home is simply the first 8 of `allGrabLists()`.
  4. A library arranged before 0.61 has `grabHome` but no `grabOff`: until he next arranges Home (any
     move, Off Home, swap or putting a list on), every list not in `grabHome` counts as new and fills a
     free place, exactly as before (this is how Home grew from his six to eight on 2 Oct 2026; pinned by
     `testHisArrangedSixAreJoinedByTheNextTwo`, which writes `grabHome` directly as that version did).
- `waitingGrabLists()`: every list in `allGrabLists()` not on Home, in that order. It is non-empty when
  Home holds 8 and more lists exist, **and also while Home has room** whenever he has sent lists to wait
  (since 0.61).
- `setHomeGrabLists(_ ids)`: unknown ids and repeats are dropped. **More than 8 is refused (returns
  false, nothing stored)** rather than trimmed. Otherwise `meta["grabHome"] = ids` **and**
  `meta["grabOff"]` = every other known list id, in `allGrabLists()` order ("Put these lists on Home …
  and ONLY these": every list not chosen — taken off, stepped back for another, or simply not chosen —
  waits until he puts it on Home himself). An empty remainder removes the `grabOff` key (`writeOff`); an
  empty `ids` stores `grabHome = []` and sends every list to wait.
- `grabListNameTaken(_ name)` (0.62): true when the name, by `normName`, is the `label` or the `title` of
  any list (factory or own); false for a blank name. Make refuses such a name (section 8); receiving a
  shared list does not (it goes through `addGrabList` directly).
- `addGrabList(label:title:tone:icon:items:)`:
  - the label is `jsTrim`med; an empty label returns nil;
  - id `own-` + `PackingEnv.makeId()` (0.62, so a model test can pin it; lists made before keep their
    `own-<milliseconds since 1970>-<random 100…999>`);
  - `title` = the trimmed title, or the label when that is blank;
  - `tone` defaults to "blue" and `icon` to "";
  - items are trimmed and blanks dropped, but **repeats are not removed here**; then read as lines (0.85), so
    a list received by a link brings its headings;
  - the list is appended to `meta["grabOwnLists"]`. It is added to neither `grabHome` nor `grabOff`, so
    it is new: it takes the first free place on Home through the fill (a place freed by Off Home
    included) and waits only when Home holds 8.
- `saveOwnGrabList(_:)`: replaces an own list by id (false for an id that is not an own list). Trims the
  label (empty → false). Its lines are cleaned by `GrabLine.cleaned` (0.85): things trimmed, blanks dropped,
  repeats removed by `normName` (first kept); headings trimmed, cut to `GRAB_HEADING_MAX`, blanks dropped.
  Called by `saveGrabList` for an own list (since 0.61).
- `deleteOwnGrabList(id:)`: false for an id that is not an own list. Otherwise it removes the own list,
  removes its id from `grabHome`, removes it from `grabOff` (0.62; it stayed there, unread, before — and
  rode in every backup's `off`), and removes its "sometimes" marks. If the remaining arrangement is
  empty, `grabHome` is left as it was; the stale id is harmless because unknown ids are skipped.
  The place a deleted list held on Home stays free unless a new list exists. Called by the grab editor's
  "Delete the grab list" (section 7, since 0.61).
- `saveGrabList(id:items:)`: any list (section 7): a factory list as a `grab` row, an own list through
  `saveOwnGrabList`. False for an unknown id or when nothing is left after cleaning. Since 0.85 it is
  `saveGrabList(id:lines:)` with every name a thing — a list of things alone, NO headings: a caller holding a
  list with headings saves its `lines`.
- `saveGrabList(id:lines:)` (0.85): the same door with his headings among the things: `GrabLine.cleaned`, refused
  (false, nothing changed) when no THING is left — headings alone are no list.
- `saveGrabEdit(id:items:sometimes:)` (0.62): what the editor's Save calls — `saveGrabList`, and only
  when that succeeds, `setSometimes`. Refused whole (false, nothing changed) when no name is left. Since 0.85 the
  editor calls `saveGrabEdit(id:lines:sometimes:)`, the same with lines.
- `writeOwn`, `writeOff`: an empty array removes the key altogether. `writeOwn` writes each list's `items` as
  `GrabLine.stored(lines)` (0.85) — written from `items`, every heading on every one of his lists would go with
  the next change to ANY of them (all his lists are one record).

**His headings among the stored names (0.85; `PackingLibrary/GrabHeadings.swift`).** A heading is stored INSIDE the
list's own names, in a reserved form: **U+2063 INVISIBLE SEPARATOR, "##", a space, the name** — `GRAB_HEADING_MARK`
is `"\u{2063}##"`, `GrabLine.storedHeading(name)` the whole form. So on a factory list it is one of the `grab` row's
`data.items`; on his own list one of the `items` in `meta["grabOwnLists"]`.
- **Why not a field of its own** (checked 15 Oct 2026, before the build): the store and iCloud keep a `grab` row's
  `data` whole (the record IS the row's JSON, `LibraryRecords`), but PackingCore reads a row into `GrabList` —
  `{ id, items, label, icon, tone }`, nothing else — and every save writes the row afresh from that shape
  (`grabToRows`), so a new field would be dropped by the next edit; the backup writes a factory list as
  `prefs.grab.items` / `prefs.grab.meta` and his own lists field by field (`own`), and the web app reads that
  shape — a new field needs a new key in the backup, the import and the share link, each one a place to forget;
  and PackingCore is the web app's model, held to it by the parity check. The NAMES already travel everywhere —
  the store, iCloud, the backup and its restore (both kinds of list), a share link and its import — so a heading
  among them travels too, with nothing new to forget. PackingCore, the parity check and the backup's shape are
  unchanged.
- **Why that form:** no keyboard types U+2063, so no name he ever typed is read as a heading — his "- Sunscreen",
  "❄️Hat", even a typed "## Not a heading", stay things exactly as they were; JS's `trim` and `jsTrim` leave it
  alone (it is no white space); XML and JSON both allow it. Checked against his own data (the private backup, read
  on this Mac only): no name of his starts with "#" or holds a control character. Where the form IS seen — the web
  app opening a shared link, or a device still on 0.84 — the line reads "## On me", which still says "a heading".
- **Reading** (`GrabLine.lines(stored:)`, the one door): a stored name whose trimmed form starts with the mark is a
  heading named by what follows, trimmed; a heading with no name is no line; every other name is a thing, kept
  exactly as stored. `headingName(stored:)` answers one name; `thingCount(stored:)` counts the things (a shared
  list's "7 things"). **Writing:** `GrabLine.stored(lines)`.
- **Cleaning** (`GrabLine.cleaned`, every save): names trimmed, blanks dropped; a thing named twice (by `normName`)
  kept once, the first; a heading cut to **`GRAB_HEADING_MAX` = 56** UTF-16 units (`GRAB_SHARE_ITEM_MAX` 60 less
  the mark and its space, so a heading arrives whole in a share link; a `grab` row cuts every name at 80). Two
  headings may share a name — each is its own line.
- **Never shown raw:** every screen reads a list through `GrabDefinition` (`items`, `lines`, `groups`), which hold
  names, never the stored form; the backup and the share link carry the stored form on purpose, and both are read
  back through `lines(stored:)`. Voice, Excel and the Obsidian page read no grab list; Search finds none.
- **His lists as they are** (no heading until he adds one) store, read, look and count exactly as before.

**Session state, `GrabState`** (`Codable`, per list, this device only):
- `done: [String]`, `skipped: [String]` (names exactly as the list spells them, compared by exact
  string, so two identical names on one list tick and skip together), and `at: Date` (`distantPast` = no
  session).
- `GrabState.resetHours = 6`.
- `current(for: items, now:)`: if `now − at > 6 h`, an empty `GrabState()`. Otherwise `done` and
  `skipped` are filtered to names still on the list, and `at` is kept. The 6 hours count from the **last
  tap or skip**, because each of those stamps `at = now`, not from the start of the workout. That is on
  purpose (decided 0.62: a list he is still ticking is still the same outing and must not empty itself
  under his hand), and the screen's footer says so (section 6).
- `active(items)` = items not skipped.
- `isComplete(items)` = `active` is not empty **and** every active name is in `done`. Nothing to take is
  not "all there".
- `missing(items)` = active names not in `done`, in list order.
- `inHand(items)` (0.62) = active names that are in `done`; `skippedCount(items)` = the list's names that
  are in `skipped`. The counter uses these, so it reads the list as it stands, never a name edited away.
- `tapped(name)`: stamps `at`. A skipped name comes back (un-skipped, **not** ticked); a ticked name is
  unticked; anything else is ticked (appended to `done`).
- `skipToggled(name)`: stamps `at`. A skipped name is un-skipped. Otherwise it is skipped **and unticked**.

**Where the state is kept** (`GrabStore`, in `GrabScreen.swift`):
- `UserDefaults` key **`ams.grab.<listId>`**, holding the JSON of `GrabState` (`Date` in Foundation's
  default encoding).
- Under any `-uiTesting…` launch it lives **in memory only**, so one test's ticks cannot reach the next.
- `held(id)` returns the raw stored state. `save(id, state)` writes memory and (when persistent)
  `UserDefaults`. `forget(id)` (0.61) removes both; it runs after one of his lists is deleted ("A deleted
  list's ticks go with it"). Only this device forgets: the other device keeps its own stored state for a
  list deleted elsewhere, unread (a few bytes, meaningless after 6 hours; see Open questions 36).
- The grab screen always reads and saves under its own `listId` (0.62), never under the id of a list it
  fell back to.
- (`state(_:items:)`, never called, was removed in 0.62.)

**Storage and sync of the list definitions.**
- A factory edit is **one shared row** (`SharedRow`), kind `"grab"`:
  - key = the factory id; the row id is `grab:<normalised id>`, e.g. `grab:swim`;
  - name = the label, or the id when there is no label;
  - `order` = the factory index;
  - `data` = `{gid, items, label, icon, tone}`; `gid` carries the id verbatim (so `run-out` survives
    normalisation); each item is cut to 80 UTF-16 units and the label to 24.
  - It travels as one `shared` record (`docs/store.md`). Saving again replaces it and never doubles it.
- The keys `meta["grabOwnLists"]`, `meta["grabHome"]`, `meta["grabOff"]` and `meta["grabSometimes"]` are
  each **one `meta` record**. So **all own lists together are one record**. Two devices changing different
  own lists while both are offline: the later write wins for all of them (`docs/store.md`, "What this
  gives up").
- The Home arrangement is **two** records, `grabHome` and `grabOff`, always written together by
  `setHomeGrabLists`. Each settles on its own (the later write wins per record), so after offline
  arranging on both devices one device's `grabHome` can meet the other's `grabOff`: a list in both is on
  Home (`grabHome` is read first; `grabOff` only stops the fill), a list in neither counts as new and
  takes a free place.
- Backup (`Library.backupFile`): `prefs.grab` = `{ items: {gid: [names]}, meta: {gid: {label, icon, tone}} }`
  for the factory rows (the web app's shape; since 0.85 the names hold his headings in their stored form, as the
  row does), plus our own keys `sometimes: {listId: [names]}`,
  `own: [{id,label,title,tone,icon,items}]` (`items` = `GrabLine.stored(lines)`, 0.85), `home: [ids]` and (0.61) `off: [ids]` ("or a restore would
  put them straight back"; since 0.62 it never names a deleted list). Each of our keys is written only when non-empty. When there are no factory
  rows but there are marks, own lists, an arrangement or off ids, `prefs.grab` holds only those keys.
- Import (`Importer`): rebuilds the factory rows from the union of `items` and `meta` ids, **sorted**
  (so row order is alphabetical, which is harmless because `grabLists()` uses factory order). It
  restores the marks for whatever list ids the file names (not checked against any list, unlike
  `setSometimes`), writes `own` back into `meta` as it stands, and restores `home` and `off` (each only
  when non-empty, string entries only, not checked against the lists). A file from before 0.61 (or the
  web app's) has no `off`, so its arrangement behaves as described in `homeGrabLists()` point 4.

**Tests** (model).
- `GrabListsTests.testTheFactorySixAreTheWebAppsAndInItsOrder`: the ids and order; `run-out` starts with
  Shoes; an empty library gives exactly the factory list.
- `GrabListsTests.testAnEditedListLiesOverTheFactoryOne`: a row overrides items and label; the title and
  icon stay factory; the other lists are untouched.
- `GrabListsTests.testTicksAndSkipsCountTheWayTheWebAppCounts`: tap, skip, active, missing, complete; a
  tap on a skipped name brings it back; skipping unticks; all skipped is not complete.
- `GrabListsTests.testTicksClearThemselvesAfterSixHoursAndFollowTheItems`: a name edited away is dropped;
  after 7 h the state is empty.
- `GrabListsTests.testTheSixHoursCountFromTheLastTap` (0.62): taps at 0 h and 5 h are still there at 10 h,
  gone at 12 h.
- `GrabListsTests.testTheCountIsOfTheListAsItStands` (0.62): a ticked or skipped name no longer on the list
  is not counted.
- `GrabEditingTests` (a second class in `GrabListsTests.swift`, section 7).
- `GrabCollectionTests` (Home slots, `grabOff` and own lists, sections 7 and 8; since 0.62 also
  `testADeletedListLeavesNoTraceInTheArrangement`, `testANameAlreadyInUseIsTaken`,
  `testEveryListCanWaitOffHome`).
- `GrabSometimesTests` (marks, opening state, own lists' marks and ticks, section 7).
- `GrabHeadingsTests` (0.85, his headings; every one seen RED on a planted fault — the faults and their red lines
  in spec 07 §11's row of 15 Oct 2026 and below):
  - `testAListIsGroupedUnderHisHeadingsAndTheirThingsAreNeverHeadings` — `items` holds the things alone; `groups`:
    the things above the first heading under none, each heading over its things, a heading with nothing under it
    not shown;
  - `testAListWithoutHeadingsIsOneFlatGroupAsBefore` — one group under no heading; "- Sunscreen", "❄️Hat",
    "## Not a heading", "#3 bottle", "Start fans" stay things and store unchanged;
  - `testHeadingsAreNeverCounted` — active, complete, a shared list's thing count, "1 in 10" and the opening state
    see no heading;
  - `testASaveKeepsHisHeadingsWhereHePutThem` (trimmed, a blank and a twin thing dropped, two headings of one name
    kept, a long heading cut to 56), `testAListOfHeadingsAloneIsRefused` (marks kept; his own list too),
    `testRemovingAHeadingKeepsItsThings` (they join the heading above; all gone = flat),
    `testAddingAHeadingKeepsTodaysTicks`;
  - every door: `testHeadingsSurviveTheStore` (both kinds; still one `grab:bike-out` record),
    `testHeadingsSurviveABackupAndItsRestore` (both kinds), `testChangingOneOwnListKeepsTheOthersHeadings` (a
    change to one of his lists and a deletion keep another's heading),
    `testHeadingsTravelInAShareLinkAndComeBackAsHeadings` (11 lines in the link, 7 things; imported, the same
    lines), `testTheStoredFormIsNeverShown` (U+2063 in no name, heading or group any list gives).
  - Red with a planted fault each (copied from the run): own lists written from their things — `XCTAssertEqual
    failed: ("Optional([PackingLibrary.GrabLine.thing("Racket")])") is not equal to
    ("Optional([PackingLibrary.GrabLine.heading("Court"), PackingLibrary.GrabLine.thing("Racket")])") - another
    list's change took this one's heading` (and the store and backup tests); the backup writing things only — `…
    - a restore lost his own list's headings`; the share link made from the things — `XCTAssertEqual failed:
    ("7") is not equal to ("11") - the link's lines: 7 things and 4 headings`; `items` holding the headings —
    `XCTAssertEqual failed: ("11") is not equal to ("7") - a heading was counted as a thing to take` (and four
    more); an empty heading shown — `XCTAssertEqual failed: ("["", "On me", "Empty for now", "After"]") is not
    equal to ("["", "On me", "After"]")`; a typed "## " read as a heading — `… - his names changed on the way
    through`; a save dropping two headings of one name — `testASaveKeepsHisHeadingsWhereHePutThem` red.
- `GrabFoldsTests` (0.87, done headings fold; each seen RED on a planted fault):
  - `testAHeadingIsDoneWhenEveryThingUnderItIsInHand` — 0 of 3, 2 of 3 (not done, no fold), 3 of 3 done; only that
    heading folds;
  - `testASkipCountsAsDoneAndSkipsAloneFoldSetAside` (0.130, renamed from `testASkipCountsAsDoneButSkipsAloneAreNot`) — one ticked and one skipped: 1 of 1, folds; both skipped: 0 of 0, set aside, folds (before 0.130: did not fold);
  - `testAHeadingsSkipLeavesEveryThingUnderItBehindAndTakesThemBack` (0.130, new) — ⊘ on a heading skips every thing under it and clears their ticks; again, with all of them skipped, it brings them all back unticked; other headings are untouched;
  - `testWhatIsUnderNoHeadingNeverFolds` — the things above the first heading, done, do not fold; Indoor swim (no
    headings) all ticked folds nothing;
  - `testAHeadingOpenedByHandFoldsAgainOnceDoneAgain` — opened by hand: not folded, kept while done; unticked:
    forgotten; ticked again: folds;
  - `testNothingStillToTakeIsEverFolded` — after each of eight taps, no folded heading holds a thing still missing.
  - Red with a planted fault each (copied from the run): done without "something in hand" — `XCTAssertFalse failed -
    a heading with nothing in hand folded — its skips could not be taken back`; the group under no heading allowed
    to fold — `XCTAssertFalse failed - the things above every heading folded` and `XCTAssertEqual failed: ("[0]") is
    not equal to ("[]") - a list without headings folded`; `keptOpen` not forgetting — `XCTAssertEqual failed:
    ("[1]") is not equal to ("[]") - a heading no longer done is still remembered as opened` and `XCTAssertEqual
    failed: ("[3]") is not equal to ("[1, 3]") - done again, it did not fold`.
- `PackingCore` `SharedRowsTests`:
  - `testGrabToRowsGrabFromRowsAListSurvivesTheRoundTripHyphenAndAll`
  - `testGrabToRowsTheRowIdIsStableSoTwoDevicesMergeInsteadOfDoubling`
  - `testGrabToRowsTheCodeIdSurvivesNormalisingVerbatimInDataGid`
  - `testGrabToRowsNothingIsInventedJunkAndDuplicatesBuildNoRows`
  - `testGrabIsAKindOfTheExistingSharedTableNotANewTable`
  - `testGrabToRowsKeepsTheJSQuirkOfTwoSpellingsOnOneRowId`

**Traps.**
- 🪤 A new shared-row kind does not survive PackingCore (it keeps only the web app's kinds). That is why
  own lists, the arrangement and the marks are in `meta`.
- 🪤 (0.85) A new FIELD on a `grab` row does survive the store, but not the next save (`grabToRows` writes the
  row afresh from `GrabList`'s five fields) nor the backup (`prefs.grab` is built field by field) — which is why
  his headings live among the names. And every writer of `meta["grabOwnLists"]` writes ALL his lists: one
  written from `items` instead of `lines` strips every heading on every list (planted, the model tests went
  red).
- 🪤 Until 4 Oct 2026 a free place on Home was always filled from the waiting lists, so "Off Home" put
  the very list he had taken off straight back at the end and the button seemed to do nothing; a model
  test even expected that refill. The arrangement now remembers what it left out (`grabOff`).
- 🪤 Until 4 Oct 2026 `saveGrabList`, `setSometimes` and `openingState` looked among the factory six
  only: a list of his own could not be filled, could not have a "1 in 10", and lost its ticks on every
  opening (the empty state was saved over the real one).
- 🪤 `grabToRows` keeps the JS quirk: `seen` holds the id as written while the row id is normalised, so
  'Bike' and 'bike' build two rows with one id.

---

## 6. One grab list open: `GrabScreen` (ticking)

**Purpose and origin.** "Tap each thing as you pick it up, ⊘ to leave one behind just this once;
'Ready to go' refuses until everything not skipped is in hand." Later changes:
- Test B.2: the count stays at the top while the list scrolls ("When scrolling, the counter moves out of
  sight").
- Test B.4: "Not yet" is a red card in the middle of the screen ("even more distinctive — maybe a pop-up
  window at the center of the screen").
- Both shipped in release 0.40 (28 Sep 2026).
- **0.84 (15 Oct 2026), grouped by Kind of thing — REPLACED in 0.85.** His words, on a picture of "Outdoor bike"
  open on the Mac — "0 of 17 in hand" over seventeen things in one flat run: "a bit more visual with some grouping
  … only for visuals but important to me"; on the look: "small headings in the list … maybe another colour, grey
  or something like that" (not the big headings of a trip). 0.84 grouped the list by each thing's Kind of thing by
  itself.
- **0.85 (15 Oct 2026), HIS OWN headings.** His words before 0.84 shipped: "How do I define the small headings,
  and how do I group the items in the various headings? I need to be able to do that, I believe." And his verdict
  on 0.84: "I think you have misunderstood the grab list, and you have made the sections wrong." His grab lists
  are free text ("Start fans", "Open windows" are no things of his), so a Kind of thing said nothing about them,
  and he was already making groups by hand with prefixes in the names ("- Sunscreen", "❄️…"). So the headings are
  his, set in Edit (section 7), shown here with 0.84's small grey look, which he liked. See "His own headings"
  below.
- **0.87 (15 Oct 2026), done headings turn green and fold.** His yes to the idea put to him: "Done headings turn
  green and fold: in a grab list, when everything under a heading is in hand, it turns green and folds to one line,
  like the groups on a trip. You scroll less at the door." See "Done headings fold" below.
- **0.130 (28 Nov 2026), a whole heading left behind.** His ask: "Ability to set not this time for a complete section, such as the Brompton… Fold a section when all items are either checked off or noted as not this time." See "A heading left behind (0.130)" below.
- **0.127 (22 Nov 2026), larger headings.** His picture of "Hike" open on the iPhone, its five done headings
  (Clothes, Nutrition, Tech, Other, Brompton) marked in orange: "Larger headings in the grab lists." The heading
  goes from Footnote to **Title 3** semibold — a size above the things' Body — and keeps everything else: grey
  while not done, green on its band when done, the ring (its size unchanged), the spacing (12 above, 2 below).
- **0.84, Share at the bottom right.** His words, the same day and the same picture (header: Edit · Share ·
  Done): "Please move the share button down to the bottom right. I almost never use it. Now that we are on it, can
  we make the share button more rounded?"

**How it is reached and left.**
- **In:**
  - a Home tile;
  - the Open a grab list Shortcut (`grabToOpen`);
  - (0.86) an entry under the app icon on the iPhone's Home Screen, or a list chosen in the Mac's Dock icon menu
    — the same `grabToOpen` (section 13b);
  - a tile in the Which grab list? menu, where the list replaces the menu inside the same sheet.
- **Out:**
  - "Done" (`grab-done`) → `dismiss()` — Escape too (0.62; ⌘. on an iPhone keyboard). While the list is
    being edited Done is hidden; since 0.92 the edit has Cancel (`grab-cancel`), which Escape presses, and the
    list stays open; a swipe down with something changed in the edit asks first (spec 06 §20a);
  - "Ready to go" on a complete list (it closes itself after 0.35 s);
  - "Delete the grab list" in the editor of one of his own lists (section 7);
  - the list going while it is open (0.62): deleted on the other device, or lost to a later write from
    there — the sheet closes by itself;
  - on the iPhone, swiping the sheet down.
- Opened from the menu, Done (and Delete) closes the **whole** menu sheet; there is no way back to the
  menu.
- The screen finds its list with `leaving ?? library.grabList(id: listId) ?? lastSeen ?? GRAB_FACTORY[0]`.
  `lastSeen` is the list as last found (kept by `onChange(of: grabList(id:), initial: true)`). When the
  list goes while open, that same `onChange` sets `leaving = lastSeen` and dismisses the sheet, so the
  screen closes still showing it. `leaving` is also set by Delete (section 7). Until 0.62 a list that
  went while open turned the screen into Indoor swim (`GRAB_FACTORY[0]`), and the next tick was saved under
  the swim list's key. `GRAB_FACTORY[0]` is now only reached for an id that never existed (Home never
  opens one).

**What is on screen** (not editing):
1. Header row (16 pt padding, 8 pt spacing):
   - the drawing at 36 pt in the tone;
   - `title`, 22 pt heavy `ink`, one line, scaling to 70 % (id `grab-title` since 0.86 — the tests read which
     list opened);
   - a spacer;
   - **"Edit"** (`grab-edit`): an outlined capsule in the tone;
   - **"Done"** (`grab-done`): a capsule filled with the tone, white text.
   - Until 0.84 **Share** (`grab-share`) stood between them — the drawn share mark only (`ShareMark`, 22 × 22,
     centred — 0.67; it was framed at 18 and, drawn on its 24-pt grid, hung 3 pt low and right), in an outlined
     capsule. Since 0.84 it is at the bottom right (item 6).
   - The buttons use `HeaderButtonStyle`: 17 pt bold (16 until 0.62, which overrode the `.font(17 bold)`
     written on them — spec 06 §20), minimum 36 tall, 14 pt side padding, 70 % opacity while pressed, words
     never cut.
2. The pinned counter (outside the scroll; 16 pt side and 10 pt bottom padding; a hairline under it):
   - **Not complete:**
     - `"<inHand> of <active> in hand"`, plus `" · <skipped> skipped"` when any of the list's names is
       skipped (`grab-count`), at 18 pt heavy monospaced digits, `ink`. Both numbers are counted against
       the list as it stands (`inHand`, `skippedCount`, 0.62);
     - under it an 8-pt progress bar: a `line` capsule with a tone capsule filling
       `inHand / active` of the width (0 when nothing is active). The bar is hidden from accessibility.
   - **Complete:** a 52-tall tone-filled rounded bar saying **"All there — go!"** (20 pt heavy white,
     `grab-allthere`) replaces both.
   - **All packed, the icon lands (0.134, his ask 29 Nov 2026: "animation when all packed?", an arrow
     from the list's icon down to the empty space under the help line).** When `change` turns the list
     complete, `land()` sets `landed` + `flying`: the title's 36-pt `GrabDoodle` goes to opacity 0 (keeps
     its room), a 120-pt `GrabDoodle` (`GrabScreen.landedSize`) is put under the help line + Share
     (32 pt above it, centred, `grab-landed`, accessibility label "All packed") at opacity 0 while
     flying. After **0.8 s** (the folds of `refold(delay: 0.4)` have settled, so the landing place stands
     still) a flier — the same 120-pt doodle in an overlay of the whole screen (coordinate space
     `grab-screen`, so the scroll view's edge does not cut it), scaled to the frame it stands on,
     tilted −12° at the start — springs (`.spring(duration: 1.6, bounce: 0.25)` — 0.9 s / 0.3 in the first try; his "make it fly a bit slower", 30 Nov 2026) from the title icon's
     frame to the landing frame (both read with `onGeometryChange`); on completion `flying` = false
     and the landed doodle shows. Reduce Motion: no flier, the landed doodle fades in (0.4 s ease-out).
     The flash (`flash`) is unchanged and comes first. Not complete any more (an untick, Start over):
     `landed`/`flying` false in 0.25 s, the icon back beside the name. Opening a list already complete:
     `landed` true at once, no flight. Hidden while editing (the editor replaces the list).
     UI test `testAllPackedTheIconLandsAndGoesBack`.
3. The scrolling list, one row per item in list order (**no** spacing between rows since 0.67 — 6 until
   then; 4 pt top, 16 pt side and 24 pt bottom padding), with a hairline under each row. A list with nothing on it (one just made) shows instead
   "Nothing on this list yet. Press Edit to put things on it." (17 pt semibold `ink`, 12 pt above and
   below, `grab-empty`; 0.62).
   - **A row is as tall as its words** (0.67): at least **`Metrics.line` — 30 pt on the iPhone, 22 on the
     Mac** — top to top, with 2 pt above and below the words (46 top to top until 0.67: 5 pt padding
     round a 26-pt circle, a 40-pt ⊘ and 6 pt between rows). His words, 6 Oct 2026: "Far too big buttons."
   - The row button (`grab-item-<n>`, the `.isSelected` trait when ticked), 8 pt between its parts:
     - a `TickCircle` (TripScreen.swift) **`Metrics.mark` across — 18 pt on the iPhone, 14 on the Mac**
       (26 until 0.67): tone outline (1.6), or a `line` outline when skipped; ticked = filled tone with a
       white tick (stroke a tenth of the circle);
     - the name in **Body**, semibold, or regular when ticked; `muted` when ticked or skipped, else `ink`;
       struck through in `muted` when skipped;
     - when skipped, at the right: **"only sometimes"** if the name (by `normName`) is marked only
       sometimes for this list, else **"not this time"** (Footnote semibold `muted`).
   - The skip button (`grab-skip-<n>`), **`Metrics.lineButton` wide (40 / 30) and as tall as the line**
     (40 × 40 until 0.67): `AsideMark` (shared with the trip screen), drawn on the 24-pt grid, stroked 1.8
     in `muted` and shown at **`Metrics.glyph` (20 / 16)** with `onGrid` (24 until 0.67): the ⊘ (a circle
     with a slash); when skipped, the ↻ (an arrow round). Accessibility label "Leave <name> behind, just
     this once" or "Take <name> along after all".
   - Rows are keyed by their position (`id: \.offset`).
   - **Under his own headings (0.85)** when he has set any (the rule under "His own headings" below): his
     things above his first heading come first, under no heading; then each of his headings — a **grey
     heading** (`grab-group-<g>`, `g` = 0, 1, … his headings top to bottom, as shown) — and the things under it,
     down to the next. The heading: his words as he typed them, **Headline (17 pt) semibold in `muted`, letter-spacing
     0.4** (0.127; Footnote 13 pt until 0.126), one line (cut at the end), left; **12 pt above it (4 when it is the very first line), 2 below**; no
     tick, no count in words, no line of its own (the line under the row above stays); the `.isHeader` trait.
     Since 0.87 the trip's small ring sits 6 pt right of the words and a done heading turns green and folds —
     "Done headings fold" below. Not in
     capitals: 0.62 took capitals with letter-spacing out of every heading (spec 06 §21). This is 0.84's look,
     kept (`groupHeading`, the `kindHeading` of 0.84). A line keeps its id by its place among the list's THINGS
     (`grab-item-<n>`, `grab-skip-<n>`), whichever heading shows it. A list with no headings is one flat run with
     no `grab-group-…` at all, exactly as before 0.84.
4. **"Ready to go"** (`grab-ready`), 12 pt above (14 until 0.67): full width, **`Metrics.tap` tall — 36
   on the iPhone, 26 on the Mac** (`Metrics.row`, 40 / 30, until 0.67), a radius-12 rounded rectangle
   filled with the tone, Body semibold white. **Never grey.**
5. **"Start over"** (`grab-reset`): only when the list differs from how it opens — something ticked, or
   the skipped names not exactly the "only sometimes" ones (0.62; before, whenever anything was ticked or
   skipped). Callout semibold `muted`, **`Metrics.compact` tall (32 / 24)**, 4 pt under Ready to go
   (`Metrics.tap` tall, nothing between, until 0.67).
6. A footer, 8 pt above, in one row (`HStack`, top-aligned, 12 apart):
   - the words, **Subheadline** (15 pt before 0.62) `muted`, filling the row: "Tap each thing as you pick it up — or
     tap ⊘ to leave something behind, just this once; ⊘ at a heading leaves everything under it behind. Ticks and
     skips clear themselves 6 hours after your last tap." (0.130 added the clause about a heading; 0.62: it said
     "after 6 hours", 14 pt.)
   - at the right, **Share** (`grab-share`, 0.84; accessibility label "Share"): a ROUND button,
     **`ShareDoor.roundSize` across — 38 on the iPhone, 30 on the Mac** — the drawn share mark (`ShareMark`, 55 % of
     the circle, in the tone) on the tone at 10 % with a 1.4-pt ring in the tone, as Edit is outlined. Never grey.
     So its right edge is the list's (Ready to go's) right edge and its top is under Ready to go (and Start over).
     It is shown with or without things on the list, hidden while editing (the editor has no footer), and opens the
     share sheet as before (section 10). His words, 15 Oct 2026: "Please move the share button down to the bottom
     right. I almost never use it. Now that we are on it, can we make the share button more rounded?"

The whole screen is the container `grab-detail` on a `bg` background.

**Behaviour.**
- **Opening:** `state = library.openingState(listId:, held: GrabStore.held(listId))`, then it is saved
  straight away. (0.86) Then `GrabQuickActions.didOpen(listId)`: the list goes first in this iPhone's record of
  openings and the entries under the app icon follow (section 13b; nothing on the Mac). A session still under way (`at` within 6 h) is kept exactly as it is. Otherwise a fresh
  session starts with `at = now` and the list's "only sometimes" names already skipped (section 7). The
  held ticks are filtered against the list's own names for every list, factory or own (`openingState`
  reads `grabList(id:)`; until 0.61 it read the factory six only, so an own list's ticks were lost on
  every opening and the empty state was saved over them). Opening and every later save use the screen's
  own `listId` (0.62; it used `list.id`, which was Indoor swim's when the list had vanished).
- **A tap on a row** → `tapped(name)`. **A tap on ⊘/↻** → `skipToggled(name)`. Each change:
  1. records whether the list was complete;
  2. applies the change;
  3. clears any "Not yet" message;
  4. saves to `GrabStore`;
  5. if the list has **just become complete**, sets the flash on and turns it off again after **1.2 s**.
- **The flash:** the whole screen is overlaid with the tone at 35 % opacity (it does not take taps),
  animated ease-out over 0.6 s. "You are usually at the bottom of a long list when it lands."
- **"Ready to go":**
  - complete → flash on (it is not switched off again; the sheet closes under it), and `dismiss()` after
    **0.35 s**;
  - otherwise the "Not yet" card shows, with a message:
    - the list is empty (0.62): **"Nothing on this list yet. Press Edit to put things on it."** (it said
      "everything is skipped");
    - nothing missing (every item skipped): **"Nothing left to take — everything is skipped."**;
    - 1 to 3 missing: **"Still missing: A, B, C."** (comma-separated, list order);
    - 4 or more: **"<N> things still missing."**
- **The "Not yet" card** (overlay):
  - the screen dimmed with black at 35 %; tapping the dim closes the card;
  - a card at most 340 wide, 24 pt padding, `card` fill, corner radius 20, 2-pt red stroke, shadow;
  - in it: a red 56-pt circle with a white "!" (30 pt black weight, hidden from accessibility);
    **"Not yet"** (28 pt heavy red, `grab-notyet`); the message (18 pt semibold `ink`, centred,
    `grab-message`); **"Keep packing"** (a red filled capsule stretched to the card width,
    `grab-message-ok`), which closes it.
  - Red is the To do colour `#dc3d43`.
  - The card appears and goes without animation (a plain `if` in an overlay); the content under it keeps
    its state.
- **"Start over"** (0.62) replaces the state with the list's opening state —
  `openingState(listId:, held: nil)`: nothing ticked, the "only sometimes" names skipped again, `at = now`
  — and saves it. (Until 0.62 it was an empty `GrabState()`, so the "only sometimes" things counted as to
  take until the list was opened again, and only if nothing had been tapped since.)
- The counter is counted against the list as it stands (`inHand`, `skippedCount`), so a list whose names
  change while it is open (an edit arriving from the other device) can no longer read "8 of 7".
- **The list goes while open** (0.62): the screen closes, still showing the list as last seen (see "How
  it is reached and left"). Nothing is saved under another list's key.

**His own headings** (0.85; `GrabDefinition.groups` in `PackingLibrary/GrabHeadings.swift`). He sets them in Edit
(section 7); a thing belongs to the heading above it.
- **Groups:** one per heading he set, in his order, holding the things below it down to the next heading; first, a
  group under NO heading holding the things above his first heading (no `grab-group-…` is drawn for it). A heading
  with no thing under it is **not shown** (Edit still has it — he may be building the list). A list with no
  headings is one group under no heading: flat.
- **Numbering:** `grab-group-<g>` counts the headings SHOWN, top to bottom, from 0 — the group under no heading is
  not one of them.
- **Never counted:** headings are not in `items`, so the count ("x of y in hand", "· n skipped"), the bar, ticks,
  skips, Still missing, "All there — go!", Ready to go, Start over and the 6-hour rule are exactly as before. "Still
  missing: A, B, C." names things in the list's order, which is the order on screen.
- **Where:** wherever a grab list is open for picking — `GrabScreen`, from a Home tile, Grab Lists, the Action
  button's menu or a Shortcut.

**A heading left behind (0.130; model `PackingLibrary/GrabFolds.swift`, screen `groupHeading` in `GrabScreen`).** His ask of 28 Nov 2026 (see the purpose list). Only the open list (not Edit).
- **Before.** One thing at a time could be left behind (the ⊘ on its line, `grab-skip-<n>`); a heading had no button. A heading whose things were ALL skipped was not done and stayed open (the "Done" rule above needed at least one thing in hand).
- **The button.** Each of HIS headings has, at its right end, in the same column as the ⊘ on each thing, a button — `grab-group-<n>-aside`. Label "Not this time for <heading>" with ⊘; when every thing under it is already skipped, label "Take <heading> this time" with ↻. Things above the first heading (under no heading) have no heading button.
- **Rule.** Tap with at least one thing under it not skipped: every thing under that heading is skipped (as ⊘ on each would do) and their ticks are cleared (a skipped thing is not in hand). Tap with all of them skipped: every one comes back, unticked. Other headings are not touched. A heading with no things under it shows no button. Ticks and skips stay on this device only and clear after 6 hours as before; Start over brings the list back to how it opens; the count at the top shows "· N skipped" as before; the "Ready to go" rules are unchanged.
- **Fold rule changed.** A heading is done for folding when every thing under it is in hand or skipped — also when ALL are skipped ("set aside", 0 of 0). `testASkipCountsAsDoneAndSkipsAloneFoldSetAside`. Timing, animation, opening by hand and `keptOpen` are as in "Done headings fold".
- **Look, set aside.** The heading stays grey (no soft green band, no green check; nothing is in hand), its name struck through, and the small words "not this time" stand at its right before the ↻ button (`grab-group-<n>-notthistime`). A tap on the heading opens it to show its things and a second tap folds it again. A heading with some things in hand and the rest skipped turns green with the check, as in 0.87.
- **Help line** under Ready to go (exact words): "Tap each thing as you pick it up — or tap ⊘ to leave something behind, just this once; ⊘ at a heading leaves everything under it behind. Ticks and skips clear themselves 6 hours after your last tap." (before: without the clause about a heading).
- **Guide.** How it works (grab list part; Signs in this app: ⊘ at a heading, the grey struck-through heading), Words ("Set aside ⊘") and What's new 0.130 say the same.

**Done headings fold** (0.87; model `PackingLibrary/GrabFolds.swift`, screen `groupHeading`, `toggleFold`, `refold`,
`showFolds` in `GrabScreen`). His yes of 15 Oct 2026 (see the purpose list). Only the open list (not Edit).
- **The ring.** (0.127: the trip's own heading ring is gone, the trip has the group's round tick alone; the grab list keeps this ring, it has no tick button on its heading.) Beside each of his headings, 6 pt right of its words (the words, the ring, then a spacer), the trip's
  `GroupProgressMark` (0.82, spec 07 part 20; TripScreen.swift) — **14 pt across on the iPhone, 11 on the Mac**, a
  hairline `line` track that fills in the trip's green (`AppSection.events`) from the top, clockwise, as the
  heading's things are ticked: **in hand / to take**, where "to take" is its things not skipped (⊘) and "in hand"
  those of them ticked — the top count's own rule (`inHand`, `active`) asked of the heading's things alone
  (`GrabState.progress(of:items:)` → `GrabGroupProgress`). It is not drawn while every thing under the heading is
  skipped (nothing to take; the trip does the same for a group all set aside). The heading keeps its height (the
  ring is smaller than the words). Not a button. ONE accessibility element, `grab-group-<g>-progress`, whose LABEL
  is its words: **"<in hand> of <to take> in hand"**, **"all in hand"** when done (the mark's `word` is "in hand"
  here, "packed" on a trip). The heading's text keeps `grab-group-<g>` and his words as its label.
- **Done** (`GrabGroupProgress.done`) — **at least one thing under the heading in hand, and every one not skipped in
  hand**: the whole list's "All there" rule (`isComplete`) asked of the heading's things. Decided by the build:
  **a skipped thing counts as done** — it does not hold its heading open (he chose to leave it behind); and **a
  heading whose things are ALL skipped is NOT done** — nothing under it is in hand (until 0.130 it also stayed
  open with its ↻ in reach; since 0.130 it is "set aside" and folds, grey — see "A heading left behind"). Done, the heading reads as a trip's done group: the ring becomes the filled
  green check (a short spring; a fade with Reduce Motion — the mark's own), the words turn the trip's green
  (`GroupProgressMark.words`: `#227147` by day, `#2f9e63` at night), on the trip's **soft green band** — a radius-8
  rounded rectangle in `AppSection.events` at 10 % by day, 18 % at night, 6 pt past the heading's row on each side
  and 2 above and below; 0.3 s ease-in-out (0.2 with Reduce Motion).
- **It folds.** A done heading's things fold away to that one line: their room closes and they cannot be seen,
  heard by VoiceOver or tapped (`grab-item-<n>` / `grab-skip-<n>` are not in the tree). The things are still on
  the list — counted, and named by Still missing (which a folded heading never holds: only a done one folds).
  - **When:** **0.4 s after the tap** that made it done (the tick lands and the check springs in first), if it is
    still done then (a quick untick keeps it open) — `refold(delay: 0.4)` from every tick, untick, skip and Start
    over (`change`).
  - **How:** **0.3 s ease-in-out**: the things fade as their room closes from the bottom up (the rows' frame to
    0 tall, top-aligned and clipped), and what is below moves up with it. **Reduce Motion: a 0.2 s fade and no
    movement** — the things fade out and then their room goes at once; opening, the room comes back at once and
    they fade in (`faded` and `folded`, the same groups but for those 0.2 s).
  - **A list opened with a heading already done** shows it folded at once, no animation (`refoldAtOnce` on appear);
    so does the list after his Save in Edit (`saveEdits`), and a list whose headings changed on the other device
    (`onChange(of: list.groups)`) — both forget what he had opened by hand, the groups' places may have moved.
- **Opening it again.** A tap on a done heading's line (its words, its ring, or the band's row — the whole row is
  the target, `contentShape`) **opens a folded one** and **folds an open one again**; a tap on a heading not done
  does nothing, so nothing still to take is ever hidden. VoiceOver: the words' hint says "All in hand, folded. Tap
  to see its things." or "All in hand. Tap to fold it." (no hint while not done). A heading opened by a tap stays
  open while it is done — later ticks elsewhere do not fold it (`keptOpen`); once it is no longer done (a thing
  under it unticked, or a skip taken back) that is forgotten, so the next time everything under it is in hand **it
  folds again**. Opened-by-hand is the screen's alone, while the list is open: closed and opened again, a done
  heading is folded.
- **Untick → open.** Unticking a thing under an opened heading makes it not done: green, check and band go back to
  the grey words and the ring (0.3 s), and it stays open.
- **Never folds:** the things above his first heading (under no heading); a list without headings (one plain run,
  as before); a heading with nothing in hand. **Unchanged:** the count "x of y in hand" (· "n skipped"), the bar,
  "All there — go!" and its flash, Still missing / Not yet, Ready to go, the footer and Share. **Start over** opens
  every heading (nothing is ticked any more, so none is done).
- **Nothing is stored.** The folds follow the ticks and skips, which are this device's own (`GrabStore`); nothing is
  synced, backed up or shared, and the web app is unaffected.

**Grouped by Kind of thing** (0.84 — **REPLACED in 0.85** by his own headings, above: `GrabKinds.swift`, its launch
mode `-uiTestingGrabKinds`, `SampleLibrary.grabKinds()`, the UI test `testAnOpenGrabListIsGroupedByKindOfThing` and
the model `GrabKindsTests` are gone; kept here as the record of what 0.84 did). Only the LOOK changed: the list was
still a run of names in his order — nothing was stored, ticked, skipped or counted differently, and Edit showed it
flat, as he made it.
- **A name's kind** is the Kind of thing (`category`) of his THING of that name, matched by `normName` (trimmed,
  lower-case, spaces collapsed) — the first such thing with a kind. A name that is none of his things (a grab list's
  names are free text: "GPS course", "Bar | Dried fruit"), or a thing whose kind is blank, has no kind. Only the name
  is matched (not a thing's Swedish name). The index is built in one pass over his things each time the screen is
  drawn (a tick redraws it).
- **When:** the list's names have **two kinds or more**. "Other" does not count — it sorts nothing — so a list all of
  one kind, of one kind plus names the app does not know, or of nothing known, stays **flat with no heading at all**,
  exactly as before 0.84. An empty list has none.
- **Order of the groups:** his kinds of thing in HIS order (`categories()` — his own list once he has changed it,
  otherwise the app's twelve); then a kind a thing still carries that is no longer on his list (from the web app or
  an older device), in the order the list first meets it, under the thing's own spelling; **"Other" always last**.
  The heading is the kind as his list spells it ("sport gear" on a thing reads "Sport gear" when his list says so).
- **"Other"** holds the names with no kind — and the things of a kind he himself called "Other", which is shown
  last too, not where his list puts it (decided by the build: one "Other", always at the foot).
- **Within a group** the lines keep the list's own order.
- "Still missing: A, B, C." under Not yet names them in the LIST's order, which can differ from the grouped
  order on screen (decided by the build: the message is about what is missing, not where).
- **Where:** wherever a grab list is open for picking — `GrabScreen`, from a Home tile, Grab Lists, the Action
  button's menu or a Shortcut. The **editor stays flat** in his order (decided by the build: the order he edits is
  the order that decides the order within each group, and a row moved by its grip must move where he sees it).

**Data.** Reads the list definition (its `lines`, so its headings, since 0.85) and `sometimes(listId:)`. Reads and
writes `UserDefaults ams.grab.<listId>`. Nothing about ticking is synced or backed up. (0.84 also read his things'
kinds and his list of kinds for its grouping; 0.85 reads neither.)

**iPhone vs Mac.** The Mac sheet is at least **480 × 600**. Share at the foot is 38 across on the iPhone, 30 on
the Mac (0.84); his own headings are Headline semibold on both since 0.127 (17 pt on the iPhone; Footnote 13 pt until 0.126). Everything
else is the same.

**Tests.**
- UI `testAGrabListOpensUnderHisHeadings` (0.85, `-uiTestingGrabHeadings`, spec 06 §25): Outdoor bike (`grab-4`)
  shows exactly `grab-group-0…2` reading "On me", "On the bike", "After" and no `grab-group-3`; "Check the tyres"
  (`grab-item-0`) above the first heading; top to bottom each heading and then its lines — 1–4, 5–7, 8–9 — each
  line under its heading; the count reads "0 of 10"; in Edit, `grab-heading-1`, `-6`, `-10` hold the three
  names, with no `grab-sometimes-` beside them, `grab-rename-0` "Check the tyres" and `grab-rename-2` "Helmet".
  Pictures `grabhead-open`, `grabhead-edit` (day and night). RED with planted faults: the open list drawing no heading — `XCTAssertTrue failed - no heading on the open list`; the
  headings counted — `XCTAssertTrue failed - the headings were counted: '0 of 13 in hand'`; Edit drawing a heading as a
  thing's row — `XCTAssertTrue failed - no heading row 1`. Green on the iPhone (iOS 27, "Packing CI head", day and
  night, with 21 other grab-list tests) and on GitHub's Mac in a probe (8 of 8 light with six grab-list
  neighbours; the dark step green too, though the runner's Mac stayed light).
- UI `testAHeadingsSkipLeavesItsPartBehindAndFolds` (0.130, `-uiTestingGrabHeadings`): ⊘ on a heading (`grab-group-<n>-aside`) leaves every thing under it behind and the heading folds, grey, its name struck through, with `grab-group-<n>-notthistime` "not this time"; a tap on the heading shows its things; ↻ brings them back unticked.
- UI `testADoneHeadingTurnsGreenAndFolds` (0.87, `-uiTestingGrabHeadings`): Outdoor bike (`grab-4`), "0 of 10";
  `grab-group-1-progress` reads "0 of 3 in hand", `grab-group-0-progress` "0 of 4 in hand"; `grab-item-0` (under no
  heading) ticked → "1 of 10" and, 1.2 s on, still there; items 5 and 6 ticked → "2 of 3 in hand", 5–7 still there;
  item 7 → "all in hand" and `grab-item-5…7` gone, `grab-group-1` still "On the bike", `grab-group-2` less than 30
  pt under it, items 4 and 8 still there, "4 of 10"; a tap on `grab-group-1` → 5–7 back, still "all in hand"; item
  6 unticked → "2 of 3 in hand" and, 1.2 s on, 5–7 still there; ticked again → "all in hand" and folded again;
  `grab-skip-9` → `grab-group-2-progress` "0 of 1 in hand"; item 8 → "all in hand", items 8 and 9 gone, "5 of 9";
  `grab-reset` → items 5–9 back, "0 of 3 in hand" and "0 of 2 in hand". Pictures `grabfold-done`,
  `grabfold-opened`, `grabfold-two` (day and night). RED with planted faults (copied from the runs):
  no fold after a tick — `XCTAssertTrue failed - the done heading did not fold`; a tap on a folded heading doing
  nothing — `XCTAssertTrue failed - a tap on the folded heading did not open it`; opened-by-hand never forgotten —
  `XCTAssertTrue failed - done again, the heading did not fold again`; no ring — `XCTAssertTrue failed - 'On the bike'
  has no ring: ''`; a skip counted as a thing to take — `XCTAssertTrue failed - the skip was counted as a thing to
  take: '0 of 2 in hand'`. Green on the iPhone (iOS 27, "Packing CI fold", day and night, with 18 grab-list and
  heading neighbours and the trip's `testAGroupTurnsGreenWhenItsLinesArePacked`, whose ring it shares) and on
  GitHub's Mac in a probe (5 of 5, light, with `testAGrabListOpensUnderHisHeadings`,
  `testHisOwnHeadingGroupsAGrabList`, `testAGrabListCountsRefusesAndClears` and the trip's ring test).
- UI `testHisOwnHeadingGroupsAGrabList` (0.85, the sample): Indoor swim has no `grab-group-0` and "0 of 7"; Edit →
  "In the bag" into `grab-add-heading-name`, `grab-add-heading` → `grab-heading-7` holds it, with no
  `grab-rename-7` and no `grab-sometimes-7` (`grab-sometimes-6` still there); its grip dragged onto row 6's (the
  Mac: `grab-up-7`) → `grab-heading-6`, `grab-rename-7` "Flip-flops"; Save → `grab-group-0` "In the bag", no
  `grab-group-1`, item 5 above it and item 6 (Flip-flops) under it; still "0 of 7"; a tick on item 6 → "1 of 7";
  Done and open again → the heading is kept; Edit, `grab-remove-6` → the heading goes, `grab-rename-6` is
  Flip-flops; Save → no `grab-group-0`, "1 of 7". Pictures `grabhead-edit-new`, `grabhead-open-new`. RED with
  planted faults: the open list drawing no heading — `XCTAssertTrue failed - no heading on the open list`; a heading
  counted — `XCTAssertTrue failed - the heading was counted: '0 of 8 in hand'`; A new heading adding a thing —
  `XCTAssertTrue failed - the new heading is not last in the list`; removing a heading taking the thing under it —
  `XCTAssertTrue failed - its thing went with it`; a heading over a list without his — `XCTAssertFalse failed - a list
  without headings of his has a heading`. Green on the iPhone (day and night) and on GitHub's Mac (the probe; there
  ▲ moves the heading).
- (0.84, gone in 0.85) UI `testAnOpenGrabListIsGroupedByKindOfThing` (`-uiTestingGrabKinds`): Indoor swim (`grab-0`)
  shows exactly `grab-group-0…3` reading "Electronics", "Sport gear", "Comfort & misc", "Other" (his order, with
  Electronics moved first — not the app's) and no `grab-group-4`; top to bottom each heading and then its lines —
  item 5 (Sports watch); 1, 2 (Goggles, Swim cap); 3 (Towel); 0, 4, 6 (Swim trunks, Drink / water bottle,
  Flip-flops) — each line under its heading; the count reads "0 of 7", a tick on item 5 → "1 of 7" and item 5
  selected; Done; Outdoor bike (`grab-4`, the watch its one thing of his) has lines and no `grab-group-0`. Pictures
  `grab-kinds`, `grab-kinds-flat`. Seen RED twice with a planted fault: the groups in the order the list meets them
  — `XCTAssertEqual failed: ("["Sport gear", "Comfort & misc", "Electronics", "Other"]") is not equal to
  ("["Electronics", "Sport gear", "Comfort & misc", "Other"]") - the headings, in his order of kinds`; one kind
  enough for headings — `XCTAssertFalse failed - a list of one kind has a heading`. Green on the iPhone (iOS 27,
  day and night) with the other 20 grab-list tests, and on GitHub's Mac in a probe (light; the runner's Mac stayed
  light with dark asked for).
- (0.84, gone in 0.85) Model `GrabKindsTests`: `testThingsGoUnderTheirKindInHisOrderAndTheRestUnderOtherLast` (the app's twelve
  in order, the list's order within, every place under exactly one heading),
  `testHisOwnOrderOfKindsDecidesAndHisSpellingIsTheHeading`, `testAListOfOneKindStaysFlat` (one kind; one kind and
  unknown names; nothing known; empty), `testNamesMatchHisThingsLooselyAndAThingWithNoKindIsOther`,
  `testAKindNoLongerOnHisListComesAfterHisAndBeforeOther`, `testHisOwnKindCalledOtherIsTheOtherHeadingLast`. Red on
  the same two planted faults (four and three of the six).
- UI `testShareSitsOnItsHeadersCentreLine` (grab half changed in 0.84): `grab-edit` on `grab-done`'s centre line;
  `grab-share` under `grab-ready` (its top below Ready to go's foot), its right edge within 1.5 pt of Ready to go's,
  round (width = height within 1), and it opens `share-screen`. Pictures `share-grab-header`, `share-grab-foot`.
  Seen RED with Share planted back in the header: "Share is not under Ready to go". Green on the iPhone and on
  GitHub's Mac (the probe, with `testAnEmptyGrabListSaysHowToFillIt`, whose Share is now at the foot).
- UI `testAGrabListCountsRefusesAndClears`:
  - `grab-0` opens `grab-detail`; the count starts "0 of";
  - `grab-item-0` → "1 of"; `grab-skip-1` → the count contains "skipped";
  - `grab-ready` shows `grab-message` and `grab-notyet` and the screen stays open;
  - `grab-message-ok` closes the card;
  - `grab-reset` → "0 of" with no "skipped"; `grab-done` closes.
- UI `testAGrabListAndItsTilesAreSmall` (0.67): `grab-0` on Home is at most `Metrics.tap` tall (36 / 26)
  and at least 6 less; in Indoor swim the rows `grab-item-0…6` are at most `Metrics.line` (30 / 22) top to
  top and at least 8 less; `grab-skip-0` is no taller than a line; `grab-ready` is at most `Metrics.tap`
  tall. Pictures `tight-home-tiles`, `tight-grab`, `tight-grab-foot`. Seen red on 0.66's sizes: "a grab
  tile is 50.0 points tall; at most 36.0".
- UI `testAShortcutOpensAGrabListOrTheNextTrip`: `-openGrab Bike` opens `grab-detail`.
- UI `testTheActionButtonMenuOpensTheChosenGrabList`: a menu tile opens `grab-detail`.
- UI `testTicksOnHisOwnGrabListSurviveClosingIt`: a list made with Make ("Golf": Clubs, Balls) is filled
  and saved ("0 of 2 in hand"); `grab-item-0` → "1 of 2 in hand"; Done, reopen `grab-6` → still "1 of 2 in
  hand" and `grab-item-0` is selected.
- UI `testSaveKeepsTodaysTicksAndStartOverSetsAsideWhatIsTakenOnlySometimes` (0.62): Indoor swim, tick
  item 0 → "1 of 7 in hand"; Edit, mark `grab-sometimes-1`, Save → "1 of 6 in hand · 1 skipped" with item
  0 still selected; Start over → "0 of 6 in hand · 1 skipped", item 1 "only sometimes", and `grab-reset`
  gone.
- UI `testAnEmptyGrabListSaysHowToFillIt` (0.62): a list made with Make shows `grab-empty`; Ready to go's
  message does not say "skipped"; Share says `share-empty`; Save with nothing on it says
  `grab-save-needs` and stays in the editor; after adding "Board" and saving, "0 of 1 in hand".
- UI `testAGrabListGoneWhileOpenClosesInsteadOfBecomingAnother` (0.62, iPhone only,
  `-dropOwnGrabListsOnReturn`): his "Kayak" open with a tick; the own lists go while the app is away; on
  return `grab-detail` has closed, `grab-6` is gone, and Indoor swim reads "0 of 7 in hand".
- Model: `GrabListsTests` (counting), `GrabSometimesTests` (opening state;
  `testTicksOnHisOwnListSurviveClosingIt`: a tick on an own list survives `openingState` with the held
  state, and `at` is unchanged).
- **Not covered:**
  - the "All there — go!" bar and the flash;
  - Ready to go closing a complete list;
  - the "Still missing" and "N things still missing" wordings;
  - tapping the dim to close "Not yet";
  - ticks surviving close and reopen on a FACTORY list (only an own list is reopened in a UI test);
  - the 6-hour expiry in the app (the model test pins it);
  - "8 of 7" on screen (it needs an edit from another device; the model test pins the counting);
  - his headings changing while the list is open (an edit arriving from the other device; the screen reads
    `lines` on every redraw);
  - a heading cut at the end on a narrow screen;
  - a heading with nothing under it being hidden on screen (the model pins `groups`);
  - (0.87) the fold's animation and its Reduce Motion fade, a done heading folded again by a second tap, and a list
    opened with a done heading already folded;
  - (0.87) a heading whose things are all skipped showing no ring (the model pins it not done; since 0.130 the UI
    test sees its "not this time" words and ↻ instead).

---

## 7. Editing a grab list, and "only sometimes"

**Purpose and origin.**
- Editing is the web app's v163: "the iPhone is where he edits them". The edits are saved for the account,
  so the other device has the same list. The hint says "Saved for both your devices."
- **"Only sometimes"** came in release 0.7 (23 Sep 2026): things that belong on a list but that he takes
  perhaps one time in ten (the safety buoy belongs to open-water swimming). They start **skipped**, greyed
  and out of the count, and one tap brings one into today's session. Only the **default** is stored; the
  skip itself is the device's session state and still clears after 6 hours.
- **His own lists** (release 0.61, 5 Oct 2026; the code comments date the fix 4 Oct 2026): "Grab lists you
  make yourself can now be filled: Edit, add things, mark one “1 in 10”, Save — it all stays." Until then
  Save took the factory six only and his additions to a list he had made were silently thrown away.
- **Deleting one of his own** (the same release, under New): "A grab list you made yourself can be
  deleted: Edit, then Delete grab list at the bottom. It asks first." The code comment: "4 Oct 2026: there
  was no way to." The factory six "can be taken off Home, never thrown away."
- **His own headings** (0.85, 15 Oct 2026): "How do I define the small headings, and how do I group the items in
  the various headings? I need to be able to do that, I believe." — after 0.84 had grouped the open list by Kind of
  thing ("you have made the sections wrong"). The same idea and words as a template's headings, which he already
  knows: "A new …" to add one (a template's "A new section"), the name tapped to change it, ≡ to move it, ✕ to
  remove it with its things staying ("Its things stay, under no heading" on a template). Unlike a template's, a
  grab list's heading moves ALONE, like a line: a thing belongs to the heading above it, so he groups things by
  moving them (or the heading) — a grab list has no Section field per thing.
- **"Heading above"** (0.85, the same day, before it shipped): a new heading from the foot goes last, a long drag
  away on his 17-thing lists — so holding a thing (right-click on the Mac) offers "Heading above", which puts a
  heading exactly there, ready to be named. The foot's "A new heading" stays.

**How it is reached and left.**
- **In:** "Edit" (`grab-edit`) on an open list.
- **Out:** "Save" (the same button, now filled; ⌘S since 0.92) — unless nothing is left on the list, when the
  editor stays open and says so (0.62). **"Cancel"** (0.92, Cancel everywhere — his words, 19 Oct 2026: "the cancel
  function should be existing throughout the whole app right?"): at the header's left while editing, outlined
  muted, id `grab-cancel`, Escape too (`cancelEdits`; on the Mac the editor's `onExitCommand`, and the sheet holds still
while editing so Escape does not close it — spec 06 §20a) — the draft is thrown away (nothing was written while
  editing) and the list shows as it was, still open. Until 0.92 an edit had no Cancel and no Escape. A swipe down
  while editing: with nothing changed it closes the list; with something changed it asks "Discard changes?" first —
  Discard closes the list without the edit, Keep editing stays (0.92, the app's rule, spec 06 §20a; until then the
  swipe threw the draft away without a word). On one of his own lists, "Delete
  the grab list" closes the sheet and the list is gone.
- While editing, the counter, Share and Done are hidden. The button's identifier stays `grab-edit`
  whether it reads "Edit" or "Save".

**What is on screen** (editing) — the list's lines in his order, things and (0.85) his headings, each heading a
line of its own (0.84 showed it flat while the open list was grouped by kind):
1. The header with **"Cancel"** first (0.92, `grab-cancel`; **0.128: `HeaderButtonStyle(tint:, filled: false)`, an outlined button like Edit; Cancel, heading and Save stay on ONE line; the icon + name (`grab-title`) are centred on the page on their own (a ZStack over the buttons' line, 96 pt kept clear each side) (his words: "the button is its own entity, and the heading, including the icon, is centred on its own") — before 0.128 plain words (`BarCancelStyle`) with the icon + name at the left next to it; only on the grab list's edit page**) and **"Save"** (a capsule filled with the tone). Under the header, after a refused Save
   (0.62): **"Put at least one thing on the list first."** (`grab-save-needs`, 15 pt bold red — the
   shared `NeedsLine`). It goes as soon as the draft changes (a name typed, a thing added or removed) and
   when editing starts again.
2. A scroll (4 pt spacing, 16 pt side padding):
   - The hint — Mac: "Tap a name to change it · ≡ drag or ▲▼ move · ✕ remove. A thing goes under the heading above
     it. Hold a thing (right-click on the Mac) for a heading above it. Saved for both your devices."; iPhone (0.72):
     "Tap a name to change it · hold ≡ and drag to move · ✕ remove. A thing goes under the heading above it. Hold a
     thing (right-click on the Mac) for a heading above it. Saved for both your devices." (Footnote `muted`,
     wrapping; the two sentences about headings since 0.85 — the second word for word on both devices).
   - One row per draft line (since 0.72 followed by a key that moves with it, `rowKeys`, not by its place; `n` = the
     line's place among ALL lines, things and headings — on a list with no headings, exactly as before). A THING's
     row:
     - with two or more, a **grip ≡** first (0.72, both devices; `grab-grip-<n>`, `ReorderGrip`, spec 06 §21): hold
       and drag, each place passed (a row and its 4-pt gap) one swap, as ▲ ▼ make — in the draft, kept on Save;
     - a text field (`grab-rename-<n>`, placeholder "Name", 17 pt medium `ink`, a radius-8 `card`
       background with no border, minimum 44 tall). **Its context menu** (0.85) — held on the iPhone,
       right-clicked (or control-clicked) on the Mac — holds one entry, **"Heading above"**
       (`grab-heading-above-<n>`, words only, no mark): a heading goes in right above this thing (Behaviour).
       - **iPhone:** a SwiftUI `.contextMenu` on the NAME only, not the whole row: holding the grip must drag (the
         grip's own hold starts at 0.2 s, the menu's at about 0.5 s).
       - **Mac:** a right-click on a text field opens the FIELD's own editing menu (Search With Google, Cut, Copy,
         Paste, Spelling…), and a `.contextMenu` put on the field never shows — seen on GitHub's Mac, 15 Oct 2026
         (a diagnostic probe: the field's right-click found no entry, the grip's and the "1 in 10"'s found the
         row's). So BEHIND the name, its size, lies **`RightClickMenu`** (GrabScreen.swift, an `NSViewRepresentable`):
         an `NSView` that, while in a window, watches that window's right-clicks and control-clicks
         (`NSEvent.addLocalMonitorForEvents`, removed when it leaves the window or goes); one that lands inside
         its own `bounds` AND inside `visibleRect` (so not a row scrolled out of the list) pops up one `NSMenuItem`
         "Heading above", identifier `grab-heading-above-<n>`, and is swallowed — the field never hears of it.
         Every other click and the typing are the field's. It is no accessibility element. (A see-through layer
         OVER the name, tried first, let left clicks through but made the field "Not hittable" to the UI tests
         — and to VoiceOver's pointer: GitHub's Mac, the same day.) The rest of the row (grip, ▲▼, "1 in 10", ✕, the gaps) carries
         the same entry as a SwiftUI `.contextMenu` (on the Mac a drag starts only on a move, so a menu on the
         row does not get in its way). A right-click on a name therefore no longer offers Cut / Copy / Paste —
         the keys ⌘X ⌘C ⌘V still work in it.
     - **up** (`grab-up-<n>`, accessibility label "Move up"), disabled on the first row — the Mac only since 0.72
       (his "Drag and drop on the phone as well");
     - **down** (`grab-down-<n>`, "Move down"), disabled on the last row — the Mac only too;
     - **"1 in 10"** (`grab-sometimes-<n>`, accessibility label "Take <name> only sometimes", the
       `.isSelected` trait when marked): a 30-tall capsule, 12 pt heavy. Marked = tone fill and white
       text; unmarked = `card` fill and `muted` text; `line` stroke either way;
     - **✕ remove** (`grab-remove-<n>`, "Remove"), disabled when only one THING is left (0.85: headings do not
       count; before, one name).
     - The up, down and remove marks are 22-pt drawn glyphs in a 38 × 44 hit area: `ink` when enabled,
       `line` colour and disabled when not.
   - **A HEADING's row** (0.85, `headingRow`) — clearly not a thing's, the look a template's heading has in
     Arrange:
     - with two lines or more, a **heading's grip** ≡ (`grab-grip-<n>`, accessibility label "Move the heading
       <name>"): `GripMark` with `heading: true` — bolder (2.2), in the list's tone on a capsule of the tone at
       16 % — the grip a template's heading has (`ReorderGrip` takes `heading:` and `tint:` since 0.85). It moves
       the heading ALONE, one place per row passed, like a thing's;
     - a text field (`grab-heading-<n>`, placeholder "Heading" — a template heading's field's word), **Headline in
       the tone**, on NO box (a thing's sits on a `card` box), a 1.5-pt line in the tone at 45 % under it, minimum
       44 tall; accessibility hint "A heading. The things under it, down to the next heading, are its things.";
     - up / down on the Mac (`grab-up-<n>`, `grab-down-<n>`), as on a thing;
     - **no "1 in 10"** — a heading is never taken;
     - **✕** (`grab-remove-<n>`, accessibility label "Remove heading" — a template's word), always enabled; it asks
       nothing: nothing is lost, its things stay and join what is above;
     - 8 pt more above it than a thing has (none when it is the first line).
3. The bottom bar (outside the scroll, so it stays in place): a field (`grab-add-name`, placeholder "Add a
   thing", 17 pt, 44 tall, outlined) and **"Add"** (`grab-add`): always full colour, white 16 pt bold on
   the tone, 44 tall. Under the bar, when Add was pressed with nothing typed: **"Type a thing first."**
   (`grab-add-needs`, 15 pt bold red). It goes as soon as the field changes (`NeedsLine`). The bar has
   16 pt side padding, 10 above and (since 0.85) 6 below.
   - **Under it (0.85), a heading's bar:** a field (`grab-add-heading-name`, placeholder **"A new heading"** — a
     template's "A new section", the app's "A new …" for adding to a list of his) and **"Add"**
     (`grab-add-heading`), the same look; with nothing typed: **"Type the heading’s name first."**
     (`grab-add-heading-needs`, the template's "Type the section's name first."). 16 pt side and 10 pt bottom
     padding.
4. **Only on one of his own lists** (`isOwn` = the id is among `ownGrabLists()`, so a list received by
   sharing counts too), last on the screen, under the bar, with 16 pt side and 10 pt bottom padding:
   - **"Delete grab list"** (`grab-delete`): the shared `SmallDeleteButton`, Footnote semibold like every Delete
     (0.62; its `size` parameter, added in 0.61 for this one at 15, is gone): text in To do red, 12 pt
     side padding, minimum 30 tall, a 1-pt capsule outline in red at 60 % opacity, pushed to the right
     edge. "Quiet until wanted; it only ever
     OPENS the question, never deletes by itself."
   - Pressed, it is replaced by the **question card** (padding 14, `card` fill, radius 12, a 1-pt red
     stroke; 10 pt spacing):
     - **"Delete “<label>”?"** (curly quotes; 17 pt heavy `ink`; `grab-delete-question`);
     - "It goes from Home and from Grab Lists, with everything on it. Your templates, things and trips stay
       as they are." (15 pt medium `ink`, wraps);
     - a row: **"Keep it"** at the left (`grab-delete-no`, a plain text button, 16 pt bold `ink`) and
       **"Delete the grab list"** at the right (`grab-delete-yes`, 16 pt heavy white on a red capsule,
       14 pt side padding, minimum 40 tall).
   - The factory six show no delete control at all.

**Behaviour.**
- **Start editing:**
  - `draft = list.lines` — things and (0.85) headings (empty for a list just made with Make: no rows, only the
    hint and the add bars);
  - both add fields and their "needs" lines are cleared (0.85);
  - any "Put at least one thing" line is cleared;
  - `draftSometimes` = the list's marked names, as `normName` (trimmed, lower-cased, runs of whitespace
    collapsed to one space);
  - the add field is cleared;
  - any open delete question is closed.
- **Rename:** edits `draft[n].name` in place (a heading stays a heading).
- **Up/down:** `swapAt` — a heading and a thing alike.
- **Remove:** `draft.remove(at:)`, refused on a thing while only one THING is left (0.85). It does not unmark: a
  mark on a removed name is dropped at Save because the name is gone. A heading removed takes nothing with it:
  its things now stand under the heading above (or under none).
- **"1 in 10":** toggles `normName(name)` in `draftSometimes`; ignored when the name is blank. The mark
  follows the **spelling at the time of the tap**: rename a marked thing afterwards and the mark no longer
  matches it, so it is lost at Save.
- **Add** (button or Return):
  - trims the field; empty → "Type a thing first.";
  - when the name matches an existing draft name by `normName`, it is **silently not added**, and the
    field is still cleared;
  - otherwise it is appended at the end (0.85: matched against the draft's THINGS only — a thing may share a
    heading's name).
- **Heading above** (0.85; a thing's context menu, `insertHeading(above:)`): a heading with NO name yet goes into
  the draft right above that thing — found by the thing's row key, so where it stands now — and 0.4 s later (once
  the menu has closed: its closing takes the focus back) the keyboard is on the heading's field
  (`@FocusState namingHeading`, by row key), so what he types names it; Return lets go of it. **A heading left
  without a name is dropped on Save** (`GrabLine.cleaned` drops every blank name — decided by the build: it changed
  nothing he can see, so nothing is lost and nothing asks), and its things stand under the heading above, as
  before it was put in. On the open list nothing shows of it.
- **Add a heading** (0.85; button or Return in its field): trims the field; empty → "Type the heading’s name
  first."; otherwise appended at the END as a heading (whatever he adds after it goes under it; ≡ takes it where he
  wants it), and the field is cleared. A heading of a name already used is added all the same.
- **Save:**
  1. `lines = draft`, raw (untrimmed);
  2. `sometimes` = the draft THINGS whose `normName` is marked; the list's marks before the save are noted;
  3. one `model.change`: `saveGrabEdit(id:lines:sometimes:)` (0.85; `…items:…` before) — `saveGrabList(id:lines:)`,
     and only if that succeeds `setSometimes(listId:names:)`, which validates against the new items. "One door for
     every list, his own ones too." **Since 0.95 (residual of the outside review) onto the list as it is THEN:**
     Edit keeps the lines and the marks as it opened (`draftOpened`, `marksOpened`), and Save calls
     `saveGrabEdit(id:opened:openedSometimes:lines:sometimes:)`, which merges before that same door — the lines by
     the list rule of spec 01 §5 (a thing known by its `normName`, a heading by its words: what the editor added,
     took off or moved goes in; what the other device added meanwhile stays, in its place; a list holding a
     heading twice is the editor's), the marks as a set (live marks, minus those the editor unmarked, plus those it
     marked). Until 0.95 the editor's whole list was written and a thing added on the other device while Edit was
     open was gone. **Since 0.102 (warn instead of merge, his decision of 26 Oct 2026; spec 06 §20c):** when the
     list or its marks changed here since Edit opened and the merge would not give the editor's list
     (`Library.grabEditCrosses`), Save first asks — "Changed on your iPhone meanwhile", "Indoor swim’s grab list",
     Keep both (the merge above) or Keep mine (`saveGrabEdit(id:lines:sometimes:)`, the editor's list and marks whole);
     the edit stays open until it is answered. A save of the list that the other device's crossing save wrote over is
     told in a note (spec 01 §5). UI `testAGrabListChangedOnTheOtherDeviceWhileEditingAsksAtSave`,
     `testAGrabListSaveTheOtherDeviceWroteOverIsTold`. Test: model `PageChangesTests.testAGrabListsEditKeepsWhatTheOtherDeviceAddedMeanwhile` — seen
     RED on 0.94: `("["Flip-flops", "Fins"]") is not equal to ("["Nose clip", "Fins"]") - a thing added on one of
     the devices was lost` and `("["Towel"]") is not equal to ("["Towel", "Goggles"]") - a mark was lost`.
     **When the other device's Save has NOT arrived yet (0.97, his check 7 of 21 Oct 2026 — Mac: Edit open;
     iPhone: ✕ on one thing, Save; Mac: ✕ on another, Save).** The list's lines are one field of one record (an
     original list's `grab` row; his own lists all in one `meta` record), and iCloud keeps the version sent last.
     An original list never changed before has no row on either device: each Save made its own row under the
     list's key ("grab:swim") — twins — and the load kept the newer whole, so the other device's removal came
     back. Since 0.97 such twins are merged as two edits of the original list (`Library.mergeGrabTwins`, spec 01
     §3): what either device took off stays off, what either put on stays, in the newer list's order, with its
     name, drawing and colour (the other's where the newer left the original's). A list already stored (an
     original one changed before, or one of his own) saved on both devices before either had the other's Save
     keeps the Save iCloud got last — the other device's change of the list is lost; closing that needs a model
     change (spec 01 Open questions 32). Tests: model `CrossingSavesTests.testAGrabListEditedOnEachDeviceBeforeEitherStoredItKeepsBothRemovals`
     (both sending orders) — seen RED on 0.96: "Mac last true: on the iPhone the iPhone's removal came back:
     ["Swim trunks", "Goggles", …]", on the Mac too, and with the iPhone sending last;
     `testAGrabListsTwinsKeepWhatEachDeviceAddedAndItsNewName` — RED: the iPhone's Fins lost and
     `("Swim") is not equal to ("Pool") - the iPhone's new name was lost`.
  4. **Refused** (no THING left on the list — headings alone count as nothing, 0.85): nothing is stored, the
     editor stays open, and `grab-save-needs` says "Put at least one thing on the list first." (0.62).
  5. Otherwise editing ends and the delete question closes.
  6. **Today's session is kept** (0.62): `stateAfterEdit(listId:held:markedBefore:)` — ticks and skips on
     names still on the list stay; a name just marked "1 in 10" is set aside unless it is already ticked;
     a name just unmarked comes back into the count; a session not under way (or older than 6 h) starts
     from the defaults as an opening does. It is saved. (Until 0.62 every Save restarted the session —
     all ticks gone — even with nothing changed.)
- **`saveGrabList(id:lines:)`** (the one door for an edit of a list's things and headings, whichever kind it is;
  `saveGrabList(id:items:)` is it with every name a thing):
  1. `GrabLine.cleaned`: trims every name, drops blanks, drops THING repeats by `normName` (first kept), cuts a
     heading to 56 units (section 5);
  2. refuses a result with no thing (returns false and changes nothing), for any id;
  3. a **factory** id: keeps the existing row's label, icon and tone ("what he did not change keeps
     whatever it was") and writes **one** `grab` row with `order` = the factory index, replacing any
     earlier row — its names `GrabLine.stored(lines)`, headings among them (0.85);
  4. an **own** id: that own list with its `lines` replaced by the cleaned lines goes through
     `saveOwnGrabList` (label, title, tone and drawing unchanged; the label is trimmed again and an empty
     label refused; the items are cleaned again, which changes nothing), so it is written into
     `meta["grabOwnLists"]` — never as a `grab` row, which the web app would read;
  5. any other id: false.
- **When a save is refused** (every name blanked, or a list just made with nothing added) — since 0.62 —
  nothing is stored at all, the marks included, and the line under Save says what is missing. (Until then
  the editor closed silently and `setSometimes` still ran with no names, deleting every "only sometimes"
  mark of the list.)
- **On a list of his own** (since 0.61) both calls work exactly as on a factory list; only where the
  result is stored differs (step 4 above).
- **`setSometimes(listId:names:)`:**
  - any list `grabList(id:)` finds, factory or own (false for an unknown id; until 0.61 factory ids only,
    so his marks on his own lists were silently refused);
  - keeps the trimmed names that are on the list (by `normName`), each once;
  - an empty answer removes that list's entry, and an empty map removes the `meta` key.
- **`setSometimes(listId:name:on:)`:** adds or removes one name by `normName`, then calls the above.
  Used by the tests only.
- **`openingState(listId:held:now:)`:**
  - the items are those of `grabList(id:)`, i.e. **every list**, factory or own ([] for an unknown id);
  - `live = (held ?? empty).current(for: items)`;
  - when `live.at != distantPast` (a session within 6 h), it is returned untouched. "A session already
    under way is HIS: whatever he ticked or brought in today stays exactly as it is."
  - otherwise a fresh state with `at = now` and `skipped` = the list's items, **as the list spells them**,
    whose `normName` is marked.
- **What a rebuild must keep:** the edit changes only the **things** and (0.85) **his headings**. The list's label, title, drawing and
  tone cannot be changed in this app, for his own lists too. They change only through a `grab` row written
  by the web app or a restored backup.
- **"Delete grab list"** only opens the question. **"Keep it"** closes the question; the editor stays
  open with its draft. **"Delete the grab list"** (`deleteIt`), in this order:
  1. `leaving` = the list as shown (the screen keeps drawing it while the sheet slides away);
  2. `dismiss()` closes the sheet (opened from the Action-button menu, the whole menu sheet);
  3. one `model.change`: `deleteOwnGrabList(id:)` — the list, its id in `grabHome` and its "only
     sometimes" marks go; its place on Home stays free unless a new list exists (section 5);
  4. `GrabStore.forget(id)`: this device's ticks for it go.
  The unsaved draft is dropped. Nothing else in the library changes ("Your templates, things and trips stay
  as they are"). There is no undo. The other device loses the list when the `grabOwnLists` record arrives.

**Data.**
- The `grab` shared row (factory lists); `meta["grabOwnLists"]` (his own lists, edited and deleted here).
- `meta["grabSometimes"]` = `{listId: [names]}`, carried in the backup as `prefs.grab.sometimes`.
- `meta["grabHome"]` and `meta["grabOff"]` (a deleted list's id is removed from both).
- `UserDefaults ams.grab.<id>` for the session after a Save (kept, 0.62), removed by Delete.

**iPhone vs Mac.** The same. The add fields' Return submits on both. On the Mac a heading has ▲▼ as a thing has.
"Heading above" is the same entry on both: held on the iPhone (the system lifts the name over a dimmed screen,
the entry under it), right-clicked on the Mac (a menu at the pointer; on the name through `RightClickMenu`, see the
row's description).

**Tests.**
- UI `testHisOwnHeadingGroupsAGrabList` (0.85; section 6): A new heading → Add → the heading row last, no "1 in
  10"; its grip (the Mac: ▲) one place up over Flip-flops; Save, the open list; Remove heading keeps Flip-flops;
  `testAGrabListOpensUnderHisHeadings`: Edit shows each heading as `grab-heading-<n>` at its place.
- UI `testAHeadingGoesAboveTheThingHeHolds` (0.85, the sample): Indoor swim, Edit; the Towel's name
  (`grab-rename-3`) held (`press(forDuration: 1.2)`; the Mac: `rightClick()`) → `grab-heading-above-3` (picture
  `grabhead-above-menu`, the menu open) → `grab-heading-3`, with `grab-rename-2` Swim cap above and
  `grab-rename-4` Towel under it; the heading has the keyboard (`hasKeyboardFocus`) and `typeText("In the bag")`,
  with no tap, names it (picture `grabhead-above-named`); then Heading above the first thing, left unnamed
  (`grab-heading-0`; the named one now `grab-heading-4`); Save → `grab-group-0` "In the bag" and no `grab-group-1`,
  Swim cap (item 2) above it and the Towel (item 3) under it, "0 of 7" (picture `grabhead-above-open`). On the Mac
  it was RED for real, not planted, twice, with the same line — `XCTAssertTrue failed - holding a thing offers no
  Heading above`: with the `.contextMenu` on the field alone (the field's own menu opened), and with every row
  claiming the click (the menu that opened was row 0's, `grab-heading-above-0`). Green with `RightClickMenu` as
  described: GitHub's Mac in a probe, 6 of 6 light with five grab-list neighbours (`testAGrabListIsEditedAndStaysEdited`
  among them — the one the layer OVER the field turned red) and the dark step 1 of 1; the iPhone day and night with
  nine neighbours. Pictures for him: `grabhead-above-menu` (the menu open), iPhone light and Mac light. RED on the iPhone with planted faults: the heading put BELOW the thing — `XCTAssertTrue failed - no heading above the thing held`; no
  focus — `XCTAssertTrue failed - the new heading does not have the keyboard`; no entry in the menu — `XCTAssertTrue
  failed - holding a thing offers no Heading above`; an unnamed heading kept on Save (named "Heading") —
  `XCTAssertEqual failed: ("Heading") is not equal to ("In the bag") - the unnamed heading was kept, or the named one
  lost`.
- UI `testAGrabListIsEditedAndStaysEdited`: rename row 0 to "Swim shorts", remove row 1, add "Nose clip"
  (appears as `grab-rename-6`), Save; then the count is exactly "0 of 7 in hand", item 0 says "Swim
  shorts" and item 6 says "Nose clip"; after Done and reopening, item 0 still says "Swim shorts".
- UI `testAThingTakenOnlySometimesStartsSkipped`: mark `grab-sometimes-1`, Save; the count now contains
  "skipped" and differs; item 1 reads "only sometimes"; `grab-skip-1` brings it back.
- UI `testEveryAddButtonIsReadyAndSaysWhatIsMissing`: an empty Add shows `grab-add-needs`. It then saves
  unchanged.
- UI `testHisOwnGrabListIsFilledAndStaysFilled`: Make "Padel" (it goes onto Home as `grab-6`), open it,
  Edit, add Racket, Balls, Spare grip, mark `grab-sometimes-2`, Save → "0 of 2 in hand · 1 skipped"; Done,
  reopen → `grab-item-0` says "Racket", `grab-item-2` says "only sometimes", the count is the same.
- UI `testHisOwnGrabListIsDeletedAfterAsking`: the editor of `grab-0` (a factory list) has no
  `grab-delete`; Make "Kayak", open it, Edit, add Paddle (not saved); `grab-delete` →
  `grab-delete-question`; `grab-delete-no` closes the question and the list stays open; `grab-delete` +
  `grab-delete-yes` → `grab-detail` closes, `grab-6` is gone, and Grab Lists says "6 of 8" and Waiting "0".
- Model `GrabEditingTests.testAnEditedListIsOneSharedRecordAndTheOthersStayFactory`: trims, drops blanks
  and repeats; exactly one record `grab:swim`; saving again replaces; all-blank refused; unknown id
  refused; his label survives an items edit.
- Model `GrabEditingTests.testARefusedSaveKeepsTheMarks` (0.62): an all-blank `saveGrabEdit` changes
  nothing — the marks stay — on a factory list and on his own.
- Model `GrabSometimesTests.testSavingAnEditKeepsTodaysTicks` (0.62): `stateAfterEdit` with nothing changed
  is the state itself; a new mark is set aside but a ticked thing stays ticked; an unmarked thing comes
  back; a thing edited off goes; no session or a stale one gives the defaults.
- UI `testSaveKeepsTodaysTicksAndStartOverSetsAsideWhatIsTakenOnlySometimes`, `testAnEmptyGrabListSaysHowToFillIt`
  (section 6).
- Model `GrabCollectionTests`:
  - `testAListOfHisOwnIsFilledThroughTheSameDoorAsTheOriginals`: Make gives an empty list;
    `saveGrabList` on it trims, drops blanks and repeats ("Racket", " Balls ", "", "balls", "Grip" →
    Racket, Balls, Grip); label and title unchanged; the factory six untouched; **no `shared` record**;
    the things survive the store; an all-blank save and an unknown id are refused.
  - `testAListOfHisOwnIsEditedAndKeepsItsThings` (`saveOwnGrabList` directly: blanks and twins go, the
    label is trimmed);
  - `testDeletingHisOwnListTakesItOffHomeToo` (section 8).
- Model `GrabSometimesTests`:
  - `testNothingIsOnlySometimesToBeginWith`
  - `testAThingCanBeMarkedAndUnmarked`
  - `testOnlyThingsActuallyOnTheListCount`
  - `testTheyStartSkippedAndOutOfTheCount`
  - `testASessionUnderWayIsNotReset`
  - `testAStaleSessionStartsOverWithTheDefaultsBack`
  - `testTheDefaultsSurviveTheStoreRoundTrip`
  - `testHisOwnListsTakeThingsOnlySometimesToo`: a mark on an own list is kept, a name not on it is
    dropped, the opening state starts it skipped, it survives the store; an unknown id is refused.
  - `testTicksOnHisOwnListSurviveClosingIt` (section 6)
  - `testTheDefaultsTravelInABackup`
- **Not covered:**
  - moving rows up or down (a heading's move is covered, 0.85);
  - "Type the heading’s name first." (an empty Add a heading);
  - renaming a heading in the editor (the field is the same as a thing's);
  - a duplicate Add being dropped;
  - a refused save of a list whose names were all blanked (the UI test uses a list with none; the model
    test covers blanks);
  - marks lost by renaming;
  - Delete from the Action-button menu's sheet; the question being closed by Start editing or Save.

**Traps.**
- 🪤 The marks once used a new shared-row kind and were silently erased on the way back from storage. The
  round-trip test (`testTheDefaultsSurviveTheStoreRoundTrip`) caught it; they live in `meta` now.
- 🪤 Until 4 Oct 2026 the editor's Save "took the original six only": a list he made was saved nowhere,
  silently, and "1 in 10" on it was refused. `saveOwnGrabList` existed and was tested but no screen called
  it.
- 🪤 Delete keeps the deleted list on screen (`leaving`) while the sheet closes, "so the screen does not
  turn into another list on the way out" (the fallback is Indoor swim).
- 🪤 (0.85) On the Mac a right-click on a TextField is the FIELD's: a SwiftUI `.contextMenu` on it never shows (the
  field opens Cut / Copy / Paste and selects a word). Found by a diagnostic probe that dumped the menus a
  right-click on the field, the grip and the "1 in 10" opened — not by a guess. And a layer OVER a field, even one
  that lets left clicks through, makes the field "Not hittable" to XCUITest (`testAGrabListIsEditedAndStaysEdited`
  went red with it). `RightClickMenu` therefore lies BEHIND the name and catches the right-click with a local
  event monitor. And inside SwiftUI's host an `NSView`'s `visibleRect` is the whole visible LIST, not the view's
  part of it: checked alone, every row claimed every right-click, the first row won, and the heading went over the
  top thing whichever was right-clicked (a geometry probe printed each row's frame, `visibleRect` and the click).
  Both `bounds` and `visibleRect` are checked.

---

### 7b. A grab list's Icon (0.108)

**Purpose and origin.** His question, 2 Nov 2026: **"Regarding grab lists: how do I change icons?"** He could not:
only the original Swim, Bike and Run wore drawings of their own (`GrabDoodle`), and a list he made wore its first
letter. Now Edit has **Icon**, with the picker a template's page has.

**What is on screen.**
- In Edit, the **first row** (`iconRow`, `grab-icon`; label "Icon", value what it is): the list's icon as the edit
  has it (28 pt, in the list's tone), "Icon" (Body semibold) over what it is (Footnote `muted`: the drawing's name —
  "Paddling" for the kayak —, "Its own drawing", or "Its first letter"; `GrabIconPicker.words`), then "Change" in the tone and a drawn
  chevron; `Metrics.row` tall, `card` fill, radius 10, 6 under it. While editing the header's drawing is the edit's
  icon too.
- A tap opens **the picker** (`GrabIconPicker`, `grabicon-picker`; Mac at least 520 × 620): the list's drawing (36)
  and title (Title 3 bold) and **Cancel** (`grabicon-cancel`, outlined `muted`, Escape) at the top; then "Icon"
  (`grabicon-title`) and the template picker's own body (`IconChoices`, shared with a template's Icon since 0.108):
  the search (`iconsearch`, its ✕ `iconsearch-clear`, ⌘F on the Mac, Escape empties it and then closes; "No icon is
  called that." `iconsearch-none`), the first choice, then the 132 drawings under their headings in rows of five
  (`icon-<key>`, `icon-group-<group>`), the one in force ringed and filled in the list's tone (`.isSelected`; words
  and mark white, dark on the yellow). The first choice (half the row, stepping aside under a search):
  **"Its drawing"** (`icon-doodle`) for one of the original six — its own doodle — or **"Letter"** (`icon-letter`) for
  one of his own.
- A tap chooses and closes. The choice is the edit's: **Save** keeps it with the rest of the edit (one change;
  `setGrabListIcon` only when it differs), **Cancel** throws it away, and a swipe down with only the icon changed asks
  first (`asksBeforeDiscarding` counts it).

**Data.** The list's own `icon` — no new field, nothing new for iCloud: `"icon:<key>"` for a template icon
(`GRAB_TEMPLATE_ICON_PREFIX`; the template icons have their own "swim", "bike" and "run", which must not read as the
doodles), a doodle key, or `""`. `Library.setGrabListIcon(id:icon:)` (`PackingLibrary/GrabIcon.swift`): refused for
an icon the app cannot draw (`isGrabIcon`) or no such list; his own list's entry in `meta["grabOwnLists"]`; an
original list's `grab` row — made now with the list's things if it was never changed, keeping its things, name and
colour, in the Home-row order — storing `""` for its own doodle (so an untouched list given its own doodle writes
nothing). The web app reading that row falls back to its own drawing for a name it does not know. Drawn wherever the
list shows (`GrabDoodle`): Home's tiles, Your grab lists, the list's page, the swap sheet, the Action button's menu,
and under the app icon (`grab-icon-<key>`, section 13b). A shared list brings its template icon (section 10).

**Tests.** Model `GrabIconTests` (5): the stored form ("icon:swim" is the template's swimmer, "swim" the doodle;
what `isGrabIcon` takes); his own list taking an icon and going back to its initial, refused for "icon:nope" or no
list; an original list keeping its doodle (no row written for its own doodle), one row in Home order with its things,
`""` stored for its doodle; an edited original keeping its things, name and colour, and a later edit keeping the icon;
a shared list bringing "icon:plane" and losing "icon:nope". UI `testAGrabListTakesAnIconFromTheTemplateIcons` (Swim:
Edit → Icon says "Its own drawing", the picker with `icon-doodle` in force, "kayak" found and chosen, Save; Edit again
says Paddling and the kayak is in force; the tent (Camping) chosen then Cancel keeps the kayak; Its drawing brings the
doodle back) — red on 0.107
("Edit has no Icon"), green on 0.108.

## 8. Grab Lists (`GrabCollectionScreen`) and "Which one steps back?" (`SwapScreen`)

**Purpose and origin.**
- Release 0.7 (23 Sep 2026): "More than six grab lists; Home holds your six." The lists themselves are
  unlimited. The ones on Home are his choice, in his order, and the rest wait here "with all its things".
- Release 0.46 (2 Oct 2026): Home grew to **eight** (4 × 2, "I need four of them × 2 rows"), and free
  places filled from the waiting ones. His arranged six were joined by the next two.
- Release 0.61 (5 Oct 2026; code comments 4 Oct): "Off Home now really takes a grab list off Home: it
  waits in Grab Lists until you put it back, and Home shows one tile fewer." Only a list new since he last
  arranged Home takes a free place by itself. And: "After Make, Grab Lists says where the new list went —
  on Home, or waiting because Home is full." (It used to say "<name> is waiting", in red, even when the
  list had gone straight onto Home.)
- The waiting area was called "the shelf" until the field test of October 2026 (release 0.56).
- "Nothing is ever deleted by making room." A list is deleted only in its own editor (section 7).

**How it is reached and left.**
- **In:** Home → "Grab Lists" (`grab-lists`).
- **Out:** "Done" (`grablists-done`, a capsule filled with Home blue; Escape too, 0.62), or a swipe down on the iPhone.
- Swap sheet: opened by a waiting list's "On Home" while Home is full. It closes on "Cancel"
  (`swap-cancel`, an outlined capsule; Escape too, 0.62) or after a pick.
- A waiting list's own screen (`GrabScreen`, section 6): opened by tapping the waiting row (0.62); its
  Done (or Delete) comes back here.
- Both open through ONE sheet with a destination (`Window`: `.swap(id)` or `.open(id)`), as Search does.

**What is on screen.**
1. Header: "Your grab lists", 22 pt heavy `ink`, and Done.
2. A scroll (8 pt spacing, 16 pt side padding):
   - **The "made" line** (`grablists-made`), 15 pt semibold **`ink`** (said plainly, not as a problem;
     until 0.61 it was the red `grablists-problem`), wrapping over as many lines as it needs, when set
     (only after Make, see Behaviour).
   - **"On Home · <n> of 8"** (`grablists-home-heading`, 15 pt heavy `muted`, 2 pt under it); n can be anything
     from 0 to 8. **0.128:** the heading line also holds, at its right, the heading **"Show on Home"** (small, `muted`), above the switches; before 0.128 every row carried the words "On Home" beside its switch.
   - **The rows (0.108)** — his words on a screenshot of this page (2 Nov 2026): "Reduce padding" and "change the Off
     Home to something that the user understands". Each row is ONE compact line, as a trip's lines and Your choices:
     at least `Metrics.tap` tall (36 iPhone / 26 Mac — Apple's switch and a hair; 54 and two lines until 0.108),
     2 pt above and below, 10 pt at the sides, `card` fill, radius 10, hairline stroke; the rows stand
     `GrabCollectionScreen.gap` = **4 pt** apart (8 until 0.108).
   - One row per list on Home (container `grablists-home-<n>`):
     - with two or more, a **grip ≡** first (0.72, both devices; `grablists-grip-<n>`, "Move <label>", `ReorderGrip`):
       hold and drag, each place passed (a row and its 4-pt gap) one step of Home's order, at once;
     - on ONE line (`face`): drawing **24 pt** (30 until 0.108), the label (17 pt semibold, one line; the label, not
       the title, so the two "Swim" lists read alike), then "<k> thing" or "<k> things" (13 pt `muted`);
     - **up chevron** (`grablists-up-<n>`, label "Move <label> earlier"), disabled on the first row;
     - **down chevron** (`grablists-down-<n>`, label "Move <label> later"), disabled on the last row;
       the chevrons are drawn 14 pt (20 until 0.108), `muted` when enabled and `line` when disabled, in a
       24 × `Metrics.tap` hit area (34 × 36 until 0.108) — both the Mac's only since 0.72;
     - **"On Home" and its switch** (0.108; `onHomeSwitch`): the words "On Home" (Footnote semibold `muted`, hidden
       from VoiceOver; **gone from the rows in 0.128** — the heading "Show on Home" on the part's heading line replaces them) and an Apple switch (`Toggle(.switch)`, its label hidden on screen, small on the Mac, Trips
       green when on), **on** (`grablists-home-switch-<n>`; VoiceOver "Show <label> on Home"). Switched off, the
       list goes to wait (`takeOff`). Until 0.108 this was the outlined pill **"Off Home"** (`grablists-off-<n>`) —
       a word that said what a press would DO, which he did not read as a state.
   - **"Waiting · <n>"** (`grablists-waiting-heading`), 15 pt heavy `muted`, 14 pt above, 2 pt under. 0.128: "Show on Home" at the right of this line too, only when something is waiting.
   - If none are waiting (15 pt medium `muted`), worded by whether Home has room: fewer than 8 on Home →
     "Nothing waiting. A new list goes straight onto Home."; 8 on Home → "Nothing waiting. A new list waits
     here while Home is full."
   - One row per waiting list, same size and look as a Home row, holding **a button and a switch** (0.62; the
     switch since 0.108):
     - the drawing, the label and "<k> thing(s)" (`grablists-waiting-<n>`, accessibility label
       "<label>, <k> things. Open it" — always "things", even for 1): **opens the list** to tick, fill or
       delete it, and it stays waiting;
     - **"On Home" and its switch, off** (`grablists-waiting-switch-<n>`, VoiceOver "Show <label> on Home"):
       switched on, it puts the list on Home (`bringOn`; with Home full the swap sheet asks first, and Cancel there
       leaves the switch off). Until 0.108 a filled Home-blue pill reading "On Home" (`grablists-on-<n>`).
     (Until 0.62 the whole row was the "On Home" button, and a waiting list could not be opened here.)
   - Both row kinds say "1 thing" / "<k> things" on screen (singular for one).
   - Footer: "A list that steps back off Home keeps everything on it — nothing here throws a list away."
     (14 pt medium `muted`).
3. A bottom bar:
   - a field (`grablists-new-name`, placeholder "A new grab list");
   - **"Make"** (`grablists-new`): always full colour, Home blue;
   - under it, after an empty Make: **"Type a name first."** (`grablists-new-needs`), which goes once the
     field changes.

**Behaviour.**
- **Make** (button or Return):
  1. trims the name; empty → "Type a name first.";
  2. a name a list already has, on its tile or as its title (`grabListNameTaken`, 0.62) → **"You have a
     grab list called <name> already. Give this one another name."** under the bar
     (`grablists-new-needs`); nothing is made and the field keeps the name;
  3. otherwise `addGrabList(label: name)`: **no things**, tone blue, no drawing (so its tile shows the
     initial), title = the name; no length limit;
  4. clears the field;
  5. sets the made line by where the list actually went (it asks `homeGrabLists()` after the change):
     - on Home: **"<name> is on Home now. Open it there and press Edit to put things on it."**
     - waiting: **"<name> waits below, as Home is full. Tap it to put things on it, or press On Home."** (the
       words stayed in 0.108; "press On Home" now means its switch)
     (`<name>` is the trimmed name typed.)
- **The new list's place:** it is new (in neither `grabHome` nor `grabOff`), so it lands on Home in the
  first free place if there is one — a place freed by Off Home or by a delete included. Otherwise it waits.
  A new list can wait only while Home holds 8 (the fill takes it the moment a place is free), so the made
  line is true when it is shown.
- **Up/down** (`move`):
  1. takes the **current displayed** Home ids (fill-ins included);
  2. swaps the neighbours;
  3. saves them with `setHomeGrabLists`, which also stores every other list in `grabOff`. From then on the
     arrangement is stored, and a list that was waiting only because Home was full now counts as sent to
     wait: it is no longer pulled in when a place frees;
  4. clears the made line.
- **On Home switched off** (`takeOff`; the "Off Home" pill until 0.108):
  1. saves the displayed Home ids without this one with `setHomeGrabLists`, so the list goes into
     `grabOff`;
  2. clears the made line.
  - The list now **waits, whole, until he puts it back**; Home shows one tile fewer, and its place stays
    free: no waiting list is pulled in, only a list made (or received) later takes it. ("Until 4 Oct 2026
    the free place pulled it straight back.")
- The made line is cleared by Up/Down, Off Home, `bringOn`'s "room on Home" branch and (0.62) a pick in
  the swap sheet (`SwapScreen`'s `picked`); an empty or refused Make and Cancel on the swap sheet leave it
  as it was.
- **Tap a waiting list** (0.62): its screen opens (section 6) over Grab Lists; nothing moves.
- **"On Home" switched on, on a waiting list** (`bringOn`; a pill until 0.108):
  - with fewer than 8 on Home (since 0.61 the normal case after Off Home or a delete): it is added at the
    **end** of Home with `setHomeGrabLists` (so it leaves `grabOff`), no question asked, and the made line
    is cleared;
  - otherwise the swap sheet opens for it.
- A waiting list can be **opened** from here (0.62) — also through the Action-button menu (section 9) or
  the "Open a grab list" Shortcut.
- **Swap sheet:**
  - title "Which one steps back?" (20 pt heavy);
  - "Home holds eight. <coming label, or "The new list"> takes the place of the one you pick — and the
    one that steps back keeps everything on it." (15 pt medium `muted`);
  - one row per Home list (`swap-<n>`): drawing 28 pt, label 17 pt semibold, the thing count
    right-aligned (15 pt bold monospaced `muted`), minimum 52 tall;
  - picking row n: the arrangement is the displayed Home ids with **position n replaced** by the coming
    list (the newcomer takes exactly that place); `setHomeGrabLists`; `picked()` (Grab Lists clears its
    made line); the sheet closes.
  - The swapped-out list now waits, whole (it is in `grabOff`).
- Grab Lists has no delete control: one of his own lists is deleted in its editor (section 7).

**Data.** `meta["grabHome"]` and `meta["grabOff"]` (the arrangement: on Home, in order; sent to wait),
`meta["grabOwnLists"]` (lists made here). All are synced as `meta` records and carried in backups
(`prefs.grab.home`, `.off`, `.own`; section 5).

**iPhone vs Mac.** Mac minimum sizes: Grab Lists **460 × 560**, swap sheet **420 × 480**.

**Tests.**
- UI `testMoreGrabListsThanHomeHolds`:
  - the heading starts "6 of 8";
  - Make "Padel" → "7 of 8", Make "Golf" → "8 of 8"; after each, `grablists-made` contains "is on Home";
  - Make "Kayak" → the waiting heading contains "1", Home stays "8 of 8", and `grablists-made` contains
    "Home is full";
  - flipping `grablists-waiting-switch-0` on (`grablists-on-0` until 0.108) opens `swap-detail`; `swap-0` closes
    it, and `grablists-made` is gone (0.62);
  - Home is still 8 of 8; the list that stepped back is `grablists-waiting-0` and does not say
    "0 things";
  - the list now waiting carries the first four characters of `swap-0`'s words (it is the one he picked);
  - after Done, a Home tile says "Kayak".
- UI `testAGrabListTakenOffHomeStaysOff`: "6 of 8"; `grablists-home-switch-0` switched off (`grablists-off-0` until
  0.108) → "5 of 8" and Waiting contains "1";
  after Done, Home has no `grab-5` and the list's tile is gone; Grab Lists opened again still says "5 of 8";
  tapping `grablists-waiting-0` opens `grab-detail` and, after its Done, Home is still "5 of 8" (0.62);
  `grablists-waiting-switch-0` switched on (`grablists-on-0` until 0.108) → "6 of 8" with **no** `swap-detail`; after
  Done the list is `grab-5`.
- UI `testAnEmptyGrabListSaysHowToFillIt`: Make "swim" → `grablists-new-needs`, still "6 of 8".
- UI `testHomeWithEveryGrabListOffSaysWhereTheyAre`: `grablists-home-switch-0` switched off six times → "0 of 8".
- UI `testYourGrabListsRowsAreCompactWithAnOnHomeSwitch` (0.108): the first row's switch exists, is on, and says "Show
  Swim on Home"; no `grablists-off-0`; a row is at most 42 pt tall on the iPhone (32 on the Mac; 54 until 0.108) and
  the rows at most 6 apart; switched off → "5 of 8", Waiting "1", the waiting row's switch off; switched on → "6 of 8".
  Red on 0.107 ("a list on Home has no On Home switch"), green on 0.108. The switches are flipped by a tap on the
  switch itself, once (`flip`): the row moves away as it flips, and `setSwitch`'s retry would flip the next one.
- UI `testHisOwnGrabListIsDeletedAfterAsking` (section 7): after the delete Grab Lists says "6 of 8" and
  Waiting "0".
- UI `testEveryAddButtonIsReadyAndSaysWhatIsMissing`: an empty Make shows `grablists-new-needs`.
- Model `GrabCollectionTests`:
  - `testAFreshLibraryShowsTheOriginalSix` (also pins `GRAB_HOME_SLOTS == 8`)
  - `testNewListsFillHomeThenWaitInGrabLists`
  - `testHisArrangedSixAreJoinedByTheNextTwo`: an arrangement as a version before 0.61 stored it
    (`grabHome` only) is joined by the next two lists;
  - `testHeChoosesTheEightAndTheirOrder`: his eight in his order; the one left out waits whole; taking
    another off leaves **seven** on Home and both wait (until 4 Oct 2026 this test expected the refill);
  - `testAListHeTakesOffHomeStaysOff`: a list taken off stays off, also through the store and through a
    backup; a list made afterwards takes the free place while the one taken off keeps waiting; put back,
    it is last on Home and no longer in `offHomeIds()`;
  - `testThePlaceHeFreesStaysFree`: a list that was waiting because Home was full is not pulled into a
    place he frees;
  - `testNineOnHomeIsRefused`
  - `testAListOfHisOwnIsEditedAndKeepsItsThings`, `testAListOfHisOwnIsFilledThroughTheSameDoorAsTheOriginals`
    (section 7)
  - `testDeletingHisOwnListTakesItOffHomeToo`: the deleted list leaves Home; the rest of his arrangement
    stands; the freed place stays free (the list he had left off, Outdoor run, is not pulled in); a list
    made next takes it;
  - `testHisOwnListsTravelInABackup`
  - `testItAllSurvivesTheStoreRoundTrip`
- **Not covered in the UI:**
  - the up/down chevrons;
  - Cancel on the swap sheet;
  - the two "Nothing waiting" texts.

---

## 9. "Which grab list?": the Action button's menu (`GrabMenuScreen`)

**Purpose and origin.** Field test 2.3 (3 Oct 2026): "change the app so that I can get a menu and, from
the Action button, choose what grab list I want this time." Shipped in 0.55. The Action button's "Choose a
grab list" opens the app here: every grab list as a big tile, and one tap opens it, ready to tick.

**How it is reached and left.**
- **In:** the `ChooseGrabListIntent` Shortcut (section 13) sets `model.grabMenuOpen = true`. RootView
  switches to Home; Home clears the flag at once and opens the menu (its own `menuShown`) through
  `whenFree`, so it opens even over another Home sheet (0.62). Under UI tests the launch argument
  `-openGrabMenu` sets the same flag.
- **Out:** "Close" (`grab-menu-close`, a `muted` outlined capsule; `HeaderButtonStyle` makes it 17 pt
  bold — 16 until 0.62 — overriding the 17 pt semibold written on it; Escape too, 0.62) or a swipe down.

**What is on screen.**
- "Which grab list?" (24 pt heavy, Home blue) and Close; 14 pt between this row and the tiles.
- Then a plain `ScrollView` (not the keyboard-dismissing one) of `GrabButtons` with prefix `grab-menu`, so
  tiles are `grab-menu-0…` — the same one-line tiles as Home's (section 4; slim since 0.67). The tiles hold
  **Home's lists first (in Home order), then all the others in `allGrabLists()` order**, four per row,
  with no limit on the number. So a waiting list — one sent off Home, or made while Home was full — can be
  opened (ticked, edited, deleted) here without first being put on Home (as, since 0.62, in Grab Lists).
- 16 pt padding all round, `bg` background, container id `grab-menu`.

**Behaviour.** A tile tap sets `chosen`. The sheet's content is then replaced by
`GrabScreen(listId: chosen.id)` (section 6) inside the same sheet. Its Done closes the whole sheet.

**iPhone vs Mac.** Mac minimum **520 × 520** for the menu (480 × 600 once a list is shown). The Action
button exists only on iPhones that have one. The intent also runs from Shortcuts on the Mac, Siri and a
Home Screen shortcut.

**Tests.**
- UI `testTheActionButtonMenuOpensTheChosenGrabList`: `-openGrabMenu` shows `grab-menu`; `grab-menu-5`
  exists (all six sample lists); tapping `grab-menu-1` opens `grab-detail`.
- **Not covered:** Close; lists beyond Home appearing after Home's.

---

## 10. Sharing a grab list (sending and receiving)

**Purpose and origin.** The web app's share links and QR codes (gap list, 2026-09-27; release 0.38 "Share", 27 Sep 2026):
a grab list travels as a compact code inside a link `<web app address>#/g/<code>`. The link opens in the
web app for anyone, and in this app under Settings → Open a shared link.

**Sending.**
- Share (`grab-share`) on an open grab list — since 0.84 the round button at its bottom right (section 6, item 6) —
  builds a `ShareOffer`:
  - title "Share “<label>”";
  - link `library.shareLink(grabId:)` = `SHARE_WEB_BASE + "#/g/" + encodeGrabShare(name: label, icon:,
    tone:, items:)`.
- **Only the `label` is sent as the name** (not the title), cut to **14** UTF-16 units
  (`GRAB_SHARE_NAME_MAX`).
- Items are trimmed, blanks and case-insensitive repeats dropped, each cut to **60** units, at most
  **100** items.
- **His headings (0.85)** go along as their own lines, in their stored form (`GrabLine.stored(lines)`; section 5):
  this app reads them back as headings when the list is added; the web app shows such a line as a thing reading
  "## On me" (the invisible mark before it). Headings count towards the 100; two headings of one name arrive as
  one (the repeat rule).
- A list with nothing on it cannot be encoded ("This list has nothing on it to share."), so the link is
  nil.
- The Share screen (`ShareScreen`, its own sheet owned by `ShareDoor`; container `share-screen`; Mac
  minimum 480 × 560) shows:
  - a header: the title (20 pt heavy, one line) and "Done" (`share-done`, filled Trips green);
  - a QR code at most 260 wide on a white radius-12 card (`share-qr`, accessibility label "QR code"), or
    "Too long for a QR code. Send the link instead." (`share-qr-toolong`, 15 pt medium `muted`);
  - the link (`share-link`, 13 pt monospaced `muted`, three lines at most, middle-truncated, selectable);
  - **"Send…"** (`share-send`, the system share sheet, Trips-green fill, 48 tall) and **"Copy link"**
    (`share-copy`, outlined Trips green, 48 tall), which then reads "Copied" (accessibility value
    "copied");
  - with no link and a file to offer (a trip): "This is too big for a link. Share it as a file instead."
    (`share-toolong`);
  - with no link and no file — an **empty** grab list (a list just made with Make, before anything is
    saved on it) or an empty template: **"There is nothing on it to share yet."** (`share-empty`, 15 pt
    medium `muted`; 0.62 — it used to give the "too big" reason, and there is no file for these);
  - a footer, 14 pt `muted`: "The link opens in the web app, and in this app under Settings → Open a
    shared link."
- Codes are byte for byte the web app's (PackingCore `GrabSharing.swift`: short keys `k`, `v`, `n`, `x`,
  `i`, `c`; optional "z." squeezed form).

**Receiving.**
- Settings → "Open a shared link" → paste or type → `Library.readShared(text)`. It tries a grab list
  first, then a template, then a trip.
- A grab list shows "A GRAB LIST" (`shared-kind`, 12 pt heavy `muted`, kerning 0.6), its name
  (`shared-name`, 18 pt bold) and "1 thing" / "<n> things" (15 pt medium `muted`, `shared-count`; "1 things"
  until 0.62 — the trips spec pass) — its THINGS: a heading among them is not counted (0.85,
  `GrabLine.thingCount(stored:)`).
  `decodeGrabShare` refuses a code with no items ("The shared list is empty."), and `readShared` then tries
  a template and a trip, so such a code ends as `shared-bad`.
- **"Add it to your grab lists"** (`shared-add`, Trips-green fill, 48 tall) runs `importGrab`, which is
  `addGrabList`:
  - label = the shared name, or "Shared" when empty;
  - icon = the shared icon when this app draws it (`Library.isGrabIcon`: the six doodle keys of `GRAB_ICONS`, and
    since 0.108 a template icon it has, `icon:<key>`), else `""`, so the tile wears the list's initial (0.62; an
    unknown key used to show as the **runner**);
  - tone = the shared tone when it is one of `GRAB_TONES` (blue, yellow, green, red, purple, teal), else
    "blue" (0.62; an unknown tone used to show as slate `#64748b`);
  - items as decoded — read as lines (0.85), so the sender's headings are headings here too.
- The result line (`shared-result`, 15 pt bold Trips green; the preview and the typed text are cleared):
  - "Added — it is on Home, in a free place." when the fill put it on Home (a received list is new, so it
    takes any free place, one freed by Off Home included);
  - otherwise "Added — it waits in Grab Lists, as Home is full. Put it on Home when you want it there."
- Bad input → "This is not an AMS Packing link or code." (`shared-bad`).

**Tests.**
- UI `testATemplateAndAGrabListAreSharedAndOpenedAgain`: Share from `grab-0`, Copy, then Settings →
  paste: kind "A GRAB LIST"; Add → the result contains "on Home"; Home shows `grab-6`. (Earlier in the same
  test "hello there" is refused with `shared-bad`.)
- Model `SharingTests.testAGrabListWaitsInGrabLists`: a full Home is unchanged and the list waits;
  rubbish and blank text read as nothing.
- Model `SharingTests.testAReceivedGrabListGetsTheStandardLookForWhatIsUnknown` (0.62): a known drawing and
  colour are kept; "kite" and "magenta" become "" and "blue".
- Model `GrabHeadingsTests.testHeadingsTravelInAShareLinkAndComeBackAsHeadings` (0.85; section 5).
- UI `testAnEmptyGrabListSaysHowToFillIt`: Share on an empty list shows `share-empty`, not `share-toolong`.
- UI `testShareSitsOnItsHeadersCentreLine` (0.67; 0.84): on `grab-0`, `grab-edit` sits on the centre line of
  `grab-done` (within 1.5 pt) and `grab-share` under `grab-ready`, at its right edge, round (section 6); until 0.84
  `grab-share` sat on Done's line too. The template half is in spec 04.
- PackingCore `GrabSharingTests`:
  - `testRoundTripOfNameLookAndItems`
  - `testAcceptsAWholeLinkOrTextWithTheLinkPastedInsideIt`
  - `testTidiesTheItems`
  - `testRefuseAnEmptyListAndAnythingThatIsNotAGrabList`
  - `testSurvivesNamesWithAccentsAndEmoji`
  - `testTheCodesAreByteForByteTheWebApps`
  - `testCodesMadeByTheWebAppOpenHere`
  - `testJunkInsideACode`
  - The last one also pins the limits 14 / 60 / 100.
- **Not covered:** an empty TEMPLATE's Share screen in the UI (the same `ShareScreen` branch as the empty
  grab list).

---

## 11. The countdown card (`CountdownCard`) and the packing steps behind it

**Purpose and origin.** Pre-trip idea 6 (2 Oct 2026, release 0.49): the trip he leaves on next, counted
down on Home **under** the grab lists, which keep their place at the top. It shows the days in figures, the trip's name, and the next packing step with when it falls due. A tap
opens the trip.

**How it is reached and left.** It is part of Home. It shows only when `library.nextTrip(today:
Today.local)` returns a trip. A tap opens `TripScreen(tripId:)` as a Home sheet. The Open my next trip
Shortcut opens the same trip without the card.

**What is on screen.** One plain button (`home-countdown`), 14 pt padding, `card` fill, corner radius 12,
a 1.2-pt stroke in Trips green:
- **Left**, minimum 72 wide:
  - days = 0: **"Today"** at 26 pt heavy;
  - otherwise the number at **44 pt heavy** monospaced digits;
  - in Trips green, one line, scaling to 60 %;
  - under the number (days > 0 only), "day" for 1, else "days" (14 pt bold `muted`).
- **Middle:** the trip name (18 pt heavy `ink`, one line). Under it the **step line** (15 pt medium
  `muted`, wraps). Under that, since 0.70, "To do: <names>" (the reminders due, Subheadline semibold green, up to two
  lines); and since 0.82 **Before you start's line** (spec 07 part 19): "Before you start: 2 to buy, 3 to prepare"
  (Subheadline semibold `ink`, wraps) — `NextTrip.beforeStart`, the trip's `BeforeYouStart.homeWords`, read with
  today and now's time of day (`nextTrip(today:time:)`); only while the trip is at Plan or Pack with nothing packed
  yet, and only when something is to buy or prepare (To charge is left out on Home: that is the day before's
  work). The card's accessibility value: "1 to do", Before you start's line, or both joined by " · " ("" when
  neither).
- **Right:** a drawn chevron (20 pt, `muted`).

**The step line** (`CountdownCard.stepLine(next, today:)`):
- With a step: `"<step.says>, <when>"`.
  - `says` = `"<phase label>: <left> to do"` for a task phase (Preparations), else `"… to pack"`.
  - `when` = `"from <d Mon>"` while today is before the step's date (string comparison of YYYY-MM-DD),
    else **"now"** (due today, or overdue).
  - Example: "≥1 week ahead: 12 to pack, from 14 Oct".
- With no step: "All packed" when nothing is left, else "<left> to pack". This happens when everything
  left sits in phases with negative lead days (After / recovery) or in phases unknown to the timeline.
- `shortDay("2026-10-14")` = "14 Oct", with English month abbreviations Jan…Dec. Anything that is not three
  numbers with a month of 1–12 is shown as it is.

**Behaviour: which trip** (`Library.nextTrip(today:)`, `PackingLibrary/Countdown.swift`):
- "Still to leave" = `status != "done"` **and** `reviewedAt` empty **and** `startDate` is YYYY-MM-DD
  **and** `startDate >= today`.
- **A trip under way is no countdown**: from the day after it starts it is gone. A trip without dates
  never counts. (Kept on purpose, 0.62: every packing step falls due on or before the first day, so a trip
  under way has no step left to remind of; its On site page is on the Trips tab.)
- The soonest by `startDate`. The sort is stable, so on equal dates the library's trip order wins.
- `days` = `daysUntil(startDate, today)`, whole calendar days (UTC day arithmetic on the date strings);
  0 on the start day.
- `left` = all lines not ticked and not set aside (`isSetAside` = the line's ⊘ "not this time"), in every
  phase.
- `step` = the first of `packingSteps(tripId:)`.

**The packing steps** (`Library.packingSteps(tripId:)`):
- For each phase of the current timeline (`PHASES`: the library's own phases, or the factory seven) with
  `leadDays >= 0`, in timeline order:
  - `left` = that phase's lines not ticked and not set aside; phases with 0 left are skipped;
  - `date` = start date minus `leadDays` (`Library.ymd(_:plusDays:)`, Gregorian calendar in UTC;
    invalid input is returned unchanged).
- Then a stable sort by date, so steps due the same day keep timeline order.
- **The first step can be overdue**, e.g. Preparations (lead 30) for a trip 20 days away. The card then
  says "now".
- Factory lead days: Preparations 30 (task); ≥1 week ahead 7; Day before 1; Morning list 0; At the front
  door 0; Wear / carry on the day 0; After / recovery −1, which is never a step or a reminder.

**Data.** Reads `trips` (`status`, `reviewedAt`, `startDate`, `name`, entries' `phase`, `checked`,
`skipped`) and the phase timeline. Writes nothing. `Today.local` is today's YYYY-MM-DD in **the device's
time zone**. The model defaults to the UTC date, which in Central European time is yesterday until 01:00 (02:00 in
summer); the web app's countdown lags exactly that way. The app always passes `Today.local`.

**iPhone vs Mac.** The same.

**Tests.**
- UI `testHomeCountsDownToTheNextTrip` (`-uiTestingChecks`: "Sunny weeks", 20 days out): the card contains
  "20", "Sunny weeks" and "week ahead"; a tap opens `trip-detail` with `trip-name` "Sunny weeks".
- Model `CountdownTests`:
  - `testTheNextTripIsTheSoonestStillToLeave`: soonest; days 20; left 7; step `prep` dated 30 days ahead
    even though already due; a reviewed trip is skipped; day 0 on the start day; nil the day after.
  - `testAStepFallsDueItsLeadDaysAheadAndGoesWhenPacked`: five steps with their dates; `says` wording for
    pack and do; a step all ticked or set aside drops out.
  - `testOneReminderPerTripPerDayFromTodayOn` (section 14).
  - `testDaysAreCountedOnTheCalendar`: −7 days, month ends, leap day, year change.
- **Not covered:**
  - `stepLine` and `shortDay` (no test reads "from 14 Oct" or "now");
  - "Today" instead of a number;
  - "1 day";
  - the "All packed" and "N to pack" fallbacks;
  - ties on the start date.
- Model `CountdownTests.testATripMarkedDoneIsNoCountdownEvenUnreviewed` (0.62): `status == "done"` without
  `reviewedAt` gives no next trip and no reminders.

---

## 11a. On your trip (`OnTripCard`, 0.108)

**Purpose and origin.** His words, 2 Nov 2026, on a trip: **"I am currently on a trip, but I can't see it on the home
page."** Home counted down only a trip still to leave (`nextTrip`: "A trip under way is no countdown"), so while he
was away Home said nothing of the trip. He was shown a picture of three phones — under way, the last day, back home —
and said **"excellent"**; the card is built as drawn. ONE card, first on Home (section 3, item 0), that changes with
the moment; `nextTrip` is unchanged for the trips ahead.

**Which trip and which moment** (`Library.onTripCard(today:time:)`, `PackingLibrary/OnTripHome.swift`; `today` =
`Today.local`, `time` = `Today.time`):
- Only trips not reviewed (`isReviewed`: status "done" or a review time) with a YYYY-MM-DD start date. The last day
  is the end date, else the start (`Library.lastDay`, a day trip).
- **Under way / going home** — the trip has set off (`hasSetOff`: its first day from the time he leaves, `leaveAt`,
  that minute included; a later day; no time = the whole first day) and its last day has not passed. Of several,
  the one that set off last (the latest start). **Going home** from the day before the last day through the last
  day; **under way** before that. (So a day trip and a two-day trip are going home from their first day.)
- Else **back home** — the last day has passed, by at most `BACK_HOME_DAYS` = **14** days (on the 14th day after,
  still), and the trip has lines (an empty trip has nothing to review). Of several, the one back most recently. After
  two weeks unreviewed Home lets it go: a trip from a month ago is no "Welcome home".
- Away beats back home. On the first day before the time he leaves there is no card: the countdown says Today.

**What is on screen.** A `card`-filled block, radius 14, a 1.5-pt stroke in its colour at 40 %, clipped; an
accessibility container `home-ontrip` whose value is the moment (`underWay`, `goingHome`, `backHome`).
- **The band** — a plain button (`home-ontrip-open`; label "<title>: <trip name>", value the day line and, when
  there is one, "<sky>, <23°> in <place>"; hint "Opens the trip at On site" / "Opens its review"), white words on a
  gradient: the trip's green, a shade deeper at the top so small white words read (#24834f → #2f9e63, 4.9 : 1 at
  the top), or (back home) the review's violet (#6548c0 → #7c5cd6). 16 pt at the sides, 12 above and below:
  - the title in capitals, Caption semibold, tracking 0.8, 92 %: **ON YOUR TRIP**, **GOING HOME TOMORROW** /
    **GOING HOME TODAY**, **WELCOME HOME** (`OnTripCard.title`);
  - the trip's name, Title 3 bold, up to two lines;
  - at the right, **today's weather** when the trip holds a forecast with today in it (`TodaysWeather`: the
    forecast's icon key, its label, today's highest rounded): the drawn mark (`WeatherMark`, 22 pt, 2 stroke) and
    "23°" (Title 2 bold), the place under it (Footnote semibold) — his own word for the place, else the forecast's
    before its comma ("Testville, SE" → "Testville"). No forecast for today, nothing (Home never looks one up). Not
    back home;
  - (not back home) **a segment a day**: one 5-pt capsule per day, 4 apart, the days up to today white, the rest at
    35 % — for a trip of more than `DAY_SEGMENTS_MOST` = 21 days one bar filled to day ÷ days;
  - the **day line** (Footnote semibold): under way "Day 3 of 7 · home on Sunday" (the last day as `onDay`: the
    weekday within six days, else "on 12 Nov"); going home "Day 6 of 7 · you leave at 10:00" — the trip's "I leave
    at" for home (`leaveHomeAt`), "you left at 10:00" from that minute on the last day (`hasLeft`), just "Day 6 of 7"
    with no time; back home "7 days · 64 things went along" ("1 day", "1 thing went along"; "7 days" alone when
    nothing was ticked). Things that went = lines ticked on the way out, not set aside, not reminders.
- **The rows** under the band (12 at the sides; each a plain button: a 30-pt soft tile at 14 % of its colour with
  the drawn mark at 18 pt in that colour made readable (`readableHex`, day and night), the title Body semibold
  `ink`, a line under it Subheadline `muted` up to two lines, then a count in a pill (Subheadline bold, the colour
  made readable on 16 % of it) or a drawn chevron (16 pt, `faint`); 8 above and below; 1-pt `line` dividers inset
  42; label = the title, value = the line and the count):
  - **Under way:**
    - **To do today** (`home-ontrip-todo`, orange, a drawn tick) — only when something is due: the trip's
      reminders whose step has come and not ticked (`dueReminders`, To dos written on the trip included), then his
      things' own (`dueThingReminders`), joined by " · ", the count in the pill. Opens the trip;
    - **Where is my…?** (`home-ontrip-where`, Home blue, Search's magnifier), "Which bag and pocket a thing is in":
      opens Search, which on a trip under way answers where a thing is first (0.69, `WhereCard`);
    - **Pack to go home** (`home-ontrip-packhome`, green, the Home tab's suitcase), "Opens on Friday" — the day
      before the last (`packHomeOpens`, "Opens tomorrow" the day before that). Opens Pack to go home all the same
      (the trip's focus `home`: On site, then Pack to go home on what is not packed yet, with Show all).
  - **Going home:**
    - **Pack to go home**, "18 of 64 still to pack" (`homeProgress`), the count of what is left in the pill; "All 64
      packed" (no pill), "Nothing to bring home yet" when nothing went;
    - **Charge tonight** (`home-ontrip-charge`, orange, the battery of To charge) — only while the trip's To charge
      card (`chargeCard`, today) has something not charged: its names (`chargeTonightNames`, four then "and 2
      more"), the count in the pill. Opens the trip at its To charge (focus `charge`);
    - then **Pack to go home** (`home-ontrip-gohome`): full width, `Metrics.row` tall, radius 12, filled green, white
      words — never grey (his rule) — 8 above, 12 under.
  - **Back home:** **Review the trip** (`home-ontrip-review`, violet, the Review step's own mark — a magnifier over a
    list), "What you used, and what stayed in the bag", then a full-width violet **Review** (`home-ontrip-review-go`).
    Both, and the band, open the trip and its review (focus `review`).
- The band (under way and going home) opens the trip **at its On site step** (`TripFocus.onSite`, 0.108: the trip
  opens, then after 0.7 s its On site page, every line kept).

**The countdown beside it.** Under way and going home the card stands in the countdown's stead: no `home-countdown`
(on the first day, after he has left, `nextTrip` still names the trip on the card). Back home, the next trip is
counted down in its usual place under Grab and go — never the trip on the card itself.

**Data.** Reads the trips, their lines and extra keys (`packedHome`, `usedUp`, `boughtThere`, `charged`, `leaveAt`,
`leaveHomeAt`), the forecast held on the trip, the phase timeline. Writes nothing; no new key.

**iPhone vs Mac.** The same card; Metrics differ as everywhere.

**Tests.**
- Model `OnTripHomeTests` (13): the moment by the dates (none before the start, under way to the day before the last
  day, going home that day and the last, back home from the day after for 14 days, then none);
  the first day waiting for the time he leaves (07:59 none and the countdown says Today, 08:00 under way); a
  reviewed (`reviewedAt` or "done") or undated trip never, an empty trip not back home; a day trip and a two-day
  trip going home at once; of two trips the one set off last, away beating back home; the words under way ("Day 3
  of 7 · home on Saturday", "Opens on Friday" / "Opens tomorrow", the segments, a 30-day trip's "home on 30 Nov" and
  no segments); To do today; going home's counts ("n of n still to pack", "All n packed", "Nothing to bring home
  yet") and Charge tonight; the leave time ("you leave at 10:00", 09:59, "you left at 10:00" from 10:00 on the last
  day, the way out's time not said); back home's line; today's weather (icon, label, rounded high, the place);
  `weekdayName` and `onDay`; every forecast icon key having a drawing with only the app's path commands.
- UI (launch `-uiTestingOnTrip away|lastday|home`, `SampleLibrary.onTrip`):
  `testOnYourTripIsFirstOnHomeWhileHeIsAway` (the band's words, 23° at Seaside, To do today with Book the taxi and 1,
  Where is my…?, "Opens", no countdown, the card above Grab and go; Where is my…? opens Search; the band opens the
  trip and On site), `testOnTheLastDayHomeLeadsToPackToGoHome` ("Going home tomorrow", "Day 6 of 7", "you leave at
  10:00", "4 of 6 still to pack", Charge tonight naming the Headlamp, no Where is my…?; the button opens Pack to go
  home), `testBackHomeTheCardLeadsToTheReview` ("Welcome home", "6 days", "6 things went along", the countdown under
  the card; Review opens the review). Red on 0.107 ("Home shows nothing of the trip he is on"), green on 0.108.

## 12. "This Device": the count tiles on Home

> **0.110: gone from Home.** The three count tiles and the sync dot under "This Device" are no longer on Home; Home's **Library** (§3, 0.110) shows the same three counts as rows that open Trips, Things and Templates, and the sync dot stands at the right of the Library heading. The text below describes the tiles as they were up to 0.109.

**Purpose and origin.** How many trips, things and templates this device holds. On the Mac the owner
marked the heading to be struck out and written **down the side** instead (and Trips and Templates
swapped over).

**Where.** Right under the countdown card — or under Grab and go's frame when no trip is ahead — and above
Create new trip (0.91, his words: "I would also like the "This device" area to move up directly under the trip
list."); until 0.91 Home's last line.

**What is on screen.** A row with 10 pt spacing:
- **"This Device"**: `muted`, rotated −90° in a 16-pt-wide column (`device-heading`). Since 0.92 Caption 2 semibold,
  kerning 0.3 (`SideLabel`, laid out at its own length — about 64 pt on the iPhone), so the sync dot fits under it
  inside the tiles' 76 pt; until 0.92 Caption 1 (12 pt) heavy, kerning 0.5, 72 pt long. The label and the dot are
  centred together on the tiles, 3 pt apart; with no dot the label alone is centred, as before.
- Three `CountTile`s of equal width, each minimum 76 tall, `card` fill, radius 14, hairline stroke. Each
  shows the number (30 pt heavy monospaced) and under it a 14 pt semibold `muted` label:

| Tile | Number | Identifier (on the number) | Colour |
|---|---|---|---|
| Trips | `library.trips.count` (every trip, done ones included) | `count-trips` | Trips green |
| Things | `library.items.count` | `count-things` | Care orange |
| Templates | the templates Your templates shows: `TemplatesScreen.activityAreas(library.templates)`, all areas together | `count-templates` | Templates violet |

**Behaviour.** Display only; no taps.

Since 0.62 "Templates" is the same number as Your templates' summary: the hidden bags list (role
`container`) and any `loose` list (the web app's retired bin) are not counted. (It counted every template
record, so it was one higher with a bag list.) Settings' "This device holds" still counts every record.

**Tests.** UI `testAnEmptyDeviceShowsTheTwoDoors` asserts `count-templates` is **absent** on an empty
device (Home is not shown at all there). UI `testHomeCountsTheTemplatesYourTemplatesShows`
(`-uiTestingChecks`, whose bag makes a bags list): the tile equals the first number of `templates-summary`.
**Not covered:** the Trips and Things numbers. Settings has its own per-table counts (`device-count-*`),
tested elsewhere.

## 12b. The sync dot (`SyncLight`, 0.92)

**Purpose and origin.** His yes (19 Oct 2026) to the idea: "Sync light on Home: a small dot — green when both
devices are in step, orange while changes are waiting. A tap opens Sync details, so you see problems like last
week's without digging." Last week's: on 16 Oct a receive on the Mac never ended, and only Settings' card — read
by hand, and then wrongly as "failed" — showed anything (spec 01 §8, 0.92). The first build put a line of its own
under the three numbers (a dot, a word, a chevron); he then asked: "I would like the sync light to be more visually
appealing and inspired … it shall take up absolutely minimal space in the app and not push anything downwards …
Maybe just a small dot, and when you press it, you can get more information." — and of four drawings picked **B**:
"put the sync dot under the This Device label".

**Where.** At the FOOT of the side label "This Device", in its 16-pt column, centred under the words, 3 pt below
them. The column is no wider and the block no taller than in 0.91 (76 pt, the tiles'); for that the label is one
style smaller (section 12). Nothing on Home moves.

**What is on screen.** A dot, 8 pt across, in the state's colour — no words beside it (`SyncCheck.Light`, spec 01 §8):

| Light | Dot | When |
|---|---|---|
| `inSync` | Trips green `#2f9e63` | nothing waiting, nothing failed, nothing hung, and a good send or receive on record |
| `sending` | Care orange `#dd7324` | changes not in iCloud yet (for less than half an hour, or with a good send in it), or a send running |
| `receiving` | Care orange | a receive running for less than ten minutes |
| `stuck` | To do red `#dc3d43` | a failure after the last good one; or a send/receive running ten minutes; or changes waiting half an hour with no good send in that half hour |
| `unknown` | `muted` | iCloud on, and the store's record cannot be read, or holds no good send or receive at all |
| `off` | — | **no dot at all**: this copy keeps its library on the device (`model.usesICloud == false`) — nothing to sync (decided by the build; his TestFlight build always syncs). Settings' card still says "iCloud off". |

Before its first look the dot's place is kept empty (8 × 8), so nothing shifts when it appears.

**Behaviour.**
- A tap within **44 pt** of it opens a **bubble**: the button is an invisible 44 × 44 laid OVER the dot (`.overlay`, so
  the column and the block keep their size; the dot itself is drawn 8 pt and hidden from VoiceOver). 🪤 A tap shape
  drawn wider than the dot (`contentShape(Rectangle().inset(by: -18))`) worked on the iPhone and NOT on the Mac:
  GitHub's Mac, 19 Oct 2026, a click 16 pt above the dot opened nothing — the run's video showed the red dot, the
  pointer on it, no bubble. The bubble is a popover (`presentationCompactAdaptation(.popover)` — a bubble on the
  iPhone too, not a sheet), 270 pt wide, `card` background, padding 14 × 10, to the dot's RIGHT, over the tiles
  (🪤 iOS 26 puts the bubble on the side away from `arrowEdge`: `.trailing` put it off the screen to the left, so
  the iPhone passed `.leading` and the Mac `.trailing`. **0.127:** since 0.110 the dot is at the RIGHT end of the
  Library heading, so `.leading` put the bubble off the screen to the right — its line unreadable, Details out of
  reach (`testTheSyncLightOnHomeSaysHowICloudIsGoing` red on the iPhone since 0.110); both now pass `.trailing`,
  the bubble to the dot's LEFT; and without a width of its own a bubble at the screen's edge
  shrank to a sliver — wrapping words have no ideal width). In it: the dot again and ONE line (`SyncCheck.line`,
  Subheadline semibold, ink — red when Stuck; `home-sync-line`), then **Details** (Subheadline semibold, Settings
  slate, `home-sync-details`). The bubble is the container `home-sync-popover`. Lines:
  "In sync · today 18:20" (the newer of the last good send and receive), "Sending 3 changes…" / "Sending 1 change…"
  / "Sending…" (a send running, nothing counted), "Receiving…", "Stuck — Receiving has hung since 07:57" / "Stuck —
  Sending has hung since …", "Stuck — the last send failed: Your iCloud storage is full", "Stuck — 3 changes waiting
  since 07:57", "Can’t tell how the sync is going".
- **Details** closes the bubble and, once it has gone (its `onDisappear`, then 0.35 s — two windows at once, SwiftUI
  shows neither), opens **Sync details** (`SyncDetailsSheet`): "Sync details" (Title 3 bold, Settings slate,
  `sync-details-title`) and **Done** (filled header button (Home blue `AppSection.settingsMain` since 0.133 — slate until then, which read as grey), Escape too, `sync-details-done`) over Settings' own
  `SyncCard` — the same card, lines, Sync now and Copy details for Claude (spec 01 §8). The sheet is a container
  `sync-details`; iPhone: medium and large detents; Mac: at least 460 × 380.
- It looks at the store's record (`SyncWatch.look`: `SyncCheck.read()` OFF the main thread, about 8 ms on a library
  of his size, measured on a copy of his Mac's store) when Home shows it, then every 30 s while it is on screen
  (a `.task` loop, cancelled when Home goes), and 1 s after the store says it changed (`NSPersistentStoreRemoteChange`,
  debounced — after a save, and after iCloud sends or brings something). The last look is kept app-wide
  (`SyncWatch.last`), so Home coming back shows it at once and then looks again.
- Its time rules use `SyncWatch.awake`: when the app last came to the front on the iPhone
  (`willEnterForegroundNotification`; the iPhone pauses the app, and an unfinished receive with it, in the
  background), else the first look — so a receive left unfinished by an earlier run gets its ten minutes again.
- VoiceOver: the dot is a button "iCloud sync", its value the bubble's line, hint "Shows how the sync is going.". In
  DEBUG builds the value starts with the dot's colour, "green · In sync · today 18:20" — the tests' only way to see it.

**Test hook.** `-syncLight insync|sending|receiving|hung|failed|waited|unknown|off` with a `-uiTesting…` library
(`SyncWatch.invented`): an invented record, its times counted back from the launch (good send 3 min and receive
2 min ago; sending: 1 trip and 3 trip lines waiting 30 s; receiving: a receive with no end since 1 min; hung: since 12
min, the good ones 14 and 13 min ago; failed: a send failed 1 min ago, storage full; waited: 2 things waiting 45 min,
the last good send 90 min ago; unknown: iCloud on, no record; off: iCloud off). `awake` is then the distant past.

**Tests.** UI `testTheSyncLightOnHomeSaysHowICloudIsGoing`: no `home-sync-light` with iCloud off (the tests' own
library), and This Device as in 0.91 (`deviceBlockIsAsIn091`: the Trips tile, `count-trips-tile`, 76 ± 1 tall and
`home-create-card` 10 ± 1 under it — the block's own frame cannot say it: it takes in the dot's 44-pt tap area); with
`insync` the dot says "green · In sync · today …", with `sending` "orange · Sending 4 changes…"; each time the block
as in 0.91 and the dot (the middle of its 44-pt frame) left of the first tile, under `device-heading`, centred on it
(± 1.5) and not below the tiles; with `hung` "red · Stuck — Receiving has hung since …"; a tap 16 pt ABOVE the dot's
middle opens `home-sync-popover`, whose `home-sync-line` says the same; `home-sync-details` opens `sync-details`,
whose `sync-state` says "Stuck" and `sync-running` "…has hung since … — press Restart sync." (0.104; "— quit Packing
and open it again." until then) and no `sync-problem`; Done closes it. (0.104) After a restart of the connection the
dot's line — `SyncCheck.line`, then `SyncHeal.line` — carries today's restart after it: "In sync · today 07:52.
Receiving was stuck — restarted the connection at 07:51." (after "…" a space, not a full stop); the bubble says the
same (`home-sync-line`), and VoiceOver's value. UI `testAReceiveThatHangsIsRestartedByItself` reads both (spec 01 §8);
the healer never acts on `-syncLight`'s fixed records. Pictures `synclight2-insync`, `-sending`, `-hung`, `-hung-bubble`, `-hung-details`.
Seen red (iPhone): the dot in a row of its own under the label — `("17.666666666666686") is not equal to ("10.0")
+/- ("1.0") - This Device pushed Create new trip down`; a dot without its 44 pt — `XCTAssertTrue failed - a tap beside
the dot did not open its bubble` (iPhone: the button 8 × 8; the Mac: the old wider tap shape); Details doing nothing — `XCTAssertTrue failed - Details did not open Sync details`;
and, with the first build's line, `a sync light while iCloud is off`. Model: spec 01 §8 (`SyncCheck.line` in
`testTheLightsWordsAndColours`, red with the older time shown — `("In sync · today 11:55") is not equal to ("In sync ·
today 11:56")` — and without the singular — `("Sending 1 changes…") is not equal to ("Sending 1 change…")`).

## 13. Shortcuts and the Action button (App Intents)

**Purpose and origin.** Pre-trip idea 10 (2 Oct 2026, release 0.51): a grab list, or the next trip, one
press away from the iPhone's Action button, a Shortcut on the Home Screen, Siri, or Shortcuts on the Mac.
The menu action came from field test 2.3 (3 Oct 2026, release 0.55). "Each opens the app at that place;
nothing is changed."

**The actions** (`Store/Shortcuts.swift`). All three have `openAppWhenRun = true`. Each only sets a request
on the shared `LibraryModel.shared`, the same object the app's window uses.

| Intent | Title (as Shortcuts shows it) | Description | Parameter | What it sets |
|---|---|---|---|---|
| `ChooseGrabListIntent` | "Choose a grab list" | "Opens Packing on all your grab lists, to pick the one for today." | none | `grabMenuOpen = true` → section 9 |
| `OpenGrabListIntent` | "Open a grab list" | "Opens one of your grab lists in Packing, ready to tick." | `list: GrabListEntity`, title "Grab list" | `grabToOpen = list.id` → section 6 |
| `OpenNextTripIntent` | "Open my next trip" | "Opens the trip you leave on next, at its packing list." | none | `tripToOpen = nextTrip(today: Today.local)?.id`; with no next trip it only opens the app, says nothing and leaves the current tab |

**`GrabListEntity`:**
- type name "Grab list";
- `id` = the list id;
- title = the list's `title`, or its `label` when the title is empty, so factory lists show "Indoor swim",
  "Outdoor run" and so on;
- synonyms (0.62) = the word on its tile (`label`) when it differs from the title, so "Swim" can find the
  indoor and the outdoor swim (Siri asks which) — the guide's example says "Swim".

**`GrabListQuery`:**
- `suggestedEntities` = **Home's lists in Home order, then the waiting ones** in `allGrabLists()` order
  (`Library.grabListsInHomeOrder()` since 0.86 — the order of the entries under the app icon and the Mac's Dock
  menu too, section 13b);
- `entities(for:)` = the same list filtered to the asked ids;
- it reads the library in memory at the time of asking. A list deleted since (in its editor on this
  device, or on the other device) is simply not returned.

**App Shortcuts** (`PackingShortcuts`). `\(.applicationName)` is the app's name, "Packing" per the guide:

| Intent | Phrases | Short title | System image |
|---|---|---|---|
| Choose | "Choose a grab list in Packing", "Grab lists in Packing" | "Choose a grab list" | `square.grid.2x2` |
| Open a grab list | "Open <list> in Packing", "Grab <list> with Packing" | "Open a grab list" | `checklist` |
| Next trip | "Open my next trip in Packing" | "My next trip" | `suitcase` |

`updateAppShortcutParameters()` runs after every settled library change (section 1). The system images are
SF Symbols shown only by Shortcuts/Siri, never inside the app.

**Flow inside the app.**
1. The request is set.
2. RootView switches to Home (`onChange … initial: true`).
3. HomeScreen clears `grabToOpen` / `tripToOpen` / `grabMenuOpen` and opens the sheet — at once, or, when
   one of Home's sheets is up, after closing it (`whenFree`, section 3; 0.62).
4. An unknown list or trip id is cleared without opening anything.
5. On an **empty** device Home shows the doors, and the request waits unhandled.

**How the guide tells him to set it up** (How it works → "Shortcuts and the Action button"): iPhone
Settings → Action Button → swipe to Shortcut → Choose a Shortcut → Packing → Choose a grab list. "If
Packing is not in the list there: open Packing once, then look again."

**UI-test stand-ins** (`LibraryModel.shared`, only under `-uiTesting…`):
- `-openGrab <word>` sets `grabToOpen` to the first list whose **label or title** equals the word, so
  "Bike" finds the indoor bike;
- `-openGrabMenu` sets `grabMenuOpen`;
- `-openNextTrip` sets `tripToOpen` to the next trip.
- (0.62) the same requests arriving while the app is in the background, played on its return:
  `-openGrabOnReturn <word>`, `-openNextTripOnReturn` (section 1).

**Tests.**
- UI `testAShortcutOpensAGrabListOrTheNextTrip`: `-openGrab Bike` → `grab-detail`; `-uiTestingChecks
  -openNextTrip` → `trip-detail` "Sunny weeks".
- UI `testTheActionButtonMenuOpensTheChosenGrabList`.
- UI `testAShortcutOrReminderOpensItsPlaceWhileAnotherWindowIsUp` (section 3).
- **Not covered:** the intents themselves (no test runs Shortcuts); entity titles, synonyms and order;
  Siri phrases; a next trip that does not exist.
- 🪤 (found 15 Oct 2026 by the 0.86 Mac probes) Run on GitHub's Mac with only the warm-up before it,
  `testAShortcutOpensAGrabListOrTheNextTrip` fails: the app launched with `-openGrab Bike` shows NO window at all
  for 12 s (`app.windows.count` 0) — the same at 0.85 (`b9812b5`), so not 0.86's app delegate. In the full suite's
  Mac group it passes. The test launches with a bare `XCUIApplication().launch()`, without `launch()`'s ⌘N
  fallback for a Mac that comes up with no window.

## 13b. Grab lists by holding the app icon (iPhone) and in the Dock icon's menu (Mac) — 0.86

**Purpose and origin.** His yes of 15 Oct 2026: "Yes - grab lists by holding the app icon". The idea as it was
put to him: "hold the AMS Packing icon on your iPhone and tap Outdoor bike or Indoor swim — straight into that list
without opening the app first." The Mac's share — the Dock icon's menu — is a small extra (he starts apps by
typing in Raycast).

**iPhone: the entries under the icon** (Home Screen quick actions, `UIApplicationShortcutItem`, set by the app
at run time — none are written in the Info.plist). Holding the Packing icon shows, above Edit Home Screen and
Remove App:
- **New Thing first (0.105, his words of 28 Oct 2026: "On the iPhone: "New thing" also goes into the menu when you hold
  the app icon").** Kind `com.schabbauer.AMSPacking.newThing`, title "New Thing", the system's plus
  (`UIApplicationShortcutIcon(type: .add)`): the app opens on a new, empty thing's page (`LibraryModel.newThingToOpen` →
  Home, `whenFree`; spec 06 §20a "New Thing and Quick open"). iOS still shows four entries, so since 0.105 **three** grab
  lists go with it (`GRAB_QUICK_ACTIONS_BESIDE_NEW_THING`); the rules below choose those three. The Mac's Dock menu has
  New Thing first too, above the grab lists.
- **Which:** iOS shows at most four (`GRAB_QUICK_ACTIONS`). The build's decision: the **four grab lists opened
  most recently on this iPhone** (three since 0.105, beside New Thing), shown in **his Home order** (Home's eight as he arranged them, then the ones
  waiting in Grab Lists — `Library.grabListsInHomeOrder()`), so an entry keeps its place while he uses them. Until
  four have been opened, the **first ones on Home fill the rest**; a new iPhone shows Indoor swim, Indoor bike,
  Indoor run and Outdoor swim (since 0.105: New Thing, Indoor swim, Indoor bike, Indoor run). A list deleted since it was opened is passed over and the next most recent steps
  up. Model: `Library.quickActionGrabLists(opened:count:)` (`PackingLibrary/GrabQuickActions.swift`).
- **"Opened"** = the grab list's screen appeared (`GrabScreen` on appear): from a Home tile, Grab Lists, the
  Action button's menu, a Shortcut, Siri or an entry under the icon itself. The record is this iPhone's alone —
  `UserDefaults` key `ams.grab.opened`, the list ids most recent first, each once, at most 16
  (`GRAB_OPENED_KEEP`; `GrabOpenings.opened(_:after:)`); never synced, never in a backup. The Mac keeps none.
  Under the UI tests the key is removed at launch, with the other remembered choices.
- **Each entry:** title = the list's title ("Outdoor bike"), or the word on its tile when it has none
  (`GrabOpenings.title`, the same rule as Shortcuts' `GrabListEntity`); no subtitle; kind
  `com.schabbauer.AMSPacking.grab.<list id>` (the Home Screen gives it as the entry's accessibility identifier);
  `userInfo["id"]` = the list id. Its picture is the one on the list's tile, as a **template image** that iOS tints
  (black by day, white by night): a template icon he chose for it (0.108, `grab-icon-<key>`, one per template
  icon — 132), the doodle (`grab-swim`, `grab-bike`, `grab-run`, `grab-swim-sun`,
  `grab-bike-sun`, `grab-run-sun`) — a name the app has no drawing for wears the runner, as `GrabDoodle` does; for
  a list of his own with no doodle, its **initial** (`grab-initial-<hex of the capital>`: A–Z, Å Ä Ö Ü, 0–9, in
  the system font's heaviest weight); any other initial, or a picture missing from the catalog, the Home tab's
  suitcase (`grab-list`). No SF Symbol, no emoji. The pictures are in `Assets.xcassets/GrabIcons` (folder without
  a namespace), 35 × 35-point vector PDFs drawn by `tools/grab-icons.sh` from GrabDoodle's own path data and
  (0.108) the template icons' own (`TemplateIconCatalog.swift`, read line by line; 1.9 stroke on the 24 grid, as on a
  template's cover) — 179 pictures (spec 06 §30).
- **When they are put right** (`GrabQuickActions.refresh`): about 2 s after every settled change of the library
  (section 1: a list added, renamed, removed, its picture changed, moved on or off Home — here or on the other
  device), when a list is opened, and when the app goes to the background. An unchanged set (ids, titles,
  pictures) is not handed to the system again. The system keeps the entries while the app is not running.
- **Tapping one** opens the app on that list, ready to tick — the request Siri's "Open a grab list" sets
  (`GrabQuickActions.open(id:)` → `model.grabToOpen`; RootView switches to Home, Home opens the sheet, closing any
  of its own first — section 3). **Cold start:** the entry arrives with the app's scene
  (`PackingAppDelegate.application(_:configurationForConnecting:options:)` reads `options.shortcutItem`).
  **Running or in the background:** the scene's delegate (`PackingSceneDelegate`, named in that configuration)
  gets `windowScene(_:performActionFor:completionHandler:)`. Both through `GrabQuickActions.perform`: a kind that
  is not `com.schabbauer.AMSPacking.grab.…`, or a list that no longer exists, opens nothing (and answers false).
  The delegates exist only for this (`@UIApplicationDelegateAdaptor`); SwiftUI keeps its own window, and a place's
  link still reaches `onOpenURL` (checked by hand on the simulator, 15 Oct 2026).

**Mac: the Dock icon's menu** (`PackingMacDelegate.applicationDockMenu`, `@NSApplicationDelegateAdaptor`).
Right-click (or hold) the Dock icon while the app runs: a section heading **"Grab lists"**, then every grab list in
Home's order (`grabListsInHomeOrder()`), each by its title, no pictures; then the Dock's own entries. Nothing when
there is no grab list. Choosing one (`GrabQuickActions.openFromDock`): the app comes to the front; with no main
window open (RootView counts them, `mainWindows`) one is opened first (`openMainWindow`, kept from a window's
`openWindow`); then `grabToOpen`, as above.

**UI-test stand-ins** (only under `-uiTesting…`; spec 06 §24):
- `-quickAction <title>` (iPhone): at the start, the entry with that title — taken from the entries the app hands
  the system (refreshed first), so a list not among the four cannot be opened this way — goes through the same
  cold-start path as `options.shortcutItem`.
- `-quickActionOnReturn <title>` (iPhone): as the app comes back to the front, that entry is handed to the
  scene's delegate (`scene.delegate … windowScene(_:performActionFor:)`), as iOS hands it.
- `-dockMenu <title>` / `-dockMenuWhenClosed <title>` (Mac): the app's delegate is asked for the Dock menu and
  that entry performed (`NSMenu.performActionForItem(at:)`), a second after the window is up / after the last main
  window closed.

**Tests.**
- Model `GrabQuickActionsTests` (7): a new device offers the first four on Home; the four opened most recently in
  Home's order, and opening one again moves nothing; one opened is filled from Home's first; his Home arrangement
  decides and a waiting list comes after Home's; a deleted list is passed over, an id met twice counts once, a
  renamed list follows; a list with no title carries its word; the record of openings (first, once, sixteen at
  most). Seen RED with five planted faults, e.g. shown in the order opened: "XCTAssertEqual failed:
  ("["run-out", "bike-out", "swim", "run"]") is not equal to ("["swim", "run", "bike-out", "run-out"]") - not the
  four opened most recently, or not in Home's order"; no filling from Home: "… ("["Outdoor bike"]") is not equal
  to ("["Indoor swim", "Indoor bike", "Indoor run", "Outdoor bike"]") - the one he opened is missing, or Home's
  first ones did not fill in"; no cap at four; an unbounded record ("("21") is not equal to ("16") - the record
  grows without end"); unknown ids not skipped.
- UI `testAnEntryUnderTheAppIconOpensItsGrabList` (iPhone): `-quickAction "Outdoor swim"` → `grab-detail`,
  `grab-title` "Outdoor swim"; then `-quickActionOnReturn "Outdoor bike"`: open Outdoor bike (`grab-4`), Done, Home
  button, back → `grab-detail` "Outdoor bike" (it is among the four only because it was opened). Seen RED with four
  planted faults: no scene delegate in the configuration and no `didOpen` on opening ("XCTAssertTrue failed -
  Outdoor bike, opened just before, is not under the icon — or its entry opened nothing while the app ran"), the
  cold-start entry not performed ("XCTAssertTrue failed - the entry under the icon opened nothing at a cold
  start"), the handler opening another list ("XCTAssertTrue failed - a cold start opened another list: 'Indoor
  swim'").
- UI `testHoldingTheAppIconShowsHisGrabLists` (iPhone, **opt-in**: `TEST_RUNNER_SPRINGBOARD=1`, skipped
  otherwise): the real Home Screen — open Outdoor bike, Home button, HOLD the Packing icon (SpringBoard's icon,
  identifier "Packing"; up to four pages looked through, skipped when it is on none) → the four entries are Indoor
  swim, Indoor bike, Indoor run and Outdoor bike (by their kinds); tapping Outdoor bike's opens it. Opt-in because
  the Home Screen never reports itself idle while the menu is open: the hold and the tap each wait XCUITest's
  full minute (about 2½ minutes a run). Its pictures `icon-menu` (day and night) are how the menu is looked at.
  🪤 On the simulator a software keyboard comes up under the menu (the simulator's, no hardware keyboard
  connected); not seen on an iPhone.
- UI `testTheDockMenuOpensAGrabList` (Mac): `-dockMenu "Outdoor bike"` → `grab-detail` "Outdoor bike"; then
  `-dockMenuWhenClosed "Outdoor run"`, ⌘W → a window comes back with `grab-detail` "Outdoor run". Seen RED on
  GitHub's Mac with two planted faults (probe run 38743228484): no window opened when none is ("XCTAssertTrue
  failed - with no window open, choosing in the Dock menu brought no window with the list"), the menu's entry naming
  another list ("XCTAssertTrue failed - the Dock menu opened another list: 'Indoor swim'"). With `SHOTS_DIR` set it
  also right-clicks the real Dock icon (the Dock item whose name holds "Packing" and not "Runner" — the Dock gives
  no other handle) for the picture `dock-menu`, asserting nothing.
- **Not covered:** the pictures themselves (looked at: `icon-menu`, `dock-menu`); a refresh after a change on
  the other device (the same debounced path as Shortcuts); a list deleted while its entry is shown (opens nothing,
  model-tested as "passed over").

---

## 14. Packing reminders ("Remind me to pack")

**Purpose and origin.** Pre-trip idea 7 (2 Oct 2026, release 0.49): at **9 in the morning** of the day a
packing step falls due, a notification with the trip's name and what is left in each step due that day.
It is **per device and off until he turns it on**: "his iPhone and his Mac both reminding him would be the
same news twice." Tapping one opens the trip.

**Where it is switched on.** Settings → the **RemindersCard** (`settings-reminders-card`, defined in
`Screens/Countdown.swift`, placed on `SettingsScreen`):
- **A Toggle** (`settings-reminders`): a switch on the iPhone, a check box on the Mac; tinted Trips
  green ("green when on, like every switch he knows: the Settings slate read as 'off'").
  - Title "Remind me to pack" (18 pt bold `ink`).
  - Detail "On this device, at 9 in the morning of each day a packing step is due — Preparations a month
    ahead, then a week ahead, the day before and the day you leave." (regular, `muted`; these words since
    0.62 — spec 06 §3).
  - The switch's state is `@AppStorage("ams.reminders")`; its setter does not store the wanted value
    directly but runs the permission check first (below).
- **Refused or blocked:** "This device does not allow the app to remind you. Allow it in the device's
  Settings, under Notifications." (15 pt semibold red, `settings-reminders-refused`). Shown when the
  permission was just refused, **and** (0.62) whenever the switch is on but the device's Settings have the
  app's notifications switched off — the switch stays on (his choice), and no "Next" line is shown — **and**
  (0.62) whenever the device refuses them with the switch off, so the line no longer vanishes when Settings is
  left. Never asked yet is no refusal: no line.
- **On, and allowed:** (15 pt semibold Settings slate, `settings-reminders-next`)
  - `"Next: <d Mon> · <trip name> — <says>"` for the first upcoming reminder, e.g.
    "Next: 14 Oct · Weekend in the hills — ≥1 week ahead: 4 to pack";
  - or "Nothing to remind you of yet: no trip with dates ahead."
- The card: 14 pt padding, `card` fill, radius 12, hairline stroke.

**Behaviour of the switch.** Turning it on asks the system for permission (`askToShow`):
- authorised or provisional → yes;
- denied → no;
- anything else (not decided yet) → the system question (alert + sound); its answer, or no when it
  throws.

Then `on = want && ok`, `refused = want && !ok`, the permission is looked up again, and the reminders are
rescheduled. Turning it off never asks, looks the permission up again, then reschedules (which removes them
all). `refused` is view state: it is forgotten when the screen is rebuilt — but `blocked` (0.62) is looked up
again every time the card is shown (`.task`), every time the app comes back to the front and (0.62) after every
turn of the switch: `PackingReminders.permission()` asks the system for the current status without asking him
anything — `allowed` (authorised or provisional), `refused` (denied) or `notAskedYet`. `blocked = refused || (on
&& not allowed)` (0.62; it was `on && !allowed`, so a device that refused showed nothing while the switch was off
— spec 06 item 27).

**The plan** (`Library.reminderPlan(today:limit: 48)`):
- for every trip still to leave (the countdown's rule), every packing step dated today or later;
- grouped into **one reminder per trip per day**, with steps in timeline order;
- `says` = the steps' `says` joined with " · ", e.g. "Morning list: 1 to pack · At the front door: 1 to
  pack";
- all trips together, stably sorted by date, at most **48** (an iPhone keeps 64 waiting notifications
  per app).

**`PackingReminders.upcoming(library, now:)`** takes `reminderPlan(today: Today.local)` and keeps only
reminders whose 9:00 on the device's clock (`Calendar.current`) is still in the future. A reminder for
today is kept only before 9:00. The Settings card computes it when it is drawn; it does not redraw by
itself at 9:00.

**Scheduling** (`reschedule`):
1. Remove every pending notification whose identifier starts `packing-`.
2. Stop if switched off (`UserDefaults` bool **`ams.reminders`**) or not authorised.
3. Add each upcoming reminder:
   - a calendar trigger at year/month/day **09:00**, not repeating, in the device's calendar;
   - title = the trip name; body = `says`; default sound; `userInfo["tripId"]`;
   - identifier `packing-<tripId>-<YYYY-MM-DD>`.

It runs at launch and 2 s after every library change (section 1), every time the app comes back to the
front (0.62; reminders allowed again in the device's Settings come back at once), and on every flip of the
switch.

**Presentation and taps.**
- While the app is open a reminder still shows (banner, list, sound).
- A tap calls `PackingReminders.open(tripId)`. RootView switches to Home and sets `tripToOpen`, and Home
  opens the trip if it still exists.

**Data.** `UserDefaults ams.reminders` (per device, never synced, not in backups). The plan is computed
from the library each time; nothing about reminders is stored in the library.

**iPhone vs Mac.** Both can remind. Each device has its own switch and permission. 🪤 The status
`.ephemeral` is deliberately not named: it exists only for iPhone App Clips, and naming it broke the Mac
build (0.49 on GitHub).

**Under UI tests:** no delegate is set, permission is always "yes" without asking (the system's question
is a window no test can answer), `reschedule` does nothing, and `ams.reminders` is cleared at launch.
`-pretendRemindersBlocked` (0.62) plays "switched on here earlier, then blocked in the device's
Settings": `start()` sets `ams.reminders` on, `askToShow` says no and `permission()` says `refused`.

**Tests.**
- UI `testSettingsTurnsOnPackingReminders` (`-uiTestingChecks`): off at first with no "next" line; on →
  the next line names "Sunny weeks" and "week ahead"; off → the line goes.
- Model `CountdownTests.testOneReminderPerTripPerDayFromTodayOn`: dates per trip; the two steps due the
  same day joined in one reminder; soonest first; `limit` respected; a reviewed trip gives no reminders.
- UI `testRemindersSayWhenTheDeviceBlocksThem` (0.62, `-pretendRemindersBlocked`): the switch is on,
  `settings-reminders-refused` shows and `settings-reminders-next` does not; after Home and back to
  Settings the line is still there; (0.62) switched off, the line stays, and after Home and back the
  switch is still off and the line still there.
- UI `testAShortcutOrReminderOpensItsPlaceWhileAnotherWindowIsUp`: a reminder's trip opens over Search.
- **Not covered:**
  - real scheduling and identifiers;
  - the 9:00 cut-off for today;
  - the message at the moment the system's question is refused.

---

## 15. Search everything (`SearchScreen`)

**Purpose and origin.** Release 0.16 (25 Sep 2026): "the magnifier on Home, Trips, Your lists, Care and
Actions finds things, lists, trips and to-dos." It deliberately improves on the web app in two places:
- the web app stops at thirty things and says nothing; this one says how many more there are;
- the web app jumps from a thing to whichever list holds it first (or to Care); this one opens the
  **thing** itself.

The ✕ that empties the field came from the field test of 3 Oct 2026 (release 0.56).

**How it is reached and left.**
- **In:** the magnifier (`search-open`, a drawn magnifier 24 pt in a (`Metrics.tap` + 4) × `Metrics.tap`
  area — 40 × 36 on the iPhone, 30 × 26 on the Mac since 0.67 (it was 40 × 36 there too, the tallest thing in
  the Mac's headers), `muted`,
  accessibility label "Search everything") on Home (beside "Grab Lists"), Trips, Templates, Care and
  To do. Each opens its own sheet.
- **Out:** "Done" (`search-done`, Home-blue filled capsule; Escape too, 0.62 — even with the field being typed in) or a swipe down.

**What is on screen.**
1. "Search" (20 pt heavy `ink`) and Done; 16 pt side and top padding, 8 below.
2. The field: placeholder "Things, templates, trips, to-dos…", 17 pt medium, 44 tall, a radius-10 `card`
   fill with a hairline, 16 pt side margins. It is **focused on appear**, so the iPhone keyboard comes up.
   - The field is named `search-field`.
   - While it holds text, an ✕ at its end (`search-field-clear`, label "Clear the search": a 24-pt `muted`
     disc with the cross cut out in `card`, in a 36 × 36 hit area — the shared `clearButton` modifier).
     The ✕ only empties the text; the field keeps focus, so the keyboard stays (pinned by
     `testTheCrossKeepsTheKeyboard` for Your things' field, not for this one).
3. The results scroll:
   - **Nothing typed** (after trimming): "Type to search across everything — your things, your
     templates, your trips and your to-dos." (15 pt medium `muted`, 24 pt above).
   - **No match:** "Nothing matches “<typed, trimmed>”." (`search-none`, same style).
   - **Otherwise** up to four parts, always in this order, each with a heading in capitals (12 pt heavy
     `muted`, kerning 0.6; 18 pt above, 4 below) followed by its total (12 pt heavy monospaced digits):
     - each row, on ONE line (0.62): the name at the left (Body, one line, keeps its room first), its details at the
       right (Footnote `muted`, one line, cut in the middle; only when non-empty), a chevron, minimum
       `Metrics.compact` tall, a hairline under it (until 0.62: the details on a second line, 48 tall);
     - row identifiers `search-<part>-<n>`, with part = `things`, `lists`, `trips`, `todos`;
     - (0.69) under a thing found by its NOTES and not by its name or Swedish name: the note line
       (`search-things-<n>-note`, `NoteHitLine`): Footnote, one line; muted, the words searched for in Home blue
       and semibold; since 0.88 a template's note starts with "Note on <template>: " and his own Notes with "Note: " (until 0.88 "<template>: " and no word). A text of its own outside the row's button
       (2 pt pulled up, 5 under it; a tap on it opens the thing too); the hairline is under the pair.
     - (0.90) a thing WITH a photo: its first photo, small (`ThingPhotoThumb`, BagPhoto.swift — 24 pt square on the
       iPhone, 20 on the Mac, corners 5, a 1 pt `line` edge), between the details and the chevron
       (`search-things-<n>-photo`, an image element named "Photo of <name>"). Nothing for a thing without one, and
       never on a template, trip or to-do row. Like the note line it is an element of its own BESIDE the row's button,
       and so since 0.90 is the chevron (hidden from VoiceOver): the row is `HStack(spacing 10) {button, photo?,
       chevron}`, and a tap on the photo or the chevron opens the row as the button does. The row is no taller for it.

**Matching.** `needle = normName(query)` (trimmed, lower-cased, whitespace runs collapsed). A hit is a
**substring** of the same `normName` of a field:

| Part | Heading | Searched fields | Order | Shown | Under-line |
|---|---|---|---|---|---|
| things | "THINGS" | name, Swedish name; (0.69) its notes — `noteHits(query)`, spec 05 "Your things" | library item order | first **30**; then "…and <N> more. Say more of the name." (`search-things-more`) | storage place (if any) · the Swedish name (only when the Swedish name matched) · "on no template" or "on <k> template(s)"; k = the thing's membership records, the bags list included |
| lists | "TEMPLATES" | name | `shownTemplates()` — the templates the Templates tab shows: bags list and the web app's loose bin excluded (the loose bin since spec 04's pass, 5 Oct 2026) | all | "<k> thing(s)" |
| trips | "TRIPS" | name, destination | library trip order | all | destination · `countdownLabel(daysUntil(start, today))`: "Today", "Tomorrow", "Yesterday", "in N days", "N days ago"; empty parts dropped |
| todos | "TO-DOS" | text, the linked thing's name | `sortedActions()` | all | "done" or "still to do" |

**Choosing a row.**
- One sheet with a destination, not three sheets:
  - a thing → `ThingEditor(itemId:)`;
  - a template → `TemplateDetail(listId:)`;
  - a trip → `TripScreen(tripId:)`.
- A **to-do** closes Search and sets `model.tabToOpen = .actions`; the frame switches to the To do tab
  (section 1), whichever tab Search was opened from (0.62; it asked a `go` no screen passed, so it only
  closed Search). The to-do itself is not singled out on the To do tab.
- The "more" line is 13 pt medium `muted` with 8 pt above and below; only the things part is ever capped.

**iPhone vs Mac.** Mac minimum **460 × 560**.

**Tests.**
- UI `testOneSearchReachesEverything`, opened from **Care**: "zzzz" → `search-none`; "Headlamp" →
  `search-things-0` opens `thing-detail`; "Hiking" → `search-lists-0` opens `template-detail`.
- UI `testTheCrossEmptiesASearch`: `search-field-clear` empties the field and `search-none` goes.
- UI `testSearchFindsAThingByWordsInItsNotes` (0.69, `-uiTestingNotes`; its second half): "pouch" →
  `search-things-0` is the Passport and `search-things-0-note` reads "Keep it in the blue pouch with the tickets".
- UI `testAThingTakesAPhotoOrTwoAndShowsItInYourThingsAndSearch` (0.90; its last part): "goggles" → `search-things-0`
  and `search-things-0-photo`; "map" → `search-things-0` without one (spec 05, A thing's page, item 3a).
- UI `testASearchedToDoOpensTheToDoTab` (0.62): a to-do added on To do, Search opened from **Home**,
  "ferry" → `search-todos-0` → Search closes and `screen-actions` shows.
- **Not covered:**
  - trip hits;
  - the 30 cap and its "more" line;
  - Swedish matches;
  - under-line wording.

**Traps.** 🪤 "ONE sheet with a destination, not three sheets": SwiftUI does not reliably present a
second sheet on a view while the first is still closing. "Open a thing, close it, tap a list" opened
nothing on GitHub's slower runner, and would have on the phone too.

---

## 16. Not reached from Home

- **The world map** (`Screens/WorldMap.swift`, `PackingLibrary/WorldMap.swift`) opens from the Trips tab
  only (`WorldMapDoor`, `MiniWorldMap` in `EventsScreen`). Nothing on Home or in its sheets reaches it,
  so it belongs to the Trips file.
- **Template icons** (section 4): not used by grab lists.
- The trip, thing and template screens that Home's sheets open (`TripScreen`, `ThingEditor`,
  `TemplateDetail`) and Settings → Open a shared link are described in their own files. Only their entry
  points are given here.

---

## 17. Accessibility identifiers in this area (index)

- Frame: `tab-home`, `tab-events`, `tab-templates`, `tab-care`, `tab-actions`, `tab-settings`;
  `screen-<section>`; `screen-title`; `app-version`; `library-problem`.
- First run: `first-run-wait`, `first-run-import`, `first-run-problem`.
- Home: `home-grab-frame` (0.91), `home-grab-heading`, `grab-lists`, `search-open`, `grab-<0…7>`, `home-grab-none`
  (0.62), `home-countdown`, `home-ontrip` (0.108, the card; its value the moment), `home-ontrip-open` (the band),
  `home-ontrip-todo`, `home-ontrip-where`, `home-ontrip-packhome`, `home-ontrip-charge`, `home-ontrip-gohome`,
  `home-ontrip-review`, `home-ontrip-review-go`, `home-device` (0.92, the This Device block), `device-heading`, `count-trips`, `count-things`,
  `count-templates`, `count-<…>-tile` (0.92, each tile), `home-sync-light` (0.92, the dot), `home-create-card` (0.91),
  `home-create-heading`, `trip-kind-track` (0.91).
- The sync dot's bubble (0.92): `home-sync-popover`, `home-sync-line`, `home-sync-details`. Sync details (0.92):
  `sync-details`, `sync-details-title`, `sync-details-done`, and the card's own (spec 01 §8).
- Grab list:
  - `grab-detail`, `grab-title` (0.86), `grab-edit`, `grab-done`, `grab-count`, `grab-allthere`;
  - `grab-group-<g>` (0.84 a kind's heading; since 0.85 one of HIS headings, as shown, top to bottom; since 0.87
    a tap on it opens or folds it again when done), `grab-group-<g>-aside` (0.130, its ⊘/↻ button), `grab-group-<g>-notthistime` (0.130, the words "not this time"), `grab-group-<g>-progress` (0.87, its ring: "x of y in hand" /
    "all in hand"), `grab-item-<n>`, `grab-skip-<n>`, `grab-ready`,
    `grab-reset`, `grab-empty` (0.62), `grab-share` (at the foot since 0.84);
  - `grab-notyet`, `grab-message`, `grab-message-ok`;
  - editing: `grab-rename-<n>`, `grab-heading-above-<n>` (0.85, the entry in a thing's context menu),
    `grab-heading-<n>` (0.85, a heading's field), `grab-grip-<n>` (0.72), `grab-up-<n>`,
    `grab-down-<n>` (Mac), `grab-sometimes-<n>`, `grab-remove-<n>`, `grab-add-name`, `grab-add`, `grab-add-needs`,
    `grab-add-heading-name`, `grab-add-heading`, `grab-add-heading-needs` (0.85), `grab-save-needs` (0.62),
    `grab-cancel` (0.92), `grab-icon` (0.108, Icon, the editor's first row);
  - its Icon picker (0.108): `grabicon-picker`, `grabicon-cancel`, `grabicon-title`, `iconsearch`,
    `iconsearch-clear`, `iconsearch-none`, `icon-doodle` (an original list's own drawing) or `icon-letter` (his own
    list's initial), `icon-<key>` (each template icon), `icon-group-<group>`;
  - deleting one of his own (0.61): `grab-delete`, `grab-delete-question`, `grab-delete-no`,
    `grab-delete-yes`.
- Grab Lists: `grablists-detail`, `grablists-done`, `grablists-made` (replaced `grablists-problem` in
  0.61), `grablists-home-heading`,
  `grablists-home-<n>`, `grablists-grip-<n>` (0.72), `grablists-up-<n>`, `grablists-down-<n>` (Mac),
  `grablists-home-switch-<n>` (0.108, On Home, on; `grablists-off-<n>` until then),
  `grablists-waiting-heading`, `grablists-waiting-<n>` (opens the list since 0.62), `grablists-waiting-switch-<n>`
  (0.108, On Home, off; `grablists-on-<n>` from 0.62), `grablists-new-name`, `grablists-new`,
  `grablists-new-needs`.
- Swap: `swap-detail`, `swap-cancel`, `swap-<n>`.
- Menu: `grab-menu`, `grab-menu-close`, `grab-menu-<n>`.
- Reminders card: `settings-reminders-card`, `settings-reminders`, `settings-reminders-refused`,
  `settings-reminders-next`.
- Search: `search-detail`, `search-done`, `search-field`, `search-field-clear`, `search-none`,
  `search-<things|lists|trips|todos>-<n>`, `search-things-more`, `search-things-<n>-photo` (0.90).
- Sharing a grab list: `share-screen`, `share-done`, `share-qr`, `share-qr-toolong`, `share-link`,
  `share-send`, `share-copy`, `share-toolong`, `share-empty` (0.62); receiving: `settings-openshared`, `shared-screen`,
  `shared-input`, `shared-paste`, `shared-open`, `shared-bad`, `shared-preview`, `shared-kind`,
  `shared-name`, `shared-add`, `shared-result`, `shared-done`.

Every per-row identifier is built from the **position**, never from the words.

---

## 18. EDC pouches and the notebook (0.136, his ask 27 Dec 2026)

**His words.** Pouches Office, Hygiene, City, Travel & Hiking; photos of the pouch and its things; care, how to use, link to
the inventory; a quick check with charging that ends in "All Systems Go"; a printed notebook folded from one A4.

**Data** (`Core/Sources/PackingLibrary/EDC.swift`). No new record kind: everything syncs as keys on things (`Item.extra`), which
AMS Inventory keeps and does not show.
| Key | On | Meaning |
|---|---|---|
| `edc` | the pouch, itself a thing | icon, colour, order, contents (thing ids), packed, charged, aside (0.138), tickedAt (0.138), checkedAt, photos (role → photo id) |
| `edcNow` | a thing | the id of the pouch it is in now |
| `howToUse` | a thing | how to use it, one step per line |
`kitContents` is never written: an EDC is not a kit. A thing may be on several pouches' lists and is in one at a time.

**Six hours (0.138, his ask 28 Dec 2026).** packed, charged and aside count only until 6 hours (`GrabState.resetHours`) after the last
tap on a tick, a charge or ⊘ in that pouch (`tickedAt`; written by 0.136 or 0.137, which kept none: `checkedAt`); with neither they are gone. Clearing happens on
reading (`Library.edcFresh`): nothing is written, so no device syncs a clearing over the other's ticks. Undo of the tap that began a new round does not bring the run-out ticks back (`beforeStep`). `edcNow` stays. An open page looks
every minute.

**Left behind (0.138).** ⊘ (`edc-aside-n`) puts a thing in `aside`: unticked, not in the pouch now, struck through, "not this time",
without Charge, Move here and care; it leaves every count. ↻, or its round tick, takes it back unticked. All left behind is never ready.

**Icons (0.138).** `EDCBadge`: Packed a white bag on blue, Charge a battery on violet, Care a wrench on orange, in the three figures;
the battery also on Charge, the wrench on a line whose care is due and on the thing's page; on the green panel coloured on white. Right = a green tick beside the figure; the icon keeps its colour.

**Rules.** Ready = the pouch holds at least one thing not left behind, all of those are packed, every battery is charged, no care is due. A tick puts the
thing in this pouch, takes it out of the other, and brings its charge along. Care reads the thing's `maintenance` and Inventory's
`invCare`; Done today writes both. Start a new check clears ticks, charges and ⊘. Adding is permanent. Removing an EDC takes only the
`edc` key away: the pouch, photos and things stay. Edit merges with what the other device changed meanwhile.
Ticks are one value per pouch: when both devices change the same pouch before they have synced, iCloud keeps the later one, and
the app's note says the pouch was also changed there (`Block.pouch`). Merging two pouches as look-alikes joins lists, ticks and
photos. A copy of a pouch is a plain thing. A thing gone or not in use is not asked for.

**Screens.** `EDCHome.swift`: the frame (`home-edc-frame`, `edc-0…`, `edc-setup`, `edc-edit-list`) and Your EDCs
(`edcs-page`). The frame's heading row (0.150, his ask 2 Jan 2027): EDC, the notebook's three icons (`NotebookIcons`, §18b-2), Charge tonight, Care, the pen.
Where that is wider than the frame (most iPhones with something to charge)
`ViewThatFits` takes two rows: EDC, the icons, the pen; under it Charge tonight and Care, from the left; at the largest text sizes one under the other.
The pouches (0.150) are one line each, as tall as Grab and Go's buttons (`GrabButtons.height`, `GrabButtons.doodle`): icon, name, `EDCStatus.short`.
`PouchGrid`: columns of one width, four where the longest name fits whole, else two (iPhone; names may shrink to 0.8), else one; up to four pouches stay in one row while they fit there together, the long name wider than the short ones. `short`: "5/6", "Charge 2", "Care due", tick and "Go" ("Go, 1 out" when something is left behind, broken
or lent), "All out", "Empty"; VoiceOver and the Mac's tooltip say `fullWords`. Last line, wrapping (`FlowRow`): What if…, Emergency, Surprise test: N (only while one waits).
The frame has 10 points above and below (the other frames 14), 6 between its lines. `EDCScreen.swift`: the pouch (`edc-page`, `edc-tick-n`, `edc-charge-n`, `edc-move-n`, `edc-go`, `edc-restart`,
`edc-add`), Edit (`edc-edit-…`), Add (`edc-add-page`), a photo, the thing (`edc-thing-page`) and its steps (`edc-howto-…`). Photo
places in the rows show only when at least one thing in the pouch has a photo.

**All Systems Go** (`GoPanel`, `GoSound`). Moves and sounds when he makes it ready: by a tap on the pouch's page, or on
coming back from a page over it (the last care done there); not on opening the pouch: ring 0.55 s, tick, words, the three marks every 0.17 s on the three notes G4 C5 E5, then a C major chord. The sound is
made in memory (no file), `.ambient`: the silent switch silences it, music goes on. Reduce Motion: no movement.

**Notebook** (`Notebook.swift`, `NotebookScreen.swift`). A4 landscape, 8 parts, two layouts: `booklet` (one cut, upper row upside
down) and `plain`. Each part: number, Heading and Date line, dots, a small code (`page` and layout) and the four icons. Print:
AirPrint on the iPhone, the print window on the Mac at 100 %. Scan: Apple's document scanner on the iPhone, a picture file on the
Mac. `Notebook.read` finds the codes, turns each page upright, and looks for pen marks in the ring round each icon.

**Where a circled page goes** (`ScanDoors.swift`, `PageSender`). It writes what those apps' own share pages write:
- **Hand Over**: `Documents/Inbox/` in `iCloud.com.schabbauer.AMSHandOver`, first `<name>.handover-meta`, then the picture.
- **PARAGON**: app group `group.com.schabbauer.amspara`, `capture-files/<id>/0/<name>` and one line in `capture-outbox.jsonl` (Inbox).
- **Seedboard** has no inbox: `Seedboard/arrivals/` in the same group; one scan makes one new board when Seedboard is next in front.
- **Mail**: a ready mail with the pictures; he presses Send. The address is kept on the device (`ams.notebook.mail`).
Only builds with the iCloud entitlements (`PackingUsesICloud` = YES) reach the folders; he allowed the access on 27 Dec 2026; any other says "Not connected" and
offers Share. A page with nothing circled waits for a tap on Send. If one of those apps changes its waiting list, `ScanDoors` follows.

**Examples (0.137, his ask 27 Dec 2026).** `EDCExamples.swift`: `edc-setup` makes the four pouches and fills them (Office 8, City 8,
Hygiene 8, Travel & Hiking 10; the Power bank is in Office and City, so 33 things). `edc-fill` does the same for one empty pouch with
one of the four names. Each thing gets a drawing (`App/Resources/EDCExamples`, made by `tools/edc_pictures.py` + `.swift`), a label
code (so `amsinventory://t/<code>` opens it), how to use, and battery and care where it makes sense, care counted from that day. A thing
he has with the name is used: picture, code and how-to only where it has none, nothing else, no mark; one put aside or gone is left
out. A new one carries `edcExample` {name, photo} and says "Example" on `edc-thing-n` while name and photos
are those. His for good: `edc-example-mine`, a new name, his own photo (added in Packing it takes the drawing's place, key `edcDrawing`; in a merge real photos win), its To buy line
(`edc-example-buy`) ticked, or merged with a thing of his. Nothing is deleted by itself; `edc-example-remove` asks, then takes it out of
every pouch, off To buy and out of the library. While iCloud is still coming in, `edc-setup` asks first. Test: `EDCExamplesTests`.

### 18a. Charging, coming home, two at once (0.139, his picks 1, 2, 3, 6, 7, 9, 10, 11, 12, 15, 17, 18, 19 of 28 Dec 2026)

**New keys.** All optional; 0.138 and AMS Inventory keep them unread.
| Key | On | Meaning |
|---|---|---|
| `edcChargeDays` | a thing | the days it was ticked charged, `2026-12-24`; charged again that day after the tick had gone: `2026-12-24#2`. At most 1000 kept |
| `edcChargeTick` | a thing | `{at, day, live, trip}`: the moment and the entry of the tick that wrote the newest day; `trip`: a trip's tick stood already, so that one does not keep the day; taken back only within 6 hours, for later it was a real charge; `live` false once that tick has cleared and the same charge was ticked again |
| `edcCable` | a thing | USB-C, Lightning, Micro-USB, Own charger, Spare batteries, or his own words |
| `edcLasts` | a thing | his note, "3 days" |
| `edc.lastGo` | the pouch | the moment it last became ready; read as the later of this and `checkedAt` (a device with 0.138 writes only that) |
| `edc.back`, `edc.backAt` | the pouch | coming home: ticked back, and the last tap there (six hours, as `tickedAt`) |
| `edc.missing` | the pouch | not back; never runs out |
| `edc.missingWas` | the pouch | what was missing before the check under way began |
| `edc.left` | the pouch | left behind on the last round: `aside` as it was after his last pack or ⊘ tap. No such key (0.138): `aside` as it lies |

**The day of a charge** (`EDCCharge.swift`). A charge tick writes today once, when no pouch had the thing ticked charged; so one charge ticked in two
pouches is one entry. Ticked again within 16 hours of the tick
that wrote the day (22:00, cleared overnight, 07:00) it is the same charge and writes nothing. When the last of the ticks is taken back by hand, the entry goes that this very tick wrote, if
it is today's or yesterday's (a tick before midnight). A tick in a trip's To charge (`setCharged`, also inside a kit) does the same for any thing with a battery; pouches and trips under way count together. Clearing after six hours, Start a new check and moving to another pouch write nothing. A list, not a date and a count: Undo, a merge of
look-alikes (the days of both) and both devices on the same day come out right. A copy of a thing starts without days. Resting: last day 90 or more
days ago; no known day = not resting. Getting old: 300 different days, on the thing's page only; the count starts with 0.139.

**Charge tonight** (`EDCChargeScreen`, `edc-charge-tonight` on Home, `edc-charge-page`). Each battery of the pouches once, with the pouches that ask for it;
left behind in all of them = not listed. Not charged = no charge tick in any pouch now, so a battery ticked yesterday is there again, with "Charged
yesterday". `edc-tonight-n` ticks it in every pouch that asks for it (that is a tap there: their six hours start anew) and off wherever it is ticked. One ticked on the page
keeps its place; those charged before stand last. No battery in any pouch: no button on Home.

**Evening reminder** (`EDCReminder.swift`, iPhone only, off at first; time 19:30, so not the minute of a trip's messages, 7 days). The charge ticks are gone by the evening, so the rule goes by the day: an evening gets a
reminder when a battery's last charge is N or more days before it, or when it was never ticked charged. ⊘ counts if it still stands at that hour. The next 14 evenings are planned at
once (`edc-charge-<day>`) and again at each change and each time the app comes to the front; without a tick it comes every evening. What a trip's Charge tonight (spec 07 part 16) names that evening is left out, when this iPhone's trip messages are on. After 14 evenings
without opening the app it stops; the line under the switch says so. A charge ticked on the Mac counts once the iPhone's app has received it. Permission is asked only at switching on;
refused is said beside the switch. On but never asked (an iPhone set up from a backup): asked when the switch is next shown, and planned again. Keys on the device: `ams.edc.reminder`, `ams.edc.reminderTime`, `ams.edc.reminderDays`. A tap opens Charge tonight.
The app's notification delegate now uses the completion-handler forms, answered on the main thread (the async ones crashed other apps at a tap).

**The pouch's page.** The three figures stand above the list and do not scroll. `edc-only-missing` (this device, `ams.edc.onlyMissing`, all pouches) hides what is packed, charged and without care due, and
what is left behind; line numbers stay. `edc-last-go` when it is not ready now. `edc-more`: Coming home, Check with another pouch (with two or more pouches), New task in PARAGON.

**Coming home** (`EDCComingHome.swift`, `EDCComingHomeScreen`, `edc-back-n`). Asked for: the pouch's things, without those now in another pouch and those left
behind (⊘) on its last round, which are named. From the first tick everything unticked is `missing`, so nothing has to be finished. The pouch says "Not back: …" (`edc-not-back`, red).
Six hours later the ticks are gone and `missing` stays: the page then lists only those, and ticking one starts no new check; Check everything again (`edc-home-anew`) does; it is there while a check runs too, for a second homecoming. His only tick taken back
ends the check and `missing` is as before. Packing a thing, in any pouch, also takes it off; a pack tap in this pouch ends its check.

**Two pouches together** (`EDCTogether.swift`, `EDCTogetherScreen`, `both-…`). Stores nothing of its own. A thing in both is one line: packed or charged when it is in either, left behind only in both. A
tick goes to the pouch it is in, else to the first one. So each pouch alone may still say that a shared thing is in the other one; under the panel
(`both-shared-…`) stands which. Becoming right together writes `lastGo` on both. The panel and sound come once, here.

**Sound** (`GoSound`, `ams.edc.goSound`, this device): Three rising notes, Two bells, Soft chime, Little fanfare, No sound; `EDCSettingsCard` in Settings, a tap plays it.

**A task for PARAGON** (`ParagonTask.swift`, `ParagonTaskScreen`, `paragon-task-…`). One line in `capture-outbox.jsonl` in PARAGON's group: id, text, target inbox, `asTask` true, createdAt, no `files`. PARAGON (`CaptureItem`,
`Vault.capture`) files it as `- [ ] words` in the Inbox when it is next in front. Not reachable or not written: said in the window, which stays open. A second press of Save writes no second line. Its colour is pink
(`EDCLook.paragon`); violet is charging. The notebook's own PARAGON icon is still violet.

**Two devices at once.** `Block.battery` (SavesThatCross): charge days, cable and lasts about lost to the other device's save are told, as a pouch's are. `edcChargeTick` is not.

**Tests.** `EDCChargeTests` (15); screen test `testEDCChargeTonightAndTogether`.

**Tests of 0.136.** `EDCTests` (5): the ready rule, the edit merge, photos and how-to, the waiting lists' format, a circled icon read from a
blurred, turned scan. Screen test `testEDCPouchGoesToAllSystemsGo` (`-uiTestingEDC`).

## Open questions / discrepancies

Found by reading the code; none of these is covered by a test unless said. Tags: **[bug]** the code does
something wrong or surprising; **[rule-break]** it breaks one of his standing rules; **[doc]** a comment or
document disagrees with the code; **[untested]** behaviour that matters and no test pins; **[idea]** worth
deciding before a rewrite. Items marked **Resolved** (in 0.61 or 0.62) or **Decided** keep their number so
that references stay valid; they carry no tag and are not counted as open. Items marked **Left in 0.62**
keep their tag and say why they were left.

**What the screens promise and the code does not do.**

1. **Resolved in 0.61** — ~~Lists he makes himself cannot be filled or edited.~~ `saveGrabList` now saves an
   own list through `saveOwnGrabList`, and `setSometimes` accepts any list (section 7). Pinned by
   `testAListOfHisOwnIsFilledThroughTheSameDoorAsTheOriginals`, `testHisOwnListsTakeThingsOnlySometimesToo`
   and the UI test `testHisOwnGrabListIsFilledAndStaysFilled`.
2. **Resolved in 0.61** — ~~Ticks on his own lists do not survive closing the list.~~ `openingState` reads
   `grabList(id:)` (section 6). Pinned by `testTicksOnHisOwnListSurviveClosingIt` and the UI test
   `testTicksOnHisOwnGrabListSurviveClosingIt`.
3. **Resolved in 0.61** — ~~"Off Home" only moves the list to the last place on Home.~~ The arrangement
   stores what it left out (`grabOff`) and the fill never pulls one of those in (sections 5 and 8). The
   model test that expected the refill now expects seven on Home; pinned also by
   `testAListHeTakesOffHomeStaysOff`, `testThePlaceHeFreesStaysFree` and the UI test
   `testAGrabListTakenOffHomeStaysOff`.
4. **Resolved in 0.61** — ~~Own lists cannot be deleted in the app.~~ "Delete grab list" at the foot of the
   editor, after a question (section 7). Pinned by the UI test `testHisOwnGrabListIsDeletedAfterAsking`.
5. **Resolved in 0.62** — ~~A to-do found by Search goes nowhere.~~ Search sets `model.tabToOpen = .actions`
   and the frame opens the To do tab from any tab (section 15). Pinned by `testASearchedToDoOpensTheToDoTab`.
6. **Resolved in 0.61** — ~~After Make, Grab Lists says "<name> is waiting" in red, even when the list went
   onto Home; "Nothing waiting. A new list starts here." is untrue while Home has room.~~ The made line now
   says where the list went, in `ink`, and the empty-waiting text depends on Home's room (section 8).
   Pinned by `testMoreGrabListsThanHomeHolds` ("is on Home", "Home is full"); the empty-waiting texts are
   not.
7. **Resolved in 0.62** — ~~A refused grab-list save deletes the list's "only sometimes" marks.~~ Save goes
   through `saveGrabEdit`: things and marks together or not at all; refused, the editor stays open and says
   "Put at least one thing on the list first." (section 7). Pinned by `testARefusedSaveKeepsTheMarks` and
   `testAnEmptyGrabListSaysHowToFillIt`.
8. **Resolved in 0.62** — ~~The Share screen for an empty grab list says "too big for a link".~~ With no link
   and no file it says "There is nothing on it to share yet." (`share-empty`) — for an empty template too
   (section 10). Pinned by `testAnEmptyGrabListSaysHowToFillIt`.
9. **Resolved in 0.62** — ~~Save on an unchanged grab list restarts the session.~~ `stateAfterEdit` keeps
   today's ticks and applies only what the edit changed (section 7). Pinned by
   `testSavingAnEditKeepsTodaysTicks` and `testSaveKeepsTodaysTicksAndStartOverSetsAsideWhatIsTakenOnlySometimes`.
10. **Resolved in 0.62** — ~~"Start over" does not re-apply "only sometimes".~~ It goes back to the opening
    state, those things set aside (section 6). Pinned by the same UI test.
11. **Resolved in 0.62** — ~~"Ready to go" on an empty list says "everything is skipped".~~ It says "Nothing on
    this list yet. Press Edit to put things on it.", and the empty list says so too (`grab-empty`). Pinned
    by `testAnEmptyGrabListSaysHowToFillIt`.
12. **Resolved in 0.62** — ~~Home's "Templates" tile includes the hidden bags list.~~ It counts what Your
    templates shows (section 12). Pinned by `testHomeCountsTheTemplatesYourTemplatesShows`.
13. **Resolved in 0.62** — ~~Switched off in the system's notification settings, the card still names the next
    reminder.~~ The card looks the permission up whenever it shows and whenever the app returns, and then
    says reminders are blocked instead of naming one; reminders are put back on return once allowed
    (section 14). Pinned by `testRemindersSayWhenTheDeviceBlocksThem`.

**Comments and documents that disagree with the code.**

14. **Resolved in 0.62** — ~~"Six" left over in `Backup.swift` and `Importer.swift`.~~ Both say eight.
15. **Resolved in 0.62** — ~~`importGrab`'s comment says a shared list waits.~~ It says a received list is new,
    takes a free place on Home and waits only while Home is full.
16. **Resolved in 0.62** — ~~HomeScreen's comment calls the Templates screen "Your lists".~~ It says "Your
    templates".
17. **Resolved in 0.62** — ~~`docs/colours.md` promises a red message for a grab list that cannot be saved.~~
    The editor now shows one (`grab-save-needs`, item 7); `docs/colours.md` names it.
18. **Resolved in 0.62** — ~~`docs/colours.md` and `WorkoutTone` say a sport keeps the same colour in the grab
    lists.~~ Decided: the grab tiles keep their mid-tones (the workout fills, a bright yellow above all,
    would not read as a stroke on the light card); both notes now say the grab lists wear the same colour
    FAMILY in mid-tones.
19. **Resolved in 0.62** — ~~The `GrabSharing.swift` header promises a fallback this app did not make.~~ Decided
    for the fallback: `importGrab` keeps only a drawing and a colour this app has; anything else becomes a
    new list's look — its initial, in blue (section 10). Pinned by
    `testAReceivedGrabListGetsTheStandardLookForWhatIsUnknown`; the header says so.
20. **Resolved in 0.62** — ~~The guide's Siri example says "Swim", and no list is titled so.~~ The Shortcuts
    entity carries the word on its tile as a synonym, so "Swim" can find both swim lists (Siri asks which).
    A How it works line naming a list by its full title ("Open Indoor swim in Packing") is proposed for
    the release; until it is written there, the guide still says "Swim". (Siri itself cannot be tested.)

**Behaviour to decide.**

21. **Decided in 0.62** — the 6 hours count from the last tap, on purpose (a list he is still ticking is the
    same outing); the footer now says "6 hours after your last tap" (section 6). Pinned by
    `testTheSixHoursCountFromTheLastTap`.
22. **Decided in 0.62: kept** — a trip under way leaves the countdown and the reminders. Every packing step
    falls due on or before the first day, so there is nothing left to remind of; the trip's On site page
    is on the Trips tab (section 11).
23. **Resolved in 0.62** — Make refuses a name any grab list already has, on its tile or as its title, and says
    so (section 8). Pinned by `testANameAlreadyInUseIsTaken` and `testAnEmptyGrabListSaysHowToFillIt`. No
    length limit: the tile shrinks a long word to fit, and only a share cuts it (to the web app's 14).
24. [idea] **Left in 0.62** — **All own lists share one `meta` record**, as do all "only sometimes" marks; the
    Home arrangement is two records (item 34). Offline edits on two devices: the later device wins for all of
    them (the web app's v120 lesson in `docs/store.md`). Storing them one by one would change how both
    devices store and back up his lists (a migration on each, while the other may still run the old build),
    for a case that needs both devices editing grab lists while both are offline.
25. **Resolved in 0.62** — ~~Dead code: `GrabStore.state(_:items:)`.~~ Removed. (`bringOn`'s "fewer than 8"
    branch is the normal way back onto Home since 0.61.)
26. **Resolved in 0.62** — ~~No keyboard shortcuts anywhere: Escape closing a sheet on the Mac is neither wired
    nor tested.~~ Escape (⌘. on an iPhone keyboard) presses Done or Close on Search, Grab Lists, the grab
    menu and a grab list, and Cancel on the swap sheet (spec 06 §20). Pinned by
    `testEscapeLeavesHomeAndTemplatesWindowsWithoutSaving` (Search and Grab Lists); the menu, a grab list and
    the swap sheet by the code only (the same one line).

**Untested and unguarded.**

27. **Resolved in 0.62** — ~~A trip with `status == "done"` but no `reviewedAt` is excluded untested.~~ Pinned by
    `testATripMarkedDoneIsNoCountdownEvenUnreviewed`.
28. **Resolved in 0.62** — ~~Sheet collisions: a Shortcut or a tapped reminder fired while another Home sheet is
    open may not present.~~ Home closes its sheets first (`whenFree`, section 3). Pinned by
    `testAShortcutOrReminderOpensItsPlaceWhileAnotherWindowIsUp`.
29. **Resolved in 0.62** — ~~`GrabScreen` falls back to Indoor swim when its list disappears while open.~~ It
    closes, still showing the list, and never saves under another list's key (section 6). Pinned by
    `testAGrabListGoneWhileOpenClosesInsteadOfBecomingAnother`.
30. **Resolved in 0.62** — ~~The grab counter can exceed the list ("8 of 7").~~ It counts against the list as it
    stands (`inHand`, `skippedCount`). Pinned by `testTheCountIsOfTheListAsItStands`.

**His standing rules.**

31. Withdrawn (his word, 5 Oct 2026): there is no 15-pt floor in this app — it uses Apple's standard text styles (spec 06, "Type"). Was: [rule-break] **Text sizes under the 15-pt reading floor** stated in `Headings.swift` ("Nothing under 15"):
    - "1 in 10" 12;
    - "only sometimes" / "not this time" 13;
    - the Grab Lists pills 13, and "<k> things" 13;
    - Search's headings 12, under-lines 13 and "more" line 13;
    - the tile labels 14, "Grab Lists" 14, "This Device" 12 (Caption 2, 11, since 0.92 — room for the sync dot), the count-tile labels 14;
    - the tab labels 12.5, and the version 11.
    (The new "Delete grab list" button is 15, through `SmallDeleteButton`'s `size`.)

**Added in 0.61 (the grab-list fixes).**

32. **Resolved in 0.62** — ~~A waiting list cannot be opened from Grab Lists.~~ A tap on the waiting row opens
    it; "On Home" is its own button (`grablists-on-<n>`), and the made line says both (section 8). Pinned by
    `testAGrabListTakenOffHomeStaysOff`.
33. [idea] **Left in 0.62** — **Arrangements stored before 0.61 are not migrated.** They have `grabHome` but no
    `grabOff`, so until he next arranges Home (a move, Off Home, a swap, putting a list on) every list not in
    `grabHome` counts as new and fills a free place the old way — for example the place a deleted list
    leaves. Pinned as intended by `testHisArrangedSixAreJoinedByTheNextTwo`. Left because such an
    arrangement cannot tell a list that waited only because Home was full from one made since; guessing
    could hide a list he expects to see, and one rearrangement settles it for good.
34. [idea] **Left in 0.62** — **Two devices: the Home arrangement and the off list are separate `meta` records**,
    settled one by one (later write wins per record). Offline arranging on both devices can pair one device's
    `grabHome` with the other's `grabOff`: a list in neither then counts as new and is pulled into a free
    place, a list in both stays on Home. No test covers two devices. Left because joining them into one
    record changes the stored shape that the other device's older build reads; the worst case is one list
    on or off Home, which one press settles.
35. **Resolved in 0.62** — ~~The made line outlives a swap.~~ A pick in the swap sheet clears it. Pinned by
    `testMoreGrabListsThanHomeHolds`.
36. **Partly resolved in 0.62** — `deleteOwnGrabList` now also removes the id from `grabOff`, so neither the
    library nor a later backup keeps it (`testADeletedListLeavesNoTraceInTheArrangement`). [idea] Left: the
    OTHER device keeps its stored ticks (`ams.grab.<id>`) — a few bytes, never read, meaningless after 6
    hours; removing them safely needs a moment when that device's library has certainly arrived in full.
37. **Resolved in 0.62** — ~~Home can end up with no grab tiles, the heading over nothing.~~ Kept his choice
    (every list may go off Home), but Home then says where they are, and that line opens Grab Lists
    (`home-grab-none`, section 3). Pinned by `testHomeWithEveryGrabListOffSaysWhereTheyAre` and
    `testEveryListCanWaitOffHome`.
38. [idea] (0.85) **A shared list's headings in the web app** read "## On me" as a THING line (the stored form,
    its invisible mark first): the web app knows no headings. He almost never shares (his words for 0.84's Share);
    left until the web app is retired or he asks.
39. [untested] (0.85) **Two headings of one name** are kept in the app and in a backup, but a share link drops the
    second (its case-insensitive repeat rule, PackingCore, the web app's own) — its things then stand under the
    first. Left: PackingCore is the web app's model.
40. **Resolved in 0.85, before it shipped** — ~~Moving a heading far on the iPhone is a long drag; a new heading
    always goes last.~~ "Heading above" in a thing's context menu puts a heading right above it (section 7). Moving
    a heading or a thing far is still one place per row passed (the list does not scroll under a carried row).
41. **Open (0.97)** — A grab list already stored, edited on both devices before either had the other's Save,
    keeps only the Save iCloud got last (section 7, step 3; spec 01 §5 "saves that cross"). An ORIGINAL list
    edited on both devices before either had stored it is merged since 0.97. Closing the rest needs a model
    change — spec 01 Open questions 32 says what would close it; his to decide.

### 18b. The notebook: shelf, sizes, own icons, numbers (0.139, his picks 57 to 65 of 28 Dec 2026)

**Files.** `Notebook.swift` (drawing, reading, handwriting), `NotebookRegister.swift` (numbers, own icons, the code, the week),
`NotebookShelf.swift` (the pages kept), `NotebookScan.swift` (what a scan did not give, a page's name), `NotebookScreen.swift`, `NotebookShelfScreen.swift`, `NotebookIconsScreen.swift`, `NotebookFolds.swift`.

**The paper.** One design, a part of 210 × 298 points (A4 / 8), made smaller for A5 (× 0.707) and A6 (× 0.5); words shrink less
(× 1.15 and 1.3 of that). The same 8 parts, so a page is 74 × 105 mm on A4, 52 × 74 on A5, 37 × 52 on A6. A5 and A6 are printed on
A4 (two on it upright, four on it lying, thick lines to cut along, each notebook its own number) or on paper of their own size.
The iPhone asks the printer for the paper nearest to that. To write on: dots or squares every 5 mm on every size, or lines every 6 mm (5 on A6).
Part 1 may be a week (Monday first, ISO week number, the weeks from this one to eight ahead; kept as "so many weeks ahead", so
"This week" is always this week). Part 8 may be a pouch's list: its things as on its page, one or two columns; more than fit end in "and N more", and the page says so before printing.

**The code.** 20 signs, the most a 21 × 21 square code holds: `AMSN`, page 1–8, one sign for size, pattern, week and list, the notebook's id
(4 signs), its number (3, base 36), its start day (3, days since 1 Jan 2026, base 36), the ids of his own icons (2 + 2, `--` = none).
The foot is where it was; his own icons stand in a row 42 points above it. A sheet printed until 0.138 carries `AMSPACKING-P<page>` and
reads as before: no number, no own icons. Versions before 0.139 cannot read the new sheets.

**Numbers.** One above the highest known here, from the printed ones (synced) and the pages on this device's shelf. Taken only when
the printer says it printed; a print cancelled leaves no gap. The hidden id, not the number, tells notebooks apart: two
devices printing before they have synced may both print a 7, their pages never mix, and the shelf then adds where each was printed.
Kept in the library's notes (`meta`): `notebook:<id>` {number, start, size, pattern, device, icons}, one note a notebook, and
`notebookIcons` [{id, name, icon}]. Both are in the backup (`prefs.notebooks`); a restore keeps the numbers an older file does not have.
They do not count as "something in the library" for the first-run doors.

**Copies.** Always one: two copies would be two notebooks with one number and one id. The iPhone's print window has no copies choice. On the
Mac the print window comes up by itself, without copies and without Apple's small preview (the page shows the paper); after it the copies are set
to one and the paper to the notebook's own, whatever a preset or another printer says, and only then it prints.

**Reading a scan.** Picture by picture, without a limit; each picture is opened only when it is its turn, and its pages are written to the shelf before
the next. "Reading 3 of 12…" meanwhile; Done, the swipe, Print, Shelf, How to fold and Edit wait. After 10 seconds "Stop reading" appears: it does not wait for a picture that hangs, opens the result with what was read and says how many pictures were not. The iPhone does not lock itself meanwhile. Then the result page says what is missing: how many
pictures had no page that could be read, pictures that could not be opened (on the Mac by name), the pages of a whole sheet that are not in the scan, and, for A5 and A6, that a picture has room for more notebooks than were found (4 parts or more beyond the 8 of each).
A whole sheet = three or more pages of one notebook in one picture, or, from the iPhone's scanner, a picture with room for six parts. A page found in
another picture of the same scan is not missing. Sheets without a number are counted picture by picture.
"Keeping and sending…" stands on the result page until every circled page is through; Done and the swipe wait. After 10 seconds "Close anyway" appears, and Mail opens
without waiting for the others. A page is called "Notebook 12 page 3, 28 Dec 2026 18.20", as a file and in PARAGON; without a number "Notebook page 3, …".

**Own icons.** Two at most, a name of 14 letters, a drawing from the template icons. Circled, the page is shelved in a folder of that
name, also with the switch off. The folder is known by the icon's id: renamed, the folder's name follows; removed, its pages and
folder stay. A printed sheet keeps its icons.

**The shelf.** One folder on the device, `Application Support/AMS Packing/Notebook pages`: `<id>.jpg` (2000 pixels the long way, quality
0.75, about 0.2 to 0.6 MB) and `<id>.json` (page, time, notebook, folders, words; unknown keys stay). Not in the synced store, on purpose: every
change there reads all pictures again, AMS Inventory and Worth a look offer a picture that belongs to no thing for removal, and one refused
record stops the whole sync. So it is on one device only, not in Packing's backup file, and gone when the app is removed from the iPhone
(on the Mac the files stay); the app says so on the shelf. The picture is written first, then its note; a picture whose note is missing or damaged is still shown, under
"Its number could not be read". A damaged note is put aside (`<id>.damaged-….json`) before a new one is written; one that cannot be opened now is left alone. A folder that cannot be
read says so and never looks empty. Remove asks, then deletes the file: there is no undo. Scanning a page again keeps both. The big view holds only the page shown and the ones beside it in memory.

**Handwriting.** Apple's text recognition on the device (`VNRecognizeTextRequest`, accurate, en-US and sv-SE, those the device
has). The printed words of the page are covered first, all but the names on a pouch's list. Read one page after another after a scan; a page not read yet is tried again when the shelf opens. The search
wants every word typed, ignores capitals and accents, and looks in the words, the folders (the name now and the name then) and "notebook 12".
With nothing found it says how many pages are not read yet, and how many could not be read.

**Two looks (0.146).** The first look for the square codes: Core Image on the whole picture, Vision on 12 overlapping pieces. When a page is
missing (`Notebook.missing`: nothing found; or the picture has room for one more part and a notebook has fewer than 8 pages, or it has room for
one more whole notebook) a closer look follows: 30 overlapping pieces, grey, twice as large, through both readers. A page the first look found
is kept as it was. Half a part of slack, for a picture cut to the paper's edge. A picture filled by one page, or of a whole sheet
that was read, gets no second look; one with much table around its pages does. Stop reading ends the closer look too. Measured on a simulated iPhone, two A5 on
one A4: first look 0 to 6 of 16, both 15 or 16 of 16.

**Limits.** Four A6 notebooks on an uncut A4 are too small to scan at once: cut them apart first. One scan of two uncut A5 works.
A page of an A6 is 37 × 52 mm; its icons are 3 mm.

**Tests.** `NotebookTests` (12); screen test `testNotebookShelf` (`-uiTestingEDC`; there Print takes the number without a printer).

### 18b-2. The notebook's templates (0.141, his ask of 30 Dec 2026: "add 25-50 templates", after pocketmod.com)

**Source.** The kinds pocketmod.com names on its public pages (its chooser is behind a login and was not opened); every drawing is our own.

**Files.** `NotebookTemplates.swift` (`NotebookTemplate`, `TemplateArt`, `Sudoku`), `NotebookTemplatesScreen.swift` (the chooser, `TemplateLook`, `PartPicture`), `Notebook.swift` (`drawArt`, `drawPicture`, `drawPage`).

**The 50**, by group, each group its own colour in the app: Plan 9 (blue), Lists 8 (green), Notes 8 (violet), Paper 5 (slate), Food 3 (orange),
On the way 4 (brown), Sport and health 8 (plum), Games 5 (indigo). The names are in `NotebookTemplate.title`; the raw values are kept on paper's record, so they never change.

**Drawing.** A template is a list of lines, boxes, rings, dots and words in the free area of a part: 178 points wide, 170 high, 133 with own icons.
Its name stands where "Heading" is; number, date and foot are as on every part. Words and rows grow × 1.15 on A5 and × 1.3 on A6, so there are
fewer rows; templates with a fixed count (hours, weekdays, habits, holes, health card) keep it and get tighter: on A6 with own icons a row is about 1.6 mm and a habit's day number about 2 pt. A word may shrink to 70 %, never less, and is never cut. The free part's dots, lines or squares do not touch a template.

**Sudoku.** Made from the notebook's number and the part, so the preview is what is printed and each notebook has a new one. One answer, about 34 figures given.

**The ways in (0.147, his report of 31 Dec 2026: "i can not find the Notebook templates").** Since 0.150 (his ask, 2 Jan 2027) three icons without words beside the heading EDC:
book = Notebook templates (`home-notebook-templates`), printer = Print or scan (`edc-notebook`, the Notebook page), lens = Search (`home-notebook-search`); each has its name for VoiceOver and as the Mac's tooltip.
0.147 to 0.149: a frame "Notebook" of its own between Grab and go and EDC. The Templates tab has "Notebook templates" (`templates-notebook`) under its heading, in Home's blue. Both open the Notebook page with
the chooser on top 0.6 s later; Cancel leaves him on that page. On the page the templates come first, under Print and Scan: "All templates"
(`notebook-templates`), "Ready-made" (`notebook-sets`), the eight tiles, and what they ask for. Opened by one of these buttons the chooser is
called "Notebook templates" and asks "Which part of the notebook?": 1 to 8 or All (`template-part`), begun at the first free part (part 1 when none is). The line
under it (`template-part-now`) says what the part holds, or that it is free. After a choice the page says "“To do” is on part 3. Print it, or choose the next one."
(`notebook-said`). When the choice took the place of something, "Put the old one back" (`notebook-put-back`) stands there too: it takes back that one choice, and goes at the next change. A Sunday reminder tapped while a scan is read waits until it is done, also when the page was opened from the Templates tab. "Search" (`home-notebook-search` on Home, the lens alone since 0.150; `notebook-search` on the page, a lens and the word) opens the same chooser with the cursor in "Find a template". Screen test `testNotebookTemplatesAreFoundFromHomeAndTemplates`.

**Choosing by a part.** Notebook page: eight tiles, upright and in order (`notebook-part-1` … `-8`). A tap opens the chooser
(`template-page`): Only part N / All 8 parts (`template-all`), Find a template (`template-search`, name or group), Free to write on (`template-free`), `template-<raw value>`. A tap takes it and closes;
Cancel leaves all as it was. The last choice counts: on part 1 a template and the week, on part 8 a template and a pouch's list, put each other out. Kept on the device: `ams.notebook.parts`, eight raw values with commas between.

**Printed.** `notebook:<id>` gets `parts` (the same line) when there is a template. The square code has no room for it. An older version reads the sheets and
passes over the key. Reading handwriting covers exactly the template's words; on a device with an older version, on one that does not know the notebook yet, or when the app was closed before the print was kept, they are read as handwriting, and stay in that page's words.

**How to fold** begins with one line on printing (0.141, his yes 30 Dec 2026; `NotebookFolds.printing`, `folds-print`): full size (100 %), one side, never "Fit to page". The app sets one side itself, and full size on the Mac; the iPhone's print sheet can still scale.

**Tests.** `NotebookTemplateTests` (4): every template inside its part with no word on another in all sizes, with and without own icons; the sudoku; kept through a backup; all 50 read back from a scan. Screen test `testNotebookTemplates`.

### 18b-3. Filled in by the app (0.143, his picks 6, 8, 9, 10, 14 and 22 of 30 Dec 2026)

**Files.** `NotebookFill.swift` (`NotebookFill`, `LearnWords`, `EmergencyAbroad`, `EmergencyCard`, `NotebookSet`, `sundayNotebookWeek`), `NotebookSetsScreen.swift` (`NotebookSetsScreen`, `CoverPage`), `CalendarWeek.swift` (`CalendarWeek`, `CalendarChoice`), `SundayNotebook.swift`, `EmergencyAbroadScreen.swift` (`EmergencyPlace`).

**Three templates more, 53 in nine groups.** "Filled in for you" (dark gold): `words`, `emergency`, `cover`.

**Ready-made (6).** `notebook-sets` opens `sets-page`: `set-week`, `set-race`, `set-dive`, `set-golf`, `set-meeting`, then his own (`set-own-<name>`). A tap replaces all eight parts, the week and part 8's list.
A set with a week takes this week from Monday to Thursday and the next from Friday on. `notebook-put-back` restores what was there before the first one was taken, while the page is open.
Saving (`set-name`, `set-save`): 24 letters at most, a name neither the app's nor his own have, capitals ignored. Remove asks under the row (`set-remove-<name>`, `set-remove-yes`, `set-keep`).
Kept as `notebookSet:<id>` in `meta` (name, parts, week, pouch), one note each, so two devices never write over each other; in iCloud and the backup, passed over by older versions, no reason for "not empty". A pouch removed since then leaves part 8 free.

**The week with his calendar (8).** Under "Part 1: week", when a week is chosen: `notebook-calendar` (`ams.notebook.calendar`, off at first) and `notebook-calendars` (`ams.notebook.calendarsOff`: a line for each one that is off: id, account, name; the last two count once that id is gone, because the system may change it; a new calendar is on). Full access is asked for once (`NSCalendarsFullAccessUsageDescription`); nothing is written. After a no the page says where to allow it, and the switch stays off.
Lines: all-day ones first, then by time "10:30 Dentist"; an entry begun on a day before has no time; the same line twice in a day once; cancelled and declined ones left out. A day has room for three lines on A4 (fewer on A6 or with own icons), the last then says "2 more". They are read when the page opens, when the calendar changes, and again as Print is pressed; if that fails nothing is printed and it says so.

**Sunday (9), iPhone only.** `notebook-sunday` (`ams.notebook.sunday`), time (`ams.notebook.sundayTime`, 18:00), set (`ams.notebook.sundaySet`, "week"). One repeating notification, id `notebook-sunday`, `userInfo["edc"] = "notebook"`. A tap opens the Notebook page with that set and the week on part 1: on Sunday the next week, on another day the one it is in. While a scan is being read the tap waits. Put the old one back works here too. A refusal by iOS is said in red under it.

**Ten words (10).** 10 sets of ten in six languages, in the app. Set = notebook number × 8 + part, so a sheet has eight different ones and the next notebook goes on. The English is on the outer half (odd parts right, even left); the middle line is the fold. Language: `notebook-language` (`ams.notebook.language`, es).

**Front page (14).** Photo filled to its frame, title under it (`notebook-cover-title`, `ams.notebook.coverTitle`), no heading, no date; the foot stays, so the sheet can still be read. The photo is a file on this device (Application Support, "Notebook front page.jpg"), not in iCloud and not in the backup. Printed in colour with a photo, in grey otherwise.

**Emergency page abroad (22).** On paper and in the app (`emergency-abroad` opens `abroad-page`). Country: his own choice while the time zone is the one it was made in (`ams.emergency.country`, `ams.emergency.countryZone`), else from the device's time zone. Not known: the page asks (`abroad-unknown`) and names 112 as what many countries' mobile networks take; the notebook does not print until it is chosen. Never another country's number. Every number is in `EmergencyAbroad.countries`, checked on 30 Dec 2026; countries where the sources disagree (Morocco, Indonesia, Maldives and others) are left out rather than guessed.
Title, call for help, "I speak English", "Please call" and "Allergies and medicines" are in the country's language, or English where the app has none, and the page says so. The call for help stands in Dutch too for Belgium, French and Italian for Switzerland, French for Canada. On paper the country's name stands beside the number. His own words are printed as written; under them only terms the app knows (22 medical ones, whole words, capitals ignored); a sentence with a no, not, without, free, inte, ingen, utan, kein, nicht, ohne in it gives none. On paper the known ones come first, so they are the last to go; it shrinks to fit, never cuts a word, and says "more in the app" when a line had to go.
On the iPhone the number calls after the system's question; the Mac shows it.

**Printed.** `notebook:<id>` also gets `language` (with words) and `events` (the calendar's lines as printed, no others), so a scan does not take printed words for handwriting. Front page and emergency page are not searched for handwriting.

**Tests.** `NotebookTemplateTests`: every language, set and country inside its part, none cut; the emergency page's numbers and words; sets saved, refused, backed up; a filled sheet read back. Screen tests `testNotebookReadyMade`, `testNotebookCalendarAndFrontPage`, `testNotebookSundayAndEmergencyAbroad`, `testNotebookFromTheReminderAndNoCountry` (`-sundayTapped`, `-unknownCountry`).

**A chosen week stays that week:** its Monday is kept (`ams.notebook.weekMonday`), so "Next week" chosen on Sunday is "This week" on Monday.

### 18b-4. The pen coming back in (0.144, his picks 1, 3 and 4 of 30 Dec 2026)

**Files.** Core: `NotebookPen.swift` (`PenLine`, `PenHabit`, `PenTask`, `HabitPage`, `HabitChart` and the Library's part), `NotebookPenRead.swift` (`Notebook.pen`, `toDoStrip`), `HandDates.swift` (`HandDate`, `NotebookMonth`). App: `PenScreens.swift` (`PenTasksScreen`, `HabitsScreen`, `HabitCheck`, `HandDateRows`), `ScanSheet` in `NotebookScreen.swift`.

**When.** After a scan, page by page in the background, the To do and Habits pages first. Only a page whose square code was read and whose notebook this device knows; its printed parts say what the page is. What is read is kept at once; Check puts it right. While it runs: "Reading your pen…". Done waits until the To do and Habits pages are read (after a while "Close anyway"). A picture that cannot be opened, or a save that failed: "Not read", Again, on every page. Words that cannot be recognised now: the ticks are kept, "Words not read", Again and Check. A notebook whose note iCloud has not brought yet: the page says so, and reads it when it comes.

**Reading a page.** The picture is laid over the print, which is lined up quarter by quarter (up to 4.8 points each way). Ink is darker than two thirds of the paper just around it, so a shadow is no tick. Writing in two columns is never one line. A box counts as ticked from 6 % ink inside it, a ring from 4 % (measured: empty ones 1 % at most, thin ticks from 6.7 %). Any mark counts: tick, cross, filled. The words come from Vision's text recognition on the device. A line with ink but no words read is kept with an empty text: "Not read. Write it here". A point or stroke read before the words on a ticked line is dropped.

**To do (1).** Both To do templates.
- One note a line, so two devices never lose each other's: `notebookTasks:<notebook>:<page>:<line>` (t text, d day done, at, number, mine, gone, seen: every place a tick was read in). A line printed on the page from an earlier notebook keeps its first id (`K7QX:2:4` = notebook, page, line): a tick beside it finishes the first one.
- A page scanned again adds; it never opens a done line, brings back a removed one or changes a text he wrote or saved in Check. A tick he took off stays off, however often it is read. A line written in by hand gets a number by chance from 1000 up. Save writes only what he changed.
- `notebook-tasks` "Still to do" (`tasks-page`): all open ones, under them Done, the last 8 and "Show all". Tick, change the words, Remove; Cancel and Save.
- `scan-check-<n>` opens the same page for one scanned page, each line with the picture of its handwriting, and "Add a line" (`tasks-add`).
- Printing: `notebook-open` "Print what is still to do" (`ams.notebook.openTasks`, on at first) shows with a To do part and something open. They stand on the first lines of the To do parts, oldest first, some lines left free; what does not fit waits and the switch says how many. With several notebooks on one A4 only the first gets them. Unread lines are not printed.

**Habits (4).** One note a habit: `notebookHabits:<notebook>:<page>:<0…2>` (month, number, at, name, days, seen).
- Printed: the month in the heading, only its days, the names. Names: those of the last scanned page, or as written in `notebook-habit-0…2` (`ams.notebook.habitNames`, on this device, until a Habits page with names is scanned or put right). Month: `notebook-month`, this one or the next two; in the last seven days of a month the next is suggested.
- `notebook-habits` (`habits-page`): each habit by its name (capitals ignored), the days of its newest month, and from the second month on a bar for each month, twelve at most; a month without a page has a dash, not a nought. Under it the scanned pages with Edit and Remove (asks under the row).
- `HabitCheck`: month, names, a tap on a day. A habit with days needs a name before Save. The same habit on two pages of one month: the days are put together.

**Dates (3).** Any page read as handwriting, and pages on the shelf. English and Swedish. A line needs words and a day: "Dentist 14 Jan 10:30", "January 14", "14/1", "2027-01-14"; or a weekday together with a time ("Fri 18:00 dinner"). A time or from-to is optional with a date. "1/2", "1/3", "2/3", "1/4" and "3/4" without a time, or with a weekday that is not that date's, are amounts, not days. A year counts up to two years ahead. Without a year it is the next such day counted from the day of the scan, unless that is more than 300 days off: then it has just gone by. Days gone by are not shown.
`date-add-<n>` "To calendar": on the iPhone Apple's own entry page, filled in, saved by him, no permission needed; after his Add it says "Added". On the Mac the entry goes to the Calendar app as a file and it says "Sent", because the app cannot know whether he kept it. Without a time: the whole day. Without an end: one hour. No alert is set. Which ones were added is kept on this device only (`ams.notebook.inCalendar`, the last 200).

**Everywhere.** The notes are in iCloud and the backup, are passed over by older versions, and are no reason for "not empty". Nothing leaves the device for reading.

**Tests.** `NotebookPenTests` (dates; months; tasks kept, printed, finished on a later page; habits; a page photographed straight, turned and small, read back). Screen test `testNotebookPen`.

### 18b-5. Templates of his own, and filled from elsewhere (0.148, his 19 picks of 31 Dec 2026: 1 to 10, 12 to 18, 20, 23)

Dropped for good, never to be offered again: 11, 19, 21, 22, 24, 25.

**Files.** Core: `NotebookOwn.swift` (`OwnBlock`, `OwnTemplate`, `NotebookExtras`, `Notebook.choose/several/apart`, the Library's part, `CalendarWords`), `NotebookTemplates.swift`. App: `NotebookTemplatesScreen.swift` (the chooser, `TemplateArrange`), `OwnTemplateScreen.swift` (`FormPhoto`), `NotebookPlan.swift` (`NotebookPlan`, `NotebookPlanRows`), `CalendarWeek.swift`.

**Names kept.** `NotebookTemplate` is no longer a plain list: the 53 keep their names; new are `monthLeft`, `monthRight`, `mindMapLeft`, `mindMapRight`, `own:<id>` and `pack:<page>:<template id>`. An older version takes a name it does not know for a free part.

**The chooser.** `template-fav-…` Favourites and `template-last-…` Used lately (the last six on printed notebooks, newest first) stand above the groups, only while nothing is searched. The star (`template-star-…`) is filled when it is a favourite. Holding a tile (right-click on the Mac) shows the page large, on the Mac by "See it large" (`template-large`), with: put it on, favourite, "Change it and keep it as your own" (own ones: Change it, Remove…), Hide it. The line under the field says so.
Search: every word typed must be in the name or the group, or begin one of the template's other words (`NotebookTemplate.also`). Hidden ones are left out, and named: "Hidden: …".
"Arrange" (`arrange-page`): the groups by grip (arrows too on the Mac), the hidden ones with "Show again"; Cancel and Save. Kept in `meta`: `notebookLook:<name>` (star, hide), one note each, and `notebookGroups` (the order). iCloud, backup, passed over by older versions, no reason for "not empty".

**Several (12).** `template-several`; a number on each tile is its place. They go on the free parts in that order; `template-several-put` says which. What has no room is named. All taken: they take all eight, and that is said before; "Put the old one back" undoes it.

**As last time (13).** `notebook-last`, when something was printed: parts, week (this one, from Friday the next), list, bigger writing. What was removed since is left out. **Empty all 8 parts (15)** `notebook-empty`; `notebook-put-back`.

**Over two parts (14).** Booklet: 2 and 3, 4 and 5, 6 and 7. Fold only: two next to each other in a row, never 4 and 5. The part he pressed is one of the two when it can be, free parts first. Seven days and Notes, four columns on each part; the lines run to the fold. Taking one half off takes the other too. A fold that parts them is said (`notebook-apart`); nothing is moved by itself.

**His own (6, 7, 8).** `own-page`: name (28 letters, one of a kind), "Made from" (`own-from`), the page as it prints, Cancel and Save.
- My own sections: 1 to 6, each one of `OwnBlock.Kind`, heading, his words one a line, size small, middle, large (1, 2, 3 shares). More words than lines: the last line says "and N more".
- A ready one: each printed word can be changed or left away, and words put on its empty lines. Not for those the app fills in or reads back (To do, Habits, Month, Training week, Golf card, and the group Filled in for you), the plain papers, Sudoku, Battleships and those over two parts.
- A photo: the paper is found (Vision), straightened, cleaned, grey, 1400 points at most. The photo is a photo record: it syncs, is in the backup, counts as in use, and goes with its template; a restore of an older file keeps both. Not on this device yet: nothing is printed, and the page says why. Handwriting on such a page is not searched.
Kept as `notebookOwn:<id>`.

**Packing templates (16).** The last group, one tile each. Names in two columns with boxes, in the template's order. As many parts as it needs, from the chosen one over the free ones after it; chosen again, it moves. "and N more" on the last when it does not fit, and the page says so.

**Month (17).** `notebook-month-for` (this month and the next 14; none = no dates) and `notebook-festive`: the device's birthday calendar and calendars with "holiday" (or its German, Swedish, Spanish, French, Italian word) in their name. "Kim's 50th Birthday" prints "Kim 50". A month that has passed is no longer printed. More than fits in a day: "+ more".

**Training week (18).** `notebook-training`, `notebook-training-week`. Read from the calendar "Training", which AMS Triathlon Training writes when that is switched on there. Swim, Bike, Run, Strength in their columns; any other sport with its name under Strength; "Rest" under Swim. Nothing in that app was changed.

**Golf (20).** `notebook-courses`: he chooses `golf.json` in iCloud Drive, folder AMS Golf Companion. Only names and pars are read, kept as `notebookCourse:<id>`; `notebook-course` chooses. The file is remembered on this device (`GolfFile.swift`, a bookmark in `ams.notebook.golfFile`, read only) and looked into when the page opens with a Golf card on a part, when one is put on, and when the app comes back to the front: new courses come in by themselves ("New: Dunes"), names and pars are brought up to date, nothing is written when nothing changed, and it is no step for Undo. A name or par is taken only when it changed in the file since this device last looked (`ams.notebook.golfSeen`), so a device whose iCloud is behind puts nothing old back. The reading is given up after 20 seconds (iCloud slow or away); a file in the Trash counts as gone. Not readable, or no longer that file: a line says so and the button is "Choose the file again". Each device needs the file chosen once; the courses themselves sync. None is taken away. Nine holes are printed twice. Nothing in that app was changed.

**Bigger writing (23).** `notebook-big` (`ams.notebook.big`): × 1.35 on A4, 1.45 on A5, 1.55 on A6 (else 1, 1.15, 1.3) for the templates; the week and a pouch's list stay. A template with a fixed number of rows keeps them.

**Read before printing.** The calendar is read again as Print is pressed; if it may not be read, nothing is printed and the page says why.

**Printed.** `notebook:<id>` gets `extras`: one JSON text with all that was filled in, so a scan does not take printed words for handwriting, also when a template was changed or removed since. Read key by key: what a newer version writes differently leaves the rest readable.

**Tests.** `NotebookOwnTests` (13). Screen tests `testNotebookTemplateChooser`, `testNotebookOwnTemplate`, `testNotebookFilledFromElsewhere`.

### 18c. Things, photos and care (0.140, his picks 21, 22, 26, 29, 31, 32, 34, 36, 39 to 41, 44 to 47 of 28 Dec 2026)

**Where it is kept.** No new kind of record. All keys are optional; older versions and AMS Inventory keep them unread.

- On the pouch, in its `edc` object: `heads` (id, words, the things under it), `dots` (the photo's id and, for each thing, its place as a part of the picture's width and height), `days` (for each thing the day it was last ticked, first added or kept).
- On the pouch: `edcWishes` (id, name, words, link, photo) and `edcCareDay` (from, at; the same on every pouch, the newest counts).
- On a thing: `edcBroken` (words, day), `careSteps`, `careLog` ("2026-12-28 Oil the hinges").
- Used again: `expiry` for Best before (the same date as Valid until), weight, brand, size, price, currency and shop.

**Headings.** The list of things in the pouch stays plain, so 0.138 shows every thing without headings. A heading stands before the topmost of its things still in the pouch, and stays there when that one is taken out. A thing added goes last, under the last heading. A heading without things shows only in Edit. A heading or a thing that the other device added while Edit was open is kept. Words typed under "A new heading" and not added yet are added by Save. A heading folds once, when the last thing under it becomes right; opened by hand it stays open. One with a broken thing under it is not right and does not fold. Only what is missing: a heading with nothing missing is not shown.

**Examples.** Offered: the pouch's examples that are not in it, narrowed by what is typed. A thing of the same name in Your things is put in the pouch as it is: nothing is written on it.

**Used up.** One open line on To buy for each thing; a line he typed with the same name counts. Nothing is written on the thing: "On To buy" is read from the open line.

**Broken.** Out of the count, Charge tonight, Coming home and the care due. When every thing is broken the pouch says "All broken" and is not ready. All Systems Go says it: "1 broken". A copy of a thing is not broken, and two things made one take only the kept one's mark. A wish with the name of a broken thing is not bought until that thing is fixed or the wish has another name.

**Not needed for a year.** Counted from the first tick or change after 0.140. A thing is asked about when it was not ticked in this pouch for a year. A pouch not used itself for a year is not asked about. On the pouch it stands under the list, so no line moves; not during a check. Keep starts the year again. Take out leaves the thing in Your things.

**Dots.** At most one for each thing, numbered in the pouch's order. They hold for the photo they were placed on; after another photo the app asks: Keep them, Move them, Remove dots.

**Layout lines.** Thirds. Over the iPhone's camera they are a guide, not the exact edge of the picture. A picture that was picked, or any photo on the Mac, has Straighten: turn up to 15 degrees either way, up to three times larger, drag. No empty corner can appear, and the picture keeps its shape. When the photo was replaced on the other device meanwhile, Save says so and changes nothing.

**Best before.** The last day is still good. Said 30 days before in orange. The day after it counts as care due: the pouch is not ready. In All care it has New date, not Done today. A new date, here or as Valid until, settles the pouches as Done today does.

**Weight.** Each thing once: one in a case that is on the list as well counts in its own line. What a case holds without a weight is named too.

**All care.** Every care task and date of the things in any pouch, each thing once, by date; tasks never done come last, as no day is known. Done today marks that one task. Packing's own schedule is marked only when no task of AMS Inventory on that thing is still due. The figure on the frame counts things. Not there while no thing in a pouch has care or a date. The care of the pouch itself is not in it.

**Care day.** A Sunday, then every 13 weeks. He can choose any of the next 13 Sundays. The reminder is on the iPhone only, once, at 10:00, and not when nothing is due by the next care day. Tapped, it opens All care. Switched on from the Mac, the iPhone asks once whether it may remind him, when All care is opened there.

**Care history.** The day is added at every Done today in the pouches or All care. Undo takes it back. Shown newest first, three at a time, together with the last day known from before and the days in the thing's service log.

**Wishes.** The photo is also kept as a paper of the pouch, so clean-ups in 0.138 leave it alone; it is not shown among the papers and does not count as one. It goes when the pouch is removed from Your things. Bought makes a thing with the words as its note, the link as its shop link, and the photo; if a thing of that name exists, that one is used. Two pouches made one keep the wishes of both.

**Undo.** Each of these is one step.

### 18d. On a trip, on paper, and the emergency page (0.140, his picks 66, 70, 71, 72, 74 of 28 Dec 2026)

#### A pouch on a trip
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

#### Paper
- A4 (595 x 842 points), always light, drawn into one PDF; the pages on screen are drawn from that PDF. Print, Share, and on the Mac Save. Printed at its own size on the Mac; the iPhone's print page decides itself.
- Card: 85.6 x 54 mm, 2 x 5 on a page. Labels: 40 x 18, 60 x 25 and 90 x 40 mm. The outer 10 mm stay empty.
- The card's name, phone and mail are `meta["lostDesk"]` (spec 06), in his private synced store and his backup, never in the code. Without a phone number nothing is printed and the page says why. Languages and label size are kept on each device.
- A shared page is written to a folder of its own under the temporary Share folder and removed a minute after the share is closed (at once when the Mac's share is cancelled). Each start of the app clears the whole Share folder.
- A label with no pouch or thing: once the library is read the waiting code is dropped and the app says "This label's pouch or thing is not on this iPhone. If you have just printed it, scan again in a minute." (on the Mac: "this Mac"; the code does not tell which it was). While iCloud is still working it says that the pouch is not here yet, scan again.
- A label printed on the other device a moment ago opens its thing before the code has come: with no thing holding the code, the one that would get it is meant.
- Merging two things keeps the other's code in `labelCodesToo`; both labels open the one that stays, and no new label gets such a code.
- A label's code is `AMSPACKING://T/<code>`, the link things already have; no new link was needed. The code is saved on the pouch before anything is printed.

#### The emergency page
- Its door on Home is in the last line of the EDC frame, under the pouches, after What if…; Charge tonight keeps the frame's first line. It is also the last line of a pouch's More.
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
- First aid kit: a pouch's things, or what a kit holds, or the names written in the thing. One that is gone or no longer in use is said on the page, on paper and in Edit. A broken thing, or one past its best before date, is named with that in brackets.
- 112 and the contacts call through `tel:`; the iPhone asks first. The Mac shows the numbers only.
- Contacts are picked with the system's own page on the iPhone (no permission). On the Mac they are typed.

More on a pouch (`edc-more`): Coming home, Check with another pouch, Take it on a trip, New task in PARAGON; About this pouch (Wish list, Weight, The pouch itself, Not needed for a year?); Print or share (card, labels, page); Emergency page.

Where the two halves meet (0.140):
- A broken thing in a pouch does not count on a trip: not in the weight, the airport check or the dates. Before you start still names it when it is on To buy.
- All Systems Go says what it leaves out everywhere: on the pouch, on Home's tile (a line of its own) and under the pouch's line on a trip.
- The shared page says "Broken: ..." or, on one line, the care that is due and a best before date that is over. It has no headings: the things stand in the same order.
- A copy of a thing does not take over the code of its printed label.
- Remove EDC says that the wish list comes back when the thing is made an EDC again, and that the headings go. Until then the wish photos are among the thing's papers.
- Two things made one: the kept one stands under the first heading that had either. Two pouches made one: what the kept pouch had stays where it stood.
- Done on the Care tab settles the pouches as Done today does. Done before its time never ticks off Packing's own schedule.

### 18e. Lent, tested, asked and touched (0.145, his picks 15, 16, 19, 20 and 21 of 30 Dec 2026)

**Lent out (20).** The mark is the thing's own `lent` {to, on} (0.124), so the thing's page and the pouch say the same. `EDCRow.lent` = "Lent to Kim · 1 Dec 2026"; `EDCRow.out` = broken, else lent. What is `out` is not counted, not ticked, and not in Charge tonight, Coming home, All care, "Not needed for a year?" or a trip's checks, and not weighed. A copy is not lent; merging two keeps the mark. `EDCStatus.lent` counts it (broken and lent = broken): "All Systems Go · 1 lent out"; only lent things in a pouch: "All lent out", not ready.
- Lend: on the thing's page (`edc-lend`) or in the row's menu (`edc-menu-lend`). Page `edc-lend-page`: who (needed; names lent to before as buttons, `lentBefore` on the thing) and since when; Cancel, Save. It takes the thing out of the pouch it is in now, and off its ticks.
- Back home (`edc-lent-back`, `edc-menu-lentback`): asked for again, not ticked. The reminder after three weeks is the one of 0.124.
- The emergency page's first aid kit names a lent thing with "lent to …". The wish list refuses a wish whose thing is lent out.

**Surprise test (19).** `surpriseTest(today:)`: three things of all pouches a month, never a broken, lent, unused or example one. Order: answered this month; put off with Not now last month; tested longest ago (never first); those with something to try (torch, pen, lighter, cable, knife, umbrella, pump, bottle, whistle, first aid, a battery) before those with only a look ("Is it still whole and clean?"); then by chance from id and month, so every device picks the same; from the first answer on they are kept in the synced note `edcSurprise` {month, ids} and stay for the month (kept only when there are three; one lent or gone since makes room for the next). Kept on the thing: `edcTested` {month, answer works/broken/later, last, before}; not copied with a duplicate or a merge.
- Home, EDC: `edc-surprise` only while one waits. Yes, Broken (its page; Save is the answer, Cancel is none), Not now (not asked again this month, first in line the next). Change takes Yes or Not now back; Broken is undone with Fixed.

**What-if cards (21).** `edc-whatif` on Home, EDC. Six ready ones in the app; one he changes, removes or makes is a synced note `edcWhatIf:<id>` {title, steps, things?, gone?}. What helps: the things he chose, else those of the pouches whose name has one of the card's words from the beginning of a word. "In EDC City now" or "Belongs in …"; broken and lent ones last, with that said. A tap opens the thing. Edit: name, a step a line, the things; the things stay a matter of names until he changes them. "Bring back the ready ones" only when one was removed.

**Check by voice (16), iPhone.** `edc-voice` on a pouch, when there is something to ask. `PouchVoice` asks each thing not ticked, then "Is … charged?" for a battery that is there. yes / missing / again / stop, with the other ways of saying them (`PouchWord.accepted`); a "not", "isn't" or "nothing" with it is never a yes, apart from "no problem" and "don't worry", and four buttons that do the same. A yes ticks at once; a tick that could not be saved is asked again. Something not understood: "Sorry?" and the question once more. End: "2 not here: Keys, Pen. 1 to charge: Torch." or "All Systems Go.", and the green panel moves when the page is back. It stops when the app is put away or a call comes in; what was said is kept. Speaking and listening are those of Pack by voice (`VoiceIO`, `expects` = the words waited for).

**Touch the pouch (15), iPhone.** The App Intent "Check a pouch" (`CheckPouchIntent`, `PouchEntity`) opens a pouch. An NFC sticker runs it through a personal automation in Shortcuts, which only he can make: More, "Touch the pouch: a sticker" (`edc-more-touch`) shows the six steps and opens Shortcuts. The app itself reads and writes no sticker, so any sticker will do. A pouch that is gone, or not here from iCloud yet, is said, as for a printed label.
