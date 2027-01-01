# Change log

Newest first. Each entry says what changed, why, and which variables it affects.

## Unreleased

### A first year that teaches (Milestone 7, part 2)

A scripted newcomer who does only what the goals and warnings say lived through the first winter in 15 of 15 games (five lands, three seeds each). With the first wording of the goals 10 of 15 games lost half or more of their people, nearly all to hunger, so they now ask for 80 field tiles and twenty bushes.

| Change | Why | Variables affected |
|---|---|---|
| One goal at a time, from the first campfire to spears and coats, with a gold frame around the button and a ring around the place it means. It goes away when done | The plan. Before, all lessons were listed at once and only the egg's own needs were explained | `data/guide.json` (new), `Data.guide`, `ui/guide.gd` (new): `now()`, `open()`, `place()`, `TOO_LATE`; `Hud._goal`, `_near`, `_pointer`, `_ring` (new) |
| Every warning says what to do about it, and clicking it goes there: to a person, a tile, a tool, a page or a window | The plan | `Sim.warnings()` (new), `Hud.go()`, `_tool_named()` (new); `alerts()` of a system may give [line, way] |
| Pages of the Village window appear when they start to matter, and each says in one line what it is for | The plan. Twenty-one pages on the first day were too many | `matters()` and `ABOUT` on every page (new) |
| All of this can be turned off: "Guide for new players" in the Settings | For returning players | `play/guide` in `ui/settings.gd` |
| Long lists of warnings scroll, and no longer run under the commands | Seen at 1280 by 720 | `Hud._fit_lessons()`, `_lessons_area`, `_commands_box`, `LESSONS_WIDTH` 250 pixels (new) |

### Last balance pass (Milestone 7, part 5)

The early falls in the marsh came from the scripted player, not from the land: it let people starve beside a trader, and made a prison of a cabin that they slept in.

| Change | Why | Variables affected |
|---|---|---|
| A new tree never grows where it would close the only way through | In the heights a tree grew across a gap behind a squad of ten. They starved with 300 food at home | `ROUND` 6 tiles (new), `SEEDING` 2000 (was 1500, so that woods grow back as fast as before), in `woods.gd` |
| Lung rot passes for most people who are treated soon and rest in a warm bed. It still kills those who aren't | Its note says it needs a warm bed, yet everyone watched in a test game died in one, a few hours short of getting well | `lungs.fights` 0.2 (was 0.155) in `body.json` |
| In autumn and winter people bring felled wood home before other work, until every fire has enough for six days | The commonest end on the heights: 300 wood lay where it was felled, far from the fires, and people froze on the way to it at 30 below | `Sim.winter_wood()`, `WINTER_WOOD` 6 days; `_wood_home()` in `brain.gd` |
| In frost, anyone awake and warm enough feeds an indoor fire that is nearly out before they rest | Whole villages sat round one fire, each too cold or tired to work, until it went out with wood in store | `DYING` 0.2, `OUT_AGAIN` 0.3 in `brain.gd` (new) |
| Children under three no longer fetch or feed others, and those under six no longer treat or carry the sick | A newborn carried a grown man to bed | `Lives.FOLLOWS` in `Ties.friend_in_need()`, `Families.HELPS` in `Body.patient()` |
| Children under three no longer follow their traits or shout when wronged | A newborn hid ten pieces of food | `Lives.FOLLOWS` in `Traits.wants()` and `Traits.wrong()` |
| The scripted player finds a place for a cabin when no clear ground is left | On the heights it built none, and its people froze | `site()` in `tests/bot.gd` |
| A warning in autumn and winter when there are more people than beds | People without a bed slept outside and froze, and nothing said so | `beds` in `Sim.warnings()` (new) |
| The scripted player buys food when it is hungry, and only makes a prison of a room nobody needs | Both are what the warnings tell a player to do | `play()` in `tests/systems/trade.gd` and `prisoners.gd` |

### The serpent (Milestone 7)

| Change | Why | Variables affected |
|---|---|---|
| **A third form of the god: the serpent.** Choose it in the menu, or leave it to the seed | The plan: three forms, each leading to a village built differently | `data/more/forms.json`, `art/god_serpent.png` |
| It fits wherever people go, at every size, below ground too | "Fits lanes and old tunnels" | `roads` [1, 1, 1] |
| Its body lies behind it, longer as it grows. People climb over a big one at a third of their pace. In a den it coils up and is in nobody's way | "Its length blocks a road" | `LENGTH` 2, 6, 12 tiles, `CLIMB` 0.35; `sim.state.serpent.trail` |
| It coils round the shrine on some evenings and whenever enemies come, or round a building you point at. No enemy gets through its coils, and it bites those who try | "Coils round the shrine or a house to protect it" | action `coil`; `RING` 1, 1, 2 tiles, `WATCH` 0.25 days, `Serpent.bars()`; `keeps`, `until` |
| One full meal is three days of food, and it eats until it is full. In all it eats as much as a canine | "Eats rarely", and "one meal empties a store" | `gulp` 3, `eats_at` 0.3, `FULL` 0.85, `Growing.belly()` (new) |
| It grows lonely and angry slowly, learns less from each lesson, and doesn't learn more slowly as it grows old | "Patient", and "each learns in its own way" | `lonely` 0.4, `anger` 0.5, `hand` 0.8, `copies` 0.7, `steady` |
| What people believe shows in its hood, jaw, eyes and face | The plan | `SERPENT` in `tools/make_art.py` |

### The slime (Milestone 7)

| Change | Why | Variables affected |
|---|---|---|
| **A second form of the god: the slime.** Choose it in the menu beside the land, or leave it to the seed | The plan: three forms, each leading to a village built differently | `data/more/forms.json`, `Windows.form` |
| It fits wherever people go, at every size: doors, lanes, stairs and below ground. It never pushes through a wall | "Pours down lanes and stairs, into the layer below" | `roads` [1, 1, 1] (a canine: 1, 3, 5), `Giant.road()` (new), `SQUEEZED` 1.3: how large it is drawn indoors |
| It puts out forest fires, and when it is bored it sometimes sits on a campfire or stove. Not in frost or a storm | "Puts out fires", as a help and as a nuisance | actions `douse` and `snuff`; `FAR`, `TIMES`, `COVERS` 3.5 tiles |
| It fills a broken wall by itself when enemies are about, or a gap you show it, even when it is small | "Plugs a broken wall" | `plugs`, `Slime.breach()`, `Strength.can_block()` |
| It draws illness out of people into itself, until it has had enough and turns sour for a while. Food within 6 tiles of it spoils half as fast | "Soaks up bad food and illness" | action `draw`; `DRAWS` 0.4, `TAKES` 0.3, `SOUR` 0.5, `CLEARS` 0.25 a day, `KEEPS` 0.5, `NEAR` 6; `sim.state.slime.sick` |
| What it lies on may dissolve: part of a stack, or furniture under a big one. Never in its den, and less with self-control. This takes the place of the wagging tail | "Dissolves what it sits on" | `BITES` 3, 8, 20 pieces; `god_clumsy` sets how often |
| It takes on the colour and nature of its food: meat makes it bold and rough, cooked meals gentle, berries curious, turnips timid | "Takes on what it eats" | `sim.state.slime.diet`, `BECOMES` 0.5, `SHAPES` 0.015 |
| Until its trust is 60, its panel, bubble and label don't say what it feels or wants. Its pose always shows it | "Its mood is hard to read, so its panel says less until trust grows" | `hides`, `Forms.hidden()` |
| It learns less from your hand and more from people, and grows lonely and angry more slowly | "Each learns in its own way" | `hand` 0.7, `copies` 1.5, `lonely` 0.8, `anger` 0.8 |
| What people believe now changes how the god looks, for the canine too: a broad ruff, a long jaw, pale eyes or a mask. In the slime it is a shape inside its body | Until now the change was only told in words | `BELIEFS` in `view/art.gd`; `art/god_canine.png` (was `art/god.png`), `art/god_slime.png` |

### Title screen, new game and settings (Milestone 7, parts 2 and 3)

| Change | Why | Variables affected |
|---|---|---|
| The game opens on a title screen: continue, new game, load, settings, credits | The plan. Before, it opened straight into the last game | `ui/title.gd` (new): `chosen`, `show_start()`, `show_new()`; `Main.title`, `Main.playing` (new) |
| A new game is one page: land, form of god, how hard, and seed | The choices were spread over the menu | `Title._choices()`; `Windows.land`, `Windows.form` (removed) |
| Gentle, as designed and harsh change raids, illness and hard years, and nothing else | The plan names these three | `data/difficulties.json` (new), `Data.difficulties` (new), tuning `hard_years` 1 (new: how often a year is hard, times the usual) |
| A note before the first game says what the game contains | Players should know before they start | `Title.show_note()` |
| Settings page: sound levels, window, text size, colours, flickering and trembling, keys, and what happens at a serious moment | The plan | `ui/settings.gd` (new): `START`, `KEYS`, `SIZES`, `TEXTS`, `bind()`, `words()`, `serious()`; `Look.text`, `Look.tone()` (new) |
| One page lists everything that can be turned off: each dark act, the vats, lasting injuries, revolts and blood | The plan | `Settings.ACTS`, `Settings.begin()` |
| The Esc menu has one window each for loading and for settings | It had grown too long | `Windows` menu, load, settings, contains and credits |

### Speed (Milestone 7, part 5)

Measured in Chrome with a year-16 village of 80 people and a house-sized god. This computer has no graphics card, so only the game's own work can be judged here, not the drawing of pixels.

| Change | Why | Variables affected |
|---|---|---|
| The map, the names and the rain are sent to the screen together instead of one by one: about 310 draw calls a frame instead of 1,550 | Each call costs time in the browser. In a small window a paused frame went from 38 to 22 ms, and one at 6× speed from 60 to about 42 ms | `Art.fill()`, `Art.blank` (new), `Overlay._words` (new), `Overlay._write()` (new) |
| In a village of more than 16 people, they take turns at planning over a few ticks | At bedtime everyone planned in the same tick, which took 215 ms. The slowest tick now takes about 70 ms | `Sim.CROWD` 16 people (new), `turn` in `Sim._update_person()` |
| The morning's autosave is spread over three frames, and copying the game takes half as long | It stopped the picture for about 200 ms each morning | `Main._autosave()` (new), `Reports.put()`, `Reports.path_of()` (new), `SimRecord._saved` (new) |
| The Chronicle shows the newest 120 entries, with a button for older ones | Opening it in year 16 took 300 ms, and now takes about 5 | `Windows.PAGE` 120 entries (new) |
| What all people share of their comfort is worked out once, not once for each of them | It took 25 ms each time | `Comfort.shared()` (new), `Comfort.around()` |
| A report says how fast the game ran and on what computer: frames a second, the slowest frames, the time the rules take, draw calls, system, processor, graphics card and window size | So that the speed on a real computer can be seen | `view/pace.gd` (new), `pace` in `Reports.write()` |
| When every name has been used, people are called "Bede II" instead of "Bede 87694" | Seen in a long game. People who already have a number keep it | `Founding.namesake()`, `Founding.roman()` (new) |
| Saves from milestones 3, 4 and 6 are kept as tests and must open and play on | The plan: "Old saves from every milestone are kept as tests" | `tests/saves/` (new), `tests/web_speed.py` (new) |

### Sound and music (Milestone 7, part 4)

| Change | Why | Variables affected |
|---|---|---|
| Work, fights, weather, fires, birds, buttons, warnings and great events are heard, fainter the farther they are from the middle of the screen. Blows, songs and work are heard where they happen | The game was silent | `view/sound.gd` (new): `book`, `near()`, `NEAR`, `FAR`, `AT_ONCE`; `data/sounds.json` (new); `sound` in `view/main.gd` (new) |
| The god has a voice that follows how it feels and deepens as it grows. The slime and the serpent have theirs ready | The plan asks for it, and for showing what it feels without a panel | `voices` in `data/sounds.json`, `CALLS` |
| Light rain in spring and autumn is heard as well as seen | It fell in silence | `Overlay.rains()` (new) |
| Three quiet pieces of music with silence between them. In winter and for two days after a death only a thin version of each is played | The plan asks for music that thins out then | `MUSIC`, `SILENCE`, `SPARSE`, `MOURNING`, `FADE` |
| N turns all sound off and on. Music, sounds and weather each have a level, kept in `user://settings.cfg`, ready for the settings page | Players must be able to turn it down | `KINDS`, `level()`, `set_level()`, `is_off()`, `turn_off()`, `SETTINGS` |
| `tools/make_sound.py` makes every file from formulas, and `docs/CREDITS.md` lists what comes from others | Any file can be replaced by a better one | each explained in the script |

### The form of the god: groundwork (Milestone 7)

| Change | Why | Variables affected |
|---|---|---|
| A game knows which form its god has. It is set with the egg, kept through death and rebirth, and is a canine in every older save | The plan adds a slime and a serpent beside the canine | `Sim.god_form` "canine" (new), `Sim.start(…, form)`, `Forms.chance()` |
| What differs between forms is data: names, actions and sentences, each written as a change from the canine | So that a new form is mostly a new entry in one file | `sim/systems/forms.gd` (new), `data/more/forms.json` (new): `name`, `text`, `acts`, `skips`, `words` |
| The menu lets you choose the egg beside the land, once there is more than one form | Nothing to choose yet: only the canine is in | `Windows.form` "" (new) |

### Old acts: more revolts, grandchildren, and a repair

| Change | Why | Variables affected |
|---|---|---|
| A game saved while a party was stuck away, because the camp with the heirloom they went for had been forgotten, brings them home when it is opened. So does one where somebody is away with no trip, caravan or mission | The bug is fixed, but games saved with it were not | `Expeditions.mend()` (new), event `trip_found` (new) |
| Whoever leads a revolt stays until it comes, and it waits for them if they are away on a trip. If the village makes them its leader first, that settles it | It was due on the first day of a season, and that same morning they left the village, so no revolt ever came in a real game | `_step()`, `new_day()` in `sim/systems/reckonings.gd` |
| When someone who asked for the truth dies, whoever would have followed them and is moved most takes it up, and the revolt with it | A village could end every revolt by giving its leader to the shrine | `_pass_on()`, `after`, event `reckoning_passed` (all new) |
| Someone who leads the village doesn't ask or rise | They rose against themselves | `new_season()` in `sim/systems/reckonings.gd` |
| More people follow a revolt: close family of anyone the village wronged, anyone at feud with the leader, the unhappy while approval is low, and everyone more the crueller the rule. It takes a fifth of the adults | In three long games none came, though two of those villages sacrificed someone almost every year | `moved()` (new), `FAMILY` 0.4, `FEUD` 0.4, `SOUR` 0.5, `RULED` 0.5 (all new), `MANY` 0.2 (was 0.25) |
| Someone with too few behind them looks for others for a year before they leave | They left the first time, so a revolt had one chance | `PATIENT` 4 seasons (new), `waits` (new) |
| Saying sorry is enough less often if the village has done the same again since | It could be said every year for what was done every year | `HOLLOW` 0.2 for each time (new) |
| Grandchildren of victims remember too, more faintly: they ask once they are 16, and follow others more readily, but don't stay away from the shrine, leave or lead | People live long enough to have them now | `grand` (new), `FAINT` 0.2 (new) |

### A Windows version (Milestone 7, part 5)

| Change | Why | Variables affected |
|---|---|---|
| The game can be downloaded for Windows: one file to unzip and start, from the same automatic steps as the browser version. Each build is started on a Windows computer and plays a year-16 village for half a minute before it is published | The plan: "A Windows build is made by the same automatic steps as the web build" | `export_presets.cfg`, `.github/workflows/web.yml`, `Main._measure()` (new) |
| Saves can be moved between the two. In the browser, the Menu downloads a save or adds one from a file. On Windows, it opens the folder the saves are in | The plan: "Saves can be moved between the two" | `Main._bring_in()`, `Main._brought_in()`, `Main._chosen` (new); requests `take_out` and `bring_in` |

### Attackers in narrow places

| Change | Why | Variables affected |
|---|---|---|
| A group that comes in through a narrow gap shares a tile there when it is too small for all of them | Those without a tile were put outside the map. They stood there and did nothing, and the game logged errors. Seen once in a fifteen-year game in the heights | `Squads.pack()` |

### More children

| Change | Why | Variables affected |
|---|---|---|
| Newcomers are 42 at most, and the young find partners before the old do | In one fifteen-year test game eight couples formed and all were too old for children. Only half the games saw a founder's grandchild | `NEWCOMERS_OLD` 42 (was 50), `Families.new_day()` |
| People become a couple at a lower opinion of each other | Couples formed so late that their children had no time to have children | `Families.FOND` 18 (was 25) |

### Customs and old acts (Milestone 6, part 5)

| Change | Why | Variables affected |
|---|---|---|
| **Customs**, a new page of the Village window. What the village does for six years becomes a custom with a name, and the page says when and how it began: each setting of a law except normal hours, a yearly feast, feeding the god first, taking strangers in or turning them away, and each dark act done every year. A year in which it is broken or left undone takes two years off it, until it is forgotten | The plan: "A custom is something the village has done for years" | `sim/systems/customs.gd` (new), `data/more/customs.json` (new), `custom_years` 6 (new, in the tuning panel), `LAPSE` 2 years |
| People who were children here while it was done grow up with it. They like it, mind a harsh law or a dark act less, and are upset when it is broken. Adults who came later find the harsh ones strange for two years | "People who grew up with a custom object to it less" | `stand()`, `CHILD` 16 years, `LIVED` 1 year, `STRANGE` 2 years, `OURS` 1, `MOST` 3, `UPSET` -8 mood; in the data `minds` and `eases` for each custom; `Deeds.willing()` and `Deeds._witnessed()` now know the act, `USED_TO` 0.2 |
| You can end a custom. For a year, those who grew up with it and the others have words about it. Ending a dark one raises the village's rule by 5 | "Which divides the old and the young for a while" | `split`, `DIVIDED` 1 year, `WORDS` 0.2 a day, `MENDS` 5, tie `custom_split` -10 |
| Two things you can begin: a **yearly feast** on the third day of autumn, if there is food for more than five days, and **feeding the god first** | Neither was in the game, and both are customs in the plan | `FEAST_DAY`, `FEAST` 2 value points each, `PLENTY` 5 days, `MERRY` 6 mood, `THANKS` 2 approval; `GOD_HUNGRY` 0.5, `WAITS` 0.6, `SOONER` 0.2 |
| **Old acts come back.** The children of someone who was sacrificed, fed to the god, cut open or sent away, and children who watched, remember it. Once they are 16 they ask for the truth, a season later they stay away from the shrine, and a season after that they leave or gather others. Their card says what happened, when and by whose hand | "Old acts come back. The children of victims grow up knowing" | `sim/systems/reckonings.gd` (new), `data/more/reckonings.json` (new), `SILENT` 10 days |
| It can be answered on the Customs page or when they ask: **say sorry** (six times in ten), **raise a memorial** (30 stone), **hold a trial**, or **frighten them**, which only works while dread lasts | "An apology, a memorial or a fair trial can settle it. So can fear, for a while" | `SORRY` 0.6, `SPEECH` 0.04 a level, `STONE` 30, `SHUT` 3 days, `FEAR` 25, `FRIGHT` 50 dread; decision `old_wrong` |
| A **revolt** brews for a season. A warning says who leads it, over what, how many would follow and when they come, and those people stay away from the shrine. It ends in talk, in a new leader or in a fight between neighbours. Nobody under 16 asks, follows or fights. The children of those who die in the fight remember that too | "A revolt is told beforehand" and "can end in talk, in a new leader or in blood" | `BREWS` 5 days, `CROWD` 3, `MANY` 0.25, `FOLLOWS` 0.2, `HEIRS` 0.4, `SAW` 0.2, `FIGHT` 0.2 days, `YIELDS` 0.6, `BROKEN` 0.5, `CRUSHED` 30 dread, `BLOODY` -10 rule; decision `revolt`; `allow_revolts` 1 (new, in the tuning panel: 0 turns revolts off) |
| A party that went to fetch an heirloom comes home even if the heirloom was bought or given back while they were away. They find the camp empty | Found in a long scripted game: the camp was forgotten at once, so the party never came back | `Heirlooms.fetched()` |
| The rows in the list of pages stand one pixel closer | So that the new page fits the smallest screen without scrolling | `_fill_village()` |

### The flesh vats (Milestone 6, part 6)

| Change | Why | Variables affected |
|---|---|---|
| Once a child born in the village has grown up, a party that comes back from the husks always finds a husk with a warm room in it, one back from the old battlefield sometimes does, and a cleared ruin seldom does | The plan: "found in a husk, by an expedition or by digging, and never before the first child of the village has grown up" | `sim/systems/vats.gd` (new): `FINDS` 1.0 and 0.35, `DIGS` 0.03; `sim.state.vats.found` |
| The husk can be **sealed**: rule rises, everyone feels better for 20 days, and the Sealed and the Last Oath think better of the village. Ignoring it costs nothing | Leaving the vats alone must be a good choice too | `RULE.seal` 5, `PLEASED` 15 and 6, `RELIEF` 6 and 3, `sealed` |
| The idea **The flesh vats** shows on the Study page only while the husk is known and open. It lets you build a **flesh vat**, which takes 5 ichor and a body from the graveyard and grows a **vatborn** in five days. The grave missed least is opened. Nobody who died under 16 is ever used | The plan: "They cost study, ichor and bodies from the graveyard" | `ICHOR` 5, `GROWS` 5 days, `AGES`, `used`; `found` in data/more/research.json (new: the idea is hidden until it is found) |
| A vatborn can take the victim's place in a harvest, a feeding or a sacrifice. It costs a quarter of the rule at first, people agree to it more easily, and until one has said a name nobody holds it against whoever did it | The plan: they "can take the victim's place in any dark act", and "at first that makes every other dark act easier" | `HARM`, `EASIER` 0.4, `FACES` |
| People dislike the vats more with each of four things they learn. After the third vatborn one says a name from the graveyard, and the families learn whose graves were opened. From then on any vatborn may **wake** | The plan: "People dislike the vats less than killing, and more with each thing they learn about them" | `DISLIKE` -2 to -9, `NAMED` 3, `WAKES` 35% a day, the day it is grown included, `known`, `grown` |
| Whoever wakes waits four days. **Take them in**: they become a villager with a heavy Mark, part of the skills, traits and ties of the people they were made from, and their families know them. **Silence them**: a dark act at its full cost. Or **shut the vats**: the sleepers are let go, and the dislike fades over a year | The plan: "The player can take in those who wake, silence them, or shut the vats" | `WAITS` 4 days, `MARK` 60, `LEFT` 0.5, `RULE`, `silence` in data/more/deeds.json (rule -10) |
| All of it can be turned off | The plan: "Each dark act, and the vats, can be turned off" | `allow_vats` 1 (new, tuning panel, "Dark acts") |

### Growing up and growing old (Milestone 6, part 1)

| Change | Why | Variables affected |
|---|---|---|
| Everyone ages **three years in each year of the calendar**, as the god does. Deaths of old age and births are drawn for the years that pass, so a life has as many of them as before. A child is carried for 5 days, not 15. Games saved before this keep the pace they had | The plan: a life that fits in the game. Nobody born in a village reached the age of ten in a ten-year game | `ageing` 3 (was 1, tuning), `Families.in_season()`, `carried()`, `aged()` (new) |
| Parents with young children are less likely to plan another | At the new pace, families with five small children would have been common | `Families._young()` (new) |
| Founders are 18 to 40, or up to about 60 with a grown child here. Newcomers are 18 to 50 | At the new pace, older founders died of old age in the second year | `FOUNDERS_OLD` 40 (was 68), `NEWCOMERS_OLD` 50 (was 60) |
| **Children copy.** From three they follow a grown-up they like, learn a little of what they see, and remember who they watched at what. At sixteen they take up that trade, and often one of that person's habits. Their card says from whom | The plan: growing up shows | `sim/systems/lives.gd`, `data/more/lives.json` (new); `seen`, `from`, `trade`, `habit`; `NEAR` 6, `FAR` 25, `STAYS` 20, `APART`, `COPIES` 1, `KNOWS` 4, `TAKES_UP` 2 |
| **The old slow down and settle their affairs.** From 55 they walk and work more slowly and teach better, and their hair goes grey. They say who gets their heirloom, which ends any quarrel about it, and go to make peace with whoever they like least. That can end a feud | The plan: growing old shows | `SLOWS` 0.015 a year, never below 0.6; `WISER` 0.03 a year, up to 0.5; `peace`, `heir` (on an heirloom), `SOFTER` 12, `ENDS` 0.35 |

### What is passed on (Milestone 6, part 2)

| Change | Why | Variables affected |
|---|---|---|
| The Families page shows **who comes from whom**, living and dead, back to the founders. Cards name grandparents and count descendants | The plan: a family page | `sim/systems/lineage.gd`, `data/more/lineage.json` (new), `Lineage.tree()` |
| A dead parent's **bed** goes to a child without one, or to a grown child with a worse one | The plan: children inherit their home | `HOME` +4 mood for 10 days |
| A newborn starts with half of what the god feels for its parents, and feels half of what they feel for it. Their own children get half of that | The plan: children inherit, and grandchildren less | `PASSES` 0.5 |
| The god **knows the grandchildren** of people it loved. When it first meets one, it puts its head down for them | The plan | `KNOWS_FROM` 3 years, `NEAR` 5 tiles, `KNOWN` +25 and +20 |
| When the **last founder dies**, the village marks the day, and its story so far is written from the Chronicle. It can be read on the Families page | The plan | `Tale` (new), `A_YEAR` 4, `weights`, `MARKED` +5 mood for 5 days, `pages`, `last` |
| Heirlooms now go to the owner's children. Until now they went to the owner's parents | A mistake in milestone 5: the family tie was read the wrong way round | `Heirlooms._claims()` |

### The god can die (Milestone 6, part 3)

| Change | Why | Variables affected |
|---|---|---|
| **The god has health, and can die.** Raiders who come to kill it, hunger, wounds nobody looks after and too much blood drawn can do it. Anyone else leaves it alone once it is down to a quarter of its health, and wounds cost it at most 40% of its health a day, so there is time to save it. There are warnings at half and at a quarter | The plan: a god that can be lost | `sim/systems/mortal.gd`, `data/more/mortal.json` (new); `WARNS` 0.5 and 0.25, `BLED` 0.25, `HEALS` 0.3, `STARVES` 0.22, `BLEEDS` 0.4, `DRAINS` 0.3, `REFILLS` 0.1, `EMPTY` 0.95; `warned`, `drained` |
| Up to four people **nurse** a badly hurt god at once: those who love it or have Egg work high, and near death anyone who does Egg work and doesn't hate it, and those who love it stand in front of it in a fight | The plan | `NURSED` 0.6, `NURSES` 4, `NURSE` 0.5 a day, `SITS` 25 s, `LOVES` 25, `SHIELDS` 6 |
| The Last Oath may send people to **kill** it. Three with ropes slow it down, and some carry torches | The plan: spears, ropes and fire | `kill` (on a raiding party), `kills` 0.2 (share), `ROPES`, `TORCHES` 0.3 |
| When it dies the village mourns for a day, miracles stop and every settlement says something. The body lies in the crater for three days and becomes an **egg** | The plan | `phase`, `until`, `mourn`, `dead`, `LIES` 3, `GRIEF`, `WEIGHS` 8 days, `MOURNS` |
| The Growth page asks **whether to hatch it**. That takes 50 ichor and a winter in which the egg is kept warm. As no god is there to make ichor, three faith do instead of each that is missing. The new god has the nature and form of the old one and remembers nobody. A village may also live without one: no miracles, no help in a fight and a lower mood, but fewer attacks by the Last Oath | The plan | `choice`, `fed`, `temper`, `PRICE` 50, `DRINKS` 10 a day, `FAITH` 3, `WITHOUT` -3 |

### Starting again (Milestone 6, part 4)

| Change | Why | Variables affected |
|---|---|---|
| **When nobody is left, the game goes on.** The god waits among the graves and finds its own food and licks its wounds, or the egg waits. Raiders and wolves stay away, and prisoners walk off. What was built of wood falls down, and bushes and trees come up between the houses. Graves, stone walls, shrines and paving stay | The plan: the village is taken back | `sim/systems/ruins.gd`, `data/more/ruins.json` (new); `since`, `FALLS` 0.05 a day, `WEEDS`, `FORAGES` 0.35, `LICKS` 0.4, `PEACE` 4 days, `lasts` |
| What gets harder over the years, such as raids, packs of wolves and the larger troubles, is counted **from the day the first people here came**. Wanderers get the same first year as the founders did | One to three people faced raids made for a village in its fourth year, and died within days | `began`, `Ruins.lived()` |
| After five to nine days, but never in winter, **one to three wanderers** come with a little food, and the game goes on with them. A gentle god brings them berries, and a cruel one frightens them | The plan | `due`, `times`, `WAITS`, `COME`, `BRINGS`, `KIND` 0, `CRUEL` -0.35, `GIVES` 6, `FIRST`, `FELT` |
| The game is **lost only when the god is dead and nobody is left**. Then the last page tells the whole story, and offers a new game in the same country. The old village is a ruin there, and a party that goes to it can bring home the heirlooms that were left | The plan | `over`; `Ruins.legacy()`, `remember()`, `Heirlooms.adopt()`, `Main.ended`, window "last" |

### Long games stay small

| Change | Why | Variables affected |
|---|---|---|
| At each year's end, everyday events of more than three years ago leave the Chronicle: songs, arguments, seasons, traders and the like. What matters stays. Old events no longer list witnesses who are dead or gone, and those dead for three years lose their memories and opinions | A save of a fifteen-year game was over 4 MB, most of it lists of who saw or heard what | `Sim.FADES` 3 years, `fades` (data/more/lineage.json), `_fade()` |
| The god's anger over something out of reach reads better in the Chronicle | It said "is can't get to what it needs" | `Temper.RISES` |

### Food and shelter in hard lands

| Change | Why | Variables affected |
|---|---|---|
| Farmers sow empty fields before they pick marked berries | Marked bushes grow back, so with many marked there were always more berries to pick, and the fields stayed bare all year. Villages in the cold heights starved in the winter after | `_job_farm()` |
| When a wall or door breaks in the cold and no room is warm, even the freezing mend it, and don't stop halfway to warm themselves | Two walls fell in a first winter with a storm. All eight people huddled at a fire that could not warm the open room, and froze with 195 wood in store | `Raids.first()`, job `mend` (new) |
| With wood for less than two days, everyone who chops at all fells marked trees before other work | Farming, cooking and storing kept all eight busy in one test game. Twenty marked trees stood by while the wood ran out, and everyone froze | `LOW_WOOD` 2 days (new), `Brain._work()`, `Sim.fuel_a_day()` (new) |
| With food for less than five days, everyone who farms at all sees to the fields before other work, unless cooking is their first job | In small villages the fields lay bare for days in midsummer while people chopped, built and tidied, and they starved the winter after | `LOW_FOOD` 5 days (new), `Brain._work()` |
| Nothing is sown in the last three days of autumn | It froze before it was ripe, so the work was wasted | `_job_farm()` |
| Lung rot, husk sickness and wound fever get worse faster and are harder to fight off | They never killed anyone, treated or not, so medicine saved no lives | `grows`, `fights` and `harm` of each illness in data/more/body.json: lungs 0.34 (was 0.25), 0.155 (0.25), 0.6 (same); husk 0.28 (0.12), 0.12 (0.2), 1.2 (0.5); fever 0.8 (0.6), 0.35 (0.5), 1.4 (0.9). As lung rot lasts longer now, it spreads less: `catch` 0.07 (was 0.15) |
| Prayers ask once whether the village lacks wood, food, a stove or a table, not once per person | With 80 people it counted the stores hundreds of times in one step, every twelve seconds, which showed as a small hitch | `Prayers.SHARED` (new) |
| When someone falls in a fight, the closest called-up person with no enemy near sees to them. In the cold they carry them indoors before treating them | In a winter raid everyone was called up, so nobody helped, and the wounded froze within hours. In one ten-year game 19 people died this way | `Squads.tick()`, `Body.need()`, `Body.FREEZING` 0.7 (new), `Body.SHIVERS` 0.15 (new) |
| A master makes a masterwork twice as often | Villages had one to three in ten years, and few heirlooms came of it | `Quality.CHANCE` 0.02 (was 0.01) |
| In autumn a warning says for how many days the food will last, if that is under seven | So the player hears of it while there is still time to do something | `WINTER_FOOD` 7 days (new) |

### Quality, heirlooms, four ideas, the cast and crews (Milestone 5, the rest)

| Change | Why | Variables affected |
|---|---|---|
| Trees nobody can get to no longer count as wood on its way, and a warning says how many there are | In the hills, marked trees shut in by rock piled up. The village believed its wood was coming, ran out and froze | `reachable()` (new) |
| Someone who has fallen bleeds a tenth as fast as before, so there is time to carry them in after the fight. A raid brings one more raider for every five people beyond eight, not every three, and beyond 40 people the limit of 16 rises with the village | Villages were larger than when raids were set, so more raiders came, and the fallen bled to death before the fight was over. In the same raids, played again, the first change lowered deaths from 5.8 to 3.1 | `DOWN` 0.1, `CROWD` 5 people (new), `strength()` |
| Made things have one of five **grades**: rough, plain, good, fine and masterwork. Skill sets the likely one, and the right room, light and mood help. A better one does more, lasts longer and is worth more. People pick the best gear, fighters first, and fine furniture makes a room more comfortable. Everything in an older save is plain. Bricks and charcoal have no grade | The plan: "Quality" | `sim/systems/quality.gd`, `data/more/quality.json` (new), `EFFECT` 0.8 to 1.5, `LIFE` 0.6 to 4, `STEPS`, `LUCK` 2, `ROOM` 1.5, `DARK` 2, `MOOD` 1.5 skill levels, `MASTER` 12, `SWAP` 1.15; `mark` (on an item), `carry_mark` (on a person); `masterworks` (tuning) |
| **Heirlooms.** A masterwork, a weapon that ended a raid or a coat that made it through the first winter gets a name and a story, shown on the Gear tab. It never breaks, but needs mending by someone skilled. After its owner's wake it goes to their partner, a child or their closest friend, and two equal claims can start a feud. Raiders may take it, the World map says who has it, and a caravan or a party can bring it home. Selling one pays well and hurts | The plan: "Heirlooms" | `sim/systems/heirlooms.gd`, `data/more/heirlooms.json` (new), `MENDS` 9, `PROUD` 4, `SOLD`, `QUARREL` 0.35, `DEAR` 2.5, `deeds_named` 0.25 (tuning) |
| **Joinery**: a joined bed, a joined table and a chair, which make a room more comfortable. **Paved roads**, one brick a tile: everyone walks 30% faster on them, the god too, and prefers them. **Tiled stoves** also warm the room behind the wall. **Teaching**: see the next line | The plan: the last four of the eight ideas | `as` (new, on a building: what it stands in for), `is_a()`, `shares` 0.7, `PAVED`, `PAVED_PACE` 1.3 (new); `joinery`, `paving`, `tiled_stoves`, `teaching` in `data/more/research.json` |
| An **apprentice** watches their master at work a few times a day, learns twice as fast beside them, and the two grow closer. Choose one on the Work tab. The plan said children from ten, but nobody born in a village is ten within ten years, so anyone from ten up can be one. At a **school bench**, whoever knows most gives all the children from five a lesson each day | The same | `sim/systems/teaching.gd`, `data/more/teaching.json` (new), `BETTER` 3 levels, `BESIDE` 2, `WATCHING` 3, `TAUGHT` 4, `APART` 0.2 days |
| With more than 25 people, the game **follows** about 25 closely: whoever leads, makes or owns an heirloom, captains a squad, looks after the god or is loved by it, heads a family, is in a feud or is pinned. The Work tab says why. They come first in the list of people and stay for at least a season. Other people's news takes one line in the Chronicle. Every death is still told. It changes only what is shown | The plan: "The cast of 25" | `sim/systems/cast.gd` (new), `MOST` 25, `STAYS` 5 days, `FAMILY` 2 |
| **Crews**, on the Work page: say how many people should do a job, and the village chooses who by skill, health and liking, again each midnight. What you set for one person still wins. Off until you turn them on; turning them off gives everyone their own priorities back | The plan: "Crews" | `sim/systems/crews.gd` (new), `LIKES` 4, `KEEPS` 2, `BUSY` 6 skill levels, `TELLS` 20 people |
| Newcomers slow down from 45 people and stop at 70, and couples plan children up to 80. Beyond 20 people, each visit to the shrine makes less faith, so that a large village makes about as much as one of 20 | "Up to 80 people". At most 10 faith a day is what the design document gives for 50 | `FULL` 70 (was 45), `ROOMY` 45 (was 30), `CROWDED` 80 (was 24), `CHOIR` 20 (new) |
| The Build menu only shows what the village knows how to build | There are more buildings than fit the smallest screen | `_fill_tools()` |

### More events and hard years (Milestone 5)

| Change | Why | Variables affected |
|---|---|---|
| **Decisions**, a new page of the Village window. From the second year something comes up in most seasons that the player has to answer within two days, and from the sixth year in every season. Each answer says what it does and costs. If nobody answers, the page says which one stands | The plan: "At least twelve more events", most with a choice where "neither answer is plainly right" | `sim/systems/matters.gd`, `data/more/matters.json`, `ui/pages/matters.gd` (new); `matter_rate` 0.75 (new, tuning), `WAIT` 2 days, `REST` 8 |
| Fifteen such events. Eleven come from what the village has: two about a feud, two about the leader, a bad habit of the god, a tooth it lost, a wedding, visitors for the god, two neighbours at odds, hungry neighbours and a runaway. Four come from outside: a sick traveller, a herd, a strongbox and players | "Half of them should come from what this village has" | `about`, `cast()` |
| From the sixth year, seven more go back to something at least a year and a half old, each only once: a prisoner who was let go or was made to work, someone who was sent away or left, a child of theirs, food once sent to a faction, newcomers who were turned away, and a cousin of someone who died | "After year five, events use what happened earlier" | `LATE` 5 years, `PAST` 0.6, `AGO` 30 days, `used`, `held` (new, saved) |
| Names, families, factions, years and causes in the texts are filled in from the game, and whoever comes from outside is made up as a newcomer is. Nobody is written by hand | Nate: "no need to individually write colonists" | `words()` |
| One hard year for each land, which comes only there. The forest has a summer of fires, which burn crops and wooden things near trees. The marsh has high water, which drowns crops and takes food within three tiles of a pool. The dry hills have a year of dust, which slows outdoor work and buries open fields. The cold heights have a winter of wolves, pack after pack. The dead city has bad air, which brings husk sickness. Each is announced a season ahead, with what helps, on the Year ahead page | "One hard year for each land" | `land` (new, on a trouble), `troubles` in `data/biomes.json`, `FIRE_SPREADS` 0.6, `FIRE_MOST` 60 trees, `FIRE_FAR` 10 to 20 tiles, `FIRE_FRONT` 4 tiles, `FLOOD` 3 tiles, `WASHED` 0.25, `DUSTY` 0.75, `BURIES` 0.2, `LEE` 2 tiles, `BAD_AIR` 0.6, `BREATHE` 20 people (new) |
| Woods grow back as fast in thin lands as in thick ones, still never past what the map began with | In ten-year scripted games the dry hills and the dead city ran out of trees around year nine, and everyone froze | `SEEDING` 1500 trees (new), `tree_reseed` |
| Rows in the list of pages are 22 pixels high, not 23 | So that one more page fits a small screen | row height in `_page_button()` |
| Three more are about heirlooms: a neighbour who wants to buy one, someone who thinks they should have it, and, from the sixth year, a neighbour who would part with one that left the village | The plan names heirlooms first among what events should come from | `heirloom_offer`, `heirloom_claim`, `heirloom_home` (new), `heirloom` (new, on the open matter) |
| Older saves open. Gifts, refusals, deaths and people sent away before this version can come back too; prisoners are remembered from now on | So nobody loses a village | `Matters.start()` |
| All numbers above are Claude's choices, checked with scripted villages, not with a person | Nate asked not to be asked about feel until the structure is there | none |

### Kiln, forge and herb bench (Milestone 5, first part)

| Change | Why | Variables affected |
|---|---|---|
| When several people die on one day, the worst loss weighs in full on those left, and each further one half as much as the one before | A raid with several deaths dropped every mood very low for days, because grief added up | `NEXT_GRIEF` 0.5, `lost_on` (new, on a memory: the day of the death) |
| A **kiln** makes bricks, jars and charcoal, a **forge** makes forged spears, iron tools and plated coats, and a **herb bench** makes salves, brews and calming draughts. Each makes its closed room a type of its own (pottery, smithy, herb room) where work goes 25% faster. Standing orders for all of them are on the Crafting page, and anyone with the Craft job works at them | The plan: "Three workplaces" | `sim/systems/workplaces.gd`, `data/more/workplaces.json` (new); `at` (new, on an item: its bench), `pottery`, `smithy`, `herb_room` in `data/more/rooms.json`; `short()`, `place()` in `craft.gd` |
| Clay lies in a few places beside water and herbs grow wild, except in winter. People fetch them by themselves when an order needs them, and make what an order lacks, such as charcoal for the forge. Each place takes a season to give more. The marsh has the most of both, and the dead city little clay | Each land should be short of something, so that it has a reason to trade | `clay`, `herbs` (new, in each land), `spots`, `YIELD`, `RENEWS` 5 days, `wild` (new, on an item) |
| Four ideas open them: kilns, charcoal, smithing and remedies. Some ideas now need another first, and the Study page says which. Charcoal also halves the wood that fires burn. Remedies also gives a **Herb field** under Zones | The same | `after`, `waits_for()` (new), `EMBERS` 0.5, `Zone.HERBS`, `HERB_CROP` 2 |
| Jars make food keep up to twice as long, as far as they go round. Iron tools make work 8% faster, beside 15% for old-world ones. A plated coat softens blows by half | The same | `jars`, `tools` (new, saved), `HOLDS` 10 pieces, `JARRED` 0.5, `IRON` 0.08 |
| Whoever treats someone ill brings the right medicine if there is some: a salve for wound fever and bad wounds, a brew for the flu, lung rot and husk sickness. Someone close to a breakdown drinks a calming draught by themselves | "Medicine must be good enough that a village can often save someone without a miracle" | `cures` (new, on an item), `dosed` (new, on an illness), `CURES` 0.35, `CALMS` 14 mood points |
| Brick walls take two bricks and no stone. Forged spears take charcoal and a forge. A village that knew brick walls also knows kilns when its save is opened, and what it knew stays known | So that older saves keep what they have | `brick_wall`, `forged_spear` |
| People who carry things to store choose what to carry two to four times as fast. A five-year-old village with 80 people and a house-sized god takes about 7 ms a step on the test computer, and took 8.7 | The plan's limit is 8 ms | `_nearest_loose()`, `_stores()`, `_stores_at()` in `brain.gd`; `tests/bench.gd` takes the days a village grows first |
| The list under More has two columns | So that it fits a small screen | `_build_sides()` |

### The scripted player keeps house

| Change | Why | Variables affected |
|---|---|---|
| Each summer from the second year, while there is wood and food to spare, the scripted player in the tests floors rooms, lays rugs and builds a dining room, kitchen, workshop, study and storeroom. Nothing in the game changed | To see whether a well-run village can keep up with what people expect. It can, so the steps stay as they were | `SPARE`, `FED`, `HUTS` (new, tests only) |

### People under strain (Milestone 4)

| Change | Why | Variables affected |
|---|---|---|
| A bad enough wound, or one that goes bad, can cost a finger, a hand, an eye or a foot. The loss slows work, walking or aim, half as much after a year. A hook or a wooden foot from the workbench gives half back, and Mend gives the whole part back for its usual Mark. The card says when and why. `lasting_injuries` in the tuning panel turns this off | The plan: "Injuries that last". Nate asked to keep moving through it | `sim/systems/losses.gd`, `data/more/losses.json` (new), `AT_ONCE` 0.35, `ROTS` 0.35, `ROT_SIZE` 0.08, `USED`, `AIDED` 0.5 (new), `why`, `by` (new, on a wound) |
| Three more illnesses. Wound fever follows a wound that has gone bad, lung rot follows long cold, and husk sickness comes from digging in ruins and from expeditions and ends only with care or Cleanse. Herbs help the care of every illness, and someone who sleeps apart passes less on. Wound fever and lung rot come twice as often in the marsh, and husk sickness from ruins 2.5 times as often in the dead city | The plan: "Three more illnesses" | `illness` (now one entry for each kind), `illness_rate` (new, in tuning), `DAMP` 0.25, `HERB_CARE` 0.3, `APART` 30 tiles, `sicken()` takes the kind, `husk` (new, in each land) |
| A mood under 15 shows a day before it becomes a breakdown, with the reason. The form fits the person: hiding, walking off, eating the stores, smashing furniture or picking a fight. Children only hide. A friend who talks to them can end it, and so can Calm or a better mood. It used to be a short walk alone with no warning | The plan: "Breaking points that fit the person" | `sim/systems/strain.gd`, `data/more/strain.json` (new), `LOW` 15, `BETTER` 28 mood points, `WARNING` 1 day, `LASTS` 0.25 days, `HELPS` 0.4, event `break` now says how |
| Walls, trees and furniture beside someone give cover from arrows (hits × 0.6), a watchtower helps whoever shoots beside it (× 1.25), and it is harder to hit anyone in the dark away from a fire (× 0.75) | The plan: "Cover, height, light and panic" | `sim/systems/nerve.gd`, `data/more/nerve.json` (new), `COVER`, `HEIGHT`, `DARK`, `LIGHT` 6 tiles |
| When someone falls in a fight, those who see it may run, whatever their orders, and that can spread. Someone they trust beside them holds them | The same | `SHAKES` 0.4, `STEADY` 0.02 for each level of fighting, `TRUSTED` 20, `BESIDE` 5 tiles, `RUNS` 0.06 days (new) |
| Hidden food, a blow, a parting or a dark act can start a feud between people who already dislike each other, and so can a long grudge. Partners, parents, children and siblings join, and a child born into it inherits half. The sides quarrel or come to blows. A leader who takes no side, a danger they share or a wake can end it. The Ties tab says who, since when and why. At most three at once | The plan: "Feuds" | `sim/systems/feuds.gd`, `data/more/feuds.json` (new), `BLOOD` -20, `STARTS` 0.2, `SPARK` 0.3, `WRONGS`, `CLASH` 0.25, `BLOWS` 0.3, `LEADER` 0.02, `TOGETHER` 0.35, `TRUCE` -10 |
| Eight traits. Quick study, Warm-hearted and Frail come at birth. Survivor, Battle-scarred, Hollow, Godtouched and Butcher come from what someone lived through, and the Thoughts tab says what. Friends make Hollow less likely. Nobody has more than six | The plan's table of traits | `sim/systems/trials.gd`, `data/more/trials.json` (new), `shares` (new, on a trait), `MOST` 6, `BORN` 0.3, `HOLLOW` 0.6, `FRIENDS` 0.12 |
| **Prison**, under Orders, marks a closed room with a bed. Raiders who go down may then live: someone binds their wounds, locks them in and brings them food. Click a prisoner to have them ransomed, won over, let go or put to work. Each choice changes what their people think, and some change the village's rule. Badly fed prisoners die or get away. The dark acts can be done to them, at the same cost and with their people's anger on top. All of them are 18 or older | The plan: "Prisoners" | `sim/systems/prisoners.gd`, `data/more/prisoners.json` (new), `LIVES` 0.6, `BLEEDS` 0.4 days, `HUNGER` 0.7 a day, `TALK` 0.12, `ESCAPES` 0.08 a day, `ANSWER` 2 days, `RANSOM` 50 wood's worth, `THEIRS`, `RULE`, a bed's `owner` is -1 in a prison |
| Older saves open. Nobody in them has a loss, a feud or one of the new traits until something gives it to them | So nobody loses a village | `start()` in the new systems |
| All numbers above are Claude's choices, checked with scripted villages, not with a person | Nate asked not to be asked about feel until the structure is there | none |

### New places to find

| Change | Why | Variables affected |
|---|---|---|
| Traders, newcomers, caravans and parties coming home may tell of a new place for expeditions, at most one a season. It is a rumour on the World map, such as "a hum on cold nights", until a party has been there and learns what it is | So that expeditions don't run dry in later years. Five fixed places were the same in every game | `Country.event()`, `hear()`, `found`, `heard`, `last` (new, saved); `MOST` 4 places at a time, `QUIET` 5 days, `TELLS`; `rumours` 0.35 (new, tuning) |
| Each new place is put together by chance from seven kinds: a name, what is said of it, the land it lies in, what it holds and what may be met there. It can be searched one to three times and then leaves the map, which makes room for another | The same; and nobody has to write each one | `kinds`, `about` (new, in `data/more/country.json`), `left`, `SEARCHES`, `searched()` (new) |
| Three more things to meet on the way: bees, a broken floor and a lamp in a window | The same | `hives`, `shaft`, `lamp` in `data/more/expeditions.json` |
| `Expeditions.places()` takes `sim` and gives both the five places and the new ones | They differ from game to game | `places()`, `title()`, `rumour()` (new) |

### A world map

| Change | Why | Variables affected |
|---|---|---|
| The Village window has a World map page: the country around the village, the four settlements, the five places for expeditions, and the lands between them. It is made from the seed, so every game has its own, and it is saved with the game | Nate: "I'd also like to see a world map with other settlements and targets for expeditions" | `sim/systems/country.gd`, `data/more/country.json`, `ui/pages/country.gd` (new); `lands`, `spots` (new, saved); `SIZE` 25 by 13 cells, `PATCHES` 22, `WATER` 0.38 |
| Clicking a place says what is there, how long the way is and which lands it leads through. A button opens the Trade or Expeditions page with that place chosen, and food can be sent as a gift at once | A map to act on, and not only to look at | `choose()` (new, on both pages) |
| A trip takes two to five days, by how far the place is in this game and how slow the lands on the way are. Before, each place took the same time in every game. Food for the trip follows. People already away come home on the day they were going to | So that where things lie matters | `Country.days()` (new), `REACH` 2.5 and `PACE` 3.2 cells a day, `ROUND` 1.6, `DAYS` 2 to 5, `slow` for each land; `days` in the data now says how far away a place is put; `food_for()` takes `sim` |
| Parties, caravans and raiders show on the map while they are on the road. Raiders show once someone has seen them, and only if they come from one of the four settlements | The same | `Country.travellers()` (new) |
| Rows in the list of pages are 23 pixels high, not 24 | So that one more page fits a small screen | row height in `_page_button()` |
| Worlds from older saves get a map when they are opened | So that no game has to be started again | `Country.start()` |

### Different lands

| Change | Why | Variables affected |
|---|---|---|
| A new game is set in one of five lands: forest (the map there was before), marsh, dry hills, cold heights or a dead city. Each is made differently: pools, a river with fords, long ridges, or city blocks with streets, and its own share of trees, soil, rock, berries and ruins | Nate: "Right now its only one thing, I'd like to see multiple variants that generate differently based on biome" | `data/biomes.json` (new; every value is explained at the top of `sim/map_maker.gd`), `biome` (new, saved with the map), `RIVER`, `FORDS`, `FORD`, `BANK`, `DAMP`, `POOLS`, `STANDING` (new) |
| Lands change the rules too. The marsh has flu twice as often. In the dry hills crops more than six tiles from water grow at 0.4 of their speed until people know irrigation. The heights are 3 degrees colder. The dead city's raiders are a quarter stronger. Each land also has its likelier troubles | A land should change what the village has to do, not only its look | `degrees`, `illness`, `raiders`, `dry`, `troubles` (new, in each land), `parched()` (new) |
| The menu has a list of lands for the next new game, with what is plentiful and what is hard. "Any" leaves it to the seed, so the same seed gives the same land | So a land can be chosen | `land` (new, in `ui/windows.gd`), `chance_land()` (new) |
| Pointing at ground too dry for crops says so. Reports name the land | So the slow crops explain themselves | `_tell_tile()` |
| Older saves open as forests and don't change. The same seed still makes the same forest, if Forest is chosen | Saves must keep working | `biome` starts as `forest` |

### Comfort and rising expectations

| Change | Why | Variables affected |
|---|---|---|
| Every room has a comfort from 0 to 100: its type (25), a floor (15), space (15), warmth (15), clean floors (10) and something cosy (20). Pointing at a room shows it, and what would help most | Nate: "I'd also like for the characters to get comfortable, and as the wealth of the colony increases, they'll expect better rooms and facilities" | `sim/systems/comfort.gd`, `data/more/comfort.json` (new), `parts()`, `rooms` (new: the comfort of each room) |
| Everyone gets used to how they live: 60% from the room they sleep in, 25% from the best room with a table, 15% from how many kinds of workplace there are | The same | `has`, `SHARES`, `SETTLES` (new) |
| The colony has a wealth: its stores, gear and buildings, at traders' values. At 800, 2,000, 4,000 and 8,000 people expect more: 30, 45, 60 and 75 comfort. The Chronicle says so. They notice slowly, and make do sooner when it falls | The same; a good harvest should change nothing, and a disaster shouldn't bring grumbling on top | `wealth()`, `felt`, `step`, `RICHER`, `POORER`, `KEEPS`, `HOPES`, `MAKES_DO` (new); `expect_wealth` (new, tuning) |
| Living better than they expect gives up to +5 mood, and worse takes up to 12, growing over ten days. It hurts less the lower their mood already is, and not at all below 15, so it never breaks anyone. People come to expect what they are used to, and those who sleep anywhere expect less | The same | `expects`, `short`, `BEST`, `WORST`, `TIRES`, `WORRIED`, `SETTLED`, `USED_TO`, `EASY` (new); `comfort_mood` (new, tuning) |
| Rug (3 hides) and armchair (12 wood, 2 cloth) make any room more comfortable | Something to spend wealth on | `cosy` (new, on a building) |
| A person's Thoughts tab says what comfort they have, expect and would like. The Rooms page says it for everyone, and a warning appears when people have long fallen short | So the player can act on it | `wish()`, `common_wish()`, `GRUMBLE` (new) |

### Rooms

| Change | Why | Variables affected |
|---|---|---|
| A closed room becomes a bedroom, barracks, dining room, kitchen, workshop, study or storeroom from the furniture in it. Nobody marks it out | Nate asked for "areas that become certain types of rooms when furniture is placed in them, like a kitchen, dining room, bedroom, barracks etc." | `sim/systems/rooms.gd`, `data/more/rooms.json` (new), `types` (new: the type of each room) |
| Sleeping in a bedroom gives +7 mood, not +4. Eating in a dining room gives +6, not +3. Cooking, making and studying go 25% faster in a kitchen, workshop and study. Food spoils at 0.8 of its speed in a kitchen and 0.6 in a storeroom. People whose bed is in a barracks land blows 15% more often | The same: each type should be worth building | `sleep`, `eat`, `pace`, `spoils`, `hit` (new, in each type) |
| Fires, stoves and shelves can stand in any room. Furniture for two types makes a mixed room, which gives nothing extra and takes nothing away | A bedroom needs a fire in winter, and the first cabin of an older game must not get worse | `side`, `least`, `most` (new, in each type), `MIXED` |
| Pointing at a room says what it is and what that gives. The Village window has a Rooms page with every type | So the types can be found without reading this | `title()`, `about()` (new) |
| Someone eating remembers which table | To know which room they ate in | step `eat` now holds the table's ID, not true |

### A new layout for the Village window

| Change | Why | Variables affected |
|---|---|---|
| The pages are in a list down the left side, in four groups: People, Village, Beyond and The god. The open page is on the right, and taller on a large screen | Nate: "So many different sub systems, it may need to be laid out differently" | `AREAS` (new, in `ui/windows.gd`), `AREA` (new, on every page) |
| Beside each page's name is how it stands, such as "Approval 84" or "2 asking". It is orange with a ! when the page needs the player | The same: one look shows where to go, without opening every page | `status()` (new, on every page), `notes` in `_fill_village()` |
| Clicking a warning at the left of the screen opens the page it is about. Warnings without a page are still plain text | The warnings said (V), but not which of the pages to look at | `page_asked` (new signal), `open_page()` (new) |
| The window no longer covers the speed buttons | Seen while drawing this | `high` in `_fill_village()`, screen height less 158 pixels, 420 to 760 |

### A Gear tab on colonists' cards

| Change | Why | Variables affected |
|---|---|---|
| A sixth tab, Gear, shows a colonist's weapon and coat with a picture, how much of its life is left and what it does, and what is in their hands. An empty place says why: too young, about to fetch one, or none in store. The two gear lines on the Work tab moved here | Nate: "Let's add a new gear tab to our character cards" | `TABS` (one more key, `gear`), `_tab_gear()`, `_item_line()` (new); `Craft.person_lines()` is gone |

### Trade with other settlements

| Change | Why | Variables affected |
|---|---|---|
| The visiting trader and the village can now agree on any bargain: choose what to buy and what to pay with, as many pieces as you like, until what you offer covers what they ask. "Fill in the payment" does the sums. The four fixed deals are gone | Nate: "maybe trade with other settlements?" The old deals could only be taken or left | `sim/systems/trade.gd` (new), `buy`, `sell`, `pack`, `KINDS` 4; `deals`, `DEALS`, `DEAL_THANKS` (gone) |
| Caravans: one to three people take goods to one of four settlements, two to four days there and back, and bring home what was agreed. Each carries 60 pieces. They may be robbed of a third on the road, less often with more people and weapons | The same: until now the village could only wait for someone to come | `caravan`, `PARTY`, `CARRY` 60 pieces, `ROBBED` 0.34, tuning `robbers` 0.3 |
| Every settlement has goods of its own that run out and are made again each season. It pays full worth for a few things it wants, half as much again for the one it is short of this season, and half for the rest. Friends ask less, and so does anyone facing a good speaker | So that trade is worth planning | `stock`, `short`, `PAYS`, `SPEECH` 0.02, `THANKS` 0.06, `VISIT` 1.25 |
| Two things the village can't make: honey, food that never spoils, and old-world tools, which make one person per set 15% faster while they are in store. One thing to make only to sell: carvings | Something to trade for, and something to trade with | items `honey`, `tools`, `carving`; `TOOLS` 0.15 |
| The Trade page takes the place of Outside, with the settlements, what they think of the village, gifts, the trader and caravans | Nate hadn't noticed that there was trade | `ui/pages/trade.gd` (new), `AREA`, `status()` |
| A game saved while a trader was visiting opens without the trader | Traders are kept in a new place | `sim.state.trade` (new); `due`, `trader`, `until` and `deals` left `sim.state.factions` |

### Fixes from Nate's play

| Change | Why | Variables affected |
|---|---|---|
| Whatever is selected is filled with gold in a thick edge, the same on every screen: research, laws, expeditions, the tithe, tool groups, Remove and Clear, the pages of the Village window, open windows, Follow and Pin | Nate: "When you select a research target, it has no feedback … Quite a few options have this issue" | `Look.choice()`, `_commands`, `_opens` (new) |
| Pages of the Village window show a choice at once. They used to wait until the mouse left the page | The same; this was the cause | `_again` (new) |
| Cancel order buttons for each squad, under Orders and on the Squads page, and for one person on their card. Whoever was working goes back to work, and whoever was called up stays called up | Nate: "Will need a cancel order button" | `sent` (new, on a person), order `cancel_order` |
| The Orders group keeps itself up to date while it is open | A squad that had been sent off still said Call up | `_orders` (new) |
| No words over people's heads. Two people talking share a wordless bubble that goes back and forth, and singers have a note. What anyone says is in the Chronicle, which can show or hide talk | Nate: "Just put a indistinct speech bubble when two people are speaking and only record what they say in the chronicle" | `Sim.talk`, `TALK` 400 lines, `say_to`, `say_new`, `_chronicle` (new) |
| What you read about the ground follows the mouse, so there is no need to click, and it sits 24 pixels clear of the row of colonists, however tall that is. It hides while a card is open in the same corner. Buildings are told about the same way, and clicking one still opens its panel with buttons | Nate: "The info thing is too close to the bottom bar … needs to update on mouse over, not on click" | `GROUND_GAP` 24 pixels, `_ground`, `_ground_tile` (new) |

### Building the browser version

| Change | Why | Variables affected |
|---|---|---|
| A newer push stops the older build of the same branch | Two merges a minute apart: the older build finished last and put the older game back on the live page | `concurrency` (new, in `web.yml`) |

### A god too big for the village (Milestone 3)

| Change | Why | Variables affected |
|---|---|---|
| A horse-sized god is three tiles wide and a house-sized one five. It can't use doors or narrow gaps, keeps out of rooms, and uses whatever lies outdoors within reach of a place it fits. People feed and sit with it at its side | The plan: "Room to move". Nate asked to keep moving through it | `sim/systems/giant.gd` (new), `WIDTHS`, `REACH` 1.5 tiles, `can_get()`, `spot_by()`, `wide()`, `find_wide_path()` (new; `find_big_path()` and `BIG_WIDTH` are gone) |
| Select it, or pick something to build, and ground it doesn't fit on turns red | The same: the player should see where it can go | `covers()` (new) |
| When it is shut in, or badly wants food or its caretaker and can't get there, a warning says so and it whines for half a day. Then it pushes through whatever is weakest on the way: walls, doors and trees, never rock or water. Broken walls are planned again. It can be praised or scolded for it like anything else | The same | `want`, `PATIENCE` 0.5 days, `PEN` 60 tiles, `HUNGRY` 0.3, `LONELY` 0.1, `MIGHT`, `TREE` 5 seconds, action `barge` (new) |
| It breaks nothing for two days after it grows, or after an older game with a big god is opened | The plan: old games get time to prepare | `mild_until`, `MILD` 2 days (new) |
| The hand can feed a big god from any store, and its fur keeps it warmer the bigger it is | It can't come in to eat or to lie by a fire indoors | `hand_food()` (new), `FUR` counts once more for each size |
| Its panel has three pages: Hand, Body and Learned. It had grown taller than a small window | Nate's rule that menus fit; found while drawing this | `GOD_PAGES`, `_god_page` (new; `_story_open` is gone) |
| Faith and ichor are under More. In a small window they pushed the More button off the screen | The same | `_more_button` (new) |
| The stand-in for testing roads is gone from the tuning panel | The god itself is that size now | `big`, `BIG_SPEED` (gone) |
| Three new zones for it. A **den** calms it, keeps it warm and is where it sleeps instead of on a field. A **feeding ground** is stocked by hand, so it comes there to eat. A **play space** is where it works off energy. Each needs more tiles the bigger it is, and its panel says whether they are big enough | The plan: "Den, feeding ground, play space" | `sim/systems/den.gd` (new), `ROOM` tiles 4/16/36, 2/6/12 and 9/25/49, `SPARE` 4 days, `SNUG` 8 degrees (new) |
| It is strong. By itself it carries marked trees (one, or three when house-sized) and any tree when wood is short, and ploughs fields, which then ripen half as fast again. Point it at a gap and it lies there, and nobody gets past. Raiders go for a house-sized god first. Its panel counts what it brought and what it ate | The plan: "Strength" | `sim/systems/strength.gd` (new), `TREES`, `WOODPILE` 120 and 320 wood, `ROAMS` 40 tiles, `FASTER` 1.5, `WATCH` 0.5 days, `BITE` (new) |
| It has accidents and a temper. A happy tail knocks over what stands near. Hungry, lonely, bored, frightened, sore or shut in, it grows angry, warns with a growl, and then smashes what is nearest. Hold and stroke it to talk it down. That, and scolding afterwards, teaches it self-control. Neither kills anyone | The plan: "Accidents, tantrums, self-control" | `sim/systems/temper.gd` (new), `god_clumsy` 0.03, `god_anger` 1 (new, tuning), `control`, `anger`, `rage_at`, `broke` (new) |
| Fences: one wood each, they stop people and animals but not the cold | Something cheap to mark out its grounds, and to break | building `fence` (new) |
| Grooming a horse-sized god takes two people at once, and a house-sized one three and a ladder. They see to its wounds too. Left alone its coat mats, sores come and it gets angry sooner | The plan: "Care crews" | `sim/systems/groom.gd`, `CREW`, `MATS` 0.25 a day, `SORES` 0.3 a day, item `ladder` (new) |
| People caught in a storm keep warm against its side, and it lies still for them | The plan: "Shelter in a storm" | `sim/systems/shelter.gd`, `SIDE` 21 and 30 degrees, `SEEKS` 0.45 (new) |
| A lesson it has learned deeply enough becomes a vow, always or never, up to three, listed on the Learned page. A vow gives way when it is starving or in danger, and ends if you teach it otherwise | The plan: "Vows" | `sim/systems/vows.gd`, `DEEP` 0.85, `BREAKS` 0.45, `LESSONS` 5 (new) |
| Newcomers keep coming until 45 people live here, in groups of up to four. Births can take it to 50 and past. Fifty more names wait for when the first fifty are used up | The plan: "Up to 50 people". Newcomers used to stop at 32 | `FULL` 45 (was 32), `ROOMY` 30 (was 18), `MOST` 4 (was 3), `more_names` (new) |
| The god becomes house-sized with 24 people, not 35 | Scripted villages have about 29 people by the seventh year, so few would ever have seen it | `people` 24 (was 35) in `sizes` |

### Food and the god's first growth

| Change | Why | Variables affected |
|---|---|---|
| A field tires. Each harvest makes crops there grow a tenth slower, up to 60%, and the soil gets that back at 4% a day while nothing is planted on it. Pointing at it says how tired it is, and spring brings a warning when the fields are tired on average by 30% | Food piled up from the fourth year, as the same fields fed everyone for ever | `soil_tires` 0.1 (new, tuning), `tired`, `TIRED_MOST` 0.6, `RESTS` 0.04 a day (new) |
| Bushes take 6 days to fruit again, not 4, and can be tuned | The same | `bush_days` 6 days (new, tuning) |
| The god ages three years in each year of the colony, not one, and its body becomes horse-sized with 12 people, not 20. House-sized still takes age 10 and 35 people, and becoming a village still takes 20 | It first grew after about six hours of play. It now does so around the third or fourth year | `god_age_rate` 3 (was 1), `people` 12 (was 20) in `sizes` |

### The basic structure: shared by all systems

| Change | Why | Variables affected |
|---|---|---|
| Each new system has three files of its own: `sim/systems/NAME.gd` for rules, `data/more/NAME.json` for content and `ui/pages/NAME.gd` for a page in the new Village window (V). `sim/systems.gd` lists the functions a system may have | So several threads can build at once without changing the same files | `SYSTEMS`, `more` (new, in Data, Person and Building); `state` (new) |
| People can join, go away for a while and leave for good | For migrants and expeditions | `away`, `gone` (new) |
| The row of colonists scrolls sideways instead of stopping at ten | More people are coming | `_people_scroll` (new) |
| Items and buildings can carry their own small picture in the data files | To add things without redrawing the picture sheet | `PAINT`, `EXTRA`, `painted` (new) |
| A colonist's card has their picture, five tabs (Work, Thoughts, Relationships, History, Health), a strip that always shows their health, and one large area for the open tab. Long tabs scroll | Nate's sketch | `TABS`, `TONES`, `CARD_BODY`, `_tab`, `_card_key`, `_card_strip`, `_card_body`, `_dead_shown` (new) |
| What you read about a piece of ground is plain see-through text in the same corner, with no panel and no × button, and clicks go through it. Click elsewhere to see another tile. Buildings keep their panel, as it has buttons | Nate asked for it | `_close` (new) |
| More places where a system can join in: every tick, the weather, spoiling, growing, when people go to eat, which jobs they may do, the hatchling's and a building's panels, counts in the top bar, and what must be studied before something can be planned | The village and god threads asked for them | `_counts` (new); `help` (new, in `grow()`); an item or building may have `idea` |
| Animals and strangers are creatures: they walk and get hurt as people do, but don't live here | Hunting now, wolves and raiders next | `creatures`, `kind`, `party` (new) |

### The basic structure: survival

| Change | Why | Variables affected |
|---|---|---|
| Wounds: a part is hurt, bleeds, heals, may go bad and may leave a scar. A hurt leg slows walking and a hurt hand slows work. Work now causes a few accidents | Fighting needs them, and so do bandages | `wounds`, `scars`, `accident_rate`, `bleed_harm`, `heal_per_day`, `infection_rate` (new); `condition` now also falls from bleeding |
| People treat each other, carry those who collapse to a bed and feed them there. The new Treat job turns this off for someone | The same | `fallen`, `COLLAPSE`, `GET_UP`, `BED_WOUNDS`, `BED_HEALTH`, `PLAIN_CARE`, `ALONE` (new) |
| Flu comes in autumn and winter and spreads between people near each other. Rest and care shorten it | One illness, from the design document | `illness`, `immune_until`, `flu_rate` (new) |
| A fifth lesson for the egg, First injury | From the design document. The first accident always comes on the second day and is small | `lessons`, `wake` rises by a fifth for each lesson |
| Trees seed new ones slowly | In bot games, wood ran out for good and everyone froze in the third winter | `tree_reseed` (new, 0.01 a day) |
| Crafting: a workbench makes spears, coats and bandages. You say how many of each to keep on the new Crafting page of the Village window (V); nothing is made until you do | Nate: the colony "should need to craft items" | `keep` (in `state.craft`), `make`, `or`, `makes`, `work` (new, in the item data) |
| People pick up a weapon and a coat by themselves. A coat halves how fast the cold bites and softens blows. Both wear out | So making them never ends | `gear`, `wear_rate`, `COAT_KEEPS`, `SHABBY`, `soften`, `wears` (new) |
| Deer live in the woods. People with a spear hunt them, one hunter at a time, while there are fewer hides than you ask to keep. Meat is food and can be cooked | Hides are for coats | `deer`, `HUNT_REACH`, `STARTLED`, `hide`, `meat` (new) |
| Bandages stop bleeding at once and keep wounds cleaner. Ruins give a piece of cloth when salvaged | A use for cloth, and a reason to prepare for a fight | `BANDAGE_CARE`, `bandage`, `cloth` (new) |
| Crafting and hunting come before farming in the order of jobs | In bot games nobody ever got round to them, as there is always something to farm | `before` (new, in the job data) |
| Blows: a chance to hit, a size, a reach and a pause, by weapon | The first piece of fighting, needed for hunting | `strike_at`, `FISTS`, `SHOCK`, `hit`, `harm`, `reach`, `pause` (new) |
| Ten skills from 0 to 20, with one or two passions each. A person's past and age set where they start. They rise with work and fade when unused, and skilled people work faster. They show on the Work tab, on a Skills page in the Village window and in the hints of the Work window | From the design document; it also makes a death cost more | `skills`, `passions`, `skill_rate` (0.5 levels a minute), `skill_fade` (0.05 a day), `TOP`, `PLAIN`, `PACE`, `KEPT`, `MASTERIES` (new) |
| Good crafters make spears and coats that last longer, good healers leave fewer infections, and good fighters hit more often | So that who does a job matters | `PLAIN_WORK`, `SKILL_WORK`, `SKILL_CARE`, `PRACTICE` (new); a stack of gear uses `fresh` for the life left in it |
| The dead leave their spear and coat for others | They were lost before | `gear` |
| Wolves come every autumn and winter, after howling the evening before. They go for food left outdoors, the hatchling and anyone alone, don't open doors, and leave when hurt, full or bored. Two come in the first year, and one more each year | Nate: the colony "needs to be beset by outside challenges" | `wolves` (tuning), `hostile`, `beast`, `FULL`, `BITE`, `BITE_TIME`, `PROWL`, `DUSK`, `BEATEN` (new) |
| Three squads. Put people in them on the Squads page of the Village window or the Work tab of their card. Under Orders (O), send a squad to a tile or at an enemy, or call it up and stand it down. Someone called up can also be sent with a right-click | From the design document | `squad`, `drafted`, `post`, `foe`, `COUNT` (new); tools may have `now` |
| People nobody called up fight back if armed and well, and otherwise get indoors | So that a fight isn't lost while you look elsewhere | `NOTICE`, `WAKES`, `SHAKEN`, `CHASE`, `BUSY` (new) |
| The hatchling decides for itself to fight, stand over someone it loves or run, by its temper and what you praised. It can be hurt and treated, but it can't die yet | From the design document | `fight`, `guard`, `flee` (new actions); `condition` and `safety` fall when it is hit |
| The game drops to normal speed when an attack begins. After an attack that kills, the next pack stays away for a season | So a fight is seen, and a bad one doesn't end the game | `alarm`, `mercy` (a day), `howled` (new, in `state.squads`) |
| Raiders come from the second spring, about once a season. A group wants food, gear or the hatchling, breaks doors and walls in its way, and leaves with what it came for or once a third of it is down. Sometimes one thief comes at night instead. Three come the first time, more to a larger, older and richer village | Nate: the colony "needs to be beset by outside challenges … and fight to survive" | `raids` (0.9 a season), `raid_strength` (new, tuning); `LOSSES`, `STAY`, `SEEN`, `SEEN_FAR`, `TURNS`, `LOAD`, `BLED`, `THIEVES`, `holds` (new) |
| Raiders are seen a few hours before they arrive, or a day before with the new watchtower | From the design document: every attack is seen coming | `watchtower` (new building) |
| Spikes hurt enemies who step on them, bows strike from eight tiles away, and forged spears bite deeper and last longer. Stone walls hold two and a half times as long as wooden ones. Herbs make treatment better. Bows, spikes, watchtower, forged spears and herbs will each need an idea from Research | From the design document | `spikes`, `bow`, `forged_spear`, `HERBS` (new); `idea` |
| What raiders break is planned again by itself, and the fallen leave cloth, scrap and sometimes their weapon | So a lost fight costs work but not clicks | `more.raids` on a building holds its damage |
| A worrier fells one unmarked tree every three days, not one each evening. A village left alone after its first year now freezes in its second winter; it used to last four or five years on the worrier's wood | Nate: "after a year, the colony is basically self sufficient and needs no further intervention" | `FELL_REST` (new) 3 days |
| Warnings when there is less than two days of wood, or in autumn less than six, counting the trees already marked | So that the cold never comes without notice | `WINTER_WOOD` (new) 6 days |
| Raiders carry off twice as much, look for a full load instead of the nearest scrap, and one more comes each year | They used to leave with six berries | `LOAD` 10 to 20; growth in `strength()` 0.7 to 1 a year |
| In the cold, a broken wall or door is mended before anything else | In test games people froze beside the hole after a wall fell | `MEND_BELOW` (new) 8 degrees; `more.mend` on a plan |
| Crops take longer to ripen, and raids grow faster with the number of people | Test villages piled up a thousand turnips and hardly lost anyone late on | `crop_days` 2.2 to 3; one more raider for every 3 people above 8, not 4 |
| Newcomers keep coming until 32 people live here, and as often as ever up to 18. The scripted player takes them in up to 24 and builds a second and a third cabin | The god's first growth and the Village stage need 20 people, but nobody new came to a village of 20 | `FULL` 20 to 32, `ROOMY` 12 to 18 people; `Bot.annexes`, `Bot.annex()` (new) |
| A warning when nobody can get to a fire or a bed | A test village walled up its own cabin door, and everyone froze with 300 wood in store | none |
| The scripted player marks more bushes when food is short, adds fields as the village grows and asks for more meals. Played by it, twelve test villages of twelve are alive after seven years, with 19 to 24 people and 4 to 13 deaths each, and the god has grown once in all of them. Left alone after one, two or three years, eleven of twelve froze in the next winter or the one after | Checks that a well-run village survives | `Bot.open_tile()`, `Bot.soil()` (new) |
| Fixed: a wake stopped with an error when a friend remembered the hatching with the dead | Found by the village thread in bot games | none |
| A Marked person learns skills more slowly | The price of a miracle, from the design document; asked for by the god thread | `Miracles.learns` |
| The open group of tools is wider, so all buildings fit without covering the lessons | The build list has grown | `TOOLS_WIDTH` 440 to 740 |
| A song sung only by loners no longer stops the game | Found by the village thread | none |
| The scripted player gives its opening orders once per game, even when a test plays in steps. It used to build a new cabin at each step and run out of wood | Earlier balance figures from stepped games were too harsh | `Bot.day` |

### The basic structure: village and world

| Change | Why | Variables affected |
|---|---|---|
| Newcomers: one to three people ask to stay, most seasons from the second spring but never in winter. The Village window shows their traits and past, and the player answers the whole group within two days. Fewer come as the village nears 20 | To replace the dead and fill the walls, from the design document | `state.migrants` (`due`, `group`, `until`, `why`), `newcomer_rate`, `FULL`, `ROOMY`, `WAIT`, `MOST`, `FAMILY`, `EDGE` (new) |
| Research: a desk, a Study job and eight ideas, one at a time, chosen in the Village window. Irrigation, smoked food and brick walls work now; the other five open things in crafting, fighting and treatment | From the design document | `state.research` (`idea`, `done`, `known`), `study_work`, `SITTING`, `WATERED`, `SMOKED` (new) |
| Government: the adults choose a leader each spring, and the player can appoint another at a cost. Three laws cover food, hours and wrongdoing. Approval follows mood, laws, hunger and the leader's speech; below 25, someone leaves each season | From the design document | `state.government` (`leader`, `favourite`, `laws`, `approval`, `short`, `accused`), `confined`, `struck` (new) |
| People who can't stand each other sometimes come to blows | So that the law on wrongdoing has something to judge | `HATES`, `BLOW` (new) |
| Ten random events, good and bad, about one a season | From the design document | `state.happenings` (`due`, `last`, `weather`, `blight`), `event_rate` (new) |
| One trouble a year from the second year, announced a season ahead: a long winter, a dry summer, a blight or rats | So a village can't run itself | `trouble`, `before`, `DRY`, `SPREADS`, `RAT_DAYS`, `RATS_EAT`, `LONG_WINTER` (new) |
| Four factions, each with a view of the village that moves with what it remembers. A trader comes most seasons, food can be sent as a gift, and a faction below -50 raids | From the design document | `state.factions` (`relations`, `due`, `trader`, `until`, `deals`, `gifts`), `trader_rate` (new) |
| Expeditions: two to four people take food to one of five places and come back days later, after one written choice | From the design document | `state.expeditions` (`trip`, `visited`), `PARTY`, `HOME`, `FOOD`, `SKILL` (new) |
| People grow older, form couples, have children and die of old age. Children help from 6 and are adults at 16 | From the design document | `age_years` now changes; `more.families` (`partner`, `due`, `with`, `part`, `size`), `courtship_rate`, `birth_rate`, `ageing` (new) |

### The basic structure: the god

| Change | Why | Variables affected |
|---|---|---|
| Worship: a shrine to build, and a Worship job that takes everyone there once a day. Only people who are still their own make faith, scaled by their share of the village. The first shrine opens with enough for one Mend | Miracles will spend faith | `state.worship` (faith, ichor, opened, today, yesterday), `more.worship` (devotion, day), `faith_rate`, `faith_cap`, `first_faith`, `FREE`, `VISIT`, `DRIFT`, `GRANTED` (new) |
| One visit makes up to 0.5 faith, not the 0.2 in the design document | That number was for 50 people. Eight would have needed two years for one Mend; bot games now make about 30 a year | `faith_rate` |
| A well-fed god leaves ichor at the shrine, half a point a day | Miracles will spend ichor, so its meals compete with the village's | `ichor_per_day`, `ichor_cap`, `first_ichor`, `FED` (new) |
| Belief: each person decides what the god is (Guardian, Devourer, Healer or Judge) from what they see it do, and talk spreads it. Their card's Thoughts tab quotes them | The mystery from the design document: what people believe, the god becomes. The game never says so | `more.belief` (scores, holds), `HOLDS`, `SWAY`, `FORGETS`, `TALK` (new) |
| Each season someone carves the shrine's idol again to look like the belief that leads. The Village window has an Idol page | So belief can be seen without being explained | `state.belief` (idol, carver, words, history), `LEADS` (new) |
| A belief that leads for a year changes the god over the next: its looks now, its body for good once it grows. The change fades if the belief stops leading | From the design document | `state.belief` (lead, days, turning, change, fixed), `belief_days`, `SHOWS`, `RELEARN`, `POWER` (new) |
| Eight miracles that spend faith and ichor. Mend, Cleanse, Calm and Dream are buttons on a person's card; Rain, Quicken, Fire and Shield are in the Orders menu. The Village window has a Miracles page | What worship is for | `state.miracles` (areas, bright, meals, cast), `REACH`, `MENDED`, `BURN`, `RAIN_GROWS`, `MISREAD`, `miracle_cost` (new) |
| Prices rise by up to half when the god doesn't trust you, and fall by up to a quarter for the miracle that suits what it has become | From the design document | `DISTRUST` (new); `POWER` now takes effect |
| People awake with little devotion refuse to be touched. You can do it anyway, and they remember it for a year. Nobody who has passed out can refuse | The same | `WILLING`, `DYING_WILLING`, `FORCED`, `SAVED` (new); `god_opinion` and `devotion` also change |
| The Mark: how much of the god is in someone, 0 to 99. At 25, 50 and 75 it changes what they can do and takes one trait, relationship or memory for good. The button lists what is at risk | The price of saving people | `more.miracles` (mark, lost, fears), `TOP`, `LEVEL_HEALS`, `BONDS_FADE`, `BOUND_MOOD`, `DEAR`, `miracle_mark` (new) |
| People who see Fire may fear the god for good | From the design document | `FEAR`, `FEAR_REACH` (new) |
| Miracles speak for beliefs: mending for a Healer, fire for a Devourer | So that the player's miracles shape the god | none |
| Rule: one number from evil (-100) to good (100). Saving someone who was dying raises it, forcing a miracle on someone lowers it, and people's mood follows it a little. The Village window has a Rule page | From the design document. Other systems will move it too | `state.deeds` (rule, why), `KNOWN`, `PRIDE` (new) |
| Six dark acts: take an organ, feed someone to the god, sacrifice, draw the god's blood, a blood tithe, and eating the dead. They are hidden until you tick a box on the Rule page. Children can never be chosen or made to do them, and the tuning panel can take each act out of the game | Each fixes a real problem fast, which is the temptation | `ADULT`, `FEED_ICHOR`, `SACRIFICE_FAITH`, `BLOOD_ICHOR`, `GRAVE_MEAT`, `allow_harvest` and five more like it (new) |
| Colonists carry the acts out. Whoever is most willing does it, and if nobody is, nobody does | The same | `OBEYS`, `open` (new) |
| Dread keeps witnesses quiet. One grievance comes out each season even so, and all of them when it runs out. Within ten days one named person stops worshipping or leaves | The bill comes later, through people you know | `dread`, `grudges`, `turns`, `quiet_until`, `dread_fades`, `DREAD_EACH`, `TURNS` (new) |
| The god learns from each act. One that has been fed a person may bite someone when it is starving, and one that has been cut can never trust you quite as much again | From the design document | `taste`, `bite_at`, `trust_cap`, `BLOOD_CAP` (new); `habits`, `temper` and `trust` also change |
| Missions: up to three things to set out to do, on a Missions page in the Village window. Someone prays for the life of a person they love, the Husbandry wants a vial of the god's blood, the god wants to see past the edge of the map, and the mystery has a trail to follow | Reasons to explore, pray and trade | `state.missions` (open, next, trips), `MOST`, `PLEAD`, `VIAL`, `mission_gap` (new) |
| Ignoring a mission costs something: a prayer for a life can turn someone Godbitter for good, the Husbandry goes behind your back, the god goes off alone, or the trail goes cold | From the design document | `more.missions` (bitter), `cold` (new); `trust`, `ichor` and `god_opinion` also change |
| The mystery has five clues in order: the egg, the idol, the change, the murals and the records. The last two need someone to travel for days. The fifth is the truth, and the Idol page then shows how belief works | From the design document. In bot games it takes a little over three years | `clues`, `truth`, `HURT` (new) |
| The god gets older, and its body grows once enough people live here: horse-sized at 6 with 20 people, house-sized at 10 with 35. It is drawn larger, eats more, makes more ichor and learns more slowly. A belief that shows when it grows becomes permanent | From the design document | `state.growing` (size, lived), `SCALES`, `APPETITES`, `PORTION_A_YEAR`, `GREED`, `god_age_rate` (new); food given to the god is divided by its appetite |
| From age 6 the god heals someone near it now and then, by itself. It never does so against their will or into a new level of the Mark | The same | `mend_at`, `MENDS_AT`, `MENDS_MARK`, `MENDS_REST`, `MENDS_COST` (new) |
| Hearth can become Village when you choose, with 20 people, a shrine and a god aged 6. Everyone then puts the work they love first, and takes direct orders only in an emergency. The Village window has a Growth page | The second of the four stages | `stage`, `village_people`, `FESTIVAL` (new); `priorities` also change |
| Children born here start with a quarter of their parents' average Mark | From the design document. It waited for families to exist | `more.miracles` (mark) |
| The browser version stores its autosave sooner: it no longer keeps shader files, which browsers can't use | Before each save the browser lists every stored file, one per frame when it is slow. 29 of 32 were shader files, so a reload soon after midnight could lose the day | `shader_cache/enabled.web`, `SAVE_WAIT` (new) |
| Trust no longer drains away. The first kind touch of a day adds 5 points of 100, one missed day costs nothing, and longer neglect costs 2 a day and stops at 35. Asking to play costs trust only if nobody touched it that day | A playtest game lost 4 points for every day without the hand and gained 1 for a stroke, so 72 strokes in 38 days still ended at 23 | `FIRST_TOUCH`, `FIRST`, `NEGLECT`, `God.alone` (new); `God.trust` |
| The hatchling's panel gives its trust as a number, what changed it today and yesterday, and what would raise it now | Nothing in the game said why trust changed | `God.trust_why`, `God.trust_before` (new) |

### Before the basic structure

| Change | Why | Variables affected |
|---|---|---|
| Browser version, tested, built, played in Chrome and published by GitHub on every change to `main` | To play without installing Godot | none |
| In a browser, reports also download as a zip, and the menu has no Quit button | A web page can't open folders or close itself | none |
| Fixed: the build highlight, names, stack counts, speech and walking lines were drawn in the wrong place unless the window was exactly 1280 by 720 | Nate's first playtest: the highlighted square was not where things got built. The window's stretch was applied twice | none |
| Seasons last five days instead of two, so a year is 20 days. A day is as long as before | Nate's playtest: after three years, no names had stuck, and the year felt short | `DAYS_PER_SEASON` (new, 5), `DAYS_PER_YEAR` 8 to 20, `year_minutes` start 20 to 50, limits 12.5 to 150 |
| The winter storm comes between a day and a half and three days into winter, and the egg needs warmth over the same share of the longer winter | To fit the longer winter | `storm_start`, `winter_warmth` |
| Saves from the shorter year still open, at the same season and day of the season | To keep games already started | `SAVE_VERSION` 1 to 2 |
| Fixed: a loaded game could go differently from the one that was saved, because a tie between two equally near tiles depended on the order they were marked in | Found by the save test. It could also make a report replay differently | none |
| Fixed: the music notes in songs and the tick on finished lessons showed as boxes in a browser. Added `fonts/symbols.ttf` with just those two | Nate's playtest | none |
| An obituary stays up until closed, and the first death on screen slows the game to normal speed once | Nate's playtest: no names were remembered. The egg's message used to cover the death | none |
| Speech stays up as long at 3× and 6× as at normal speed | At 6× it lasted under a second | none |
| Founders arrive knowing each other, with one brother and sister among them, and each has their own words for cold, hunger and tiredness | So they are people, not strangers | `opinion` starts at 10, or 60 for family; `kin`, `urgent`, `FELLOW_OPINION`, `KIN_OPINION` (new) |
| Wakes: on the next calm evening up to four people gather, the closest friend says one true thing, and all sing. Going halves their grief | From the design document | `mourned`, `eulogy`, `wake_song_at`, `MOURNERS` (new); grief in `memories` |
| Up to three people can be pinned: first in the list, and their news stays up until closed. "Their story" lists the last eight things that happened to someone | From the design document | `pinned`, `MAX_PINS` (new) |
| Clicking a grave shows the obituary, the friend's words and their story. Fixed: it offered "Take it down", which did nothing | From the design document | none |
| Every new game makes eight new people from its seed: name, look, age, past, two traits, one pair of family and one pair who dislike each other. Names start with different letters. The eight written founders are gone; older saves keep theirs, without traits | Nate's playtest: nothing people did was interesting, and colonists should be generated | `traits`, `trait_at`, `TRAITS`, `TRAIT_LIMIT`, `CLASHES`, `TRIES`, `RIVAL_OPINION` (-30) (new); the "traits" random stream |
| Ten traits that change what people do: hoarder, wanderer, sleeps anywhere, night owl, loner, storyteller, worrier, generous, egg-drawn and hot-tempered. Each helps, causes trouble and says why. Hunger, cold, tiredness and direct orders come first | From the design document | `keeper` (new, on items), `VIGIL_CHANCE`, `WOOD_DAYS`, `ELBOW`, `ROAM`, `SHARE_REACH`, `MORNING_PACE`, `EARSHOT`, `HOARD`, `HOARD_SPOILS`, `FAMINE` (new) |
| Hidden food doesn't count as store, keeps four times as long, and goes back to everyone when someone is starving or its keeper dies | So that no trait can kill | `keeper`, `FAMINE` |
| Fixed: people shut in by a wall before its door was built took a wall down and nobody put it back, which left a cabin open in winter | Found by playing twenty different games: in one, all eight froze beside a full woodpile | `rebuild` (new, on buildings) |
| Relationships: being wronged costs 10 opinion points and being helped adds 10, for a season. Below -20 two people sit apart and argue; above 40 they bring each other food and fetch each other out of the cold. Living through a storm or a death together softens bad feeling | From the design document | `ties`, `help_at`, `SOUR`, `FOND`, `REPEATS`, `AGAIN`, `FRIEND_HUNGRY`, `FRIEND_COLD`, `SHARED_DANGER`, `APART` (new); `data/ties.json` |
| Talking and singing alone now bring people only so close | Everyone used to end up equally fond of everyone | `TALK_LIMIT` (new, 15), `opinion` |
| People talk about what others did to them, and the person panel shows their three strongest ties with the reason | So the player hears who did what | `GOSSIP_CHANCE` (new), `ties` |
| Fixed: two people who chose a seat at the same moment could sit on the same tile | Found by a test | none |
| The egg hatches at the first dawn after a winter it was kept warm through, else at the first later dawn when it is warm. It follows whoever sat with it most. A new game can start with it hatched | Milestone 2 in the design document | `god`, `sitters`, `born`, `caretaker` (new); the "god" random stream; `sim/god.gd` |
| The hatchling lives by the colony's rules: it eats from the stores, sleeps where it likes, and chooses among 24 actions by need, habit, temperament and chance. Its thought bubble gives the main reason | From the design document | `play`, `safety`, `temper`, `doing`, `act_at`, `god_play_per_day` (1.1), `god_company_per_day` (1.4), `god_calm_per_day` (4), `HABIT_WEIGHT`, `CHANCE`, `LEAST`, `STARVING`, `FUR` (new); `data/god.json` |
| The hand: stroke, slap, feed, hold, point and throw a stick. Praise and scolding teach it about one deed each, and its panel says which | From the design document | `habits`, `deeds`, `raised`, `order`, `held_until`, `stick`, `god_learn_rate` (0.3), `DEEDS`, `JUST_NOW` (new) |
| Trust grows with care and play, at most 0.08 a day, and falls with neglect and unfair slaps. High trust means it obeys sooner and owns up; low trust means it hides | From the design document | `trust`, `trust_today`, `cared`, `sorry`, `TRUST_A_DAY`, `HIGH`, `LOW` (new) |
| It copies what it sees people do, its caretaker most, and slowly takes after them. People thank it, complain and remember, which teaches it a little | From the design document | `god_opinion`, `god_reason` (new, on people), `god_copy_rate` (0.35), `SEES`, `PEOPLE_TEACH` (new) |
| Eight poses, with howling and sleep, so its feelings show without a panel. The Egg job looks after it once it hatches | From the design document | `proud_until`, `guilty_until`, `POSES` (new); `art/god.png` |
| It grieves for people it loved, comes to wakes and sits by graves | From the design document | `mourns`, `LOVED` (new) |
| Reports describe the hatchling and count the commands given to each half of the game | Playtests aim for 40 to 60% on each half | `tally.played_god`, `tally.played_colony` (new) |
| Small prayers: after two days without something only the player can arrange, someone asks the hatchling for it. One at a time, once a season each, never the same thing twice. Granting it adds 9 mood for a year, and ignoring it costs nothing | From the design document | `small_prayer`, `next_prayer`, `last_prayer`, `needs_since`, `asked`, `asked_season`, `god_wrong`, `god_came`, `PATIENCE`, `REMEMBERED`, `JOY`, `WOOD_EACH`, `FOOD_EACH`, `UNLEARNED` (new); `data/prayers.json` |
| Fixed: the panel of first steps shrank to one line while its text stayed full size | Seen on the live page | none |
| Moved the menus to match Nate's sketch: time and speeds at the top left, food, wood and stone at the top right with the rest under More, commands in a box at the bottom left, and colonists in a row at the bottom right, each with a picture, a name and a coloured word for how they are. Clicking one opens a pop-out above the row, and clicking again closes it | Nate's layout sketch | `STRIP`, `CARD`, `TOOLS_WIDTH`, `_more` (new), `_people` now holds "button", "state" and "light" |
| Needs in the pop-out stand two to a line. Layers, Chronicle, Tuning, Report and Menu went in the top bar, Work in the commands box, lessons and warnings under the date, and messages above the row at the bottom. Someone's story shows their last five events instead of eight | The sketch didn't place these; five fit above the row | none |

## 0.1.0: Milestone 1, the first colony (2026-12-30)

First playable build, from design document draft 3.

| Change | Why | Variables affected |
|---|---|---|
| One 96 by 96 map with forest, rock, water, soil and ruins, on three layers | Milestone 1 | `terrain`, `feature`, `stairs`, `cell` |
| Eight named people with food, rest, warmth, company and mood | Milestone 1 | `hunger`, `rest`, `warmth`, `company`, `mood`, `memories`, `opinion` |
| Eight jobs with priorities, zones, marks and direct orders | Milestone 1 | `priorities`, `zone`, `mark`, `task`, `held` |
| Walls, doors, floors, stairs, beds, stove, table, shelf and campfire; closed rooms hold warmth | Milestone 1 | `building_at`, `blocked`, `sealed`, `room_temp`, `fuel` |
| Seasons, day and night, frost, and a winter storm with a warning beforehand | Milestone 1 asks for a hard first winter | `outdoor`, `storm_start`, `storm_end`, `storm_warned` |
| Crops, berries, cooking, storage and spoiling | Milestone 1 | `growth`, `fresh`, `meal_target`, `crop_days`, `crop_yield`, `spoil_days` |
| The egg: warmth, company, feelings and four lessons; it cracks after a warm winter | Milestone 1; it leads into the hatchling | `Egg` variables |
| Fixed ticks, permanent IDs, separate random streams, event log with witnesses and hearsay, versioned saves, detail level, map IDs | Technical rules, "from the first day" | `tick`, `next_id`, `rng_state`, `events`, `SAVE_VERSION`, `detail`, `map_id` |
| Path-finding for people and for a five-tile body, with a stand-in to test roads | Technical rules, and the risk "a house-sized god gets stuck" | `live.astar`, `live.big` |
| Tuning panel, report button and exact replays | Playtest tools | `tune`, `commands` |

### Changes made while testing it

| Change | Why | Variables affected |
|---|---|---|
| Snapshots copy their grids | A replay shared tiles with the running game, so it ended differently | none |
| Walls stop a fire's warmth | A campfire in a cabin also warmed people outside | none |
| People choose a fire that is warm enough before one that is near | They froze by an outdoor fire next to a heated cabin | none |
| People shut in with no door take a wall down | Builders walled themselves in and starved | `removing` |
| Condition loss split in two, and cold made much faster | Living in the open all winter killed nobody | `starve_harm` 0.6, `cold_harm` 2.0 |
| Open fires give less heat | The same | `fire_reach_heat` 25 to 20 |
| Smaller harvests and berry pickings, and berries grow back in four days | One harvest fed everyone for two years | `crop_yield` 6 to 3 |
| Raw food keeps longer | To balance the smaller harvests | `spoil_days` 4 to 5 |
| Meals people arrived with no longer count for "First meals" | The lesson finished before anyone cooked | `meals_eaten` |
