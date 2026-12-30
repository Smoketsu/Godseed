# Variables

Every saved, tuned or shared variable in Godseed. This page is written from the comments in the code by `tests/write_docs.gd`, so change the comments, not this page. Variables inside functions are explained on their own line in the code.

## Tuning variables

Start values live in `data/tuning.json`. The tuning panel (F1) changes them while the game runs.

| Variable | Meaning | Unit | Range | Start |
|---|---|---|---|---|
| `year_minutes` | How long one year of twenty days lasts. A longer year gives people more waking time each day. | real minutes at normal speed | 12.5 to 150.0 | 50.0 |
| `walk_speed` | How fast people walk at normal speed. | tiles per second | 1.0 to 12.0 | 4.5 |
| `work_speed` | How fast every job is done. | multiplier | 0.25 to 4.0 | 1.0 |
| `hunger_per_day` | How much hunger falls in a day. | need points per day | 0.2 to 3.0 | 1.0 |
| `rest_per_day` | How much rest falls over a whole day awake. | need points per waking day | 0.2 to 3.0 | 1.1 |
| `sleep_per_day` | How fast sleeping in a bed restores rest. The bare ground gives 70% of it. | need points per day | 1.0 to 8.0 | 3.2 |
| `company_per_day` | How much company falls in a day alone. | need points per day | 0.1 to 3.0 | 0.6 |
| `comfort_temp` | Air temperature at which a dressed person neither warms nor cools. | degrees C | 0.0 to 18.0 | 8.0 |
| `warmth_rate` | How fast warmth changes for each degree above or below comfort_temp. | need points per day per degree | 0.05 to 1.0 | 0.25 |
| `mood_speed` | How fast mood moves toward what needs and memories say it should be. | share of the gap closed per day | 1.0 to 24.0 | 6.0 |
| `starve_harm` | How fast condition falls while hunger is empty. | condition points per day | 0.1 to 3.0 | 0.6 |
| `cold_harm` | How fast condition falls while warmth is empty. | condition points per day | 0.1 to 6.0 | 2.0 |
| `crop_days` | Time for a crop on good soil to ripen. | days | 0.5 to 6.0 | 2.2 |
| `crop_yield` | Food harvested from one ripe tile. | turnips per tile | 1.0 to 20.0 | 3.0 |
| `spoil_days` | How long raw food keeps at 15 degrees C on bare ground. Meals keep half as long. Cold and shelves slow it. | days | 1.0 to 20.0 | 5.0 |
| `spring_temp` | Average outdoor temperature in mid spring. | degrees C | -20.0 to 30.0 | 12.0 |
| `summer_temp` | Average outdoor temperature in mid summer. | degrees C | -20.0 to 40.0 | 21.0 |
| `autumn_temp` | Average outdoor temperature in mid autumn. | degrees C | -20.0 to 30.0 | 9.0 |
| `winter_temp` | Average outdoor temperature in mid winter. | degrees C | -40.0 to 20.0 | -9.0 |
| `storm_drop` | How much colder it gets during a winter storm. | degrees C | 0.0 to 30.0 | 11.0 |
| `cellar_temp` | Steady temperature below ground. | degrees C | -5.0 to 20.0 | 5.0 |
| `insulation` | How much warmer an unheated closed room is than outdoors. | degrees C | 0.0 to 20.0 | 7.0 |
| `fire_reach_heat` | Warmth felt right beside an open fire. It fades to nothing five tiles away. | degrees C | 5.0 to 60.0 | 20.0 |
| `fuel_per_day` | Wood burned by one lit fire or stove in a day. | wood per day | 1.0 to 40.0 | 9.0 |
| `egg_cool_rate` | How fast the egg warms or cools for each degree above or below 10 degrees C. | warmth points per day per degree | 0.01 to 1.0 | 0.14 |
| `egg_tend_rate` | How fast one tender warms the egg and keeps it company. | points per day | 0.5 to 12.0 | 3.0 |

## sim/brain.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `CARRY` | Most pieces one person carries. | pieces | pieces | Fixed |
| `LEVELS` | Priority levels, tried in this order. |  |  | Fixed |
| `TENDERS` | Most people tending the egg at once. | people | people | Fixed |
| `APART` | Room people leave between themselves and someone they can't stand. | tiles | tiles | Fixed |

## sim/building.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `id` | Permanent ID. | none | 1 upward | set once, never reused. |
| `kind` | Key into data/buildings.json. | none | any key there | set once. |
| `map_id` | Map this stands on. | map ID | 0, the only map so far | nothing yet. |
| `cell` | Tile and layer (z is -1 below, 0 ground, 1 above). | tiles | inside the map | set once. |
| `built` | False while this is only a plan. | none | true or false | finishing the building work. |
| `delivered` | Materials brought so far, item kind -> pieces. | pieces | 0 to the cost | deliveries. |
| `removing` | True when the player wants it taken down. | none | true or false | the Remove and Cancel tools. |
| `fuel` | Wood left to burn. | wood | 0 to the kind's fuel capacity | refuelling, burning. |
| `lit` | True while the fire burns. | none | true or false | fuel, cold and nightfall. |
| `owner` | Person who sleeps in this bed, or who lies in this grave. | person ID | 0 for nobody, or an ID | going to bed, death. |
| `rebuild` | True if someone shut in is taking it down to get out, so it is planned again once they have. | none | true or false | being shut in, the player's own orders. |

## sim/data.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `items` | Item kinds, key -> definition. | none | data/items.json | editing that file. |
| `buildings` | Building kinds, key -> definition. | none | data/buildings.json | editing that file. |
| `jobs` | Jobs, key -> name and description, in the order people try them. | none | data/jobs.json | editing that file. |
| `people` | What people are made from: names, pasts, looks, stories and common lines. | none | data/people.json | editing that file. |
| `traits` | Traits, key -> name, what they do and their words. | none | data/traits.json | editing that file. |
| `ties` | Reasons people think well or badly of each other, key -> points and words. | none | data/ties.json | editing that file. |
| `events` | Event templates, key -> text and whether it enters the Chronicle. | none | data/events.json | editing that file. |
| `lessons` | The egg's lessons in order. | none | data/lessons.json | editing that file. |
| `tuning` | Tuning variables, key -> start value, limits, unit and meaning. | none | data/tuning.json | editing that file. |

## sim/doer.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `RUNNING` | The step needs more ticks. |  |  | Fixed |
| `DONE` | The step is finished; go on to the next. |  |  | Fixed |
| `FAILED` | The step can't be done; give the task up. |  |  | Fixed |
| `TICK` | Seconds in one tick at normal speed. | seconds | seconds | Fixed |
| `SECONDS` | Seconds of work for each tile job, before mood and work_speed. |  |  | Fixed |
| `TREE_WOOD` | Wood from one tree. | pieces | pieces | Fixed |

## sim/egg.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `id` | Permanent ID. | none | 1 upward | set once, never reused. |
| `map_id` | Map it lies on. | map ID | 0, the only map so far | nothing yet. |
| `cell` | Tile of its top-left corner; it covers 2 by 2 tiles. | tiles | inside the map | set once. |
| `warmth` | How warm it is. | share | 0 to 1 | air temperature beside it, tending. |
| `attention` | How much company it has had. | share | 0 to 1 | tending, singing nearby, time alone. |
| `wake` | How far it has woken. | share | 0 to 1 | a quarter for each lesson. |
| `feeling` | What it shows just now. | none | "calm", "cold", "glow", "stir", "grief" or "afraid" | what happens around it. |
| `feeling_until` | Tick at which the feeling passes. | ticks | 0 upward | feel(). |
| `lessons` | Lessons finished, lesson key -> tick. | ticks | keys of data/lessons.json | finishing a lesson. |
| `cold` | True while it is too cold. | none | true or false | warmth falling below 0.2 or rising past 0.5. |
| `winter_warmth` | Warmth added up over the winter, to judge whether it stirs. | share of a day | 0 to 5 | winter days. |

## sim/founding.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `TRAITS` | Traits each founder gets. | traits | traits | Fixed |
| `TRAIT_LIMIT` | Most founders who share one trait. | people | people | Fixed |
| `CLASHES` | Trait pairs that work against each other, so nobody gets both. |  |  | Fixed |
| `GRUDGES` | What someone may have done to another on the way here, as keys of data/ties.json. |  |  | Fixed |
| `TRIES` | Tries at dealing traits before a rule is let go. | tries | tries | Fixed |

## sim/item.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `id` | Permanent ID. | none | 1 upward | set once, never reused. |
| `kind` | Key into data/items.json. | none | any key there | set once. |
| `count` | Pieces in the stack. | pieces | 1 to the kind's stack size, doubled on a shelf | hauling, eating, building, cooking, spoiling. |
| `reserved` | Pieces already promised to someone's task. | pieces | 0 to count | tasks starting and ending. |
| `keeper` | Person who hid it, so nobody else takes it. | person ID | 0 for anyone's, or a hoarder | hiding food, famine, their death. |
| `map_id` | Map this lies on. | map ID | 0, the only map so far | nothing yet. |
| `cell` | Tile and layer (z is -1 below, 0 ground, 1 above). | tiles | inside the map | hauling, buildings pushing it aside. |
| `fresh` | How fresh food is; the stack is lost at 0. | share | 0 to 1 | time and temperature; averaged when stacks merge. |

## sim/map_maker.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `EGG` | Tile of the egg's top-left corner; the egg covers 2 by 2 tiles. | tiles | tiles | Fixed |
| `CRATER` | Radius of clear ground around the egg. | tiles | tiles | Fixed |

## sim/person.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `id` | Permanent ID. | none | 1 upward | set once, never reused. |
| `name` | Given name. | none | any text | set once. |
| `bio` | One line about their past. | none | any text | set once. |
| `age_years` | Age. | years | 0 to 100 | nothing in Milestone 1, which leaves ageing out. |
| `look` | Look: hair, cloth and skin colours as hex text, and style, the hair shape number. | none | style 0 to 3 | set once. |
| `lines` | Things only this person says. | none | any lines | set once. |
| `urgent` | What only this person says when "cold", "hungry" or "tired", need -> line. | none | those keys, or empty | set once. |
| `kin` | Family, person ID -> what this person is to them, such as "sister". | none | any number | set once. |
| `traits` | What they do that others wouldn't. | none | up to three keys of data/traits.json; none in saves from before traits | set once. |
| `trait_at` | Tick before which they don't act on a trait again, trait key -> tick. | ticks | 0 upward | acting on it, or failing to. |
| `pinned` | True if the player follows them. It changes nothing in the simulation. | none | true or false; three living people at most | the player. |
| `mourned` | True once they have had their wake. | none | true or false; matters only after death | a wake. |
| `eulogy` | What was said about them at their wake, and by whom. | none | any text, "" if nothing was | their wake. |
| `detail` | How closely they are simulated. | none | "full", "simple" or "record"; the first game uses only "full" | nothing yet. |
| `alive` | False once they have died. | none | true or false | condition reaching 0. |
| `map_id` | Map they are on. | map ID | 0, the only map so far | nothing yet. |
| `cell` | Tile and layer (z is -1 below, 0 ground, 1 above). | tiles | inside the map | walking, stairs. |
| `path` | Tiles still to walk, nearest first. | tiles | any length | path-finding, walking. |
| `move` | Distance walked toward the next tile. | tiles | 0 to 1.42 | walk_speed. |
| `hunger` | Food in the belly; 1 is full. | need points | 0 to 1 | hunger_per_day, eating. |
| `rest` | How rested they are; 1 is fresh. | need points | 0 to 1 | rest_per_day, sleeping. |
| `warmth` | How warm they are; 1 is comfortable. | need points | 0 to 1 | air temperature, fires, rooms. |
| `company` | How much company they have had; 1 is plenty. | need points | 0 to 1 | company_per_day, being near others. |
| `mood` | Overall state of mind. | points | 0 to 100 | needs, memories, the egg. |
| `condition` | Overall health of the body. Milestone 3 replaces it with part_health. | share | 0 (dead) to 1 | starving, freezing, recovery. |
| `memories` | Recent memories that move mood: key, text, value (mood points) and until (tick). | see each field | value -30 to 30 | events; each fades when its time is up. |
| `opinion` | How they feel about others, person ID -> opinion. | points | -100 to 100 | talking and singing together, and every entry of ties. |
| `ties` | Why they feel so. Each entry has who (person ID), key (in data/ties.json), count (times), points (opinion moved), until (tick it wears off, 0 for never) and at (tick it last counted). | see each field | one entry for each person and reason | what others do to them, time. |
| `help_at` | Tick before which they don't set out to help a friend again. | ticks | 0 upward | setting out. |
| `priorities` | Work priorities, job key -> level. | none | 1 (first) to 4 (last), 0 for never | the Work panel. |
| `task` | What they are doing: job, label, steps, at (current step), work (seconds done), held and promised things, ordered. Empty when idle. | see each field | see Brain.task | Brain, Doer, orders. |
| `carry_kind` | Kind of item in their hands. | none | "" or a key of data/items.json | picking up, putting down. |
| `carry_count` | Pieces in their hands. | pieces | 0 to 20 | picking up, putting down. |
| `carry_fresh` | Freshness of carried food. | share | 0 to 1 | the stack it came from. |
| `think_at` | Tick at which they next look for something to do. | ticks | 0 upward | finishing or failing a task. |
| `break_until` | Tick until which they refuse work after a breakdown. | ticks | 0 upward | very low mood. |
| `say` | Words in their speech bubble. | none | any text | talking, singing, urgent needs. |
| `say_until` | Tick at which the speech bubble closes. | ticks | 0 upward | speaking. |

## sim/reports.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `SAVES` | Folder for saved games. |  |  | Fixed |
| `REPORTS` | Folder for reports. Each report gets a folder of its own. |  |  | Fixed |
| `ENDING` | Ending of save files. |  |  | Fixed |
| `_start` | Game state at the last checkpoint. The game makes one each morning, so a report can replay up to a day. | none | a snapshot, or empty | checkpoint(). |
| `sim` | The game being replayed. | none | a game, or null if the report is from a newer version | step(). |
| `waiting` | Commands still to give, oldest first. | none | any number | step(). |
| `end_tick` | Tick the report was made at. | ticks | 0 upward | set once. |
| `end_print` | Fingerprint of the game when the report was made. | none | any whole number | set once. |

## sim/sim.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `SAVE_VERSION` | Save format. Raise it when saved data changes shape, and add a step to _upgrade(). |  |  | Fixed |
| `TICKS_PER_SECOND` | Ticks in one real second at normal speed. | ticks per second | ticks per second | Fixed |
| `DAYS_PER_YEAR` | Days in a year. | days | days | Fixed |
| `DAYS_PER_SEASON` | Days in one season. | days | days | Fixed |
| `SEASONS` | Season names in order. |  |  | Fixed |
| `SLOW` | Ticks between slow updates: plants, rooms, spoiling and the egg. | ticks | ticks | Fixed |
| `STREAMS` | Independent random streams. A new system gets its own, so it can't disturb the others. |  |  | Fixed |
| `ROUTINE_EVENTS` | Most routine events kept. Chronicle events are never dropped. | events | events | Fixed |
| `MAX_PINS` | Most living people the player can pin. | people | people | Fixed |
| `FELLOW_OPINION` | How much founders like each other after walking here together. | opinion points | opinion points | Fixed |
| `KIN_OPINION` | How much family like each other at the start. | opinion points | opinion points | Fixed |
| `RIVAL_OPINION` | How the two who arrive disliking each other feel. | opinion points | opinion points | Fixed |
| `MOURNERS` | Most people at a wake. | people | people | Fixed |
| `world_seed` | Seed the world was made from. | none | any whole number | set once. |
| `tick` | Ticks since the start. | ticks | 0 upward | step(). |
| `day` | Whole days since the start. | days | 0 upward | day_time passing 1. |
| `day_time` | How far through the day it is; 0 is midnight and 0.5 is noon. | share of a day | 0 to 1 | step(). |
| `next_id` | Next permanent ID to give out. | none | 1 upward | new_id(). |
| `tune` | Current value of every tuning variable; see data/tuning.json. | see that file | see that file | the tuning panel. |
| `rng_state` | Random streams, name -> [seed, state]. | none | names in STREAMS | saving; the live streams are in _rng. |
| `people` | Everyone who has ever lived here, ID -> Person. | none | any number | the start of the game. |
| `items` | Every stack on the map, ID -> Item. | none | any number | work, eating, spoiling. |
| `buildings` | Every plan and building, ID -> Building. | none | any number | planning, building, removal. |
| `egg` | The egg. | none | one | never replaced. |
| `map` | The tiles. | none | one map in the first game | never replaced. |
| `held` | Things promised to one person, key -> person ID. Keys are "c" and a tile index, "b" and a building ID, or "egg0" and "egg1". | person ID | any number | tasks starting and ending. |
| `events` | Event log. Each entry has id, tick, day, kind, who, whom, what, cell, map_id, notable, saw (IDs) and heard (IDs). | see each field | notable events plus ROUTINE_EVENTS others | note(), gossip. |
| `tally` | How often each kind of event has happened. | times | 0 upward | note(). |
| `commands` | Player commands with the tick each was given at, since the last checkpoint. | none | any number | command(), checkpoints. |
| `meal_target` | Meals the cooks try to keep in store. | meals | 0 to 200 | the Work panel. |
| `outdoor` | Outdoor temperature. | degrees C | -60 to 60 | season, time of day, storms. |
| `storm_start` | Day on which this winter's storm starts. | days | 16.5 to 18 in the first year | the weather stream each winter. |
| `storm_end` | Day on which the storm ends. | days | storm_start plus 0.5 to 0.8 | the weather stream each winter. |
| `storm` | True during a storm. | none | true or false | the calendar. |
| `storm_warned` | True once people have been warned of the coming storm. | none | true or false | the hours before a storm, planning the next one. |
| `meals_eaten` | Meals eaten since the first one was cooked here. | meals | 0 upward | eating. |
| `singers` | IDs of people singing now. | person ID | any living people | evenings at the fire. |
| `song_until` | Tick at which the song ends. | ticks | 0 upward | starting a song. |
| `wake_song_at` | Tick at which mourners stop listening and sing. | ticks | 0 when no wake is on, or a tick soon | _hold_wake(), _socialise(). |
| `_rng` | Live random streams, name -> generator. Rebuilt from rng_state on load. | none | names in STREAMS | every random choice. |
| `_brain` | Finds people things to do. | none | one | never. |
| `_doer` | Carries out what people decided. | none | one | never. |

## sim/ties.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `SOUR` | Opinion below which two people won't sit together and argue when they meet. | opinion points | opinion points | Fixed |
| `FOND` | Opinion above which people bring each other food and fetch each other out of the cold. | opinion points | opinion points | Fixed |
| `TALK_LIMIT` | Opinion that talking and singing alone can reach. More takes deeds. | opinion points | opinion points | Fixed |
| `REPEATS` | Times one reason can add up at once. | times | times | Fixed |
| `AGAIN` | Shortest time before the same reason counts again. | days | days | Fixed |
| `FRIEND_HUNGRY` | A friend this hungry is brought food. | need points | need points | Fixed |
| `FRIEND_COLD` | A friend this cold is fetched to a fire. | need points | need points | Fixed |
| `SHARED_DANGER` | Bad feeling healed by living through a storm or a death together. | opinion points | opinion points | Fixed |
| `GOSSIP_CHANCE` | Chance that someone talks about what a person did, rather than anything else. | share | share | Fixed |

## sim/traits.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `HOARD` | Food a hoarder hides at once. | pieces | pieces | Fixed |
| `HOARD_SPOILS` | How fast hidden food spoils, since hoarders wrap it well. | multiplier | multiplier | Fixed |
| `FAMINE` | Health at which anyone starving makes hoarders give up what they hid. | share | share | Fixed |
| `VIGIL_CHANCE` | Chance that someone drawn to the egg slips out on any one night. | share | share | Fixed |
| `WOOD_DAYS` | Wood that feels safe to a worrier. | days of one fire | days of one fire | Fixed |
| `ELBOW` | Distance at which another worker is too close for a loner. | tiles | tiles | Fixed |
| `ROAM` | Distance of a wanderer's walk from the egg. | tiles | tiles | Fixed |
| `SHARE_REACH` | How far a generous person looks for someone hungrier. | tiles | tiles | Fixed |
| `MORNING_PACE` | Pace of a night owl in the morning. | multiplier | multiplier | Fixed |
| `EARSHOT` | How far an argument carries. | tiles | tiles | Fixed |

## sim/world_map.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `SIZE` | Map size along x and y. | tiles | tiles | Fixed |
| `AREA` | Tiles in one layer. | tiles | tiles | Fixed |
| `Terrain` | Kinds of ground. EARTH and ROCK are solid until dug; AIR is open space with nothing to stand on. |  |  | Fixed |
| `Feature` | Things that grow or stand on a tile without being built. |  |  | Fixed |
| `Zone` | Zones the player paints. STORE takes anything, LARDER takes food, FIELD is farmed, CLEAN is swept. |  |  | Fixed |
| `Mark` | Marks the player puts on tiles to ask for one job. PICK stays on a bush; the others clear when done. |  |  | Fixed |
| `ROOM_LIMIT` | The largest space that counts as a room. | tiles | tiles | Fixed |
| `FIRE_REACH` | Distance at which an open fire is no longer felt. | tiles | tiles | Fixed |
| `BIG_WIDTH` | Width of the space the house-sized god needs. | tiles | tiles | Fixed |
| `SIDES` | Steps to the four sides. |  |  | Fixed |
| `RING` | Steps to all eight neighbours, in a ring starting north. |  |  | Fixed |
| `map_id` | Permanent ID of this map. | none | 0, the only map so far | nothing yet. |
| `terrain` | Kind of ground on each tile. | Terrain value | 0 to 8 | digging, stairs. |
| `feature` | Plant or ruin on each tile. | Feature value | 0 to 4 | chopping, sowing, harvesting, salvage. |
| `growth` | Ripeness of the plant on each tile. | share | 0 to 1 | time, soil, season, picking. |
| `floor_at` | 1 where a wooden floor is laid. | none | 0 or 1 | building, removal. |
| `zone` | Zone painted on each tile. | Zone value | 0 to 4 | the zone tools. |
| `mark` | Job marked on each tile. | Mark value | 0 to 3 | the mark tools, finished work. |
| `dirt` | Dirt on each tile. | share | 0 to 1 | feet, cleaning. |
| `building_at` | Building or plan on each tile. | building ID | 0 for none, or an ID | planning, removal. |
| `floor_plan_at` | Plan for a floor on each tile, apart from building_at so a bed can stand on a planned floor. | building ID | 0 for none, or an ID | planning, building. |
| `item_at` | Item stack on each tile. | item ID | 0 for none, or an ID | hauling. |
| `blocked` | Finished buildings that block walking, tile index -> 1. | none | 0 or 1 | building, removal. |
| `sealed` | Finished buildings and doors that close a room. | none | 0 or 1 | building, removal. |
| `stairs` | Stairs as pairs of tiles: the ground end and the other end. | tiles | any number of pairs | building stairs. |
| `room_temp` | Room temperatures, first tile index of the room -> degrees. | degrees C | -60 to 60 | update_rooms(). |
| `astar` | One path-finder per layer: below, ground, above. | none | three | solid tiles changing. |
| `big` | Path-finder for the house-sized god; built only when asked for. | none | one or null | solid tiles changing. |
| `region` | Walkable area each tile belongs to. | label | -1 for solid, else 0 upward | solid tiles changing. |
| `group` | Group of areas joined by stairs, area label -> group label. | label | 0 upward | solid tiles or stairs changing. |
| `room` | Room each tile belongs to. | tile index of the room's first tile | -1 for outdoors, or an index | walls, doors, floors, digging. |
| `rooms` | Rooms, first tile index -> its tile indexes. | none | any number | walls, doors, floors, digging. |
| `lists` | Zone and mark lookups: "zone1", "mark2" and so on -> {tile index: true}. | none | any number | set_zone(), set_mark(). |
| `plants` | Tile indexes of bushes and crops, which grow. | tile index | any number | set_feature(). |
| `stale` | True for each layer whose areas must be worked out again. | none | true or false | solid tiles changing. |
| `stale_group` | True when stairs or area labels changed. | none | true or false | solid tiles or stairs changing. |
| `stale_rooms` | True when rooms must be worked out again. | none | true or false | walls, doors, floors, digging. |
| `next_label` | Next unused area label. | label | 0 upward | working out areas. |
| `redraw` | Tiles that look different since the view last drew them. | tile index | any number | any grid change; the view clears it. |
| `live` | Worked-out data; see Cache. | none | one | rebuild(), refresh(). |

## view/art.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `TILE` | Pixels along one side of a tile. | pixels | pixels | Fixed |
| `ATLAS` | Sheet of 16-pixel tiles, eight to a row. |  |  | Fixed |
| `PEOPLE` | Sheet of people: columns are front, back and side, three frames each; rows are skin, cloth and four hair shapes. |  |  | Fixed |
| `EGG` | Sheet of the egg at four stages of waking. |  |  | Fixed |
| `BUILDING` | Atlas place of each building kind in data/buildings.json. |  |  | Fixed |
| `INK` | Interface colours, from the palette in tools/make_art.py. |  |  | Fixed |
| `NIGHT` | Panel background. |  |  | Fixed |
| `SLATE` | Lines and quiet text. |  |  | Fixed |
| `BONE` | Ordinary text. |  |  | Fixed |
| `GOLD` | Highlights. |  |  | Fixed |
| `EMBER` | Warnings. |  |  | Fixed |
| `LEAF` | Good news. |  |  | Fixed |
| `FROST` | Cold and water. |  |  | Fixed |

## view/chunk.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `WIDTH` | Tiles along one side of a chunk. | tiles | tiles | Fixed |
| `sim` | Game being drawn. | none | one | set once by WorldView. |
| `origin` | Its top-left tile and layer. | tiles | inside the map | set once by WorldView. |
| `show_zones` | Tint for zones, or clear when they are hidden. | none | 0 or 1 | WorldView, when a tool is chosen. |

## view/main.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `BUDGET` | Most time spent on simulation in one frame, so the picture keeps moving on a slow computer. | microseconds | microseconds | Fixed |
| `AUTOSAVE` | Name of the save made each morning and on quitting. |  |  | Fixed |
| `PREVIOUS` | Name of the save that keeps a game you left for another one. |  |  | Fixed |
| `sim` | The game being played. | none | one | play(). |
| `world` | The world on screen. | none | one | never. |
| `hud` | The menus around it. | none | one | never. |
| `windows` | The larger windows. | none | one | never. |
| `owed` | Ticks owed to the simulation. | ticks | 0 upward | real time and speed. |
| `speed` | Speed now. | multiplier | 0 (paused), 1, 3 or 6 | set_speed(). |
| `last_speed` | Speed to go back to after a pause. | multiplier | 1, 3 or 6 | set_speed(). |
| `replay` | Report being replayed. | none | one, or null in ordinary play | _replay(). |
| `checked_day` | Day of the last checkpoint. | days | 0 upward | _morning(). |

## view/overlay.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `DROPS` | Snowflakes or raindrops on screen in ordinary weather. | drops | drops | Fixed |
| `world` | World being labelled. | none | one | set once by Main. |
| `show_names` | True to show everyone's name. | none | true or false | the Names key. |
| `_clock` | Seconds of play shown, for falling snow. | seconds | 0 upward | every frame. |
| `_speech` | Speech on screen, person ID -> "text", "left" (seconds), "until" (the line's closing tick, to tell a new line from an old one) and "next" (a line that waits its turn, or empty). | see each field | the living | listen(). |
| `_heard` | Game the speech belongs to. | none | one, or null | listen(). |

## view/world_view.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `picked` | The player clicked a person, building, tile or the egg. |  |  | Fixed |
| `commanded` | The player used a tool, or gave an order to the selected person. |  |  | Fixed |
| `told` | Something to tell the player, such as why a plan was refused. |  |  | Fixed |
| `changed` | The current layer or tool changed. |  |  | Fixed |
| `ZOOMS` | Allowed camera zooms. |  |  | Fixed |
| `PAN` | Camera speed at zoom 1. | screen pixels per second | screen pixels per second | Fixed |
| `BIG_SPEED` | Speed of the house-sized stand-in. | tiles per second | tiles per second | Fixed |
| `sim` | Game being shown. | none | one, or null before the first game | show_game(). |
| `layer` | Layer in view. | layer | -1 below, 0 ground, 1 above | set_layer(). |
| `tool` | Tool in hand: the fields of the command it gives, plus "drag", "fill" or "outline". Empty to select. | none | see Sim.command | set_tool(). |
| `selected` | Selected person's ID. | person ID | 0 for nobody, or an ID | clicking. |
| `following` | True while the camera follows the selected person. | none | true or false | the Follow button, moving the camera. |
| `shown` | Where each person is drawn, person ID -> position. It glides toward their real tile. | pixels | inside the map | every frame. |
| `facing` | Which way each person faces, person ID -> 0 front, 1 back, 2 right, 3 left. | none | 0 to 3 | walking. |
| `speed` | Speed of the game, so people glide at the right pace. | multiplier | 0 to 6 | Main. |
| `big` | House-sized stand-in: "at" (pixels, its centre) and "path" (tiles left). Empty when hidden. It is a test of scale and isn't part of the game. | see each field | one or none | the stand-in tool. |
| `drag_from` | Tile where a drag began. | tiles | inside the map, or Vector3i.MAX when not dragging | the mouse. |
| `_chunks` | Chunks, layer -> list of 36. | none | layers -1 to 1 | show_game(). |
| `_layers` | Parent of each layer's chunks, layer -> node. | none | layers -1 to 1 | show_game(). |
| `_actors` | Draws people and the egg. | none | one | never. |
| `_camera` | The camera. | none | one | keys, mouse, following. |
| `_dark` | Colours the whole world by hour and weather. | none | one | _update_light(). |
| `_lights` | Lights in use, for fires and the egg. | none | up to 14 | _update_light(). |
| `_season` | Season drawn last, to notice when the ground must change. | season number | -1 to 3 | _process(). |
| `_clock` | Seconds of play shown, for animation. | seconds | 0 upward | every frame. |

## ui/hud.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `commanded` | The player gave a command to the simulation. |  |  | Fixed |
| `speed_chosen` | The player chose a speed: 0 to pause, else 1, 3 or 6. |  |  | Fixed |
| `window_asked` | The player opened window `name`. |  |  | Fixed |
| `REFRESH` | Seconds between refreshes of the numbers. | seconds | seconds | Fixed |
| `STRIP` | Height of the row of colonists. | pixels | pixels | Fixed |
| `CARD` | Width of one colonist in that row. | pixels | pixels | Fixed |
| `TOOLS_WIDTH` | Width of the open group of tools. | pixels | pixels | Fixed |
| `ZONES` | Zone tools: name, zone number and explanation. |  |  | Fixed |
| `MARKS` | Mark tools: name, mark number, explanation and atlas place. |  |  | Fixed |
| `world` | World in view. | none | one | set once by Main. |
| `root` | Everything in the interface sits in this. | none | one | never. |
| `picked` | What the inspector shows: "person", "tile" or "egg" with its value. | none | see WorldView.picked | clicking. |
| `_wait` | Seconds until the next refresh. | seconds | 0 to REFRESH | every frame. |
| `_date` | Date, time and temperature. | none | any text | refresh(). |
| `_stores` | Store counts, item kind or "food" -> label. | pieces | one for each kind, and all food together | refresh(). |
| `_more` | Panel listing the stores that the bar leaves out. | none | one, hidden until asked for | the More button. |
| `_speeds` | Speed buttons, speed -> button. | none | 0, 1, 3 and 6 | show_speed(). |
| `_layers` | Layer buttons, layer -> button. | none | -1 to 1 | _show_tool(). |
| `_people` | Cards in the row of colonists, person ID -> its "button", "state" label and coloured "light". | none | the living | show_people(). |
| `_people_box` | Holds the row of colonists. | none | one | show_people(). |
| `_inspector` | Holds the inspector's contents. | none | one | _inspect(). |
| `_inspector_frame` | Frame of the inspector, hidden when nothing is picked. | none | one | _inspect(). |
| `_lessons` | Lessons and warnings. | none | one | _show_lessons(). |
| `_lessons_frame` | Frame of the lessons and warnings. | none | one | _show_lessons(). |
| `_tools` | Second row of tools. | none | one | _open_tools(). |
| `_tools_frame` | Frame of the second row of tools. | none | one | _open_tools(). |
| `_tools_open` | Which group of tools is open. | none | "", "Build", "Zones" or "Marks" | _open_tools(). |
| `_hint` | Explains the tool in hand. | none | any text | _show_tool(). |
| `_message` | Short message to the player. | none | any text | tell(). |
| `_message_left` | Time left for the message. | seconds | 0 to 4 | tell(), every frame. |
| `_announced` | Newest event already announced. | event ID | 0 upward | _announce(). |
| `_news` | Panel for deaths and for news of pinned people. | none | one, hidden when there is nothing to read | _show_news(). |
| `_obituaries` | Dead people whose obituary is still to be dismissed, oldest first. | person ID | any number | _announce(), dismissing. |
| `_pinned_news` | News of pinned people still to be dismissed, oldest first. | none | any lines | _announce(), dismissing. |
| `_story_open` | True while the person panel shows "Their story" instead of their needs. | none | true or false | its button. |
| `_people_key` | IDs the people list was last built from, in order, with pins. | none | any text | show_people(). |
| `_lessons_key` | Text the lessons panel was last built from, so it is rebuilt only on change. | none | any text | _show_lessons(). |

## ui/portrait.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `person` | Person shown. | none | anyone | set once. |
| `zoom` | How many times larger than in the world. | multiplier | 1 to 4 | set once. |

## ui/windows.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `commanded` | The player gave a command to the simulation. |  |  | Fixed |
| `asked` | The player asked for something Main does: "new" (seed), "save" (name), "load" (name), "replay" (folder), "report" (note) or "quit". |  |  | Fixed |
| `toggled` | A window opened or closed. |  |  | Fixed |
| `world` | World in view. | none | one | set once by Main. |
| `current` | Name of the open window. | none | "" for none, "work", "chronicle", "tuning", "report", "menu" or "year" | open(), close(). |
| `replaying` | True while a report is being replayed. | none | true or false | Main. |
| `_root` | Full-screen parent of the window. | none | one | never. |
| `_frame` | Frame of the open window. | none | one, or null when closed | open(), close(). |
| `_note` | Words typed in the report window, kept if it is closed by mistake. | none | any text | typing, sending. |
