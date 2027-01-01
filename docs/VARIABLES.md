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
| `crop_days` | Time for a crop on good soil to ripen. | days | 0.5 to 6.0 | 3.0 |
| `bush_days` | Time for a picked bush to bear berries again. | days | 0.5 to 40.0 | 6.0 |
| `soil_tires` | How much slower a field grows after each harvest. It recovers by 0.04 each day without a crop. | share of growing speed | 0.0 to 0.6 | 0.1 |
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
| `god_learn_rate` | How far one lesson moves a new habit toward full praise or full scolding. Repeated lessons move it less. | share per lesson | 0.05 to 1.0 | 0.3 |
| `god_copy_rate` | How much of a lesson it takes from watching someone. Its caretaker counts in full, others for a third of this. | share of a lesson | 0.0 to 1.0 | 0.35 |
| `god_play_per_day` | How fast it gets bored. | need points per day | 0.0 to 4.0 | 1.1 |
| `god_company_per_day` | How fast it gets lonely when nobody is near. | need points per day | 0.0 to 4.0 | 1.4 |
| `god_calm_per_day` | How fast it feels safe again after a fright. | need points per day | 0.5 to 20.0 | 4.0 |
| `accident_rate` | How often work hurts people. 0 turns accidents off. | multiplier | 0.0 to 10.0 | 1.0 |
| `bleed_harm` | Health lost in a day to one fully open wound as large as the part it is on. Bleeding slows by itself over two days. | health per day | 0.0 to 6.0 | 1.5 |
| `heal_per_day` | How much a treated wound shrinks in a day. A bed makes it half as fast again, and an untreated wound heals at half speed. | share per day | 0.02 to 1.0 | 0.1 |
| `infection_rate` | Chance that a large, untreated wound goes bad in a day. Small and treated wounds are safer. | chance per day | 0.0 to 5.0 | 0.8 |
| `flu_rate` | How often flu arrives and how easily it spreads. 0 turns it off. | multiplier | 0.0 to 5.0 | 1.0 |
| `illness_rate` | How often wound fever, lung rot and husk sickness come. 0 turns them off. | multiplier | 0.0 to 5.0 | 1.0 |
| `tree_reseed` | Chance each day that a tree seeds a new one on open ground beside it. Where fewer than 1500 stand, they seed as often as 1500 would. | chance per day | 0.0 to 1.0 | 0.01 |
| `masterworks` | How often a skilled maker makes a masterwork. 0 is never. | multiplier | 0.0 to 20.0 | 1.0 |
| `deeds_named` | Chance that the weapon that ended a raid becomes an heirloom. | share | 0.0 to 1.0 | 0.25 |
| `deer` | How many deer the woods hold. Those lost come back a few at a time, each season. | animals | 0.0 to 30.0 | 6.0 |
| `wear_rate` | How fast spears and coats wear out. | multiplier | 0.0 to 5.0 | 1.0 |
| `skill_rate` | How fast a beginner's skill rises with use. It slows as they get better. | levels per minute | 0.0 to 5.0 | 0.5 |
| `skill_fade` | How much a skill fades each day once it hasn't been used for five days. | levels per day | 0.0 to 1.0 | 0.05 |
| `allow_revolts` | Whether people whom an old wrong touched may gather others against whoever leads. With 0 they only ask, stay away from the shrine or leave. | 0 or 1 | 0.0 to 1.0 | 1.0 |
| `wolves` | How many wolves come in autumn and winter. 0 for none. | multiplier | 0.0 to 5.0 | 1.0 |
| `raids` | Chance each season, from the second spring, that people attack. | chance per season | 0.0 to 1.0 | 0.9 |
| `raid_strength` | How many raiders come. | multiplier | 0.0 to 4.0 | 1.0 |
| `newcomer_rate` | Chance that people come and ask to stay in a season, outside winter and from the second year. It falls to nothing between 12 and 20 people. | chance per season | 0.0 to 1.0 | 0.85 |
| `study_work` | How much work every idea takes at the desk. | multiplier | 0.1 to 5.0 | 1.0 |
| `hard_years` | Chance each year, from the second, that one season of it is hard, such as a long winter or a flood. Above 1, long winters are also that much colder. | chance, or multiplier above 1 | 0.0 to 2.0 | 1.0 |
| `event_rate` | Chance that something out of the ordinary happens in a season, good or bad. | chance per season | 0.0 to 1.0 | 0.85 |
| `trader_rate` | Chance that a trader visits in a season, if any faction is friendly enough to send one. | chance per season | 0.0 to 1.0 | 0.9 |
| `robbers` | Chance that someone who goes to trade alone and unarmed is robbed on the way home. More people and weapons lower it. | chance | 0.0 to 1.0 | 0.3 |
| `rumours` | Chance that a trader, a newcomer, a caravan or a party that comes home tells of a new place for expeditions. At most one is heard of in a season. | chance | 0.0 to 1.0 | 0.35 |
| `courtship_rate` | Chance each day that two single adults who are fond of each other become a couple. | chance per day | 0.0 to 1.0 | 0.12 |
| `birth_rate` | Chance each season that a couple under 46 expects a child, while there is food and the village has room. Divided by one more than the young children they have. At a higher ageing it is drawn that much more often. | chance per season | 0.0 to 1.0 | 0.3 |
| `ageing` | How many years older people grow in one year of the calendar. Births and deaths of old age follow it. | years per year | 0.0 to 10.0 | 3.0 |
| `faith_rate` | Faith one fully devoted person makes in a day while everyone is free. The design document says 0.2, for a village of 50. | faith per visit | 0.0 to 5.0 | 0.5 |
| `faith_cap` | Most faith the shrine holds. | faith | 30.0 to 1000.0 | 120.0 |
| `ichor_per_day` | Ichor a well-fed, dog-sized god makes in a day once there is a shrine. | ichor per day | 0.0 to 10.0 | 0.5 |
| `ichor_cap` | Most ichor the shrine holds. | ichor | 5.0 to 500.0 | 40.0 |
| `first_faith` | Faith in the first shrine when it is finished: enough for one Mend. | faith | 0.0 to 200.0 | 30.0 |
| `first_ichor` | Ichor in the first shrine when it is finished: enough for one Mend. | ichor | 0.0 to 50.0 | 5.0 |
| `belief_days` | How long one belief must lead before it starts to change the god, and how long the change then takes. | days | 2.0 to 100.0 | 20.0 |
| `miracle_cost` | How much every miracle costs in faith and ichor, beside its normal price. | multiplier | 0.0 to 4.0 | 1.0 |
| `miracle_mark` | How much Mark each miracle leaves, beside its normal amount. | multiplier | 0.0 to 4.0 | 1.0 |
| `dread_fades` | How much fear wears off with every season. | dread points a season | 0.0 to 100.0 | 25.0 |
| `allow_harvest` | Whether the game offers this act at all: take an organ. 0 takes it out of the game. | 0 or 1 | 0.0 to 1.0 | 1.0 |
| `allow_feed` | Whether the game offers this act at all: feed to the god. 0 takes it out of the game. | 0 or 1 | 0.0 to 1.0 | 1.0 |
| `allow_sacrifice` | Whether the game offers this act at all: sacrifice. 0 takes it out of the game. | 0 or 1 | 0.0 to 1.0 | 1.0 |
| `allow_blood` | Whether the game offers this act at all: draw the god's blood. 0 takes it out of the game. | 0 or 1 | 0.0 to 1.0 | 1.0 |
| `allow_tithe` | Whether the game offers this act at all: blood tithe. 0 takes it out of the game. | 0 or 1 | 0.0 to 1.0 | 1.0 |
| `allow_eat` | Whether the game offers this act at all: eat the dead. 0 takes it out of the game. | 0 or 1 | 0.0 to 1.0 | 1.0 |
| `mission_gap` | Days between one new mission and the next. Prayers over life and death come whenever they are needed. | days | 1.0 to 40.0 | 4.0 |
| `god_age_rate` | How fast the god grows older. 1 is one year older every year. | god years in a year | 0.1 to 20.0 | 3.0 |
| `village_people` | How many people must live here before Hearth can become Village. | people | 1.0 to 100.0 | 20.0 |
| `god_clumsy` | How often a happy, horse-sized god's tail knocks over something beside it, checked 75 times a day as it walks. Twice that for a house-sized one, and less with self-control. | chance | 0.0 to 0.5 | 0.03 |
| `god_anger` | How fast a big god grows angry when its needs go unmet. 0 means it never has a tantrum. | multiplier | 0.0 to 5.0 | 1.0 |
| `expect_wealth` | How much wealth it takes before people expect more. Higher keeps them content for longer. | multiplier | 0.2 to 5.0 | 1.0 |
| `comfort_mood` | How much comfort above or below what people expect moves their mood. 0 turns it off. | multiplier | 0.0 to 3.0 | 1.0 |
| `lasting_injuries` | How often a bad enough wound costs a finger, a hand, an eye or a foot for good. 0 turns that off. | multiplier | 0.0 to 3.0 | 1.0 |
| `allow_vats` | Whether the flesh vats are in the game at all. 0 means they are never found, and any there are stop working. | 0 or 1 | 0.0 to 1.0 | 1.0 |
| `matter_rate` | Chance that something comes up in a season that the player has to decide, from the second year. From the sixth year it is certain. | chance per season | 0.0 to 1.0 | 0.75 |
| `custom_years` | How many years the village has to do something before it becomes a custom. | years | 1.0 to 20.0 | 6.0 |

## sim/brain.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `CARRY` | Most pieces one person carries. | pieces | pieces | Fixed |
| `LEVELS` | Priority levels, tried in this order. |  |  | Fixed |
| `TENDERS` | Most people tending the egg at once. | people | people | Fixed |
| `APART` | Room people leave between themselves and someone they can't stand. | tiles | tiles | Fixed |
| `DYING` | Share of its fuel below which an indoor fire is fed before anyone rests, in frost. | share | share | Fixed |
| `OUT_AGAIN` | Warmth someone needs to go out in the frost for wood. | need points | need points | Fixed |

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
| `rebuild` | True if it is planned again once it is gone, because someone shut in is taking it down or something broke it. | none | true or false | being shut in, raiders, falling walls, the player's own orders. |
| `more` | What the systems in Data.SYSTEMS keep about this building, system -> plain data. | see each system | any | those systems. |

## sim/creature.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `kind` | What it is. | none | a key of data/creatures.json | set once. |
| `party` | Attack it came with. | attack number | 0 for wild animals, 1 upward | set once. |

## sim/data.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `SYSTEMS` | Systems that join the game through Systems, in the order they are called. Each has sim/systems/NAME.gd and data/more/NAME.json. |  |  | Fixed |
| `more` | The data file of each system, name -> sections. | none | data/more/NAME.json for each of SYSTEMS | editing those files. |
| `items` | Item kinds, key -> definition. | none | data/items.json | editing that file. |
| `biomes` | Lands a map can be, key -> words, look and how it is made; see the top of sim/map_maker.gd. | none | data/biomes.json | editing that file. |
| `creatures` | Kinds of animal and stranger, key -> name, picture, speed and what they leave. | none | data/creatures.json | editing that file. |
| `buildings` | Building kinds, key -> definition. | none | data/buildings.json | editing that file. |
| `jobs` | Jobs, key -> name and description, in the order people try them. | none | data/jobs.json | editing that file. |
| `people` | What people are made from: names, pasts, looks, stories and common lines. | none | data/people.json | editing that file. |
| `traits` | Traits, key -> name, what they do and their words. | none | data/traits.json | editing that file. |
| `ties` | Reasons people think well or badly of each other, key -> points and words. | none | data/ties.json | editing that file. |
| `god` | The hatchling: its actions, names, words and what teaches it. | none | data/god.json, and the forms' own actions | editing that file. |
| `prayers` | Small prayers: what people ask for and in which words. | none | data/prayers.json | editing that file. |
| `events` | Event templates, key -> text and whether it enters the Chronicle. | none | data/events.json | editing that file. |
| `lessons` | The egg's lessons in order. | none | data/lessons.json | editing that file. |
| `guide` | Goals of the first year in the order they are shown, each with words and where it points; see ui/guide.gd. | none | data/guide.json | editing that file. |
| `difficulties` | Difficulties of a new game, key -> name, text and "tune": tuning variable -> what its start value is multiplied by. | none | data/difficulties.json | editing that file. |
| `tuning` | Tuning variables, key -> start value, limits, unit and meaning. | none | data/tuning.json | editing that file. |

## sim/doer.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `RUNNING` | The step needs more ticks. |  |  | Fixed |
| `DONE` | The step is finished; go on to the next. |  |  | Fixed |
| `FAILED` | The step can't be done; give the task up. |  |  | Fixed |
| `TICK` | Seconds in one tick at normal speed. | seconds | seconds | Fixed |
| `LOADED` | How fast someone walks while carrying another person. | multiplier | multiplier | Fixed |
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
| `sitters` | Who has sat with it, person ID -> ticks. The hatchling follows whoever sat longest. | ticks | 0 upward | tending. |
| `lessons` | Lessons finished, lesson key -> tick. | ticks | keys of data/lessons.json | finishing a lesson. |
| `cold` | True while it is too cold. | none | true or false | warmth falling below 0.2 or rising past 0.5. |
| `winter_warmth` | Warmth added up over the winter, to judge whether it stirs. | share of a day | 0 to 5 | winter days. |

## sim/founding.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `TRAITS` | Traits each founder gets. | traits | traits | Fixed |
| `FOUNDERS_OLD` | Oldest founder, except one with a grown child here. Ageing three years a year, the first of them die of old age from about year eight. | years | years | Fixed |
| `NEWCOMERS_OLD` | Oldest newcomer. | years | years | Fixed |
| `TRAIT_LIMIT` | Most founders who share one trait. | people | people | Fixed |
| `CLASHES` | Trait pairs that work against each other, so nobody gets both. |  |  | Fixed |
| `GRUDGES` | What someone may have done to another on the way here, as keys of data/ties.json. |  |  | Fixed |
| `TRIES` | Tries at dealing traits before a rule is let go. | tries | tries | Fixed |

## sim/god.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `play` | How much play it has had; 1 is plenty. | need points | 0 to 1 | god_play_per_day, playing. |
| `safety` | How safe it feels; 1 is perfectly safe. | need points | 0 to 1 | slaps, storms, growling, god_calm_per_day. |
| `temper` | Temperament: "gentle" (cruel to gentle), "bold" (timid to bold) and "curious" (withdrawn to curious). | score | -1 to 1 each | its caretaker's traits, losing someone. |
| `habits` | What it has learned, situation -> value (-1 to 1), count (lessons so far) and by (who taught it last: "you" or a name). A situation is four tags joined by "\|": action, object, who for, who from. | see each field | one for each situation met | GodMind.lesson(). |
| `trust` | Its trust in the player. | share | 0 to 1 | care, play, neglect, unfair slaps, orders it hates. |
| `trust_today` | Trust gained since the last morning, which is limited so it can't be bought in an afternoon. | share | 0 to GodMind.TRUST_A_DAY | care, each morning. |
| `trust_why` | What changed its trust since the last morning, reason in words -> amount. | share | any number of reasons | GodMind.trusts(), each morning. |
| `trust_before` | The same for the day before, so its panel can still explain a drop at dawn. | share | any number of reasons | each morning. |
| `alone` | Mornings in a row on which the player's hand had not touched it the day before. | days | 0 upward | each morning. |
| `cared` | Whether the player's hand has touched, fed or played with it since the last morning. | none | true or false | the hand, each morning. |
| `raised` | The last ten lessons the player gave, oldest first: 1 for praise, -1 for scolding. Raising style is their average. | none | up to ten | stroking, slapping. |
| `deeds` | Things it did lately that can be praised or scolded, newest last. Each has act, key (situation), text, tick, who (person ID or 0) and judged. | see each field | up to GodMind.DEEDS | GodMind.did(), lessons. |
| `caretaker` | Who looks after it, and who it copies most. | person ID | 0 if nobody is left | hatching, the player, a death. |
| `doing` | What it is doing now: act, key (situation), who (person ID or 0) and why. | none | see GodMind.think | GodMind. |
| `act_at` | Tick before which it doesn't do an action again, action -> tick. | ticks | 0 upward | doing it. |
| `order` | The player's order waiting to be obeyed: cell and at (tick it gives in). | see each field | one, or empty | pointing, obeying. |
| `held_until` | Tick until which the hand holds it still. | ticks | 0 upward | holding it back. |
| `stick` | Tile where a thrown stick lies. | tiles | inside the map, or Vector3i.MAX for none | throwing, fetching. |
| `sorry` | What it did wrong and has not faced yet: text and until (tick it forgets). | see each field | one, or empty | doing wrong, owning up, hiding. |
| `proud_until` | Tick until which it looks proud. | ticks | 0 upward | praise, helping. |
| `guilty_until` | Tick until which it looks guilty. | ticks | 0 upward | scolding, doing what it knows is wrong. |
| `born` | Tick it hatched at. | ticks | 0 upward | set once. |
| `mourns` | The dead it loved, person ID -> tick it stops visiting often. | ticks | people it was fond of | their deaths. |

## sim/god_mind.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `HABIT_WEIGHT` | How much a habit counts beside a need. | multiplier | multiplier | Fixed |
| `CHANCE` | Most that chance adds to a score. | score | score | Fixed |
| `LEAST` | Score below which nothing is worth doing. | score | score | Fixed |
| `STARVING` | Food in its belly below which it eats whatever it has learned, so no lesson can starve it. | need points | need points | Fixed |
| `DEEDS` | Deeds it remembers for praise and scolding. | deeds | deeds | Fixed |
| `TRUST_A_DAY` | Most trust it can gain in a day. | share | share | Fixed |
| `FIRST_TOUCH` | Extra trust from the first kind touch of a day: a stroke, a meal or a thrown stick. | share | share | Fixed |
| `FIRST` | Why the first kind touch of the day counts, as its panel says it. It is also how the first one is told from the rest. |  |  | Fixed |
| `NEGLECT` | Trust lost each morning once it has gone two days or more without the hand. | share | share | Fixed |
| `HIGH` | Trust above which it owns up, and below which it hides things and won't ask to play. | share | share | Fixed |
| `LOW` | See HIGH. | share | share | Fixed |
| `JUST_NOW` | Time in which a deed is still the obvious thing to judge. | ticks | ticks | Fixed |
| `AT_ONCE` | What doesn't wait for a meal. |  |  | Fixed |
| `EATS` | What it does about hunger. | none | none | Fixed |
| `SEES` | How far it sees people it can copy. | tiles | tiles | Fixed |
| `PEOPLE_TEACH` | Share of a full lesson that people's own thanks and complaints teach it. | share | share | Fixed |
| `FUR` | Degrees colder than a person that it finds comfortable. | degrees C | degrees C | Fixed |
| `LOVED` | Fondness above which it grieves for someone. | opinion points | opinion points | Fixed |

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
| `mark` | What sets it apart from others of its kind; see Quality. | none | quality 0 to 4 and heirloom ID, or empty for a plain thing | set once. |

## sim/map_maker.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `EGG` | Tile of the egg's top-left corner; the egg covers 2 by 2 tiles. | tiles | tiles | Fixed |
| `CRATER` | Radius of clear ground around the egg. | tiles | tiles | Fixed |
| `RIVER` | Half the width of a river. | tiles | tiles | Fixed |
| `FORDS` | Tiles along a river from one ford to the next, and how long a ford is. A big god needs five tiles. | tiles | tiles | Fixed |
| `FORD` | See FORDS. | tiles | tiles | Fixed |
| `BANK` | Width of the bank without rock on each side of a river, so that the fords can be reached. | tiles | tiles | Fixed |
| `DAMP` | How far from water a dry land always has soil. | tiles | tiles | Fixed |
| `POOLS` | Noise above which a marsh has a pool. | noise, -1 to 1 | noise, -1 to 1 | Fixed |
| `STANDING` | Share of city blocks with a building still on them. | share | share | Fixed |

## sim/person.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `id` | Permanent ID. | none | 1 upward | set once, never reused. |
| `name` | Given name. | none | any text | set once. |
| `bio` | One line about their past. | none | any text | set once. |
| `age_years` | Age. | years | 0 to 100 | each season, by the tuning value ageing; see Families. |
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
| `away` | True while they are off the map, such as on an expedition. | none | true or false | Sim.go_away(), Sim.come_back(). |
| `gone` | True once they have left for good. | none | true or false | Sim.leave(). |
| `map_id` | Map they are on. | map ID | 0, the only map so far | nothing yet. |
| `cell` | Tile and layer (z is -1 below, 0 ground, 1 above). | tiles | inside the map | walking, stairs. |
| `path` | Tiles still to walk, nearest first. | tiles | any length | path-finding, walking. |
| `move` | Distance walked toward the next tile. | tiles | 0 to 1.42 | walk_speed. |
| `hunger` | Food in the belly; 1 is full. | need points | 0 to 1 | hunger_per_day, eating. |
| `rest` | How rested they are; 1 is fresh. | need points | 0 to 1 | rest_per_day, sleeping. |
| `warmth` | How warm they are; 1 is comfortable. | need points | 0 to 1 | air temperature, fires, rooms. |
| `company` | How much company they have had; 1 is plenty. | need points | 0 to 1 | company_per_day, being near others. |
| `mood` | Overall state of mind. | points | 0 to 100 | needs, memories, the egg. |
| `condition` | Overall health. At 0 they die. | share | 0 to 1 | starving, freezing, bleeding, wounds gone bad, recovery. |
| `wounds` | Their wounds. Each has part, kind, size, worst, bleeding, care and bad; see Body. | see Body | any number | accidents, attacks, treatment, healing. |
| `scars` | What old wounds have cost for good, body part -> loss. | share | 0 to 0.5 for each part | large wounds healing badly. |
| `illness` | The illness they have: kind, sick (how far it has gone), fight (how far they have fought it off) and care (how well they were looked after). | share | one, or empty; 0 to 1 each | catching it, Body, treatment. |
| `immune_until` | Day until which they can't catch flu again. | days | 0 upward | getting over the flu. |
| `more` | What the systems in Data.SYSTEMS keep about this person, system -> plain data. | see each system | any | those systems. |
| `skills` | What they are good at, key -> "level" and the day it was last "used". | levels, days | level 0 to 20; empty for creatures | Skills.give(), work, time. |
| `passions` | Skills they learn twice as fast. | skill keys | 1 or 2 of them | Skills.give(). |
| `gear` | What they wear and carry for fighting, slot ("weapon" or "coat") -> kind and wear, and its mark if it isn't plain. | wear is a share | wear 0 (new) to 1 (worn out) | picking things up, blows, cold days. |
| `squad` | Squad they fight in. | squad number | 0 for none, 1 to Squads.COUNT | the player. |
| `drafted` | Whether they are called up: they do no work, and go and fight where they are told. | none | true or false | the player, their death. |
| `sent` | Whether they were called up only by being sent somewhere, so that cancelling the order puts them back to work. | none | true or false | the player. |
| `post` | Tile to hold while called up. | tiles | inside the map; Vector3i.MAX to stay where they are, Vector3i.MIN to attack `foe` | the player. |
| `foe` | Who they fight now, or last fought. | ID | 0 for nobody, or someone who may be gone | blows, the player. |
| `strike_at` | Tick before which they can't strike again. | ticks | 0 upward | striking. |
| `fallen` | True while they have collapsed: they can't move, eat or refuse anything. | none | true or false | condition passing Body.COLLAPSE and Body.GET_UP. |
| `memories` | Recent memories that move mood: key, text, value (mood points) and until (tick). | see each field | value -30 to 30 | events; each fades when its time is up. |
| `opinion` | How they feel about others, person ID -> opinion. | points | -100 to 100 | talking and singing together, and every entry of ties. |
| `ties` | Why they feel so. Each entry has who (person ID), key (in data/ties.json), count (times), points (opinion moved), until (tick it wears off, 0 for never) and at (tick it last counted). | see each field | one entry for each person and reason | what others do to them, time. |
| `god_opinion` | What they think of the hatchling. | points | -100 to 100 | what it does to them. |
| `god_reason` | The last thing it did that changed god_opinion. | none | any text, "" if nothing has | what it does to them. |
| `god_wrong` | The last wrong it did them: key (situation), stop (what they want it to do) and tick. | see each field | one, or empty | what it does to them. |
| `god_came` | Tick when it last came to sit, play or share with them. | ticks | 0 upward | what it does to them. |
| `asked` | Kinds of small prayer they have already said. | none | keys of data/prayers.json | Prayers.open(). |
| `asked_season` | Season in which they last prayed, counted from the start of the game. | seasons | -1 for never, upward | Prayers.open(). |
| `help_at` | Tick before which they don't set out to help a friend again. | ticks | 0 upward | setting out. |
| `priorities` | Work priorities, job key -> level. | none | 1 (first) to 4 (last), 0 for never | the Work panel. |
| `task` | What they are doing: job, label, steps, at (current step), work (seconds done), held and promised things, ordered. Empty when idle. | see each field | see Brain.task | Brain, Doer, orders. |
| `carry_kind` | Kind of item in their hands. | none | "" or a key of data/items.json | picking up, putting down. |
| `carry_count` | Pieces in their hands. | pieces | 0 to 20 | picking up, putting down. |
| `carry_fresh` | Freshness of carried food. | share | 0 to 1 | the stack it came from. |
| `carry_mark` | What sets the item in their hands apart; see Quality. | none | a mark; it means nothing while their hands are empty | the stack it came from. |
| `think_at` | Tick at which they next look for something to do. | ticks | 0 upward | finishing or failing a task. |
| `break_until` | Tick until which they refuse work after a breakdown. | ticks | 0 upward | very low mood. |
| `say` | Words they said last. They go in the Chronicle, and are never shown over their head. | none | any text | talking, singing, urgent needs. |
| `say_until` | Tick at which they finish saying it. | ticks | 0 upward | speaking. |
| `say_to` | Who they said it to. | person ID | 0 for nobody in particular | speaking. |
| `say_new` | True until the Chronicle has written it down, which happens within a tick. | none | true or false | speaking, Sim._write_down(). |

## sim/prayers.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `PATIENCE` | How long a need must go unmet before someone prays. | days | days | Fixed |
| `REMEMBERED` | How long the memory of a granted prayer lasts. | days | days | Fixed |
| `JOY` | Mood points that memory adds. | mood points | mood points | Fixed |
| `WOOD_EACH` | Wood for each person that counts as enough for winter. | pieces | pieces | Fixed |
| `FOOD_EACH` | Meals and raw food for each person that count as enough. | pieces | pieces | Fixed |
| `SHARED` | Kinds that everyone lacks or nobody does. |  |  | Fixed |
| `UNLEARNED` | Habit below which the hatchling counts as having learned to stop. | habit value | habit value | Fixed |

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
| `CROWD` | About how many people may plan what to do in the same tick. In a larger village they take turns over a few ticks, as all of them at once, such as at bedtime, stopped the picture. | people | people | Fixed |
| `STREAMS` | Independent random streams. Every system in Data.SYSTEMS has one of its own name too, so none can disturb the others. |  |  | Fixed |
| `ROUTINE_EVENTS` | Most routine events kept. Chronicle events stay, except those that fade. | events | events | Fixed |
| `FADES` | Years after which everyday events leave the Chronicle and nobody remembers what the dead thought. | years | years | Fixed |
| `TALK` | Fewest of the newest spoken lines kept for the Chronicle. | lines | lines | Fixed |
| `WINTER_FOOD` | Food for each mouth that a village should have by winter: the season itself, and two days of spring before anything ripens. | days | days | Fixed |
| `LOW_WOOD` | Wood for fewer days than this is an emergency: a warning shows, and people chop marked trees before other work. | days | days | Fixed |
| `LOW_FOOD` | With food for fewer days than this, people see to the fields before other work. | days | days | Fixed |
| `MAX_PINS` | Most living people the player can pin. | people | people | Fixed |
| `FELLOW_OPINION` | How much founders like each other after walking here together. | opinion points | opinion points | Fixed |
| `KIN_OPINION` | How much family like each other at the start. | opinion points | opinion points | Fixed |
| `RIVAL_OPINION` | How the two who arrive disliking each other feel. | opinion points | opinion points | Fixed |
| `MOURNERS` | Most people at a wake. | people | people | Fixed |
| `NEXT_GRIEF` | Of several deaths on one day the worst hurts in full, and each further one this much as much as the one before. | share | share | Fixed |
| `world_seed` | Seed the world was made from. | none | any whole number | set once. |
| `tick` | Ticks since the start. | ticks | 0 upward | step(). |
| `day` | Whole days since the start. | days | 0 upward | day_time passing 1. |
| `day_time` | How far through the day it is; 0 is midnight and 0.5 is noon. | share of a day | 0 to 1 | step(). |
| `next_id` | Next permanent ID to give out. | none | 1 upward | new_id(). |
| `tune` | Current value of every tuning variable; see data/tuning.json. | see that file | see that file | the tuning panel. |
| `rng_state` | Random streams, name -> [seed, state]. | none | names in STREAMS | saving; the live streams are in _rng. |
| `people` | Everyone who has ever lived here, ID -> Person. | none | any number | the start of the game. |
| `creatures` | Animals and strangers on the map, ID -> Creature. | none | any number | Sim.add_creature(), their deaths, leaving the map. |
| `items` | Every stack on the map, ID -> Item. | none | any number | work, eating, spoiling. |
| `buildings` | Every plan and building, ID -> Building. | none | any number | planning, building, removal. |
| `egg` | The egg. | none | one | never replaced. |
| `god` | The hatchling. | none | one, or null while it is still in the egg | hatching. |
| `small_prayer` | The one small prayer now open: who (person ID), kind, want, words, tick, season and key (what the hatchling should stop, if that is it). | see each field | one, or empty | Prayers. |
| `next_prayer` | Tick before which nobody prays again. | ticks | 0 upward | a prayer ending. |
| `last_prayer` | The last thing anyone prayed for, so the next prayer is about something else. | none | any text | Prayers.open(). |
| `needs_since` | Since when each person has gone without something, "person ID\|kind" -> tick. | ticks | 0 upward | Prayers.update(). |
| `map` | The tiles. | none | one map in the first game | never replaced. |
| `held` | Things promised to one person, key -> person ID. Keys are "c" and a tile index, "b" and a building ID, or "egg0" and "egg1". | person ID | any number | tasks starting and ending. |
| `events` | Event log. Each entry has id, tick, day, kind, who, whom, what, cell, map_id, notable, saw (IDs) and heard (IDs). | see each field | notable events plus ROUTINE_EVENTS others | note(), gossip. |
| `tally` | How often each kind of event has happened. | times | 0 upward | note(). |
| `talk` | What people said, oldest first: "tick", "day", "who" and "to" (person IDs, 0 for nobody in particular) and "text". | none | up to twice TALK | _write_down(). |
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
| `god_form` | The god's form, before and after it hatches; saves from before there was a choice have a canine. | none | a key of "forms" in data/more/forms.json | set once, by the player or chance. |
| `state` | What each system in Data.SYSTEMS remembers, system -> plain data. | see each system | one entry for each that has any | those systems. |
| `_rng` | Live random streams, name -> generator. Rebuilt from rng_state on load. | none | names in STREAMS | every random choice. |
| `_brain` | Finds people things to do. | none | one | never. |
| `_doer` | Carries out what people decided. | none | one | never. |
| `_god_doer` | Carries out what the hatchling decided. | none | one | never. |
| `WINTER_WOOD` | Days of wood below which autumn brings a warning. | days | days | Fixed |

## sim/sim_record.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `_saved` | Names of the variables of each kind of record, script -> list. Asking the engine each time made saving slow. | none | filled as kinds are first saved | to_dict(). |

## sim/systems.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `_having` | Scripts that have each function, function -> list of [system name, script]. | none | filled as functions are first called | having(). |

## sim/tale.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `A_YEAR` | Most things told of one year, besides who was born, came and died. | sentences | sentences | Fixed |
| `NAMED` | Most of a year's dead who are named. | people | people | Fixed |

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
| `FELL_REST` | How long a worrier who felled a tree leaves it at that. They hint that wood is short; they can't keep a village warm. | days | days | Fixed |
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
| `TIRED_MOST` | The most that soil can tire. | share | share | Fixed |
| `RESTS` | How fast soil without a crop recovers. | share a day | share a day | Fixed |
| `Terrain` | Kinds of ground. EARTH and ROCK are solid until dug; AIR is open space with nothing to stand on. |  |  | Fixed |
| `Feature` | Things that grow or stand on a tile without being built. |  |  | Fixed |
| `Zone` | Zones the player paints. STORE takes anything, LARDER takes food, FIELD grows turnips and HERBS herbs, CLEAN is swept. |  |  | Fixed |
| `Mark` | Marks the player puts on tiles to ask for one job. PICK stays on a bush; the others clear when done. |  |  | Fixed |
| `PAVED` | What floor_at holds where the ground is paved. A wooden floor is 1. |  |  | Fixed |
| `PAVED_PACE` | How fast everyone walks on paving. | multiplier | multiplier | Fixed |
| `ROOM_LIMIT` | The largest space that counts as a room. | tiles | tiles | Fixed |
| `FIRE_REACH` | Distance at which an open fire is no longer felt. | tiles | tiles | Fixed |
| `SIDES` | Steps to the four sides. |  |  | Fixed |
| `RING` | Steps to all eight neighbours, in a ring starting north. |  |  | Fixed |
| `map_id` | Permanent ID of this map. | none | 0, the only map so far | nothing yet. |
| `biome` | Kind of land this map is. | none | a key of data/biomes.json; forest in games from before there were others | MapMaker.make(), once. |
| `terrain` | Kind of ground on each tile. | Terrain value | 0 to 8 | digging, stairs. |
| `feature` | Plant or ruin on each tile. | Feature value | 0 to 4 | chopping, sowing, harvesting, salvage. |
| `growth` | Ripeness of the plant on each tile. | share | 0 to 1 | time, soil, season, picking. |
| `floor_at` | 1 where a wooden floor is laid. | none | 0 or 1 | building, removal. |
| `zone` | Zone painted on each tile. | Zone value | 0 to 8 | the zone tools. |
| `mark` | Job marked on each tile. | Mark value | 0 to 3 | the mark tools, finished work. |
| `dirt` | Dirt on each tile. | share | 0 to 1 | feet, cleaning. |
| `tired` | How tired the soil of a tile is, grid position -> share by which crops grow slower. Tiles that aren't tired are left out. | share | 0 to TIRED_MOST | tire(), grow(). |
| `building_at` | Building or plan on each tile. | building ID | 0 for none, or an ID | planning, removal. |
| `floor_plan_at` | Plan for a floor on each tile, apart from building_at so a bed can stand on a planned floor. | building ID | 0 for none, or an ID | planning, building. |
| `item_at` | Item stack on each tile. | item ID | 0 for none, or an ID | hauling. |
| `blocked` | Finished buildings that block walking, tile index -> 1. | none | 0 or 1 | building, removal. |
| `sealed` | Finished buildings and doors that close a room. | none | 0 or 1 | building, removal. |
| `stairs` | Stairs as pairs of tiles: the ground end and the other end. | tiles | any number of pairs | building stairs. |
| `room_temp` | Room temperatures, first tile index of the room -> degrees. | degrees C | -60 to 60 | update_rooms(). |
| `astar` | One path-finder per layer: below, ground, above. | none | three | solid tiles changing. |
| `wide` | What wide() has worked out, body width -> its answer. | tiles for the width | 3 and 5 | wide(); emptied when solid tiles or doors change. |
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

## sim/systems/belief.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `HOLDS` | Points a belief needs before someone holds it. | points | points | Fixed |
| `SWAY` | How far another belief must pass the one they hold to take its place. | multiplier | multiplier | Fixed |
| `FORGETS` | Share of every score forgotten each day. | share | share | Fixed |
| `LEADS` | Share of residents who must hold a belief for it to lead. | share | share | Fixed |
| `TALK` | Points a chat adds toward what the other person believes. | points | points | Fixed |
| `POWER` | Share a belief takes off the price of its own miracle once the god has fully become it. | share | share | Fixed |
| `RELEARN` | Years a new belief must lead to change a god that has its largest body. | years | years | Fixed |
| `SHOWS` | Change at which the god's looks alter. | share | share | Fixed |

## sim/systems/body.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `COLLAPSE` | Health below which someone collapses. | share | share | Fixed |
| `GET_UP` | Health at which they get up again. | share | share | Fixed |
| `BED_WOUNDS` | Total size of wounds above which someone goes to bed. | share of one part | share of one part | Fixed |
| `BED_HEALTH` | Health below which someone with wounds goes to bed. | share | share | Fixed |
| `FREEZING` | Warmth below which someone who has fallen is carried indoors before anyone treats them. | share of full warmth | share of full warmth | Fixed |
| `SHIVERS` | Warmth from which someone can be counted on to help others, not only themselves. | share of full warmth | share of full warmth | Fixed |
| `DOWN` | How fast someone who has fallen and lies still bleeds, so there is time to carry them in once the fight is over. | share of a standing person's bleeding | share of a standing person's bleeding | Fixed |
| `CLOTS` | How much of the bleeding stops by itself in a day. | share of a fully open wound | share of a fully open wound | Fixed |
| `BAD_HARM` | Health lost in a day to a wound as large as its part that has gone bad. | share | share | Fixed |
| `PLAIN_CARE` | How well a wound can be treated with bare hands and clean water. | share | share | Fixed |
| `SKILL_CARE` | How much better each level of medicine makes it. | share | share | Fixed |
| `HERBS` | How much better herbs make it, once the village has studied them. | share | share | Fixed |
| `STEADY` | How much better a butcher makes it. | share | share | Fixed |
| `BANDAGE_CARE` | How well a wound is treated with a bandage. | share | share | Fixed |
| `ALONE` | How well people treat themselves, beside being treated by someone else. | multiplier | multiplier | Fixed |
| `SCARS` | Size a wound must have reached to leave a scar. | share | share | Fixed |
| `BED_HUNGRY` | Hunger below which someone in bed is brought food. | need points | need points | Fixed |
| `SHOWS` | How far an illness must have gone to show. | share | share | Fixed |
| `BED_SICK` | How far an illness must have gone to put someone in bed. | share | share | Fixed |
| `CATCHES` | How near someone must be to catch an illness. | tiles | tiles | Fixed |
| `DAMP` | Warmth below which the cold may settle in the lungs. | need points | need points | Fixed |
| `HERB_CARE` | How much better herbs make the care of an illness. | share | share | Fixed |
| `APART` | How much farther someone ill goes for a bed apart from the others. | tiles | tiles | Fixed |
| `TREAT_TIME` | Seconds it takes to treat someone. | seconds | seconds | Fixed |

## sim/systems/cast.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `MOST` | How many people are followed. With no more than this in the village, everybody is. |  |  | Fixed |
| `STAYS` | Shortest time in the cast, so that it doesn't flicker. | days | days | Fixed |
| `FAMILY` | Relatives in the village it takes to be the head of a family. | people | people | Fixed |

## sim/systems/comfort.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `EVERY` | Time between two looks at everyone's comfort. | ticks | ticks | Fixed |
| `RICHER` | Share of the way that felt wealth moves toward the real one in a day, when that is higher. | share | share | Fixed |
| `POORER` | The same when it is lower. | share | share | Fixed |
| `KEEPS` | A step is lost only when wealth falls below this much of what it took. | share | share | Fixed |
| `SETTLES` | Share of the way that people get used to a change in their comfort in a day. | share | share | Fixed |
| `HOPES` | How fast what someone expects rises. | comfort points a day | comfort points a day | Fixed |
| `MAKES_DO` | How fast it falls. | comfort points a day | comfort points a day | Fixed |
| `USED_TO` | People also get used to what they have: they come to expect this much less than it. | comfort points | comfort points | Fixed |
| `EASY` | What someone who sleeps anywhere expects, beside others. | share | share | Fixed |
| `PLEASED` | Mood for each point of comfort above what they expect. | mood points | mood points | Fixed |
| `MISSED` | Mood lost for each point below it. | mood points | mood points | Fixed |
| `TIRES` | Days short of what they expect until the loss of mood has doubled. | days | days | Fixed |
| `BEST` | The most mood it can give. | mood points | mood points | Fixed |
| `WORST` | The most it can take, too little to break anyone by itself. | mood points | mood points | Fixed |
| `WORRIED` | Mood at which falling short stops hurting, as people have worse worries. A breakdown takes a lower mood still. | mood points | mood points | Fixed |
| `SETTLED` | Mood from which it hurts in full. | mood points | mood points | Fixed |
| `GRUMBLE` | Mood below which the player is warned, averaged over everyone. | mood points | mood points | Fixed |
| `SHARES` | How much of someone's comfort comes from where they sleep, where they eat, and the village's workplaces. | share | share | Fixed |
| `OUTDOORS` | Comfort of a bed or table out of doors. | comfort points | comfort points | Fixed |
| `ROOMY` | Tiles each piece of furniture needs for a room to feel roomy. | tiles | tiles | Fixed |
| `SNUG` | Air at which a room is as warm as anyone wants; the loss is even down to freezing. | degrees C | degrees C | Fixed |

## sim/systems/country.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `SIZE` | Cells across and down. |  |  | Fixed |
| `HOME` | The village's cell. |  |  | Fixed |
| `PATCHES` | Patches of land scattered over the country, not counting the village's own. | patches | patches | Fixed |
| `WATER` | How high the noise must be for water. | noise, -1 to 1 | noise, -1 to 1 | Fixed |
| `REACH` | How far away a place is put for each of the "days" in its data. | cells | cells | Fixed |
| `PACE` | Cells of easy land that make a day's journey, there and back. |  |  | Fixed |
| `ROUND` | How much longer the way round water takes. | multiplier | multiplier | Fixed |
| `DAYS` | Shortest and longest journey, there and back. | days | days | Fixed |
| `ROOM` | Room each place needs for its name, across and down. | cells | cells | Fixed |
| `MOST` | Most new places at one time. | places | places | Fixed |
| `QUIET` | Shortest time between two of them. | days | days | Fixed |
| `SEARCHES` | Fewest and most times a new place can be searched. |  |  | Fixed |
| `TELLS` | Who tells of a new place, event -> the start of the sentence. |  |  | Fixed |

## sim/systems/craft.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `COAT_KEEPS` | How much of the cold a coat keeps out. | share | share | Fixed |
| `SHABBY` | Wear at which gear is swapped for new if there is any in store. | share | share | Fixed |
| `HUNT_REACH` | How far hunters look for deer. | tiles | tiles | Fixed |
| `STARTLED` | Distance at which deer notice someone and run. | tiles | tiles | Fixed |

## sim/systems/crews.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `TELLS` | Village size from which the game tells the player about crews. | people | people | Fixed |
| `LIKES` | What a passion for the work counts for when choosing, in skill levels. |  |  | Fixed |
| `KEEPS` | What having done it until now counts for, so that crews don't change all the time. | skill levels | skill levels | Fixed |
| `BUSY` | What each other crew someone is in already counts against them. | skill levels | skill levels | Fixed |
| `FIRST` | Priority of the job for its crew. | priority level | priority level | Fixed |

## sim/systems/customs.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `CHILD` | Age below which someone who lives with a custom grows up with it. | years | years | Fixed |
| `LIVED` | How long someone must have lived with it for that. | days | days | Fixed |
| `STRANGE` | How long those who came later go on questioning it. | days | days | Fixed |
| `LAPSE` | Years it loses for each year it is broken in, or not done in. | years | years | Fixed |
| `DIVIDED` | How long ending one divides people. | days | days | Fixed |
| `WORDS` | Chance in a day that two of them have words about it. | share | share | Fixed |
| `OURS` | Mood from a custom someone grew up with, and the most from all of them. | mood points | mood points | Fixed |
| `MOST` | See OURS. | mood points | mood points | Fixed |
| `UPSET` | Mood of someone who grew up with a custom when it is broken, and for how long. | mood points, days | mood points, days | Fixed |
| `UPSET_DAYS` | See UPSET. | days | days | Fixed |
| `GLAD` | Mood of those who questioned it when it ends. | mood points | mood points | Fixed |
| `MENDS` | Rule gained by ending a dark act that had become a custom. | rule points | rule points | Fixed |
| `FEAST_DAY` | Day of the year on which the yearly feast is held: the third of autumn. | days | days | Fixed |
| `FEAST` | Worth of food each person eats at it. | value points | value points | Fixed |
| `PLENTY` | Food below which there is no feast. | days for everyone | days for everyone | Fixed |
| `MERRY` | What the feast does to everyone's mood, and for how long. | mood points, days | mood points, days | Fixed |
| `MERRY_DAYS` | See MERRY. | days | days | Fixed |
| `THANKS` | What it adds to approval. | points | points | Fixed |
| `GOD_HUNGRY` | Food in the god's belly below which people wait for it to eat first, if they feed it first. | share | share | Fixed |
| `WAITS` | How much hungrier they get before they eat anyway. | multiplier | multiplier | Fixed |
| `SOONER` | How much sooner they bring it food then. | share of its belly | share of its belly | Fixed |
| `USED_TO` | How much more willing someone is to do a dark act they grew up with. | share | share | Fixed |

## sim/systems/deeds.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `ADULT` | Age from which someone can be chosen for an act, or carry one out. | years. Never lower it | years. Never lower it | Fixed |
| `OBEYS` | How willing someone must be to do it. | share | share | Fixed |
| `DREAD_EACH` | Dread that each witness adds. | dread points | dread points | Fixed |
| `DREAD_MOST` | The most dread from one act. | dread points | dread points | Fixed |
| `SEES` | How near someone must be to see it. | tiles | tiles | Fixed |
| `LOVED` | Opinion above which someone misses the victim even if they saw nothing. | opinion points | opinion points | Fixed |
| `PATIENCE` | Longest an order waits to be carried out. | days | days | Fixed |
| `TURNS` | Days within which a named person changes because of an act. | days | days | Fixed |
| `LEAVES` | Opinion of the god below which that person leaves instead of only staying away from the shrine. | opinion points | opinion points | Fixed |
| `FEED_ICHOR` | Ichor from feeding someone to the god. | ichor | ichor | Fixed |
| `FULL_DAYS` | How long the god isn't hungry after it. | days | days | Fixed |
| `SACRIFICE_FAITH` | Faith from a sacrifice. | faith | faith | Fixed |
| `SACRIFICE_ICHOR` | Ichor from a sacrifice. | ichor | ichor | Fixed |
| `BLOOD_ICHOR` | Ichor from drawing the god's blood. | ichor | ichor | Fixed |
| `BLOOD_TRUST` | Trust lost by it at once. | share | share | Fixed |
| `BLOOD_CAP` | How much it lowers the most the god can ever trust again. | share | share | Fixed |
| `WEAK_DAYS` | How long giving blood makes someone weak. | days | days | Fixed |
| `WEAK_PACE` | How fast they work while weak. | multiplier | multiplier | Fixed |
| `TITHE_HEALTH` | Health that giving blood costs. | share | share | Fixed |
| `GRAVE_MEAT` | Meat in a grave. | pieces | pieces | Fixed |
| `GRAVE_DAYS` | Age at which a grave is too old to open. | days | days | Fixed |
| `KNOWN` | Rule beyond which people notice what kind of place this is. | rule points | rule points | Fixed |
| `PRIDE` | What that does to their mood. | mood points | mood points | Fixed |
| `KEPT` | Most entries kept in "why". | entries | entries | Fixed |

## sim/systems/den.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `ROOM` | Tiles each place needs for a dog-, horse- and house-sized god. | tiles | tiles | Fixed |
| `NAMES` | What each place is called. |  |  | Fixed |
| `SNUG` | Degrees warmer it feels in its den. | degrees C | degrees C | Fixed |
| `CALM` | How long a night in its den keeps it calm. | days | days | Fixed |
| `SPARE` | Food for each person that must be in store before any is put out for the god. | days | days | Fixed |

## sim/systems/expeditions.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `PARTY` | Fewest and most people in a party. | people | people | Fixed |
| `HOME` | Fewest people who must stay at home. | people | people | Fixed |
| `FOOD` | Worth of the food each person takes for each day. | value points | value points | Fixed |
| `SKILL` | How much each level of skill above or below a middling 5 changes the chance that a choice goes well. | share | share | Fixed |

## sim/systems/factions.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `HOSTILE` | Relation below which a faction raids. | points | points | Fixed |
| `NO_TRADE` | Relation below which a faction won't trade. | points | points | Fixed |
| `GIFT_THANKS` | Relation gained by a gift. | points | points | Fixed |
| `FORGETS` | How much of the way each relation slips back toward where it started, each season. | share | share | Fixed |
| `GIFT_WORTH` | Worth of the food in one gift. | value points | value points | Fixed |

## sim/systems/families.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `HELPS` | Age from which children help with light work. | years | years | Fixed |
| `LIGHT` | What children do. Keys of data/jobs.json. |  |  | Fixed |
| `FOND` | Opinion two people need of each other to become a couple. | opinion points | opinion points | Fixed |
| `GAP` | Most years between partners. | years | years | Fixed |
| `FERTILE` | Age after which nobody has children. | years | years | Fixed |
| `CARRIED` | Days from expecting a child to its birth, for people who age with the calendar. | days | days | Fixed |
| `CROWDED` | Village size above which nobody plans a child. | people | people | Fixed |
| `ENOUGH` | Food needed before a couple plans a child. | days for everyone | days for everyone | Fixed |
| `OLD` | Age from which old age may kill. | years | years | Fixed |
| `OLD_AGE` | Chance of dying in a quarter of a year of life at 75, rising with the square of the years past OLD. | share | share | Fixed |

## sim/systems/feuds.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `BLOOD` | Opinion below which bad blood may become a feud. | opinion points | opinion points | Fixed |
| `STARTS` | Chance that it does, on any one day. | share | share | Fixed |
| `WRONGS` | Wrongs that may start one at once, keys of the ties: hidden food, the last meal taken, a blow, a parting. A theft or a blow is enough between people who aren't friends. |  |  | Fixed |
| `SPARK` | Chance that one of them does, if it leaves them disliking each other. | share | share | Fixed |
| `MOST` | Most feuds at once. | feuds | feuds | Fixed |
| `LOVED` | Opinion below which killing someone's dear one doesn't matter to them. | opinion points | opinion points | Fixed |
| `CLASH` | Chance in a day that the two sides clash, and that a clash comes to blows. | share | share | Fixed |
| `BLOWS` | See CLASH. | share | share | Fixed |
| `NEAR` | How near they must be for it. | tiles | tiles | Fixed |
| `LEADER` | Chance in a day that a leader who takes no side ends it, and what each level of speech adds. | share | share | Fixed |
| `SPEECH` | See LEADER. | share | share | Fixed |
| `TOGETHER` | Chance that getting through a danger or a death together ends it. | share | share | Fixed |
| `TRUCE` | Opinion the two sides have of each other at least, once it is over. | opinion points | opinion points | Fixed |
| `CLOSE` | Kin who join in. |  |  | Fixed |

## sim/systems/forms.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `_acts` | Actions of each form, form -> what acts() returns. | none | filled as each form is first needed | acts(). |

## sim/systems/giant.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `WIDTHS` | Width of its body, for each size. | tiles | tiles | Fixed |
| `MIGHT` | How much faster than a raider it breaks something, for each size. | multiplier | multiplier | Fixed |
| `REACH` | How far past its body it can reach. | tiles | tiles | Fixed |
| `PATIENCE` | How long it whines before it pushes through. | days | days | Fixed |
| `MILD` | How long after growing it breaks nothing. | days | days | Fixed |
| `PEN` | An area with fewer tiles than this shuts it in. | tiles its middle can be on | tiles its middle can be on | Fixed |
| `HUNGRY` | Food in its belly below which it badly wants food. | need points | need points | Fixed |
| `LONELY` | Company below which it badly wants its caretaker. | need points | need points | Fixed |
| `TREE` | How hard a tree is to push over, beside a wall's 10. | seconds for a raider | seconds for a raider | Fixed |

## sim/systems/government.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `ADULT` | Age from which people vote, lead and may leave by themselves. | years | years | Fixed |
| `OLD` | Age from which people no longer count as workers under the food law. | years | years | Fixed |
| `UNREST` | Approval below which people leave. | points | points | Fixed |
| `IMPOSED` | Approval lost by putting someone in charge whom people didn't choose. | points | points | Fixed |
| `HUNGER_COST` | Approval lost each time someone goes without food. | points | points | Fixed |
| `SETTLES` | How much of the way approval moves in a day toward what mood, laws and leader give. | share | share | Fixed |
| `SPEECH` | Approval for each level of the leader's speech above or below a middling 5. | points | points | Fixed |
| `TALKS` | Practice in speaking that leading gives each day. | seconds | seconds | Fixed |
| `SHORT_DAYS` | Food below which the food law applies. | days for everyone | days for everyone | Fixed |
| `WAITS` | How much hungrier those who eat last must be before they eat. | multiplier | multiplier | Fixed |
| `EARLY` | Time of day when work stops under short hours. | share of a day | share of a day | Fixed |
| `LATE` | Time of day when work stops under long hours. | share of a day | share of a day | Fixed |
| `CONFINED` | How long someone is confined. | days | days | Fixed |
| `HATES` | Opinion below which an argument may end in a blow, and below which a hot temper needs less. | opinion points | opinion points | Fixed |
| `BLOW` | Chance that such an argument does. | share | share | Fixed |

## sim/systems/groom.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `CREW` | People it takes at once, for each size of body. | people | people | Fixed |
| `MATS` | How fast its coat mats. | share a day | share a day | Fixed |
| `SHABBY` | Coat below which people groom it. | share | share | Fixed |
| `SORE_BELOW` | Coat below which sores come, and above which they heal. | share | share | Fixed |
| `SORES` | Sores gained in a day below that, and healed in a day above SHABBY. | share a day | share a day | Fixed |
| `HURTS` | Sores that it minds. | share | share | Fixed |
| `WORK` | Work in one grooming, for each person it takes. | seconds | seconds | Fixed |
| `WAITS` | How long someone waits beside it for the others. | seconds | seconds | Fixed |

## sim/systems/growing.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `SCALES` | Size it is drawn at, for each size of body. | multiplier | multiplier | Fixed |
| `APPETITES` | The most people's portions it eats in a day, for each size of body. | portions | portions | Fixed |
| `PORTION_A_YEAR` | Portions added by each year of age, until its size's limit. | portions a year | portions a year | Fixed |
| `GREED` | How much more a Devourer eats. | share | share | Fixed |
| `MENDS_AT` | Age from which it works miracles by itself. | years | years | Fixed |
| `MENDS_NEAR` | How near someone hurt must be. | tiles | tiles | Fixed |
| `MENDS_MARK` | Mark its own miracle leaves. | Mark points | Mark points | Fixed |
| `MENDS_REST` | Time between two of its own miracles. | days | days | Fixed |
| `MENDS_COST` | Hunger that one costs it. | need points | need points | Fixed |
| `FESTIVAL` | The mood that the festival leaves. | mood points | mood points | Fixed |

## sim/systems/happenings.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `REST` | Events that must pass before one can come again. | events | events | Fixed |
| `MERCY` | Days after a death in which nothing bad comes. | days | days | Fixed |
| `DRY` | How fast crops far from water grow in a dry summer. | multiplier | multiplier | Fixed |
| `NEAR_WATER` | How near water must be to keep a field from drying out. | tiles | tiles | Fixed |
| `SPREADS` | Chance each day that blight passes from a rotting tile to a crop close by. | share | share | Fixed |
| `BLIGHT_REACH` | How far blight can pass. | tiles | tiles | Fixed |
| `RAT_DAYS` | Food above which rats come and which they leave alone. | days for everyone | days for everyone | Fixed |
| `RATS_EAT` | Share of the food above RAT_DAYS that rats eat each day, half as much on a shelf or below ground. | share | share | Fixed |
| `LONG_WINTER` | How much colder a long winter is. | degrees C | degrees C | Fixed |
| `FIRE_SPREADS` | Chance each day that fire passes from a burning tree to one close by, as far as blight can. | share | share | Fixed |
| `FIRE_MOST` | Most trees that burn at once. | trees | trees | Fixed |
| `FIRE_FAR` | How far from the egg a fire starts. | tiles | tiles | Fixed |
| `FIRE_FRONT` | How far around that point trees burn on the first day. | tiles | tiles | Fixed |
| `FLOOD` | How far from its banks high water gets, one tile more each day. | tiles | tiles | Fixed |
| `WASHED` | Share of a stack of food on the ground that high water carries off in a day. | share | share | Fixed |
| `DUSTY` | How fast people work outdoors in a year of dust. | multiplier | multiplier | Fixed |
| `BURIES` | Share of the crops without shelter that dust buries in a day. | share | share | Fixed |
| `LEE` | How near a wall, a fence, a tree or a rock must be to shelter a crop. | tiles | tiles | Fixed |
| `BAD_AIR` | Chance each day of bad air that people fall ill, and how many there are for each one who does. | share, people | share, people | Fixed |
| `BREATHE` | See BAD_AIR. | people | people | Fixed |

## sim/systems/heirlooms.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `MENDS` | Skill in crafting needed to mend one. | levels | levels | Fixed |
| `PROUD` | What carrying one does for a mood. | mood points | mood points | Fixed |
| `SOLD` | What selling one does to its owner's mood, and to those who are fond of them. | mood points | mood points | Fixed |
| `HURTS` | How long that lasts. | days | days | Fixed |
| `QUARREL` | Chance that two people with an equal claim fall out over it, if they aren't friends. | share | share | Fixed |
| `FRIENDS` | Opinion from which people don't. | opinion points | opinion points | Fixed |
| `WAITS` | Days after a death without a wake until it passes on anyway. | days | days | Fixed |
| `LINES` | Most lines a story keeps, besides its first. | lines | lines | Fixed |
| `DEAR` | How much dearer an heirloom is than another thing as good. | multiplier | multiplier | Fixed |

## sim/systems/lineage.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `PASSES` | Share of the god's feelings for its parents that a child starts with. Theirs pass on to their own children in the same way. |  |  | Fixed |
| `KNOWS_FROM` | Youngest grandchild that the god recognises. | years | years | Fixed |
| `NEAR` | How near it must be. | tiles | tiles | Fixed |
| `KNOWN` | How much it likes them then, and they it. | opinion points | opinion points | Fixed |
| `HOME` | What sleeping in a dead parent's bed does for a mood, and for how long. | mood points, days | mood points, days | Fixed |
| `MARKED` | What the last founder's death does to everyone's mood, and for how long. | mood points, days | mood points, days | Fixed |

## sim/systems/lives.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `FOLLOWS` | Youngest that follows the grown-ups around. | years | years | Fixed |
| `NEAR` | How near a child must be to see what someone does. | tiles | tiles | Fixed |
| `FAR` | How far a child goes to follow someone. | tiles | tiles | Fixed |
| `STAYS` | How long a child follows at a time. | seconds | seconds | Fixed |
| `APART` | Time between a child's follows, and between an old one's tries at peace. | days | days | Fixed |
| `COPIES` | What a child learns from copying, beside doing it. | multiplier | multiplier | Fixed |
| `KEPT_FROM` | Skills nobody lets a child copy. |  |  | Fixed |
| `LIKES` | Opinion a child needs of someone to follow them. | opinion points | opinion points | Fixed |
| `KNOWS` | Level in their trade that a grown child has at least. | skill levels | skill levels | Fixed |
| `TAKES_UP` | Work priority their trade gets, unless it has a better one. | priority level | priority level | Fixed |
| `SLOWS` | What each year past Families.OLD takes from pace, and the least that is left. | share | share | Fixed |
| `WISER` | What each of those years adds to their teaching, and the most it can add. | share | share | Fixed |
| `SOFTER` | How much better both think of each other after one talk. | opinion points | opinion points | Fixed |
| `ENDS` | Chance that one talk ends a feud. | share | share | Fixed |

## sim/systems/losses.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `AT_ONCE` | Chance that a wound large enough costs the part at once. | share | share | Fixed |
| `ROTS` | Chance that a wound gone bad costs a finger, or a foot, in a day. | share a day | share a day | Fixed |
| `ROT_SIZE` | Smallest wound that can cost a part by going bad. | share | share | Fixed |
| `USED` | What a year of practice leaves of the penalty. | multiplier | multiplier | Fixed |
| `AIDED` | What a hook or wooden foot leaves of it. | multiplier | multiplier | Fixed |
| `GRIEF` | How long it weighs on them. | days | days | Fixed |

## sim/systems/matters.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `WAIT` | Days the player has to answer. | days | days | Fixed |
| `REST` | Matters that must pass before one can come again. | matters | matters | Fixed |
| `LATE` | Years after which something comes up every season, and the past comes back. | years | years | Fixed |
| `PAST` | Chance that it is something from the past then, if there is anything. | share | share | Fixed |
| `AGO` | How long ago that must have been. | days | days | Fixed |
| `TALKS` | Opinion of `about` "folk" below which they don't come to talk. | relation points | relation points | Fixed |

## sim/systems/migrants.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `FULL` | Village size at which nobody new comes. Groups grow rarer on the way there. | people | people | Fixed |
| `ROOMY` | Village size up to which groups come as often as they ever will. | people | people | Fixed |
| `WAIT` | Days a group waits for an answer. | days | days | Fixed |
| `MOST` | Most people in one group. | people | people | Fixed |
| `FAMILY` | Chance that two in a group are family. | share | share | Fixed |
| `EDGE` | How far from the egg they come in. | tiles | tiles | Fixed |

## sim/systems/miracles.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `TOP` | The most Mark anyone can have for now. | Mark points | Mark points | Fixed |
| `REACH` | How far from the god or a shrine a miracle can work. | tiles | tiles | Fixed |
| `DISTRUST` | The most that a lack of trust adds to a price. | share | share | Fixed |
| `WILLING` | Devotion below which someone awake refuses to be touched. | share | share | Fixed |
| `DYING_WILLING` | How much less devotion is enough for someone who is dying. | share | share | Fixed |
| `DYING` | Health below which someone counts as dying. | share | share | Fixed |
| `MENDED` | Health that Mend leaves someone with, at least. | share | share | Fixed |
| `FORCED` | Rule lost by forcing a miracle on someone. | rule points | rule points | Fixed |
| `SAVED` | Rule gained by saving someone who was dying and didn't refuse. | rule points | rule points | Fixed |
| `MISREAD` | Chance that a dream is misread. | share | share | Fixed |
| `FEAR` | Chance that someone who sees Fire fears the god from then on. | share | share | Fixed |
| `BURN` | How large the burns from Fire are at most. | share of a body part | share of a body part | Fixed |
| `RAIN_GROWS` | How much faster plants grow in the god's rain. | multiplier | multiplier | Fixed |
| `LEVEL_HEALS` | Extra healing for each level of the Mark. | share of normal healing | share of normal healing | Fixed |
| `BONDS_FADE` | How much of every opinion fades in a day for someone Changed. Bound people lose twice as much. | share | share | Fixed |
| `BOUND_MOOD` | Mood below which someone Bound can't fall, so they never break down. | mood points | mood points | Fixed |
| `DEAR` | Opinion above which a relationship can be taken by the Mark. | opinion points | opinion points | Fixed |
| `FEAR_REACH` | How near the god someone who fears it is uneasy. | tiles | tiles | Fixed |

## sim/systems/missions.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `MOST` | The most missions open at once. | missions | missions | Fixed |
| `PLEAD` | Health below which someone who loves them prays for a life. | share | share | Fixed |
| `SAVED` | Health at which that prayer is answered. | share | share | Fixed |
| `LOVES` | Opinion from which someone prays for another. | opinion points | opinion points | Fixed |
| `VIAL` | Ichor in a vial. | ichor | ichor | Fixed |
| `HURT` | Chance that someone sent away comes back hurt. | share | share | Fixed |
| `EDGE` | How near the edge of the map the god must get to see over it. | tiles | tiles | Fixed |
| `SHOWN` | Trust won by showing the god what it wants to see. | share | share | Fixed |
| `ADULT` | Age from which someone can be sent away alone. | years | years | Fixed |

## sim/systems/mortal.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `WARNS` | Health at which it is said to be hurt, and in danger. | share | share | Fixed |
| `WELL` | Health it must be back at before it counts as well. | share | share | Fixed |
| `BLED` | Health that blows not meant to kill can't take. | share | share | Fixed |
| `HEALS` | Health it gets back in a day while it isn't starving. | share | share | Fixed |
| `STARVES` | Health it loses in a day with an empty belly. | share | share | Fixed |
| `BLEEDS` | Most health its wounds cost in a day, however many they are, so that there is time to nurse it. | share | share | Fixed |
| `DRAINS` | Health that drawing its blood takes for a long time; a bigger body gives it more easily. | share | share | Fixed |
| `REFILLS` | How much of that comes back each season. | share | share | Fixed |
| `EMPTY` | Drained by this much, it dies. | share | share | Fixed |
| `NURSED` | Health below which people nurse it. | share | share | Fixed |
| `NURSES` | Most nurses at once. | people | people | Fixed |
| `NURSE` | Health it gets back in a day for each nurse. | share | share | Fixed |
| `SITS` | How long one sits with it. | seconds | seconds | Fixed |
| `LOVES` | What someone must think of it to stand in front of it. | opinion points | opinion points | Fixed |
| `SHIELDS` | Most who do at once. | people | people | Fixed |
| `RUNS` | How far they come from. | tiles | tiles | Fixed |
| `ROPES` | Raiders with ropes that it takes to slow it, how near, and what is left of its pace. | raiders, tiles, share | raiders, tiles, share | Fixed |
| `TORCHES` | Share of such raiders' blows that are torches. | share | share | Fixed |
| `LIES` | Days the body lies there. | days | days | Fixed |
| `PRICE` | Ichor the egg needs before it hatches. | ichor | ichor | Fixed |
| `DRINKS` | Most of it that the egg takes in a day. | ichor | ichor | Fixed |
| `FAITH` | Faith it takes instead of each ichor that the shrine doesn't have, as no god is there to make more. | faith | faith | Fixed |
| `GRIEF` | How its death weighs on everyone at least, and what each point of fondness adds. | mood points | mood points | Fixed |
| `WEIGHS` | How long it weighs. | days | days | Fixed |
| `MOURNS` | How long everyone mourns, and how fast they work meanwhile. | days, multiplier | days, multiplier | Fixed |
| `WITHOUT` | What a village that wants no god thinks of every day. | mood points | mood points | Fixed |

## sim/systems/nerve.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `COVER` | Chance to hit someone behind cover, from farther than arm's reach. | multiplier | multiplier | Fixed |
| `HEIGHT` | Chance to hit from beside a watchtower. | multiplier | multiplier | Fixed |
| `DARK` | Chance to hit someone in the dark. | multiplier | multiplier | Fixed |
| `LIGHT` | How far the light of a fire reaches. | tiles | tiles | Fixed |
| `CLOSE` | Distance beyond which cover counts. | tiles | tiles | Fixed |
| `SEES` | How far off someone sees a friend fall. | tiles | tiles | Fixed |
| `SHAKES` | Chance to run when someone falls near, and what each level of fighting takes off it. | share | share | Fixed |
| `STEADY` | See SHAKES. | share | share | Fixed |
| `TRUSTED` | Opinion that makes someone worth standing by. | opinion points | opinion points | Fixed |
| `BESIDE` | How near they must stand. | tiles | tiles | Fixed |
| `RUNS` | How long someone runs. | days | days | Fixed |

## sim/systems/prisoners.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `ADULT` | Age from which someone can be held, or guard them. | years. Never lower it | years. Never lower it | Fixed |
| `LIVES` | Chance that a raider who goes down lives long enough to be found. | share | share | Fixed |
| `BLEEDS` | How long they last on the ground. | days | days | Fixed |
| `LOOSE` | How long someone without a cell waits before they walk off. | days | days | Fixed |
| `BIND` | How long binding their wounds takes. | seconds | seconds | Fixed |
| `HUNGER` | Hunger in a day. | share of a full belly | share of a full belly | Fixed |
| `HUNGRY` | Hunger below which someone brings food. | share | share | Fixed |
| `STARVES` | Health lost in a day without food, and won back in a day with it. | share | share | Fixed |
| `MENDS` | See STARVES. | share | share | Fixed |
| `CARED` | What a day of being fed adds to care, and a day without takes off. | share | share | Fixed |
| `NEGLECT` | See CARED. | share | share | Fixed |
| `TALK` | How far one talk wins them over, and what each level of speech adds. | share | share | Fixed |
| `SPEECH` | See TALK. | share | share | Fixed |
| `ESCAPES` | Chance in a day that someone badly treated, or put to work, gets away. | share | share | Fixed |
| `ANSWER` | Days until their people answer. | days | days | Fixed |
| `RANSOM` | What a ransom is worth. | value points; one piece of wood is worth 1 | value points; one piece of wood is worth 1 | Fixed |
| `HATES` | Relation below which their people pay nothing. | relation points | relation points | Fixed |
| `THEIRS` | What each choice does to how their people see the village. | relation points | relation points | Fixed |
| `TOIL` | What a day of work does to it. | relation points | relation points | Fixed |
| `RULE` | What each choice does to the village's rule. | rule points | rule points | Fixed |
| `KIND` | Traits of those who mind seeing someone made to work, or go hungry. |  |  | Fixed |
| `JOBS` | Work they can be put to. |  |  | Fixed |

## sim/systems/quality.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `NAMES` | Names of the grades. "" is plain, which goes without saying. |  |  | Fixed |
| `EFFECT` | How much each grade does, beside plain. | multiplier | multiplier | Fixed |
| `LIFE` | How long each lasts and what it is worth, beside plain. | multiplier | multiplier | Fixed |
| `STEPS` | Points from which work is plain, good and fine. A point is a level of the maker's skill, or as much help as one. | points | points | Fixed |
| `LUCK` | How far luck moves a piece of work up or down, as a standard deviation. | points | points | Fixed |
| `ROOM` | What the right room for the work gives. | points | points | Fixed |
| `DARK` | What working in the dark, with no fire near, takes. | points | points | Fixed |
| `MOOD` | What the best or worst mood gives or takes. | points | points | Fixed |
| `MASTER` | Skill from which someone may make a masterwork. | levels | levels | Fixed |
| `CHANCE` | Chance of one for each level from there on. | share | share | Fixed |
| `SWAP` | How much better something must be before people swap what they have for it. | multiplier | multiplier | Fixed |

## sim/systems/raids.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `CROWD` | How many people beyond the first eight bring one more raider. | people | people | Fixed |
| `LOSSES` | Share of a group that has to fall before the rest give up. | share | share | Fixed |
| `STAY` | How long a group stays at most. | days | days | Fixed |
| `SEEN` | How long before they arrive someone sees them coming, and with a watchtower. | days | days | Fixed |
| `SEEN_FAR` | See SEEN. | days | days | Fixed |
| `TURNS` | How near someone awake must be for a raider to turn on them. | tiles | tiles | Fixed |
| `LOAD` | Pieces one raider carries off. | pieces | pieces | Fixed |
| `BLED` | Health at which the hatchling counts as beaten, and they leave with its blood. | share | share | Fixed |
| `MEND_BELOW` | Outdoor temperature below which broken walls are mended at once. | degrees C | degrees C | Fixed |
| `THIEVES` | Share of attacks after the first that are one thief at night. | share | share | Fixed |

## sim/systems/reckonings.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `ADULT` | Age from which someone asks, follows or fights. | years. Never lower it | years. Never lower it | Fixed |
| `SILENT` | Days after the act before anyone speaks of it. | days | days | Fixed |
| `FEAR` | Dread at which nobody dares to. | dread points | dread points | Fixed |
| `FRIGHT` | Dread from frightening them. | dread points | dread points | Fixed |
| `CRUEL` | Rule lost by it. | rule points | rule points | Fixed |
| `HONEST` | Rule gained by telling the truth. | rule points | rule points | Fixed |
| `ADMITS` | Approval that telling the truth, or a trial, costs. | points | points | Fixed |
| `SORRY` | Chance that saying sorry is enough, with a leader of middling speech. | share | share | Fixed |
| `SPEECH` | What each level of the leader's speech above or below 5 adds to it. | share | share | Fixed |
| `AGAIN` | How long before someone can say sorry for the same thing again. | days | days | Fixed |
| `HOLLOW` | How much less often saying sorry is enough for each time the village has done the same again since. | share | share | Fixed |
| `STONE` | Stone for a memorial. | pieces | pieces | Fixed |
| `SHUT` | How long whoever stands trial is shut away. | days | days | Fixed |
| `BREWS` | How long a revolt brews. | days | days | Fixed |
| `CROWD` | Fewest people who make a revolt, with whoever leads it. | people | people | Fixed |
| `MANY` | Share of the adults it takes, if that is more. | share | share | Fixed |
| `FOLLOWS` | How far someone must be moved to follow. | share | share | Fixed |
| `HEIRS` | What remembering an old wrong oneself adds to it, and having seen a dark act within the last half year. | share | share | Fixed |
| `SAW` | See HEIRS. | share | share | Fixed |
| `FAINT` | What it adds to be a grandchild of a victim, close family of one, or at feud with the leader. | share | share | Fixed |
| `FAMILY` | See FAINT. | share | share | Fixed |
| `FEUD` | See FAINT. | share | share | Fixed |
| `SOUR` | What approval near 0 adds for someone unhappy, and less the nearer it is to 50. | share | share | Fixed |
| `RULED` | How much the village's rule at its worst adds, and at its best takes away. | share | share | Fixed |
| `PATIENT` | Seasons someone looks for others before they leave. | seasons | seasons | Fixed |
| `FIGHT` | Longest that a fight lasts. | days | days | Fixed |
| `YIELDS` | Health below which someone gives up in it. | share | share | Fixed |
| `BROKEN` | Share of a side still standing below which it has lost. | share | share | Fixed |
| `CRUSHED` | Dread and rule from putting a revolt down. | dread points, rule points | dread points, rule points | Fixed |
| `BLOODY` | See CRUSHED. | rule points | rule points | Fixed |
| `WOUNDED` | Days within which a death counts as caused by the fight. | days | days | Fixed |
| `KEPT` | How long a wrong is kept once nobody here remembers it or it was settled. | days | days | Fixed |
| `RELIEF` | Mood of someone whose wrong was settled, and for how long. | mood points, days | mood points, days | Fixed |
| `RELIEF_DAYS` | See RELIEF. | days | days | Fixed |

## sim/systems/research.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `SITTING` | Work in one sitting at the desk. | seconds | seconds | Fixed |
| `WATERED` | How fast crops grow with irrigation. | multiplier | multiplier | Fixed |
| `SMOKED` | How fast food spoils once people smoke it. | multiplier | multiplier | Fixed |

## sim/systems/rooms.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `MIXED` | Type of a room with furniture for several types. |  |  | Fixed |

## sim/systems/ruins.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `WAITS` | Fewest and most days until someone comes. Nobody comes in winter. | days | days | Fixed |
| `COME` | Fewest and most who come. | people | people | Fixed |
| `BRINGS` | What each brings: an item and how many. | pieces | pieces | Fixed |
| `FALLS` | Chance each day that something made of wood falls down. | share | share | Fixed |
| `WEEDS` | Chance each day that a weed comes up on a bare tile near the village, and how far from the egg. | share, tiles | share, tiles | Fixed |
| `FORAGES` | Hunger it never falls below while it is alone, as it finds its own food. | need points | need points | Fixed |
| `LICKS` | How well it looks after its own wounds. | care, as a healer's | care, as a healer's | Fixed |
| `PEACE` | Days without raiders and wolves from any day on which nobody lives here: there is nothing to take. | days | days | Fixed |
| `KIND` | How gentle it must be to welcome them, and how cruel to frighten them. | score | score | Fixed |
| `CRUEL` | See KIND. | score | score | Fixed |
| `GIVES` | Food a kind one brings, in pieces for each of them. |  |  | Fixed |
| `FIRST` | What they think of it then: after a welcome, and after a fright. | opinion points | opinion points | Fixed |
| `FELT` | What that does to their mood, and how long. | mood points, days | mood points, days | Fixed |

## sim/systems/serpent.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `LENGTH` | Tiles of body behind its head, for each size. | tiles | tiles | Fixed |
| `RING` | How far from what it guards its coils lie, for each size. | tiles | tiles | Fixed |
| `CLIMB` | How fast people climb over it. | multiplier | multiplier | Fixed |
| `WATCH` | How long it keeps watch. | days | days | Fixed |
| `FULL` | How full it eats itself. | need points | need points | Fixed |

## sim/systems/shelter.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `SIDE` | Degrees warmer it is at its side, for each size of body. | degrees C | degrees C | Fixed |
| `COLD` | Air colder than this makes its side worth it. | degrees C | degrees C | Fixed |
| `SEEKS` | Warmth below which someone caught in a storm looks for it. | need points | need points | Fixed |
| `FAR` | How far they would go. | tiles | tiles | Fixed |

## sim/systems/skills.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `TOP` | Highest level. |  |  | Fixed |
| `PLAIN` | Level at which work goes at its plain pace, and what someone nobody knows anything about is taken to have. |  |  | Fixed |
| `PACE` | Extra pace for each level above PLAIN, and less for each below. | share | share | Fixed |
| `KEPT` | Days without use before a skill starts to fade. | days | days | Fixed |
| `MASTERIES` | Levels that get a line in the chronicle. |  |  | Fixed |

## sim/systems/slime.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `DRAWS` | Illness that passes into it from one person, of their own and as its own. | share, as in Body | share, as in Body | Fixed |
| `TAKES` | See DRAWS: how much sicker that makes it. | share | share | Fixed |
| `SOUR` | Illness in it above which it takes no more, and that spoils its temper. | share | share | Fixed |
| `CLEARS` | Illness it gets rid of in a day. | share a day | share a day | Fixed |
| `TASTES` | How ill someone must be before it comes. | share, as in Body | share, as in Body | Fixed |
| `FAR` | How far it goes to someone ill, to a burning tree and to a fire it means to sit on. | tiles | tiles | Fixed |
| `TIMES` | Time it takes to put out trees or a fire, and to draw an illness out. | seconds | seconds | Fixed |
| `COVERS` | Burning trees it covers past its body. | tiles | tiles | Fixed |
| `BITES` | Most pieces it dissolves at once, for each size. | pieces | pieces | Fixed |
| `KEEPS` | How much longer food keeps near it, and how near. | multiplier of how fast it spoils, tiles | multiplier of how fast it spoils, tiles | Fixed |
| `NEAR` | See KEEPS. | tiles | tiles | Fixed |
| `BECOMES` | Share of it that one day's food replaces, and how far that day's food moves its nature. | share, temperament points | share, temperament points | Fixed |
| `SHAPES` | See BECOMES. | temperament points | temperament points | Fixed |

## sim/systems/squads.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `COUNT` | Squads there can be. |  |  | Fixed |
| `CANCEL` | What the button that cancels an order says about itself. |  |  | Fixed |
| `ADULT` | Age from which people may fight. | years | years | Fixed |
| `NOTICE` | How near an enemy must be before people act on it. | tiles | tiles | Fixed |
| `WAKES` | How near it must be to wake sleepers. | tiles | tiles | Fixed |
| `SHAKEN` | Health below which people who weren't called up run instead of fighting. | share | share | Fixed |
| `BEATEN` | Health below which a creature gives up and leaves. | share | share | Fixed |
| `CHASE` | Longest that anyone chases one enemy before looking around again. | seconds | seconds | Fixed |
| `FULL` | Food pieces a wolf eats before it has had enough. | pieces | pieces | Fixed |
| `BITE` | Pieces it eats at a time, and how long that takes. | pieces, seconds | pieces, seconds | Fixed |
| `BITE_TIME` | See BITE. | seconds | seconds | Fixed |
| `PROWL` | How long wolves stay. | days | days | Fixed |
| `DUSK` | Time of day at which wolves come, and howl the evening before. | share of the day | share of the day | Fixed |
| `BUSY` | Tasks that a new enemy doesn't interrupt. |  |  | Fixed |
| `FISTS` | What someone fights with when they have no weapon. |  |  | Fixed |
| `PRACTICE` | What one blow teaches, as if it were this much work. | seconds | seconds | Fixed |
| `SHOCK` | Health lost at once to a blow, beside what bleeding costs later. | share of the wound's size | share of the wound's size | Fixed |

## sim/systems/strain.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `LOW` | Mood below which someone starts to break. | mood points | mood points | Fixed |
| `BETTER` | Mood above which it passes by itself. | mood points | mood points | Fixed |
| `WARNING` | How long it shows before it comes. | days | days | Fixed |
| `LASTS` | How long a breakdown lasts. | days | days | Fixed |
| `REST` | How long after one the next can start. | days | days | Fixed |
| `NEEDS` | What the needs that move a mood are called when they are what's wrong. |  |  | Fixed |
| `FORMS` | Which form a trait leads to. |  |  | Fixed |
| `FRIEND` | Opinion a friend needs to come and talk. | opinion points | opinion points | Fixed |
| `NEAR` | How far a friend comes. | tiles | tiles | Fixed |
| `TALK` | How long the talk takes. | seconds | seconds | Fixed |
| `HELPS` | Chance that a talk helps, and what each level of speech adds. | share | share | Fixed |
| `SPEECH` | See HELPS. | share | share | Fixed |
| `AGAIN` | How long a friend waits after a talk that didn't help. | days | days | Fixed |
| `LIFT` | What a talk that helps does to their mood. | mood points | mood points | Fixed |
| `BINGE` | Meals someone eats while breaking down. | pieces | pieces | Fixed |
| `BLOW` | Size of the bruise from a blow in a brawl. | share | share | Fixed |

## sim/systems/strength.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `TREES` | Trees it carries at once, for each size. | trees | trees | Fixed |
| `WOODPILE` | Wood in store below which it takes trees nobody marked, for each size, and how far from itself it looks for them. | pieces of wood, tiles | pieces of wood, tiles | Fixed |
| `ROAMS` | See WOODPILE. | tiles | tiles | Fixed |
| `PULLS` | Time to pull a tree out of the ground. | seconds | seconds | Fixed |
| `PLOUGHS` | Time to plough everything within its reach. | seconds | seconds | Fixed |
| `FASTER` | How much faster a ploughed field ripens. | multiplier | multiplier | Fixed |
| `WATCH` | How long it lies in a gap it was shown. | days | days | Fixed |
| `BITE` | Time between bites while it blocks the way. The wounds are those of bare hands, larger with its size. | multiplier | multiplier | Fixed |
| `GAP` | A gap is a tile with something solid this near on two opposite sides. | tiles | tiles | Fixed |

## sim/systems/teaching.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `APPRENTICE` | Youngest apprentice. | years | years | Fixed |
| `PUPIL` | Youngest pupil at the school bench. | years | years | Fixed |
| `BETTER` | How much better a master must be to teach someone. | skill levels | skill levels | Fixed |
| `OFFERS` | How many masters the card offers. |  |  | Fixed |
| `NEAR` | How near their master an apprentice learns faster from their own work. | tiles | tiles | Fixed |
| `BESIDE` | How much faster that is. | multiplier | multiplier | Fixed |
| `WATCHING` | What watching a master at work teaches, beside doing it oneself. | multiplier | multiplier | Fixed |
| `SITTING` | Longest that an apprentice watches at a time. | seconds | seconds | Fixed |
| `SHORT` | Shortest sitting that brings them closer. | seconds | seconds | Fixed |
| `APART` | Time between sittings. | days | days | Fixed |
| `CLOSER` | How much closer one sitting brings the two. | opinion points | opinion points | Fixed |
| `LESSON` | How long a lesson at the bench lasts. | seconds | seconds | Fixed |
| `TAUGHT` | What a lesson teaches each pupil, beside doing the thing oneself. | multiplier | multiplier | Fixed |
| `HOURS` | Hours in which there are lessons. | share of a day, from and to | share of a day, from and to | Fixed |

## sim/systems/temper.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `LEAST` | Self-control it hatches with, and never falls below. | share | share | Fixed |
| `GROWS` | Self-control lost when its body grows. | share | share | Fixed |
| `LEARNS` | Self-control gained each time it is talked down. | share | share | Fixed |
| `EASY` | Self-control gained each day with a caretaker who is neither harsh nor hot-tempered. | share a day | share a day | Fixed |
| `RISES` | Anger gained in a day from each unmet need. | share a day | share a day | Fixed |
| `COOLS` | Anger lost in a day when nothing is wrong, and once more after a night in its den. | share a day | share a day | Fixed |
| `WARNS` | How long it growls before a tantrum. | seconds | seconds | Fixed |
| `HAND` | Anger that a stroke, a meal and being held back take away, and that a slap adds. | share | share | Fixed |
| `LETS_GO` | Anger below which it gives up on a tantrum. | share | share | Fixed |
| `SMASHES` | Things it smashes in a tantrum, for each size of body. | things | things | Fixed |
| `LASTS` | How long a tantrum can last. | seconds | seconds | Fixed |
| `LOOKS` | How far it looks for something to smash. | tiles | tiles | Fixed |
| `KNOCK` | Size of the wound of someone its tail hits. | share, as in Body.hurt() | share, as in Body.hurt() | Fixed |

## sim/systems/trade.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `STAY` | Days a trader stays. | days | days | Fixed |
| `KINDS` | Kinds of goods a trader brings. | kinds | kinds | Fixed |
| `VISIT` | How much more a trader who came all the way asks. | multiplier | multiplier | Fixed |
| `PAYS` | What a settlement pays for something it is short of, something it wants, and anything else. | share of its worth | share of its worth | Fixed |
| `SPEECH` | How much each level of the best speaker's skill above or below a middling 5 takes off what is asked. | share | share | Fixed |
| `THANKS` | Relation gained for each point of worth bought. | points | points | Fixed |
| `PARTY` | Fewest and most people in a caravan. | people | people | Fixed |
| `CARRY` | Most pieces one person can carry, each way. | pieces | pieces | Fixed |
| `ROBBED` | Share of the goods that robbers take. | share | share | Fixed |
| `TOOLS` | How much faster someone with old-world tools works. | share | share | Fixed |
| `PRACTICE` | How much a lesson in bargaining each trade is. | seconds of practice | seconds of practice | Fixed |

## sim/systems/trials.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `MOST` | Most traits one person has. | traits | traits | Fixed |
| `GIFTS` | The three. |  |  | Fixed |
| `BORN` | Chance that someone is born with one of the three. | share | share | Fixed |
| `STARVED` | Days of hunger that make a survivor. | days | days | Fixed |
| `DARK` | Dark acts that make a butcher. | acts | acts | Fixed |
| `HOLLOW` | Chance that a loss leaves someone hollow, and what each friend takes off it. | share | share | Fixed |
| `FRIENDS` | See HOLLOW. | share | share | Fixed |
| `FOND` | Opinion that makes a friend here. | opinion points | opinion points | Fixed |
| `BORED` | Days of the same work that bore a quick study. | days | days | Fixed |
| `DOUBTS` | Devotion below which someone distrusts the godtouched. | share | share | Fixed |

## sim/systems/vats.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `FINDS` | Chance that a party finds the husk, by the kind of place it went to. | share of trips | share of trips | Fixed |
| `DIGS` | Chance that it turns up under a ruin that someone clears. | share of ruins | share of ruins | Fixed |
| `ICHOR` | Ichor that one vatborn takes. | ichor | ichor | Fixed |
| `GROWS` | Time one takes to grow. | days | days | Fixed |
| `NAMED` | The vatborn from which one says a name. | vatborn grown | vatborn grown | Fixed |
| `WAKES` | Chance in a day that one wakes after that, the day it is grown included, so that using them at once doesn't avoid it. | share | share | Fixed |
| `WAITS` | How long someone awake waits for an answer before they walk off. | days | days | Fixed |
| `DISLIKE` | What each step of "known" does to everyone's mood while the vats are in use. | mood points | mood points | Fixed |
| `HARM` | How much of a dark act's harm to the village's rule is left when it is done to a vatborn, for each step of "known". | share | share | Fixed |
| `EASIER` | How much more willing people are to do it to one, when it does no harm at all. | share of willingness | share of willingness | Fixed |
| `FACES` | Step of "known" from which whoever sees it holds it against whoever did it. |  |  | Fixed |
| `MARK` | The Mark of someone who wakes and is taken in. | Mark points | Mark points | Fixed |
| `AGES` | Youngest and oldest they can be. | years. Never lower the first | years. Never lower the first | Fixed |
| `LEFT` | Share that is left of what they could do, and of what they and others felt. | share | share | Fixed |
| `RULE` | Rule from growing one, taking one in, and sealing or shutting the vats. | rule points | rule points | Fixed |
| `PLEASED` | What the Sealed and the Last Oath think of a husk sealed untouched, and of vats shut after they were used. | relation points | relation points | Fixed |
| `RELIEF` | The mood that sealing it untouched leaves, and shutting the vats. | mood points | mood points | Fixed |
| `FEELS` | How long people feel that, and mind a family grave that was opened. | days | days | Fixed |

## sim/systems/vows.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `MOST` | The most it keeps. | vows | vows | Fixed |
| `DEEP` | How strong a habit must be to become a vow, and how weak it must get to break one. | habit value | habit value | Fixed |
| `BREAKS` | See DEEP. | habit value | habit value | Fixed |
| `LESSONS` | Lessons it takes, at least. | lessons | lessons | Fixed |
| `FIRM` | How much less a new lesson moves a habit it has vowed. | multiplier | multiplier | Fixed |
| `EAGER` | What a vow to do something adds to its score. | score | score | Fixed |
| `MILD` | How much slower a vow against tantrums makes it to anger. | multiplier | multiplier | Fixed |

## sim/systems/woods.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `FULL` | Most trees on the ground, as a share of how many there were at the start. | share | share | Fixed |
| `CLEAR` | Tiles kept clear around anything built or painted. | tiles | tiles | Fixed |
| `SEEDING` | Trees that seed each day at least, however few stand, so that a thin wood grows back as fast as a thick one. | trees | trees | Fixed |
| `ROUND` | How far round a tile the way past a new tree may lead. | tiles | tiles | Fixed |

## sim/systems/workplaces.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `YIELD` | Pieces found in one place each time. |  |  | Fixed |
| `TIME` | How long it takes to gather them. | seconds | seconds | Fixed |
| `RENEWS` | How long a place takes to give more. | days | days | Fixed |
| `NEAR` | How far from the egg places are looked for first. | tiles | tiles | Fixed |
| `WILD` | How far from the egg herbs begin to grow. | tiles | tiles | Fixed |
| `HOLDS` | Pieces of food that one jar holds. | pieces | pieces | Fixed |
| `JARRED` | How fast food in jars spoils, beside other food. | multiplier | multiplier | Fixed |
| `IRON` | How much faster someone with iron tools works. Old-world ones give Trade.TOOLS. | share | share | Fixed |
| `EMBERS` | How much wood fires burn once people know charcoal. | multiplier | multiplier | Fixed |
| `CURES` | How much of an illness the right medicine fights off at once. | share | share | Fixed |
| `CALMS` | What a calming draught does to a mood, for a day. | mood points | mood points | Fixed |
| `HERB_CROP` | Herbs from one ripe tile of a herb field. | pieces | pieces | Fixed |

## sim/systems/worship.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `CHOIR` | Village size above which more people make no more faith in all, as each visit is worth less. | people | people | Fixed |
| `FREE` | Mark at which someone stops making faith. | Mark points | Mark points | Fixed |
| `VISIT` | Seconds one visit to the shrine takes. | seconds | seconds | Fixed |
| `FED` | Food in the god's belly above which it makes ichor. | need points | need points | Fixed |
| `DRIFT` | Share of the way devotion moves each morning toward what their life here gives them reason for. | share | share | Fixed |
| `GRANTED` | Devotion a granted prayer adds. | share | share | Fixed |

## view/art.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `TILE` | Pixels along one side of a tile. | pixels | pixels | Fixed |
| `DRAWN` | The drawn sheet of 16-pixel tiles, eight to a row. |  |  | Fixed |
| `EXTRA` | Place of the first picture made from "pixels" in the data files, below everything in the drawn sheet. |  |  | Fixed |
| `blank` | Place of a plain white tile in the last row, for Art.fill(). | none | EXTRA upward, or 0 without a screen | loading, once. |
| `PAINT` | Letters for "pixels" in the data files, letter -> colour. Any other letter is clear. "pixels" is a list of text lines, one letter to a pixel; a picture smaller than 16 by 16 is drawn as large as fits, in the middle, at the foot of its tile. |  |  | Fixed |
| `painted` | Place of each picture made from "pixels", item or building kind -> atlas place. | none | EXTRA upward | loading, once. |
| `ATLAS` | Sheet of 16-pixel tiles: the drawn ones, then those from the data files. | none | one | loading, once. |
| `PEOPLE` | Sheet of people: columns are front, back and side, three frames each; rows are skin, cloth and four hair shapes. |  |  | Fixed |
| `EGG` | Sheet of the egg at four stages of waking. |  |  | Fixed |
| `_gods` | Sheets of the god that have been loaded, form -> picture. | none | art/god_FORM.png for each form in Data.more.forms | god_sheet(). |
| `BELIEFS` | What belief makes of it, in the order of the rows of its sheets. |  |  | Fixed |
| `GOD_SIZE` | Size of one picture of the hatchling. | pixels | pixels | Fixed |
| `POSES` | The hatchling's pictures, in the order of its sheet. All but the walking ones are from GodMind.pose(). |  |  | Fixed |
| `BUILDING` | Atlas place of each building kind in data/buildings.json. |  |  | Fixed |
| `INK` | Interface colours, from the palette in tools/make_art.py. |  |  | Fixed |
| `NIGHT` | Panel background. |  |  | Fixed |
| `SLATE` | Lines and quiet text. |  |  | Fixed |
| `BONE` | Ordinary text. |  |  | Fixed |
| `GOLD` | Highlights. |  |  | Fixed |
| `EMBER` | Warnings. | colour | one of two | Settings.apply(), for colours that colour-blind players can tell apart. |
| `LEAF` | Good news. | colour | one of two | Settings.apply(). |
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
| `playing` | Whether there is a game to go on with; the world behind the title screen of a first visit is none. | none | true or false | _ready(), _leave_title(). |
| `title` | The screen before the game. | none | one | never. |
| `pace` | How fast the game runs here, for the report. | none | one | _process(), _tick(), play(). |
| `sound` | Everything heard. | none | one | never. |
| `owed` | Ticks owed to the simulation. | ticks | 0 upward | real time and speed. |
| `speed` | Speed now. | multiplier | 0 (paused), 1, 3 or 6 | set_speed(). |
| `last_speed` | Speed to go back to after a pause. | multiplier | 1, 3 or 6 | set_speed(). |
| `replay` | Report being replayed. | none | one, or null in ordinary play | _replay(). |
| `checked_day` | Day of the last checkpoint. | days | 0 upward | _morning(). |
| `ended` | True once the last page of a game that is over has been shown. | none | true or false | play(), _tick(). |
| `_chosen` | Called by the browser with the save file the player chose, kept so that it isn't freed. | none | one, or null | _bring_in(). |

## view/overlay.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `DROPS` | Snowflakes or raindrops on screen in ordinary weather. | drops | drops | Fixed |
| `world` | World being labelled. | none | one | set once by Main. |
| `show_names` | True to show everyone's name. | none | true or false | the Names key. |
| `_clock` | Seconds of play shown, for falling snow. | seconds | 0 upward | every frame. |
| `_speech` | Speech on screen, person ID -> "text", "to" (who hears it, 0 for nobody in particular), "left" (seconds), "until" (the line's closing tick, to tell a new line from an old one) and "next" (a line that waits its turn, or empty). | see each field | the living | listen(). |
| `_heard` | Game the speech belongs to. | none | one, or null | listen(). |
| `_words` | Words to write this frame, each [font, left end, text, font size, colour]. They are written together, which is much quicker than one by one. | see each field | any number | _text(), _write(). |

## view/pace.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `KEPT` | How many of the latest frames are kept. | frames | frames | Fixed |
| `FREEZE` | A frame that takes this long is counted as a freeze. | milliseconds | milliseconds | Fixed |
| `frames` | How long each of the latest frames took, oldest first. | milliseconds | up to KEPT entries | frame(). |
| `ticks` | Simulation ticks since the game was opened or cleared. | ticks | 0 upward | tick(), clear(). |
| `spent` | Time all those ticks took. | milliseconds | 0 upward | tick(), clear(). |
| `slowest` | The slowest of those ticks: how long it took, and its number in the game. | milliseconds, ticks | 0 upward | tick(), clear(). |
| `freezes` | How many frames took longer than FREEZE. | frames | 0 upward | frame(), clear(). |
| `_before` | When the last frame began, by the computer's clock, since the engine shortens the long ones it reports. | microseconds | 0 (none yet) upward | frame(), clear(). |

## view/sound.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `KINDS` | Kinds of sound with a level of their own. |  |  | Fixed |
| `SETTINGS` | Where the levels are kept, in the section "sound". Other sections belong to others. |  |  | Fixed |
| `AT_ONCE` | Sounds heard at once, not counting loops and music. | sounds | sounds | Fixed |
| `MUSIC` | Loudness of music at full level. | share | share | Fixed |
| `SILENCE` | Seconds of silence between two pieces, shortest and longest, and how much longer it is when music is thin. | seconds | seconds | Fixed |
| `SPARSE` | See SILENCE. | multiplier | multiplier | Fixed |
| `MOURNING` | Days after a death in which music is thin. | days | days | Fixed |
| `FADE` | How fast a loop or piece fades. | share of full loudness per second | share of full loudness per second | Fixed |
| `NEAR` | Distance from the middle of the screen at which a sound begins to fade and is gone. | half the screen's width | half the screen's width | Fixed |
| `FAR` | See NEAR. | half the screen's width | half the screen's width | Fixed |
| `CALLS` | Seconds between two calls of the god while it feels the same, when calm and when not. | seconds | seconds | Fixed |
| `book` | What is heard when; see the top. | none | data/sounds.json | editing that file. |
| `_levels` | Level of each of KINDS. | share | 0 to 1 | set_level(), or read from SETTINGS when first asked for. |
| `world` | The world it listens to. | none | one | whoever makes this, once. |
| `played` | Times each sound was played, for tests. | times | 1 upward | play(). |
| `_clock` | Real time since it began. | seconds | 0 upward | each frame. |
| `_sim` | The game it knows. | none | one or null | _process() when another game is shown. |
| `_heard` | The last event it knows. | event ID | 0 upward | _hear_events(). |
| `_death` | Day of the last death. | days | -99 for none, 0 upward | _hear_events(). |
| `_free_at` | When each sound may be heard again. | seconds of _clock | 0 upward | play(). |
| `_work_at` | When each person's work is heard next, ID -> time. | seconds of _clock | 0 upward | _hear_people(). |
| `_known` | The last blow and the last song heard of each, ID -> [tick of the next blow, tick until which they sing]. | ticks | 0 upward | _hear_people(). |
| `_pose` | How the god felt when last heard, and when it is heard next. | none and seconds of _clock | a pose or "" | _hear_god(). |
| `_call_at` | See _pose. | seconds of _clock | 0 upward | _hear_god(). |
| `_bird_at` | When a bird or an owl is heard next. | seconds of _clock | 0 upward | _hear_weather(). |
| `_files` | Files, name -> stream. | none | every file named in the book | _ready(). |
| `_players` | Players of single sounds, taken in turn. | none | AT_ONCE | _ready(). |
| `_loops` | Players of loops, name -> player. | none | one for each loop | _ready(). |
| `_music` | The player of music. | none | one | never. |
| `_piece` | The piece played last. | none | one of the book's music, or "" | _play_music(). |
| `_thin` | Whether that is the thin version. | none | true or false | _play_music(). |
| `_left` | Seconds until that piece ends and, below 0, the silence after it has passed. | seconds | any | _play_music(). |
| `_wait` | Seconds of silence before the next piece. | seconds | 0 upward | _play_music(). |

## view/world_view.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `picked` | The player clicked a person, the hatchling, a building, a tile or the egg. |  |  | Fixed |
| `commanded` | The player used a tool, or gave an order to the selected person. |  |  | Fixed |
| `told` | Something to tell the player, such as why a plan was refused. |  |  | Fixed |
| `changed` | The current layer or tool changed. |  |  | Fixed |
| `ZOOMS` | Allowed camera zooms. |  |  | Fixed |
| `PAN` | Camera speed at zoom 1. | screen pixels per second | screen pixels per second | Fixed |
| `THICK` | Half the width of a small serpent's body. | pixels | pixels | Fixed |
| `SQUEEZED` | The most a god that fits anywhere is drawn at indoors and below ground. | multiplier | multiplier | Fixed |
| `sim` | Game being shown. | none | one, or null before the first game | show_game(). |
| `layer` | Layer in view. | layer | -1 below, 0 ground, 1 above | set_layer(). |
| `tool` | Tool in hand: the fields of the command it gives, plus "drag", "fill" or "outline". Empty to select. | none | see Sim.command | set_tool(). |
| `selected` | Selected person's ID. | person ID | 0 for nobody, or an ID | clicking. |
| `following` | True while the camera follows the selected person. | none | true or false | the Follow button, moving the camera. |
| `shown` | Where each person is drawn, person ID -> position. It glides toward their real tile. | pixels | inside the map | every frame. |
| `facing` | Which way each person faces, person ID -> 0 front, 1 back, 2 right, 3 left. | none | 0 to 3 | walking. |
| `speed` | Speed of the game, so people glide at the right pace. | multiplier | 0 to 6 | Main. |
| `drag_from` | Tile where a drag began. | tiles | inside the map, or Vector3i.MAX when not dragging | the mouse. |
| `_chunks` | Chunks, layer -> list of 36. | none | layers -1 to 1 | show_game(). |
| `_layers` | Parent of each layer's chunks, layer -> node. | none | layers -1 to 1 | show_game(). |
| `_actors` | Draws people and the egg. | none | one | never. |
| `_camera` | The camera. | none | one | keys, mouse, following. |
| `_dark` | Colours the whole world by hour and weather. | none | one | _update_light(). |
| `_lights` | Lights in use, for fires and the egg. | none | up to 14 | _update_light(). |
| `_season` | Season drawn last, to notice when the ground must change. | season number | -1 to 3 | _process(). |
| `_hand` | The hand on screen: act ("stroke", "slap" ...), at (pixels) and left (seconds). Empty when idle. | see each field | one or none | use_hand(). |
| `_clock` | Seconds of play shown, for animation. | seconds | 0 upward | every frame. |

## ui/guide.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `TOO_LATE` | Goals for planting are not shown from this season on. | season. Autumn | season. Autumn | Fixed |

## ui/hud.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `commanded` | The player gave a command to the simulation. |  |  | Fixed |
| `speed_chosen` | The player chose a speed: 0 to pause, else 1, 3 or 6. |  |  | Fixed |
| `window_asked` | The player opened window `name`. |  |  | Fixed |
| `page_asked` | The player clicked a warning. `page` is the page of the Village window about it. |  |  | Fixed |
| `REFRESH` | Seconds between refreshes of the numbers. | seconds | seconds | Fixed |
| `STRIP` | Height of the row of colonists. | pixels | pixels | Fixed |
| `GROUND_GAP` | Space between the row of colonists and what is written about the ground. | pixels | pixels | Fixed |
| `TABS` | Tabs of a colonist's card, key -> name on the button. Systems add lines to them by key. |  |  | Fixed |
| `CARD_BODY` | Width and height of the open tab. | pixels | pixels | Fixed |
| `GOD_PAGES` | Pages of the hatchling's panel, key -> [button, hint]. |  |  | Fixed |
| `LESSONS_WIDTH` | Width of the warnings and the goal on the left. | pixels | pixels | Fixed |
| `CARD` | Width of one colonist in that row. | pixels | pixels | Fixed |
| `TOOLS_WIDTH` | Width of the open group of tools. | pixels | pixels | Fixed |
| `ZONES` | Zone tools: name, zone number and explanation. |  |  | Fixed |
| `MARKS` | Mark tools: name, mark number, explanation and atlas place. |  |  | Fixed |
| `HAND` | What the hand does: name in GodMind.hand(), button, key and explanation. |  |  | Fixed |
| `world` | World in view. | none | one | set once by Main. |
| `root` | Everything in the interface sits in this. | none | one | never. |
| `picked` | What the inspector shows: "person" (the hatchling counts as one), "tile" or "egg" with its value. | none | see WorldView.picked | clicking. |
| `_wait` | Seconds until the next refresh. | seconds | 0 to REFRESH | every frame. |
| `_date` | Date, time and temperature. | none | any text | refresh(). |
| `_stores` | Store counts, item kind or "food" -> label. | pieces | one for each kind, and all food together | refresh(). |
| `_more` | Panel listing the stores that the bar leaves out. | none | one, hidden until asked for | the More button. |
| `_more_button` | The last button in the bar, which opens _more. | none | one | set once by _build_top(). |
| `_counts` | Counts that the systems add above the stores under More, such as faith. | none | one row, often empty | refresh(). |
| `_speeds` | Speed buttons, speed -> button. | none | 0, 1, 3 and 6 | show_speed(). |
| `_layers` | Layer buttons, layer -> button. | none | -1 to 1 | _show_tool(). |
| `_people` | Cards in the row of colonists, person ID -> its "button", "state" label and coloured "light". | none | the living | show_people(). |
| `_people_box` | Holds the row of colonists. | none | one | show_people(). |
| `_people_scroll` | Lets the row of colonists scroll sideways when more live here than fit. | none | one | never. |
| `_commands` | Buttons of the tool groups, by name, and of Remove and Clear, by the order they give. | none | six | _build_bottom(). |
| `_opens` | Buttons that open a window, by its name. | none | six | _build_top(), _build_bottom(). |
| `_orders` | What the Orders group offers now. | none | as Systems tools() | _fill_tools(). |
| `_inspector` | Holds the inspector's contents. | none | one | _inspect(). |
| `_inspector_frame` | Frame of the inspector, hidden when nothing is picked. | none | one | _inspect(). |
| `_close` | Its close button. | none | one | _build_sides(). |
| `_ground` | What is on the tile under the mouse, as see-through text with no panel, which clicks go through. Nate asked for it so. | none | one, hidden while the pop-out is open | _show_ground(). |
| `_ground_tile` | The tile it tells about. | tiles | any tile, or Vector3i.MAX for none | _process(). |
| `_lessons` | Lessons and warnings. | none | one | _show_lessons(). |
| `_lessons_frame` | Frame of the lessons and warnings. | none | one | _show_lessons(). |
| `_lessons_area` | Lets them scroll when there are more than fit above the commands. | none | one | never. |
| `_goal` | The goal on screen; see _next_goal(). | none | an entry of data/guide.json, data/lessons.json or the care steps, or empty | _show_lessons(). |
| `_near` | The place on the map that the goal means. | tiles | any tile, or Vector3i.MAX for none | _show_lessons(). |
| `_ring` | Draws the ring around the place the goal means, under every panel. | none | one | never. |
| `_pointer` | Draws the frame around the button the goal points at. | none | one | never. |
| `_commands_box` | Frame of the commands at the bottom left. | none | one | set once by _build_bottom(). |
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
| `_god_page` | Page of the hatchling's panel that is open. | none | a key of GOD_PAGES | clicking its buttons. |
| `_tab` | Tab open on a colonist's card. | none | a key of TABS | clicking a tab. |
| `_card_key` | What the frame of the card now shown was built for; see _frame_key(). | none | "" when no card is up | _inspect(). |
| `_dead_shown` | The dead person's card whose History tab was last opened by itself. | none | a value of picked | _inspect(). |
| `_card_strip` | Row holding the health summary of the card. | none | one, or null | _inspect_person(). |
| `_card_body` | Column holding the open tab of the card. | none | one, or null | _inspect_person(). |
| `_people_key` | IDs the people list was last built from, in order, with pins. | none | any text | show_people(). |
| `_lessons_key` | Text the lessons panel was last built from, so it is rebuilt only on change. | none | any text | _show_lessons(). |

## ui/look.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `text` | Size of all text. | multiplier | one of Settings.TEXTS | Settings.apply(). |

## ui/portrait.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `person` | Person shown. | none | anyone | set once. |
| `zoom` | How many times larger than in the world. | multiplier | 1 to 4 | set once. |
| `look` | How the god looks, from Forms.look(). | none | empty for a person | set once. |

## ui/settings.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `START` | Start value of every choice, section -> key -> value: screen  full (whole screen), size (width of the window), text (size of the text, as a multiplier), safe (colours that colour-blind players can tell apart), calm (no flickering and trembling), blood (wounds show on people) play    serious (what an attack or a death does to the game's speed: "pause", "slow" or "nothing"), guide (goals and pages appear step by step), told (the note on what the game contains has been read), hard (difficulty of the next new game) keys    action -> key code, see KEYS tune    tuning variable -> value in each new game, for what may be left out, see ACTS |  |  | Fixed |
| `KEYS` | Actions with a key, action -> [words, its first key]. |  |  | Fixed |
| `ACTS` | What can be left out of the game, tuning variable -> words. 1 keeps it and 0 leaves it out. |  |  | Fixed |
| `SIZES` | Widths of the window that can be chosen; the height follows. | pixels | pixels | Fixed |
| `TEXTS` | Sizes of the text that can be chosen. | multiplier | multiplier | Fixed |
| `_now` | Choices that differ from START, section -> key -> value. | see START | read from the file when first asked for | put(), load_all(). |
| `_actions` | Key -> action, for the keys now in use. | key codes | one for each of KEYS | load_all(), bind(). |

## ui/title.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `asked` | The player wants something: "continue", "new" (seed, already hatched or not), "window" (name of a window to open) or "quit". |  |  | Fixed |
| `_veil` | Covers the world and the clicks meant for it. | none | one | never. |
| `_box` | What is on it now. | none | one | show_start(), show_note(), show_new(). |
| `_seed` | Seed typed for the new game. | none | any text, "" for a random one | typing. |
| `chosen` | Choices for the next new game: "land" and "form", keys of their data or "" to leave them to the seed. The difficulty is among the Settings. | none | see there | the new-game page. |

## ui/windows.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `commanded` | The player gave a command to the simulation. |  |  | Fixed |
| `asked` | The player asked for something Main does: "title" ("new" for its new-game page), "look" (the choices about the screen changed), "save" (name), "load" (name), "take_out" (name of a save to download), "bring_in" (a save file to add), "replay" (folder), "report" (note), "again" (a new game in the same country) or "quit". |  |  | Fixed |
| `toggled` | A window opened or closed. |  |  | Fixed |
| `AREAS` | Groups of pages in the Village window, in order. Each page in ui/pages names its own. |  |  | Fixed |
| `PAGE` | Entries of the Chronicle shown at first, and added by its button. Showing all of a long game at once stopped the picture. | entries | entries | Fixed |
| `world` | World in view. | none | one | set once by Main. |
| `current` | Name of the open window. | none | "" for none, "work", "village", "chronicle", "tuning", "report", "menu", "load", "settings", "contains", "credits", "year" or "last" | open(), close(). |
| `replaying` | True while a report is being replayed. | none | true or false | Main. |
| `_binding` | Action waiting for its new key. | none | one of Settings.KEYS, or "" | the settings page, _input(). |
| `_root` | Full-screen parent of the window. | none | one | never. |
| `_frame` | Frame of the open window. | none | one, or null when closed | open(), close(). |
| `_again` | Draws the open page of the Village window again. | none | a function, or nothing before one was open | _fill_village(). |
| `_page` | Page of the Village window that is open. | none | a system with a script in ui/pages | choosing one. |
| `_chronicle` | What the Chronicle shows: "events" and "talk". | none | true or false each | the buttons at its top. |
| `_note` | Words typed in the report window, kept if it is closed by mistake. | none | any text | typing, sending. |

## ui/pages/belief.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `TITLE` | Name on the page's button. |  |  | Fixed |
| `AREA` | Group it is listed in. One of Windows.AREAS. |  |  | Fixed |
| `ABOUT` | What the page is for, in one line. |  |  | Fixed |

## ui/pages/body.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `TITLE` | Name on the page's button. |  |  | Fixed |
| `AREA` | Group it is listed in. One of Windows.AREAS. |  |  | Fixed |
| `ABOUT` | What the page is for, in one line. |  |  | Fixed |

## ui/pages/country.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `TITLE` | Name on the page's button. |  |  | Fixed |
| `AREA` | Group it is listed in. One of Windows.AREAS. |  |  | Fixed |
| `ABOUT` | What the page is for, in one line. |  |  | Fixed |
| `CELL` | Side of one cell. | pixels | pixels | Fixed |
| `WATER` | Colour of water, as in the drawn atlas. |  |  | Fixed |
| `_at` | Place the player is looking at. | none | a place in Country, or "" for the village | the player. |

## ui/pages/craft.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `TITLE` | Name on the page's button. |  |  | Fixed |
| `AREA` | Group it is listed in. One of Windows.AREAS. |  |  | Fixed |
| `ABOUT` | What the page is for, in one line. |  |  | Fixed |

## ui/pages/customs.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `TITLE` | Name on the page's button. |  |  | Fixed |
| `AREA` | Group it is listed in. One of Windows.AREAS. |  |  | Fixed |
| `ABOUT` | What the page is for, in one line. |  |  | Fixed |

## ui/pages/deeds.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `TITLE` | Name on the page's button. |  |  | Fixed |
| `AREA` | Group it is listed in. One of Windows.AREAS. |  |  | Fixed |
| `ABOUT` | What the page is for, in one line. |  |  | Fixed |

## ui/pages/expeditions.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `TITLE` | Name on the page's button. |  |  | Fixed |
| `AREA` | Group it is listed in. One of Windows.AREAS. |  |  | Fixed |
| `ABOUT` | What the page is for, in one line. |  |  | Fixed |
| `_place` | Place chosen for the next party. | none | a key of "places" in data/more/expeditions.json | the player. |
| `_people` | IDs of the people chosen for it. | person ID | any number; two to four can go | the player. |

## ui/pages/families.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `TITLE` | Name on the page's button. |  |  | Fixed |
| `AREA` | Group it is listed in. One of Windows.AREAS. |  |  | Fixed |
| `ABOUT` | What the page is for, in one line. |  |  | Fixed |

## ui/pages/government.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `TITLE` | Name on the page's button. |  |  | Fixed |
| `AREA` | Group it is listed in. One of Windows.AREAS. |  |  | Fixed |
| `ABOUT` | What the page is for, in one line. |  |  | Fixed |

## ui/pages/growing.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `TITLE` | Name on the page's button. |  |  | Fixed |
| `AREA` | Group it is listed in. One of Windows.AREAS. |  |  | Fixed |
| `ABOUT` | What the page is for, in one line. |  |  | Fixed |

## ui/pages/happenings.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `TITLE` | Name on the page's button. |  |  | Fixed |
| `AREA` | Group it is listed in. One of Windows.AREAS. |  |  | Fixed |
| `ABOUT` | What the page is for, in one line. |  |  | Fixed |

## ui/pages/matters.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `TITLE` | Name on the page's button. |  |  | Fixed |
| `AREA` | Group it is listed in. One of Windows.AREAS. |  |  | Fixed |
| `ABOUT` | What the page is for, in one line. |  |  | Fixed |

## ui/pages/migrants.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `TITLE` | Name on the page's button. |  |  | Fixed |
| `AREA` | Group it is listed in. One of Windows.AREAS. |  |  | Fixed |
| `ABOUT` | What the page is for, in one line. |  |  | Fixed |

## ui/pages/miracles.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `TITLE` | Name on the page's button. |  |  | Fixed |
| `AREA` | Group it is listed in. One of Windows.AREAS. |  |  | Fixed |
| `ABOUT` | What the page is for, in one line. |  |  | Fixed |

## ui/pages/missions.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `TITLE` | Name on the page's button. |  |  | Fixed |
| `AREA` | Group it is listed in. One of Windows.AREAS. |  |  | Fixed |
| `ABOUT` | What the page is for, in one line. |  |  | Fixed |

## ui/pages/research.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `TITLE` | Name on the page's button. |  |  | Fixed |
| `AREA` | Group it is listed in. One of Windows.AREAS. |  |  | Fixed |
| `ABOUT` | What the page is for, in one line. |  |  | Fixed |

## ui/pages/rooms.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `TITLE` | Name on the page's button. |  |  | Fixed |
| `AREA` | Group it is listed in. One of Windows.AREAS. |  |  | Fixed |
| `ABOUT` | What the page is for, in one line. |  |  | Fixed |

## ui/pages/skills.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `TITLE` | Name on the page's button. |  |  | Fixed |
| `AREA` | Group it is listed in. One of Windows.AREAS. |  |  | Fixed |
| `ABOUT` | What the page is for, in one line. |  |  | Fixed |

## ui/pages/squads.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `TITLE` | Name on the page's button. |  |  | Fixed |
| `AREA` | Group it is listed in. One of Windows.AREAS. |  |  | Fixed |
| `ABOUT` | What the page is for, in one line. |  |  | Fixed |

## ui/pages/trade.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `TITLE` | Name on the page's button. |  |  | Fixed |
| `AREA` | Group of the page's button in the list of pages. |  |  | Fixed |
| `ABOUT` | What the page is for, in one line. |  |  | Fixed |
| `HALF` | Width of each half of the bargain. | pixels | pixels | Fixed |
| `_with` | Who the player is dealing with. | none | a faction, or "trader" for the one who is here | the player, and a trader who comes or leaves. |
| `_shown` | Day on which the last trader the player was shown leaves, so that each new one is shown first, once. | days | 0 upward | a new trader. |
| `_buy` | What the player means to buy, item -> pieces. | pieces | 1 to what they have | the player. |
| `_sell` | What the player means to pay with, item -> pieces. | pieces | 1 to what is spare | the player. |
| `_people` | IDs of the people chosen for a caravan. | person ID | any number; one to three can go | the player. |

## ui/pages/worship.gd

| Name | Meaning | Unit | Range | Changed by |
|---|---|---|---|---|
| `TITLE` | Name on the page's button. |  |  | Fixed |
| `AREA` | Group it is listed in. One of Windows.AREAS. |  |  | Fixed |
| `ABOUT` | What the page is for, in one line. |  |  | Fixed |
