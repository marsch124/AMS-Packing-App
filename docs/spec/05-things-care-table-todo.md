# Things, Care, the things table, and To do

> Verified against the code on 5 Oct 2026 (app 0.60).

State described: version 0.60 (4 Oct 2026), read from the code and the tests. Examples use the invented
sample library (`App/Sources/Store/SampleLibrary.swift`: things Passport, Hiking boots, Rain jacket, Headlamp,
Map, Towel, Goggles, Swim cap, Phone charger, Toothbrush; owners Kim and Robin; templates "Common base",
"Hiking", "Swim"; trip "Weekend in the hills").

## Overview

**What this part is for, in the owner's terms.** A *thing* is one physical object he owns (the glossary,
`Guide/Words.swift`: "One thing you own, in Your things on Care. It can be on many templates; a change to it
reaches all of them."). Everything a thing knows about itself — name, where it is kept at home, kind, its own
bag and "When", whose it is, condition, weight, brand, colour, notes, Liquid / Not allowed in the cabin,
Valid until — lives ONCE on the catalogue item; templates only hold *memberships* (the thing's place on that
template). This document covers:

- **The Care tab** (tab id `tab-care`, screen `screen-care`, orange `AppSection.care` #dd7324): the kit in one
  line, three doors (Your things, Bags, All your things · table), the care services (List or Calendar, "Done
  today"), and the kit dashboard.
- **Your things** (a sheet from Care) and **a thing's page** (`ThingEditor`, opened from Your things, the table,
  a bag's page, the trip checks, the review, the way home and the search).
- **Care → Bags** (`BagsScreen`) and **a bag's page** (`BagDetail`).
- **All your things · table** (`ThingsTable`): a spreadsheet of every thing — columns, cell editing, filters,
  sort levels, ticking several and "Change all" with Undo. On the Mac it is a window of its own.
- **The To do tab** (tab id `tab-actions`, screen `screen-actions`, red `AppSection.actions` #dc3d43; the tab
  label is "To do" since 0.43 / 30 Sep 2026, the case and identifiers stay "actions"): two sides, **To do** (the
  to-do list) and **To buy** (the buy list, with "Worth buying" suggestions and "Send to Reminders").

How one reaches them: the tab bar (`RootView.TabBar`, `tab-care`, `tab-actions`); the Trips screen's red
"N to do" chip (`events-todos`) switches to the To do tab; the global search (`search-open`, also on Care and
To do) opens a thing's page directly. Choosing a to-do in the search closes the search and opens the To do
tab, from whichever tab it was opened (0.62: `model.tabToOpen`, see the Home spec, section 15). There is no Shortcut and no menu command for anything in this area.

Every change goes through `LibraryModel.change { … }` (`App/Sources/Store/LibraryModel.swift`): the closure
edits a copy of the `Library`, the whole library is cut into records (`Library.records()`,
`PackingLibrary/LibraryRecords.swift`), only the records that differ are written to the store, and the store
syncs them through iCloud. One thing = one `items` record (key = item id); one membership = one `memberships`
record (parent = template id); one to-do or buy line = one `actions` record. See `docs/store.md` for the store,
the sync and its rules; `docs/colours.md` for the colour tokens (`Theme.bg/card/ink/muted/line`, the six
`AppSection` colours).

Shared building blocks referred to below (defined outside this area, summarised so this document stands alone):

| Piece | File | What it looks like / does |
|---|---|---|
| `HeaderButtonStyle(tint:filled:)` | `Buttons.swift` | The Done / Save / Cancel buttons at the top of a sheet. 17 bold (16 until 0.62, spec 06 §20), one line, capsule, min height 36, padding 14. Filled = white words on the tint; outlined (`filled: false`) = tint words on 10 % tint with a 1.4 stroke. Pressed = 70 % opacity. Never grey (his rule). |
| `FieldButtonLabel(title:tint:)` | `Buttons.swift` | The button beside an add-field (New, Add). 16 bold white on a full-colour rounded rectangle (radius 10), min height 44. Always enabled. |
| `.needsLine($says, typed:, id:)` | `Buttons.swift` | Under an add-row: a red (`AppSection.actions`) 15 bold line saying what a press was missing; it disappears as soon as the typed text changes. |
| `.clearButton($text, id:)` | `Buttons.swift` | Names a search field `id` and, while it holds text, shows a round ✕ (`id-clear`, label "Clear the search", 36×36 hit area) that empties it and keeps the keyboard. |
| `SmallDeleteButton(title:id:size:)` | `SmallDelete.swift` | Right-aligned small red outlined capsule (red words, 1 pt outline in red at 60 %, padding 12, min height 30). `size` (since 40be106) defaults to **13** semibold; "Delete thing" and "Delete bag" pass none, so they are 13 pt (only the grab list's delete passes 15). Only ever OPENS a question. |
| `HeadingBand(title:tint:id:)` | `Headings.swift` | A heading as a band: a 5×26 capsule in the tint, words 22 heavy in the tint, on a 13 % tint rounded strip. |
| `HeadingTitle`, `SectionTitle` | `Headings.swift` | 20 heavy with a 4×18 mark; SectionTitle = 18 heavy CAPITALS, kerning 0.8, 16 pt above. |
| `Pills(title:options:selected:id:tint:heading:choose:)` | `HomeScreen.swift` | A heading (here always `.band`, id `<id>-title`) over wrapping capsules (15 pt, medium; bold when picked), min height 36; picked = filled in the tint with white words; each pill id `<id>-<n>` by POSITION, never by words; picked pills carry the selected trait. Tapping calls `choose(id)` — the caller decides single or multiple choice. |
| `KeyboardAwayScroll` | `Theme.swift` | A vertical ScrollView that dismisses the keyboard immediately when dragged. |
| `SearchButton` | `SearchScreen.swift` | A drawn magnifier, 24 pt in a (`Metrics.tap` + 4) × `Metrics.tap` hit area (40 × 36 iPhone, 30 × 26 Mac — 0.67; 40 × 36 on both before), id `search-open`, label "Search everything". |
| `ScreenHeader` | `ScreenHeader.swift` | The first line of a tab (0.67): title at the left, its buttons at the right, all on ONE centre line, then a short line under it. Spec 06, "The tab header". |
| `Today.local` | `Store/Today.swift` | Today as `yyyy-MM-dd` in the device's time zone (Gregorian, POSIX). The model's own "today" default is the UTC date; the screens always pass this. |

---

## The thing itself: `Item` (PackingCore/Items.swift)

**Purpose and origin.** A port of the web app's item shape (`js/model.js`). ONE struct serves three roles,
exactly as one JS object shape does: a *catalogue item* (the thing, once), a *resolved item* (the thing as one
template sees it — carries `_itemId`, `_memId` and the `_ov…/_tpl…/_def…` parts), and a *trip entry* (a
frozen line on a trip — carries `sourceListId`, `sourceItemId`, `custom`, `checked`, `skipped`, `used`,
`_edited`). `coerceItem` is applied to all three.

**Decoding rules.** `Item(json:)` is coercion and never throws: a wrong type gives the default; a string field
that is not a string reads `""`; `name`, `id`, `qty`, `note`, `container` read a JSON number as its text
(`jsLooseText`). A field ABSENT from the JSON gets `coerceItem`'s answer, which for `container` is `""` —
`newItem(json:)` instead lays the JSON over `newItem`'s defaults first (so a missing container becomes
"Carry-on / hand luggage"). Unknown keys are kept in `extra` and written back unchanged; the two reserved sync
keys `owner` and `realmId` are dropped on read and never written (`RESERVED_SYNC_KEYS`, `extraKeys` in
`JSONValue.swift`).

**Fields, defaults and limits.** "Default" is `newItem`'s / `Item()`'s; "Coerced" is what `coerceItem` enforces;
"Edited natively" says where the native app lets him change it (the web app may edit more).

| JSON key (Swift) | Type, default | Coerced (`coerceItem`) | Edited natively |
|---|---|---|---|
| `id` | String, `PackingEnv.makeId()` | — | never |
| `name` | String, "" | — (loose text) | Your things (New), thing page Name, bag page name, Bags (Add). Rules: `addThing`/`renameThing` below |
| `swedish` | String, "" | — | nowhere |
| `qty` | String, "" | — (loose text) | nowhere on the thing; per template on the membership (table "How many") |
| `category` | String, `CATEGORY_DEFAULT` "Comfort & misc" | "" → "Comfort & misc" | thing page "Kind of thing" |
| `container` | String, "Carry-on / hand luggage" | — | thing page "Usually packed in" (also "No bag" = ""); table "Packed in" (his own bags included, 0.62); bag rename/delete rewrite it |
| `phase` | String, "week" | trimmed; empty → `defaultPhaseId()` (first non-task phase of the live timeline); otherwise KEPT even if unknown, cut to 40 UTF-16 units | thing page "When" |
| `itemType` | "item" | anything but "reminder" → "item" | nowhere |
| `charging` | Bool, false | truthy | table "Charges" |
| `chargeType` | "" | not in `CHARGE_TYPE_IDS` → "" | nowhere |
| `shortList` | false | truthy | nowhere |
| `seasons`, `contexts`, `transports`, `catering` | [] | string arrays | per template (membership), not here |
| `weather` | [] | filtered to `WEATHER_CONDITION_IDS` (rain, cold, hot, wind, snow) | per template |
| `sub` | [] | string array | nowhere |
| `note` | "" | — (loose text) | thing page "Notes"; table "Note". NB a membership's own note WINS on that template (`resolveMembership`: `r.note = mm.note.isEmpty ? base.note : mm.note`) |
| `weight` | Double grams, 0 = unknown | non-finite or negative → 0 | thing page Weight (decimals, comma or point, 0.62); table Weight; bag "Empty g" |
| `liquid` | false | truthy | thing page "On a plane"; table |
| `restricted` | false | truthy | thing page "Not allowed in the cabin"; table "Restricted" |
| `perNight` | false | truthy | table "Per night" |
| `consumable` | false | truthy | table "Runs out" |
| `section`, `kit` | "" | — | per template (contextual) |
| `packer` | "" | — | table "Packed by" |
| `storage` | "" | — | thing page "Kept at home" (typed, or a tap on one of his places, 0.62); table "Storage"; a trip's "Set place" (`Library.setPlace` → `updateThing`, see the Trips spec). `setStorage(id:place:)` exists but no screen calls it (a model test only) |
| `photos` | [] | empty strings dropped; more than `MAX_PHOTOS` = **5** → the first five kept; a legacy single `photo` string is folded in when `photos` is empty, then never written | **nowhere** (no native UI adds or removes a thing's photo; bag photos on a trip are a different store) |
| `thumb` | "" | — | nowhere |
| `maintenance` | nil | `normalizeMaintenance`; an empty record becomes nil | thing page "Care" (how often + what to do, 0.62 — its log, last service and link are kept); "Done today" logs a service. See Care below |
| `stats` | `ItemStats()` | every count ≥ 0, floored | written by the trip review |
| `color` | "" | — | thing page "Colour"; table "Colour" |
| `size`, `model`, `serial` | "" | — | table only ("Size", "Model", "Serial") |
| `manufacturer` | "" | — | thing page "Brand"; table "Maker" |
| `ownedBy` | "" | — | thing page "Whose it is"; table "Owner". "" (no owner) is labelled "Both have one" (`OWNER_BOTH`, `ThingFilters.swift`) in two places: the first pill of the thing page's Whose it is, and the blank answer of the table's Owner FILTER. Elsewhere an empty owner reads "—" (the table's Owner cell) or "Leave blank" (its menu, Change all) |
| `acquired` | "" | not YYYY-MM-DD → "" | nowhere |
| `price` | 0 | non-finite or negative → 0 | nowhere |
| `currency`, `purchaseLink` | "" | — | nowhere (`CURRENCIES` is offered nowhere natively) |
| `expiry` | "" | not YYYY-MM-DD → "" | thing page "Valid until" |
| `condition` | "" | trimmed, cut to 40 units; ANY non-empty id is kept, even one this device does not know | thing page "Condition", table "Condition" and Change all — all write the condition's **id** (the table wrote the label until 0.62; such things are repaired on load, `repairConditionLabels`) |
| `retired` | false | truthy | nowhere ("Not in use" only comes from the web app) |
| `retiredReason` | "" | not in `RETIRE_REASON_IDS` → "" | nowhere |
| `qtyOwned` | 0 | ≥ 0, floored on read | nowhere |
| `warranty` | "" | not YYYY-MM-DD → "" | nowhere |
| `capacityL` | 0 | non-finite/negative → 0 | bag "Litres" |
| `maxKg` | 0 | non-finite/negative → 0 | bag "Max kg" |
| `keep` | false | truthy; always written | Refine's Keep (not this area) |
| trip-entry only: `sourceListId`, `sourceItemId` (nil), `custom`, `checked`, `skipped` (false), `used` (nil = not answered), `_edited` (`edited`) | | written only when set/true | trips (not this area) |
| resolved only: `_itemId`, `_memId`, `_link`, `_ovContainer`, `_tplContainer`, `_defContainer`, `_ovPhase`, `_defPhase` | nil/false | written only when set | — |
| `extra` | [:] | unknown keys kept | natively used extra keys: `cabin` (Bool, a bag's "Goes in the cabin", `CABIN_KEY`) |

**JSON writing (`Item.json`).** Every plain field is always written (`maintenance` as `null` when nil, `keep`
always since v188); the Optional / trip / resolved markers only when set (`checked`, `custom`, `skipped`,
`_edited`, `_link` only when true).

**The care record (`Maintenance`).** `notes` (String), `link` (String), `intervalDays` (Int, 0 = no schedule;
from JSON: a finite number > 0 is floored, anything else 0), `lastDone` (YYYY-MM-DD or ""), `log`
([`{date, note}`], entries whose date is not YYYY-MM-DD are dropped, sorted oldest first). `normalizeMaintenance`
returns nil when everything is empty — so the 200+ everyday things carry no care record at all.

**Usage stats (`ItemStats`).** `packed`, `used`, `unused`, `skipped` (counts ≥ 0) and `lastReviewed` (ISO
string). `skipped` (on the list, never packed) is counted apart from `unused` (packed, not used) on purpose.

**Photo references.** `isPhotoRef(s)` = non-empty and not starting `data:`; `photoRefs`, `inlinePhotos`,
`hasInlinePhotos` split the two shapes during the old inline-photo migration.

**"Whose it is".** The field is `ownedBy`, never `owner`: the web app's sync addon stamped the signed-in
e-mail address into any synced field called `owner` (it once overwrote almost every owner in the catalogue).
On read, a legacy `owner` string is adopted into `ownedBy` only when `ownedBy` is absent AND it does not look
like an e-mail (`looksLikeEmail`: trimmed text, no whitespace, exactly one `@` not first, a domain of ≥ 3
characters with a dot that has a character on both sides). `ownerNameFromEmail` ("first.last@x" → "First";
falls back to the whole local part when the first word is shorter than 2) is ported but used by no screen.

**Tests.** `ItemsTests`: `testNewItemCarriesTheNewFlagsWithSafeDefaults`,
`testCoerceItemKeepsOnlyKnownWeatherConditions`, `testNormalizeMaintenanceEmptyRecordCollapsesToNull`,
`testNormalizeMaintenanceKeepsRealContentAndCleansBadValues` (90.7 → 90, bad date dropped, bad log entry
dropped), `testCoerceItemBackfillsCareFieldsOnLegacyItems`, `testCoerceItemPhotosArrayIsFilteredAndCapped`
(non-strings/empties dropped, cap at `MAX_PHOTOS`, explicit `photos` beats legacy `photo`),
`testCoerceItemDefaultsAndValidatesTheNewMetadataFields` (unknown condition kept trimmed, bad dates dropped,
negative price/qtyOwned clamped, unknown retire reason dropped), `testConsumableFlagSurvivesCoerceItemAndNewItem`,
`testIsPhotoRefIdsAreRefsDataURLsAreNot`, `testPhotoRefsAndInlinePhotosSplitAMixedItem`,
`testCoerceItemKeepsBothPhotoShapesAndDefaultsThumb`, `testLooksLikeEmailTellsASignInAddressFromAName`,
`testOwnerNameFromEmailAnAddressBecomesAName`, `testCoerceItemAdoptsALegacyOwnerNameButNeverTheSyncAddress`,
`testCoerceItemKeepsAPhaseThisDeviceDoesNotKnow`, `testTheReservedSyncKeysAreNeverKeptOrWritten`,
`testAnItemRoundTripsThroughJSONWithEveryEntryAndResolveField`, `testDecodingIsCoercionAndNeverThrows`,
`testNewItemFromARawPartialLaysItOverTheDefaultsAsTheJSSpreadDoes`, `testCoerceItemFallsBackToTheLivePhaseListsDefault`.

**Traps and history.** 🪤 `owner` is reserved by sync — never name a field `owner` or `realmId`
(docs/store.md rule 7). 🪤 Conditions and phases are editable and synced, so an unknown id is kept, never
"corrected" (a whitelist would silently retag the other device's choice).

---

## The library's operations on things (PackingLibrary/Library.swift, SettingsLists.swift, ThingFollows.swift)

**Purpose and origin.** The relational shape is the web app's (v108+): ONE catalogue item per physical thing
(`Library.items`), MANY memberships (`Library.memberships`), templates without items of their own
(`Library.templates`). A template is resolved on demand (`resolved`, `resolvedTemplate(id:)`,
`resolvedTemplates()` — the latter A–Z by `jsLocaleCompare`). Things on no template exist in their own right
(web app v175/v176; `thingsOnNoList()`).

**Behaviour, function by function.**

| Function | What it does, exactly |
|---|---|
| `thingRows() -> [(item, templates)]` | Every item (bags and "not in use" ones included), sorted A–Z by `jsLocaleCompare(…, sensitivity: .base)` (locale-aware, ignoring case and accents), each with the shown names of the templates it has a membership on, in `templates` order, each name once. The bag list reads "Bags" (`shownName`). `[]` = on no template. |
| `addThing(name:) -> Item?` | Trims (`jsTrim`). Refused (nil) when blank or when any item already has that name by `normName` (trimmed, lower-cased, runs of whitespace collapsed). Otherwise builds `catalogItemFromResolved(newItem(name:))` with a fresh id and appends it — on no template. Defaults therefore: category "Comfort & misc", container "Carry-on / hand luggage", phase "week" (kept even when his own timeline has no "week" step, because `coerceItem` keeps any non-empty phase). |
| `renameThing(id:to:) -> Bool` | Trims. Refused when blank, when the id is unknown, or when ANOTHER item already has that name by `normName` (renaming to a different capitalisation of its own name is allowed). If the thing is a bag and the name changed, `renameBagEverywhere(from:to:)` carries the new name through every field that names it (see Bags). Then `followThing(id:)`. Past trips keep the old name (a trip line is a copy), except trips still ahead (see `followThing`). |
| `updateThing(id:_ apply:) -> Bool` | Applies the closure to a copy of the catalogue item, stores `coerceItem(copy)`, then `followThing(id:)`. False for an unknown id. |
| `setOnTemplate(itemId:templateId:on:) -> Bool` | False unless both the item and the template exist. `on` and already on → true, nothing changes ("asking twice changes nothing"). `on` → a new membership (`newMembership`) with `order` = the template's highest order + 1 (or 0) — the bottom of the template. `off` → removes EVERY membership of that thing on that template; the thing stays. Does NOT call `followThing`. |
| `deleteThing(id:evenABag:) -> Bool` | False for an unknown id, and false for a bag unless `evenABag` (a bag goes through `deleteBag`, which asks where its things go). Removes every membership of the thing, removes its id from every kit's `itemIds`, removes the item. Trip lines are untouched (past trips keep their lines); to-dos and buy lines tied to it keep their `itemName`. |
| `listsOf(itemId:) -> [String]` | The shown names (bag list = "Bags") of the templates the thing is on, in `templates` order. |
| `setStorage(id:place:) -> Bool` | Stores the trimmed place. ("" = not said.) No `followThing`. Called by NO screen (only `ThingsTests`); every place the app sets goes through `updateThing` (thing page) or `setPlace` (a trip's Set place). |
| `thingsOnNoList()` | Items with no membership at all, each `resolveItemAlone`d. |
| `ownerChoices() -> [String]` | What "Whose it is" offers: `owners()` (his Settings → Your choices owners list, A–Z via `namesFromRows`) followed by every trimmed non-empty `ownedBy` of every item, sorted by `jsLocaleCompare`, keeping each name once by `normName` (first spelling met wins). Nobody named anywhere → []. |
| `owners()` | His owners list only (shared rows kind "owners"), A–Z. |
| `storagePlaces()` | His places list (kind "places", in his order) or, when he has none, `DEFAULT_STORAGE_LOCATIONS` (12, below). |
| `people()` | His packers roster (kind "people"); with none, the packers his things name (0.62); else the two factory packers `DEFAULT_PEOPLE` (`SharedRows.swift`; the invented Kim and Robin since 0.62). |
| `conditions()` | His conditions (kind "conditions") or `DEFAULT_ITEM_CONDITIONS`. |
| `conditionId(for:)` / `conditionLabel(_:)` (ThingConditions.swift, 0.62) | What a stored condition means: its id when it IS one of his ids; else the id of the condition whose LABEL it is (by `normName` — how the table stored it before 0.62); else nil (an unknown id is kept, never "corrected"). `conditionLabel` = that condition's label, or the stored text itself. |
| `repairConditionLabels() -> Int` (0.62) | Every thing whose condition is no id of his but IS one of his labels gets that condition's id; nothing else is touched (idempotent, the same answer on every device). `LibraryModel.reload()` runs it through `change` after every read of the store, so a repaired thing is written once. |
| `templatesForThings()` (Bags.swift, 0.62) | Every template but his bag list: the templates a thing's page and the table put a thing on or take it off. |
| `bagNames()` (Bags.swift, 0.62; 0.64) | His bags — the names on Your bags (`bags()`), trimmed, in that list's order, each once (`normName`) — and nothing else; `CONTAINERS` (the 17 built-in names) only while he has no bag of his own. Until 0.64 the built-in names always came first, then his own (his word, 6 Oct 2026: "No Triathlon bag in the Bag List … why does it not disappear?"; "Carry-on luggage is renamed to Hand Luggage but is still 'Carry-on / hand luggage' in the list"). The one answer for the thing page's "Usually packed in", a template row's bag, the table's "Packed in" and Change all. `ThingsAndCareFixesTests.testTheBagsOfferedAreHisOwnAndOnlyHis`, UI `testAThingIsOfferedOnlyHisOwnBags`. |
| `usesOf(kind)` | How many items name each place / owner / packer / condition / phase (by `normName`) — and, for a phase, the trips and templates that hold it, counted apart (a `ChoiceUse`, 0.62) — so Settings can refuse to remove one in use and say why. |
| `followThing(id:today:) -> Int` | His decision on test I.7 (1 Oct 2026, release 0.45): a change to a thing reaches trips still ahead — status not "done", not reviewed, and either no start date or an end date (or the start, when there is no end) ≥ today — and on them only lines of that thing (`sourceItemId == id`) that are not ticked, not custom and not edited on the trip. Each such line is rebuilt as a new trip would build it (`buildTotalEntries` over the resolved templates, so a template's own bag still wins; the fresh line from the same `sourceListId` first), keeping its id, tick, set-aside, `used` and its own `extra` marks (way home, used up, maintenance note — 0.62) — the line's other data are the fresh line's. Without `today` it uses `Library.localToday()`, the device's own date (0.62; it was the UTC date); `updateThing` and `renameThing` never pass one. Returns the number of lines changed. |

**Data.** Items → `items` records; memberships → `memberships` records (parent = template id); kits → `kits`
records; shared rows (owners/places/people/conditions) → `shared` records (`places:garage`-style keys).

**Tests.** `CreateTripTests.swift`: `ThingsTests.testYourThingsListsEverythingAndARenameReachesEveryList`
(A–Z rows; `addThing(" Sit mat ")` → "Sit mat" on no template; "sit MAT" refused; rename reaches both
templates; an OVER trip keeps the old name; rename onto another thing's name and to "  " refused;
`setStorage(" Hall closet ")` stores it trimmed); `ThingEditingTests.testWhatTheThingKnowsReachesEveryListItIsOn`
(category, owner, condition, weight, phase reach every template; a template's own bag exception stays);
`ThingEditingTests.testAThingIsPutOnAListAndTakenOff` (on twice = one membership; off keeps the thing; unknown
template refused); `LibraryTests.testTakingAThingOffItsLastListKeepsTheThing`;
`BagEditsTests.testAThingIsDeletedButABagIsNotDeletedAsAThing` (off every list and kit; a bag refused; unknown
id refused); `SettingsListsTests.testEachOwnerIsOfferedOnce` (40 things sharing three names → each once, the
list's own A–Z then one not on the list; empty library → []); `ThingFollowsTests`:
`testAChangeToAThingReachesOnlyWhatIsStillUndecided`, `testARenameAndAnEditedOrSetAsideLineAreHandledRightly`,
`testABagChosenForOneTemplateStillWins`; `HealthTests.testThingsOnNoListAreNotAWorry`.

Model tests of the 0.62 additions (`ThingsAndCareFixesTests`): `testTheBagNamesOfferedIncludeHisOwnBags`,
`testHisBagListIsNotATemplateAThingIsTickedOnto`, `testAConditionStoredAsItsLabelIsRepairedToItsId` (a label →
its id; an id and an unknown value untouched; a second run changes nothing; then To buy offers it and Your
choices counts it), `testHisOwnConditionIsRepairedByItsOwnLabel`. UI `testAConditionStoredTheOldWayIsRepairedOnLoad`
(`-uiTestingOldConditions`: the sample with the Goggles' condition stored as "Needs replacing" — To buy offers them).

The notes a template keeps for a thing (0.62, `RowNotesTests`): `testATemplatesOwnNoteForAThingIsListed` (trimmed;
a row without a note of its own is not listed), `testANoteTheThingAlreadySaysIsNotRepeated`,
`testEveryTemplateIsListedInItsOrderAndOneNoteOnce` (Hiking before Swim; the thing twice on Hiking with one note →
once; an unknown thing → []). UI `testAThingsPageShowsTheNotesItsTemplatesKeep` (a note typed on the Swim
template's Goggles row shows on the Goggles page as "Note on the Swim template: Rinse after the sea" (until 0.88 "On the Swim template: …"), and is not put in
the thing's own note).

**Not covered by a test.** `setOnTemplate` order placement (bottom of the template); `deleteThing` leaving
to-dos/buy lines that name the thing; `renameThing` to a different capitalisation of its own name.
(`followThing`'s local day is pinned by `ThingFollowsTests.testStillAheadGoesByTheDayWhereHeIs`, 0.62.)

---

## Fixed vocabularies used here (PackingCore/Vocabulary.swift)

| Constant | Value |
|---|---|
| `CATEGORIES` ("Kind of thing", 12, in this order) | Clothing, Adventure clothing, Footwear, Sport gear, Food & drink, Toiletries, Pharmacy / meds, Electronics, Documents & money, Charging, Comfort & misc, Reminders. `CATEGORY_DEFAULT` = "Comfort & misc". |
| `CONTAINERS` (17 built-in bag names, in this order) | Toiletry bag, Carry-on / hand luggage, Checked luggage, Hiking backpack, Climbing backpack, Golf bag, Triathlon bag, Swim bag, Duffel bag, Day pack, a branded backpack, Tech pouch, Electronics bag, Cool box, Handbag, RV storage box, Other. (Exact strings in the file.) |
| `CONTAINER_ROLE` / `CONTAINER_LIST_NAME` | "container" / "Containers" — the stored role and name of his bag list; shown as "Bags". |
| `CONTAINER_LIMITS_KG` | Built-in airline ceilings: "Carry-on / hand luggage" 8, "Checked luggage" 23, "Day pack" 8, and the branded backpack 8. A bag's own `maxKg` > 0 overrides (`containerLimits`). |
| `DEFAULT_STORAGE_LOCATIONS` (12) | Bedroom wardrobe, Chest of drawers, Hall closet, Bathroom cabinet, Kitchen cupboard, Garage, Loft / attic, Basement / cellar, Utility room, Storage box, Car boot, RV / camper. |
| `WEATHER_CONDITIONS` | rain "Rain", cold "Cold", hot "Heat", wind "Wind", snow "Snow". |
| `SEASONS`, `TRANSPORTS`, `CONTEXTS`, `CATERING` | Summer, Winter · Car, Plane, RV · Indoor, Outdoor, Race · self / eatout / mixed (per-template answers, not this area). |
| `CHARGE_TYPES` | "" Unspecified, usb-c, usb-a, micro-usb, lightning, special, mains (labels and short labels in the file). Not offered natively. |
| `RETIRE_REASONS` | sold, broken, destroyed, replaced, lost, other. Not offered natively. |
| `CURRENCIES` | SEK, EUR, USD, GBP, CHF, NOK, DKK. Not offered natively. |
| `GROUPS`, `ACTIVITY_ORDER`, `TEMPLATE_DEFAULT_EMOJI`, `TEMPLATE_COLORS` | Template-area vocabularies (not this area). |

**Tests.** `VocabularyTests`: `testTheDefaultCategoryIsOneOfTheCategories`, `testNoContainerIsListedTwice`.

---

## Item conditions (PackingCore/ItemConditions.swift)

**Purpose.** A wear rating, EDITABLE in Settings → Your choices. Factory list `DEFAULT_ITEM_CONDITIONS`:
`new` "New" (no badge), `good` "Good", `worn` "Worn" (tone `warn`), `retire` "Needs replacing" (tone
`danger`, `replace: true`). `CONDITION_TONES`: "" No badge, warn Amber badge, danger Red badge.

**Behaviour.** `ITEM_CONDITIONS` / `ITEM_CONDITION_IDS` are module-level live state, replaced only by
`setItemConditions` (called at load from his shared rows, and by `Library.setConditions`). `coerceCondition`:
id trimmed ≤ 40 units, label trimmed ≤ 60, unknown tone → "", `replace` truthy. `setItemConditions` drops rows
with no id, no label or a repeated id; an empty result falls back to the factory four. `newCondition(label,
taken)` makes an id from the label (`jsSlug`), "cond-<base36 time>" when the label is all punctuation, and
appends "-2", "-3"… on a clash. `itemCondition(id)` matches **by id only**; `itemConditionLabel(id)` = its label,
or the raw value when unknown ("" → ""); `conditionTone`; `conditionReplaces(id)` = the condition's `replace`
flag (drives the buy list's "Needs replacing").

**Natively used:** `ITEM_CONDITIONS` (thing page pills), `conditions()` (table answers: the id stored, the label
shown), `conditionReplaces` (buy suggestions). `conditionTone` and `itemConditionLabel` are used by no native
screen — there is no condition badge anywhere in the native app.

**Tests.** `ItemConditionsTests`: `testItemConditionLabelEveryConditionHasALabelUnratedHasNone`,
`testCoerceConditionTrimsBoundsAndRejectsAnUnknownTone`, `testNewConditionMakesAReadableIdAndNeverCollides`,
`testSetItemConditionsReplacesTheLiveListAndItsIds`, `testSetItemConditionsDropsUnusableRowsAndNeverLeavesTheAppWithNone`,
`testConditionReplacesAndToneFollowTheFlagNotTheId`.

---

## People and Places (PackingCore/People.swift, Places.swift)

**People** is the *Packers* roster ("who packs what"; the stored kind stays `people` since web v120).
`Person {id, name, color}`; `coercePerson` trims the name, a non-hex colour → `PERSON_COLORS[0]`, a missing id
is made. `PERSON_COLORS` = 8 hex colours. `personColor(name, people)` = the roster's colour by `normName`, else a
hash of the normalised name's UTF-16 units (`h = h*31 + unit`, UInt32 wrap) modulo 8; "" for a blank name.
`assignedPeople(entries)` = distinct `packer` names, first-seen order, case-folded. `groupByPacker(entries,
order)` = blocks in roster order, then names not on the roster A–Z, the unassigned remainder ("") always last;
entry order kept inside a block. In this area only `Library.people()` is used: its names are the table's
"Packed by" answers. `personColor`, `assignedPeople`, `groupByPacker` are used by no native screen.
Tests: `PeopleTests` (`testCoercePersonTrimsNameValidatesColourEnsuresId`,
`testPersonColorRosterColourWhenKnownStableHashOtherwiseBlankForEmpty`,
`testAssignedPeopleDistinctPackerNamesFirstSeenOrderCaseFolded`,
`testGroupByPackerRosterOrderFirstStraysAZUnassignedAlwaysLast`, `testGroupByPackerEntryOrderIsPreservedInsideABlock`,
`testGroupByPackerNobodyAssignedIsOneUnassignedBlockAndNothingIsDropped`, `testPersonColorHashMatchesTheJSAnswer`,
`testNewPersonThreeFormsAndTheJSONRoundTrip`).

**Places** is NOT about where things are kept at home (that is `storage` and `storagePlaces()`); it is the world
map's model: `eventCoords` (forecast coordinates first, then the cached `geo` fix; the label falls back to the
destination), `eventsNeedingCoords`, `placeKey` (`n:<normName label>` or `c:<lat 1 dp>,<lon 1 dp>`),
`placesVisited` (one pin per place, events in `sortEventsForList` order), `tripPath` (dated trips with
coordinates, oldest first, start dates compared as strings), `mostVisited` (nil unless some pin has ≥ 2
visits). Used by `PackingLibrary/WorldMap.swift` and the map screen (another area). Tests: `PlacesTests` (10
tests, names in the file).

---

## A place's code and its label — "Tap the garage, see the garage" (0.69)

**Purpose and origin.** Stop A of his idea plan (7 Oct 2026, idea 1, his verdict "Yes · fantastic"): a small
label on the wardrobe, one in the garage, one on the bathroom cabinet; the iPhone, pointed at the garage's, opens
the trip on what to take from the garage. Planned with NFC stickers; the same day he said "let's skip the NFC",
so a place is reached by a square code on a printed label instead, read by the iPhone's own Camera. His label
printer is a Brother P-touch CUBE (PT-P300BT, 180 dots to the inch) on 12 mm TZe tape (about 9 mm — 64 dots —
printable); he prints from Brother's "P-touch Design&Print 2" app, mostly on the iPhone, which takes a picture
from Photos or Files.

**The place's code** (`PackingLibrary/PlaceLinks.swift`). Every storage place gets a short code: 3 base-36
characters (0–9, A–Z), kept in the library's facts as ONE meta record per code, `placeCode:<CODE>` → the place's
name (spec 01 §1.11). Rules:
- `placeCode(for:)` — the place's code, or the one it WILL get: the codes are looked up by the place's choice key
  (`choiceKey`: trimmed, lower-cased, spaces collapsed, cut at 60), first A–Z when two name it; else FNV-1a (32-bit)
  of the choice key modulo 46 656, written in base 36 with three digits, moved on by one past any code already in
  the map (removed places' included). The same name gives the same code on every device, so two devices that give
  the Garage its code at the same moment give the same one.
- `givePlaceCode(_:)` — stores it (only when missing; nothing changes for a place that has one). Called when a
  place's page opens and by "Labels for P-touch, all places" — through `PlaceLabels.keepCodes`, which does nothing
  on a device whose library `isEmpty` (a fact stored there would shut the first-run doors); the label then shows the
  code the place will get.
- A rename in Your choices (`renameChoice("places", …)` → `notePlaceRenamed`): every code naming the old name names
  the new one — a label printed before the rename opens the renamed place.
- A removed place keeps its code (the record stays): a code is never given to another place. Its link then opens
  "This label's place is no longer in Your choices…".
- `place(forCode:)` — the code's place as his list spells it today (`placeNamed`: by choice key on
  `storagePlaces()`, else the spelling of the first thing whose `storage` has that key); nil for a code never given
  or whose place is gone.
- Backup and restore carry the codes (`placeCodes` key, spec 01 §10 and §9 step 3a).

**The link** (`PlaceLink`). `AMSPACKING://P/<CODE>` — 18 characters, all in the QR code's alphanumeric set
(capitals, digits, ":" and "/"), so the code is the smallest QR size (version 1, 21 × 21 squares) at error
correction M (which holds 20 such characters; a 4-character code still fits — `PlaceLinksTests`). The scheme
`amspacking` is registered for the app (project.yml → Info.plist `CFBundleURLTypes`, name
`com.schabbauer.AMSPacking.place`, role Viewer) on the iPhone and the Mac; schemes are case-insensitive, and
`PlaceLink.code(in:)` accepts any case of scheme, host (`p`) and code, exactly one path part of 2–4 characters.
Anything else is not a place's link and is ignored.

**What a code opens** (`Library.placeVisit(today:)`, decided as it opens):
1. **Back from a trip** — a trip not reviewed, dated, that began BEFORE today and whose last day (its start when it
   has no end) was no longer ago than yesterday, with lines that came along (`homeLines` not empty): the latest
   such trip → the place's page with what goes back there (`goingBack(tripId:to:)` = `homeLines` less used up,
   kept at the place by choice key, in the trip's order).
2. **A trip being packed** — a trip not reviewed, dated, starting today or within the packing window
   (`packingWindowDays()` = the largest lead days of his non-task "When" steps, at least 1 — 7 with the factory
   steps, "≥1 week ahead"): the soonest such trip → the trip itself, opened on that place (spec 03, "Opened on a
   place").
3. Otherwise → the place's page with everything kept there (`thingsKept(at:)`, A–Z).
A code nothing knows → the place's page saying so.

**How a code arrives.** The iPhone's Camera reads the label and offers the link; iOS opens the app with it.
`RootView.onOpenURL` → `LibraryModel.open(url)` → `placeToOpen = code` → the frame switches to Home
(`onChange(of: placeToOpen)`) → `HomeScreen` clears it and, with `PlaceOpening.of(code:in:today:)`, either opens
the trip (`openedPlace` + `opened`) or `placeShown` (the place's page) — through `whenFree`, which first closes any
of Home's own windows (Search, Grab Lists, a trip, a grab list, the grab menu, a place's page). The Mac takes the
same link. `PlaceOpening` (where a link leads: `place`, `known`, `visit`, `byCode`, `packingTrip`) is the model's
since 0.73 (`PackingLibrary/PlaceLinks.swift`; it was in `PlaceScreen.swift`).

**Pack by voice from a code** (iPhone, 0.71; spec 07 part 10). When the code opens a trip being packed, the walk
starts there by itself: `whenFree` keeps `PlaceOpening.voiceStart` (that trip, the place as his list spells it)
with the trip it opens, and Home's trip window, once it is up, asks `VoiceStarts.shared.startVoiceAt` — never
earlier, or a trip window on its way out (Home's own, or the Trips tab's) takes the request and loses it (0.71–0.72);
its Sorting row takes it, unless "Start Pack by voice when a place code opens a trip" (`voice-autostart`, on the panel, on by default) is
off or a walk is running. Nothing starts for what goes back there, everything kept there, an unknown label, or
**Open** on the place's page (not a code). The Mac has no Pack by voice.

**The place's page** (`PlaceScreen`, in `Screens/PlaceScreen.swift`; a sheet, container `place-detail`; Mac
minimum 460 × 480):
- Header (padding 16): the place's name (Title 3 bold, ink, two lines at most; "A place" for an unknown code; id
  `place-title`), **Done** (`HeaderButtonStyle`, filled: green for the way home, Care orange otherwise; Escape too;
  id `place-done`).
- One line (Subheadline, muted, 8 under it; id `place-says`):
  - back from a trip: "Back from “<trip>”: nothing goes back here." / "1 thing goes back here." / "<n> things go
    back here.";
  - otherwise: "Everything kept here: 1 thing." / "… <n> things." — or, with none, "Nothing is kept here yet. A
    thing's place is set on its page, under Kept at home.";
  - an unknown code: "This label's place is no longer in Your choices. Print a new label from the place's page
    there."
- The lines (`place-line-<n>`): a plain button as tall as its words (`Metrics.line`, a hair of padding, a
  hairline under it): the name (Body, ink, two lines), how many (the trip line's count, `PackLine.count`; Subheadline
  semibold monospaced, muted) and the bag (Footnote muted, one line, at most 150 wide) — on the way home the line's
  bag or "Not in a bag", for a kept thing its usual bag. A tap opens the thing's page (`ThingEditor`; on the way
  home the thing behind the line, `thingBehind`, when there is one).

**The place's own page in Your choices** (`PlaceCodeSheet`, container `place-code-detail`; Mac minimum 460 ×
600) — opened by the square beside a place (spec 06 §2):
- Header: the place's name (`place-code-title`) and **Done** (filled (Home blue `AppSection.settingsMain` since 0.133 — slate until then, which read as grey); Escape; `place-code-done`).
- "Print its label and stick it where these things are kept. Point the iPhone's Camera at the square and tap the
  link that appears: the app opens on this place." (Subheadline, ink 85 %.)
- The code, large (`place-code`): `PlaceLabel.codeImage` (10 pixels a square, 4 squares of white round it) shown
  200 × 200, never smoothed, black on white in both modes, radius 10, hairline.
- "Label for P-touch, 12 mm tape" (Subheadline semibold) and the label as it prints (`place-label`): the PNG's
  picture at ¾ point a dot (64 dots → 48 points tall), never smoothed, on a white card (padding 8 × 10, radius 6,
  hairline).
- The main button, full colour (Home blue since 0.133, `AppSection.settingsMain` — Settings slate until then, `Metrics.row` tall, radius 12): iPhone — **Label for P-touch**
  (`place-label-share`), a Share of the PNG file ("<place> label.png", written to the app's temporary folder
  `Place labels` as the page opens): Save Image puts it in Photos, where Brother's app picks it up, or Save to
  Files. Mac — **Label for P-touch…** (`place-label-save`), a Save window for "<place> label.png"; under it "Saved:
  <file>" or "Not saved." (`place-label-saved`).
- "In Brother's app, add it as a picture, 12 mm tape." (Footnote muted.)
- **Open <place>** (`WideButtonLabel`, slate, chevron; `place-code-open`): what the code would open now — the trip
  on its place, or the place's page — as a sheet over this one. This is how the Mac (no Camera) sees a place's list.
- "What it opens: a trip you are packing, with only what to take from here; back from a trip, what goes back here;
  otherwise everything kept here." (Footnote muted; `place-code-hint`.)
- As it opens: `PlaceLabels.keepCodes([place])` (the code is kept), then the label file is written.

**The label** (`PackingLibrary/PlaceLabel.swift`). A PNG, 8-bit grey, black on white, `PlaceLabel.height` = **64**
dots tall (12 mm TZe tape's printable height on the P-touch CUBE), marked **180** dots to the inch (`dpi`) so an app
that reads it places it at 9 mm:
- The square code from Core Image's QR generator at correction **M** (`correction`), read one dot per square
  (`squares(_:)`, the generator's one-square margin dropped) and drawn square by square at
  `dotsPerSquare(21)` = 64 / 21 = **3** whole dots a square — 63 dots, 8.8 mm — never scaled smooth: no
  anti-aliasing, no interpolation anywhere, so every dot is black or white.
- Left of it two squares of white (`quiet` = 2, 6 dots); above and below, the tape's own unprinted edge is the code's
  quiet margin (the 63-dot code sits at the top of the 64 dots, the spare dot below).
- Three squares (9 dots) on, the place's name: Helvetica Neue Condensed Bold (else Avenir Next Condensed Bold, else
  the system's bold) at 0.62 × 64 ≈ 40 dots, its capitals centred on the tape, drawn without anti-aliasing; then
  6 dots of white. The label is as long as the name needs.
- `fileName`: "<place> label.png", a "/" or ":" in the name becoming "-".

**Tests.** Model `PlaceLinksTests` (`testALinkCarriesThePlacesCodeInCapitals`,
`testEachPlaceGetsAShortCodeThatIsKeptAndTheSameEverywhere`, `testACodeIsNeverGivenToAnotherPlace`,
`testACodeSurvivesABackupAndRestore`, `testALabelPrintedBeforeARenameStillFindsThePlace`,
`testAPlaceIsFoundAsTheListSpellsItOrAsThingsSayIt`, `testThePackingWindowIsTheEarliestPackingStep`,
`testATripBeingPackedOpensOnItsPlace`, `testTheSoonestTripIsTheOneBeingPacked`,
`testBackFromATripShowsWhatGoesBackThere`, `testComingHomeComesBeforeTheNextTripsPacking`,
`testATripWithoutDatesNeverOpens`, `testEverythingKeptThereIsAToZ`,
`testAPlacesCodeStartsPackByVoiceOnlyOnTheTripBeingPacked` — 0.73); `PlaceLabelTests`
(`testTheLabelReadsBackAsThePlacesLink` — the PNG, as it is, read by Core Image's QR reader, gives exactly
"AMSPACKING://P/G4R"; `testTheLabelIsAsTallAsTheTapePrintsAndMarked180Dots`;
`testTheCodeIsTheSmallestSizeInWholeDots` — 21 squares, 3 dots each, every dot black or white, each 3 × 3 block
one colour and equal to the code's square, 6 white dots to its left; `testTheFileIsNamedAfterThePlace`). UI
`testAPlacesCodeOpensTheTripBeingPackedOnItsLines`, `testAPlacesCodeShowsWhatGoesBackAfterATrip` (the link handed
to the app with `XCUIApplication.open`, as the Camera does — 🪤 on the iPhone simulator that LAUNCHES the app afresh
(seen 12 Oct 2026), so it cannot play a link reaching a running app: `-uiTestingOpenOnReturn` does that), `testAPlacesCodeShowsEverythingKeptThereWhenNoTripIsBeingPacked`
(lower-case link; a thing opens; an unknown code says so), `testEachPlaceHasACodeToPrintAndOpen` (spec 06 §2),
`testAPlacesCodeStartsPackByVoiceWithItsTripAlreadyOpen` (iPhone, 0.73 — the link handed to the running app with
its trip on screen — from Trips, then as Home's own window — starts Pack by voice at the Garage; switched off, it
does not; spec 07 part 10).

**Not covered by a test.** The Camera itself (no simulator has one) and Brother's app; the Mac's Save windows (no
test can drive them); the labels' look on real tape.

**Traps and history.** 🪤 Lower case would cost a size: "amspacking://p/g4r" is not in the QR alphanumeric set,
so Core Image codes it as bytes and needs version 2 (25 squares, 2 dots each at 64 dots) — measured 7 Oct 2026; the
link is in capitals for that reason alone. 🪤 Background NFC reading would only have opened the app through a
universal link (an https link on a domain of his with an apple-app-site-association file) — Apple does not hand a
custom scheme to it; moot since he chose labels. 🪤 Not verified on his iPhone yet: that the Camera offers "Open in
Packing" for the capital-letter link (schemes are case-insensitive by the standard).

---

## The catalogue write path and catalogue rows (PackingCore/Catalogue.swift, CatalogRows.swift)

**Catalogue.swift** keeps the rule "a value is either the ITEM's default, the TEMPLATE's default, or one
MEMBERSHIP's exception" (three web-app data bugs were a producer writing to the wrong one). In this area it
matters through:
- `catalogItemFromResolved(it)` — used by `addThing`, `saveTemplate`, `saveReview`: a new catalogue item from a
  resolved row; every field of `INTRINSIC_FIELDS` comes along, container and phase become the item's DEFAULTS
  (via `_defContainer`/`_defPhase` when present), contextual fields do not, and it gets a new id.
- `applyIntrinsic(cat, it)` — pushes a resolved row's intrinsic fields onto the catalogue item; an `undefined`
  (absent) field is left alone; a link (`_link`) carries no intrinsic field but its name.
- `containerOverrideFor(effective, tplDefault, itemDefault)` — an exception is stored only when the fallback
  chain (template default, else item default) does not already land on the wanted bag.
- `INTRINSIC_FIELDS` (Memberships.swift): name, swedish, category, charging, chargeType, liquid, restricted,
  perNight, consumable, shortList, weight, storage, packer, sub, photos, thumb, maintenance, stats, color, size,
  manufacturer, model, ownedBy, acquired, price, currency, purchaseLink, expiry, condition, retired,
  retiredReason, keep, serial, qtyOwned, warranty, capacityL, maxKg. `CONTEXTUAL_FIELDS`: seasons, contexts,
  transports, catering, weather, kit, qty, note, itemType. `DEFAULT_FIELDS`: container ⇐ `_defContainer`,
  phase ⇐ `_defPhase`.
- `buildCatalog` / `buildCatalogItem` (merge same-named copies: text by majority, booleans "true if any",
  numbers first positive, the richest stats), `linkFromResolved`, `mapSectionAcrossTemplates`,
  `planContainerMigration`, `containerDefaultsFrom`, `itemFromEntry`, `membershipFromResolved`,
  `membershipFromCopy` — the importer and template saving use some; `linkFromResolved`,
  `mapSectionAcrossTemplates`, `planContainerMigration`, `itemFromEntry` are used by no native code (ported for
  parity).

Tests: `CatalogueTests` (48 tests; e.g. `testApplyIntrinsicAnAbsentFieldIsLeftAloneAnEmptyOneStillClears`,
`testCatalogItemFromResolvedTakesItsOwnContainerAndPhaseAsDefaults`, `testEveryIntrinsicFieldSurvivesARebuildAndSoDoesTheId`,
`testContainerOverrideForAnExceptionIsOnlyKeptWhenTheFallbackMisses`, `testAPerListExceptionSurvivesAnEditToTheSharedDefault`).

**CatalogRows.swift** — the web app's "database overview": `catalogRows(lists, catalog)` (one row per item id,
or `name:<normName>` for an id-less item, gathering every template; things on no template folded in; A–Z
ignoring case), `dupeKey` (normalised name, punctuation → space, words longer than 3 UTF-16 units ending in "s"
but not "ss" lose the "s", spaces removed), `duplicateGroups` (2+ rows sharing a dupeKey; `exact` when all share
one normalised name; sorted by first row's name), `duplicateIds`, and `totalListRows` (flat Phase / Container /
Item / Qty / Packed "yes" / Note rows in timeline → container order). **None of these is used by a native
screen** (the native table is built on `Library.items` directly; Excel export lives elsewhere). Tests:
`CatalogRowsTests` (8 tests: `testCatalogRowsOneLinePerCatalogItemGatheringAllItsTemplates`,
`testDupeKeyCollapsesSpacingAndPluralsForProbableDuplicates`, `testDuplicateGroupsAndIdsSurfaceLookAlikeItems`,
`testDupeKeyWorksOnCodePointsAsTheJSRegexDoes`, `testCatalogRowsFoldsInThingsOnNoListAndSortsByNameIgnoringCase`,
`testDuplicateGroupsAreSortedByTheirFirstRowAndIdsKeepInsertionOrder`, `testTotalListRowsFlatRowsCarryPhaseContainerItem`,
`testTotalListRowsGoTimelineThenContainerOrder`).

---

## The Care tab (App/Sources/Screens/CareScreen.swift)

**Purpose and origin.** "Care: everything with a care schedule or care notes, what needs doing first at the
top." Overdue and Due soon stay open (what you act on); a service months away folds away. First built in 0.2
(22 Sep 2026); the dashboard 0.8; the table door 0.9; Bags 0.17; the calendar 0.18; Bags as a page 0.26;
headings in capitals 0.40 ("The heavy end" → "Heaviest things").

**How it is reached and left.** The tab bar's Care tab (`tab-care`). It is a tab, not a sheet: it is left by
choosing another tab. Everything else in this document except To do opens FROM here as sheets (or, for the
table on the Mac, a window).

**What is on screen, top to bottom** (one `KeyboardAwayScroll` holding a `LazyVStack`, 16 pt side padding):

1. **Heading** — the shared tab header `ScreenHeader` (spec 06, "The tab header"; 0.67), 2 pt bottom padding; on
   the Mac pinned in the window's title bar strip, after the window buttons.
   "Care" (Title 2 bold, care orange, id `care-heading`) and, on the SAME centre line at the right, the
   magnifier (`search-open`) opening the global search as a sheet; under that line the kit line (Subheadline,
   muted, id `care-line`) = `CareScreen.line(stats)`: "`N` thing(s) · `<weight>` · `W` looked after" — the
   weight part only when the total is > 0, written by `KitDashboard.kilos` ("240 g" under 1000 g, else
   "2.4 kg"). Until 0.67 the row was aligned on the title's baseline with 14 pt above, and the magnifier stood
   10 pt higher than "Care" (his note on 0.63, "Overall, icons are not aligned"); checked by
   `testEveryTabsHeaderIsOnOneCentreLine`.
2. **"Your things" door** (`care-things`): a card (radius 12, card colour, 1 pt line border, min height 52):
   "Your things" (18 bold ink), the number of ALL items `library.items.count` (16 bold muted, monospaced), a
   chevron. Opens Your things with an empty search. The door counts what Your things lists — every thing,
   bags and "not in use" ones included — while the line above and the kit's "things" count only things in use
   (decided in the 0.62 spec pass: each number counts what its own screen shows; "not in use" comes only from
   the web app).
3. **"Bags" door** (`care-bags`): "Bags" (17 bold) + the number of bags (15 heavy muted) over "How much each may
   carry, and what goes in it" (13 medium muted, one line). Opens Your bags.
4. **"All your things · table" door** (`care-table`): "All your things · table" (17 bold) over "Weight and where
   each one lives, filled in row by row" (13 medium muted). Opens the table (a sheet on the iPhone, its own
   window on the Mac — `openWindow(id: "things-table")`).
5. **Summary** (`care-summary`, 17 heavy): `CareScreen.summary(rows:overdue:soon:)` — "Nothing has a care
   schedule yet." when there are no care rows at all; "All up to date" when none is overdue or due soon;
   otherwise "N overdue · M due soon" (each part only when > 0). Colour: red (actions) when anything is
   overdue, orange (care) when only due soon, green (events) otherwise.
6. **List / Calendar switch**: two capsules "List" (`care-view-list`) and "Calendar" (`care-view-calendar`), 14
   bold, padding 14, min height 32; the chosen one is filled orange with white words and carries the selected
   trait; the other is muted words on the card colour with a 1 pt line. The
   choice is remembered on this device (`@AppStorage("ams.care.view")`, "list" default, or "calendar").
7. **List view** (when "list"): the non-empty sections of `careSections(rows)`, in this order — OVERDUE, DUE
   SOON, UPCOMING, LATER, REFERENCE ONLY (NO SCHEDULE). Each section header is a button (`care-section-<key>`,
   keys `overdue`, `soon`, `upcoming`, `later`, `reference`): the label in CAPITALS (18 heavy, kerning 0.8)
   coloured by state (overdue red, soon orange, others muted), the row count (18 bold muted), and — only for a
   foldable section (Later, Reference) — a chevron (down when open, right when folded). A non-foldable header is
   `.disabled`. Foldable sections start folded; the open set is `@State`, so it resets whenever the Care screen
   is rebuilt (e.g. after switching tabs). Under an open section, one `CareRow` per row (below).
8. **Calendar view** (when "calendar"): `CareCalendarView` (below), 8 pt below the switch.
9. **The kit dashboard** (`KitDashboard`), 18 pt below, LAST: "what needs doing comes first, and the dashboard
   is what he browses afterwards".

**Behaviour.**
- All numbers come from `Library.careRows(today: Today.local)` and `Library.kitStats(today:)`, recomputed on
  every redraw. `careRows` (0.62) = `maintenanceList` over the resolved templates — each named as he sees it,
  his bag list "Bags" — plus a nameless list of the things on NO template (`thingsOnNoList`), with "not in use"
  (retired) things left out. So a thing with a schedule shows whether or not it is packed, and the Care
  summary, the calendar and the dashboard's "need care / due soon" count the same things.
- `care-row-N`: N is the row's position in the flattened order of ALL non-empty sections (folded ones
  included), so a row keeps its number whether or not a section above it is folded.
- "Done today" on a row → `model.change { $0.logCare(itemId: row.item.itemId ?? row.item.id, on: today) }`.
- A tap on a dashboard bar (a heavy thing, a place) opens Your things with the search filled in
  (`ThingsRequest(search:)`).

**Sheets.** Your things (`.sheet(item: $opening)`, carrying the search text as ONE value — a two-state
`sheet(isPresented:)` built its content before the search was set and the search arrived empty); the table
(`.sheet(isPresented: $table)`, iPhone only); the search; Your bags.

**Data.** Reads items (via resolved templates), memberships, templates. Writes only through `logCare` (one
`items` record). AppStorage `ams.care.view` (per device, not synced).

**iPhone vs Mac.** The table door opens a sheet on the iPhone and the `things-table` window on the Mac
(`#if os(macOS)`); everything else is the same. The tab content is limited to a 720-point column on the Mac
(`RootView`).

**Tests.** UI: `testEveryTabOpensItsScreen` (the Care tab opens `screen-care`);
`testCareShowsWhatIsOverdueAndDoneTodayMovesItOn` (sample boots: summary starts "1 overdue";
`care-row-0-done` → "All up to date"; still so after leaving the tab and coming back);
`testCareSaysWhatTheKitAddsUpTo` (heading, care-line contains "things" and "kg"); the care-line count is also
read by `testABagIsRenamedAndDeletedFromItsPage`, `testATripIsDeletedOnlyAfterAsking`,
`testRefineOffersWhatTheReviewsFoundAndKeepAndDropSettleIt`, `testThingsHeOwnsArePickedOntoATemplate`,
`testAListIsRenamedAndAnotherIsDeleted`, `testTheTableSortsAndSaves`. Model: `CareTests` in
`CreateTripTests.swift` (`testAThingOnTwoTemplatesIsOneCareRowAndDoneTodayMovesItOn`).

**Not covered by a test.** Folding Later / Reference; the summary's three colours; the "Nothing has a care
schedule yet." line; the List/Calendar choice surviving a relaunch; a care row's list-name line.

**Traps and history.** 🪤 The dashboard sits LAST also because a lazy list only builds what is near the screen:
placed first, it kept the rows below it from being built at all on the Mac's shorter window. 🪤 One sheet value
(`ThingsRequest`) instead of two states, or the search arrives empty.

### A care row (`CareRow`, in CareScreen.swift)

- Left: the thing's name (17 semibold ink); the "when" line (15 medium, coloured by state, up to 2 lines); the
  templates it is on (`row.listName`, joined ", ", 14 muted, 1 line, only when not empty — his bag list reads
  "Bags"; a thing on no template has none). A thing inside a kit (0.70) adds where it is: "Hiking · inside the
  Camp pouch", or "Inside the Camp pouch" alone (`namingKits`).
- Right, only for a SCHEDULED row: "Done today" (15 bold white on an orange capsule, min height 36), id
  `care-row-N-done`, accessibility label "`<name>` done today".
- The row: 10 pt vertical padding, a 1 pt line under it, id `care-row-N` (contains its children).
- The "when" line (`CareRow.when`): not scheduled → the first line of the care notes, or "Care notes";
  never done → "Never done — due now · every `I` days"; unreadable day count → "Due `<nextDue>` · every `I` days";
  overdue → "Overdue by `D` day(s) · every `I` days"; due today → "Due today · every `I` days"; else
  "Due in `D` day(s) · every `I` days". ("day" when |D| = 1.) The interval is always said in days, never with
  the `MAINTENANCE_INTERVALS` labels.

---

## Care records and their status (PackingCore/Care.swift; Library.careRows / logCare)

**Constants.** `MAINTENANCE_INTERVALS` (the thing page's Care pills since 0.62, 0 shown as "None"): 0 "No schedule (reference only)", 30
"Every month", 90 "Every 3 months", 182 "Every 6 months", 365 "Every year", 730 "Every 2 years".
`MAINTENANCE_SOON_DAYS` = 14. `MAINTENANCE_UPCOMING_DAYS` = 60.

**Date arithmetic.** `addDays(ymd, n)` and `daysBetween(a, b)` work on whole UTC days through `JSDay` (pure
arithmetic, no calendar or time zone); "" / nil when a side is not a date.

**Status (`maintenanceStatus(item, today)`).** nil without a care record. `intervalDays == 0` → state
`reference`, not scheduled, no due date, `days` nil, `neverDone` = no lastDone. Scheduled: next due = TODAY when
never done, else lastDone + interval; `days` = today → next due (negative = overdue); state `overdue` (< 0),
`soon` (0…14), `ok` (> 14). An unreadable date gives `days` nil and is treated as 0 → `soon` (as JS compares
null).

**`hasCare(item)`** = interval ≠ 0, or notes, link, lastDone or log non-empty.

**`maintenanceList(lists, today)`** — the Care list. Walks every RESOLVED template's rows; a row with care and a
status joins the list ONCE per item id (since v165: one jacket on three templates is one row with one record):
the first template met gives `listId` and starts `listNames`; later templates with a non-empty name are
appended once; `listName` = `listNames` joined ", ". An item with no id is never merged. Sort: overdue, soon, ok,
reference; inside a state, the sooner next due first (when both have one and they differ); then the name
(`jsLocaleCompare`).

**`careSections(rows, upcomingDays = 60)`** — five sections in this order: `overdue` "Overdue" (open),
`soon` "Due soon" (open), `upcoming` "Upcoming" (state ok, days ≤ 60, open), `later` "Later" (state ok, days
> 60 or no day count, `fold: true`), `reference` "Reference only (no schedule)" (`fold: true`). Rows keep their
arrival order inside a section; every row lands in exactly one section.

**`logMaintenance(&item, date, note, today)`** — `date` = the given YYYY-MM-DD, or today when not a date;
appends `{date, note}` to the log (re-sorted oldest first) and sets `lastDone = date` EVEN when a later service
is already logged (logging a forgotten old service moves the schedule back — as in JS). Creates the record when
missing. `Library.logCare(itemId:on:note:)` applies it to the catalogue item; false for an unknown id.

**Also ported, unused by native screens:** `maintenanceSummary`, `maintenanceByDate` (the calendar uses its own
`careMonth`).

**Data.** The care record is intrinsic (it describes the physical thing) and lives on the catalogue item; one
`items` record per "Done today".

**Tests.** `CareTests` (PackingCoreTests, 20 tests): `testAddDaysDaysBetweenUTCDateArithmetic`,
`testHasCareOnlyTrueWhenTheRecordHoldsSomething`, `testMaintenanceStatusOverdueSoonOkByNextDueDate`,
`testMaintenanceStatusReferenceOnlyAndNeverDone`, `testMaintenanceListOrdersOverdueSoonOkReference`,
`testMaintenanceSummaryCountsDue`, `testMaintenanceByDateBucketsScheduledItemsOnTheirNextDueDate`,
`testLogMaintenanceRecordsAServiceResetsTheScheduleAppendsHistory`,
`testCareSectionsOverdueAndDueSoonStayOpenFarOffAndReferenceFold`,
`testCareSectionsTheFoldBoundaryAndAMissingDayCountSinksToLater` (60 → Upcoming, 61 → Later, nil → Later),
`testCareSectionsRowsKeepTheOrderTheyArrivedIn`, `testMaintenanceListOneRowPerItemAcrossTemplatesNamingAllOfThem`,
`testMaintenanceListDifferentItemsAreStillSeparateRows`, `testTheConstantsAreTheJSOnes`,
`testDatesAreReadTheWayDateParseReadsThem`, `testADateThatCannotBeReadLandsInSoonWithNoDayCount`,
`testMaintenanceStatusUsesTheInjectedClockWhenNoDayIsGiven`,
`testTheFirstNAMEDTemplateNamesTheRowButTheFirstTemplateKeepsTheListId`,
`testRowsOfOneStateGoSoonestDueFirstThenByName`, `testLogMaintenanceAnOlderServiceMovesLastDoneBackAndANonDateMeansToday`.

**Native editing (0.62).** The thing's page has a "Care" block: how often (`MAINTENANCE_INTERVALS`, "None" for
0) and what to do (the notes). Saving changes the record only when either differs; its log, last service and
link stay. The link has no editor. Model: `ThingsAndCareFixesTests.testCareListsAThingOnNoTemplateAndLeavesOutOneNotInUse`
(a loose thing is a row with no template named, counted overdue, on the calendar; a retired one is not there),
`testCareAndTheDashboardSayBagsNeverContainers`.

---

## The care calendar (App/Sources/Screens/CareCalendarView.swift, PackingLibrary/CareCalendar.swift)

**Purpose and origin.** The web app's month view, "which he said he loves": Monday first, a count on each day
with something due, the day coloured by the worst thing on it, and a tap on a day lists what is due (0.18, 25
Sep 2026). "Today" button: his ask 26 Sep 2026 ("a button to return to today", 0.21).

**How it is reached and left.** Care → "Calendar" (`care-view-calendar`); left with "List", or with the red
overdue line (which switches to the List, where overdue services are).

**What is on screen.**
1. Header row: the month title (`care-cal-title`, 17 heavy ink, 1 line, may shrink to 80 %) — English month name
   and year, e.g. "September 2026" (`CareCalendarView.title`); right: "Today" (`care-cal-today`, 15 bold orange,
   orange outlined capsule, min height 32), the previous-month arrow (`care-cal-prev`) and the next-month arrow
   (`care-cal-next`), each a 22 pt drawn chevron in a 40×36 hit area.
2. When anything is overdue (in ANY month): "`N` overdue · show in List ›" (`care-cal-overdue`, 15 bold red);
   tapping it switches Care to the List.
3. The grid: a weekday row "Mon Tue Wed Thu Fri Sat Sun" (11 heavy muted), then weeks of 7 cells (4 pt
   spacing); `lead` empty cells before the 1st. Each day is a button `care-cal-<day of month>` with the
   accessibility value "`N` due" when something is due (else ""). A cell: the day number (14, heavy for today,
   medium otherwise; white when something is due), and under it the count (10 heavy, white 90 %) when > 0;
   background = the worst state's colour when something is due (overdue red, soon orange, ok green/events),
   otherwise the card colour; border = ink 2 pt on the picked day, orange 2 pt on today, else the line colour
   1 pt; radius 8; min height 40.
4. Under the grid, when a day is picked: "`<day> <Month>` · `N`" (`care-cal-day`, 15 heavy muted, e.g.
   "25 September · 1"), then one `CareRow` per service due that day (ids `care-row-900`, `care-row-901`… with
   their "Done today" `care-row-90N-done`), or "Nothing due that day." (14 medium muted). When no day is picked:
   "Nothing due this month. A thing shows here once it has a service interval." (`care-cal-empty`).

**Behaviour.**
- The shown month starts as today's month (`month` @State empty = today's). Which day is picked: the tapped
  one; else today if something is due today; else the first day of the month with something due; else none.
- Previous / next: move the month by one (`Library.shiftMonth`, which rolls the year: "2026-12" + 1 =
  "2027-01") and clear the picked day.
- Today: back to today's month and pick today (even when nothing is due today → "… · 0" and "Nothing due that
  day.").
- Done today on a listed row logs the service with today's date (the row then moves to its next due day).
- The calendar's state lives in the view: switching to List and back starts again at today's month.

**Model (`Library.careMonth(ym, today:)`).** Groups `careRows` that are scheduled and have a next due date by
that date. Month length = days from the 1st to the next month's 1st (30 if unreadable). `lead` = (days from
1970-01-01 to the 1st + 3) mod 7, made non-negative (1970-01-01 was a Thursday) — the number of empty cells
before the 1st with Monday first. Each `CareDay {ymd, day, count, state}`: state "overdue" if any due that day
is overdue, else "soon" if any is soon, else "ok" when something is due, else "". `overdue` = ALL overdue rows,
whatever month is showing. `careDue(on:today:)` = scheduled rows whose next due date is that day. An overdue
service sits on its (past) due day; a never-done one sits on today. Reference-only things are never on the
calendar.

**iPhone vs Mac.** Same. 🪤 The grid is NOT a `LazyVGrid`: a lazy grid built only the weeks on screen and on the
Mac's shorter window the month's last weeks never existed (0.18, CI). A month is at most 42 cells; all are built.

**Tests.** Model `CareCalendarTests`: `testTheMonthStartsOnTheRightWeekday` (Sep 2026 lead 1, 30 days; Feb 2028
has 29), `testAServiceSitsOnTheDayItFallsDueAndTakesItsColour`, `testAThingWithNoScheduleIsNotOnTheCalendar`,
`testMonthsTurnOverTheYear`. UI `testTheCareCalendarPutsEachServiceOnItsDay` (opens on this month; overdue line;
List → Done today → back: no overdue line; 90 days on, the boots sit on that day with value "1 due"; tapping it
lists them under `care-cal-day` ending "· 1"; Today returns to this month with today picked).

**Not covered by a test.** The cell colours; the empty-month text; that previous/next clears the picked day.
The weekday and month names are English whatever the device language.

---

## The kit dashboard (App/Sources/Screens/KitDashboard.swift, PackingLibrary/KitStats.swift)

**Purpose and origin.** "What his kit adds up to" (0.8, 23 Sep 2026): built on what his library actually
holds — weight, where things live, what is due — saying only things that are TRUE of his library, "bars and
rings, never art".

**How it is reached.** The bottom of the Care tab (List or Calendar alike).

**What is on screen** (14 pt between blocks):
1. **Four figures** in one row, each a card (radius 12, min height 58): the number (22 heavy, monospaced, 1 line,
   may shrink to 60 %) over a word (12 bold muted):
   - `kit-things`: things (non-retired), word "things", violet (templates colour);
   - `kit-weight`: `KitDashboard.kilos(totalGrams)` ("—" when 0, "N g" under 1000 g, else "%.1f kg"), word
     "in total", blue (home colour);
   - `kit-due`: overdue + due soon, word "need care" when anything is overdue (red) else "due soon" (orange);
   - `kit-noplace`: things without a storage place, word "no place", muted.
   Each figure is one combined accessibility element.
2. **"HEAVIEST THINGS"** (`kit-heavy-heading`, a `SectionTitle`), when any thing has a weight: up to 6 bars
   (`kit-heavy-0`…), each a button: the name (15 semibold, 1 line) and the weight (14 bold muted), and a 6 pt
   capsule bar whose length is this weight ÷ the heaviest (min 4 pt), blue. Tap → Your things searched for that
   name.
3. **"WHERE IT ALL LIVES"** (`kit-places-heading`), only when there are at least 2 place groups: up to 6 bars
   (`kit-place-N`): the place and its count, bar = count ÷ the largest count; violet, or the line colour for
   "Nowhere said". Tap → Your things searched for the place (for "Nowhere said": opened with an empty search).
4. **"WHAT EACH TEMPLATE WEIGHS"** (`kit-lists-heading`), only when there are at least 2 templates: up to 5 bars
   (`kit-list-N`, not buttons — a tap does nothing), template name and its weight, green.
5. **"THE YEAR AHEAD"** (`kit-year-heading`), when any month has something due: 12 bars bottom-aligned (height
   max(3, 44 × count ÷ tallest), orange when > 0 else the line colour), each over a 3-letter month name (10 bold
   muted) — the month `n` months from now in the DEVICE's locale (`setLocalizedDateFormatFromTemplate("MMM")`,
   first 3 characters); the block's id `kit-year`, accessibility label "Care due over the next twelve months".
6. **"WORTH KNOWING"** (`kit-tips-heading`), when there are tips: up to 4 tips (`kit-tip-N`), each a 6 pt orange
   dot and the sentence (15 medium ink, wrapping).

**Model (`Library.kitStats(today:heaviestCount: 8)`).** Live things = items not `retired` (bags included).
`things` = their count; `weighed`/`totalGrams` = those with weight > 0 and their sum; `withPlace` = trimmed
storage non-empty; `withCare` = a care record whose trimmed notes are non-empty OR whose interval > 0;
`neverUsed` = names of things with `stats.packed > 0` and `stats.used == 0`. From `careRows` (templates and things
on no template, retired things left out): `overdue`, `soon`, and `dueByMonth[m] += 1` for every row with days ≥ 0
whose next due date falls `m` CALENDAR months after today's month, 0…11 (this month is 0; a service in the
thirteenth month or later is on no bar). Until 0.62 the bars were 30-day blocks from today, the last one holding
everything from day 330 on. `heaviest` =
live weighed things by weight descending, first 8 (`name`, `grams`, `place`) — a kit (0.70) by its weight WITH
what is inside it (`packedWeight`: its own + each content's weight × how many, taken out not counted). `places` = live things grouped by
trimmed storage ("Nowhere said" when empty), count and sum of max(0, weight), sorted by count descending then
label. `lists` = every resolved template (his bag list as "Bags", 0.62) with its row count and the sum
of its rows' weights (no quantities; a kit's row adds what is inside it, 0.70), sorted by weight descending.
`totalGrams` counts every thing once (a kit's own weight only), so nothing is counted twice. `unweighed` = things − weighed,
`withoutPlace` = things − withPlace, `totalKilos` = grams ÷ 1000 rounded to 0.1 (used only by tests).

**Tips, in this order, each only when true:**
1. overdue > 0: "`N` thing(s) is/are overdue for looking after."
2. withCare ≤ 2 and things > 50: "Only `W` of your `T` things have care notes. The ones that wear out — boots,
   wetsuit, bike — are worth a schedule."
3. withoutPlace > 0: "`N` thing(s) has/have no storage place. Saying where they live makes packing quicker."
4. the heaviest thing is ≥ 5 % of the total (rounded): "`<name>` alone is `P`% of everything you own by weight."
5. neverUsed not empty: "`N` thing(s) went along and came home unused. Worth leaving behind next time."
6. unweighed > 0 and weighed > 0: "`N` thing(s) has/have no weight yet, so the totals are a little light."
Only the first 4 are shown.

**Tests.** Model `KitStatsTests`: `testItCountsWhatIsThereAndSaysWhatIsMissing`, `testTheHeaviestComeFirst`,
`testWhereThingsLive` ("Nowhere said" counted), `testWhatEachListWeighs`, `testCareDueIsCountedAndSpreadOverTheYear`
(a service due in late February counted once), `ThingsAndCareFixesTests.testTheYearAheadCountsCalendarMonths`
(31 Oct = this month; 1 Nov = next month though 27 days away; Sep 2027 = the twelfth; a year to the day = none),
`testATipIsOnlySaidWhenItIsTrue`, `testABigLibraryWithNoCareNotesIsNudged` (60 things),
`testThingsThatGoAlongAndAreNeverUsedAreNoticed`, `testARetiredThingIsNotPartOfTheKit`. UI
`testCareSaysWhatTheKitAddsUpTo` (figures exist; the weight says "kg" or " g"; heading reads "HEAVIEST THINGS";
`kit-heavy-0` opens Your things with "1 " thing; tip 0 says "overdue"; one of the tips starts "2 things went
along and came home unused").

**Not covered by a test.** The place and template bars; the year-ahead bars and their labels; the cut to 4 tips
(tips 5 and 6 can be hidden); tapping "Nowhere said".

**Traps and history.** The month labels name calendar months, and since 0.62 the bars count calendar months too
(they counted 30-day blocks from today). The labels use the device's clock and locale, the counts the day passed
in; the two agree except around midnight.

---

## Your things (App/Sources/Screens/ThingsScreen.swift — `ThingsScreen`)

**Purpose and origin.** Everything he owns, on a template or not — the web app's "Your things". Tap one to
change it; a change there reaches every template it is on. "Just added": their field test, 3 Oct 2026 ("When
you add an item, it needs to be on top of the list. Now it is just hidden in the total list.", 0.56).

**How it is reached and left.** Care → "Your things" (empty search); Care's dashboard bars (search filled in:
`ThingsScreen(searching:)` copies it into the search on appear when the search is empty). A sheet. Left with
"Done" (`things-done`; Escape too, ⌘. on an iPhone keyboard — 0.62) or (iPhone) a swipe down.

**What is on screen, top to bottom** (accessibility container `things-detail`):
1. Header (16 pt padding): "Your things" (22 heavy ink); right: "Done" (`HeaderButtonStyle`, filled orange).
2. Search field "Search your things…" (17, plain, min height 40, card background, radius 10, 1 pt line) with the
   ✕ (`things-search`, `things-search-clear`).
3. A row: the count (`things-count`, 15 bold muted, monospaced) — "1 thing" or "`N` things", counting what is
   SHOWN (after the search and the filter); right, only when at least one thing is on no template: the toggle
   pill "On no template `H`" (`things-nolist`; 15 bold; orange words on the card when off, white on orange
   when on; orange 60 % border; min height 36; selected trait when on). `H` counts ALL things on no template,
   whatever the search. Beside it (0.75, spec 07 part 15), while at least one thing has a battery or the filter is
   on: the pill "Has a battery `B`" with the drawn battery mark (`things-battery`; the same look, the mark in the
   words' colour), `B` counting ALL things with a battery, whatever the search. When the count and the pills do not
   fit on one line (`ViewThatFits`), the pills go on a line of their own under the count, at the left.
4. The list (`KeyboardAwayScroll` + `LazyVStack`, 16 pt sides, 24 pt bottom), with an invisible anchor at the
   top (`things-top`):
   - When something was added on this visit and is still shown: the heading "JUST ADDED"
     (`things-just-added`; the title upper-cased, 15 heavy, kerning 0.6, orange), its rows newest first, then —
     when other rows follow — the heading "A–Z" (`things-rest`).
   - Then every other shown thing, A–Z (`thingRows()` order).
   - A row (`thing-row-N`, N = its position on screen counting the Just added rows first): a full-width button;
     ONE line (0.62, his word: "set the item name and the info on the same line"): the name at the left (Body, ink,
     one line, keeps its room first) and at the right (Footnote, one line, cut in the middle when long) the template
     names (", "-joined) or "On no template", joined with " · " to the storage place when set (`ThingDetailLine`,
     Screens/ThingDetailLine.swift, one `Text` of two parts). Since 0.70 the TEMPLATE names are in the Templates
     violet made readable day and night (`readableHex("#7c5cd6", dark:)`, as his "When" colours are; his ask testing
     0.69: "make the Templates text on each row Lilac … so that the list pops a bit") and " · place" stays muted;
     "On no template" is in Care orange (until 0.70 the whole line was muted, orange when on no template). Search's
     "on 2 templates" (a count, not the names) and Choose from your things (a place only) are unchanged; 5 pt vertical padding (until 0.62: the details on a second line, 10 pt padding); a
     1 pt line under it (since 0.69 under the note line when there is one). A just-added row is lit for a moment: a
     rounded (8) orange 18 % background reaching 8 pt past the text on each side.
   - Every thing's row STARTS with a photo square (0.118; 0.90-0.117: a 24/20 pt photo at the row's END, only for things
     with a photo): its first photo, 40 pt square on the iPhone, 36 on the Mac, corners 8, a 1 pt `line` edge
     (`thing-row-N-photo`, `ThingPhotoThumb` in BagPhoto.swift; an image element "Photo of <name>"). A thing without
     a photo gets a faint empty frame of the same size (`thing-row-N-nophoto`) so the names line up at one depth.
     An element of its own BESIDE the row's button (`HStack(spacing 10)`), and a tap on it opens the thing as the row
     does. Its first photo that is on this device; none while its photos are still on their way. (Not in
     All your things · table, Choose from your things or a template's rows: Your things and Search are where he
     looks a thing up — keep it calm.)
   - Under a thing found by its NOTES and not by its name (0.69): the note line (`thing-row-N-note`, `NoteHitLine`
     in SearchScreen.swift) — Footnote, one line, cut at the end; muted, the words searched for in Care orange and
     semibold (every place they occur, case and accents not counting); since 0.88 a template's note starts with
     "Note on <template>: " ("Note on Hiking: The waterproof one, folded in the lid") and his own Notes with "Note: " (his
     words, 18 Oct 2026, after "Travel: work" puzzled him: "make the line clearer"; until 0.88 "Hiking: …" and no word). 3 pt pulled up under the row, 5 under it. It is a text of
     its own OUTSIDE the row's button (the Mac folds a button's texts into the button); a tap on it opens the thing too.
5. The add row at the BOTTOM (his rule): "A new thing" field (`thing-new-name`, 17 medium, min height 44) and
   "New" (`thing-new`, `FieldButtonLabel`, orange); its needs line `thing-new-needs`.

**Behaviour.**
- Search: keeps things whose `normName(name)` CONTAINS `normName(query)`, or (0.69) whose notes do —
  `Library.noteHits(query)` (`PackingLibrary/NoteSearch.swift`): the thing's own Notes first, then the notes its
  templates keep for it in `rowNotes` order (a template's note that only repeats the thing's own is skipped), line by
  line; the first line that holds the words is the hit (`NoteHit {template?, line}`; a line longer than 80
  characters whose words start more than 24 in is cut to start a word before them with "…"). One pass over the
  templates' rows for all things, not one per thing. Not the place, the templates' names or the care notes. The "On
  no template" toggle keeps only things with no template; "Has a battery" (0.75) only things whose `battery` key is
  true (`Library.hasBattery`); all combine (each must hold), in the list and in `shownIds()` (what ⌘↓ ⌘↑ go through).
- Tap a row → the thing's page (`ThingEditor`) as a sheet over this one.
- New (or Return in the field): a blank or all-space name → "Type a name first." under the row (cleared as soon
  as the field changes). Otherwise `addThing(name:)`. Refused because a thing of that name exists (by `normName`):
  "You already have a thing called that." under the row, and the typed name STAYS (as Your bags does; 0.62 —
  the field used to empty without a word). Made: the field is emptied; if the
  current search would hide it, the search is emptied; its id goes to the front of "Just added" (a re-add of the
  same id is moved, not doubled); it is lit; 1.6 s later the light fades over 0.6 s (instantly with Reduce
  Motion); the list scrolls to the top (animated unless Reduce Motion).
- "Just added" lives only while the screen is open (`@State`): leaving and opening again puts every thing back
  in its A–Z place.

**Data.** Reads `thingRows()`; writes one new `items` record per New. The new thing is on no template, with
the defaults of `addThing`.

**iPhone vs Mac.** Mac: the sheet is at least 520 × 600. Otherwise the same.

**Tests.** UI `testYourThingsListsAddsAndRenames` (10 things; no "On no template" pill until "Sit mat" is
added; 11; the pill narrows to "1 thing"; the row opens; renamed "Sit pad" sticks);
`testANewThingShowsOnTopUnderJustAdded` (no heading at first; "Zip ties" on top under JUST ADDED; "Yoga strap"
above it; both back in A–Z after leaving); `testTheCrossEmptiesASearch` ("Head" → "1 thing"; ✕ → "10 things";
✕ gone); `testTheCrossKeepsTheKeyboard` (typing after the ✕ goes straight into the field);
`testEveryAddButtonIsReadyAndSaysWhatIsMissing` (New pressed empty says so; the line goes on typing);
`testAThingIsDeletedOnlyAfterAsking`, `testAThingsOwnDetailsAndItsListsAreChanged`,
`testAChangeToAThingReachesATripStillAhead`, `testHisOwnListsAreAddedAndProtectedWhileInUse`,
`testARowOfAListHasItsOwnAnswers`, `testANoteMadeOnSiteReachesTheThing` (all open things from here).

UI `testANewThingWithANameHeHasSaysSo` ("map" → the line says "already", the field still says "map", 10 things).

UI `testAThingTakesAPhotoOrTwoAndShowsItInYourThingsAndSearch` (0.90): no `thing-row-0-photo` before; on the Goggles'
page the photo pill under Notes and above Kind of thing; two photos, then `thing-photo-full` and no pill; the first
large ("1 of 2"); Remove asks (`thing-photo-remove-yes`, the photo still there), Keep it keeps it, Remove photo
removes it, the other stays, the pill is back; after Cancel the row shows `thing-row-0-photo` (since 0.118 at its start), row 1
none, both rows equally tall; a tap on the photo opens the thing; Search "goggles" → `search-things-0-photo`, "map"
→ none. Planted faults seen red: Remove without asking ("Remove did not ask first"), no photo on the row ("Your
things does not show the thing's photo"), none in Search ("Search does not show the thing's photo"). Model
`ThingPhotosTests` (5).

UI `testSearchFindsAThingByWordsInItsNotes` (0.69, `-uiTestingNotes`): "blue pouch" → "1 thing", the Passport, its
note line "Keep it in the blue pouch with the tickets"; "waterproof" → the Map, "Hiking: The waterproof one, folded
in the lid"; "Passport" (its name) → no note line; then the same in Search (spec 02 §15). Model `NoteSearchTests`
(`testAThingIsFoundByItsOwnNoteWithTheLineThatMatched`, `testATemplatesOwnNoteFindsTheThingAndNamesTheTemplate`,
`testItsOwnNoteComesFirstThenTheTemplatesInOrder`, `testANoteThatOnlyRepeatsTheThingsOwnIsNotTheTemplates`,
`testALongLineIsCutSoTheWordsShow`).

**Not covered by a test.** The light and the scroll to the top; the dashboard's search prefill other than
through `kit-heavy-0`.

**Traps and history.** 🪤 A Just added row is a row of its OWN (`.id("just-added-<id>")`), not the A–Z row moved
up: the Mac kept the moved row's old accessibility name ("thing-row-7" at the top of the list, 3 Oct 2026), so a
test — and VoiceOver — lost it.

---

### 0.118 — the row photo at the start (his ask, 11 Nov 2026: "add the small photo next to each thing"; he picked "bigger, at the start")
Your things (Care ▸ Your things, and a room's list opened from the Inventory tab): each row starts with the first photo, 40 pt (36 Mac), rounded; no photo → a faint empty frame of the same size (`thing-row-N-nophoto`). Tap opens the thing as before. Before: 24 pt (20 Mac) at the END, only with a photo. Search keeps its small photo at the end. Test: a UI check finds `thing-row-N-photo` and `thing-row-N-nophoto` by identifier.

## A thing's page (`ThingEditor`, in ThingsScreen.swift)

**Before a trip (0.104 — his mix of sketches A and C, 28 Oct 2026).** He saw three sketches of a frame — A, one frame,
a label and its controls per row; B, a frame in two parts; C, folded to one line — and chose "A mix of A and folded as
C", in his order: "'Battery' first; 'Goes with' as second (but change the text 'Goes with' to 'Also pack' so that I
understand better); 'Remember' as third; 'On a plane' as fourth; 'Valid until' as the last property in the frame." And
before that: "I would like these things in a frame at the top of the item detail list, not the absolute top, but
somewhere up there … compressed and in a frame so that it keeps together. Moreover, I would like the two lines under
'Valid Until' to be much more compressed. The two explanation notes take far too much real estate. Maybe take away
the line break?" So since 0.104 the five parts are ONE frame right after Name and Notes (item 3b below); their own
headings further down are gone, the explanation lines under Remember, Goes with and Valid until with them, and the
page's general note is one small line at its very foot (item 18). The page's order is now Name, Notes, Before a trip,
Photos, Kind of thing, … Care.

**Remember with it and Goes with (0.101, spec 07 part 21 — his yes to the picture of 26 Oct 2026; since 0.104 the rows
Remember and Also pack of Before a trip, item 3b).** Right under Photos
(on a thing, not a bag or a template's reminder; `ThingRememberPart` in ThingRemember.swift, held in a `RememberDraft`
like the kit part's `KitDraft`): **Remember with it** — the thing's short reminders, each with a When (lines
`thing-remind-<n>`, grip ≡ / the Mac's ↑ ↓, a press opens words, When, Done, Remove reminder; the foot Add a reminder,
Add, When), and **Goes with** — chips of his things (`thing-with-<n>`, ✕ `thing-with-<n>-remove`, Add a thing
`thing-with-add` → Find a thing and eight of his things). Nothing is written before Save; Save puts both lists onto the
thing as it is now, list by list (`saveThingRemembers`); Cancel keeps nothing; a change counts for the swipe-down
question. Not in the Mac's Tab walk. What they do on a trip: spec 07 part 21. The page's order is now Name, Notes,
Photos, Remember with it, Goes with, Kind of thing, ….

**Purpose and origin.** "One thing: what IT knows … and which lists it is on. A change here reaches every list;
a list's own exception for the bag stays that list's." Field order and wording follow his asks: Brand, Colour
and Notes (26 Sep 2026, 0.26); Delete thing (27 Sep, 0.29); headings in colour and larger (0.27/0.28); On a
plane and Valid until (his pre-trip ideas 4 and 5, 2 Oct 2026, 0.48); "Add a date" pill-sized and the words "in
N days" with quick spans (field test, 3 Oct 2026, 0.56); Notes on several lines (0.57); "Nobody's in
particular" → "Both have one" and Notes directly under the name (his asks, 4 Oct 2026, 0.59). Fields sit right
under their heading, the space goes BETWEEN headings (his screenshot, 28 Sep 2026: "put the Bike field much
nearer its heading").

**How it is reached and left.** A sheet from: Your things (a row), the table (a row's open arrow), a bag's
page ("Its details" and each thing "Usually in it"), the global search (a thing), a trip's "Check before you
go" (`TripScreen`), the trip review (`ReviewScreen`) and Pack to go home (`WayHomeScreen`, its "Open"). Left with
"Cancel" (`thing-cancel`: nothing is saved; Escape presses it too, 0.62 — never Save, so a name typed is not kept),
"Save" (`thing-save`: saves and closes, unless the name is refused; ⌘S — the Mac's Thing menu, and since 0.92 the
button's own on an iPhone keyboard), "Delete the thing" (closes, then deletes), or
(iPhone) a swipe down — closes while nothing is changed, and with something changed asks "Discard changes?" first
(Discard = Cancel, Keep editing stays; `ThingKept`, (0.92, the app's rule, spec 06 §20a); until 0.92 the swipe was Cancel without a word). "Duplicate this thing" (0.92, item 18b) saves and turns the same page to the copy. Only the thing's page closes, not the screen it was opened from. The screen behind is not
rebuilt, so it is exactly where it was (the table keeps its scroll position). On the Mac (0.68) the page can also stay
open and go on: ⌘N saves and turns it into a NEW thing's page, ⌘↓ ⌘↑ save and show the next or previous thing of the
list it was opened from (Your things, the table) — see **Keyboard (Mac)** below. `ThingEditor(itemId:order:made:)`:
`order` is that list's ids in its order of the moment (Your things: `ThingsScreen.shownIds()` — Just added, then the rest
A–Z, under the search and the On no template chip; the table: `things()` — as sorted and filtered; nil from everywhere
else), `made` is told a thing made on the page (Your things puts it under Just added, newest first, and empties a
search that would hide it, as for one added at its foot).

**Drop-downs (0.64).** Every PICK-ONE list on this page — Kind of thing, Whose it is, Kept at home, Usually
packed in, When, Condition, Care — is a drop-down (`DropDown`, spec 06 §21), his word of 6 Oct 2026: "I like the
dropdown for 'kept in'. Well done. Can we please make these kinds of drop-downs everywhere? I think it would lend
itself perfectly for 'usually packed in', 'Kind of thing' etc." Under its heading band sits a field-like button
(`thing-<list>`; its value = the words of the choice that stands, its label = the heading; Kept at home keeps the
names it had, item 8) showing the choice and a ▾; a tap puts the keyboard away (iPhone) and opens the list beside
it — a popover on the iPhone as on the Mac, placed by the system above or below the field, wherever it fits (a
field near the top opens downwards), scrolled to the ticked row — container `thing-<list>-list`, one row per choice
named `thing-<list>-<n>` exactly as its pill was (so `thing-category-7` is still Electronics), the chosen row
ticked (a drawn tick in orange, selected trait). A tap on a row takes it and closes the list; nothing is stored
before Save, as before. A blank choice (value "": "Both have one", "No bag", "Not said") is in grey on the field and
in the list. Until 0.64 each of these lists was a row of pills. On these templates, where several may be ticked,
stays pills. The Section on each template it is on (item 6a, 0.64) is a drop-down too, in violet.

**What is on screen, top to bottom** (accessibility container `thing-detail`; 16 pt padding; headings 22 pt
apart; a field 6 pt under its heading):
1. Top bar: "Cancel" (outlined, muted) left; "Save" (filled orange) right.
2. **Name** — heading band "Name" (`thing-heading-name`); field (`thing-name`, 18 medium, min height 46, card,
   radius 10, 1 pt line), placeholder "Name".
3. **Notes** — band "Notes" (`thing-heading-notes`); a vertically growing field (`thing-notes`), placeholder
   "Anything worth remembering", 1 to 8 lines, 18 medium, min height 46; `Metrics.notesInset` above and below its words
   (5 on the Mac, so one line is as tall as Name, 26; 11 on the iPhone, 44 — 0.104, his arrow of 28 Oct 2026: 11 on
   both until then, 38 on the Mac). Care's "What to do" field the same. (A note written on site lands on a line
   of its own under the old text.) Under it (0.62), one line per note a template keeps for this thing on its own
   row: "Note on the <template> template: <note>" (0.88; was "On the <template> template: …") (15 medium muted, wraps, `thing-row-note-N`), from
   `Library.rowNotes(itemId:)` (RowNotes.swift) — the templates in their order (the bag list left out), then the
   rows in their order; only a note that is not blank and not the thing's own note (both trimmed); one note said
   twice on one template once. Read only: a row's note is changed on the template. Nothing when there is none.
3a. **Photos** (0.90 — his ask of 19 Oct 2026: "A photo or two for each item") — band "Photos"
   (`thing-heading-photos`), right under Before a trip (item 3b; right under Notes until 0.104): with the name and the
   notes, what tells this thing from another, so it is near the top (decided by the build; not further down by Brand
   and Colour). `ThingPhotos`
   (Screens/BagPhoto.swift), only on a thing that is THERE — not on a new thing's page (⌘N, Mac), since a photo is
   kept at once and needs a thing to sit on; Save makes it, and its page then has Photos.
   - Each photo (in the order taken): an 80 pt square, corners 8, a 1 pt `line` edge, cut to fill — a button
     (`thing-photo-thumb-<k>`, "Photo <k+1> of the thing") that opens them LARGE (`BigPhoto`, the bag photos' sheet:
     the thing's stored name as the caption, "1 of 2", Next / a swipe, Done or Escape — in Care orange here), and
     under it "Remove" (`thing-photo-remove-<k>`, Subheadline semibold muted, at least 80 × 34). 12 pt between photos.
     The small pictures are made once per photo (`PhotoThumbs`, three pixels a point, kept while the app runs); the
     full ones only when the large sheet opens.
   - **Remove asks first** (his ask): a card under the photos (card colour, red 1 pt border, radius 12, as Delete
     thing's): "Remove photo <k+1>?" — "Remove the photo?" when there is only one — (`thing-photo-remove-ask`, Callout
     semibold ink); "Keep it" (`thing-photo-remove-no`) closes it; the red capsule "Remove photo"
     (`thing-photo-remove-yes`, white on red, LAST) removes it at once (`removeThingPhoto`). A photo the other device
     took away while the question stood takes the question with it.
   - Under them: while it has room (`takesThingPhoto`: fewer than `THING_PHOTOS_MAX` = 2 photo ids, as stored — one
     still on its way from the other device counts — and fewer than the web model's MAX_PHOTOS = 5 entries), the
     photo pills (`PhotoTakers`, the bag photos' own, here in Care orange, in a row that wraps; `Metrics.photoButton`
     high — 26 on the Mac, as tall as a field, 38 on the iPhone; 38 on both until 0.104, his arrow of 28 Oct 2026): on the iPhone "Take a
     photo" (`thing-photo`, only when it has a camera) and "Choose a photo" (`thing-photo-pick`, the photo library); on
     the Mac only Choose; and since 0.91 on both **"Choose a file…"** (`thing-photo-file`) — a picture kept in a folder
     or a screenshot (his words on 0.90's test sheet: "I would like the possibility to be able to choose a screenshot or
     another photo that is not in my Photos app but is in a folder on the computer"; spec 01 §1.10, "From a file");
     and a picture dropped on the photos block (the Mac: from Finder or another app). With a photo already "Take
     another" / "Choose another"; under the UI tests "Photo of the thing" / "Another photo" (`thing-photo`), that keeps
     a drawn picture, and "Choose a file…" (`thing-photo-file`), that reads a PNG the app writes itself. Full: "Two photos — remove one to add another" (`thing-photo-full`, Subheadline muted), no
     pills. A thing that came from the web app with more (up to 5) shows them all and takes none.
   - Compressed as every photo: JPEG, at most 1600 on the long side, quality 0.75 (`JPEG.make`).
   - **Kept the moment it is taken** — `addThingPhoto` in a `model.change` of its own, as a bag's page keeps its
     photos: Cancel does not take a photo back (Remove does), and Save does not touch `photos` (it writes only the
     fields it names). No empty-state words: the pills say what to do.
   - The same photos as a BAG's own (spec 07 part 18 A): a bag's thing page shows and takes the very photos its bag
     page does.
   - On the Mac the keys (Tab, ⌘J) do not reach Photos: they are clicked.
3b. **Before a trip** (0.104 — his mix of sketches A and C, see above; drawn on the page right after Notes, before
   Photos — `beforeATrip` in ThingsScreen.swift; the frame, its rows and the pills in ThingRemember.swift:
   `BeforeATripFrame`, `BeforeATripRow`, `ChipToggle`; the folded line's words in PackingLibrary/ThingBeforeTrip.swift,
   `BeforeATrip`). On every thing's page, a bag's own and a to-do's too (they have no Also pack and no Remember).
   - **The frame** (`thing-before-frame`, a container): a card — card colour, corner 12, a 1.2-pt border in the page's
     orange (Care) — as Before you go's on a trip; inside, `Metrics.cardSide` at the sides, `Metrics.cardGap` above,
     `Metrics.cardInset` below (folded `cardGap`) — the cards' shared tokens (spec 06 §21), so a change of the cards'
     room reaches it too.
   - **Its title line** (at least `Metrics.cardLine` tall): "Before a trip" (Headline, orange; `thing-before-title`, a
     header) — AFTER the chevron, which stands at the LEFT (`thing-before-fold`; his words of 28 Oct 2026, "left side", as a trip's headings and Bags card fold; at the right in the helper's first build; folded, the summary follows the title), a button, its square
     `cardLine`; ⌄ open, › folded; label "Fold Before a trip" / "Show Before a trip", value "open" / "folded"). A tap on
     the chevron OR anywhere on the line folds or opens the frame (0.2 s). The line is not a button round its words: on
     the Mac a button folds its words into its own, and the summary is read on its own.
   - **Folded** (sketch C): the frame is that ONE line — "Before a trip", the summary (`thing-before-summary`, Footnote
     muted, one line, shrinking to 85 % before it is cut with …) and the chevron. The summary says what the PAGE holds
     (saved or not), in the frame's order, joined by " · ": "Battery" (it has a battery) · "Also pack Charger" (one
     thing; two or more "Also pack 2 things") · "1 reminder" / "2 reminders" · "Liquid" · "Not in the cabin" · "until 30
     Jun 2027" ("ran out 3 Oct 2026" once the date is past) — or "Nothing set" (`BeforeATrip.summary`).
   - **Kept on this device, for every thing** (`ams.thing.before.folded`, AppStorage; the UI tests clear it at launch);
     open until he folds it.
   - **The rows** (open), one each, a hairline (`Theme.line`, 1 pt) above every row but the first; each a short label on
     the left (Subheadline ink, one line; every label as wide as the widest, `BeforeLabelWidth`, so the controls start on
     one line; level with the first line of controls, `Metrics.chip` tall; a header; its id the old heading's) and the
     controls on the right, `Metrics.cardSide` from it; `Metrics.cardGap` above and below each row:
     1. **Battery** (`thing-heading-battery`): one pill "Charge before a trip" with the drawn battery mark
        (`ToChargeCard.battery`, 16 pt) — `thing-battery`. What it was: the switch "Has a battery — charge before a
        trip" (0.75, spec 07 part 15; item 15a below).
     2. **Also pack** (`thing-heading-with`; "Goes with" until 0.104, his word: "so that I understand better") — the
        things that come along (spec 07 part 21): their chips (name + ✕, `thing-with-<n>`, `thing-with-<n>-remove`) and
        "+ Add" (`thing-with-add`; "Close" while open — "Add a thing" / "Close the list" until 0.104) at the end of the
        same wrapping row; the list under it (`thing-with-picker`: Find a thing on the page's background colour, eight of
        his things). No line under it (0.101: "When the camera goes on a trip, these come along as their own lines …" —
        How it works says it). Container `thing-with`. Not on a bag's page or a to-do's.
     3. **Remember** (`thing-heading-remember`; "Remember with it" until 0.104) — each reminder ONE line, its words ·
        its When in the step's colour (Subheadline, the When semibold; two lines at most; `thing-remind-<n>`, value the
        When) with its grip ≡ when there are two or more; a press opens it in place as before (words, When, ↑ ↓ on the
        Mac, Done, Remove reminder). Then "+ Add" (`thing-remind-new`, "Close" while open): it opens the add row — Add a
        reminder (`thing-remind-add-name`) and Add (`thing-remind-add`) on one line, When (`thing-remind-add-when`) under
        it — which stays open for the next until "Close"; until 0.104 the add row was always there. No line under it
        (0.101: "Shows on trips where the camera is packed …" — How it works says it). Container `thing-remember`.
     4. **On a plane** (`thing-heading-plane`): two pills, "Liquid" (`thing-liquid`) and "Not in the cabin"
        (`thing-restricted`; VoiceOver "Not allowed in the cabin", the switch's words until 0.104 — the pill says it as
        sketch A did), wrapping when the row is narrow. What they were: item 15 below.
     5. **Valid until** (`thing-heading-valid`), compact (his "much more compressed … take away the line break"): the
        date — "Add a date" (no date) or the iPhone's date picker / the Mac's typed field with "Add a date" or "Remove
        the date" beside it — and ON THE SAME LINE its hint (`thing-expiry-hint`, Caption muted,
        `BeforeATrip.validUntilHint`): "warns 6 months ahead" for a thing whose kind is Documents & money
        (`DOCUMENTS_CATEGORY`, judged `DOCUMENT_MONTHS_LEFT` past the trip), "warns before it runs out" for anything
        else. With a date, one wrapping row under it: how far away (`thing-expiry-distance`, Subheadline bold — Title 3
        until 0.104; red once past), the five quick pills (Footnote, `Metrics.chip` tall), and on the iPhone "Remove the
        date" at its end. The Mac's "Not a date …" line stays under the date. Gone: the line "The trip warns before it
        runs out — a document (Documents & money) six months ahead." What else it does: item 16 below.
   - **A pill** (`ChipToggle`): Subheadline semibold in a capsule `Metrics.chip` tall, `Metrics.cardSide` at its sides,
     a 1.4-pt orange ring; ON = filled orange, white words (and mark); OFF = orange words on nothing — never grey, day
     and night. To VoiceOver and the UI tests it is still the switch it was (`accessibilityRepresentation` of a Toggle):
     the same id, a switch on the iPhone and a check box on the Mac, its value on or off. On the Mac the keys' ring sits
     round the pill (a capsule), and a click on it moves the page's focus there.
   - **Held until Save** as every field (0.98's Apple way): the pills write the page's draft, Also pack and Remember the
     `RememberDraft`; Cancel keeps nothing, and a change makes a swipe down ask first. Folding is not a change.
   - **The Mac's keys**: Tab walks Battery, Liquid, Not in the cabin and Valid until right after Notes (Keyboard (Mac)
     below); folded, Tab goes past them (Notes → Kind of thing), ⌘J still finds them by name and opens the frame; folded
     by a click while the keys were in it, Tab goes on from Kind of thing (Shift-Tab: Notes). The keys read the fold
     from the defaults themselves (`ThingEditor.beforeFoldedNow`): the keys' monitor holds a copy of the page whose
     @AppStorage still said "open" after a fold (GitHub's Mac, 28 Oct 2026: Tab from Notes went on to Has a battery).
   - **Tests**: UI `testBeforeATripIsOneFrameInHisOrderThatFolds` (`-uiTestingThingReminders`, the Camera: the frame
     after Notes and before Photos, the five rows in his order inside it, "Also pack", the hint on the date's line and
     short, the page's note one line under Delete; folded: "2 reminders" and "Also pack 2 things", no rows, the summary
     on the fold's line; Cancel → the Map opens folded, "Nothing set"; opened, the battery and Liquid pressed → "Battery
     … Liquid"; Cancel → neither kept, the frame open; Mac: folded, Tab from Notes to Kind of thing) — seen RED on
     0.103: "the thing's page has no Before a trip frame". Model `ThingBeforeTripTests` (nothing set; everything in the
     frame's order; one thing named, more counted; a past date ran out; the hint by the kind of thing). The page's
     tightness (`testAThingsPageIsATadTighter`, 0.104) measures Notes from its heading to the frame's top (Photos'
     heading before the frame came).
4. **Kind of thing** — drop-down (0.64; band `thing-category-title`, field `thing-category`, list
   `thing-category-list`): one row per kind of thing — since 0.69 his own list, `Library.categories()` (the app's
   twelve `CATEGORIES` until he changes one; `thing-category-0` … `-11`; Electronics is `-7`); single
   choice; the thing's category is ticked. Pen, arrows, Remove and "A new kind" (0.69): see "His lists inside their
   drop-downs" below. A category that is none of these (from the web app) is shown on the
   field and on a row of its own at the end, ticked (`thing-category-other`).
5. **Whose it is** — drop-down (0.64; band `thing-owner-title`, field `thing-owner`, list `thing-owner-list`),
    always (0.73; until then only when `ownerChoices()` was not empty): first "Both have one" (`OWNER_BOTH`; value "" = no owner — his words 4 Oct 2026,
    replacing "Nobody's in particular"; `thing-owner-0`, grey), then each owner once (`thing-owner-1`…). Every owner
    named on a thing is offered, but once per `normName`, in the FIRST spelling met (his owners list before the
    things' names) — the value compared is the exact text, so a thing saying "kim" while "Kim" is offered shows
    "kim" on the field and on a row of its own, ticked (`thing-owner-other`; until 0.64 no pill was lit). With
    nobody named anywhere the list is "Both have one" and its foot, "A new owner" — the FIRST owner is made right
    there (0.73, the open question of spec 07 part 13: from 0.62 the band stood over "Nobody is named yet. Add the
    names in Settings, under Your choices." (`thing-owner-none`), and before that it vanished). Since 0.69 the rows of
    his Owners list (`owners()`) come first, as edited on the page, then any other name a thing carries; pen and
    Remove (no arrows: A–Z) and "A new owner" — see below.
6. **On these templates** — pills band in VIOLET (templates colour, `thing-lists-title`): every template except
    the bag list (`templatesForThings()`), A–Z (`jsLocaleCompare`, base sensitivity) (`thing-lists-N`; with the sample: Common base 0,
    Hiking 1, Swim 2); several may be lit; a tap toggles. Since 0.90 the pills also hold the templates made on this
    page and not saved yet (item 6b), in their A–Z place.
6b. **+ New template…** (0.90 — his words, 19 Oct 2026: "Add New Template from within Item view") — at the foot of
    the pills, 4 pt closer than the page's 12 (`NewTemplateDoor`, NewList.swift; id `thing-lists-new`): a violet
    capsule, outlined, 10 % violet fill, Subheadline semibold "+ New template…", `Metrics.chip` tall — the look of the
    Templates tab's "Activity areas" door, quieter than + New's filled capsule because it is not the page's main
    button. It opens New (spec 04 §5) as its own sheet — the door owns it, so the page keeps the one sheet it has:
    the name, the activity area (default "No activity area" = Other Templates; with his own areas, 0.89, his list),
    and **"Add the template"** with the line "It is made, with this thing on it, when you save the thing."
    (`newlist-made-when`). A name he has — or one made on this page already — is refused there, as + New refuses it.
    Added, the sheet closes and the new template stands among the pills, **lit**; its "Section on <name>" drop-down
    appears under them (item 6a: no sections yet; "A new section" at its foot works, made at Save after the template);
    Only on some trips reads it as any template (a WET one offers Context).
    - **Decided: nothing is made until Save**, like a new place, owner, step or section on this page (0.69 — they
      used to join at once and stayed after Cancel). The page holds the new templates (`newTemplates`); **Save**
      makes each one still lit (`saveTemplate`, first in the same change, before the thing is put on its templates)
      and the thing goes on it like on any lit template; one unticked again before Save is **not** made; **Cancel**
      makes none. ⌘N (Mac) saves them and the next thing starts on them too (its pills are carried); ⌘↓ ⌘↑ save
      them and the next page starts with none waiting. A new template made here has no colour of its own (Automatic)
      and no icon choice (its name suggests one) — both are set on its page afterwards (spec 04 §3, §3a).
    - Not in the Mac's Tab order (it is a button, not a field — spec 04 Open questions 36); New's sheet has its own
      keys (Return makes, Escape cancels).
6a. **Section on <template>** (0.64) — his ask of 6 Oct 2026: he likes sections because "it gives a visual
    structure to the packing", and asked whether a thing's section can be set "already in this view" — its page —
    instead of opening each template it is on. A section belongs to a TEMPLATE (`PackList.sections`) and the
    thing's place on it (its membership) names one, so: right under the pills, for EACH template that is lit — in
    the pills' order, one lit in this edit too (it appears the moment its pill is lit, and goes when it is
    unlit) — a drop-down (`DropDown`, spec 06 §21) in VIOLET, 10 apart:
    - Heading "Section on <template name>" as a heading INSIDE the block (`heading: .title` — `HeadingTitle`,
      Subheadline semibold violet; id `thing-section-<n>-title`), the field under it (`thing-section-<n>`, value =
      the words of the choice that stands), `<n>` = the template's position in the On these templates pills (with
      the sample: the Headlamp has `thing-section-0` (Common base) and `thing-section-1` (Hiking); the Map only
      `thing-section-1`).
    - Its list (`thing-section-<n>-list`): **"No section"** first (`thing-section-<n>-none`, the component's
      `blank` row; value "", grey on the field and in the list), then that template's sections in its own order
      (`thing-section-<n>-0`, `-1`, …, value = the section id, words = its name), then a section typed here and not
      made yet (the next row, ticked); at the foot **"A new section"** (field `thing-section-<n>-new`, Add
      `thing-section-<n>-add`; nothing typed → "Type the section's name first." under it,
      `thing-section-<n>-add-needs`, and the list stays open).
    - On appear each lit template shows `Library.thingSection(itemId:templateId:)`: the section of the thing's
      FIRST place on it (`firstPlace`: by `order`, as the template reads its rows; equal numbers keep the stored
      order) when that is one of THIS template's sections, else "" (No section) — an id from another template, or of
      a section since removed, reads as none, as on the template's own page (`groupItemsBySection`). A template lit
      in this edit starts on No section.
    - A thing on one template TWICE (another "When", say): the page speaks for the first place only; the second
      keeps its own section and is set on the template's row (spec 04 §7). Nothing on the page says so.
    - "A new section" typed and Added: a section of that template with the same `normName` is simply chosen;
      otherwise the name WAITS for Save as the last, ticked row (the field shows it) — nothing is written, so
      Cancel leaves the template as it was (as the row editor does, spec 04 §7). The list closes.
    - Choosing stores nothing; Save does (see Behaviour).
    - **Rename, move and remove the template's sections (0.68)** — his ask of 7 Oct 2026, with a picture of this list
      open on the Mac: "I would like to be able to Rename, Change and Delete Sections from this here as well." On the
      iPhone and the Mac. Every SECTION row (not No section, not one typed here and not made yet) is a row of its own
      with, at its right (`DropDownRowTools`, spec 06 §21): a **pen** (`thing-section-<n>-<k>-rename`, a hand-drawn
      pencil, muted), **↑** and **↓** (`-up`, `-down`, chevrons in violet; faint where there is no place to go, and
      pressing them then does nothing — the Mac's only since 0.72: on the iPhone the row's grip ≡ moves it, below)
      and a quiet red **Remove** (`-remove`, Subheadline semibold) at the far right;
      each tool `Metrics.compact` wide, `Metrics.tap` tall. `<k>` is the row's place in the list as it stands now.
      - The pen turns the row into a field with its name (`-name`, violet 1.5 border; the name selected for typing on
        the Mac); **Return takes the name**, Esc (Mac) leaves it unchanged. A blank name says "Type the section's name
        first."; a name another section of the template has (`normName`, as the list shows them: a removed one's name
        is free) says "<Template> already has a section called that." under it (`-name-needs`, red) and the field
        stays.
      - ↑ / ↓ swap the section with its neighbour in the TEMPLATE's order — the order its page reads by Section and a
        new trip sorted by Section reads (spec 04 §13a). The thing's tick goes with its section.
      - Remove asks first, inside the list, in place of the row (a card: card fill, red 1-pt border, radius 10):
        "Remove <section> from <template>? Its things stay, with no section." (`-ask`), then **Remove** (`-remove-yes`,
        white on a red capsule) and **Keep** (`-remove-no`). Removed, the row stays in the list STRUCK OUT, muted, not
        choosable, with **Put back** (`-putback`) instead of its tools; when it held this thing, the thing's choice
        becomes No section.
      - All three are template changes held until **Save**, like "A new section": the list shows them as they will
        be (the new name, the new order, a removed one struck out) — `Library.sectionsAsEdited` — and Cancel leaves
        the template as it was. Save writes them FIRST (`Library.applySectionEdits`, spec 04 §13a: Arrange's own
        `removeSection`, `renameSection`, `moveSection` — no second way), then the thing as below. A renamed section
        keeps its things (the same section, its name changed); a removed one's things stay on the template under no
        section; trips already made keep the headings they were made with, as after Arrange. The page holds them
        per template (`sectionEdits`), and forgets them when it moves to another thing (⌘↓, ⌘N: they were saved).
7. **Only on some trips** (0.73, spec 07 part 14 — his words, 10 Oct 2026: "if I have an item on five templates, I
    need to change this in five places. Doesn't seem optimal."). Until 0.73 a grey line here said it was "set per
    template: open the template and tap this thing" (`thing-tags-hint`, gone). Now the same block as a template's
    row, as the THING's answer — every template it is on follows it unless that template's row sets its own: band
    "Only on some trips" (`thing-heading-some`, Templates violet), the line `thing-some-hint`, pill rows Season
    (`thing-seasons-<n>`), Context (`thing-contexts-<n>`, only while the thing is on a workout template or already has
    a Context, then "Context counts on workout templates only." under the pills, `thing-contexts-note`), Transport
    (`thing-transports-<n>`: Car, Plane, RV — unchanged in 0.76; Car means a trip with Travelling by's Plane and RV
    both off, spec 03 open question 34), Food (`thing-catering-<n>`) — headings `thing-<kind>-title`, the pills as a row's
    (`OnlySomeTripsPills`, `OnlySomeTrips.swift`; never borrowed here); then `thing-some-own` (Footnote muted) naming
    the templates lit in On these templates whose row sets its own answer, measured against what the page holds
    (`Library.ownLimitWords(thingId:against:on:)`: "Set on the template instead: Hiking (Season), Swim (Food)."; a
    row's own Context on a template that is no workout is not named). Held until Save like everything here; Save
    writes it (`Library.setThingLimits(id:_:follow: false)`, before `updateThing`, which brings trips still ahead
    along) into the thing's `extra` keys `onlySeasons`, `onlyContexts`, `onlyTransports`, `onlyCatering` — and every
    row of the thing whose own answer now equals the thing's goes back to following it (spec 07 part 14, rule 4).
    ⌘N (Mac) starts the new thing with none. On the Mac each row of pills is a stop of the page's Tab order since
    0.75 (Keyboard (Mac) below; until then Tab went past them).
8. **Kept at home** — band (`thing-heading-kept`); since 0.64 CHOSEN, never typed (his word, 6 Oct 2026: "Can we
   turn Kept at home into a drop-down … so that we have a list to choose from? If we write it this way, it's a
   possibility that the naming convention skews"). The first drop-down, which the others copy — rebuilt on
   `DropDown` the same release, its names kept: a field-like button (`thing-storage`, value = the words shown: the
   place, or "Not said" (grey) when none; a ▾ mark) that opens a list beside it (container `thing-places`): "Not
   said" (`thing-place-none`, the component's `blank` row), his places in his order (`storagePlaces()`,
   `thing-place-N`), the place the thing already names when it is none of his — compared by `normName` — at the end
   (`thing-place-other`, the component's `other` row); the chosen one ticked; a tap takes it and closes the list.
   At its foot (the component's new-entry foot) "A new place" (`thing-place-new`) and Add (`thing-place-add`; blank
   → "Type the place first." under it, `thing-place-add-needs`): a place he has already (same `choiceKey`, as the
   list shows them) is simply chosen; a new one is the list's last row, ticked, and joins Your choices' places on
   Save (0.69 — until then it joined at once, through `addPlace`, and stayed after Cancel); the list closes. Until 0.64: a free-text field with his places as pills under it. (In the first 0.64 build its value
   was the stored place, "" for none; on the component it is the words shown, "Not said". Its list was fixed ABOVE
   the field; it now goes where there is room.)
9. **Usually packed in** — drop-down (0.64; band `thing-bag-title`, field `thing-bag`, list `thing-bag-list`):
   `bagNames()` = his own bags, in his bag list's order (the 17 built-in names only while he has none — then
   "Checked luggage" is `-2`; 0.64) (`thing-bag-N`); then the bag the thing names when it is none of those (a row
   in the count, ticked — not the component's `other` row, so the ids stay as the pills' were); then **"No bag"**
   LAST (value "", grey — the same "no bag" a bag's delete can leave; 0.62). Single choice; a bag named in other
   capitals ticks the offered spelling (`ThingEditor.bagChoices`, given the bags as the list shows them by key and
   words since 0.69). A long list (17 bags) scrolls inside the list, which opens scrolled to the ticked row. His own
   bags (not the 17 built-in names) take the tools, "A new bag" at the foot (0.69) — see below.
9a. **Pocket** (0.69, stop B of his idea plan: "A thing can have a usual pocket ('Backpack · front pocket'), so
   most need no tap at all") — a second drop-down right under Usually packed in, **while the bag chosen there is
   one of his own** (`takesPockets(bag:)` — it has a record to keep pockets on; until 0.73 only while it HAD pockets;
   band `thing-pocket-title`, field `thing-pocket`, list `thing-pocket-list`):
   first **"Just in the bag"** (value "", grey, `thing-pocket-none`), then the bag's pockets in its order
   (`thing-pocket-0…`), matched by `normName`. Choosing another bag clears the pocket unless the new bag has one of
   that name. The bag's pockets take the tools and "A new pocket" (0.69, below); a bag with none yet (0.73) shows
   the list with only "Just in the bag" and the foot, where its FIRST pocket is made — held until Save like any new
   entry, then made on the bag (`addPocket`) and chosen. No bag, a built-in name he does not have and a bag made at
   Usually packed in's foot and not saved yet (its `addedKey`) have no Pocket list. Kept on the draft (`extra.usualPocket`) and saved with the page (`thing.extra[USUAL_POCKET_KEY] =
   draft's`); Cancel keeps nothing. A trip line ticked in this bag then gets this pocket by itself (spec 03,
   "Bag pockets on a trip").
10. **When** — drop-down (0.64; band `thing-when-title`, field `thing-when`, list `thing-when-list`), one row per
    step of `timeline()` as the page holds it (id stored, label shown; `thing-when-N`). A thing with no step, or one this device does not
    know, ticks no row; the field then says "Not said" (grey) or the raw id. Tools and "A new step" (0.69) below.
11. **Weight** — band "Weight, in grams (0 = not known)" (`thing-heading-weight`); field (`thing-weight`),
    placeholder "0"; when Save found it unreadable, "The weight must be a number of grams, like 250 or 12,5."
    under it in red (`thing-weight-problem`, 15 semibold; gone as he types). On the Mac (0.68) kilos may carry their
    unit — "1,2 kg", "1.2kg", "0,35 kilo", "250 g" — read by `readGrams` (always grams), and the line says "The weight
    must be grams, like 250 or 12,5 — or kilos with their unit, like 1,2 kg."; the iPhone reads grams as before.
11b. **Inside / In a kit** (0.70, spec 07 part 9; `ThingKitPart.swift`, in its own file so the page's code stays
    its own; the page holds a `KitDraft`, filled when it loads a thing (`load(id)`, so ⌘↓ ⌘↑ on the Mac load each thing's own), written in Save's `model.change` FIRST — nothing is
    stored before Save, Cancel leaves the kit as it was). Not shown for a bag or a to-do.
    - **A thing inside a kit:** band "In a kit" (`thing-kit-title`); "Inside the `<kit>`" (Body ink,
      `thing-kit-inside`); a switch "Taken out for now" (Callout semibold, orange tint, `thing-kit-taken-out`;
      Save → `setTakenOut`); when it is ALSO on a template on its own (`kitAlsoOn`, his bag list left out): "Also on
      `A and B` on its own — a trip packs the `<kit>` instead." (Subheadline orange, `thing-kit-also`). It cannot
      hold things itself (one level deep): no Inside.
    - **Any other thing:** band "Inside" (`thing-kit-title`). Holding nothing: "Is this item a pouch or a kit? Add the things
      that stay packed in it." ("A pouch or a kit? …" until 0.103; his words, 28 Oct 2026) (Subheadline muted, `thing-kit-none`). Each thing inside, in his order
      (`thing-kit-row-<n>`, value "taken out" / ""): its name (Body; muted and struck through when taken out, with
      "Taken out" in red under it), its weight × how many (Footnote mono muted, when it has one), what is worth
      saying about it (`Library.contentWarnings`: out of date, runs out within 60 days, care overdue or due soon —
      Footnote semibold red, `thing-kit-row-<n>-says-<k>`); at the right "Take out" / "Put back" (Footnote
      semibold orange capsule outline, `Metrics.chip` tall, `thing-kit-row-<n>-out`) and the ✕ disc
      (`thing-kit-row-<n>-remove`, `Metrics.compact` square: out of the kit for good, it stays one of his things).
      Then "Add from your things" / "Close the list" (Subheadline semibold orange capsule outline,
      `thing-kit-add`) opening, inline, a card (`thing-kit-picker`): "Find a thing" (`thing-kit-search`, with the ✕)
      and the first 8 things that can go in, A–Z (`thing-kit-pick-<n>`, label = the name; "in the `<other kit>`"
      muted for one that is in another kit — it moves; "Add" orange), then "`N` more — type to find them"
      (`thing-kit-more`) or "Nothing else can go in it." / "Nothing by that name can go in it."
      (`thing-kit-nothing`). A tap adds it to the end and empties the search. Offered: every thing but itself, his
      bags, to-dos, kits (a kit never goes inside a kit) and what is in it already (`kitRefusal`). Holding
      something: a switch "Check before each trip" (`thing-kit-check`; on a thing that held nothing when the page
      opened it shows ON as the first thing goes in — 0.76, unless he switched it off on this thing before; his press
      goes through `KitDraft.setCheck`) and "With what is inside: 170 g"
      (Subheadline semibold mono, `thing-kit-weight`, value = the grams) — the stored own weight plus the page's
      contents (a weight typed above counts after Save).
    - Save → `setKit(kitId:contents:takenOut:check:)` when the contents, the taken out or the check changed — `check`
      is the switch when he pressed it or it changed (a new kit's ON), else nil (the kit keeps its own word); a thing
      that was in another kit leaves it; nothing inside = a plain thing (the keys go, but his "off", 0.76).
    - The list's search and the thing lit in it live in the draft (`KitDraft.query`, `.lit`, 0.73) so the Mac's
      keys read them; `ThingKitPart.offered(_:thingId:draft:)` is the one list both the screen and the keys use.
      On the Mac (0.73): each row's Take out / Put back and ✕ (2-pt orange ring when the keys are on it), Find a
      thing (its border 2 pt orange) and the lit row (the page's orange at 18 % behind it, value "lit") — see
      Keyboard (Mac). A click on Take out, a switch, Add from your things or a row of the list moves the page's
      focus there (Add and a row of the list: into Find a thing).
12. **Brand** — band (`thing-heading-brand`); field (`thing-brand`), placeholder "e.g. " and a clothing brand
    (see the code).
13. **Colour** — band (`thing-heading-colour`); field (`thing-colour`), placeholder "e.g. Black".
14. **Condition** — drop-down (0.64; band `thing-condition-title`, field `thing-condition`, list
    `thing-condition-list`): "Not said" (value "", grey; `thing-condition-0`) then each live condition by label,
    storing its id (`thing-condition-N`). The ticked row is `conditionId(for:)` of the stored value, so a thing still
    holding a label ticks its condition too. Tools and "A new condition" (0.69) below; "Not said" has none.
11a. **Care** (0.62; a drop-down since 0.64: band "Care" `thing-care-title`, field `thing-care`, list
    `thing-care-list`): "None" (0), "Every month" (30), "Every 3 months" (90), "Every 6 months" (182), "Every year"
    (365), "Every 2 years" (730) (`thing-care-0`…`-5`; an interval of his own, e.g. 45 from the web app, adds the row
    "Every 45 days"); under the field a growing field "What to do, e.g. Wax the leather" (`thing-care-notes`, 1–6
    lines, 18 medium) — the care notes.
15. **On a plane** — since 0.104 a row of Before a trip (item 3b): two pills, the ids as below. Until 0.104: band
   (`thing-heading-plane`); two switches (orange tint): "Liquid" (`thing-liquid`) and "Not allowed in the
   cabin" (`thing-restricted`), Callout semibold — their words only since 0.64 (his word, 6 Oct 2026: "Delete the
   explanations for liquid and not allowed in the cabin"; they said "In the cabin: 100 ml at most, in the clear bag."
   and "A knife, tools, gas — it goes in the hold.").
15a. **Battery** (0.75, spec 07 part 15 — his ask of 13 Oct 2026, "Add a tick box for each item: Contains battery")
   — since 0.104 the first row of Before a trip (item 3b), one pill "Charge before a trip". Until 0.104: band "Battery"
   (`thing-heading-battery`); one switch (orange tint), `thing-battery`: the drawn battery mark
   (`ToChargeCard.battery`, 18 pt, orange) and "Has a battery — charge before a trip" (Callout semibold ink). Reads
   and writes the thing's `battery` extra key (true, or absent — never false); NOT the web app's `charging` flag (the
   table's Charges column, which a charging cable carries too). A thing with a battery is on a trip's **To charge**
   (the last part of Before you go since 0.77) from the day before the trip (spec 03).
16. **Valid until** — since 0.104 the last row of Before a trip (item 3b: the hint on the date's line, the distance
   Subheadline bold, the pills Footnote, the long line below gone). What it does, as before — until 0.104 under its band
   (`thing-heading-valid`):
   - No date: the pill "Add a date" (`thing-expiry-add`; 15 bold orange, orange 1.4 outline, min height 36) →
     sets the date to TODAY.
   - With a date: a compact date picker (`thing-expiry`) and "Remove the date" (`thing-expiry-clear`, 15
     semibold muted) on one row; under it the distance in words (`thing-expiry-distance`, 20 heavy; red once the
     date is past, ink otherwise) = `distanceWords(from: today, to: expiry)`; then five quick pills
     (`thing-expiry-quick-0` … `-4`): "+1 month", "+6 months", "+1 year", "+5 years", "+10 years", each setting the
     date to `addMonths(today, 1/6/12/60/120)`; the pill equal to the current date is filled orange with white
     bold words and the selected trait.
   - Always (until 0.104): "The trip warns before it runs out — a document (Documents & money) six months ahead." (14
     muted) — since 0.104 the short hint beside the date (item 3b).
   - **Mac (0.68)**: the date is TYPED, in a field where the date picker stood (`thing-expiry`, 230 wide — in Before a trip 120 to 230, as the sheet allows, 0.104 — Body with
     even digits, placeholder "2027-06-30, 30/6 27 or +6m"), on one line with "Add a date" (no date) or "Remove the
     date"; the distance and the quick pills under it as on the iPhone. What he types is read when he leaves the
     field (Tab, a click elsewhere) or saves (`readDate`, spec below): "2027-06-30"; "30/6 27", "30/6/2027", "30.6.27";
     "30/6" (the next 30 June); "+6m", "+1y", "+10y", "+2w", "+30d" (from today; a month on as the "+1 month" pill
     counts it); nothing = no date. Anything else: "Not a date: type 2027-06-30 or 30/6 27, or +6m, +1y." in red under
     it (`thing-expiry-problem`), and Save refuses until it is right. The field follows the date when a button sets it.
17. When a save was refused: the problem in red (`thing-problem`, 15 semibold): "A thing needs a name." or "You
    already have a thing called that."
18. The page's general note — since 0.104 ONE small line at the very foot, after Delete thing: "A change reaches all its
    templates · past trips stay as packed" (Caption muted, one line, shrinking to 80 % before it would wrap;
    `thing-foot-note`). Until 0.104 it stood over Duplicate in two lines: "A change here reaches every template it is
    on. Past trips keep what they were packed with." (14 muted).
(The order is his, 6 Oct 2026, release 0.64: Kind of thing after Notes (since 0.90 after Photos, item 3a), Whose it is under it, On these templates
moved up, When with Usually packed in, Condition under Colour, On a plane and Valid until at the foot — Battery
between them since 0.75; since 0.104 (his order of 28 Oct 2026) Battery, Also pack, Remember, On a plane and Valid until
in Before a trip right after Notes, Photos under it, Care last.
UI `testAThingsPageReadsInHisOrderAndKeptAtHomeIsChosen` reads every heading's place: Name, Notes, the five rows,
Photos, Kind of thing … Care.)
18b. **Duplicate this thing** (0.92 — his yes of 19 Oct 2026 to "Duplicate a thing: the same as Duplicate bag, for any
    thing — handy for near-copies like a second charger or a spare cable"): after Care (and the refusal of item 17),
    before Delete (until 0.104 after the note of item 18, which is now under Delete) — calm and outlined exactly as a bag's page's Duplicate (A bag's page, 6b): a full-width button at least 56
    tall, a 1.4-pt Care orange ring, corner 12, "Duplicate this thing" (Body semibold orange) over "Its details and
    templates — not its photos or trips" (Footnote muted, centred); id `thing-duplicate`. Absent on a bag's own thing
    page (Its details — a bag is duplicated on its page, onto Your bags) and on a thing being made (⌘N, Mac).
    - **A tap**: the page is SAVED first, exactly as Save saves it (`commit`; a weight, date or name it refuses keeps the
      page and says why, as Save does — nothing is copied); then `Library.duplicateThing(id:)` in one change; the list
      the page came from is told (`made` — Your things shows the copy under Just added, as a thing made with ⌘N); and
      the page turns to the copy at once (`shown`, `load`): scrolled back up to Name (`ThingEditor.nameKey`, "key-name"
      — the Mac keys' own scroll id) with the name ("Headlamp 2") **selected and holding the keys** — the iPhone 0.35 s
      after the turn focuses the field and 0.1 s later selects the whole name (`TextField(text:selection:)`, its own
      `naming` focus); the Mac lands the keys' focus on Name (`land(.name)`, which selects the words, 0.25 s after) —
      so what he types replaces it. Then Save or Cancel as on any thing's page (Cancel leaves the copy as made); ⌘↓ ⌘↑
      go on from it as from a thing made with ⌘N.
    - **The copy** (PackingLibrary/ThingDuplicate.swift — ONE copy for things and bags; `duplicateBag` is the same
      record with its own place): a NEW thing, `duplicateName(of:)` ("<name> 2", or the next number no thing of his has;
      a copy of a copy counts on from the original), **copied** (`copyRecord`): kind of thing, whose it is, kept at
      home, usually packed in and its pocket, When, its own Only on some trips (`onlySeasons`… keys), weight, brand,
      colour, condition, care (what to do, how often), Liquid, Not allowed in the cabin, Has a battery, Valid until,
      Notes, how many, when bought, price, link, warranty — and any key a later version adds; **not copied**: its photos
      (`photos`, `thumb`), its trips (a trip's lines carry the original's name), its review counts (`stats`), Refine's
      Keep it, its serial number, the care log (last done, the log), retired, the kit it is in (`kit` — a thing is in one
      kit at most) and, for a kit, what is inside it (`COPY_LEAVES`: `kitContents`, `kitOut`, `kitCheck`, and a bag's
      `bagEditedAt`).
    - **Its templates** (decided by the build: a near-copy — a second charger — is packed where the first is): on EVERY
      template the original is on (not the bag list), each of the original's rows copied (`copyRow`) with the row's own
      answers — its section, its bag, When and how many there, its note, its conditions and its own Only on some trips
      (`onlyAnyHere`) — with an id of its own and in no kit (`kit` ""), right after the original's row under the same
      heading (`moveRow`, which renumbers the template's rows); a thing on a template twice is copied twice. A trip
      already made is never joined (`followThing` only rebuilds lines a thing already has); the next trip built from
      those templates packs both.
    - Tests: model `ThingDuplicateTests` (4: what is and is not copied, the rows right after the original's with their
      answers, no trip joined, records and a backup keep it; the names counting on and a thing twice on a template; a
      kit's copy holds nothing and a thing in a kit is copied outside it; a bag goes the bag's way) — seen RED with the
      photos copied ("the photos were copied"), the rows not copied ("the copy is not on the original's templates"), a
      row's kit kept ("the copy joined the original's kit"), the rows at the end of the template, the kit's contents kept,
      and a bag copied as a thing ("a bag's copy joined its templates as a thing"). UI
      `testAThingIsDuplicatedOnItsTemplatesAndOpensReadyToBeNamed` (`-uiTesting`, the Headlamp: a photo taken and Notes
      typed, Duplicate — "Headlamp 2" opens, "Spare headlamp" typed at once replaces the name; the typed Notes, the kind
      and the Garage came along, no photo; on Common base and Hiking, not Swim, Lights on Hiking; saved, it stands right
      after the Headlamp under Lights on Hiking's page) — seen RED with the selection planted out: "the copy's name was not
      selected for typing: 'Headlamp 2Spare headlamp'".
19. **Delete** — absent for a bag (a bag is deleted on its own page). Otherwise the small "Delete thing"
    (`thing-delete`); pressed, it becomes a card (card colour, red 1 pt border, radius 12): "Delete
    “`<name being edited>`”?" (16 heavy) and "It is on none of your templates. Trips you already packed keep it."
    or "It leaves your `A, B and C` template(s). Trips you already packed keep it." (15 medium; names joined
    "A", "A and B", "A, B and C"); "Keep it" (`thing-delete-no`, 16 bold ink) closes the question; "Delete the
    thing" (`thing-delete-yes`, 16 heavy white on a red capsule, min height 40).

**His lists inside their drop-downs (0.69)** — his ask of 7 Oct 2026: "work on all the drop-downs so that they can
be edited, changed, added, and deleted from within the drop-downs." What 0.68 gave a Section list (item 6a), every
pick-one list whose choices are HIS OWN gets, on the iPhone and the Mac: Kind of thing (`categories`), Whose it is
(`owners`), Kept at home (`places`), Usually packed in (`bags`, his own only), Pocket (`pockets` of the chosen bag),
When (`phases`) and Condition (`conditions`). Care is not one of his lists (a number of days) and stays as it was.
- ONE mechanism: `DropDown`'s row tools (spec 06 §21), fed by `ChoiceDrop` (`Screens/ChoiceDropDown.swift`) from the
  page's held `ChoiceEdits` — one per list (`choiceLists`, keyed by the list; a bag's pockets as `pockets:<bag>`). The
  look and ids are the Section list's: on each of his rows a pen (`<row>-rename`), ↑ ↓ (`-up`/`-down`) and a quiet red
  Remove (`-remove`); the rows that are not his list's ("Not said", "Both have one", "No bag", "Just in the bag", a
  value from the web app) have none. Whose it is has no arrows: owners are A–Z. **Drag and drop (0.70):** every row
  with ↑ ↓ also has a grip ≡ at its LEFT (`<row>-grip`, `ReorderGrip`, spec 06 §21): hold it and drag; each place
  passed is one press of ↑ / ↓ (held until Save, as they are). Whose it is has no grip. **iPhone: drag only (0.72)**
  — his answer, 8 Oct 2026: "Drag and drop on the phone as well." The iPhone shows no ↑ ↓ (`ReorderArrows`, spec 06
  §21): a row is grip · name · pen · Remove, and a long name ("Pharmacy / meds", "Comfort & misc") stays on one line.
  The Mac keeps ↑ ↓ for the keys.
- **Rename**: the row becomes a field (grey words "Name"); Return takes it unless `choiceNameProblem` says what is
  wrong (under it, `-name-needs`): "Type a name first.", "You already have <entry>." (as the list shows them; a
  removed one still counts), "Some of your things already say <name>. Pick another name." (a place, owner or kind —
  it would merge them), "You already have something called <name>." (a bag: bags are joined by name).
- **Remove** asks first ("Remove <entry> from your places? Nothing uses it.", `-ask`, Remove `-remove-yes` / Keep
  `-remove-no`) — but only while nothing uses it. In use, there is no question: the list says what uses it, Your
  choices' own words (`ChoiceUse.refusal`: "Garage is still used by 2 things, so it stays."; a step also counts
  trips and templates; a pocket the trip lines packed in it), in the same card (`-refused`), and **OK**
  (`-remove-no`). The page's own thing counts by what the page says, not by what it had (`except`/`pageSays`).
  A bag goes from here only as its page would let it go without a question (nothing packed in it, on no trip, on
  none of his templates as a thing he packs); otherwise the card says so ("… Its page asks where they go instead.")
  and offers **Open the bag** (`-open`), which closes the list and opens the bag's page (`BagDetail`) over the
  thing's. **A kind of thing his things still have (0.107)** is not refused: Remove closes the list and the page asks
  with the card of Your choices — how many have it, Move them to, "Nothing is kept until you press Save." — and holds
  the removal (struck out, Put back) until Save, which moves every thing and trip line of the kind; this thing takes
  the kind chosen at once (spec 07 part 13, "0.107"; the card: spec 06 §2.4). Documents & money has no tools here (Before
  you go reads it); Reminders has them since 0.107, its pen refused (the app gives that kind to its reminders).
- **"A new …"** at every foot: "A new kind" ("Type the kind first."), "A new owner" ("Type the name first."), "A new
  place", "A new bag" ("Type the bag's name first."), "A new pocket" ("Type the pocket's name first."), "A new step"
  ("Type the step first."), "A new condition" ("Type the condition first."). One he has (as the list shows them) is
  simply chosen; a new one is the list's last row, chosen, with the tools of any other (renamed, moved, taken back).
  **The first entry (0.73):** a list with none of his entries yet still opens, so its foot makes the first — Whose it
  is with nobody named anywhere, and Pocket for a bag of his with no pockets (items 5 and 9a).
- **Held until Save**, like the sections: the list shows itself as it will be (`choicesAsEdited`), Cancel leaves every
  list as it was. Save, in its one `model.change`: the sections, then `applyPageChoices` (each list's renames, new
  entries and order — a bag's pockets before the bags), then the thing with its choices FOLLOWED (`choiceValue`: a
  renamed entry's new name, a new one's key), then `applyPageRemovals` (an entry still in use by then stays). Every
  change goes through the list's own function — `renameChoice`/`moveChoice`/`addChoice`/`removeChoice` (the same
  Your choices now calls), `renameThing` (a bag: `renameBagEverywhere` carries things, rows, trips, scale readings and
  photos; its pockets are on the bag), `addBag`, `moveBag` (Arrange's `moveRow`, within one heading of Your bags),
  `renamePocket`/`movePocket`/`addPocket`/`removePocket`. A place keeps its printed code across a rename
  (`renameChoice` gives it its code first). "This is me" follows an owner's rename. ⌘N's next thing starts from the
  names as saved.
- On the Mac the keys reach the tools as in a Section list: Tab steps through the lit row's tools (pen, ↑, ↓, Remove;
  Remove and Keep while asked; OK and Open the bag when refused), Space or Return presses. Letters in Kind of thing,
  Whose it is, Usually packed in, When and Condition now go by a name's START only (a list with a new entry, as Kept at
  home since 0.68): "rink" is offered as "A new kind: rink", no longer finding Food & drink inside a word.
- Tests: model `ChoiceEditsTests` (14, PackingLibrary; 17 since 0.73); UI `testKindOfThingIsChangedInsideItsList`,
  `testKeptAtHomeIsChangedInsideItsListAndCancelUndoes`, `testUsuallyPackedInIsChangedInsideItsListAndABagInUseOpensItsPage`,
  `testWhenIsChangedInsideItsListOnATemplatesRow`, (0.73) `testTheFirstOwnerIsMadeInsideWhoseItIs` and
  `testABagWithNoPocketsMakesItsFirstPocketOnAThingsPage` (iPhone) and `testHisListsAnswerTabAndSpaceOnTheMac` (Mac); spec 07
  part 13 has the planted faults.

The headings are `HeadingBand`s in orange (violet for On these templates); a drop-down's field is Body, `Metrics.tap`
tall (36 on the iPhone, 26 on the Mac), card-filled with a hairline like the text fields; the pills of On these
templates Subheadline, `Metrics.chip` tall.

**Behaviour.**
- On appear the page copies the CATALOGUE item (not a template's resolved row) into a draft, and the set of
  template ids it has memberships on. Everything edits the draft; nothing is stored before Save.
- Weight field (0.62): its own text, filled on appear with `amountText(weight)` ("" for 0, whole grams without
  a point, otherwise up to two decimals — 88.7 stays "88.7"); typing is never rewritten, so "12," and "12."
  survive. Read on Save by `readAmount`: a comma or a point, empty = 0, anything else (letters, a minus,
  "1e3") = not a number. Untouched, the stored weight is kept exactly.
- **Save**, in this order: (00, Mac) Valid until as typed: no date → its line, NOTHING saved. (0) the weight: unreadable
  → the line under the weight field, NOTHING saved, the page stays open. (1) when the trimmed name differs from the stored name — and (0.93) from the name the page opened with — `renameThing` — on refusal
  the problem line shows and NOTHING else is saved (the page stays open). On a NEW thing's page (⌘N, Mac) the name
  makes the thing instead (`addThing`; blank → "A thing needs a name.", one he has → "You already have a thing called
  that.", nothing made). (2) One `model.change`: first each template's section edits (`applySectionEdits`, item 6a),
  then `updateThing` setting storage (trimmed), category, container, the usual pocket, phase, ownedBy, condition, weight, manufacturer
  (trimmed), color (trimmed), note (trimmed), liquid, restricted, the `battery` key (0.75), expiry, and — only when how often or the notes
  differ from the record — the care record (`normalizeMaintenance` of the old record with the new interval and
  trimmed notes: its log, last service and link kept; nothing said = no record); then for every template of
  `templatesForThings()` `setOnTemplate(on: chosen)` (a new membership goes to the bottom; an unticked template
  loses the membership; the bag list membership is never touched); **since 0.93 each of these only where the page
  CHANGED it** (below); then (0.64), for every template it is on now
  whose Section was CHANGED on the page (the choice differs from what it showed on opening; a template lit in this
  edit counts from No section), `Library.setThingSection(itemId:templateId:section:newSection:)`
  (PackingLibrary/ThingSections.swift) with the chosen section id — or, for a typed one, "" and its name. (3)
  Close. Rename and update are two commits; each runs `followThing`, so open lines on trips still ahead follow.
- **Only what the page changed is written (0.93, the outside review of 0.92 — his "fix 1, 2 and 6", 20 Oct 2026).**
  Until 0.93 Save wrote every field above as the page had it — the page's copy from when it opened — so a change
  made on the other device while the page was open (its bag, say) went back when only the notes were changed here.
  Now the page compares with what it loaded (`atLoad`, the `ThingKept` of 0.92 — only when it is THIS thing's: a
  thing made on the page with ⌘N, or a page whose `atLoad` is another thing's, writes everything as before): the
  fields go through `Item.takePage(opened:page:)` (PackingLibrary/ThingPageSave.swift) — each of storage, category,
  container, the usual pocket, phase, ownedBy, condition, weight, manufacturer, color, note, liquid, restricted,
  battery and expiry is set only where the page's value (followed through the drop-downs' own list changes and
  trimmed, as written) differs from the loaded one put through the same; the weight counts as changed only when its
  TEXT differs from the text it loaded; the name only when it differs from the loaded name; the care record only when
  how often or the notes differ from what loaded; Only on some trips (`setThingLimits`) only when the pills differ
  from what loaded; each template on or off only where its tick differs from what loaded (one the other device put it
  on meanwhile stays). Sections were already written only where changed (above), and the kit only where its part
  changed (`KitDraft.save`) — since 0.95 (residual of the outside review) onto the kit as it is THEN: the contents and
  the ones taken out as the page opened and as it leaves them go through `Library.kitFromPage` (the list rule of spec
  01 §5: a thing the page put in, took out or moved goes in; one the other device put in meanwhile stays — until 0.95
  the page's whole list was written and it was gone; taken out: what the page changed, the rest as kept), then
  `setKit`. Test: model `PageChangesTests.testAKitsPageSavesWhatItChangedOntoTheKitAsItIsNow` — seen RED on 0.94:
  `("["id-6"]") is not equal to ("["id-10", "id-6"]") - a thing put in on the other device was lost`. Since 0.102
  (warn instead of merge, spec 06 §20c) Save first asks when what the kit holds changed on the other device
  meanwhile and the merge would not give the page's (`KitDraft.crosses` → `Library.kitPageCrosses`): "Changed on your
  iPhone meanwhile", "What the Camp pouch holds", Keep both (the merge) or Keep mine (`commit(kitMine:)` →
  `KitDraft.save(mine:)`: the page's contents and the ones taken out, whole). UI
  `testAKitChangedOnTheOtherDeviceWhileItsPageIsOpenAsksAtSave`. A field changed on both: the page's (Save is the later word). Tests: model
  `ThingPageSaveTests.testOnlyWhatThePageChangedIsWritten`; UI `testAThingsSaveKeepsTheBagChangedOnTheOtherDevice`
  (iPhone; `-bagOnReturn Map "Checked luggage"` plays the other device as the app comes back to the front: the Map's
  notes typed, the app put away and back, Save → the notes kept AND the Checked luggage) — seen RED on 0.92:
  `("Carry-on / hand luggage") is not equal to ("Checked luggage") - Save put back the bag the page opened with`.
- `setThingSection` stores what the row editor's Save stores for its Section (`saveRow`): the FIRST place's
  `section` (via `updateMembership`), and nothing else of the place. A typed name (trimmed, not blank) wins over the
  id: the template's section of that `normName` is used, or a new one is made then (`addSection`, appended to the
  template's sections). Then `followThing(id:)`, as `saveRow` does: on trips still ahead (not reviewed, not over),
  the thing's lines that are not ticked, not added by hand and not changed on the trip are rebuilt from the
  templates — so their `section` (the section's NAME, spec 03) follows, and a trip sorted by Section shows the line
  under its new heading at once. Ticked lines and finished trips keep their old heading. The trip's line comes from
  the FIRST template that holds the thing (`buildTotalEntries`; the base template before the ticked ones): a
  section set on Hiking does not move a line that came from the base template (the sample's Headlamp). It returns
  whether anything changed, and is a NO-OP — no write, no section made, no trip touched — when the place is already
  in that section (by id, or a typed name of its own section), when `section` is not one of the template's, when
  the thing is not on it, or the template is unknown.
- What happens to existing trips: nothing is rebuilt but the thing's open lines on trips still ahead (above); a
  trip already packed, reviewed or over keeps the headings it was packed with.
- If the thing no longer exists when Save is pressed, the page just closes.
- Delete the thing: closes the page FIRST, then `deleteThing(id:)` (memberships and kit entries go; trips keep
  their lines; since 0.90 its photos' records go too, each unless something else still shows it — until then they
  stayed behind, and Worth a look called them "left behind by a deleted trip" a day later).

**Data.** The catalogue item (`items` record) and its memberships (`memberships` records). The bag's `cabin`
extra key is preserved untouched (the draft is the whole item). Photos (0.90, item 3a): the thing's own `photos`
(ids) and one `photos` record per picture, written at once, not by Save (PackingLibrary/ThingPhotos.swift; spec 01
§1.10).

**iPhone vs Mac.** Mac: at least 520 × 600. The date picker is the platform's compact picker on the iPhone; on the Mac
(0.68) the date is typed (item 16). Everything in **Keyboard (Mac)** is the Mac's only — his answer of 7 Oct 2026: "Mac
only. The iPhone stays as it is." (The Section tools of item 6a are on both.)

### Keyboard (Mac) — a thing filled in without the mouse (0.68)

**Origin.** His priority, decided 7 Oct 2026 on the concept page "Fill in a thing without touching the mouse" (Tab
walks the page top to bottom, every field included; each kind of field answers the same few keys; Save and the next
thing one key away), with his three answers: **Return saves the page**, from any field except Notes and an open list;
**⌘N carries over** Kind of thing, Whose it is, Kept at home, Usually packed in, When and the templates; **Mac only**.
Every key works on a Swedish keyboard: none needs ⌥, [ or ] (keys are read by their place, `keyCode`, and letters by
what they type).

**How it works** (`ThingKeys.swift`; the page's half in `ThingsScreen.swift`, extension `ThingEditor` under `#if
os(macOS)`). The page keeps its OWN field in focus (`at: ThingField?`) and reads every key before the window does
(`KeyMonitor`, `NSEvent.addLocalMonitorForEvents(.keyDown)`, started when the page appears and stopped when it goes),
for its own window only — or for the list one of its drop-downs has open (a popover is a window of its own). So the
order and the keys are the same whatever the Mac's "Keyboard navigation" setting says: with it off (the Mac's default)
the Mac's own Tab skips every drop-down, pill and switch; with it on it would stop on every button too. A TEXT field in
focus is also the window's first responder (`@FocusState typing`), so typing in it is the Mac's own; a drop-down, the
templates and a switch are reached by the page alone (the window then has no text field in focus). A click moves the
focus too: into a text field (the focus follows `typing`), on a drop-down's field (`DropDownKeys.clicked`), a pill or a
switch (a tap gesture beside its own). A text field left for nothing (a click on empty space) takes the ring away.

**The order Tab walks** (`fieldOrder()`; Shift-Tab back; round from the last to the first and back): Name · Notes ·
(0.104, Before a trip, while it is open — item 3b) Has a battery (`thing-battery`, scroll id `key-battery`) · Liquid ·
Not allowed in the cabin (scroll id `key-plane`) · Valid until (scroll id `key-expiry`) · Kind of thing · Whose it is (always since 0.73; until then when anyone was named) · On these templates (when he has any) · the Section of each template
lit, in the pills' order (one lit by the keys comes in at once; one unlit goes) · **Only on some trips** (0.75; item 7,
where the rows sit — until 0.75 Tab went past them): Season · Context (only while the page shows it: the thing on a
workout template, or a Context already said — a Context row gone while in focus: Tab goes on to Transport, Shift-Tab
back to Season) · Transport · Food (`ThingField.limit(TripLimit)`, the kinds as `OnlySomeTripsPills.kinds`; scroll ids
`key-some-<kind>`) · Kept at home · Usually packed in ·
Pocket (0.69, when that bag is one of his — since 0.73 one with no pockets too; `thing-pocket`, a drop-down like the others) · When · Weight · the kit part
(0.70; scroll id `key-kit`): Taken out for now (a thing inside a kit) — or, for any other thing, each thing inside
in his order (0.73; `kitOut(id)` then `kitRemove(id)`, scroll id `key-kit-row-<id>`): its Take out / Put back, then
its ✕; Add from your things; while its list is open, Find a thing (0.73, `kitFind`, a text field, scroll id
`key-kit-find`); and, when it holds something, Check before each trip — each ringed by `ThingKitPart(ringed:)`
(`KitDraft.picking`, so a newly loaded thing starts closed) · Colour (Brand until 0.115, when it went into the Details card; from 0.115 to 0.126 Tab did not reach that card at all — since 0.127 its text fields Brand · Model · Serial · Bought at · Price · Value today · How many come right after Before a trip, while the card is open; folded, Tab passes it and ⌘J opens it) · Condition · Care · What to do (Care's
notes) — the last (until 0.104 Liquid, Not allowed in the cabin, Has a battery and Valid until followed it). Before a
trip folded: its four are left out (Notes → Kind of thing); ⌘J (`fieldOrder(all: true)`) still finds them and opens
the frame (`land`); one of them in focus when a click folds the frame: Tab goes on from Kind of thing, Shift-Tab to
Notes. Also pack and Remember are not Tab stops (0.101). The list's rows are not Tab stops: ↑ ↓ in Find a thing
light them. A kit field gone from the order (a row ✕'d by a click, the list closed by a click) → Tab goes on from
Add from your things; ⌘↓ ⌘↑ to a thing without that row → its kit part's first field. Never: Cancel, Save, the date's buttons, Delete thing. The page opens with the focus in Name, the cursor at the
END of the name. The field reached by the KEYS is scrolled into sight (`ScrollViewReader`, ids `ThingEditor.scrollKey`); a
click moves the focus without scrolling (a pill clicked once scrolled the page under the next click — GitHub's Mac).

**What the focus looks like.** A 2-point ring in the page's orange: a text field's and a drop-down's own border
becomes 2 pt orange (1 pt `line` otherwise — the iPhone draws exactly what it did); a switch gets a rounded ring just
outside it (`focusRing`, nothing moves); On these templates rings the PILL the arrows are on, in the templates' violet,
2 pt just outside the pill (the concept's look; `Pills(cursor:)`) — and so does each row of Only on some trips (0.75;
`OnlySomeTripsPills(cursor:)`, its own pill per kind, `limitAt`). **The line at the page's foot** (under the scroll,
Footnote, 7 pt above and below, a hairline over it, `Theme.bg`): the field's name in orange semibold, then its keys in
muted — e.g. "Kind of thing   type to pick · Space opens · Tab next · Return saves". The keys of each kind:
- Name, Brand, Colour: "type · Tab next · Return saves"; Notes and What to do: "Return starts a new line · Tab next · ⌘S
  saves"; Weight: "grams, or kilos as 1,2 kg · Tab next · Return saves"; Valid
  until: "a date, 2027-06-30 or 30/6 27, or +6m, +1y · Return saves".
- A drop-down: "type to pick · Space opens · Tab next · Return saves" (Kept at home: "type to pick, or a new place …";
  a Section: "type to pick, or a new section …"); its list open: "↑ ↓ move · Return chooses · type to jump · Esc closes
  the list" (a Section's: "↑ ↓ move · Tab to its pen, arrows, Remove · Space presses · Return chooses · Esc closes").
- On these templates, and each row of Only on some trips (0.75): "← → move · Space turns it on or off · type to jump ·
  Tab next" (the field's name: Season, Context, Transport, Food); a switch: "Space turns it on or
  off · Tab next · Return saves"; Add from your things: "Space opens or closes the list of your things · Tab next ·
  Return saves"; a kit row's Take out / Put back (0.73): "Space takes it out or puts it back · Tab next · Return
  saves", its ✕: "Space takes it out of the kit for good · Tab next · Return saves"; Find a thing: "type to find ·
  ↑ ↓ move · Return adds it · Esc closes the list"; the ⌘J box: "type part of a field's name · Return goes there · Esc closes"; no
  field: "Tab goes to the fields · Return saves · ⌘N saves and starts a new thing · ⌘J jumps to a field".
- For a moment after ⌘↓ ⌘↑ at an end of the list: "Saved. That was the last (first) thing in the list." in place of
  the keys, until the focus moves.
Ids: the keys' words `thing-keys`; the field's name carries `thing-keys-at-<the field's control id>` (`thing-name`,
`thing-notes`, `thing-category`, `thing-owner`, `thing-lists`, `thing-section-<n>`, `thing-seasons`, `thing-contexts`,
`thing-transports`, `thing-catering` (0.75), `thing-storage`, `thing-bag`,
`thing-pocket`, `thing-when`, `thing-weight`, `thing-kit-taken-out`, `thing-kit-row-<n>-out`, `thing-kit-row-<n>-remove`,
`thing-kit-add`, `thing-kit-search`, `thing-kit-check`, `thing-brand`, `thing-colour`, `thing-condition`, `thing-care`,
`thing-care-notes`, `thing-liquid`, `thing-restricted`, `thing-battery`, `thing-expiry`, `thing-jump`; `none`) — what the tests read;
an id is never shown or spoken. The field's NAME for a kit row: "Lighter — Take out" / "— Put back", "Lighter — out
of the kit for good"; Find a thing: "Find a thing" (so ⌘J finds a row by its thing's name).

**Every key** (the page's window; a ⌘ key from anywhere on it, an open list included — it closes first):
- **Tab / Shift-Tab** — the next / previous field in the order above. A text field's words are SELECTED on arrival, so
  typing replaces them (the Mac's own way; the weight's "0" or "88" goes at the first digit); in Notes and What to do
  the cursor goes to the END instead, so a note is never typed over. (Selection is made a turn of the run loop after
  the field has the keys.)
- **Return** (and the number pad's Enter), no ⌘ ⌥ ⌃ ⇧ — **saves the page**, from any field, a drop-down and a switch
  included (as Save: a weight or date that is wrong, or a refused name, stops it and says why) — except: in **Notes** and in
  Care's **What to do** it starts a new line (`insertNewlineIgnoringFieldEditor`; What to do since his follow-up of 7 Oct
  2026); in an open list it chooses; in the ⌘J box it goes.
- **Esc** — cancels the page, as before (Cancel's `.cancelAction`) — except: in an open list it closes the list ONLY; in
  a Section's name being changed it leaves the name; in a Remove question it keeps the section; in the ⌘J box it closes
  the box and puts the focus back where it was.
- **⌘S** — saves (as Save). **⌘N** — saves, then a NEW thing's page: Kind of thing, Whose it is, Kept at home, Usually
  packed in, When and the templates lit carried over (each template's Section starts at No section; everything else
  as `newItem` makes it: no weight, no notes, no date); Name empty with the cursor in it; no Delete (nothing to delete
  yet). Saved, the new thing is made (`addThing`) and the page's list shows it (Your things: Just added). Esc / Cancel on
  a new page makes nothing. ⌘N again saves it and starts the next — things come in groups ("five dive things kept in
  the garage, so you only type the names").
- **⌘↓ / ⌘↑** — saves, then the next / previous thing of the list the page came from, the focus on the SAME field
  ("all weights is one field after another"; a Section of a template the next thing is not on → On these templates;
  Context where the next thing shows none → Season, 0.75).
  The list is taken as it stood BEFORE the save, so a thing that leaves it by being filled in (the table filtered to
  No weight) still leads to the one after it; a thing made here (not in that list yet) is looked up in the list after
  the save; things deleted meanwhile are skipped. At an end it stays (saved) and the foot says so. From a page opened
  elsewhere (a trip, a bag, the search, the review, the way home) there is no list: ⌘↓ ⌘↑ do nothing and the menu
  items are off.
- **⌘J** — "Jump to field": a small box under Cancel / Save (card fill, hairline, radius 12, padding 12): "Jump to field"
  (orange) and a field (`thing-jump`, 2-pt orange border) with the cursor in it; under it (`thing-jump-match`)
  "Return goes to <field>" for the best match, "No field is called that" (red) when none. Matching
  (`jumpMatches`): case ignored; fields with a WORD starting with what is typed first ("wei" → Weight, "val" → Valid
  until, "kind" → Kind of thing), then fields containing it; in the page's order. Return goes (and the box closes);
  with no match it stays; Tab does nothing there.
- **A drop-down in focus** (closed): **letters** pick the first row whose NAME starts with what was typed (capitals
  ignored), else the first with a WORD that does ("hand" → Carry-on / hand luggage), and only when none does, the first
  with it inside a word ("rink" → Food & drink) — chosen at once, the list stays
  closed; letters typed within a second add up ("food" → Food & drink; "fo" alone is Footwear, which comes first);
  after a second's pause they start afresh. **Space** or **↓** opens the list (↑ ← → ⌫ do nothing). A list that takes
  a new entry (Kept at home, a Section) goes by the NAME's start only (his follow-up, 7 Oct 2026: "Workbench" had
  passed through Bedroom wardrobe on its W): letters that start no name OPEN the list with the offer "A new place: <what
  was typed>" (or "A new section: …") at its foot, lit (`thing-place-offer`, `thing-section-<n>-offer`); typing goes
  on there with no pause limit, ⌫ takes a letter back, Space is a letter while a name is being typed (a space within a
  second of a letter, too, so "Garage loft" can be typed after Garage was picked by its first letters), and **Return
  makes it** — exactly as the list's foot does (`DropDownNew.add`: a place joins Your choices; a section waits for
  Save). A list opened by the keys shows the offer (before typing: "A new place: type its name", muted,
  `-offer-hint`) instead of the foot's field; opened by a click it has the field as before. Letters that already
  picked a row by its name's start keep it if the offer is then left with Esc.
- **An open list** — opened by the KEYS (a list opened by a click keeps its keys as before 0.68: its foot's field takes
  what is typed, and only Esc is the page's, closing the list only): **↑ / ↓** move the lit row (opened at the ticked row; lit = the list's
  colour at 18 % behind the row, scrolled into sight); **letters** jump to the first match; **Return** — or **Space**
  with nothing being typed — chooses the lit row (or makes the offer) and closes the list; **Esc** closes it only;
  **Tab / Shift-Tab** close it and go on to the next / previous field — in a Section's list Tab first reaches the lit
  row's tools: pen → ↑ → ↓ → Remove (Put back on a removed row; Remove → Keep while it is asked), ringed 2 pt in
  violet, **Space or Return presses** the one lit; past the last Tab closes the list and goes on, Shift-Tab before the
  row goes back. Pressed from the keys, the pen's field is typed by the PAGE's keys (the list's own window never gets
  them from the keyboard alone — GitHub's Mac): the name stands as if selected, the first letter replaces it,
  ⌫ takes one back, Return takes it (or says what is wrong), Esc leaves it; a pen CLICKED gives the field the keys
  itself (all but Esc, which leaves it). After ↑ ↓ the lit row goes with the section moved, so Space again moves it
  further; Remove asks with Remove lit (Space removes).
- **On these templates**: the arrows start on the first template lit (else the first); **← →** move along the pills
  (no wrap); **Space** turns the one lit on or off (its Section joins or leaves the Tab order); **letters** jump to the
  first template whose name starts so (within a second they add up); ↑ ↓ ⌫ do nothing.
- **A row of Only on some trips** (0.75) — exactly as On these templates: the arrows start on the first pill lit
  (else the first; each kind keeps its own — `limitAt`, cleared when the page loads another thing or ⌘N starts one);
  **← →** move along the row's pills (`OnlySomeTripsPills.options`: the app's words, then any stored word it does not
  know; no wrap); **Space** switches the one lit on or off (`OnlySomeTripsPills.toggle`, the same as a click — held
  until Save, which keeps it as a click's is kept); **letters** jump to the first pill whose words start so (within a
  second they add up: "w" → Winter, "pl" → Plane, "e" → Eating out); ↑ ↓ ⌫ do nothing; Return saves. A click on a
  pill puts the focus on its row and the arrows on it, without scrolling.
- **Liquid / Not allowed in the cabin**: **Space** turns the switch. So do **Taken out for now** and **Check before
  each trip** (the kit part).
- **The kit part** (0.70; rows and Find a thing 0.73): **Space** on a row's Take out / Put back switches it; on its
  **✕** takes the thing out of the kit for good (in the draft: Cancel brings it back) and the focus stays where it
  was — the ✕ of the thing that came up into its place, else of the one before, else Add from your things; on **Add
  from your things** opens the list — the cursor goes into Find a thing a turn later, once it is on the page — or
  closes it. **In Find a thing** (an open list, as a drop-down's): letters, Space and ⌫ are the field's (typing finds;
  a new search lights its first thing); **↓ / ↑** move the lit thing among the 8 shown (no wrap); **Return** (or
  Enter) adds the lit thing at the end — the list stays open, the search empties, ready for the next; the page is NOT
  saved; nothing found: nothing; **Esc** closes the list only and the focus goes back to Add from your things; Tab /
  Shift-Tab go on (the list stays open).
- **Has a battery** (0.75, spec 07 part 15): **Space** turns the switch, as Liquid's (the foot line: "Space turns it on
  or off · Tab next · Return saves"; ⌘J finds it by that name).
- Text fields: their own keys (⌘A, ⌘C/⌘V, arrows …); Tab, Return and the ⌘ keys above are the page's.

**The Thing menu** (`ThingCommands`, in the menu bar between View and Window, `.commands` on the main window group):
Save ⌘S · Save and New ⌘N · — · Next Thing ⌘↓ · Previous Thing ⌘↑ · — · Jump to Field… ⌘J — the Apple way, nothing
hidden, nothing to memorise. It acts on the thing's page in the window in front (else the last opened); every item is
OFF while no thing's page is open, and Next / Previous are off for a page opened from no list (`ThingKeys.shared`, the
open pages, refreshed when a window comes to the front). **⌘N stays File ▸ New Window everywhere else**: the page reads
its keys before the menus do, and only while it is open — and the UI tests' launch, which presses ⌘N when no window
shows, keeps working. (SwiftUI does not hand a menu item's `accessibilityIdentifier` to the menu; see Tests.)

**Edge cases.** Two pages open at once (the main window and the table's window): each reads only its own window's
keys. A save refused (wrong weight, date or name) stops ⌘N, ⌘↓ and ⌘↑ too, and says why. A thing deleted on the other
device while its page is open: Save just closes the page, as before. Escape still cancels a page whose Name has the
focus (the cancel shortcut comes before the field). The table's own keys are unchanged (its rows have none yet).

**Model** (PackingLibrary, `TableEdits.swift` / `DateWords.swift`, 0.68): `readGrams(_:) -> Double?` — `readAmount`
after taking off a unit at the end ("kilos", "kilo", "kg" ×1000; "grams", "gram", "g" ×1), spaces anywhere ignored,
capitals ignored; a unit with no number → nil; rounded to two decimals (1,2 kg = 1200, not 1199.999…); "" = 0.
`readDate(_:today:) -> String?` — trimmed and lowercased; "" → "" (no date); "+N" with d/day(s), w/week(s), m/month(s),
y/year(s) (N up to 4 digits; spaces allowed) → `addDays` / `addMonths`; otherwise 2 or 3 groups of digits split by "/",
".", "-" or spaces: a 4-digit first group = year-month-day; else day, month[, year (2 digits = 20yy, or 4)]; no year =
the next such day from today (today itself counts; 29 February → the next leap year; a day no month of the next eight
years has → nil); the day must exist in its month; anything else nil.

**Tests.** UI, Mac only (each skipped on the iPhone — "The keys of a thing's page are the Mac's"), every one seen red
with a fault planted first (0.68): `testTheThingPageTabsThroughEveryFieldInOrder` (the Map: opens in Name with the
cursor at the end — " case" makes "Map case"; Tab through all 21 stops in the order above — Season, Transport and Food
after its Section since 0.75, Before a trip's four after Notes since 0.104 — and round to Name; Shift-Tab
round to the care notes and back to Care; Tab to Has a battery and Space switches it; typing lands in Notes and Brand; Esc still cancels), `testADropDownPicksAsHeTypesAndOpensWithSpace`
("e" → Electronics with the list closed; "rink" → Food & drink, inside a word; "food" → Food & drink; Space opens; ↓ ↓ Return → Pharmacy / meds, the page
still open; ↓ opens, Esc closes the list only and keeps the choice; Tab → Whose it is, "r" → Robin; saved and kept),
`testKeptAtHomeMakesANewPlaceFromTheKeys` ("hall" → Hall closet, closed; "Workbench" → the offer, Hall closet still chosen, Return makes it; saved;
it joined his places), `testTemplatePillsAndSwitchesAnswerArrowsAndSpace` (→ Space: Swim on and its Section comes; "c"
Space: Common base on; Tab → its Section; Space turns Liquid, three Spaces leave Not allowed on; saved),
`testWeightAndValidUntilAreTypedFromTheKeys` (the Headlamp's 88 replaced by "1,2 kg" → kept as 1200; "+6m" lights +6
months, "in 6 months"; "30/6 27" → 2027-06-30; "soon" refused with the line; "+1y" and Return saves),
`testReturnSavesButNotInNotes` (Return in Notes makes "line one\nline two", in What to do "wax\nbuff", and the page stays; Return on Kind of thing
saves; ⌘S saves Colour), `testCommandNSavesAndStartsTheNextThingWithTheSameChoices` (⌘N carries Electronics, the owner,
Garage, the bag, When and Hiking, not the weight, no Delete, cursor in Name; Compass ⌘N Whistle ⌘S → 12 things, the
newest on top; Compass has Electronics and Hiking; ⌘N then Esc makes nothing; with no page open ⌘N opens a window),
`testCommandArrowsGoThroughTheListOnTheSameField` (the table filtered to No weight: Goggles 90 ⌘↓ Swim cap — on
Weight — 40 ⌘↓ Towel 300 ⌘↑ Swim cap still 40; past the last it says so; then the table says Nothing missing; Your
things from the Headlamp: ⌘↓ Hiking boots on Colour, ⌘↑ ⌘↑ Goggles with 90), `testCommandJJumpsToAFieldByName` ("wei"
→ Weight, its 60 replaced by 75; "val" → Valid until; "zzz" stays open and says so; Esc closes, the focus back),
`testTheThingMenuIsOnOnlyWhileAPageIsOpen`, `testTheSectionToolsAnswerTabAndSpace` (item 6a by keys),
`testTheKitPartIsWalkedByTheKeys` (0.73, `-uiTestingKits`, the Camp pouch: Weight → Tab → row 0's Take out, its ✕,
row 1's Take out; Space takes the cord out; on through row 1's ✕ and row 2's Take out to its ✕, Space removes the
plasters and the focus stays on row 1's ✕; Tab → Add; Space opens the list with the cursor in Find a thing; "map"
lights the Map, Return adds it, the page stays and the search empties; Esc closes the list, the focus on Add; Tab →
Check before each trip, Space switches it on; Tab → Brand, Shift-Tab back; Return saves; reopened, all three kept —
proven on GitHub's Mac), `testOnlyOnSomeTripsPillsAreReachedByTabAndSwitchedBySpace` (0.75, the Map — on Hiking only,
so no Context: Hiking's Section → Tab → Season, the foot "← → move · Space turns it on or off · type to jump · Tab
next"; → Space switches Winter on and leaves Summer off; Tab → Transport, Food, Kept at home; Shift-Tab back to Food;
saved and reopened, Winter kept and Summer off — proven on GitHub's Mac (13 Oct 2026: a probe running only the 0.75
tests, this one, the Tab-order test, the template pills and the four weather tests, 7 of 7 green; then the same job
planted the rows out of `fieldOrder()` — the 0.74 order — and both keys tests went RED: "Tab did not go on from the
Section to Season", and in the Tab-order test "Tab did not go on to thing-seasons"). Model:
`TypedEntryTests` (6: grams with or without a unit, what is no weight, the date written his ways, a date with no year,
a jump from today, nothing typed and nonsense). The Section tools on both: `testASectionIsRenamedFromAThingsPageAndKeepsItsThings`,
`testASectionIsMovedFromAThingsPageAndANewTripReadsIt`, `testASectionIsRemovedFromAThingsPageAndItsThingsStay`,
`testCancelLeavesTheSectionsAsTheyWere`; model `SectionEditsTests` (spec 04 §13a).

**Tests (+ New template…, 0.90).** UI `testANewTemplateIsMadeFromAThingsPageWithTheThingOnIt`: the sample has no
"Other Templates" area; on the Headlamp's page `thing-lists-new` opens `newlist-detail` with `newlist-made-when`;
"Beach day" Added → `thing-lists-0` says "Beach day" and is lit (A–Z before Common base); Save → Your things' row says
it is on Beach day; the Templates tab's summary changes, `templates-area-other` appears, `template-row-3` opens a page
whose name is "Beach day" and whose first row is the Headlamp. Seen red with the page's Save planted not to make the
new template: `the thing is not on the new template: 'Headlamp, Common base, Hiking · Garage'`. Day and night,
iPhone; the Mac by the probe.

**Tests (Section on a template, 0.64).** UI `testAThingsPageSetsItsSectionOnATemplate` (the Map, on Hiking only:
`thing-section-1` and no `-0`/`-2`; "Section on Hiking", "No section", under the pills; Swim lit → `thing-section-2`
"Section on Swim" appears, unlit → gone; the list: No section ticked, Lights `-0`, no `-1`, the foot's field; Lights
chosen and saved → on Hiking's page the Map is under Lights with the Headlamp, the boots under Everything else; the
trip still ahead, sorted by Section (spec 03), has the Map (`trip-line-6`) under Lights);
`testAThingsPageMakesANewSectionOnSave` (the Headlamp: Common base "No section", Hiking "Lights", ticked; photographed
closed and open; the Map: Add with nothing typed → `thing-section-1-add-needs`; "Navigation" typed and Added → the
field says it; Cancel → reopened, Hiking has no second section; typed again and Saved → reopened, "Navigation" is
`thing-section-1-1`, ticked; Hiking's page has ONE Navigation heading with the Map under it, the Headlamp still under
Lights). Model `ThingSectionTests` (6): a section set on one template only, and No section takes it out; a typed
section made once, a known name (any capitals) chosen, a typed name wins over the id; nothing written when nothing
changes (the same section, its name typed, another template's section, an unknown id, a thing not on it, an unknown
template — the library is equal before and after); a thing twice on a template sets its first place by order, not by
storage; a section from elsewhere reads as none and stays stored; the section reaches a trip still ahead (the
line keeps its id, `groupBy("section")` reads it) but not a ticked line or a trip that is over.

**Tests.** UI (0.64) `testThePickOneListsAreDropDownsThatChooseAndKeep` (on the Headlamp: all seven pick-one
lists are fields whose rows are not out before opening, On these templates is still pills; the Bag list opened and
photographed; Kind of thing row 7, Whose it is row 2, When row 3, Condition row 2 chosen — each list closes and its
field shows the row's words; saved and reopened, the four fields still say them and When's row 3 is ticked; then the
same on a template's row, spec 04 §7). The UI helpers `openDropDown`, `choose(app, prefix, n)` (opens, taps, sees
the list close and the field show the row's words, answers them), `chosen` (the field's value), `isChosen(app,
prefix, n)` (opens, reads the row's selected trait, closes on the ticked row) and `closeDropDown` are what every
test below uses to pick or read one of these. `testWhoseItIsOffersEachOwnerOnce` (Notes lie between Name and Kept
at home by frame; the "Kind of thing" heading ≥ 15 pt tall over a drop-down field `Metrics.tap` tall, less than 6
over; opened, `thing-owner-0` reads "Both have one" and the owners offered are exactly ["Kim", "Robin"]); `testValidUntilSaysHowFarAwayAndOffersQuickSpans` (no words without a date; Add a date → "today";
the five quick pills read "in 1 month", "in 6 months", "in 1 year", "in 5 years", "in 10 years"; saved +1 year
reads back and its pill is lit; Remove the date → no words); `testAThingsOwnDetailsAndItsListsAreChanged`
(Electronics and the Swim template are kept); `testAChangeToAThingReachesATripStillAhead` (a new bag reaches the
trip still ahead); `testAThingIsDeletedOnlyAfterAsking` (Keep it keeps; Delete closes and the count drops 10 → 9);
`testTheEditorsLeadWithTheirHeadings` (every heading id above exists except the owner's);
`testATripChecksTheCabinAndTheDatesBeforeYouGo` (Liquid off and Remove the date clear the trip's checks);
`testAThingOpensFromTheWayHomeAndComesBack` (Kept at home saved; Save and Cancel return to the way home as it
was); `testANoteMadeOnSiteReachesTheThing` (Notes hold "old note\nOn site D Mon YYYY: text");
`testHisOwnListsAreAddedAndProtectedWhileInUse` (a place typed in Kept at home counts as in use);
`testARowOfAListHasItsOwnAnswers` (a template row's own bag does not change the thing's `thing-bag-1`);
`testYourThingsListsAddsAndRenames` (rename); `testOneSearchReachesEverything` (search → page → Cancel);
`testARowOpensItsThingAndComesBackToTheSameSpot` (Colour from the table). Model: `DateWordsTests`
(`distanceWords`, `addMonths`, every quick choice reads back as itself from every day of two years).

UI (0.62) `testAThingsPageTakesDecimalsAPlaceNoBagAndCare` ("abc" → the weight line and the page stays; "12,5"
kept while typing and read back as "12.5"; the first of his places, chosen from Kept at home's list, is taken and
kept; "No bag" is the last row of Usually packed in, chosen, and still ticked when reopened; Every month (`thing-care-1`)
+ what to do → kept, and Care says "1 due soon"); `testAThingIsOfferedOnlyHisOwnBags` (0.64, -uiTestingChecks: the
opened bag list is his one bag then "No bag", nothing more); `testAThingsPageReadsInHisOrderAndKeptAtHomeIsChosen`
(0.64: every heading in his order; a new place made at the list's foot is taken, joins his places and is ticked;
"Not said" chosen → the field says "Not said"); `testTheFirstOwnerIsMadeInsideWhoseItIs` (0.73, was
`testWhoseItIsSaysWhereNamesComeFromWhenNobodyIsNamed`: every owner blanked by Change all → Whose it is is still its
list, "Both have one" and the foot; "Alex" made there is chosen, kept on Save and is his list's, with its pen);
`testTheTableOffersHisOwnBagsAndOwnersAndAConditionReachesToBuy` (a condition set in the table ticks
`thing-condition-4`).

**Not covered by a test.** The rename refusal messages; Brand; the hint and footer texts; that a bag has
no Delete; an interval of his own ("Every 45 days"); a drop-down's `-other` row for a kind of thing or an owner
none of the rows (no sample thing has one); where the system puts a list (under or over its field).

**`distanceWords(from:to:)` and `addMonths` (PackingLibrary/DateWords.swift).** "today", "tomorrow", "in `D`
days" (2–13), then whole weeks "in `W` weeks" up to two whole calendar months (with "in 1 month" for a month
and up to 4 weeks + days more, i.e. 1 whole month and < 5 weeks), "in `M` months" (2–11), "in 1 year", "in `Y`
years"; never rounded up (5 months 30 days = "in 5 months"). Past: "yesterday (out of date)", "`X` ago (out of
date)" with the same units. "" when either side is not exactly YYYY-MM-DD. `addMonths(ymd, n)`: a day the target
month lacks becomes its last day (31 Jan + 1 month = 28/29 Feb); years outside 0…9999 give "".

## Your things in Spotlight (0.92 — `PackingLibrary/SpotlightThings.swift`; the app's side: spec 06 §3d)

His yes of 19 Oct 2026 to the idea "Find your things in Spotlight: type 'headlamp' in Spotlight on the iPhone or
Mac and see the thing and where it is, without opening the app." Every thing of his is one result in the device's
own Spotlight; tapping it opens the app on the thing's page (`ThingEditor`, over Home — spec 02 section 3).

**Which things** — `Library.spotlightThings(today:)`: `thingRows()` (every thing of his — `ownThings`, A–Z as Your
things lists them) except a thing set to "Not in use" (`retired`), a to-do (`itemType == "reminder"`, e.g. one left on
no template) and a thing with a blank name. A bag is a thing: "Backpack" finds the bag (and opens the thing's page,
not the bag's page). One thing alone: `spotlightThing(id:today:)` (nil for no thing or one not shown).

**The result** — `SpotlightThing`: `id`, `title` (its name, trimmed), `place` (the line under the name), `keywords`,
`photoId` (its first photo on this device, `firstThingPhoto`; "" = none, and Spotlight then shows the app's icon).
Its identifier in Spotlight: `"thing:" + id` (`SpotlightThing.identifier`; `thingId(_:)` reads it back and answers nil
for any identifier that does not start so, or has nothing after it).

**The line under the name** — `SpotlightWords.place(_ answer: WhereAnswer, keptAt:)`, from the very answer "Where is
my …?" gives (`whereIs(thingId:today:)`, spec 03 "Bag pockets on a trip, and Where is my …?"): parts joined by
" · ", the bag and its pocket as Search shows them (`Library.bagAndPocket`, "Backpack · Front pocket"), "the" before
the bag:

| Where it is | The line |
|---|---|
| On the trip under way, ticked | "Packed in the Backpack · Front pocket" (no bag on the line: "Packed, not in a bag") |
| Packed for home (the home pocket) | "Packed for home in the Backpack · Lid" ("Packed for home, not in a bag") |
| On the trip under way, not ticked | "Not packed yet · Goes in the Backpack · Front pocket · Kept at home: Garage" |
| No trip under way, or not on it | "Usually in the Backpack · Front pocket · Kept at home: Garage" |
| Inside a kit (not taken out) | "In the Camp pouch · " + the KIT's line — "In the Camp pouch · Usually in the Day pack · Front pocket · Kept at home: Garage" |
| Taken out of its kit for now | "Taken out of the Camp pouch · " + its own line — "Taken out of the Camp pouch · Usually in the Tote · Kept at home: Kitchen drawer" |
| No usual bag and no place at home | "No usual bag or place at home yet" (a place only: "Kept at home: Kim's room") |

"Kept at home" is said only while the thing is at home (its usual answer, or not packed yet) — never once packed —
and with a colon, as the thing's page labels it: a place is any words he chose ("Kim's room", "Förråd"), and
"in the …" would not fit them all. For a thing inside its kit it is where the KIT is kept (the thing is in the kit);
taken out, its own. The trip under way and the last day counting are `tripUnderWay(today:)`'s; the day alone
changes the line (a trip ending turns "Packed in …" back into "Usually in …").

**What it is found by** — its name, the line above, and `SpotlightWords.keywords(_:templates:)`, each once
(capitals and accents aside, never the name again, blanks dropped), in this order: Kind of thing (`category`), Whose
it is (`ownedBy`), the templates it is on (as Your things names them — the bag list as "Bags" — in the order of his
templates), Brand (`manufacturer`), `model`, and its Swedish name (`swedish`, the web app's original wording:
"Pannlampa" finds the Headlamp). **Never** its notes, serial number, Valid until, price, purchase link, warranty or
when it was bought: Spotlight shows results to anyone holding an unlocked device, and notes are free text that can
hold a code or a name. (The iPhone's index is locked while the iPhone is — spec 06 §3d.)

**What is handed over again** — `SpotlightThing.fingerprint`: FNV-1a (64 bits, hex) of the words' version
(`SpotlightWords.version`, 1), id, title, line, keywords and photo id — the same on every launch and every device
(Swift's own `hashValue` changes from launch to launch). `SpotlightWords.changes(_:indexed:)` → `put`: every thing
whose fingerprint differs from the one handed over last (or that has none), in the order given; `drop`: every id
handed over that is no longer shown (deleted, set to Not in use, made a to-do), sorted. A change to the words in a
later version bumps `version`, which hands everything over again once.

**Cost.** Worked out off the main thread after every settled change: the kits (`kitIndex`), the trip under way and
the things by id are worked out ONCE for all things (`SpotlightContext`; `whereIs(thingId:today:kits:trip:)` is the
same answer with those handed in — asked thing by thing, `whereIs` works out the kits again for every thing).
421 things with 20 kits and a trip under way: about 0.25 s in a debug build of the tests.

**Tests** (`SpotlightThingsTests`, 10): `testTheLineUnderAThingSaysWhereItIsNow`, `testAThingInAKitIsWhereItsKitIs`,
`testEveryLineIsTheAnswerWhereIsMyGivesThingByThing` (the batch and the one-thing paths agree with `whereIs` for every
thing, on the trip and after it), `testAThingIsFoundByItsKindOwnerTemplatesBrandModelAndSwedishNameAndNothingPrivate`,
`testEveryThingOfHisButTheOnesNotInUseAndTheToDos`, `testItsFirstPhotoGoesWithItAndChangesItsFingerprint`,
`testTheFingerprintIsTheSameOnEveryLaunchAndChangesWithWhatIsHanded` (a fixed text, "4a6c5ffb09e4c261"),
`testOnlyWhatChangedIsHandedOverAgainAndWhatWentIsTakenOut`, `testATappedResultNamesItsThing`,
`testFourHundredThingsAreWorkedOutQuickly` (under 2 s). Each seen red with a planted fault (0.92): "Kept at home" said
once packed; a kit member's own place; the batch path without the trip under way; notes among the keywords
("Spotlight is handed '4711'"); a thing not in use shown; the photo left out of the fingerprint ("a new photo is not
handed to Spotlight"); Swift's `hashValue` as the fingerprint; gone things never taken out; any identifier opening a
thing ("another kind of result opened a thing"); and, in `PocketsTests`, the handed-in kit index ignoring "taken out".
The UI tests (opening a tapped result, the Settings switch): spec 06 §3d.

---

## Care → Bags (App/Sources/Screens/BagsScreen.swift, PackingLibrary/Bags.swift)

**Purpose and origin.** His bags and their three numbers: what each may carry (max kg), its size (litres) and
its empty weight (grams). A bag with a max weight shows how full it is on every trip (0.17, 25 Sep 2026).
🚨 WORDS (his ask, 27 Sep 2026): the app says **Bags** everywhere, never "containers"; the stored data keeps the
web app's names (`container` fields, list role "container", list name "Containers") because they are the shared
format with the web app, backups and iCloud.

**How it is reached and left.** Care → "Bags" (`care-bags`), a sheet. "Done" (`yourbags-done`; Escape too, 0.62) or a swipe.
A trip's bag ("Goes in the cabin", `BagCabinRow`) can also MAKE a bag (see a bag's page).

**What is on screen** (container `yourbags-detail`):
1. Header: "Your bags" (22 heavy orange), the count (`yourbags-count`, 15 heavy muted), "Done" (filled).
2. Fixed (does not scroll — his ask 26 Sep 2026, "keep the header row visible"): "Give a bag its max weight and
   every trip shows how full it is." (14 medium muted); then **Sort** (0.90, below); under it (0.91) one quiet line
   (Footnote muted, `yourbags-order-hint`): under Own order "Hold ≡ and drag to put your bags in your order." (the Mac:
   "Hold ≡ and drag, or use the arrows, to put your bags in your order."), under any other sort "Choose Own order to
   arrange your bags."; then the column names right-aligned over the fields:
   "MAX KG" (54 wide), "LITRES" (54), "EMPTY G" (62) (`BagsScreen.numberWidth` / `gramsWidth`, 0.91 — 64, 64 and 70
   before, narrowed for the grip; four and five digits still fit) (10 heavy muted, kerning 0.4; one combined element
   `yourbags-columns`; on the Mac under Own order an empty space over the ▲ ▼); a 1 pt line under.
3. Scrolling: one row per bag (min height 46, line under):
   - under Own order with two bags or more (0.91): the grip ≡ first (`bag-N-grip`, `ReorderGrip` in Care orange,
     6 pt into the margin) — below.
   - the name button (`bag-N-name`): the name (Subheadline semibold ink; since 0.91 up to two lines in its own size —
     it was shrunk to 80 % to fit one line, and still cut off once the grip came) with **the arrow right after it**
     (0.91, his words on 0.90: "Opening the bag: when pressing its name, it is good, but the arrow is not nice"): the
     chevron "M9 6l6 6-6 6" drawn on its 24-point grid at 13 (`onGrid`), 2-pt stroke, muted, 3 pt after the name and
     centred on it — until 0.90 it stood at the far end of a name block as wide as it could be, framed 12 × 12 for a
     drawing on a 24-point grid, so it hung low and right up against MAX KG. Under the name the glance line
     (12 medium muted, one line) — "`N` thing(s)" and/or "last trip `<weight>`" joined " · " (`BagsCard.kilos`: "N g"
     under 1000 g, else "%.1f kg"), also the button's accessibility value. The button is as wide as its words (4 pt
     above and below); at least 12 pt of room before the first number. Opens the bag's page. (Kept rather than
     taken away: the row is mostly fields, and without the arrow the name reads as a label — every other list
     whose row opens a page in this app ends in the same chevron: Search, Settings' and Care's doors.)
   - three number fields (`bag-N-maxkg` 54 wide, `bag-N-litres` 54, `bag-N-empty` 62; 15 semibold monospaced,
     right-aligned, height 34, card, radius 8). Max kg and litres show "" when 0, else the number without a
     decimal when whole, otherwise one decimal (`BagsScreen.show`); empty grams shows whole grams.
   - on the Mac under Own order with two bags or more (0.91): ▲ ▼ after the numbers (`bag-N-up`, `bag-N-down`; the
     app's drawn chevrons at 16 in a `Metrics.compact` × `Metrics.tap` button, Care orange, faint where it cannot
     move; labels "Move <bag> up" / "down") — each one place at once.
   - No bags: "No bags yet." (15 medium muted).
4. The add row at the BOTTOM: "A new bag" (`bag-new-name`) and "Add" (`bag-new`, orange `FieldButtonLabel`);
   needs line `bag-new-needs`.

**Sort** (0.90 — his words, 19 Oct 2026: "Add the ability to sort bags in the Care page / Bags. Alphabetical, Own
order, Last used, Last added, last edited etc."). The app's `DropDown` with its word beside it (`heading: .beside`, as
the trip's Sorting), "Sort", in the Care orange, between the explaining line and the column names, 8 pt above and
below; ids `yourbags-sort` (the field, its value the choice's words), `yourbags-sort-list`, rows `yourbags-sort-0` …
`-4`: **Own order**, **A–Z**, **Last used**, **Last added**, **Last edited** (`BagSort`, PackingLibrary/BagSorting.swift).
Remembered on this device (`@AppStorage("ams.bags.sort")`, `BagsScreen.sortKey`, raw values `own`, `name`, `used`,
`added`, `edited`; an unknown value is Own order); the UI tests start from Own order (the key is cleared at launch).
Where each order is read (`Library.sortedBags(_:)`) — no list of his is new, and one key is:
- **Own order**: the bag list's own order (`bags()`) — the one a thing's "Usually packed in" list shows and arranges
  (`moveBag(named:by:)`, spec 07 part 13); a new bag joins at the end, a duplicate right after its original. Since
  0.91 he arranges it HERE too (below, "His own order"); until then Your bags had no grip (the decision of 19 Oct 2026,
  "drag to arrange as now", which his test sheet the same day undid: "I can't order the bags myself, but that would be
  a good function"). The words stay **Own order**: no list of the app says "My order".
- **A–Z**: `jsLocaleCompare(…, sensitivity: .base)`, as names sort everywhere.
- **Last used**: the newest trip each bag went on (`bagLastTrips()`): a trip with a line packed in it (`bagLoads`:
  no reminders, nothing skipped), or one Packing Stations' "+ Add a bag" put on (`addedBags`), by the trip's first day,
  or the day it was made when undated. A trip still ahead counts — the bag is on it. Never on a trip: last. (The bag's
  page's "On your trips" lists only trips where its things weigh something; Last used counts any line in it.)
- **Last added**: when the bag joined Your bags — read from the id of its row on the bag list (`Library.idTime`: an
  id begins with the moment it was made, milliseconds in base 36 — `PackingEnv.defaultMakeId`, the web app's own
  `Date.now().toString(36)`; an id that is no time, or one outside 2015–2100, is no answer). No new field. His bags
  moved in from the web app at ONE moment tie, and keep his order among themselves. Kept by the store's records and a
  backup (a membership keeps its id).
- **Last edited**: the bag's thing's extra key `bagEditedAt` (`BAG_EDITED_KEY`, an ISO time) — stamped by
  `stampEditedBags(since:)`, which `LibraryModel.change` runs on EVERY change: any bag whose thing differs afterwards
  (name, numbers, Notes, details, pockets, switches, photos, its own bag…) gets the moment; its review counts (`stats`,
  written by a trip's review, not by him) and the stamp itself do not count, nor does a bag new since then (a new bag
  or a copy counts as edited when it was added). A bag not changed since 0.90: when it was added. The web model never
  reads the key; it is synced and backed up with the thing.
- Ties, and a bag with no answer, keep his own order (the sort is stable, from `bags()`).
**His own order (0.91).** His words on 0.90's test sheet (19 Oct 2026): "The sorting works, but I don't really understand
what my order means. It says "own order," right? I can't order the bags myself, but that would be a good function.
Please add that." Under Own order each row has the grip ≡ (`bag-N-grip`, the shared `ReorderGrip`, Reorder.swift — hold
and drag; on the iPhone hold first, then drag; VoiceOver's Move up / Move down) and, on the Mac, ▲ ▼ (`bag-N-up`,
`bag-N-down`), as every list he orders (spec 06 §21, spec 07 part 13). With one bag there is nothing to arrange: no grip,
no arrows. While the grip is held the row moves on the screen only (`order`, one place per row's height passed — the
rows are followed by the bag's id, so the carried row keeps its gesture); let go (`carried` back to nil), the bag goes
from where it was picked up to where it now stands in ONE change — one `moveBag(named:by:)` per place, the very move
Usually packed in's list makes (a heading on the bag list still stops it: a bag never jumps to another heading) — and
the rows are sorted again. ▲ ▼ and VoiceOver write each step at once. Whatever is typed in the rows is written in the
same change. Synced and backed up as the bag list's order always was (its memberships' places). Under A–Z, Last used,
Last added and Last edited: no grip, no arrows, and the line under Sort says "Choose Own order to arrange your bags."
Back to Own order, his order is there.

**The rows stay put while he types** (`order`, the ids as shown): the list is sorted when it opens, a sort is chosen,
a bag comes or goes (added here, duplicated, deleted, from the other device) and when a bag's page closes — not on
each change: under Last edited a number typed into a row would move that row away at the first key. A bag not in the
order yet (just arrived) stands after the others in its sorted place. The rows' ids (`bag-N-name`, `bag-N-maxkg`, …)
count the rows as shown.

**Behaviour.**
- Numbers are KEPT AS TYPED (0.91 — `DraftedField` and `EditDraft`, EditDraft.swift; see A bag's page, "0.91 —
  typing without a wait"): the field keeps the words itself and puts them on Your bags' ledger, and Your bags writes
  them all in ONE change when it is left (Done, Escape, a swipe — `onDisappear`), when the app goes to the background
  (on the Mac also when it quits — `writesDraftWhenAway`, Your bags' alone since 0.98: a list with Done and no Cancel,
  where what is typed counts as kept; a bag's PAGE keeps nothing but by Done since then), before a bag's page opens from its name (so the page shows the same numbers), when
  another sort is chosen (Last edited then sorts by them), when a bag is added, and with a move of his own order. Until
  0.90 every key was a `model.change`. Read as before: trimmed, a comma read as a point; empty → 0; unreadable → no
  change (`TypedNumber`); a value different from the stored one → `setBag(id:maxKg:/capacityL:/emptyGrams:)`, which
  stores max(0, value) through `updateThing` (so `followThing` runs). A field shows the bag's number until typed in,
  and follows the bag whenever nothing typed in it waits to be written: a number changed elsewhere — on the bag's own
  page, a sheet over this one, or the other device — shows as soon as it is kept, and what he is typing is never
  rewritten.
- Add (or Return): normalised name empty → "Type a name first."; a BAG of that name exists → "You already have a
  bag called that."; else `addBag(name:)` and the field is emptied.
- `addBag(name:)`: refused for blank or an existing bag name (`normName`). Makes his bag list first when he has
  none (`newList(name: "Containers", role: "container")` through `saveTemplate`). A THING he already owns by
  that name becomes the bag (no second thing: a toiletry bag he has only ever packed); otherwise `addThing`.
  Then `setOnTemplate(bag list, on)` — the new bag is last.
- `bags()` = the resolved bag list's rows in its own order. `bagList` = the first template with role
  "container". `shownName(list)` = "Bags" for it.
- `bagLimits()` = `containerLimits(resolvedTemplates())`: the built-in ceilings overlaid with each bag's own
  maxKg > 0. 🪤 It must be given the RESOLVED lists (the shells have no rows; the first Bags card did exactly
  that and saw none of his limits — its test caught it).
- `bagFacts(name:)`: `things` = items whose own container, or any membership's container exception, is this
  bag (by `normName`), minus bags, A–Z; `trips` = every trip whose `bagLoads` (things' weight × effective
  quantity, the trip's nights; NOT the scale reading, NOT the bag's empty weight) has this bag with grams > 0,
  as `{tripId, name, date (start date, else the creation day), grams, limitKg, over}`, newest date first;
  `heaviest` = the most grams.

**Data.** A bag = an item with a membership on the bag list. Its maxKg, capacityL and weight (= empty weight)
are its own fields. All per-trip notes about a bag (scale reading `WEIGHED_KEY`, photos `BAG_PHOTOS_KEY`) are
kept on the trip under the bag's NAME.

**iPhone vs Mac.** Mac: at least 480 × 560.

**Tests (0.91).** UI `testYourBagsNameOpensTheBagWithItsArrowRightAfterIt` (`-uiTestingBags`: each of the four rows
has at least 10 pt between its name button — which ends with the arrow — and MAX KG, and the name is level with the
numbers; Sports bag's name opens Sports bag's page) — seen RED with 0.90's layout planted back (the name block as wide
as it can be, no room kept): "row 0: the name and its arrow run up to MAX KG: 5.5 points between them".
`testYourBagsAreArrangedByHandInOwnOrder` (`-uiTestingBags`: a grip on all four rows under Own order and the line
under Sort; the iPhone has no ▲; the Camera bag carried above the Backpack — the iPhone drags `bag-3-grip` onto
`bag-2-grip`, the Mac presses `bag-3-up`; A–Z has no grip and no ▲, and the line says "Choose Own order to arrange
your bags."; back to Own order the arranged order is there; the Map's Usually packed in lists the bags in that order)
— seen RED with the write at the let-go planted out (`dropped` returning early): "the order arranged by hand was not
kept: ["Wheeled duffel", "Sports bag", "Backpack", "Camera bag"]".

**Tests.** Model `BagsTests`: `testABagGetsMadeAndItsListWithIt`, `testTwoBagsWithOneNameAreRefused`,
`testALimitSetHereIsTheLimitATripUses`, `testSettingNumbersOnSomethingThatIsNotABagIsRefused`,
`testAThingHeAlreadyOwnsBecomesABagRatherThanBeingRefused`; `BagEditsTests.testTheBagListIsShownAsBags`,
`testABagKnowsItsTrips`. UI `testABagsLimitReachesTheTrip` (the column names sit outside every scroll view;
max 1 kg typed with Return and 33 litres typed WITHOUT Return both stay; the trip's Bags card turns "over");
`testABagIsRenamedAndDeletedFromItsPage`; `testEveryAddButtonIsReadyAndSaysWhatIsMissing`.

UI `testYourBagsShowsANumberChangedOnTheBagsPage` (7 typed as max kg on the bag's page → the row says "7").

**0.90 — Sort.** Model `BagSortingTests.testYourBagsSortByOwnOrderNameUseAndWhenAdded`,
`testBagsWithNoAnswerOrTheSameAnswerKeepHisOwnOrder`, `testABagIsStampedWhenItChangesButNotForItsReviewCounts` (the
records and a backup keep both orders). UI `testYourBagsSortByNameUseAddedAndEditedAndRememberIt` (`-uiTestingBags`:
four bags made 40/30/20/10 days ago and arranged by him; each of the five orders read from `bag-0…3-name`; 12 typed as
the Sports bag's max under Last edited leaves the row where it is, and closed and opened again it is first and the
sort still says Last edited) — seen RED with the choice kept in the screen's own state instead of the device's
(`@State`): "the sort was not remembered: 'Own order'".

**Not covered by a test.** The duplicate-bag message; negative or comma numbers; the glance line; the empty state.

**Traps and history.** 🪤 Saved AS HE TYPES: the numbers used to be saved only on Return, so numbers typed and
left looked set and were lost (his max weights of 26 Sep 2026 morning never reached the trips; fixed 0.25). 0.91 keeps
that promise another way — kept as typed in the row, written when Your bags is left (or the app goes away) — because a
write at every key was the wait he felt (A bag's page, "0.91 — typing without a wait"). A number typed and the app
killed while Your bags is open on the Mac, without quitting, is the one way it can still be lost.

---

## A bag's page (App/Sources/Screens/BagDetail.swift; Bags.swift; TripChecks.swift for the cabin)

**Purpose and origin.** His asks (26 Sep 2026): rename a bag, delete a bag, and "see or get more information
about the bags" (0.26). His choices: a rename reaches every trip, old ones too; a delete first moves the bag's
things to a bag he picks — or to no bag (27 Sep: "an alternative… to not choose… do not use another bag"); an
unused bag gets a plain delete (27 Sep, his empty handbag); a bag that is also a thing he packs asks whether it
goes completely (27 Sep, "I thought it would just be a deleted bag"). "Goes in the cabin": his idea 4 (2 Oct
2026, 0.48).

**How it is reached and left.** Your bags → a bag's name; since 0.90 also a bag's round pen on a trip (spec 03, the
Bags card; spec 07 part 17, the stations) and Duplicate on another bag's page (below). A sheet; "Done" (`bag-done`;
⌘S too since 0.92) writes what the page holds and closes; "Cancel" (`bag-cancel`, 0.92; Escape too — Escape was Done
from 0.62 to 0.91) closes and writes nothing (**0.92 — Cancel**, below); a swipe down closes while nothing is held, and with something
held asks "Discard changes?" first — Discard = Cancel, Keep editing stays (0.92, the app's rule, spec 06 §20a) (from 0.91 until then a
swipe wrote everything and closed). If the
bag no longer exists the page closes itself on appear. "Delete …" closes it.
**Done keeps a typed name (0.90):** a name typed and not yet taken is taken first (as Rename would); refused, the
page stays and says why under the name — so a copy is named and closed in one go. A typed name counts as held: a swipe
asks first, and Discard leaves it unrenamed.
**Which bag (0.90):** `BagDetail` holds the bag SHOWN and draws `BagPage` for it with `.id(shown)` — Duplicate turns the
same sheet to the copy, and each bag gets a fresh page (nothing typed on the original's, nor its delete question,
follows onto the copy's).

**What is on screen** (container `bag-detail`, 18 pt between blocks):
1. **Header:** (0.92) a row of its own with "Cancel" left (`bag-cancel` — the thing page's Cancel: `HeaderButtonStyle`
   muted, outlined) and "Done" right (filled orange); under it, 10 apart, the name, which IS the field (`bag-name`,
   Title 3 bold orange). When the typed name differs from the name shown (trimmed), "Rename" appears beside it
   (`bag-rename`, 15 bold white on orange). Rename or Return TAKES the name (0.92): checked at once — a refusal shows
   under it in red (`bag-problem`, 14 semibold): "A bag needs a name." or "You already have something called that."
   — and held on the page's ledger (key "name", `renameThing` when the page writes; the field shows it, Rename goes
   away); until 0.91 it renamed at once. (Until 0.91 the name and Done shared one row, Done at its right.)
1b. **Notes** (0.90 — his words, 19 Oct 2026: "Add Notes under Bag Name", his screenshot with an arrow at the empty
   space under the name): the first block under the header — "NOTES" (Caption 2 semibold capitals, kerning 0.4, muted,
   as MAX KG; `bag-detail-notes-label`) over a field that grows downwards, 1 to 8 lines (`bag-detail-notes`, "Anything
   worth remembering", Body ink, 10 sideways and 9 up and down, at least 40 tall, the card colour, corner 8, a hairline —
   the lost-luggage marks' field). It IS the bag's thing's own `note` — the same words as Its details' Notes, found by
   Search (`noteHits`), shown wherever a thing's note shows, carried by the thing's record (sync, backups). Under it, as
   under a thing's Notes, the notes his templates keep for it: "Note on the <template> template: <note>" (Subheadline
   muted, `bag-row-note-<n>`; a bag he also packs). Kept as typed and written with the page's other fields (0.91,
   below: when the page is left, the app goes away, or before Duplicate, Its details or a pill) —
   `Library.setThingNote(id:_:)`: trimmed, only when different. (0.90 wrote it 0.4 s after the last key.) A note
   changed elsewhere reaches the field unless something typed in it is still waiting to be written.
2. **Numbers:** "MAX KG", "LITRES", "EMPTY G" (11 heavy muted) over fields `bag-detail-maxkg`,
   `bag-detail-litres`, `bag-detail-empty` (17 semibold monospaced, height 40) — kept as typed, written when the page
   is left (0.91, below), read by the same rules as Your bags (`TypedNumber`). (0.90 wrote at every key.)
3. **Goes in the cabin** switch (`bag-detail-cabin`, orange): "Goes in the cabin" / "Carry-on. On a plane trip,
   the trip checks it for liquids and things not allowed on board." Since 0.92 this switch and Has an AirTag (3b) are
   held on the page's ledger (`held["cabin"]`/`["airTag"]`, "1"/"0") until the page writes — Cancel forgets them.
3b. **Has an AirTag** switch (0.79, `bag-detail-airtag`, orange; spec 07 part 17): "Has an AirTag" / "In Packing
   Stations, Tags asks you to check it is in the bag." ("On a Packing day, …" until 0.81, when the day was renamed.) Kept on the bag's thing as `extra["airTag"]` = true (absent when
   off — never written false; `Library.setBagAirTag(id:_:)`, read by `Library.hasAirTag(container:)`). The same
   switch sits under the bag in Packing Stations' Tags station, where a bag that is only a name on the trip's lines
   becomes one of his bags when it is switched on (`setAirTag(container:_:)`, as "Goes in the cabin" from the trip).
3c. **For the lost-luggage desk** (0.80, container `bag-lost`; spec 07 part 18 A — the whole of it there): the heading
   (`bag-lost-heading`, Body semibold ink) and "What an airline's desk asks when a bag goes missing. Said once, here —
   every trip uses it."; then, each under a Caption 2 capitals label: **BRAND** (`bag-detail-brand`), **COLOUR**
   (`bag-detail-colour` and seven pills `bag-detail-colour-black` … `-multi`, a pill writing its word — Multi writes
   "Multicoloured"), **TYPE** (pills `bag-detail-type-hard`, `-soft`, `-duffel`, `-backpack`, `-holdall`, `-garment`,
   `-other`), **SIZE** (pills `bag-detail-size-cabin`, `-medium`, `-large`, and the note `bag-detail-sizenote`),
   **DISTINCTIVE MARKS** (`bag-detail-marks`, 1–4 lines), **PHOTOS OF THE BAG** (two at most, the thing's own
   `photos`: thumbnails `bag-detail-photo-thumb-<k>` with Remove `bag-detail-photo-remove-<k>`, the shared
   PhotoTakers `bag-detail-photo` — since 0.91 also Choose a file… `bag-detail-photo-file`, and a picture dropped on
   the block — at two `bag-detail-photo-full`). One choice per pill row; the lit one tapped again is
   taken off. The words (brand, colour, measures, marks) kept as typed and written when the page is left (0.91, below);
   since 0.92 the pills too: a colour pill writes its word into the field and onto the ledger (as typing it would),
   a type or size pill is held (`held["type"]`/`["size"]`, the raw value, "" = none — lit from it) and on the ledger
   — so Cancel forgets them. (0.91: a pill wrote at once, with everything typed; 0.90: 0.4 s after the last key, and
   at once on Return, a pill, "Its details" and leaving the page.) The Colour field and its pills are one view of their
   own (`BagColourPart`): the pills light by what is TYPED, as before.
   Brand and colour ARE the thing's `manufacturer` and `color` (the same values as "Its details" shows), the note
   its `size`; type, size class and marks are `extra` keys `bagType`, `bagSize`, `bagMarks`
   (`Library.setBagDetails(_:id:)`, read by `Library.bagDetails(bag:)` — which the trip's Lost bag page reads).
3a. **Pockets** `N` (0.69, `BagPockets` in `Screens/Pockets.swift`; his idea plan, stop B: "A bag's page lists its
   pockets; you name them once"): heading "Pockets" (Body semibold ink) and the count (Subheadline semibold mono
   muted, `bag-pockets-count`). None: "None yet. Name its pockets — main, front pocket, lid — and ticking a thing on
   a trip asks which one it went into." (Footnote muted). Each pocket a row, 6 apart: its name IS a field
   (`bag-pocket-<n>`, Callout ink, `Metrics.compact` tall, card fill, radius 8, 1-pt line) — typed over, **Rename**
   appears beside it (Footnote semibold white on orange capsule, `bag-pocket-<n>-rename`; Return does the same);
   then **Up** (the Mac only since 0.72: a drawn chevron, muted, `Metrics.glyph` in a `Metrics.compact` square,
   `bag-pocket-<n>-up`, label "Move <pocket> up" — none on the first, its room kept) and a small red **✕** last on the line
   (`bag-pocket-<n>-remove`, label "Remove <pocket>"; removes at once — a thing or line in it is then simply in the
   bag). With two pockets or more each row starts with a **grip ≡** (0.72, both devices; `bag-pocket-<n>-grip`,
   `ReorderGrip`, spec 06 §21): hold and drag, each place passed one `movePocket` at once; the rows are followed by
   the pocket's name, not its place, so the carried one keeps its gesture. A refused rename says under the rows in red (Footnote semibold, `bag-pockets-problem`): "A pocket needs a
   name." / "The bag already has a pocket called that." Last: a field "A new pocket, e.g. Front pocket"
   (`bag-pocket-new`, Body, `Metrics.tap` tall) and **Add** (`FieldButtonLabel`, orange, `bag-pocket-add`; Return
   too) — always in colour; with nothing typed it says "Type a pocket first." under the field
   (`bag-pocket-add-needs`), with a name the bag has, "The bag already has a pocket called that.". Model:
   `addPocket` / `renamePocket` (carried to things and trip lines) / `movePocket` / `removePocket` (spec 03). **Since
   0.98 each is HELD** with the rest of the page (the Apple way, **0.98** below): made on the page's own copy of the
   library by the same model rule (`BagPockets.held`; refused there = refused, said as before, nothing held) and put on
   the page's ledger as a step (`EditDraft.step`) — written with the page by Done, first by Duplicate and Its details,
   forgotten by Cancel, Discard and the app swiped away. A step finds its pocket by NAME when it is written (a move:
   `BagPockets.moving` looks the place up again), so a pocket the other device added meanwhile does not shift it. The
   count and rows show the page's copy; after Its details writes the page they show the library again (`.id` renewed).
   0.69 to 0.97 each was written as it was made; 0.92 to 0.97 Cancel put the pockets back (**0.92 — Cancel**, below).
4. **Usually in it** `N` (`bag-things-count`): "Nothing yet. A thing goes here when its “Usually packed in” is
   this bag." or up to 12 things (`bag-thing-i`: name 16 medium, weight when > 0), each opening its thing's page;
   "Show all `N`" / "Show fewer" (`bag-things-all`) when more than 12.
5. **On your trips** `N` (`bag-trips-count`): "Not packed on a trip yet." or up to 8 trips (`bag-trip-i`, one
   combined element): name, date (13 monospaced), and "`<weight>` / `L` kg" when the trip had a limit else the
   weight, red when over; "Heaviest: `<weight>` on `<trip>`" (`bag-heaviest`) when more than one trip.
6. **Its details** door (`bag-details`): "Its details" / "Kept at home, condition, brand, colour, notes" → the
   bag's own thing page (which has no Delete for a bag).
6b. **Duplicate this bag** (0.90 — his words, 19 Oct 2026: "Add possibility to duplicate a bag/container (use case: if
   I buy four of the same and just want to change colour and name...)"): after Its details, before Delete bag — calm,
   outlined like Trip settings' "Start a new trip from this one": a full-width button at least 56 tall, a 1.4-pt Care
   orange ring, corner 12, "Duplicate this bag" (Body semibold orange) over "Sizes, details and pockets — not its photos
   or trips" (Footnote muted, centred); id `bag-duplicate`. A tap keeps what is typed first (a typed name is renamed if
   it can be, the lost-luggage fields and Notes written), then `Library.duplicateBag(id:)` in one change, and the sheet
   turns to the copy at once: its name ("Wheeled duffel 2") **selected and holding the keys** (`selectName`: 0.45 s
   after the page turns the field is focused, 0.1 s later its whole name selected — `TextField(text:selection:)`,
   iOS 18 / macOS 15), so what he types replaces it; Done takes the typed name (above). The copy (BagDuplicate.swift;
   since 0.92 the record and its row are made by the one copy of any thing, ThingDuplicate.swift — `copyRecord`,
   `copyRow` — see a thing's page 18b):
   - **Its name**: `duplicateName(of:)` — "<name> 2", or the next number no thing of his has (bags are things; two
     things never share a name); a copy of a copy counts on from the original ("Duffel 2" → "Duffel 3" when "Duffel"
     is one of his things; "Size 40" alone → "Size 40 2").
   - **Copied**: everything that describes the bag — max kg, litres, empty weight, brand, colour, its size's note,
     type, size class, distinctive marks, pockets, Goes in the cabin, Has an AirTag, Has a battery, Notes, kind of
     thing, whose it is, kept at home, the bag it usually goes in (and its pocket), condition, when bought, price,
     link, warranty, its care (what to do, how often) and its row on Your bags (heading, answers) — and any key a later
     version adds, unless listed next. The colour is copied too (decided by the build: he changes it).
   - **Not copied**: its photos (`photos`, `thumb`); its trips — kept on the trips under the bag's name, which the copy
     does not have; what is in it — things whose Usually packed in is the original stay there, and a kit's contents
     (`kitContents`, `kitOut`, `kitCheck`, `COPY_LEAVES` — `BAG_COPY_LEAVES` until 0.92) are the original's; its review counts (`stats`), Refine's
     Keep it, its serial number, the care log (last done, the log), retired; the templates it is ALSO packed on as a
     thing (a copy never joins a trip by itself); the kit it is part of; the edit stamp (`bagEditedAt`).
   - **Where**: a new thing and a new row on Your bags (the original's row copied, with an id of its own — so its own
     moment for Last added), right after the original in his order, under the same heading (`moveRow`); a second copy
     of the same bag goes right after the original again, before the first copy.
7. **Delete:** the small "Delete bag" (`bag-delete`). Pressed, a card (red 1 pt border) asks "Delete
   “`<name>`”?" and:
   - **Nothing packed in it** (`bagIsUsed` false: no thing, list row, list default or trip line names it):
     "Nothing is packed in the `<name>`, so nothing needs to move." (`bag-delete-empty`).
   - **Used:** "The `N` thing(s) packed in the `<name>` will be packed in another bag instead. Choose which one,
     or no bag:" — or, when it is used only by list defaults or trip lines, "Anything packed in the `<name>`
     will be packed in another bag instead. Choose which one, or no bag:" (`bag-delete-explain`); then one pill
     per OTHER bag (`bag-move-i`) and "No bag" (`bag-move-none`), single choice.
   - **Also on templates as a thing** (`listsHoldingBag`): "The `<name>` is also on your `A and B` template(s), as
     something you pack." (`bag-delete-lists`).
   - Buttons: "Keep it" (`bag-delete-no`, closes the question and forgets the choice). Right side: while a used
     bag has no choice yet, "Delete" (`bag-delete-yes`, full red like every main button — 0.62; it was a faded
     "Choose first" that did nothing): pressed, it deletes nothing and says under the buttons, in red, "Choose
     where its things go first — another bag, or No bag." (`bag-delete-needs`, 15 bold; gone once a bag or No
     bag is picked, or on Keep it). Ready and on no template: one button `bag-delete-yes` — "Delete the bag"
     (unused), "Delete, no bag" (No bag chosen) or "Move and delete". Ready and also on templates: a second row
     with "Keep it on `<template>`" / "Keep it on my templates" (`bag-delete-yes`, red outlined) and "Delete
     completely" (`bag-delete-all`, red filled).

**0.92 — Cancel.** His question of 19 Oct 2026: "I open an item and change some property. How do I cancel that? There
is only a Done button, right?" A thing's page had Cancel and Save; a bag's page only Done (and since 0.91 kept what is
typed on a ledger, written on leaving).
- **Cancel** (`bag-cancel`, header item 1, top left as on a thing's page; Escape): `draft.close()` — nothing the
  page holds is written, a name typed too, and the ledger takes nothing more (a Mac text field hands its words in
  again as it gives up the keys on the way out) — then the page closes. Since 0.98 the pockets are held too, so there
  is nothing to put back; 0.92 to 0.97, when a pocket was changed on the page, Cancel ran `putBackPockets` in a change
  that did not stamp Last edited (`LibraryModel.change(stamping: false)`). **Done** writes the ledger itself (`flush`) and closes. The page's own write on
  leaving (`onDisappear`, the iPhone's, how a swipe wrote) is gone since the merge with Cancel everywhere: a swipe with
  something held asks first and Discard is this Cancel (0.92, the app's rule, spec 06 §20a); on the Mac the sheet ALSO closes itself on Escape,
  so a write there had turned Escape into Done (the Mac probe of 19 Oct 2026: "Escape kept the max typed").
- **What the page holds** (so Cancel forgets it): every typed field (0.91); the desk's pills — colour, type, size
  (item 3c); Goes in the cabin and Has an AirTag (items 3, 3b); a name taken with Rename or Return (item 1); since
  0.98 the pockets' Add, rename, move and ✕ (item 3a, as steps). Each is shown at once from the page's own state and
  put on the ledger (`hold`): written in ONE change when the page is left by Done or ⌘S, and first for Duplicate and
  Its details (0.94 to 0.97 also when the app went to the background or the Mac app quit — gone in 0.98). The ledger tells the page once, the
  first time it holds something (`EditDraft.onFirstHold` → `touched`; again after Its details writes it), so a swipe
  knows to ask without a redraw on every key.
- **Put back (0.92 to 0.97; since 0.98 the pockets are held, item 3a, and none of this runs — `putBackPockets`,
  `keepPockets` and `PocketsTrail` stay in PackingLibrary with their model tests, no longer called by the app)**: the
  pockets — each Add, rename, ✕ and drag was written as it was made (a rename or a removal reaches the
  things in the bag and the trip lines packed in it), so the page keeps the pockets as it found them
  (`Library.keepPockets(bagId:)` on appear: the bag's list and Last edited, the usual pocket of every thing in it, both
  pockets of every trip line in it) and Cancel puts all of it back (`putBackPockets`: nothing else of a thing or a line
  is touched; a thing or line in the bag now naming a pocket the bag no longer has is simply in the bag).
  **Only what THIS page changed (0.95, residual of the outside review):** each pocket change on the page tells the page
  the bag's pockets just before and just after it (`BagPockets.did`, read outside the change so Last edited's stamp is
  in it), and the page keeps a `PocketsTrail` — every place its own changes touched (the bag's list, Last edited, a
  thing's usual pocket, a line's two pockets) with the value they left there. Cancel (`putBackPockets(_:trail:)`) puts
  back only those places, and only where the value is still the one the page left; the list of pockets, when the other
  device changed it too, by the list rule of spec 01 §5 (the page's own adds and removals undone, the other device's
  kept). Until 0.95 Cancel put back EVERY place as the page found it: a line packed into a pocket on the other device
  while the page was open came out of it again, a pocket added there was gone. `savedHere` starts a new trail. Test:
  model `PageChangesTests.testABagPagesCancelPutsBackOnlyWhatThePageChanged` — seen RED on 0.94:
  `("["Main", "Lid"]") is not equal to ("["Main", "Lid", "Side"]") - Cancel took away the other device's pocket` and
  `("") is not equal to ("Lid") - Cancel took the line out of the pocket the other device put it in`.
- **Kept the moment they are made** (Cancel does not take them back, as on a thing's page): photos of the bag; what is
  saved on a page opened from this one (Its details, a thing in it — each has its own Save and Cancel); the copy
  Duplicate makes; a delete.
- **Save points**: Its details and Duplicate write the page first (they show or copy what it says) — Its details then
  keeps the pockets anew (`savedHere`), so Cancel after it takes back only what changed since; Duplicate turns the page
  to the copy (a fresh page). Duplicate writes the ledger first and then a name typed and not taken (the newest word on
  the name wins over one taken before it). After Its details Discard says "Your latest changes are not kept. What the
  app kept earlier stays." (`keptEarlier`; spec 06 §20a), and the pockets show the library again (`pocketsFresh`). The
  app put in the background wrote the ledger from 0.91 to 0.97 — from 0.94 a save point too
  (`writesDraftWhenAway(draft, model) { savedHere() }`); since 0.98 it is no save point and writes nothing.
- **0.98 — the Apple way (his decision of 21 Oct 2026: "Yes, go with the Apple way for Cancel/Done: remove the
  keep-on-close from the template page, your lists and the bag page, and ship it after the trip"; spec 06 §20a).**
  Nothing of the page reaches the store before Done: the ledger — fields, pills, switches, a name taken, and now the
  pockets — lives in memory with the page. Switching to another app and back: the page is still open with all of it;
  Cancel then still throws away everything since the page opened. The app swiped away, ended by the system, or the Mac
  app quit: nothing of it was kept (no question at the next launch). `writesDraftWhenAway` is no longer on the page
  (Your bags keeps it). Typing stays as 0.91 made it: no store work per key. A failed Done (0.94) still leaves the page
  open holding everything, in memory. A thing opened from "Usually in it" sees the library, not the page's held
  pockets: a pocket added on the page is offered on that thing's page only after Done (Its details writes the page
  first, as before).
- **Only the app put away writes — not a glance (0.94 to 0.97; superseded by 0.98 above, where the app put away writes
  nothing either. 0.94: review item 4 of the outside review of 0.92; his "fix review
  items 3, 4, 5 and 7 plus the template-page merge and the empty bag name", 20 Oct 2026).** Until 0.94 the ledger was
  written on ANY scene phase but `.active` (`EditDraft.swift`, `DraftAway`) — also `.inactive`, which the iPhone passes
  through for a glance at Control Center or Notification Center, a call coming in, or the app switcher; then Cancel
  (`cancel()`) found the ledger empty and `touched` was never reset, so Cancel and Discard after a glance kept what was
  typed. Now: written only on `.background` (the iPhone: where the app may be closed without another word) and the Mac's
  quit; a glance writes nothing, and Cancel still cancels. The same for Your bags' rows.
- **A save that fails (0.94, the empty bag name of 0.93's report).** The ledger is written by `EditDraft.flush` /
  `EditDraft.writing(_:also:)`, which put everything back on it when the store refuses (`LibraryModel.change` → false;
  spec 06 §20b): **Done** closes only when what the page held was kept — refused, the page stays open, the note says
  "Couldn't save that — try again.", and the name taken with Rename (`heldName`) and every field typed are still there
  for Done again (0.93 closed the page: what it held went with the failed save); **Its details** opens only once the
  page is written; **Duplicate** turns the page to the copy only when it was kept (0.93 turned it to a copy the store
  never kept, and the page closed itself). **Your bags' Add** keeps the name in its field when the add was refused (0.93
  emptied it — the 0.93 test had to type the name again) and the rows' typed numbers stay held.
- **The swipe** (iPhone): since the merge with Cancel everywhere (0.92) it follows the app's one rule (spec 06 §20a):
  nothing held — it closes; something held (`touched` — since 0.98 a pocket changed too; until then also "the pockets
  touched") — it asks "Discard changes?": Discard is
  this Cancel, Keep editing stays. Until then it wrote everything (0.91 — his test sheet asked that nothing typed be
  lost; nothing is lost without a word now either) while a thing's page's swipe was a Cancel without a word.
  `testABagsPageKeepsEverythingTypedFieldAfterField` guards it: a swipe asks, Discard keeps nothing, Keep editing then
  Done keeps all seven.
- Tests: model `PocketsTests.testABagsPocketsArePutBackAsThePageFoundThem` (renamed, moved, one removed, one added, a
  thing put in the new one, a line's pocket out and home — all put back, the library exactly as before, Last edited
  too) — seen RED with the line's pocket left out of the put-back ("the line's pocket was not put back"). UI
  `testABagsPageCancelsWhatWasChangedAndDoneKeepsIt` (`-uiTestingBags`, the Wheeled duffel: Cancel left of Done; max 31,
  Notes, the Blue pill, Hard case, Has an AirTag and a pocket "Side 1" — Cancel — opened again: 23, "Wheels squeak a
  little", Black, a duffel, no AirTag, 1 pocket; on the Mac Escape the same; the same changes and Done — all kept, Your
  bags' row 32) — seen RED with Cancel writing the ledger ("after Cancel: the max is '31', not 23"), on the Mac with the
  page writing as its sheet closed ("Escape kept the max typed" — the fault the Mac probe found), with a pill or
  switch written at once ("after Cancel: Has an AirTag"), and with the pockets not put back ("after Cancel: the
  pockets"). `testABagIsRenamedAndDeletedFromItsPage` (Rename then Done) and `testABagKeepsWhatTheLostLuggageDeskAsks`
  (pills then Done) still green. The header's second row moved the brand field to rest right under the keyboard's bar
  of suggestions while `testABagsPageKeepsEverythingTypedFieldAfterField` types field after field ("Neither element nor
  any descendant has keyboard focus", every run): the tests' `onScreen` now counts a control reaching within 50 points
  of the keyboard's reported top (the keys at 583; the bar from about 540) as covered, so `bringIntoView` scrolls it
  clear first.
- Tests (0.98): UI `testABagsPageKeepsNothingButByDone` (`-uiTestingKept`, a store file that outlives the app; the
  Wheeled duffel: iPhone — max 23 typed as 31 and a pocket Side added, the app put away and back, the page still open
  with 31 and 2 pockets, Cancel → Your bags 23 and 1 pocket; both devices — 32 typed, the app ended (iPhone: put away,
  then terminated; Mac: ended by force, as Force Quit would — ⌘Q did nothing while a page's sheet was open there until 21 Oct 2026, spec 06 §20a) → 23 at the next launch; 33, Done (⌘S on the Mac), ended → 33) — RED on 0.97: "the app put away kept the max, and Cancel could not take it back: Your bags says '31'", "the app put away kept the pocket, and Cancel could not take it back: 2 pockets" and `("32") is not equal to ("23") - the max typed and never confirmed with Done was kept when the app ended`.
  It replaced 0.94's `testABagsPageStillCancelsAfterAGlanceAtControlCentre` (max 31, a pretended glance, Cancel → 23;
  iPhone: 32, the app put away and back, 45 litres, Cancel → 32 KEPT — the keep-on-close he turned down; RED on 0.93:
  "a glance away wrote the max, and Cancel could not take it back: Your bags says '31'"). `testABagsPageCancelsWhatWasChangedAndDoneKeepsIt`
  and `testABagsPageListsItsPockets` now prove the held pockets (Cancel → 1 pocket; Done → 2; rename, move and ✕ shown
  from the page's copy).
- Tests (0.94):
  `testAFailedSaveOnABagsPageKeepsTheName` (`-uiTestingSaveFails -saveFailsBags`: renamed Big duffel, Done fails → the
  note, the page open, "Big duffel" in the name field; Done again → Your bags' first row is Big duffel) — RED on 0.93:
  "a failed save closed the bag's page, and what it held went with it"; `testAFailedSaveKeepsTheScreensAndSaysSo` now
  also checks Your bags' Add keeps "Tote" in its field — RED on 0.93: `("A new bag") is not equal to ("Tote") - the
  failed save emptied the name typed`.

**0.91 — typing without a wait.** His test sheet on 0.90 (19 Oct 2026): "There is a delay. Once I have entered data,
there is a delay if I would like to scroll or move to the next data field."
- **Measured** (`EditTiming`, `-timeEdits`, App/Sources/Store/EditTiming.swift: every `LibraryModel.change` with its
  store time, every full reload, and each turn of the main run loop that took in a key; read from the device's log,
  category `timing`) on `-uiTestingBigLibrary` — an invented library of his size kept by SwiftData in a file as his is
  (`SampleLibrary.big()`: the bags sample + 400 things on eight templates of 80, 20 bags, 24 trips of three templates —
  about 4,000 lines — and 20 camera-size photos) — with UI `testABagsPageKeepsEverythingTypedFieldAfterField` and
  `TEST_RUNNER_MEASURE_EDITS=1` (seven fields filled one after another on the Wheeled duffel's page, Done, opened again),
  iPhone 17 Pro simulator, iOS 26.5, 19 Oct 2026:
  | | 0.90 | 0.91 |
  |---|---|---|
  | writes while filling the seven fields | 19 — one per key in a number field, and Notes / a desk field 0.4 s after its last key | 0 |
  | one write | 160–320 ms on the main thread (234 on average): every record built again (≈105 ms), compared (≈65), the store's whole fetch and save | the page's 7 fields in ONE change when it closes: 359 ms, once |
  | whole-store reloads that followed | 21, each 1.35–1.42 s on the main thread, 2–4 s after a write — the store announced the app's own save as a "remote change" | 0 |
  | the turn that takes in a key | 470 ms median (the screen never caught up: some turns ran 10–22 s); a key in Notes or a desk field alone ≈ 70–150 ms, the whole page drawn again | 9 ms median, 45 ms at the 90th percentile (the first key in a field ≈ 100 ms — the keyboard coming up) |
  The wait he felt was these: a save at every number key, the page drawn again at every key, a save landing 0.4 s
  after he stopped (just as he moved on), and — the biggest — a whole reload of 1.4 s a few seconds after every one of
  them (what "a delay if I would like to scroll" was).
- **What changed.** (1) Every field on the page keeps what is typed TO ITSELF (`DraftedField`; the name `BagHeader`,
  the Colour `BagColourPart` — views of their own, so a key draws the field and nothing else) and puts it on the
  page's ledger (`EditDraft`: per field the words and how to write them; not observed, so nothing redraws). (2) The
  page writes the ledger in ONE `model.change` when it is left — Done, a swipe down, Escape, Duplicate turning it to the
  copy (`onDisappear`) — when the app goes to the background (on the Mac also when it quits: `writesDraftWhenAway`;
  gone from the page in 0.98, the Apple way), and first, inside the same change, for Duplicate (with a typed name renamed if it can be), a pill (colour, type,
  size) and Its details (written before it opens, so it shows the same words). Moving from field to field and
  scrolling write nothing. A delete forgets the ledger. A typed name is still renamed by Rename, Return or Done only
  (a swipe leaves it, as before); Duplicate reads it from the ledger. (3) The store no longer reads itself back after
  its own saves: `CloudStore` names this app's saves (`context.author = "AMSPacking.app"`) and, on each remote-change
  notification, asks the store's history what is new since it last looked — when every new change is its own, nothing
  is read; anything else (iCloud bringing the other device's, no new change, a history that cannot be read) reloads
  exactly as before (spec 01 §4). That one is for every screen: each tick, each change anywhere was followed by the
  same reload. (4) Your bags' rows keep their numbers the same way (Care → Bags).
- **Never lost.** Done, a swipe down, Escape (until 0.92 — since then Escape is Cancel, which writes nothing on
  purpose), the app put away (since 0.94 only put away — the background — not a glance at Control Center) — all write. Not covered: the app killed while the page
  is open and in front (iPhone: only from the app switcher, which puts it in the background first — written then).
  **Since 0.98 (the Apple way, his decision) only Done writes:** the app put away keeps the page open in memory, and
  the app swiped away or quit keeps nothing that was not confirmed with Done — on purpose.
- **Tests.** UI `testABagsPageKeepsEverythingTypedFieldAfterField` (`-uiTestingBags`, the Wheeled duffel: max kg,
  litres, empty g, Notes, brand, measures and marks typed one after another with no pause, Done — Your bags' row says
  the new max at once, and opened again all seven are there; on the iPhone again, closed by a swipe down with the last
  field still being typed in — all seven kept) — seen RED with the write on leaving planted out: "Your bags does not show
  the max typed on the page: '23'". `testAChangeFromTheOtherDeviceStillArrivesAfterOneMadeHere` (`-uiTestingOnDisk`,
  spec 01 §4) — seen RED with every notification taken for the app's own: "the thing the other device wrote never
  arrived: ''".

**Behaviour.**
- Rename = `renameThing(id:to:)` (refused for blank or a name ANY other thing has); on success the field goes
  back to showing the stored name. `renameBagEverywhere(from:to:)` rewrites, comparing by `normName`: every
  item's `container`; every membership's container exception; every template's `defaultContainer`; every trip
  line's `container`, `_ovContainer`, `_tplContainer`, `_defContainer` — on ALL trips, past ones too; and each
  trip's notes about the bag (`moveBagNotes`): photos move to the new name (its own first, then the moved ones,
  up to `BAG_PHOTOS_MAX` = 3; photos pushed out are deleted unless something else still shows them); the scale
  reading moves only when the new name had neither a reading nor lines of its own on that trip (a reading is
  what ONE bag weighed); "" as the new name = no bag (photos go to "Other", the reading is dropped).
- Delete (`delete`): closes the page, then `deleteBag(id:moveTo:completely:)` with moveTo = the chosen bag ("" =
  no bag; "" also for an unused bag). `deleteBag`: refused unless it is one of his bags and `moveTo` is "" or
  another bag's name; renames everything to the target; takes the bag off the bag list; deletes the THING too
  when `completely`, or when it is on no other template. Past trips keep their line COUNT.
- Cabin: `Library.isCabinBag(thing)` = the bag's `extra["cabin"]` Bool when set, else its NAME says so
  (`normName` contains "carry-on", "carry on", "carryon", "hand luggage" or "cabin"). The switch writes
  `setBagCabin(id:on)` → `extra["cabin"] = on` through `updateThing`. A trip's bag can be said to go in the
  cabin from the trip (`setCabin(container:)`, field test 7.3, 3 Oct 2026): a name that is not a bag yet BECOMES
  one (and then shows here); "Other" and "" are refused.

**Data.** The bag's item (`cabin` and, 0.69, `pockets` in its extra keys, so the web app's model is untouched; 0.79
`airTag`; 0.80 `bagType`, `bagSize`, `bagMarks`, with its own `manufacturer`, `color` and `size` for the desk); memberships;
templates; trips (lines, `extra` scale/photos); photos.

**iPhone vs Mac.** Mac: at least 520 × 640.

**Tests.** Model `BagEditsTests`: `testARenamedBagTakesItsThingsListsTripsAndLimitAlong`,
`testADeletedBagMovesItsThingsToTheBagHePicks`, `testABagCanGoWithItsThingsLeftWithoutABag`,
`testABagThatIsAlsoOnAListIsKeptOrDeletedCompletely`, `testAThingIsDeletedButABagIsNotDeletedAsAThing`,
`testABagKnowsItsTrips`; `BagNotesTests`: `testARenamedBagTakesItsScaleReadingAndPhotosAlongOnEveryTrip`,
`testAPhotoKeptByAnOlderVersionAndAnotherSpellingFollowTheRename`,
`testARenameOntoANameTheTripAlreadyKeepsMergesThem`, `testADeletedBagTakesItsPhotosAndReadingToTheBagHePicks`,
`testABagDeletedWithNoBagLeavesItsPhotosWithItsThingsAndDropsItsReading`; `TripChecksTests`:
`testABagSaysWhetherItGoesInTheCabin`, `testABagNameOnTheTripCanBeSaidToGoInTheCabin`. UI
`testABagIsRenamedAndDeletedFromItsPage` (rename reaches the list and the trip's Bags card; delete refuses
before a choice and says so (`bag-delete-needs`), explains plainly, offers No bag, moves the things; an unused bag deletes at once with no
choices; a thing made a bag offers Keep it on / Delete completely, and Delete completely removes the thing);
`testABagSaysWhetherItGoesInTheCabin` (a carry-on is in the cabin by its name; switched off, the plane trip no
longer checks it); `testABagOnTheTripSaysWhetherItGoesInTheCabin` (from the trip). **0.69:**
`testABagsPageListsItsPockets` (`-uiTestingPockets`: the Backpack's 3 pockets; Add with nothing typed says so; a
fourth added; Front pocket renamed; the new one moved up; Main removed — red with Add not reaching the model: "the
new pocket was not added: '3'"); `testAThingsUsualPocketIsOfferedWhenItsBagHasPockets` (the charger's Pocket says
Front pocket; Lid chosen and saved is there when reopened; the Toothbrush, in a bag that is none of his (the
carry-on is only a name in that sample), has no Pocket — red with the save line planted out: "the usual pocket was
not kept: 'Front pocket'"); model `PocketsTests`. **0.80:** `testABagKeepsWhatTheLostLuggageDeskAsks` (`-uiTestingChecks`, the carry-on: Brand typed,
the Black pill writes "Black" and is lit, Hard case, Large, Duffel takes over and is taken off again, the note and the
marks typed; closed and opened again all of it is there; "Its details" shows the same brand and colour),
`testABagsOwnPhotoIsOnItsPageAndBesideItOnTheTrip` and, on the Mac, `testTheMacTabsThroughTheLostLuggageFieldsInOrder`; model `BagDetailsTests` (spec 07 part 18 A). **0.73:** `testABagWithNoPocketsMakesItsFirstPocketOnAThingsPage`
(`-uiTestingChecks`, the Map in the carry-on, a bag of his with no pockets: Pocket shows "Just in the bag", no
pocket row; "Side pocket" made at the foot is chosen, kept on Save and is the bag's first pocket, with its pen; No
bag takes the Pocket list away — red with the 0.69 rule planted back (`!pockets.rows.isEmpty`): "no Pocket list for
a bag of his with no pockets"); model `ChoiceEditsTests.testABagWithNoPocketsTakesItsFirstPocketFromAThingsPage`.

**0.90.** UI `testABagHasNotesRightUnderItsName` (`-uiTestingChecks`, the carry-on: Notes between the name and MAX KG;
typed, closed and opened again they are kept; Its details' `thing-notes` says the same) — seen RED with the write planted
out of `writeNote`: "the bag's notes were not kept: 'Anything worth remembering'" (an empty field reads its prompt); `testABagIsDuplicatedAndOpensReadyToBeNamed` (`-uiTestingBags`,
the Wheeled duffel: Duplicate turns the page to "Wheeled duffel 2"; "Blue duffel" typed at once replaces the name; 23 kg,
90 litres, its Notes, its brand and 1 pocket came along, 0 trips; Done names it, and on Your bags it is `bag-1`, right
after the original, with 23 as its max; 5 bags) — seen RED with the selection planted out (focused, nothing selected):
"the copy's name was not selected for typing: 'Wheeled duffel 2Blue duffel'". Model `BagSortingTests.testADuplicateTakesEverythingThatDescribesTheBagButNotItsPhotosTripsOrContents`,
`testACopysNameIsTheNextFreeNumberAmongAllHisThings`, `testABagsNotesAreItsThingsOwnAndSearchFindsThem`.

**Not covered by a test.** The rename refusal texts; "Show all"; the trips list beyond the first; "Heaviest:"; Done
refusing a taken name.

---

## All your things · table (App/Sources/Screens/ThingsTable.swift)

**Purpose and origin.** All his things as a SPREADSHEET, as the web app's "All items · table" works: the name
column stays put while the rest travels sideways, the heading stays put while the rows travel down, every cell
is changed where it stands, he chooses which columns he sees and in which order, and sorts by any. The first
attempt (three fixed columns in a list) got: "It is not at all what it should be. You should be able to quickly
update items — like Excel." Releases: 0.9 (23 Sep 2026) the table; 0.11 a real spreadsheet; 0.12 Change all;
0.14 How many and Section per template; 0.58 (4 Oct 2026) filter by any column, up to three sort levels, the
open arrow, the Mac window, 44-point arrows in Columns; 0.86 (15 Oct 2026) the **Battery** column — his "Battery
column: yes" (see Table columns, "Battery").

**How it is reached and left.** Care → "All your things · table" (`care-table`). iPhone: a sheet; "Done"
(`table-done`; Escape too — ⌘. on an iPhone keyboard, 0.62) or a swipe closes it. Mac: the window "All your things"
(see The Mac window); "Done" closes the window, and Escape does NOT (0.62: `.keyboardShortcut(inWindow ? nil :
.cancelAction)` — a window closes with ⌘W, and Escape pressed in its search field would close the whole table).
Its sheets (Filter, Sort, Columns, Change, a thing) do close with Escape, on the Mac too.

**What is on screen, top to bottom** (container `table-detail`):
1. **Title row** (16 pt sides, 14 top): "All your things" (21 heavy orange), the number of rows shown
   (`table-count`, 15 heavy muted, monospaced — a bare number, e.g. "10"), "Done" (filled orange).
2. **Tools row:** a search field "Search" (`table-search`, ✕ `table-search-clear`; 15 medium, min height 34,
   radius 9); "Filter" or "Filter `N`" (`table-filter`; N = number of filtered columns; filled orange when any);
   "Sort" or "Sort `N`" (`table-sort`; N = number of levels; filled when more than one); "Columns"
   (`table-columns`). Chips: 14 bold, min height 34, radius 9.
3. **Quick chips:** "All" (`table-filter-all`), "No weight" (`table-filter-weight`), "No place"
   (`table-filter-place`) — capsules 14 bold, min height 30; the chosen one filled orange with the selected trait.
4. **Filter pills** (only when any column filter is on): a sideways-scrolling row with one pill per filtered
   column that is still a column — "`<Column>`: `<answers>` ✕" (14 bold orange on 14 % orange, id
   `table-pill-<safe key>`, accessibility label = the words) — then "Clear" (`table-filters-clear`, 14 bold red).
   Tapping a pill removes that column's filter; Clear removes all.
5. **"Sorted by …"** (`table-sorted-by`, 14 semibold muted, up to 2 lines), only when there is more than one
   level: "Sorted by `Name` ▲, then `Hiking · section` ▼" (each level's title and arrow, joined ", then ").
6. **The ticked bar** (only while anything is ticked, or a Change all can still be undone): "`N` ticked"
   (`table-chosen-count`, 15 heavy orange) — "`N` ticked · `H` not shown" when `H` ticked things are hidden by
   the search, a chip or a filter (0.62) — "Change all" (`table-change-all`, 14 bold white on orange capsule),
   "Clear" (`table-clear-chosen`, 14 bold muted); right: after a Change all, "Undo" (`table-undo`, 14 bold red,
   red outlined capsule); and on a line of its own under them what the change was, "`N` changed: `<sentence>`"
   — e.g. "2 changed: Condition → New" (`table-said`, 15 semibold muted, up to 2 lines; 0.62 — it said only
   "`N` changed").
7. A divider, then **the grid** — one `ScrollView` that scrolls both ways, holding a `LazyVStack` with a pinned
   section header:
   - **Band row** (20 tall): an empty block the width of the name column, then one band per run of neighbouring
     columns of the same group — "The thing itself", "On this template", "On these templates" (11 heavy orange,
     kerning 0.4, id `table-band-<n>-<group>`). A band's title holds still inside its run while the grid scrolls
     sideways (offset = min(max(0, scrolled − band start), max(0, band width − 130))).
   - **Column-name row** (26 tall): the "tick everything shown" box (`table-pick-all`, label "Tick everything
     shown"; an 18 pt outlined box with a dash) — if every shown row is already ticked it unticks them, else it
     ticks them all; "Thing" (`table-head-name`, 12 heavy muted, ▲ or ▼ in orange when the table is sorted by
     name); then one heading per column (`table-head-<column id>`), its title (12 heavy muted, 1 line, may shrink
     to 70 %) and ▲/▼ when it is the first sort level; a 1 pt line at each column's right edge; a 1 pt line under
     the row. **Widths (0.66, his ask 6 Oct 2026: "Please make it possible to adjust the column width"):** at the
     right edge of "Thing" and of every heading, inside the column, a 14 × 26 touch area (`table-resize-<column
     id>`, `table-resize-name` for Thing; a button to accessibility, label "Width of <title>", tooltip "Drag to make
     <title> wider or narrower; double-click for its own width"; on the Mac the column-resize pointer) showing a
     2 × 12 capsule, muted at 45 %, orange while dragged. Dragging it (a high-priority drag, so the grid does not
     scroll instead) sets the column to its width at the start plus the drag's sideways distance, clamped to 44–600
     (Thing 120–600); the heading, the band over it and every row follow while it moves (`resizing`), and the width
     is written once, when the drag ends, to `@AppStorage("ams.table.widths")` as "id=points;…" (`TableColumns.widths`
     / `store`, rounded to whole points; "name" = Thing). A double tap (double-click) removes that column's entry:
     its own width again. A column never dragged keeps its own width (the `Column` widths below; Thing 210 on the
     Mac, 172 on the iPhone). A `-uiTesting` launch forgets the widths with the other table settings.
   - **Rows** (`table-row-N`, `TableColumns.rowHeight` tall — since 0.65 22 on the Mac, 28 on the iPhone, his ask
     "Please take away all the air in between the lines" (6 Oct 2026); 34 on both until then — alternating
     background, a 1 pt line under each): the name cell — the tick box (`table-N-pick`, `TableColumns.box`: 14 pt on
     the Mac, 18 on the iPhone (18 on both until 0.65), filled orange when ticked, no tick mark: "the colour is enough" — his
     words; selected trait), the name (`table-N-name`, 14 semibold, 1 line, may shrink to 80 %), and the open
     arrow (`table-N-open`, the orange chevron drawn on its 24-point grid, framed at 24 and scaled by `box`/18 —
     0.78 on the Mac, 1 on the iPhone — so it sits on the name's line (0.65; in a 14-point frame it hung 5 points
     low), in a 26-wide, row-tall area, label "Open `<name>`", tooltip on the Mac) — then
     one cell per chosen column (see Table columns).
8. When no row is shown, under the grid (`table-none`, 16 medium muted): "Nothing matches these filters." (any
   column filter on) — else "Nothing matches." (quick chip All) — else "Nothing missing that — all filled in."

**Behaviour.**
- **Which rows:** all `Library.items` (bags and "not in use" things included) → the search (normalised name
  contains the normalised query) → the quick chip ("No weight" = weight ≤ 0; "No place" = trimmed storage empty)
  → the column filters still meaning something (`TableKeys.filters(stored, library)` = `Library.liveFilters`,
  then `Library.passes`) → the sort (`Library.sortThings` with the first level `SortLevel(key: sortBy,
  descending:)` followed by the stored "then by" levels, any level whose key `Library.tableKnows` no longer
  dropped).
- **Forgetting what is gone (0.62):** on appear, and whenever the templates change (here, or on the other
  device), a stored filter or sort level naming a template that is gone (or his bag list) is dropped from
  `ams.table.filters` / `ams.table.sort` (back to "name", ▲) / `ams.table.then` (`forgetWhatIsGone`).
- **The Battery column arrives once (0.86).** On appear, after `forgetWhatIsGone`, `batteryArrives()`: the first
  time on this device (`@AppStorage("ams.table.batteryArrived")`, false), the flag is set and, when he HAS chosen
  columns (`ams.table.columns` not ""), `TableColumns.arriving("battery", into:library:)` puts Battery among them —
  right after the last of his shown columns about the thing itself (`intrinsic`), so it sits under that band; at the
  front when he shows none of those; nothing when he shows it already. With nothing chosen the starting columns hold
  it. Hidden afterwards in Columns, it stays hidden (the flag is never cleared). Decided by the build so that his yes
  shows when he opens the table, instead of waiting under "Not showing" in Columns. A `-uiTesting` launch forgets the
  flag with the other table settings; `-tableChosenBefore` then stores "weight,liquid,listQty" as columns he chose
  before Battery came.
- **A heading press** (`turn(key)`): the same key again turns it over; another key becomes the first level,
  ascending; the "then by" levels lose any level with that key.
- **Ticks:** `chosen` holds ids and is kept while he searches or filters, so ticked rows that are now hidden
  stay ticked (the count and Change all include them) — on purpose ("narrow with a chip, then take the lot"),
  and the bar says how many are not shown (decided in the 0.62 spec pass: say it, do not drop his ticks).
- **Open arrow:** opens the thing's page as a sheet; the table underneath is not rebuilt, so it stays scrolled
  where it was; Save or Cancel comes back to the same spot.
- **Change all:** opens `BulkChange` with the ticked things. When it returns a change: the ticked things as they
  are now are kept as `wasBefore`, the bar says "`N` changed: `<sentence>`", every ticked thing gets
  `updateThing` with the change (one commit), and the things as the change left them are kept as `madeAs`.
  **Undo** = `Library.undoChange(before:after:)` (one commit, 0.62): for each thing, only the fields the change
  altered, and only where the thing still holds what the change wrote, go back — a cell edited on those things
  since, or the same field set again by hand, stays (Undo used to write each thing back WHOLE). Then it forgets
  them. Only the last Change all can be undone; a second Change all replaces the kept copy; closing the table
  forgets it.
- What stays while he works, on this device only (`@AppStorage`, UserDefaults, not synced):
  `ams.table.columns` (his columns as a comma-separated list of ids; "" = the starting columns),
  `ams.table.batteryArrived` (Bool, false — the Battery column has been put among his columns, 0.86),
  `ams.table.sort` (first sort key, "name"), `ams.table.down` (Bool, false), `ams.table.then` (JSON array of
  `SortLevel {key, descending}`), `ams.table.filters` (JSON object column id → array of kept answers).
  The search, the quick chip, the ticks and the undo copy are `@State` and start fresh every time.

**Data.** Reads items, memberships, templates, his Settings lists. Each cell change is one `model.change`
(usually one `items` or `memberships` record, plus trip lines through `followThing`).

**A kit's weight (0.70).** In the Weight column a kit (a thing holding things, spec 07 part 9) shows its weight WITH
what is inside it (`packedWeight`), read only: Footnote semibold mono in orange, no box to type in (its own weight
is set on its page), tooltip "With what is inside it. Its own weight is on its page.", same id `table-<n>-weight`,
label "Weight with what is inside", value the grams. Sorting by Weight and the Weight filter go by the same number
(`sortValue`, `filterValues`); the "No weight" chip still asks for its OWN weight; Change all sets its own weight.

**iPhone vs Mac.** The name column is 210 wide on the Mac, 172 on the iPhone (148 before the open arrow, 0.58).
Mac: own window, at least 760 × 560; iPhone: a sheet. The open arrow's tooltip shows only on the Mac.

**Tests.** UI `testTheTableSortsAndSaves` (10 rows; the weight heading pressed twice turns the order; a weight
typed into `table-0-weight` and Return changes the Care line); `testTheTableChipsFindWhatIsMissing` (No weight
narrows; filling one in drops the count by one; All restores 10); `testARowOpensItsThingAndComesBackToTheSameSpot`
(the arrow opens row 6; after Save the same thing is in row 6 at the same frame; the colour shows in the newly
shown Colour column; Done closes); `testManyThingsAreChangedAtOnceAndCanBePutBack`;
`testTheTableFiltersByAnyColumn`; `testTheTableSortsByLevels`; `testTheTableTakesTheColumnsHeChooses`;
`testWhatBelongsToAListIsEditedPerList`.

UI (0.62): `testChangeAllRefusesANonNumberAndCountsTicksOutOfSight` (two ticked, a search shows one → "2 ticked ·
1 not shown"), `testATemplateDeletedTakesItsFilterAndColumnAlong` (since 0.86 it hides Battery too, a starting
column now, so the gone template's column is the last one left), `testTheFirstOwnerIsMadeInsideWhoseItIs`
(`table-pick-all` ticks all ten). UI (0.86) `testTheTableShowsWhichThingsHaveABattery` — see Table columns,
"Battery". Model: `ThingsAndCareFixesTests.testUndoPutsBackOnlyWhatChangeAllChanged`.

**Not covered by a test.** "No place"; the empty-state texts; the band titles holding still.

**Traps and history.** 🪤 Performance: the first build kept the names in a column of their own moved by the
scroll offset — every one of his ~431 name rows was laid out again on every scroll tick, the app never went
idle and GitHub's runner timed out; now only the visible rows' name cells counter-scroll (`offset(x: across)`,
`zIndex(2)`, opaque). 🪤 The grid's width is SPELLED OUT (name width + column widths): a two-way scroll view asks
its content how wide it is and a lazy stack answers by building every row (two UI tests went from ~20 s to
~150 s). 🪤 The open arrow is a button of its own so the name stays plain text a test can read (a button folds
its words in on the Mac).

---

## Table columns and cells (App/Sources/Screens/TableColumns.swift)

**The columns** (`TableColumns.all = intrinsic + perListColumns + listColumns`), id · title · width · kind:

| Group "The thing itself" (`intrinsic`) | | | |
|---|---|---|---|
| `weight` | Weight | 74 | number (grams) |
| `storage` | Storage | 150 | choice from his places |
| `container` | Packed in | 140 | choice from bag names |
| `ownedBy` | Owner | 110 | choice from his owners list |
| `packer` | Packed by | 110 | choice from his packers |
| `condition` | Condition | 120 | choice from his conditions |
| `color` | Colour | 100 | words |
| `size` | Size | 84 | words |
| `manufacturer` | Maker | 120 | words |
| `model` | Model | 120 | words |
| `serial` | Serial | 120 | words |
| `note` | Note | 180 | words |
| `liquid` | Liquid | 62 | tick |
| `battery` | Battery | 68 | mark: the drawn battery when yes, empty when no (0.86) |
| `charging` | Charges | 68 | tick |
| `restricted` | Restricted | 78 | tick |
| `consumable` | Runs out | 72 | tick |
| `perNight` | Per night | 74 | tick |
| **Group "On this template"** (`perListColumns`) | | | |
| `listQty` | How many | 92 | per template: quantity |
| `listSection` | Section | 140 | per template: section |
| **Group "On these templates"** (`listColumns`) | | | |
| `list:<template id>` | the template's name | 100 | tick: on this template |

The template columns follow `Library.templates` order (after a load, sorted by template id — for ids this app
makes, roughly creation order), and are `templatesForThings()`: never his bag list (0.62 — a tick there made a
thing a bag, and an untick dropped a bag from the bag list without `deleteBag`'s question; a bag is made and
deleted on Your bags). The Filter and Sort sheets offer the same templates. Starting columns (`startingColumns`, when he has chosen nothing): weight,
storage, container, ownedBy, packer, condition, battery (0.86), listQty. `TableColumns.ids(stored, library)` drops stored ids
that are no longer columns (a deleted template) BEFORE anything counts them (0.62), and gives the starting
columns when none is left. Row height `TableColumns.rowHeight` (0.65: 22 on the Mac, 28 on the iPhone; 34 before);
a tick cell's box is `TableColumns.box` (14 / 18; 20 before). Test `testTheTableRowsHaveNoAirBetweenThem`: the
second row starts at most `rowHeight` below the first (and no more than 6 less), the first name fits its row, and
the Thing heading is less than 90 points under Filter. The grid's scroll view has `.defaultScrollAnchor(.topLeading)`
(0.65): a scroll view that scrolls both ways centres content shorter than itself, and a short table floated in the
middle of the window (226 points under Filter with the sample's ten things). Test
`testATableColumnIsDraggedWiderAndKeepsItsWidth` (0.66): Weight's line dragged 80 to the right makes its heading
more than 50 wider, the first row's weight ends with it; Thing's line dragged 60 makes Thing more than 30 wider;
both widths are there when the table opens again; a double tap on Weight's line gives it its own width back.

**The answers for choice columns (`Answers2`, worked out ONCE per redraw and handed to every cell):** each a
`Choice {value, label}` — what is stored and what he reads. places = `storagePlaces()`; bags = `bagNames()`
(his own bags too, 0.62); owners = `ownerChoices()` (every owner his things name, as the thing's page offers —
0.62); people = `people()` names; conditions = `conditions()` as {id, label} (the ID is stored, 0.62); plus a
map from a stored condition (id, or label by `normName`) to its label; every membership as
"itemId|templateId", memberships by thing, each template's sections and shown name.

**Each cell** (`Cell`, id `table-N-<column id>`, the column's width × 34, a 1 pt line at its right):
- **Number** (weight): a text box showing `amountText` (whole grams without a point, else up to two decimals —
  0.62; it showed the rounded whole grams) or "" for 0; a blank cell is tinted orange 10 % while not being typed
  in; text that is not a number tints it red 18 % (0.62). Saved on Return or when the box loses focus through
  `readAmount` (a comma or a point; empty = 0); not a number or negative → not saved (the typed text stays,
  red); a value equal to the stored one is not written (0.62: tapping into 88.7 and out wrote 89). When the
  thing changes elsewhere the box follows (unless it is being typed in).
- **Words** (colour, size, maker, model, serial, note): a text box; saved on Return or leaving, trimmed, only
  when different from the stored (trimmed) value.
- **Choice** (storage, packed in, owner, packed by, condition): a borderless menu showing the stored value — for
  a condition its label (0.62) — or "—" (13; "—" bold orange on an orange 10 % tint); the menu lists the
  answers' labels, a divider, and "Leave blank". Choosing writes the answer's VALUE (for a condition its id)
  through `updateThing`. Accessibility value = what the cell shows.
- **Tick** (liquid … per night): a 20 pt rounded box, filled orange when on (no mark); a tap flips it through
  `updateThing`; selected trait when on.
- **Mark** (battery, 0.86 — a tick column whose `Column.mark` is set): a button filling the cell; when yes, the
  drawn battery mark (`ToChargeCard.battery`, the one of To charge and a thing's page — no stock art) at
  `TableColumns.mark` (20 on the Mac, 24 on the iPhone, on the icons' 24-point grid, so the battery's body is about
  as wide as a tick box) in orange (`AppSection.care.color`, as a ticked box); when no, NOTHING — an empty cell, so
  the things with a battery stand out down the column. A tap (a click) turns it round through `updateThing` and the
  key path `\Item.hasBattery` (`Library.setBattery`: the `battery` key true, or gone — never false). Accessibility:
  label "Battery", value "yes" / "no", selected trait when yes; Mac tooltip "Battery: yes — click to change it" (or
  "no").
- **On a template** (`list:<id>`): the same tick; a tap calls `setOnTemplate(itemId:templateId:on:)` — taking
  a thing off a template drops only that membership; the thing, its weight, care and photos stay.
- **Per template** (How many, Section) — only answerable when the thing is on EXACTLY one template: How many is a
  text box saved (trimmed, every time it is left) to that membership's `qty` (`updateMembership`); Section is a
  menu of that template's sections plus "No section", showing the section's name, "Where?" (orange bold) when
  the template has sections but none is chosen, "—" (muted) when it has none. With no membership the cell reads
  "—"; with several, "`N` templates" (12 medium muted, not editable; tooltip "Different on each template — open
  the thing to set it"; with none: "On no template"); accessibility value = those words.

**Battery (0.86).** His yes of 15 Oct 2026 — "Battery column: yes" — to the open question of spec 07 part 15 ("The
table has no column for Has a battery … Worth one?"). Decided by the build: it reads the thing's own "Has a battery"
(`battery` key, spec 07 part 15) and nothing else — the model knows no more about a battery (no capacity, no
rechargeable or spare cells); how a thing CHARGES is the web app's `charging` flag with its connector `chargeType`,
which stays the Charges column (a cable carries it; the connector comes only from the web app and is edited
nowhere natively), so the cell shows no connector words. Placed among the thing's own columns right before Charges,
so the two power columns read together (Liquid, Battery, Charges, Restricted, Runs out, Per night); width 68, as
Charges; band "The thing itself"; a starting column (after Condition, before How many); put among the columns he had
already chosen ONCE (see the table's Behaviour). It is a yes/no column like Liquid in everything but its look:
sorted by a heading press or the Sort sheet (`sortValue` "0" yes / "1" no — ▲ the things with a battery first), filtered
("Yes" / "No" with how many, `Library.flagFields["battery"]` = `\Item.hasBattery`), offered by Change all ("Battery:
yes" / "Battery: no") — and Undo puts it back both ways (`undoChange` walks the keys the change wrote AND the keys it
took away, 0.86: "Battery: no" REMOVES the key, and walking only what was written could not put it back; a key the
change added is removed again rather than left as null). The same column on the iPhone (the sheet) and the Mac (the
window); the drawn mark is the only difference from a tick cell.
Model `BatteriesTests.testTheTableFiltersSortsAndChangesAllByBattery` (Yes 4 / No 7 — the Phone charger's web
Charging flag is no battery; the summary "Yes"; ▲ GPS watch, Headlamp, Power bank, Toothbrush first, ▼ last; "Battery:
no" on the Headlamp and the Map undone → the Headlamp's key true again, one thing put back; "Battery: yes" undone →
the Map with no key at all, the Headlamp keeps its own). UI `testTheTableShowsWhichThingsHaveABattery`
(`-uiTestingBattery -tableChosenBefore`: `table-head-battery` arrived between `table-head-liquid` and
`table-head-listQty`; searched, the Power bank's `table-0-battery` is selected with value "yes", the Headlamp's not,
"no"; a tap gives the Headlamp one; Filter → `filter-col-battery` → `filter-battery-0` (Yes) → `table-count` "3";
hidden in Columns, closed and opened again, no `table-head-battery`). Pictures `battery-table-column`: iPhone day
and night, Mac day. Each seen RED with a planted fault first: the cell drawing "no" whatever the thing says →
"XCTAssertTrue failed - the Power bank's row shows no battery: 'no'"; the arrival left out of the table's appear →
"XCTAssertTrue failed - the Battery column did not arrive among his columns"; `undoChange` walking only the keys the
change wrote (as before 0.86) → "XCTAssertEqual failed: ("0") is not equal to ("1") - Undo of Battery: no put
nothing back" and "XCTAssertNil failed: "null" - Undo left a battery key on the Map". The other UI tests that open the
table, with Battery a starting column: the 16 that run on the iPhone green there; on GitHub's Mac (a probe) the
four the starting columns touch most.

**Tests.** UI `testTheTableTakesTheColumnsHeChooses` (a Liquid tick flips), `testTheTableSortsAndSaves` (a weight
cell saves), `testWhatBelongsToAListIsEditedPerList` (the sample's second thing reads "2 templates" and is not a
text box; the first takes "3" and keeps it after closing and reopening),
`testARowOpensItsThingAndComesBackToTheSameSpot` (the Colour box shows the colour set on the page),
`testManyThingsAreChangedAtOnceAndCanBePutBack` (Condition cells).

UI (0.62) `testTheTableOffersHisOwnBagsAndOwnersAndAConditionReachesToBuy` (through Change all, which offers the
same `Answers2`: his own bag and nothing else once he has one — `bulk-value-0` "Sit bag", no `bulk-value-1` (0.64;
until then his own bag after the seventeen, and the test was not changed with `bagNames` until the drop-downs
pass) — Kim and Robin as owners, Needs replacing stored so the cell reads it, the page ticks it in Condition's
drop-down and To buy offers the thing); `testTheBagListIsNoColumnOfTheTable` (`-uiTestingChecks`:
three template columns in Filter and in Columns, not four).

**Not covered by a test.** Choice menus themselves (no test opens one); the Section menu; the "On a template"
tick; the red and blank tints.

**Traps and history.** 🪤 Each cell used to ask the library itself: a screenful of 20 rows × 5 choice columns =
100 walks of his Settings rows per frame, and a tick column 20 rescans of all memberships; one test went from
21 s to 151 s. Hence `Answers2`.

### Choosing columns (`ColumnPicker`)

Opened by "Columns" (`table-columns`) as a sheet (container `columns-detail`; Mac at least 460 × 540). Header
"Columns" (20 heavy orange) and "Done" (`columns-done`, filled; Escape too, 0.62). "SHOWING, IN THIS ORDER" (12 heavy muted,
kerning 0.6): one row per shown column of `TableColumns.ids` — live ids only (min height 44, line under): with two
or more, a **grip ≡** first (0.72, both devices; `columns-<key>-grip`, "Move <title>", `ReorderGrip`, spec 06 §21:
hold and drag, each place passed one swap, written at once); its
title (16 semibold), on the Mac only since 0.72 (his "Drag and drop on the phone as well") an up arrow (`columns-<key>-up`, disabled on the first row; `<key>` = `TableKeys.safe`, so a
template column is `list-<n>` — 0.62), a down arrow (`columns-<key>-down`, disabled on the last) — each a
22 pt drawn chevron pressed anywhere in a 44 × 44 square (his ask, 4 Oct 2026: "These arrows are rather
difficult to hit") — and "Hide" (`columns-<id>-hide`, 15 bold red, at least 52 × 44). "NOT SHOWING": every other
column, a row with its title (16 medium muted) and "Show" (14 bold orange), the whole row a button
(`columns-<key>-show`). Up/down swap neighbours; Show appends at the end; Hide removes — except the LAST column,
which cannot be hidden (an empty list would mean "nothing chosen" and bring the starting columns back). Every
change is written at once to `ams.table.columns` — live ids only, so a gone template's id is forgotten at the
next change (0.62; it kept an invisible place that arrows and "the last column" counted).
Tests: `testTheTableTakesTheColumnsHeChooses` (arrows — the Mac — and Hide at least 44 × 44; hiding six and showing Liquid;
the grid has Liquid and not Storage), `testManyThingsAreChangedAtOnceAndCanBePutBack`,
`testARowOpensItsThingAndComesBackToTheSameSpot`. Not tested: up/down order.

---

## Filtering the table (TableFilterSort.swift `FilterSheet`; PackingLibrary/ThingFilters.swift)

**Purpose and origin.** His ask, 4 Oct 2026: "I would like all existing columns to be able to be used as filter
criteria" (Travel section, owner, packed by, and so on) — 0.58. Ticks in one column mean "any of these"; two
filtered columns must both hold. The answers offered are the ones his things actually have, each with how many,
so a filter never empties the table by surprise.

**How it is reached and left.** "Filter" (`table-filter`) → a sheet (container `filter-sheet`; Mac at least
480 × 560). "Done" (`filter-done`; Escape too, 0.62 — only the filter closes, the table stays) or a swipe; every
tick is stored at once.

**What is on screen.** Header "Filter" (22 heavy orange), "`S` of `B`" (`filter-count`: S = things passing all
filters, B = things after the search and the quick chip), "Done". When any filter is on: "Clear all filters"
(`filter-clear-all`, 15 bold red). Then three groups, each under a `HeadingTitle` in orange: "The thing itself"
(the 18 intrinsic columns — 17 until Battery, 0.86), "On this template" (How many, Section), "On these templates" (one per template,
the bag list included). A column row (`filter-col-<safe key>`, min height 46): its title (17 semibold), on the
right "Any" (muted) or the summary of its ticked answers (bold orange), and ▾/▴. One column is open at a time;
opening one closes the other and empties the narrow field. An open column lists its answers: a "Narrow the
answers" field (`filter-narrow`, with ✕) when there are more than 12; "None of the things in view has an answer
here." when none; each answer a row (`filter-<safe>-<n>`, min height 40): a 22 pt tick box (orange when
ticked), the label (16, bold when ticked, up to 2 lines), the count (15 bold muted), selected trait when ticked;
and, when anything is ticked, "Any — clear this one" (`filter-<safe>-clear`, 15 bold orange).

**Behaviour.**
- Faceted counts: a column's answers are counted among the base things that pass all the OTHER filters, so each
  count says what ticking it would leave. A ticked answer no longer given by any thing still shows, count 0,
  labelled with its STORED value — the normalised text (lower-cased), or "Blank" for "" (also for Owner, where
  the live answer says "Both have one").
- A stored filter whose column no longer exists (a deleted template's `list:<id>`, or his bag list's) is no
  longer applied, counted or offered (`Library.liveFilters`), and the table drops it from what is kept (0.62;
  it went on hiding every row with no pill to say why).
- The narrow field keeps answers whose normalised label contains the normalised text.
- Ticking toggles the value in that column's set; an empty set removes the column's filter. Stored as JSON
  (`TableKeys.store`: sorted arrays; "" when nothing is filtered) in `ams.table.filters`.
- `TableKeys.safe(key)`: `list:<id>` → `list-<index>` and `section:<id>` → `section-<index>` (the template's
  index in `Library.templates`), so a test never needs an id; other keys as they are.

**The model (`Library.filterValues`, `passes`, `filterAnswers`, `filterSummary`).** What one thing answers to
one column:

| Column | Value(s) | Answers offered, in order, with labels |
|---|---|---|
| storage, container, ownedBy, packer, condition, color, size, manufacturer, model, serial, note | `normName(trim(field))` | every non-empty value A–Z (plain string order of the normalised values), labelled as FIRST WRITTEN (trimmed); for condition the condition's label when the value is a known id or label; then the blank one last: "Both have one" for Owner, "Blank" otherwise |
| liquid, battery (0.86: `Item.hasBattery`, the `battery` key), charging, restricted, consumable, perNight | "yes" / "no" | "Yes", "No" |
| weight | "" when ≤ 0 (or NaN); "w1" < 100 g; "w2" < 500; "w3" < 1000; "w4" otherwise | "Under 100 g", "100 – 500 g", "500 g – 1 kg", "Over 1 kg", then "No weight" |
| listQty | on no template → "none"; on several → "several"; else the membership's trimmed qty | the quantities sorted numerically (non-numbers after, by text), "Blank", "On several templates", "On no template" |
| listSection | "none" / "several" / the membership's section id ("" = none) | for each template, each section "`Section` (`Template`)", then "No section", "On several templates", "On no template" |
| `list:<id>` | not on it → "off"; on it → "on" plus "section:<section id>" for each membership there ("section:" = no section) | "On it", "Section: `X`" per section in the template's order, "On it, no section" (only when the template has sections), "Not on it" |

Only answers with a count > 0 are offered. `passes(thing, filters)`: every non-empty filter must share at least
one value with the thing's values. `filterSummary(column, kept)`: the labels of the kept answers (computed over
ALL things) joined ", " — "Kim, Robin" — or "`N` chosen" when none is found. Constants: `FILTER_ON` "on",
`FILTER_OFF` "off", `FILTER_SECTION` "section:", `FILTER_NO_TEMPLATE` "none", `FILTER_SEVERAL` "several",
`OWNER_BOTH` "Both have one", `FILTER_WEIGHTS` as in the table.

**Tests.** Model `ThingFiltersTests`: `testAWordsColumnOffersItsAnswersAToZWithBlankLastAndFilters` ("kim " and
"Kim" are one owner shown as first written; labels ["Kim", "Robin", "Both have one"], counts [2, 1, 2]; two
answers = either; Blank keeps the ownerless; nothing ticked filters nothing), `testTwoColumnsMustBothHold`,
`testWeightsAreGroupedLightToHeavy`, `testATemplateFiltersByBeingOnItAndByItsSections`,
`testThePerTemplateColumnsSayWhenAThingIsOnNoneOrSeveral`, `testAnswersCountOnlyTheThingsInView` (also the summary
"Kim, Robin"). UI `testTheTableFiltersByAnyColumn` (Owner Kim → "5 of 10"; Hiking's section Lights → "1 of 10";
Done → 1 row "Headlamp"; pill "Owner: Kim"; its ✕ removes only that filter; Clear → 10).

**Not covered by a test.** The narrow field; "Clear all filters"; "Any — clear this one"; a ticked answer with
count 0; the condition labels.

---

## Sorting the table (TableFilterSort.swift `SortSheet`; PackingLibrary/ThingSorting.swift)

**Purpose and origin.** His ask, 4 Oct 2026: "a nested sorting functionality … sorting on travel as a top sort
criterion and then sorting on section as an under criterion." Up to three levels (`SORT_LEVELS_MAX` = 3); each
level only decides between things the levels above call equal; the name settles the rest (0.58).

**How it is reached and left.** "Sort" (`table-sort`) → a sheet (container `sort-sheet`; Mac at least 480 × 560);
"Done" (`sort-done`; Escape too, 0.62); changes are stored at once.

**What is on screen.** "Sort" (22 heavy orange) and "Done". One row per level: "Sort by" (first) or "then by"
(15 heavy muted, 64 wide); a box with the level's title and ▾/▴ (`sort-level-<n>`, accessibility value = the
title; orange border while its list is open) — pressing it opens the list of keys under it; a ▲/▼ button
(`sort-dir-<n>`, 20 black orange, 44 × 44, accessibility value "up"/"down") turning that level round; for levels
after the first, ✕ (`sort-remove-<n>`, label "Remove this level"). The key list, in groups (13 heavy orange
capitals): "THE THING ITSELF" (Name + the 18 intrinsic columns; 17 until 0.86), "ON THIS TEMPLATE" (How many, Section), "ON
THESE TEMPLATES" (one per template), and — only when some template has sections — "BY A TEMPLATE'S SECTIONS"
(one "`<Template>` · section" per such template); each a row (`sort-key-<safe key>`), the current one bold
orange. "+ Then by" (`sort-add`, 17 bold white on an orange capsule, min height 44) while there are fewer than
three levels. Footer: "Each level only orders the things the levels above it find equal. A blank always goes
last." (15 medium muted).

**Behaviour.** Picking a key sets that level and closes the list (two levels may name the same key here; a
heading press in the grid removes duplicates of its key). "+ Then by" appends a level "Name" and opens its list.
✕ removes that level. The first level is stored in `ams.table.sort` / `ams.table.down`, the rest (at most two)
as JSON in `ams.table.then`. `TableKeys.title`: "name" → "Name"; `section:<id>` → "`<shown name>` · section";
otherwise the column title (or the raw key when unknown).

**The model (`Library.sortValue`, `sortThings`).** One comparable string per thing and level; nil = blank, and a
blank goes LAST whichever way the level runs (the point of sorting by a column is usually to fill it in):
- `name` → `normName(name)`;
- the 11 text columns → `normName(field)`, nil when empty;
- the 6 flags (Battery since 0.86, `Item.hasBattery`) → "0" when yes, "1" when no (ascending = yes first);
- `weight` → zero-padded "%012.2f" when > 0, else nil;
- `listQty` → only when on exactly one template and its qty is a number: zero-padded; else nil;
- `listSection` → only when on exactly one template and the section exists: the section's normalised name;
- `list:<id>` → "0" on it, "1" not (never blank);
- `section:<id>` → nil when not on that template; else "%04d" of the template's own section order (the lowest
  index among its memberships there), with "on it, no section" = the number of sections (after its sections).
Comparison: level by level with `jsLocaleCompare(…, sensitivity: .base)` — the order Your things and the
templates use, so å, ä, ö and é sit where they do there (0.62; it was plain code-point order) — at most the first
3 levels; then the normalised name the same way, and code-point order only between names that compare equal.
No levels = by name. A level whose key the table no longer knows (a deleted template) is dropped before sorting.

**Tests.** Model `ThingSortingTests`: `testTravelThenItsSectionsListsTheTravelThingsSectionBySection` (template
order of sections, not A–Z; "no section" after; the rest by name),
`testALowerLevelOnlyDecidesBetweenThingsTheLevelAboveCallsEqual`, `testABlankGoesLastWhicheverWayTheLevelRuns`,
`testOnlyThreeLevelsCountAndNoLevelMeansByName`; `ThingsAndCareFixesTests.testTheTableSortsAccentedNamesAsYourThingsDoes`.
UI `testTheTableSortsByLevels` (Hiking, then Hiking · section
▼ → Hiking boots, Map, Rain jacket, Headlamp, Goggles; "then Hiking · section ▼" said in words; removing the
second level → Headlamp, Hiking boots first; the words go).

**Not covered by a test.** Sorting by a choice column; duplicate levels; "+ Then by" at three levels hiding.

---

## Change all and Undo (App/Sources/Screens/BulkChange.swift)

**Purpose and origin.** His ask: "check a number of items and then, with only an easy change of condition, have
all of them get changed at once" (0.12, 24 Sep 2026). One field at a time on purpose — "the whole point is that
this takes two taps"; the grid keeps the old values so one press puts them back.

**How it is reached and left.** The ticked bar's "Change all" → a sheet (container `bulk-detail`; Mac at least
460 × 560). "Cancel" (`bulk-cancel`, outlined muted; Escape too, 0.62 — nothing changes) or choosing a value (which
applies and closes).

**What is on screen.** "Change `N` thing(s)" (`bulk-count`, 20 heavy orange) and under it the first three names
"A, B, C" or "A, B, C and `K` more" (13 medium muted, up to 2 lines). "WHAT TO CHANGE" (12 heavy muted). One row
per intrinsic column (`bulk-field-<id>`, min height 42; the chosen one heavy orange with ▾ and the selected
trait); under the chosen one its values, each a row "→ `<value>`" (15 semibold, min height 40):
- choice columns: each answer of `Answers2` by its label (`bulk-value-<n>`; a condition stores its id) then
  "Leave blank" (`bulk-value-blank`);
- ticks: "Yes" (`bulk-value-yes`), "No" (`bulk-value-no`);
- words: a text box (`bulk-text`) and "Leave blank" (when the trimmed text is empty — spaces alone too, 0.62) or
  "Set to “`x`”" (`bulk-apply`);
- number (weight): a text box and "Leave blank" or "Set to `x` g" (`bulk-apply`; `x` = `amountText` of what was
  read, or the typed text when it is no number); under it, after a refused press, "Type a weight in grams, like
  250 or 12,5." (`bulk-needs`, 15 bold red; gone as he types or picks another field).
Per-template columns are never offered (they do not belong to the thing).

**Behaviour.** Choosing a value hands back the change (and a sentence such as "Condition → New", "Liquid: yes",
"Colour cleared", "Weight → 250 g") and closes; the table then applies it to every ticked thing, says the
sentence, and offers Undo (see the table). Number: `readAmount` — empty → 0 ("Weight cleared"); a negative
number or text that is not a number → REFUSED: the sheet stays and says so under the button (0.62; a typo was
written as 0 to every ticked thing, and a negative did nothing without a word).

**Tests.** UI `testManyThingsAreChangedAtOnceAndCanBePutBack` (no bar before ticking; "2 ticked"; the sheet says
"Change 2 things"; Condition → the first answer changes rows 0 and 1, not row 2; Undo puts both back).

UI (0.62) `testChangeAllRefusesANonNumberAndCountsTicksOutOfSight` (spaces in Colour offer "Leave blank"; "abc"
in Weight → `bulk-needs`, the sheet stays; Cancel; the Map's weight still 60);
`testTheTableOffersHisOwnBagsAndOwnersAndAConditionReachesToBuy` (the said line).

Battery (0.86) is one of its rows ("Battery: yes" / "Battery: no"), and its Undo is pinned by the model test
`BatteriesTests.testTheTableFiltersSortsAndChangesAllByBattery` (see Table columns, "Battery").

**Not covered by a test.** Ticks (Yes/No) through the sheet; a weight actually set for many.

---

## The Mac window (App/Sources/AMSPackingApp.swift)

His ask, 4 Oct 2026: "I would like it wider in order to see more columns" (0.58). On the Mac only, the app
declares a second scene: `Window("All your things", id: "things-table")` (`ThingsTable.windowId`) holding
`ThingsTable(inWindow: true)` with the same `LibraryModel`, so both windows show the same library.
- Default size 1180 × 780 (under UI tests — any launch argument starting `-uiTesting` — 760 × 620);
  `.windowResizability(.contentMinSize)` (the table's own minimum is 760 × 560); it can be dragged as wide as he
  likes or made full screen.
- `.restorationBehavior(.disabled)` and `.defaultLaunchBehavior(.suppressed)`: it opens ONLY from Care, never by
  itself. 🪤 Left open when the app quit, the Mac brought it back at the next start, in front of the app — every
  UI test after the first one that opened it failed on GitHub (0.58, 4 Oct 2026).
- Care's door calls `openWindow(id:)` (a window already open comes to the front); "Done" calls
  `dismissWindow(id:)`; its sheets (thing page, Filter, Sort, Columns, Change all) attach to this window.
- The main window: `WindowGroup` with `RootView`, at least 480 × 600, ideal and default 760 × 900; under the UI
  tests every visible titled window is SET to 760 × 674 (GitHub's runner size), keeping its top edge.
Tests: no test opens the window on purpose; the Mac UI tests that tap `care-table` go through it.

---

## The To do tab: To do (App/Sources/Screens/ActionsScreen.swift; PackingCore/Actions.swift)

**Purpose and origin.** The central to-do list: open before done, high before normal, sooner before later; a
tick is permanent (it does not reset per trip). The tab has two sides on one screen: things to DO and things to
BUY (0.3, 23 Sep 2026). "Actions" became "To do" by his choice (test G.4, 30 Sep 2026, 0.43); the identifiers
stay `actions`.

**How it is reached and left.** The tab bar (`tab-actions`, label "To do"; since 0.101 it wears a red badge — the open to-dos and to-buys together, the two counts in its VoiceOver value and the Mac's tooltip — spec 02 §1); the Trips screen's chip "`N` to do"
(`events-todos`, label "`N` to do, open the To do tab") when there are open to-dos. Choosing a to-do in the
global search does NOT bring him here: it only closes the search (no caller passes `SearchScreen.go`; see Open
questions). Left by another tab. The side shown ("To do" or "To buy")
is `@State`: every time the tab is built again it starts on "To do".

**What is on screen.**
1. Top row (`headerLine()`, 16 pt sides; on the iPhone `Metrics.screenTop` = 4 top — 12 until 0.67, so it
   starts where every tab's first line does; on the Mac in the window's title bar strip, on the traffic lights'
   line and after them — the screen ignores the top safe area there; centre-aligned, 8 apart): two equal-width side buttons "To do" (`actions-tab-todo`) and "To buy"
   (`actions-tab-buy`) — Body semibold, `Metrics.tap` tall, radius 10; the side showing is filled red with white
   words and carries the selected trait, the other is ink on the card with a 1 pt line — and the magnifier
   (`search-open`). `testEveryTabsHeaderIsOnOneCentreLine` (0.67) checks the magnifier and "To buy" within
   1.5 pt of the centre line of "To do" (they were already).
2. On the To do side, a scrolling list (a plain `VStack` since 0.101 — a `LazyVStack` until then, see Traps;
   **no spacing** — 4 until 0.67):
   - The count (`actions-count`, Callout semibold muted, monospaced; 12 above and 4 below — 14 and none until
     0.67): "Nothing to do." (no to-dos), "All done." (all ticked), else "`N` to do".
   - **A to-do is as tall as its words** (0.67): at least **`Metrics.line` — 30 pt on the iPhone, 22 on the
     Mac** — top to top (44 until 0.67). His words, 6 Oct 2026, testing 0.63: "Far too much line space in the
     To Do tab."
   - One row per to-do in `sortedActions(kind: "todo")` order: the row button (`action-N`, selected trait when
     done), 8 pt between its parts (12 until 0.67) — a `TickCircle` of `Metrics.mark` (18 / 14; 26 until 0.67):
     a red 1.6-pt ring; when done, a filled red circle with a white drawn tick; the text (Body; muted and struck
     through when done); and, when the to-do has a thing, high priority or a "When" step, a second line right
     under it (Footnote semibold) joining with " · " "High", the thing's name and the step's label
     (`phaseLabel`: a step this device does not know is shown by its raw id) — red while a high one is open,
     muted otherwise; 2 pt above and below the words (5 until 0.67). At the right a ✕ (`action-N-remove`, label
     "Remove"), drawn on the 24-pt grid and shown at `Metrics.glyph` (20 / 16) in a `Metrics.lineButton` ×
     `Metrics.line` area — 40 × 30 on the iPhone, 30 × 22 on the Mac (24 pt in 40 × 40 until 0.67). A 1 pt
     line under each row.
   - **In three parts since 0.101** (his list of 26 Oct 2026: "completed to-do's should be tucked away in a
     toggle. Priority to-do's in a separate area"), each a run of that same order (`Library.toDoParts(kind:)`,
     PackingLibrary/ListFolds.swift: `priority` = the open to-dos with `priority` "high", `others` = the other
     open ones, `done` = the ticked ones; `all` = the three in a row = `sortedActions`), so a row's `action-N` is
     still its place in the whole list:
     1. **Priority** — only while an open to-do is a priority: the heading "Priority" (Subheadline semibold red,
        header trait, `actions-priority-title`) with its count beside it (Footnote semibold monospaced muted,
        hidden from VoiceOver), 10 above and 2 below; then its rows in a container `actions-priority`.
     2. **Others** — the heading "Others" (the same, muted, `actions-others-title`) only when the Priority part
        shows; then the other open rows. With no priority the open rows stand as one run, as before.
     3. **Done** — only while something is done: `FoldHeading` (`actions-done-fold`, a button the width of the
        list): the trip headings' drawn arrow (`M9 6l6 6-6 6`, 2.4 pt, `Metrics.glyph`, ink, in a `Metrics.lineButton`
        − 6 × `Metrics.line` frame; right when folded, turned down when open), "Done" (Subheadline semibold muted)
        and the count (Footnote semibold monospaced muted); 6 above. Label "Done, `<n>`", value "folded" / "open",
        selected trait while open. **Folded** until he taps it — `@State`, so the page opens folded every time;
        open, the done rows follow it.
   - **Held** — a long press on the iPhone, a right-click on the Mac, anywhere on the row — a context menu with
     one entry: "Mark as priority" or, on a priority, "Remove priority" (`action-N-priority`):
     `Library.setActionPriority(_:id:)` sets the web app's own `priority` field to "high" / "normal" and stamps
     `updatedAt` (no change → false, nothing stamped). The row moves to its part at once (0.2 s).
3. After a ✕ (0.62): above the add row, "Removed “`<text>`”" (`action-undo-says`, 15 semibold muted, 1 line)
   and "Undo" (`action-undo`, 15 bold red, red outlined capsule, min height 36) — until it is used, another
   to-do is removed, or the screen is rebuilt. **After a tick (0.101)** the same bar says "Done “`<text>`”"
   (`action-tick-undo-says`) with "Undo" (`action-tick-undo`): it unticks the to-do (`setActionDone(false)`), which
   goes back to its part. One bar at a time — a tick puts away the ✕'s, a ✕ the tick's; a tick taken back (in
   Done, or elsewhere) takes its bar away (`LineUndoBar(text:says:id:)`, "Removed" by default).
4. The add row at the BOTTOM: "Add a to-do" (`action-add-text`, 17 medium, min height 44), "!" (`action-add-high`,
   18 heavy, 44 × 44 — red on the card when off, white on red when on; label "High priority", selected trait),
   "Add" (`action-add`, red `FieldButtonLabel`); needs line `action-add-needs`.

**Behaviour.**
- Tapping a row flips it: `setActionDone(!done, id:)` sets `done`, `doneAt` = now (ISO) or "", `updatedAt` = now.
- ✕ removes the to-do at once (`removeLine(id:)`) and offers Undo, which puts the very same line back under
  its own id (`putBackLine`). His rule is that things, bags, templates and trips ask before they go; a line of
  a quick list goes at once but can be brought back (decided in the 0.62 spec pass — asking each time would
  make the list slow).
- Add / Return: blank or all-space → "Type a to-do first."; else `addAction(text:priority:)` with priority "high"
  when "!" is on, "normal" otherwise; then the field is emptied and "!" turned off.
- Each side has its own add text (0.62; one shared `text` showed a half-typed to-do on To buy too). Both live
  in `ActionsScreen`, so a half-typed line survives a look at the other side.
- There is no way here to edit a to-do's text, thing, step or date after it is made; its priority, since 0.101,
  by holding it (above).
- **Where the priority is kept (0.101).** Nowhere new: `priority` is the web app's own field on the to-do
  ("high" / "normal", `ACTION_PRIORITIES`), which the add bar's "!" has always set. A to-do is one `actions`
  record holding its whole JSON, so the priority travels with it — iCloud, a backup and its restore, the web app
  (which reads the same key) — and the field-wise merge of a page's copy (0.95, `applyingPage`) treats it as one
  field like `done`: a priority marked on one device and a tick on the other both stay. No new CloudKit field, no
  new key; the web model and the parity checks are unaffected.

**The model.** `ActionItem` (named so because `Action` is taken):

| Field | Default | Coerced (`coerceAction`) |
|---|---|---|
| `id` | `makeId()` | — (number read as its text) |
| `text` | "" | non-string → "" |
| `kind` | "todo" | anything but "shopping" → "todo" ("todo" = To do, "shopping" = To buy) |
| `itemId` | "" (loose) | — |
| `itemName` | "" (a cached name, kept when the thing is deleted) | — |
| `priority` | "normal" | not "high"/"normal" → "normal" (`ACTION_PRIORITIES`: High, Normal) |
| `whenPhase` | "" | trimmed, cut to 40 units; an unknown step is KEPT |
| `whenDate` | "" | not YYYY-MM-DD → "" |
| `done` | false | truthy |
| `doneAt`, `createdAt`, `updatedAt` | "", now, now | a missing `createdAt` → now; a missing `updatedAt` → `createdAt` |
| `phase` | nil | 🪤 a JS quirk kept for parity (`referencedListValues` reads `a.phase`, a key no real action has); written only when set |
| `extra` | [:] | unknown keys kept (natively: `reminderId` on a sent buy line) |

`Library.addAction(text:kind:itemId:itemName:priority:whenPhase:)` trims and refuses blank (nil).
`compareActions`: open before done; high before normal; then the "when" rank — a date first ("0-YYYY-MM-DD",
soonest first), then a step in timeline order ("1-NN"; an unknown step ranks after the known ones), then
untimed ("9"); then the newest `createdAt` first. `sortedActions(kind:)` filters by kind and sorts stably.
`openToDoCount()` = open to-dos (kind "todo") — the Trips chip. `actionPriorityLabel` ("Normal" for anything
unknown).

**Data.** `actions` records, key = the action's id. To-dos and buy lines share the table, told apart by `kind`,
exactly as the web app keeps them, so both come through a backup either way.

**iPhone vs Mac.** Same.

**Tests.** Model `ActionsTests`: `testActionKindDefaultsToTodoKeepsAValidShoppingKind`,
`testCompareActionsOpenFirstHighFirstSoonerFirstNewestFirst`, `testCoerceActionRules`; `CreateTripTests`
`testToDosAreAddedTickedAndOrderedTheWebAppsWay` (trimmed; high before normal; open before done; `doneAt` set;
blank refused; one record per to-do). UI `testToDoAndToBuyLinesSitTight` (0.67: three to-dos typed and added —
`action-0…2` at most `Metrics.line`, 30 / 22, top to top and at least 8 less; `action-0-remove` no taller than a
line; then three lines to buy — `buy-0…2` the same; pictures `tight-todo`, `tight-buy`; seen red on 0.66's sizes: "a
to-do takes 44.0 points, top to top; at most 30.0"); `testAToDoIsAddedAndTicked` (Add is enabled when empty and says what is
missing; the line goes on typing; "1 …" counted; ticking → "All done…"; the tick survives leaving the tab);
`testEveryTabOpensItsScreen` (the tab says "To do"); `testEachTripSaysWhereItHasGotTo` (a to-do makes the Trips
chip appear and it opens this tab); `testTheBuyListOffersWhatIsWornOutAndKeepsTheToDosSeparate` (buy lines never
appear here: "Nothing to do.").

UI (0.62) `testToDoAndToBuyKeepTheirOwnTextAndUndoARemoval` (a half-typed to-do is not on To buy and is still
there on return; ✕ then Undo on each side). Model `ThingsAndCareFixesTests.testALineRemovedComesBackWithUndoAndItsReminderIsNamed`.

(0.101) UI `testPriorityToDosStandApartAndDoneOnesTuckAway` — three to-dos, no `actions-priority`; held,
`action-2-priority` makes "Book the ferry" `action-0` inside `actions-priority`, with `actions-priority-title`
above it and `actions-others-title` between it and `action-1`; `action-2` ticked → "2 to do", `actions-done-fold`
folded, the row gone, `action-tick-undo-says` names it; Undo → "3 to do", no Done; ticked again and Done opened →
`action-2` selected; unticked there → "3 to do"; held again, Remove priority → no `actions-priority`; To buy:
Milk bought → `buy-tick-undo-says` names it, Undo → "1 to buy"; bought again → `buy-done-fold`, the row gone,
opened → `buy-0` selected. Seen red on 0.100: "holding a to-do offers
no Mark as priority". `testAToDoIsAddedAndTicked` opens Done before it reads the tick. Model `ListFoldsTests`:
`testTheToDoPageIsPriorityThenTheOthersThenDoneInTheListsOwnOrder`, `testToBuyHasNoPriorityPartOnlyOpenAndBought`,
`testMarkingAPriorityChangesTheWebAppsOwnFieldAndStampsIt`, `testAPriorityComesBackFromTheStore`,
`testAPriorityComesBackFromABackup`, `testAPriorityAndATickFromTheOtherDeviceBothStay`.

**Traps (0.101).** A `LazyVStack` keeps a row it has built under its id: a to-do ticked into Done — another
`ForEach` of the same stack, the same id — was drawn there as the cached row of the part it left, UNTICKED (the
tick circle empty, not selected for VoiceOver). Both sides are plain `VStack`s now; the lists are short.

**Not covered by a test.** "!" (high priority) and the second line; the sort beyond what the model test pins.

---

## The To do tab: To buy (App/Sources/Screens/BuyList.swift; PackingLibrary/ShoppingList.swift; PackingCore/Shopping.swift)

**Purpose and origin.** What he has put down to buy, and what the library itself thinks is worth buying — a
consumable, something marked "needs replacing", something past or near its replace-by date. An offer says WHY,
and taking it up stops it being offered (0.3, 23 Sep 2026; the web app's pre-trip restock & replace list).

**How it is reached and left.** The To do tab → "To buy" (`actions-tab-buy`). Back with "To do".

**What is on screen** (a scrolling list, then the add row):
1. The count (`buy-count`, 16 bold muted): "Nothing to buy." (no lines), "All bought." (all ticked), else "`N` to
   buy".
2. When there is at least one line: the Reminders block (`RemindersSend`, below), 6 pt above the lines.
3. One row per line in `buyList()` order (= `sortedActions(kind: "shopping")`), built exactly like a to-do (0.67:
   at least `Metrics.line` — 30 / 22 — top to top, no spacing; 44 until then): the row button (`buy-N`, selected
   trait when bought) with the same red `TickCircle` as a to-do and the text (`buy-N-name`, Body; struck through
   and muted when bought) — no second line; ✕ (`buy-N-remove`, label "Remove `<text>`", the to-do's size)
   deletes at once. The count (`buy-count`) has 12 above and 4 below, like To do's.
4. When there are offers: "Worth buying" (`buy-offers`, Subheadline semibold muted, 12 pt above and 2 below — 18
   above until 0.67), then each offer as a button (`buy-offer-N`), 8 pt between its parts: a red "+" (Body bold,
   `Metrics.mark` wide — 22 heavy in 26 until 0.67), the thing's name (`buy-offer-N-name`, Body) right over the
   reason (`buy-offer-N-why`, Footnote semibold; red for "Needs replacing" and "Expired", muted otherwise); 3 pt
   above and below (5 until 0.67), at least `Metrics.line` tall.
5. After a ✕ (0.62): "Removed “`<text>`”" (`buy-undo-says`) and "Undo" (`buy-undo`), as on To do.
   **Bought (0.101, his list of 26 Oct 2026, as To do's Done):** the open lines first, then — only while a line
   is bought — `FoldHeading` "Bought" with its count (`buy-done-fold`), folded until tapped (`@State`), the bought
   rows under it when open (their `buy-N` still their place in `buyList()`; `toDoParts(kind: "shopping")` — To buy
   has no Priority part, a line the web app marked high stays among the open ones in its place). After a tick:
   "Bought “`<text>`”" (`buy-tick-undo-says`) and "Undo" (`buy-tick-undo`), which unticks it as a tap would (its
   reminder too). A plain `VStack` since 0.101, as To do (Traps there).
6. The add row at the BOTTOM: "Add something to buy" (`buy-add-text`), "Add" (`buy-add`, red); needs line
   `buy-add-needs` "Type what to buy first."

**Behaviour.**
- Tapping a line flips bought / not bought (`setActionDone`); a line sent to Reminders ticks or unticks its
  reminder too (0.62, below). ✕ removes the line (`removeLine`) and takes its reminder out of Reminders;
  Undo brings the line back, not sent (its reminder is gone), so Send offers it again.
- Tapping an offer → `addToBuyList(suggestion)` = `addAction(text: thing's name, kind: "shopping", itemId:,
  itemName:)`; the offer disappears because the thing is now on the OPEN list.
- Add → `addToBuyList(text:)` (a line with no thing behind it); blank refused with the needs line.
- **Offers** (`buySuggestions(today: Today.local)` = `shoppingSuggestions(items, actions, today)`): every
  thing that is not retired ("not in use") and is not already on the OPEN buy list (matched by thing id), with a
  reason from `shoppingReason` — the most urgent wins: "Needs replacing" (its condition has the `replace` flag —
  any condition, not just the built-in one; the reason text is fixed whatever the condition is called) >
  "Expired" (its Valid until is before today) > "Replace soon" (within `EXPIRY_SOON_DAYS` = 30 days) > "Restock"
  (a consumable). A date that cannot be read raises nothing. Sorted by reason (that order) then name
  (`jsLocaleCompare`). A bought (ticked) line no longer blocks its offer, so a consumable is offered again once
  bought — as in the web app.
- `openShoppingCount` (open buy lines) and `expiringOnTrip` (a trip's own "runs out before home", used by the
  trip checks) live in Shopping.swift; `openShoppingCount` is used by no native screen.

**Data.** `actions` records with `kind` "shopping"; a line taken from an offer keeps `itemId` and `itemName`.

**Tests.** Model `ShoppingListTests`: `testTheReasonsAreWhatTheThingItselfSays`, `testTheWorstReasonComesFirst`,
`testTakingUpAnOfferPutsItOnTheListAndStopsTheOffer`, `testABoughtLineStopsBeingOpenButTheOfferStaysAway`,
`testABuyLineSurvivesABackupAsABuyLine`, `testALineHeTypesHimselfNeedsNoThing`; `ShoppingTests`:
`testShoppingReasonMostUrgentReasonWins`, `testShoppingSuggestionsSkipsRetiredAndAlreadyListedSortsByUrgency`,
`testOpenShoppingCountCountsOnlyOpenShoppingKindActions`, `testShoppingReasonAnyNeedsReplacingConditionFeedsTheBuyList`,
`testShoppingReasonAnUnreadableDateRaisesNothingButStillRestocks`, and the four `expiringOnTrip` tests. UI
`testTheBuyListOffersWhatIsWornOutAndKeepsTheToDosSeparate` (starts "Nothing to buy."; the first offer is the
sample's Map, "Needs replacing"; taking it makes `buy-0` "Map", "1 to buy", and it is no longer offered; "Gas
canister" typed → "2 to buy"; ticking one → "1 to buy"; the To do side still "Nothing to do.");
`testEveryAddButtonIsReadyAndSaysWhatIsMissing`.

UI (0.62) `testToDoAndToBuyKeepTheirOwnTextAndUndoARemoval` (✕ on a buy line and Undo).

**Not covered by a test.** "Expired" and "Replace soon" offers in the UI; "All bought." (only via the Reminders
test on the iPhone).

---

## To buy → Apple Reminders (RemindersSend.swift, Store/ShopReminders.swift, PackingLibrary/BuyReminders.swift)

**Purpose and origin.** His pre-trip idea 9 (2 Oct 2026, 0.50): the buy list goes with him to the shop in the app
he already shops with. A line sent once is not sent again; a reminder ticked in the shop ticks its line here
(never the other way round). Read back whenever the app comes to the front (field test 8.4, 3 Oct 2026: "we had
to change tabs between To Buy and To Do for it to update", 0.55). Dated the day it is sent (field test 8.3, 3 Oct
2026: "there is no date, so it's very anonymous"; he chose the day he sends it, 0.57).

**What is on screen** (at the top of To buy, only when the buy list has at least one line):
- "Send 1 to Reminders" / "Send `N` to Reminders" (`buy-send`; 16 bold white on a red capsule, min height 44),
  only while some open lines have not been sent (`buyLinesToSend()`).
- After a press, a line (`buy-send-says`, 15 semibold; red on trouble, muted otherwise):
  - success: "`N` in Reminders, in the list “To buy · Packing”. Tick them there in the shop — they tick here too."
  - no access: "This device does not let the app into Reminders. Allow it in the device's Settings, under
    Reminders."
  - failure: "Reminders did not take them. Try again in a moment."
  The line is `@State`: it is gone when the screen is left.

**Behaviour.**
- Send: `ShopReminders.askAccess()` — true at once with full access; otherwise asks for FULL access to Reminders
  (the system question; the purpose string, iOS and Mac alike: "Your To buy list goes into Reminders, to take to
  the shop; what you tick there is ticked here."). Then `send(lines)`: finds the Reminders list titled exactly
  "To buy · Packing" (`ShopReminders.listName`) or makes it (in the source of the default reminders list, else a
  local source; neither → an error); for each line a reminder whose title is the line's text, in that list, with
  a due date of TODAY as year/month/day only (Gregorian, the device's time zone) — an all-day reminder, never an
  alarm; all saved, then committed once. Each line then gets `markSent(actionId:reminderId:)`, which stores the
  reminder's EXTERNAL identifier (the same on his iPhone and his Mac; the local identifier when there is none)
  in the line's `extra["reminderId"]` (`REMINDER_ID_KEY`) and bumps `updatedAt`. `markSent` refuses a to-do
  (kind must be "shopping") and an empty id.
- Read back (`ShopReminders.readBack(into:)`): when the To buy list's Reminders block appears (`.task`) and
  whenever the app becomes active (`RootView`, `scenePhase == .active`). It never asks for access: only with full
  access already granted. It takes the sent lines that are still open, asks Reminders which of those reminders
  are completed (`calendarItems(withExternalIdentifier:)`), and ticks those lines (`takeBought(reminderIds:)` →
  `setActionDone(true)`); it returns how many. A line is never un-ticked by a reminder.
- **Kept in step (0.62).** A sent line ticked or unticked HERE ticks or unticks its reminder
  (`ShopReminders.setDone`; `Library.reminderOf(actionId:)`), so a line unticked here after the shop ticked it
  is not ticked again at the next read back. A sent line removed here takes its reminder out of Reminders
  (`ShopReminders.remove`, the id from `removeLine`). Each time the Reminders block appears it also asks which
  sent, open lines' reminders are GONE from Reminders (`ShopReminders.gone` — deleted there); those count among
  "Send `N` to Reminders" again (`buyLinesToSend(gone:)`) — sent only when he presses Send, never by
  themselves, so a reminder that has merely not reached this device yet is never doubled behind his back. A
  new send gives the line its new reminder id. All three need full access already; without it nothing happens.
- `buyLinesToSend(gone:)` = open buy lines without a `reminderId`, or whose reminder id is in `gone`;
  `sentBuyLines()` = buy lines with one.
- Under the UI tests (`-uiTesting…`) nothing is asked of the system: a pretend Reminders in memory gives ids
  "pretend-`<line id>`-`<n>`"; `-pretendShopTicks` plays a shop where everything sent gets ticked (an untick
  here unticks it there); `-pretendShopDeleted` plays a Reminders list he has emptied (every sent reminder is
  gone). The pretend store keeps no dates, so the due date is seen only in Reminders itself.

**Data.** `extra["reminderId"]` on the buy line's `actions` record (the web app's model is untouched). The
Reminders list and reminders live in Apple Reminders (EventKit), outside the library. The Mac needs the
`com.apple.security.personal-information.calendars` entitlement (both entitlement files).

**iPhone vs Mac.** The same code (EventKit on both). "Comes to the front" = the scene becoming active.

**Tests.** Model `BuyRemindersTests.testALineIsSentOnceAndTickedFromTheShop` (only open buy lines go; a sent line
is not offered again; the reminder ids survive the records; an unknown reminder id ticks nothing; ticked twice =
0; a to-do cannot be marked sent); `ThingsAndCareFixesTests.testALineWhoseReminderWasDeletedThereCanBeSentAgain`.
UI `testTheBuyListGoesToReminders` (no Send with nothing to buy; "Send 2"; "2 in Reminders"; Send gone; a new line
→ "Send 1"); `testWhatWasTickedInTheShopIsTickedOnReturn` (iPhone only: sent, "2 to buy"; home and back → "All
bought."; one unticked here → "1 to buy", and still after home and back); `testALineWhoseReminderWasDeletedCanBeSentAgain`
(`-pretendShopDeleted`: sent, then "Send 2" again once the list is shown again).

**Not covered by a test.** The real EventKit path (list creation, the date, all-day, the external identifier,
removing, ticking, finding a reminder gone); the no-access and failure messages; read back on the Mac.

---

## What is kept per device (AppStorage) in this area

| Key | Type, default | Meaning |
|---|---|---|
| `ams.care.view` | String "list" | Care shows List or Calendar ("calendar"). |
| `ams.table.columns` | String "" | The table's columns, comma-separated ids; "" = the starting eight (seven until Battery, 0.86). |
| `ams.table.batteryArrived` | Bool false | The Battery column has been put among his chosen columns, once (0.86). |
| `ams.table.sort` | String "name" | The first sort level's key. |
| `ams.table.down` | Bool false | The first level runs ▼. |
| `ams.table.then` | String "" | JSON `[SortLevel]` — the "then by" levels (at most two). |
| `ams.table.filters` | String "" | JSON `{column id: [kept values]}`. |
| `ams.spotlight.on` | Bool true | Show my things in Spotlight (0.92, spec 06 §3d). |
| `ams.spotlight.indexed` | [String: String] | The fingerprint of each thing handed to this device's Spotlight, by thing id (0.92). |
| `ams.spotlight.generation` | String "" | The mark of the last hand-over, also kept in the index as its client state (0.92). |
| `ams.thing.before.folded` | Bool false | Before a trip on a thing's page is folded to its one line (0.104, item 3b) — for every thing. |

They live in this device's UserDefaults: they do not sync, are not in a backup, and a fresh device starts with
the defaults. Everything else in this area is library data (records → SwiftData → iCloud, docs/store.md).

---

## Open questions / discrepancies

Tags: [bug] the code does something wrong · [rule-break] against one of his standing rules · [doc] a
comment, doc or guide text disagrees with the code, or code that is dead · [untested] behaviour no test
pins · [idea] a gap worth deciding on.

1. [bug] Resolved in 0.62: the table and Change all offer `Library.bagNames()` — his own bags after the built-in
   names, the same answer as the thing's page (`testTheBagNamesOfferedIncludeHisOwnBags`, UI
   `testTheTableOffersHisOwnBagsAndOwnersAndAConditionReachesToBuy`).
2. [bug] Resolved in 0.62: the table and Change all store the condition's ID and show its label; things stored with
   a label are repaired on every read of the store (`repairConditionLabels`, run by `LibraryModel.reload`); the
   thing's page lights a stored label too; the comment's example says "Needs replacing"
   (`testAConditionStoredAsItsLabelIsRepairedToItsId`, UI `testAConditionStoredTheOldWayIsRepairedOnLoad`).
3. [bug] Resolved in 0.62: the table and Change all offer `ownerChoices()` (every owner his things name); with
   nobody named anywhere the thing's page keeps "Whose it is" and says the names come from Settings → Your choices
   (UI `testTheTableOffersHisOwnBags…`). Since 0.73 the list itself is there, its foot making the first owner
   (`testTheFirstOwnerIsMadeInsideWhoseItIs`).
4. [bug] Resolved in 0.62: his bag list is no table column, filter or sort key (`templatesForThings()`); a bag is
   made and deleted on Your bags only (`testHisBagListIsNotATemplateAThingIsTickedOnto`, UI
   `testTheBagListIsNoColumnOfTheTable`).
5. [rule-break] Resolved in 0.62: the dashboard's template weights and a care row name his bag list "Bags"
   (`shownName`) (`testCareAndTheDashboardSayBagsNeverContainers`).
6. [bug] Resolved in 0.62: the weight field keeps what he types and is read on Save by `readAmount` (a comma or a
   point, decimals); shown with `amountText` (88.7 stays 88.7); an unreadable weight saves nothing and says so
   under the field; the table's weight cell shows decimals too and writes only a real change
   (`testAnAmountTakesACommaOrAPointAndRefusesWhatIsNotANumber`, UI
   `testAThingsPageTakesDecimalsAPlaceNoBagAndCare`).
7. [rule-break] Resolved in 0.62: New on a name he has says "You already have a thing called that." and keeps the
   typed name (UI `testANewThingWithANameHeHasSaysSo`).
8. [bug] Resolved in 0.62: the bar says "`N` changed: `<sentence>`" on a line of its own, 15 pt (UI
   `testTheTableOffersHisOwnBags…`).
9. [bug] Resolved in 0.62: a weight that is not a number, or a negative one, is refused with "Type a weight in
   grams, like 250 or 12,5." under the button; spaces alone read "Leave blank" (UI
   `testChangeAllRefusesANonNumberAndCountsTicksOutOfSight`).
10. [bug] Resolved in 0.62: Undo puts back only the fields Change all altered, and only where they still hold what
    it wrote (`Library.undoChange`, `testUndoPutsBackOnlyWhatChangeAllChanged`).
11. [idea] Resolved in 0.62 (the gentlest version): ticks still survive the search and filters — on purpose,
    "narrow with a chip, then take the lot" — and the bar now says how many ticked things are not shown ("2 ticked
    · 1 not shown") (UI `testChangeAllRefusesANonNumberAndCountsTicksOutOfSight`).
12. [bug] Resolved in 0.62: filters and sort levels for a template that is gone are neither applied nor counted
    (`liveFilters`, `tableKnows`) and are dropped from what the table keeps
    (`testAFilterForADeletedTemplateIsForgotten`, UI `testATemplateDeletedTakesItsFilterAndColumnAlong`).
13. [bug] Resolved in 0.62: `TableColumns.ids` drops gone ids before anything counts them and falls back to the
    starting columns when none is left; the picker writes live ids only (UI
    `testATemplateDeletedTakesItsFilterAndColumnAlong`).
14. [bug] Resolved in 0.62: `careRows` also lists things on no template and leaves out "not in use" ones, so the
    list, the calendar, the summary and the dashboard agree
    (`testCareListsAThingOnNoTemplateAndLeavesOutOneNotInUse`).
15. [bug] Resolved in 0.62: the year-ahead bars count calendar months, this month first; a service in the
    thirteenth month is on no bar (`testTheYearAheadCountsCalendarMonths`).
16. [doc] Resolved in 0.62 (decided, no change in the app): each number counts what its own screen shows — the
    "Your things" door everything Your things lists, the Care line and the kit only things in use ("not in use"
    comes only from the web app). Said under The Care tab.
17. [idea] Resolved in 0.62 (in part): the thing's page edits a care schedule and care notes ("Care"), so Care is
    no longer only the web app's records (UI `testAThingsPageTakesDecimalsAPlaceNoBagAndCare`). Left on purpose:
    photos of a thing, price, currency, dates bought/warranty, quantity owned, charge type, "not in use" and the
    care link — nothing he has asked for, and the web app still edits them; size, model, serial, packer, runs out,
    per night and charges stay in the table, where they are edited already.
18. [bug] Resolved in 0.62: the thing page lists, under its own Notes, every note its templates keep for it
    on their rows ("On the <template> template: <note>", `thing-row-note-N`; `Library.rowNotes`) — a row's note
    still wins on its template, and the thing's own note stays the thing's (model `RowNotesTests`, UI
    `testAThingsPageShowsTheNotesItsTemplatesKeep`).
19. [idea] Resolved in 0.62: "Usually packed in" ends with "No bag" (value ""), and a bag name not among the
    offered ones is shown as a pill of its own, lit (UI `testAThingsPageTakesDecimalsAPlaceNoBagAndCare`).
20. [idea] Resolved in 0.62 (the gentlest version): Kept at home stays a text field, with his places as pills under
    it — a tap spells a known place the way the table does (UI `testAThingsPageTakesDecimalsAPlaceNoBagAndCare`).
21. [bug] Resolved in 0.62: each side has its own add text (UI `testToDoAndToBuyKeepTheirOwnTextAndUndoARemoval`).
22. [rule-break] Resolved in 0.62 (decided: Undo rather than a question — a quick list that asked each time would
    be slow): ✕ removes at once and "Removed “…” · Undo" brings the line back
    (`testALineRemovedComesBackWithUndoAndItsReminderIsNamed`, UI
    `testToDoAndToBuyKeepTheirOwnTextAndUndoARemoval`).
23. [bug] Resolved in 0.62: a line removed here takes its reminder out; ticking or unticking here ticks or unticks
    its reminder; a line whose reminder was deleted in Reminders is offered by Send again (only on his press)
    (`testALineWhoseReminderWasDeletedThereCanBeSentAgain`, UI `testWhatWasTickedInTheShopIsTickedOnReturn`,
    `testALineWhoseReminderWasDeletedCanBeSentAgain`).
24. [bug] Resolved in 0.62: confirmed (the row kept the old number), and each row now follows its bag's numbers
    unless the field already says them (UI `testYourBagsShowsANumberChangedOnTheBagsPage`).
25. [bug] **`followThing` used the UTC date.** Resolved in 0.62 (the trips area, F036): it goes by
    `Library.localToday()`, the device's own date.
26. [bug] Resolved in 0.62: the table sorts with `jsLocaleCompare` (base), as Your things and the templates do
    (`testTheTableSortsAccentedNamesAsYourThingsDoes`).
27. [doc] Resolved in 0.62: `KitDashboard`'s comments say it is the foot of the tab and that template bars are not
    buttons; `headHeight` is gone; `CareScreen` says "a sheet"; `deleteBag`'s doc comment is back above `deleteBag`
    (the `@discardableResult` was already on it).
28. [doc] Resolved in 0.62 (decided: kept): these ports stay — the parity tool (`Core/Sources/parity`) checks them
    against the web app, which is still in use during the change-over, and a rewrite should start from them;
    `Library.setStorage` stays as the plain setter its model test pins. Nothing on screen depends on them.
29. [rule-break] Resolved in 0.62: the bag delete's main button is full red ("Delete"); pressed before a bag is
    chosen it says "Choose where its things go first — another bag, or No bag." under it (UI
    `testABagIsRenamedAndDeletedFromItsPage`).
30. **Resolved in 0.62** — ~~[untested] Escape on the Mac: no screen in this area declares a keyboard shortcut.~~
    Escape (⌘. on an iPhone keyboard) presses Cancel on a thing's page and on Change, and Done on Your things,
    Your bags, a bag's page, the table (as a sheet — not the Mac's own window), Filter, Sort and Columns; never a
    Save (spec 06 §20). Pinned by `testEscapeCancelsAThingAndClosesCaresWindows` (a renamed thing cancelled, Your
    things behind it still open; Your bags; the table's Filter alone, then the table — on the Mac the window stays
    and Done closes it); a bag's page, Sort, Columns and Change by the code only (the same one line). With
    Escape planted on Save the test goes red on the iPhone ("Escape saved the thing").
31. **Resolved in 0.62** — ~~A to-do found by the search goes nowhere.~~ `SearchScreen.chose` closes the
    search and sets `model.tabToOpen = .actions`; the frame opens the To do tab. Pinned by
    `testASearchedToDoOpensTheToDoTab` (Home spec).
32. Withdrawn (his word, 5 Oct 2026): there is no 15-pt floor in this app — it uses Apple's standard text styles (spec 06, "Type"). Was: [rule-break] **Small type**: "Delete thing" / "Delete bag" 13 (`SmallDeleteButton`'s
    default; only the grab list's delete passes 15), the bag glance line 12, Your bags' column names 10, the
    bag page's number titles 11, the table's cells 13–14, headings 12 and bands 11, the kit figures' words 12
    and the year-ahead months 10, the calendar's weekday row 11 and counts 10, the Care doors' second lines 13.

## Redesign B, stage 3 (0.112, 11 Nov 2026) — Care, Your things, To do

Nothing stored changes. Where the text above describes the looks of these screens, read this instead; what they hold and do is unchanged.
- **Care tab.** **Your things**, **Bags** and **All your things · table** (the doors) are one **grouped list**: one card (corner 14,
  `Theme.card`), hairline between rows, a chevron on each row. **List | Calendar** is a segmented control (it was two buttons;
  the same choice, the same memory). The care sections (**Overdue**, **Due soon**, the later ones and Done today as before) are
  **grouped cards**: a heading above a rounded card with its services, hairlines between. Overdue and Due soon open, the far ones folded, as before.
- **Your things page** (from Care). Top line: **‹ Care** at the left (it closes the page, as before), a full-colour **Done** at the right
  (⌘S on the Mac; Escape = leave). Under it a big **orange** Large Title "Your things" (the Care colour), the **search field**,
  and the **count in orange** ("12 things", "3 of 12" when searching). The things stand in **one grouped card**: a row per thing
  (name, the templates in violet, where it is kept, as before), hairline between, a chevron; the "Just added" part stays at the
  top of the list until the page is left. A floating full-colour **＋ New thing** at the **bottom right** (`things-new-open`) opens the
  "A new thing" field at the foot (`thing-new-name`, New `thing-new`, focused at once) and hides itself; the field stays open
  to add several, its ✕ (`things-new-close`) closes it and brings the button back. Until 0.111 the field was always open.
  The new thing is shown under Just added as before. The search's ✕ empties it.
- **To do tab.** A big **red** Large Title "To do"; under it **To do | To buy** as a segmented control (it was a pair of pills), and the
  **search** field beside the title (the magnifier of the tab, same search). The to-dos stand in **grouped cards**: **Priority**,
  **Others** and **Done** stay as parts of their own, each a card with hairlines; Done stays folded until tapped, Undo under
  the list as before. The red badge on the tab is unchanged. The to-buy side keeps its lines and buttons (Send to Reminders etc.).

## Redesign B, stage 4 (0.113, 11 Nov 2026) — edit pages, Care headings

Nothing stored changes.
- **Edit pages.** The page of a thing, of a bag and the other edit pages wear the B top bar and cards of spec 06 (Redesign B, stage 4);
  what they hold and do is unchanged.
- **Care's Overdue and Due soon headings.** **Overdue** never folds, and was drawn as a disabled button, so it looked faded; it is now
  drawn in its **full red**. **Due soon** likewise in its **full orange**. The other sections fold as before.

## To buy suggests (0.114, 11 Nov 2026) — Add something to buy

Nothing stored changes. Same rule as ＋ Add on a trip (spec 03, 0.112) and "Or type a new thing" (spec 04, 0.113).
- **Chips under "Add something to buy".** While the field holds text, up to **4** of his things show as chips in the To do red
  (row `buy-add-suggestions`, chips `buy-add-suggest-<n>`). Match = the name contains what he typed, ignoring case and accents; names
  that **start with** it first, then the rest A–Z. Nothing typed = none. Code: `Library.buyAddSuggestions(typed:limit:)`.
- **Left out:** reminders, and anything already open on the To buy list (by thing or by name). **Bags and things "not in use" are
  offered** — he may be replacing them.
- **A tap puts a line on To buy linked to that thing**, so the thing's "Worth buying" offer stops showing (it is already open).
  Typing a name and pressing Add makes a plain line, as before.

## Inventory step 1 (0.115, 11 Nov 2026)

Plan: `docs/inventory/plan.md`. Core code: `Core/Sources/PackingLibrary/Inventory.swift`. Later: room walk (0.116), papers/receipts
(0.117), warranty reminder + insurance PDF (0.118). Not in 0.115: serial scanning with the camera, "Gone" with a date.

**Stored.** On the thing: `price` (per piece), `currency`, `acquired` (bought on), `serial`, `warranty` (the END date), `qtyOwned`,
`model`, `manufacturer` (Brand), `storage` (the room). Extra keys: `staysHome`, `spot`, `shop`, `valueNow` (his own figure).
Nothing he placed moves; Brand only moves from lower on the page into the Details card.

**Details card** (`thing-details`). On a thing's page right under Photos, in Care's orange. While the thing has none of the lines
filled, it is folded to one "Add details" button (`thing-details-open`); open, it shows the lines below.
- Brand `thing-brand` (moved here), Model `thing-model`, Serial number `thing-serial`.
- Bought on `thing-bought-on` (a date).
- Bought at `thing-bought-at` (the shop). While typing, shops used before on other things show as chips `thing-shop-suggest-<n>`.
- Price per piece `thing-price` + currency `thing-currency` (SEK by default; others chosen per thing).
- Value today `thing-value`: the app's estimate shown greyed = price less 15 % a year since bought, never below 10 % of the price.
  Typing his own figure overrides it (stored as `valueNow`); clearing it returns to the estimate.
- Warranty: chips `thing-warranty-<0|1|2|3|5>` (None, 1, 2, 3, 5 years) counted from the bought date; stores the end date. The line
  `thing-warranty-says` then reads "until 3 Mar 2027 · 1 year 4 months left" (past end: says it ended).
- `thing-complaint`: a quiet line "Complaint right until …" (Swedish 3-year reklamationsrätt = bought date + 3 years) on a thing that
  has a bought date and NO warranty. No reminder.
- How many you own `thing-owned-count` (`qtyOwned`). A set is one thing x count; total = price x count.
- "Stays at home" switch `thing-stays-home` (`staysHome`): never offered on trips, templates or ＋ Add suggestions; stays in Your
  things. The switch is not shown when the page is a trip's, a template's or a ＋ Add suggestion's thing context.

**Kept at home = Room ▸ spot.** The drop-down offers his places, then the starter rooms he does not have yet: Hall, Kitchen, Living
room, Bedroom, Office, Bathroom, Laundry, Storage, Garage, Attic, Cellar, Car, At work. A starter room he picks joins his places list
on Save (not before; Cancel adds nothing). Under it the field "Spot" `thing-spot` (Top shelf, Box 3) takes any words; spots used
before in that room show as chips `thing-spot-suggest-<n>`.

**Your things.**
- Segmented `things-view` (`things-view-all`, `things-view-travel`, `things-view-home`): All · Travel · At home. All is the start and is
  grouped by room (`things-room-<n>`, his places' order, then rooms only things name, "No room" last) once
  there is more than one group. Travel = things not marked Stays at home; At home = things marked Stays at home. A row keeps its
  A–Z number in its id (`thing-row-<n>`) whichever way the list is grouped. The totals line counts what the view shows.
- Search also finds brand, model, serial, shop and spot (besides name, notes, etc.).
- Totals line `things-total`: "214 things · 86 400 kr paid · 61 200 kr today" — paid = price x count, today = value today x count,
  SEK things only; "+ 2 in other currencies" when some things are in another currency and left out.

Tests: one data test per rule (value estimate and floor, warranty end and months left, complaint right, shop/spot suggestions,
totals, starter rooms) and one screen test finding the card by `thing-details`.

## Inventory step 2 — the room walk (0.116, 11 Nov 2026)

Plan: `docs/inventory/plan.md` (answer "Room walk", round-2 #5 camera straight back with a running count, #6 the app suggests the
name on the device and he confirms, #7 sets = one thing x count). Core: `Core/Sources/PackingLibrary/RoomWalk.swift` with
`Library.walkAdd(name:room:count:staysHome:)` and `Library.nameGuesses(_:have:)`. Nothing he placed moved.

**Entry.** Care > Your things has a second floating button "Room walk" `things-walk-open`, beside "＋ New thing". It opens the walk page.

**Pick a room.** The room list shows his own rooms first, then the starter rooms he does not have yet (Hall, Kitchen, Living room,
Bedroom, Office, Bathroom, Laundry, Storage, Garage, Attic, Cellar, Car, At work). Each room is a chip `walk-room-<n>`. A starter room
picked joins his rooms (places list). Under each room a line `walk-added-<n>` says what was added there during this walk; the
line is absent for a room with nothing added. "Done" `walk-done` on the room list closes the walk.

**In a room.**
- iPhone: the camera opens straight away (photo-taker pills, id prefix `walk-photo`). Mac (no camera): Choose a photo / Choose a file, same flow.
- Running count `walk-count`: "12 in Kitchen" (things in that room, shown at the top).
- Name field `walk-name`. After a photo the app suggests up to 3 names, chips `walk-guess-<n>`, from `Library.nameGuesses(_:have:)`
  (Apple's on-device image recognition, nothing sent anywhere; names he already has are left out of the suggestions). Tap one to fill the name, or type another.
- How many: `walk-qty-minus`, `walk-qty-plus`, value `walk-qty` (starts at 1, never below 1). A set of 6 glasses = one thing x 6 (`qtyOwned`).
- "Stays at home" switch `walk-stays-home` (off by default; on = `staysHome`: never offered on trips, templates or ＋ Add).
- "Save · next" `walk-save` (full colour): `Library.walkAdd(name:room:count:staysHome:)` makes the thing with that room as its place,
  the count, the switch and the photo, then clears the form and opens the camera again. A name he already has (compared without capitals or accents) is
  refused; the line `walk-needs` says so and nothing is saved. A photo is optional; a name alone saves. An empty name is not saved.
- "Done" `walk-done` ends the room and returns to the room list.

**Afterwards.** Things added in the walk show in Your things grouped under their room (the All view, 0.115), each with its photo.

Tests: data test `RoomWalkTests` (walkAdd stores room, count, staysHome; duplicate refused; nameGuesses drops names he has and caps at 3);
UI test `testRoomWalk` (open the walk, pick a room, type a name, save, see the count and the room list line).

## Inventory tab (0.117, 11 Nov 2026)

His words: "I cannot find an entry point for the new items perspective — the items not related to packing per se, more inventory
related. Can we make an inventory page?" He picked: its own tab. This changes his 11 Nov interview answer "inside Care > Your
things, no new tab" (plan: `docs/inventory/plan.md`). Care > Your things is unchanged, and the room walk (0.116) is still there too;
nothing he placed moved. Build order moves: 0.117 Inventory tab, 0.118 Papers (was 0.117), 0.119 reminders + insurance PDF.

**The tab.** A sixth tab "Inventory", colour teal #0f8b8d, a hand-drawn house mark (`SectionMark`), between Care and To do on the iPhone
tab bar (`tab-inventory`) and in the Mac sidebar. The To do tab keeps its red badge. Mac: Go > Inventory, ⌘7 (⌘1–⌘6 unchanged;
Settings stays ⌘6 / ⌘,). Tab order: Home, Trips, Templates, Care, Inventory, To do (Settings via the nut / last sidebar row).

**The page** (`screen-inventory`), big teal title "Inventory" (`inventory-title`), scrolls under the floating tab bar.
- **Totals card** `inventory-totals`: how many things (sum of `qtyOwned`), what they cost (price × how many, SEK only), worth today
  (the 0.115 estimate: −15 % per year since the bought date, floor 10 % of the price; his own Value today wins). Things priced in
  another currency are left out and the card says how many ("+ 2 in other currencies"), as in Your things (0.115).
- **Rooms card**: one row per room, `inventory-room-<n>`, with how many things (sum of how many) in it. Things with no room come last as
  "No room" (also a row). Source: `Library.inventoryRooms()` in `Core/Sources/PackingLibrary/InventoryPage.swift`. Tap a row: that room's
  things — the same Your things list, filtered to the room, back button "‹ Inventory".
- **"All things"** row `inventory-all`: opens the whole Your things list (the All view).
- **Warranty ends soon card**: things whose warranty ends within 60 days from today, soonest first, each a row `inventory-warranty-<n>`
  reading e.g. "12 days left"; tap opens the thing. Hidden when none. Source: `Library.warrantiesEndingSoon(today:days:)` (days = 60).
- **Floating button** "＋ Room walk" `inventory-walk-open`, full colour (teal), bottom right: opens the 0.116 room walk page.
  Care > Your things keeps its own `things-walk-open`.

**Docs.** What's new 0.117 entry; How it works: Inventory topic (section `.inventory`) and the frame line now says six tabs and ⌘7;
the keyboard line adds ⌘7 for Inventory.

Tests: data test `InventoryPageTests` (inventoryRooms counts and puts "No room" last; warrantiesEndingSoon honours the 60 days and
sorts soonest first); UI test `testInventoryTab` (open the tab, find title, totals, a room row and the walk button by identifier).

## Papers (0.119, 11 Nov 2026)

His picks (plan `docs/inventory/plan.md`): receipts as photos taken as you go; manuals "link first, a stored PDF when wanted". This version has the photos and the link; a stored PDF manual is NOT in it.

**The card.** On a thing's page, right under Details: the Papers card (`thing-papers`), Care's orange. While the thing has no papers it is folded to one button "＋ Add papers — receipt, manual, warranty card" (`thing-papers-open`). Screen: `App/Sources/Screens/ThingPapers.swift`; rules: `Core/Sources/PackingLibrary/Papers.swift`.

**Adding.** On iPhone "Take a photo" (`thing-paper-take`) opens the camera at once; "Choose a photo" (`thing-paper-take-pick`; under the tests a drawn "Photo of a paper" pill `thing-paper-take`, both devices) picks from Photos; "Choose a file…" (`thing-paper-take-file`) a picture from a folder; on the Mac a photo can also be dropped on the card. A paper is kept the moment it is taken (like the thing's photos), not on Save.

**Kinds.** Receipt · Delivery note · Warranty card · Manual · Other. A new paper starts as Receipt. Chips under each paper (`thing-paper-<n>-kind-<kind>`, kind = receipt|deliveryNote|warrantyCard|manual|other) change it.

**Showing.** Each paper is a small picture (`thing-paper-<n>`) with its kind and date. Tap: full size, swipe between them (`thing-papers-full`). Remove (`thing-paper-remove-<n>`) asks "Remove paper 1?" with Keep it (`thing-paper-remove-no`) / Remove paper (`thing-paper-remove-yes`).

**Limit.** `THING_PAPERS_MAX` = 12 per thing. Separate from the thing's two photos (how it looks).

**Manual link.** A line in the Papers card (`thing-manual-link`): type or paste the web address; Open (`thing-manual-open`) opens it in the browser. Kept on Save like the rest of the page (not at once).

**Storage.** Each paper = a photo record in the photos store + an entry in the thing's `extra["papers"]` = [{id, kind, at (ISO)}]. The manual link is `extra["manualLink"]`.

**Everywhere else.** Synced to both devices (iPhone, Mac, Anna's shared things) and kept in backups like every photo. Deleting a thing deletes its papers. Worth a look never offers a paper's photo as left over. Shared templates and trips never carry papers. Inventory tab and Your things rows are unchanged.

**Docs.** What's new 0.119; How it works: the thing's page lines (Papers, Manual link) and the page-order line now lists Papers after Details.

## Reminders, insurance list, No receipt yet (0.120, 12 Nov 2026)

**Reminders.** A switch on the Inventory tab, "Remind me at 9:00" (`inventory-remind`), per device (not synced), off to begin with. Turning it on asks the device's notification permission once; refused = switch goes back off. Rules (Core `Core/Sources/PackingLibrary/InventoryReminders.swift`, `inventoryReminders(today:)`): (1) 30 days before a thing's warranty end date, at 9:00, "Warranty ends in 30 days — <thing> — warranty until <date>"; (2) on the day a thing's care is due (its care schedule on Care), at 9:00, "Care due today — <thing>"; (3) things "not in use" never remind; (4) at most 40 waiting (soonest first). Scheduling: `App/Sources/Store/InventoryReminders.swift`, rebuilt when the switch, the things or the care schedules change. Tapping a reminder opens the Inventory tab.

**Insurance list (PDF).** Button "Insurance list (PDF)" (`inventory-pdf`) on the Inventory tab. Core: `insuranceList(today:)`; drawing: `App/Sources/Screens/InsurancePDF.swift`. A4, always light (not dark). Order: a title part with the date and totals (how many things, paid, worth today); then room by room in the Inventory tab's order, "No room" last, each room with its own totals; each thing with its photo, name and the filled-in details among Brand, Model, Serial, Bought on, Bought at, Price, Value today, Warranty until, Spot (empty ones left out); at the end the receipt photos (papers of kind Receipt), each captioned with the thing's name. Then the share sheet (iPhone) / sharing menu (Mac) to send, print or save. Under the tests a line `inventory-pdf-said` reads "PDF ready — N pages".

**No receipt yet.** A row (`inventory-noreceipt`) on the Inventory tab with the count of things in use that have no receipt photo (Core `noReceiptRows()`). Tap: Your things opens with only those things, to add receipts one by one.

**Stays at home moved.** The switch (`thing-stays-home`) left the folded Details card and is now a line of its own on the thing's page, right under Photos and above Details, always visible (before 0.120 it was the last line of Details, hidden while Details was folded). Same id; it still keeps the thing off trips, templates and ＋ Add. Page order: Photos, Stays at home, Details, Papers.

**Unchanged.** Totals, rooms, Warranty ends soon, room walk, trips, templates, to-dos. A stored PDF manual is still NOT built.

**Docs.** What's new 0.120; How it works: three new lines in the Inventory part. Tests: one data test per rule in Core; one screen test finds `inventory-remind`, `inventory-pdf`, `inventory-pdf-said`, `inventory-noreceipt`.

## Serial scan, Gone, currencies, PDF manuals (0.121, 12 Nov 2026)

Core: `Core/Sources/PackingLibrary/InventoryMore.swift`.

**Serial scan (iPhone only).** A small scan button (`thing-serial-scan`) beside Serial in the thing's Details card opens the camera with Apple's live text/barcode scanner; tapping the number or barcode it outlines fills Serial. `Library.cleanSerial` drops a label in front ("S/N:", "Serial No.", "SN", "Seriennummer", "Serienummer", "Ser. Nr" and similar), spaces and a stray colon/dash/#/.; the number stays as printed (inner spaces kept); "SN" and "No." count as labels only when no letter follows (never "SNOW1"). Mac: no scan button, type it.

**Gone.** A line "Mark as gone…" (`thing-gone-open`) on a thing's page opens a page with Cancel (`gone-cancel`) and Save (`gone-save`): the day (`gone-date`, today by default); how (`gone-how-sold`, `gone-how-givenAway`, `gone-how-broken`, `gone-how-lost`, `gone-how-stolen`; `GoneHow`); when Sold, what it sold for (`gone-sold-for`, kronor unless another currency is typed). Stored as `GoneMark` under the item's extra key `gone` (`GONE_KEY`) via `Library.setGone`; a gone thing is also retired ("Not in use"): never on trips, templates, ＋ Add, reminders, totals or the insurance list; photos, papers and price kept. Its page shows `Library.goneLine`, e.g. "Sold 3 Mar 2027 · 1 200 kr" (`thing-gone-says`), with "Back in use" (`thing-gone-undo`), which clears the mark and un-retires it. Your things has a fourth view "Gone" (`things-view-gone`), `goneThings()`, latest first, with "N gone · sold for X kr" at the top (`Library.goneTotals`). The Inventory tab has a row "Gone" (`inventory-gone`) with the count; it opens that view.

**Other currencies in totals.** `CurrencyRates` (kronor per unit): a price in EUR, USD, GBP, NOK, DKK and about 20 more (CHF, ISK, PLN, CZK, HUF, JPY, CNY, CAD, AUD, NZD, THB, TRY, HKD, SGD, KRW, INR, MXN, BRL, ZAR …) counts at today's rate (`inKronor`). Rates are fetched once a day from the European Central Bank's published rates via frankfurter.app (no account, nothing about the owner sent), stored on the device (`fromStored`, `parse`); until the first fetch rough `builtIn` rates apply (day empty). `CurrencyRates.code` understands "€", "$", "£", "euro", "kr". Under a foreign price the Details card says "≈ 1 234 kr" (`thing-price-sek`). Totals say "N counted at today's rates" when some were converted; only an unknown currency is still left out. The Inventory tab says which day's rates (`inventory-rates`).

**Manual as PDF.** In the Papers card the button "Add a PDF" (`thing-paper-pdf`) picks a PDF from Files (iPhone) or Finder (Mac). Up to 25 MB (`PAPER_PDF_MAX_BYTES`), must start with %PDF; kept by `addPaperPDF` as a Manual paper (a PhotoRecord holding a `data:application/pdf` URL), named after the file (".pdf" dropped; "Manual" if empty); synced to the other device and in backups like photos; the 12-paper limit still applies. Its row shows a PDF tile and the file name; tapping opens the PDF full screen (`pdf-view`, Done `pdf-done`, Share). The Manual link is unchanged.

**Version.** 0.121 build 1.

**Docs.** What's new 0.121; How it works: Details, Papers, Your things and Inventory parts. Tests: one data test per rule in Core (cleanSerial, gone, rates, PDF); screen tests find the identifiers above.

## Gone by year, serial on the room walk, sample things (0.122, 12 Nov 2026)

**Gone by year.** `Library.goneByYear` returns one summary per year (newest first) of the gone things; the Gone view shows one line each, id `things-gone-year-<yyyy>`, e.g. "2026 · 3 gone · 1 sold for 1 200 kr · lost or stolen worth 5 100 kr" (replaces the single all-years line of 0.121). "Worth" = the value on the day it went: the item's own "value today" if set, else price reduced 15 % a year from the bought date, floor 10 % of the price; times the count; in kronor (other currencies through `CurrencyRates.inKronor`).

**Serial on the room walk.** After the photo, Vision text recognition (on device, nothing sent) reads the lines; `Library.serialGuess(lines)` picks a labelled serial ("S/N:", "Serial No.", "SN", "Seriennummer" ...; cleaned like `cleanSerial`). The walk shows "Serial  <number>" (`walk-serial`) with a clear button (`walk-serial-clear`); "Save · next" calls `walkAdd(..., serial:)`, which stores it as the new item's Serial. iPhone and Mac. No label found: nothing shown.

**Sample things.** Added once on the iPhone when 0.122 first opens (a one-time flag; the Mac receives them through iCloud sync): Sofa (IKEA Söderhamn, Living room, 8 995 kr), Fridge (Bosch, Kitchen, 10 990 kr), Cordless drill (Makita, Storage, 2 495 kr), Robot vacuum (Roborock, Living room, 5 990 kr, warranty ends 20 Dec 2026 so it shows under "Warranty ends soon"), Espresso machine (Sage, Kitchen, EUR 549 bought in Vienna, shows the kronor conversion). All "Stays at home", each with a drawn picture, brand, model, serial, room + spot, bought date, shop, price, warranty. Each carries a sample mark in its extra data; Settings > "Remove the sample things" asks first and removes only items with that mark.

**Version.** 0.122 build 1. **Docs.** What's new 0.122; How it works: room walk, Your things, Inventory.

## Gone this year in the insurance PDF, Sample tag (0.123, 12 Nov 2026)

**Gone this year.** `InsuranceList.gone` returns the things whose gone date is in `goneYear` (the current calendar year), newest first; `InsuranceList.goneYear` is the year line, same format as the Gone view ("2026 · 3 gone · 1 sold for 1 200 kr · lost or stolen worth 5 100 kr"). In the PDF the part "Gone this year" comes after the rooms and before the receipts: heading, year line, then each gone thing in full like the room lines (photo, brand, model, serial, bought on, shop, price) plus "Went" (e.g. "Stolen 3 Mar 2026") and, for Lost/Stolen, "Worth when it went" (same rule as 0.122). Their receipt photos are appended to the Receipts pages. Shown only when something went this year. Before 0.123 gone things were excluded from the PDF entirely; room totals still exclude them.

**Sample tag.** Sample things (0.122 sample mark) show a small "Sample" tag after the name in Your things rows, id `thing-row-<n>-sample`; the thing's page shows a quiet line under the name, id `thing-sample`: "Sample thing — Settings ▸ Remove the sample things takes it away." In the insurance PDF their names read "<name> (sample)".

**Version.** 0.123. **Docs.** What's new 0.123; How it works: Insurance list, Sample things.

## Lending, spare parts, claim letter, sell ad, quarterly check, shared receipts, labels (0.124, 12 Nov 2026)

**Lent to.** `LentOut.swift`: `extra["lent"]` = {to, on}; `lentThings` lists them; reminder kind `lent` at 9:00 three weeks after `on`, repeating every three weeks while lent ("Ask Anna for the Drill back"). Thing page: "Lent to…" (asks who and the day, today by default) under Stays at home / Gone, then "Lent to Anna · 1 Nov 2026" with "Back home". Ids `thing-lent-open`, `thing-lent-to`, `thing-lent-save`, `thing-lent-back`, `thing-row-<n>-lent` (the "Lent" tag in Your things), `inventory-lent` (Inventory row "Lent out").

**Spare parts and refills.** `SpareParts.swift`: `extra["parts"]` = list of {name, every (3/6/12 months), last bought}. `syncPartsToBuy(today:)` runs when the app opens and comes to the front and adds a To buy line "<part> for <thing>" for each due part; ticking that line bought sets the part's last bought to that day; "Bought today" does the same by hand. Card folded when empty. Ids `thing-parts-open`, `thing-part-name`, `thing-part-every-<months>`, `thing-part-add`, `thing-part-<n>`, `thing-part-<n>-bought`, `thing-part-<n>-remove`. **Maintenance:** the Care choice now also offers Every week and Every 2 weeks (before a month was the shortest); hint "What to do, e.g. Print a test page". Care reminders at 9:00 as since 0.120.

**Claim letter.** `ClaimLetter.swift`: for a thing inside its 3-year complaint right (reklamationsrätt) or its warranty, "Write a claim letter" (`thing-claim-open`); the user types the fault (`claim-problem`); a Swedish letter to the shop (`claim-letter`) with what, brand, model, serial, bought where/when, price, the fault, complaint right/warranty, request for repair or replacement, receipt attached. Copy (`claim-copy`), Share (`claim-share`), plus Share the receipt photo.

**Sell ad.** `SellAd.swift`: "Sell it…" (`thing-sell-open`) writes a Swedish Blocket ad: title (`sell-title`, brand + model or name), price (`sell-price`, today's value rounded to 50 kr, editable), text (`sell-text`: bought when/where, new price, receipt there, warranty left). Copy (`sell-copy`), Share with photos, Open Blocket (`sell-blocket`); "Mark as gone" one tap after a sale.

**Quarterly check.** `QuarterlyCheck.swift`: `extra["lookedAt"]` (`CHECKED_KEY`) holds the day a thing was last looked at; things added this quarter count as checked. **0.127:** until then the day sat under `extra["checked"]` — the name of a trip line's tick, which every thing has (`Item.checked`, read back as true/false) — so a stored day came back as a tick: lost on the next load, and a backup holding one was refused on restore ("template 1, row 1: checked"; nine model tests red since 0.124). `Library.liftOldStamp` moves a TEXT under "checked" to `lookedAt` wherever a thing is read from storage (`Library(records:)`) and `liftOldStamps(inBackup:)` does it for a backup file's template rows, things and stored things before it is read (`Importer.backup(in:)`, so restore and first import); a trip's lines are untouched. A day already read back as a tick before 0.127 is gone (the thing is asked about again this quarter); the stray tick on such a thing changes nothing (a new trip's lines start unticked). Tests: `testTheQuarterlyCheckDayComesBackAsADayNotATick`, `testADayUnderCheckedFromAnOlderBuildIsMovedNotRefused` (BackupTests). Quarters start 1 Jan, 1 Apr, 1 Jul, 1 Oct; reminder at 9:00 on those days. `QuarterlyCheckScreen`: room by room, "Still have it?"; "Still here" keeps, "All still here" a whole room, "Gone…" marks gone today with how. Inventory row "Quarterly check · N to look at". Ids `inventory-check`, `check-room-<n>`, `check-keep-<n>`, `check-gone-<n>`, `check-room-all-<n>`, `check-done`.

**One receipt for several things.** `sharePaper`, `receiptsElsewhere`: in the Papers card "Use a receipt you already have" lists receipts on other things; tapping one attaches the same paper (one picture, no copy). Removing it from one thing keeps it on the others. Ids `thing-paper-reuse`, `reuse-receipt-<n>`.

**Labels.** `ThingLabels.swift`: "Label for P-touch" (`thing-label-open`, `thing-label`, `thing-label-share`) — a 12 mm label with a small square code and the thing's name, as places since 0.69; link `AMSPACKING://T/<code>` opens the thing. Each thing gets a short code kept with it.

**Version.** 0.124. **Docs.** What's new 0.124; How it works: thing's page, Care, Papers, Inventory.

## Look-alikes (0.125, 12 Nov 2026)

**Purpose and his words.** Over the years the same thing gets typed in twice (a "Sunglasses" on one template, a "Sun glasses" on another). He wants the app to find these and let him join them, never merging by itself.

**Storage.** `Core/Sources/PackingLibrary/LookAlikes.swift`.

| Key | Where | Meaning |
|---|---|---|
| `notSame` | a thing's `extra` | list of the ids of things he said are not the same as this one; written on both things of the pair by `markNotSame(a,b)` |

**Behaviour.**
- `lookAlikeGroups()`: two or more of his things belong together when their names are the same once spaces, punctuation, capitals and a trailing plural -s are ignored ("Sunglasses" / "Sun glasses" / "sunglass"), or when they have the same serial number (empty serial never counts). Pairs marked `notSame` are not offered again. Bags are not offered.
- `markNotSame(a,b)`: "Not the same" on a pair; never asked about that pair again.
- `mergeThing(keep:from:)`: the kept thing keeps its own name and anything it already has; empty details (brand, model, serial, bought on, price, shop, warranty, notes, ...) are filled from the other; photos and papers are joined; every template, kit, trip line (past and ahead), reminder, lending, spare part and label that pointed to the other thing now points to the kept one; on a trip both were on, the two lines become one (ticked if either was ticked). The other thing is then deleted. It cannot be undone, so the page asks first.

**Screen.** `App/Sources/Screens/LookAlikes.swift`, `LookAlikesPage`. The Inventory tab has a row "Look-alikes" with the number of pairs (`inventory-lookalikes`, `lookAlikePairs()`), shown only when there is one; opens `LookAlikesPage` as a sheet (Back "Inventory", Done = Esc). One card per pair (`lookalike-group-<n>`, the reason "Same name" / "Same serial number" on top): both things side by side (photo, name, brand model · room · serial, the lists it is on) with "Keep this one" under each (`lookalike-merge-<n>-<m>`, m 0/1) which asks "Merge <other> into <kept>?" (Merge `lookalike-merge-yes` / Cancel); test launch argument `-uiTestingLookAlikes` adds "Sun glasses" beside the sample's Sunglasses, or "Not the same". Cancel / Done as on his other pages.

**Ids.** `things-lookalikes` (the row), `lookalike-group-<n>`, `lookalike-merge-<n>-<m>`, `lookalike-notsame-<n>`.

**Tests.** `LookAlikesTests` (names that match, serial match, not-same kept, bags left out, merge fills empty details only, photos and papers joined, templates/kits/trip lines/reminders/lendings/parts/labels repointed, two lines on one trip become one and keep a tick); one screen test finds the row and merges by the ids above.

**Version.** 0.125. **Docs.** What's new 0.125; How it works: Look-alikes.


## Bag label and "In it now" (0.126, 12 Nov 2026)

**Label.** On a bag's page (Your bags, then a bag) a "Label for P-touch" row (`bag-label-open`; the page is the thing label page, `thing-label`, `thing-label-share`): the same 12 mm label as a thing's since 0.124 (`ThingLabels.swift`), a small square code and the bag's name. Share on the iPhone, Save on the Mac, to print in Brother's app. The code is the bag's own thing code (`labelCode`); `LibraryModel.open` finds the thing, and Home opens `BagDetail` when it is one of `bags()`; scanning it with the iPhone camera opens that bag's page (not the plain thing page).

**In it now.** The first thing on the bag's page, right under its name (build 151 moved it up from above "Usually in it"), is "In it now": the things packed in this bag on the trip under way, or else on the next trip, with the trip's name. When no trip has anything in the bag it shows "Usually in it", as before.

**Tests.** One data test (trip under way first, then next trip, else usual); one screen test finds the label row by its id.

**Version.** 0.126. **Docs.** What's new 0.126; How it works: Bag labels.


## Inventory tab moved to AMS Inventory (0.135, 9 Dec 2026)

Everything under "Inventory tab (0.117)" above, and its later parts (papers, reminders, insurance list, no receipt yet, lent out, look-alikes, quarterly check rows), no longer sits in Packing as a tab; it lives in the new app AMS Inventory. Since 9 Dec AMS Inventory reads and writes the very same things in Packing's iCloud, so a change in one app shows in the other.

- **Tabs.** Home, Trips, Templates, Care, To do: five (was six). The Inventory tab (`tab-inventory`, `screen-inventory`), its Mac sidebar row, Go > Inventory and Cmd-7 are gone. Cmd-1 to Cmd-6 as before (Settings stays Cmd-6 / Cmd-,).
- **Stays in Packing.** Care > Your things and each thing's page, with every detail (rooms, spots, papers, warranty, lent, gone, look-alikes data). Both apps share them. His data: nothing removed; every thing, room, paper and photo stays.
- **Reminders.** Packing's warranty and care reminders ("Remind me at 9:00", `inventory-remind`, the quarterly check reminder) are switched off; AMS Inventory's Look after tab reminds instead, so nothing reminds twice. Waiting reminders are cleared.
- **Colour.** Teal #0f8b8d (against his no-teal rule) is replaced by indigo #3C3489, AMS Inventory's own colour, where it still marks rooms: Unpack's "Give it a room" and Look-alikes.
- **Search and keys.** Quick open and the keys list no longer offer "Inventory".
- **Docs.** What's new 0.135; How it works: the Inventory and A thing's life topics removed, the part-colours line without Inventory (spec 08).
