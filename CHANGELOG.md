# Change log

Newest first. Each entry says what changed, why, and which variables it affects.

## Unreleased

| Change | Why | Variables affected |
|---|---|---|
| Browser version, tested, built, played in Chrome and published by GitHub on every change to `main` | To play without installing Godot | none |
| In a browser, reports also download as a zip, and the menu has no Quit button | A web page can't open folders or close itself | none |
| Fixed: the build highlight, names, stack counts, speech and walking lines were drawn in the wrong place unless the window was exactly 1280 by 720 | Nate's first playtest: the highlighted square was not where things got built. The window's stretch was applied twice | none |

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
