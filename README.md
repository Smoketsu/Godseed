# Godseed

Half colony sim, half creature-raising sim. Eight refugees settle beside an egg, and you keep them alive through one year. Then it hatches, and you raise what comes out. It is on the way to its first release; the newest changes are in the [change log](CHANGELOG.md).

## Play it

**In a browser:** https://smoketsu.github.io/Godseed/ on a computer with a mouse and keyboard. Every change to `main` that passes the tests is published there by `.github/workflows/web.yml`. Saves stay in that browser, and F2 also downloads the report as a zip.

**On Windows:** unzip [Godseed-Windows.zip](https://smoketsu.github.io/Godseed/Godseed-Windows.zip) and start `Godseed.exe`. It isn't signed, so Windows may warn that it doesn't know the program; **More info**, then **Run anyway** starts it. To move a game between the browser and Windows, open **Load**: each saved game can be taken out as a file, and a file can be added.

**In Godot:**

1. Install [Godot 4.8](https://godotengine.org/download) (the standard version, not .NET).
2. In Godot's project list choose **Import**, pick `project.godot` in this folder, then press **F5**.

You start paused with 100 wood and about a day of food. A good first morning: a campfire within four tiles of the egg, some trees marked to chop, a storage zone, berry bushes marked to pick and a field on brown soil. Then a closed room with a door before winter. The first storm can kill people who have no walls.

| Control | What it does |
|---|---|
| Space, 1, 2, 3 | Pause; normal, 3× and 6× speed |
| WASD or arrows, middle drag, wheel | Move and zoom |
| Tab | Next layer: below, ground, above |
| Left click | Select a person, the egg or a tile |
| Click a colonist, bottom right | Open the pop-out about them and find them on the map; click again to close it. The coloured line is how they are: green well, yellow in trouble, red in danger |
| More, top right | Show every store, not only food, wood and stone |
| Pin, in their pop-out | Keep up to three people first in the row, with their news on screen until you close it |
| Right click with someone selected | Order them to do whatever suits that tile, now |
| B, Z, M | Build, zones, marks. Drag for walls, floors, zones and marks |
| X, C | Take down buildings; clear plans, zones and marks |
| E, Q, F, R | The hand, once the egg has hatched: stroke, slap, feed, hold still |
| G, T | Point somewhere for the hatchling to go, or throw it a stick, then click. With it selected, right click points too |
| P, H | Work priorities; the Chronicle |
| N | All sound off and on |
| **F1** | **Tuning panel**: change the rules while you play |
| **F2** | **Report**: save this moment with a note |
| Esc | Put the tool away; menu with save, load and replays |

The game autosaves every morning and when you quit. Every key above except Esc, F1 and F2 can be changed.

## The first year

A new game shows one goal at a time on the left, points at the button or the place it means with a gold frame or ring, and moves on when it is done. Every warning says what to do; click a goal or a warning to go there. Pages of the Village window appear as they start to matter. **Guide for new players** in the Settings turns all of this off. The goals are in `data/guide.json` and what counts as done is in `ui/guide.gd`.

## Settings

The title screen and the menu (Esc) open the Settings: sound levels, window size, text size, colours for those who can't tell red from green, less flickering and trembling, keys, and what the game does by itself when something serious happens. **What the game may contain** lists everything that can be turned off: each dark act, the flesh vats, lasting injuries, revolts and blood. Those choices hold for every new game; in a game that is already running, the tuning panel (F1) changes them. `ui/settings.gd` keeps them in `user://settings.cfg`.

A new game can be gentle, as designed or harsh. That changes raids, illness and hard years and nothing else; the numbers are in `data/difficulties.json`.

## Reports

A report is a folder holding `report.txt` (your note, everyone's state, tuning changes, commands and events), `screen.png` and `replay.godseed`. The replay starts at that morning's checkpoint and repeats every command, so it ends in exactly the same state; the game says so if it doesn't. Replay one from the Esc menu. "Open reports folder" in the F2 window shows where they are. To send one, zip its folder.

## Lands

A new game is set in a forest, a marsh, dry hills, cold heights or a dead city. Choose one on the page for a new game, or leave it to the seed. Each land makes its map in its own way and has something plentiful and something hard. They are in `data/biomes.json`, where a new land needs no code; `sim/map_maker.gd` makes the maps, and its top explains every value.

## People

Every new game makes eight people from its seed, using the names, pasts and looks in `data/people.json` and the traits in `data/traits.json`. `sim/founding.gd` makes them and `sim/traits.gd` holds what each trait does. A new past, name or line needs no code. What people do to each other changes their opinions; `sim/ties.gd` holds those rules and `data/ties.json` the reasons and words. A new trait needs its words in the data file and its rule in `sim/traits.gd`.

## The hatchling

The egg breaks at the first dawn after a winter it was kept warm through, or at the first later dawn when it is warm. **Menu, New game, already hatched** skips the wait. Older saves in their second year or later hatch at the next dawn if the egg is warm or learned winter.

- **It decides for itself.** Each action scores need + 0.8 × habit + temperament + a little chance, and the best score wins. Its thought bubble shows the main reason.
- **It learns from your hand.** A stroke or slap teaches it about one thing: what it did in the last few seconds, else what it is about to do, else its last deed of the day. Its panel says which. A late lesson counts for less, and each lesson makes a habit harder to move.
- **It copies people**, its caretaker most of all, and slowly takes after them. People's thanks and complaints teach it a little too.
- **Trust** makes it obey sooner and own up when it has done wrong. Touch it once a day: the first stroke, meal or thrown stick adds 5 points out of 100. More strokes (+1 each), a stick it brings back (+1.5) and a meal from you when it is hungry (+2) add up to 8 in a day. Slaps, orders it hates and two days or more without you lower it. Its panel lists what changed its trust today and yesterday. It can't starve because of what it has learned, and it can't die in this version.

`data/god.json` lists its actions with their words. `sim/god_mind.gd` chooses and learns, `sim/god_doer.gd` carries it out and `sim/god.gd` is what it remembers. A report counts how many of your commands went to the hatchling and how many to the colony.

## Small prayers

When someone has gone without something for two days and only you can arrange it, they walk up to the hatchling and ask: a bed, walls, a stove, a table, food, wood for winter, a visit, or better manners. One prayer is open at a time, each person asks at most once a season and never for the same thing twice. It is said aloud, kept in the Chronicle and written in their pop-out. Granting it cheers them for a year. Ignoring it costs nothing. The rules are in `sim/prayers.gd` and the words in `data/prayers.json`.

## Rooms

A closed room takes its type from the furniture in it: a bed makes a bedroom (three or more, a barracks), a table a dining room, a stove a kitchen, a workbench a workshop, a desk a study, and shelves a storeroom. Fires, stoves and shelves can stand in any room; furniture for two types makes a mixed room, which works as before rooms had types. Point at a room to see what it is, or open the Rooms page of the Village window (V). The types are in `data/more/rooms.json`, where new furniture or a new type needs no code, and the rules in `sim/systems/rooms.gd`.

## Workplaces

Study kilns, charcoal, smithing and remedies (Village window, Study) to build a kiln, a forge and a herb bench. The Crafting page says how many of each thing to keep. People with the Craft job make them, and fetch the clay and herbs they need. Herbs can also be grown: Zones (Z), **Herb field**. Medicine, jars and tools are used without being told. Rules: `sim/systems/workplaces.gd` and `craft.gd`.

## Quality and heirlooms

Everything people make is rough, plain, good, fine or a masterwork. Skill counts most, then the right room, light and mood. A few things get a name and a story, are passed on when their owner dies, and can be stolen and brought home. The Gear tab shows both. Rules: `sim/systems/quality.gd` and `heirlooms.gd`.

## Learning

Study teaching, and the Work tab offers masters to learn from. A school bench gives children a lesson each day. Rules: `sim/systems/teaching.gd`.

## A large village

The Work page (P) has **Crews**: say how many people do each job, and the village chooses who. With more than 25 people the game follows about 25 closely, and their Work tab says why. Rules: `sim/systems/crews.gd` and `cast.gd`.

## People under strain

- **Lasting injuries.** A bad wound can cost a finger, hand, eye or foot. A workbench makes a hook or a wooden foot. Turn them off with `lasting_injuries` in the tuning panel (F1). Rules: `sim/systems/losses.gd`.
- **Illness.** The flu, wound fever, lung rot and husk sickness each start and end their own way. Rules: `sim/systems/body.gd`.
- **Breakdowns.** A warning tells you a day before someone breaks down, and why. A friend, Calm or a better day can stop it. Rules: `sim/systems/strain.gd`.
- **Fights.** Cover, a watchtower, daylight and a trusted friend all help. Rules: `sim/systems/nerve.gd`.
- **Feuds.** Families join them and children inherit them. The Ties tab says why. Rules: `sim/systems/feuds.gd`.
- **Traits from life.** Rules: `sim/systems/trials.gd`.
- **Prisoners.** Orders (O), **Prison**, then click a closed room with a bed. Raiders who go down are locked in there. Click one to choose what becomes of them. Rules: `sim/systems/prisoners.gd`.

## The world map

The Decisions page of the Village window holds what the player has to answer: a feud, a tired leader, a runaway, and from the sixth year somebody or something from earlier years. `data/more/matters.json` holds them, with who each needs, what its answers cost and what they do; the rules and every effect are at the top of `sim/systems/matters.gd`.. Plain events and the hard year of each land are in `data/more/happenings.json`.

The World map page of the Village window (V) shows the country around the village: four settlements, five places to send a party, and the lands between them. Each game makes its own from its seed. Click a place to see what is there and how long the way is, and to trade, send food or send a party. People and raiders on the road are drawn on it. Traders, newcomers and people coming home sometimes tell of a new place. It is a rumour until a party has been there, and is gone once it has been searched one to three times. The parts new places are made from are in `data/more/country.json` too. How slow each land is, how it is drawn and which lands a place prefers are in `data/more/country.json`; the lands themselves are in `data/biomes.json`. The rules are in `sim/systems/country.gd`.

## Comfort

Each room has a comfort from 0 to 100, from its type, floor, space, warmth, cleanliness and anything cosy, such as a rug or an armchair. People get used to how they live, and expect more as the colony's stores, gear and buildings grow in worth. Falling short lowers their mood a little at first and more with time. Their Thoughts tab says what would help, and so does the Rooms page. The rules are in `sim/systems/comfort.gd`, and the steps and numbers in `data/more/comfort.json`.

## Worship

Build a **shrine** (10 wood, 8 stone). Everyone with the Worship job kneels there once a day and makes **faith**, more the more devoted they are. Devotion follows what they think of the god and how life here treats them. A well-fed god leaves **ichor** there. The Village window (V) has a Shrine page with the numbers. The rules are in `sim/systems/worship.gd`.

## Belief

People make up their own minds about what the god is, from what it does near them and from each other. When four in ten agree, the shrine's idol is carved to match at the turn of the season, and if they still agree after a year, the god starts to look the part. The game drops hints and never explains, so expect "something unknown" in the god's pop-out. The rules are in `sim/systems/belief.gd`, and what each event says about the god is in `data/more/belief.json`.

## Miracles and the Mark

Faith and ichor pay for eight miracles. Those for one person (Mend, Cleanse, Calm, Dream) are buttons on that person's card. Those for a place (Rain, Quicken, Fire, Shield) are in the Orders menu (O). They work within 40 tiles of the god or a shrine, from the egg on.

A miracle on a person leaves **Mark**, which never falls. At 25, 50 and 75 they reach a new level: they get tougher, stop making faith, and lose one trait, relationship or memory for good. The button's hint lists everything they could lose, but not which it will be. People can refuse. The rules are in `sim/systems/miracles.gd` and the numbers in `data/more/miracles.json`.

## Good, evil and dark acts

The Rule page of the Village window shows how good or evil you have been, and why. Tick its box to see the six dark acts. Three need a victim and are buttons under Work on people's cards; the others are on the page.

Colonists carry them out and may refuse. **Dread** keeps those who saw it quiet for a while, but it wears off each season, and when it is gone everything it held back is said at once. Nobody under 16 can be chosen or made to take part. Each act can be turned off in the tuning panel under "Dark acts". The rules are in `sim/systems/deeds.gd`.

**The flesh vats.** Once a child born in the village has grown up, an expedition to the husks or the old battlefield, or a cleared ruin, may turn up a husk with a warm room in it. The Rule page then shows what you can do:

- *Seal it*, or ignore it. Sealing it pleases the Sealed and the Last Oath and lifts everyone. Ignoring it costs nothing.
- *Use it.* Study it, build a vat, and feed the vat ichor and a grave. It grows a vatborn, an adult without a mind, who can take the victim's place in a dark act and costs you less. People dislike the vats more with each thing they learn.
- After the third vatborn, one says a name from the graveyard, and any of them may wake. You have four days to take in whoever wakes, as a villager with a heavy Mark, or to silence them. Otherwise they walk off. You can shut the vats at any time.

Nobody who died under 16 is ever used, and every vatborn is grown as an adult. "allow vats" in the tuning panel takes them out of the game. The rules are in `sim/systems/vats.gd`.

## Trade

The Trade page of the Village window lists four settlements, one for each faction. Pick what to buy and what to pay with, or press "Fill in the payment". A trader visits most seasons; otherwise send one to three people with a **caravan** and wait a few days. Each settlement pays full price for what it wants and more for what it is short of this season, so look before you sell. The Vault sells **old-world tools**, which speed up everyone's work, and Cattlegate and Lampfall sell **honey**, which never spoils. **Carvings** are made at a workbench only to be sold. The rules are in `sim/systems/trade.gd` and the settlements in `data/more/trade.json`.

## Missions and the mystery

The Missions page of the Village window lists what is open, at most three at once. Someone may pray for the life of a person they love, a faction may want something, the god may want to see something, or there may be a trail to follow. Each has a last day, and ignoring it has a cost.

The mystery is found in five steps. The first three show themselves as the egg, the idol and the god change. For the last two you send someone away for a few days. After the fifth, the Idol page explains what belief does. The rules are in `sim/systems/missions.gd` and the words in `data/more/missions.json`.

## Growing up

The god gets three years older every year. Its body only grows when enough people live here: horse-sized at 6 with 12 people, and house-sized at 10 with 24. A bigger god eats for up to 15 people and makes more ichor. From age 6 it sometimes heals someone by itself.

The Growth page of the Village window shows what is needed for **Hearth to become Village**: 20 people, a shrine and a god aged 6. You choose when. After it, people put the work they love first and take direct orders only in an emergency. The rules are in `sim/systems/growing.gd`. To see it sooner, raise `god_age_rate` in the tuning panel.

### A god too big for the village

A big god needs room, and is worth it. Each of these has its own file in `sim/systems/`.

- **Room** (`giant.gd`): it walks only where the way is wide enough.
- **Den, feeding ground and play space** (`den.gd`): three zones under Zones. Its panel says whether each is big enough.
- **Strength** (`strength.gd`): it carries trees and ploughs by itself. Point it (G) at a gap in a wall and it lies there and keeps enemies out.
- **Temper** (`temper.gd`): unmet needs make it angry. When it growls, hold it (R) and stroke it (E). Each time you do, it learns self-control.
- **Care crews** (`groom.gd`): grooming takes two people at once, and three with a ladder at house size.
- **Shelter** (`shelter.gd`): people caught in a storm keep warm against its side.
- **Vows** (`vows.gd`): lessons it has learned deeply become promises, up to three, on the Learned page.

## The forms of the god

**Menu** lets you choose the egg beside the land, or leave it to the seed. A game keeps its form when the god dies and hatches again, and older saves have a canine. All forms grow through the same three sizes, show the same moods by their pose, and change their looks with what people believe.

- **Canine**: loyal, and learns fastest from your hand. Once it is big it needs wide roads and can't go below ground. It misbehaves when it is lonely.
- **Slime**: pours through doors, lanes and stairs at any size, and below ground. It puts out forest fires, fills a broken wall when enemies come, draws illness out of people into itself, and keeps food near it fresh for longer. Whatever it lies on may dissolve, so mark it a den with nothing in it. It takes on the colour and nature of what it eats. It copies people more than it minds your hand, and until it trusts you (60) its panel doesn't say what it feels, so go by its shape.
- **Serpent**: patient, slow to grow lonely or angry, and never too old to learn. It eats about every three days, and then until it is full, so one meal can empty the store. It fits lanes, doors and tunnels at any size. Its body lies behind it, and people climb over a big one slowly, so give it a den, where it coils up. It coils round the shrine on some evenings and whenever enemies come, and no enemy gets through its coils. Point at a building (G) to have it guard that instead.

`data/more/forms.json` says what differs, one entry for each form, and `sim/systems/forms.gd` explains each part of an entry. What only one form does is in `sim/systems/slime.gd` and `sim/systems/serpent.gd`.

**To add a form:** add its entry to `data/more/forms.json`, draw it in `tools/make_art.py` (`FORMS`), and give any action only it has a `_try_` function in `sim/god_mind.gd`. The tests in `tests/systems/forms.gd` say what is missing.

## How the code is laid out

| Folder | Holds |
|---|---|
| `sim/` | The rules. Knows nothing about graphics and can run without a window |
| `view/` | Drawing, camera and mouse, and `main.gd`, which turns real time into ticks |
| `ui/` | Menus and windows |
| `data/` | Content: items, buildings, jobs, people, events, lessons and tuning values |
| `tests/` | Automatic tests, a scripted player and a speed test |
| `tools/make_art.py` | Draws all the pixel art from one palette ([reference sheet](docs/art_reference.png)) |
| `fonts/` | Two symbols the engine's font lacks |
| `docs/VARIABLES.md` | Every variable: meaning, unit, range and what changes it |

Everything the player does goes through `Sim.command()`. That is what makes saves, reports and replays exact.

## Adding a system

Each larger system is three files of its own: `sim/systems/NAME.gd` for its rules, `data/more/NAME.json` for its content and `ui/pages/NAME.gd` for its page in the Village window (V), with its group (`AREA`) and its few words in the list of pages (`status()`), plus `tests/systems/NAME.gd`. The top of `sim/systems.gd` lists the functions a system may have and the calls it can use. `sim/systems/body.gd` (wounds and flu) and `sim/systems/woods.gd` (trees seeding) are working examples.

## Tests

Open the project in Godot once first, so it can import the art. Then, from this folder:

```
godot --headless --script tests/run_tests.gd            # every rule, about a minute
godot --headless --script tests/run_tests.gd -- egg     # only tests with "egg" in the name
godot --headless --script tests/bench.gd -- 50          # speed with 50 people
python3 tests/web_speed.py build/web tests/saves/milestone_6.godseed out   # speed in Chrome, with 80 people and a house-sized god
godot --headless --script tests/write_docs.gd           # rewrite docs/VARIABLES.md
```

One test fails if any variable has no explanation.

## Where the design document left room

- **Health** is one number, `condition`, lowered by hunger, cold, bleeding and illness. Wounds to body parts are listed beside it.
- **The "First injury" lesson** is left out, because injuries are. The other four lessons are in.
- **The hatchling** can't be ordered to attack, and never dies.
- **Trees block people** as well as the house-sized god, so forests must be cut to pass.
- **A big canine** needs ways three tiles wide when it is horse-sized and five when it is house-sized, and can't use doors. Select it, or pick something to build, and the ground it doesn't fit on turns red. When it badly wants food, company or room and can't get there, it whines for half a day and then pushes through the weakest thing in its way. It breaks nothing for two days after it grows, or after you open an older game with a big god in it.
- **Finished floors** can't be taken up yet.
