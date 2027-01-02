import SwiftUI

// How it works, part by part (0.131 — his rule of 27 Nov 2026: "No human can read this stuff"). Each part
// is a title, ONE picture of the real screen (invented values, day and night — `tools/guide-pictures.py`)
// and a few lines of one sentence each. A line with a number belongs to the circle with the same number
// on the picture. Every detail that left the guide is in the spec (docs/spec/08-how-it-works-details.md
// holds the old guide's words in full; spec 06 §7 says how the guide is built).

/// One line of a part; with a number when it explains the circle with that number on the picture.
struct GuideLine: Hashable {
    let n: Int?
    let text: String
}

/// A line that explains circle `n` on the picture.
fileprivate func N(_ n: Int, _ text: String) -> GuideLine { GuideLine(n: n, text: text) }
/// A line of its own, with no circle.
fileprivate func L(_ text: String) -> GuideLine { GuideLine(n: nil, text: text) }

extension HowItWorksScreen {
    /// A part of How it works: its tab's mark and colour, its title, its picture (nil = lines only) and lines.
    struct Topic {
        let section: AppSection
        let title: String
        var picture: String? = nil
        let lines: [GuideLine]
    }

    static let topics: [Topic] = [
        // MARK: Home
        Topic(section: .home, title: "Home", picture: "home", lines: [
            N(1, "The nut opens Settings."),
            N(2, "Search finds any thing or trip, and says where a thing is packed."),
            N(3, "Next trip counts down the days and says what to pack next; tap it to open the trip."),
            N(4, "Grab and Go: your grab lists for a quick outing, four in a row."),
            N(5, "EDC: your pouches; the book, printer and lens beside it are the paper notebook\u{2019}s."),
            N(6, "Library: your trips, things and templates; the dot at its right is the sync."),
            L("\u{FF0B} New trip starts a trip; while you are away it is outlined instead of filled."),
        ]),
        Topic(section: .home, title: "Grab and Go", picture: "grablist", lines: [
            N(1, "A heading\u{2019}s ring fills as its things are in your hand, and the heading folds once all are."),
            N(2, "\u{2298} at a heading leaves everything under it behind this time; \u{21BB} takes it all back."),
            N(3, "Tap a thing once it is in your hand."),
            N(4, "The count at the top stays while you scroll."),
            N(5, "Ready to go too early says Not yet, with what is missing."),
            L("Ticks clear themselves 6 hours after your last tap."),
            L("All in hand: the list\u{2019}s icon flies down and lands under the help line."),
        ]),
        Topic(section: .home, title: "Your grab lists", picture: "grablists", lines: [
            N(1, "Drag a list by its grip \u{2261} to change its place on Home."),
            N(2, "Show on Home off: the list waits here, with everything on it."),
            N(3, "Make a new list at the bottom; it goes onto Home if there is room."),
            L("Open a list and press Edit for its things, headings, icon and name."),
            L("Up to eight lists are on Home; the six that come with the app can leave Home but never be deleted."),
        ]),
        Topic(section: .home, title: "The paper notebook", picture: "notebook", lines: [
            N(1, "Print: eight small pages on one sheet of paper, to fold into a notebook."),
            N(2, "Scan pages: take a photo of what you wrote; each page goes where you circled an icon."),
            N(3, "All templates: choose what stands on a page."),
            N(4, "Or tap one of the 8 parts and choose for that one."),
            N(5, "Bigger writing: larger words and wider rows."),
            L("\u{201C}As last time\u{201D} brings back the notebook you printed last."),
            L("Some pages fill themselves: dates and birthdays, your training, your golf course, a packing list."),
        ]),
        Topic(section: .home, title: "Notebook templates", picture: "templatechooser", lines: [
            N(1, "Choose the part first; a line says what is on it now."),
            N(2, "Several: tap more than one, and they go on the free parts."),
            N(3, "Make your own: sections you put together, a ready one with your words, or a photo of a form."),
            N(4, "Arrange: drag the groups, and show hidden templates again."),
            N(5, "Search by name or by another word: \u{201C}cooking\u{201D} finds Recipe."),
            N(6, "The star makes a template a favourite; favourites stand first."),
            L("Hold a template (right-click on the Mac) to see it large, change it or hide it."),
        ]),
        Topic(section: .home, title: "A new trip", picture: "newtrip", lines: [
            N(1, "Give the trip a name."),
            N(2, "Full trip brings your Always packed templates; Quick packs only the templates you tick."),
            N(3, "Tap the first day, then the last; no day tapped means no dates."),
            N(4, "Pick the templates this trip needs (many are found by name); each workout gets its own Indoor, Outdoor or Race."),
            N(5, "Travelling by: Plane adds the airport checks and Flights and stay, RV your RV template."),
            N(6, "Create trip makes it; a red line right above it says what is still missing."),
            L("More choices holds Season, Food and Laundry."),
        ]),
        Topic(section: .home, title: "On your trip", picture: "ontrip", lines: [
            N(1, "While a trip is under way, Home shows it first, in green: the day, and when you go home."),
            N(2, "To do today: what is due, with how many."),
            N(3, "Where is my\u{2026}? says where a thing is packed \u{2014} ask Siri the same on the iPhone or the Mac."),
            N(4, "Pack to go home says when it opens, then how much is left."),
            L("Back home, a violet Welcome home leads to the review."),
        ]),
        // MARK: Trips
        Topic(section: .events, title: "A trip\u{2019}s page", picture: "trip", lines: [
            N(1, "The pen opens Trip settings: name, dates, templates, Travelling by, laundry."),
            N(2, "The line under the name: packed, left, about how long, and the first day."),
            N(3, "The cup: Take a break, and the iPhone reminds you when to go on."),
            N(4, "The loop\u{2019}s five steps: tap one to go there, hold them for the whole loop."),
            N(5, "Before you start: what to buy, prepare and charge before the first thing goes in."),
            N(6, "Weather: type the place for the forecast and the rain or cold gear not packed yet."),
            N(7, "Bags: how full each bag is."),
        ]),
        Topic(section: .events, title: "Packing the list", picture: "triplines", lines: [
            N(1, "Tap a line to tick it; tap again to take it back."),
            N(2, "The round tick at a heading\u{2019}s end ticks the whole group; Undo shows for 6 seconds."),
            N(3, "\u{2298} means not this time: the line stays but leaves the count; \u{21BB} brings it back."),
            N(4, "Everything or Still to pack; Fold all folds every heading."),
            N(5, "Group by: When, Into, From where, Category, Section, Template or Whose it is."),
            N(6, "\u{FF0B} Add puts a thing on this trip only, or one bought on site."),
            L("Hold a line (right-click on the Mac) to read its note or open the thing."),
        ]),
        Topic(section: .events, title: "Before you go", picture: "beforeyougo", lines: [
            L("This card comes to the top of a trip when something needs you, with one number for all that is left."),
            L("Red stops you: a battery in a checked bag, something not allowed in the cabin, a passport running out."),
            L("Orange: a liquid in a cabin bag, or something still to do."),
            L("To do: reminders whose step has come; tap one to tick it."),
            L("To charge, from the day before: everything with a battery; tap one once it is charged."),
            L("All set, in green, folds it to one line."),
        ]),
        Topic(section: .events, title: "Bags and weights", picture: "bags", lines: [
            N(1, "Each bag\u{2019}s bar: blue is fine, orange is close, red is over its max weight."),
            N(2, "Tap a bag to type what the luggage scale says and add up to three photos of it packed."),
            N(3, "\u{FF0B} Add a bag puts another of your bags on the trip."),
            N(4, "Lost bag? opens the page a baggage desk needs."),
            L("A bag that goes in the cabin is checked for liquids on a plane trip."),
        ]),
        Topic(section: .events, title: "Packing Stations", picture: "stations", lines: [
            L("While you pack, a row under the loop walks you through six stations; each turns green when done."),
            N(1, "Bags: lay every bag out and tick it."),
            N(2, "Pack: the list itself; a thing set aside counts as done."),
            N(3, "Weigh: hang each bag on the scale and type its weight."),
            N(4, "Tags: a name tag, and the AirTag, for every bag."),
            N(5, "Photos: one photo of all the bags, and one of each."),
            N(6, "Ready: what is left, then Ready to go."),
        ]),
        Topic(section: .events, title: "Pack by voice (iPhone, a test)", lines: [
            L("The microphone in a trip\u{2019}s bottom bar walks you through what is left, place by place."),
            L("Say Packed, Skip, Later, Where or Stop, or tap the same words on its panel."),
            L("It listens on the iPhone itself, without the internet."),
            L("A place\u{2019}s code you scan can start it at that place."),
            L("It is a test: it stays only if it understands you 9 times in 10."),
        ]),
        Topic(section: .events, title: "On site", picture: "onsite", lines: [
            L("On site opens once the trip has begun."),
            N(1, "Bought on site: what you bought while away; it comes home with you."),
            N(2, "Left on site: what was used up or stays behind."),
            N(3, "Maintenance notes: a note on a thing, such as zip broken; Care has it afterwards."),
            N(4, "Pack to go home: what goes home, bag by bag, with its own ticks."),
        ]),
        Topic(section: .events, title: "Unpack", picture: "unpack", lines: [
            N(1, "The top says how many things are still in the bag."),
            N(2, "Things are grouped by the room they live in; All back ticks a whole room."),
            N(3, "Tick a thing once it is back in its room."),
            N(4, "A thing bought on site gets Give it a room."),
            L("After the trip, Home says how many are still in the bag, for up to 30 days."),
        ]),
        Topic(section: .events, title: "If a bag goes missing", picture: "lostbag", lines: [
            L("Every bag on a trip has a Lost bag page with what a baggage desk asks for."),
            N(1, "Not filled in, in orange: tap it to fill it in."),
            N(2, "Type the bag-tag number from the stub the check-in desk gave you."),
            N(3, "Share as PDF, or Copy as text for the airline\u{2019}s form."),
            L("Open it with Lost bag? under a bag, or from the Stations\u{2019} Photos and Ready."),
            L("Your own details are kept once, in Settings \u{25B8} For the lost-luggage desk."),
        ]),
        Topic(section: .events, title: "After a trip", picture: "review", lines: [
            N(1, "Review: tap what you did not use."),
            N(2, "Type what you missed and pick the template it goes onto."),
            N(3, "Save keeps it; nothing is removed."),
            L("On the iPhone, From Apple Health marks the workout things you used."),
            L("On the Mac, Send to Obsidian writes the trip as one page in your vault."),
            L("Refine, on Templates, learns from two reviews or more."),
        ]),
        Topic(section: .events, title: "Trips", picture: "trips", lines: [
            N(1, "Now, Coming up and Done; each trip says Planned, Packing or Ready."),
            N(2, "The pin: a map of everywhere you have been."),
            N(3, "Your year: when you travel, month by month."),
            L("A reviewed trip folds away under Reviewed."),
        ]),
        // MARK: Templates
        Topic(section: .templates, title: "Your templates", picture: "templates", lines: [
            N(1, "Templates live in your activity areas."),
            N(2, "Each row: the icon, the name, how many things, and when you last used it."),
            N(3, "\u{FF0B} New template asks which area it goes in."),
            N(4, "Refine: what a template carried for nothing on two trips or more; Keep or Drop."),
            N(5, "Activity areas: make, rename, order and remove your areas."),
        ]),
        Topic(section: .templates, title: "A template", picture: "template", lines: [
            N(1, "Tap the square to pick its icon and its colour."),
            N(2, "Reminders: what to do for this activity, at a step of the timeline."),
            N(3, "Find a thing on this template."),
            N(4, "Each thing has its own bag, When and section on this template."),
            N(5, "Choose from your things adds several at once."),
            L("Cancel puts everything back; Save keeps it."),
        ]),
        // MARK: Care
        Topic(section: .care, title: "Care", picture: "care", lines: [
            N(1, "Your things: everything you own."),
            N(2, "Bags: your bags, with max weight, litres and pockets."),
            N(3, "All your things \u{00B7} table: a spreadsheet to sort, filter and change many at once."),
            N(4, "Overdue and Due soon: care that falls due; Done today moves it on."),
            N(5, "List or Calendar."),
            L("Under the services: your things in numbers."),
        ]),
        Topic(section: .care, title: "Your things", picture: "things", lines: [
            N(1, "Search finds a name, a note, a brand, a serial number, a shop or a spot."),
            N(2, "All, Travel, At home or Gone."),
            N(3, "Each row: its photo, its name, its templates and where it is kept."),
            N(4, "\u{FF0B} New thing adds one; the button beside it starts a room walk."),
            L("The line under the title adds it up: how many, what they cost, what they are worth today."),
        ]),
        Topic(section: .care, title: "A thing\u{2019}s page", picture: "thing", lines: [
            N(1, "Before a trip: Battery, Also pack, Remember, On a plane, Valid until."),
            N(2, "Photos: one or two of it."),
            N(3, "Stays at home keeps it off trips, templates and \u{FF0B} Add."),
            N(4, "Details: brand, model, serial, when and where bought, price, warranty."),
            N(5, "Papers: receipts, manuals and warranty cards, kept on the device."),
            L("Further down: kind, owner, templates, room and spot, bag, weight and care."),
            L("A change reaches every template; past trips stay as they were packed."),
            L("A list with more than ten choices has a search on top."),
        ]),
        Topic(section: .care, title: "A bag\u{2019}s page", picture: "bag", lines: [
            N(1, "Pockets: name them once; a thing can then have its usual pocket."),
            N(2, "Its details: where it is kept, brand, colour, notes, and what a lost-luggage desk asks."),
            N(3, "Usually in it: what goes in it; on a trip under way it says In it now."),
            N(4, "Label for P-touch: a code that opens this bag\u{2019}s page."),
            L("Cancel throws away what you changed; Done keeps it."),
        ]),
        Topic(section: .care, title: "All your things \u{00B7} table", picture: "table", lines: [
            N(1, "Columns: choose them and put them in your order."),
            N(2, "Filter: tick the answers you want in any column."),
            N(3, "Sort: up to three levels."),
            N(4, "Tick several rows and Change all; Undo puts it back."),
            L("Drag the edge of a heading to make its column wider."),
        ]),
        // MARK: To do
        Topic(section: .actions, title: "To do", picture: "todo", lines: [
            N(1, "To do or To buy."),
            N(2, "Priority to-dos stand at the top."),
            N(3, "Type a new one and Add; a ! makes it priority."),
            L("A ticked line goes to Done at the foot; Undo brings it back."),
            L("The red badge on the tab counts what is still open."),
            L("To buy suggests worn-out things; Send to Reminders takes the list to the shop."),
        ]),
        // MARK: Settings
        Topic(section: .settings, title: "Settings", picture: "settings", lines: [
            N(1, "For the lost-luggage desk, and Your choices."),
            N(2, "Remind me to pack: at 9:00 on the day each packing step is due."),
            N(3, "iCloud sync: whether both devices are up to date."),
            N(4, "What\u{2019}s new, How it works, Your first real trip, Open a shared link."),
            N(5, "Save a backup, or restore one; a copy of what was here is kept first."),
            L("Worth a look appears only when something in the library seems wrong."),
        ]),
        Topic(section: .settings, title: "Your choices", picture: "choices", lines: [
            L("Your own lists: storage places, kinds of thing, owners, packers, conditions and When."),
            N(1, "Each part starts folded and says how many it holds; tap it to open."),
            N(2, "The pen renames an entry, and everything that used the old name follows."),
            N(3, "Drag an entry by its grip \u{2261} to its place."),
            L("Something still in use stays, and says why."),
            L("A place\u{2019}s square makes its label for P-touch; the iPhone camera then opens what is kept there."),
        ]),
        Topic(section: .settings, title: "iCloud sync", picture: "sync", lines: [
            N(1, "Green: in sync; orange: on its way; red: stuck; grey: this device cannot tell."),
            N(2, "Sync now checks in at once."),
            N(3, "Copy details for Claude gives the whole story."),
            L("Both devices check in every quarter of an hour while they are open."),
            L("A connection that hangs is restarted by itself after five minutes."),
        ]),
        // MARK: Everywhere
        Topic(section: .home, title: "Shortcuts and the Action button", lines: [
            L("Shortcuts and the Action button offer: Choose a grab list, Open a grab list, Open my next trip, Where is my thing?"),
            L("Action button: iPhone Settings \u{25B8} Action Button \u{25B8} Shortcut \u{25B8} Packing \u{25B8} Choose a grab list."),
            L("Packing not in the list there? Open Packing once, then look again."),
            L("Or ask Siri: \u{201C}Open Swim in Packing\u{201D}."),
            L("Hold the Packing icon for New Thing and the three grab lists you opened last."),
        ]),
        Topic(section: .settings, title: "iPhone and Mac", lines: [
            L("Both hold the same library through iCloud; a change reaches the other within a minute or so."),
            L("Every page where you change something has Cancel at the left and Save or Done at the right."),
            L("A swipe down closes a page you did not change; with changes it asks first."),
            L("Undo: \u{2318}Z on the Mac, a shake on the iPhone \u{2014} up to 50 steps."),
            L("If the other device changed the same thing meanwhile, Save asks: Keep both or Keep mine."),
            L("On the Mac Escape is Cancel and \u{2318}S is Save; every key is under Keyboard shortcuts, the last part."),
        ]),
        Topic(section: .home, title: "Signs in this app", lines: [
            L("Every mark and colour that means something; a mark means the same everywhere."),
            L("Round tick on a line: packed; tap again to untick."),
            L("Round tick at a group heading\u{2019}s end: ticks the whole group; its count turns green once all are packed."),
            L("Small ring at a grab list\u{2019}s heading: fills as things are in hand, a green tick when all are."),
            L("\u{2298}: not this time \u{2014} it stays on the list but leaves the count; \u{21BB} takes it back."),
            L("\u{2298} at a grab list\u{2019}s heading: everything under it stays behind; \u{21BB} takes it all along again."),
            L("Grey, struck-through heading with \u{201C}not this time\u{201D}: everything under it is left behind."),
            L("\u{FF0B} Add: something new on the list or page you are on."),
            L("Dot at the Library heading: the sync \u{2014} green, orange, red or grey."),
            L("Orange \u{201C}Sample\u{201D} tag: one of the sample things, never one of yours."),
            L("Red line above a button: what is still missing."),
            L("Pen in a circle: edit what is beside it. Printer: print the notebook. Frame with a line: scan its pages."),
            L("Beside EDC on Home: book = notebook templates, printer = print or scan the notebook, lens = search the templates."),
            L("On a pouch on Home: 5/6 = packed, of how many. Charge 2 = two batteries left. Green tick and Go = All Systems Go; \u{201C}1 out\u{201D} = one thing left behind, broken or lent out. All out = everything is. Empty = nothing in it yet."),
            L("The word Example on a thing in an EDC pouch: invented, not yours yet."),
            L("Blue bag, violet battery and orange wrench on an EDC pouch: packed, charge, care. A green tick beside the figure: that one is right."),
            L("\u{2298} in an EDC pouch: left behind, this time only; \u{21BB} takes it back. Ticks, charges and \u{2298} clear themselves 6 hours after your last tap."),
            L("Green \u{201C}All charged\u{201D} at EDC on Home: no battery left to charge. Violet \u{201C}Charge tonight\u{201D}: how many there are."),
            L("The word Resting under a battery: not charged for three months. Plug with a cable: which cable it needs."),
            L("Red \u{201C}Not back\u{201D} on an EDC pouch: missing since you came home; tick it back, or pack it again."),
            L("Small pouch icons behind a name, on the page of two pouches: the pouches it belongs to."),
            L("Plum cut stone on a thing\u{2019}s page: a new task for PARAGON."),
            L("Green panel \u{201C}All Systems Go\u{201D}: everything in the pouch is packed and charged, and no care is due."),
            L("Four icons on a notebook page \u{2014} tray, plant, diamond, envelope: Hand Over, Seedboard, PARAGON, Mail; circle one to send the page there."),
            L("Star on a notebook template: full and gold = a favourite. Green number on one: its place when you choose several."),
            L("Three books on a board, brown: the notebook shelf; also what your own icons do."),
            L("A sheet with a folded corner, violet: how to fold the notebook."),
            L("In the folding pictures: dashed line = a fold, thick line = the cut, violet = what your hands do."),
            L("Green tick with \u{201C}Kept\u{201D}: the page is on the shelf. Green tick with \u{201C}Sent\u{201D}: handed to the other app; PARAGON and Seedboard show it when you next open them."),
            L("Numbered dot on a pouch\u{2019}s photo: the thing with that number; tap it to see the thing. It has the pouch\u{2019}s colour."),
            L("Orange words \u{201C}Best before 12 Jan\u{201D}: the date is within a month. \u{201C}Past its best before date\u{201D}: care is due."),
            L("\u{201C}Broken: the zip\u{201D}: out of the check until it is fixed. Its circle is grey and there is no Charge and no ⊘."),
            L("\u{201C}On To buy\u{201D}: a line for it is open on To buy."),
            L("Small grey heading in a pouch: yours. Its ring fills as the things under it are right. Green with a tick: all right, and folded. A broken thing keeps it open."),
            L("Orange care sign with a number on the EDC frame: how many things have care due. Green: nothing is due."),
            L("A pouch\u{2019}s icon under a line on a trip: this line is a pouch. The words beside it say how it stands; a tap opens it."),
            L("A green tick beside those words: the pouch is ready (All Systems Go). It is not the trip\u{2019}s own tick."),
            L("Red \u{201C}Emergency\u{201D} in the EDC frame: opens the emergency page."),
            L("On the emergency page, gold is allergies and medicines, brown is the first aid kit."),
            L("Numbered circle on a picture in this guide: the line with the same number explains it."),
            L("Part colours: Home blue, Trips green, Templates violet, Care orange, To do red, Settings grey. (Inventory has its own app, AMS Inventory, in indigo.)"),
            L("The main button is always full colour; a button that is only a symbol has a word beside it, except \u{FF0B}, the pen and the gear."),
        ]),
    ]
}
