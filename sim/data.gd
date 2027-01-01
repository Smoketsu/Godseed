class_name Data
extends RefCounted
## Loads the content files in res://data once. Content lives there so new items, buildings and events need no code.

## Systems that join the game through Systems, in the order they are called. Each has sim/systems/NAME.gd and data/more/NAME.json.
const SYSTEMS: Array[String] = ["body", "woods", "quality", "heirlooms", "craft", "skills", "nerve", "reckonings", "squads", "raids", "migrants", "research", "government", "happenings", "factions", "trade", "workplaces", "expeditions", "country", "families", "worship", "belief", "miracles", "deeds", "missions", "growing", "giant", "den", "strength", "temper", "groom", "shelter", "vows", "rooms", "comfort", "losses", "strain", "feuds", "trials", "prisoners", "vats", "teaching", "cast", "crews", "matters", "lives", "lineage", "mortal", "ruins", "customs", "forms", "slime", "serpent"]

## The data file of each system, name -> sections. Unit: none. Range: data/more/NAME.json for each of SYSTEMS. Changed by: editing those files.
static var more: Dictionary = _read_more()
## Item kinds, key -> definition. Unit: none. Range: data/items.json. Changed by: editing that file.
static var items: Dictionary = read("items")
## Lands a map can be, key -> words, look and how it is made; see the top of sim/map_maker.gd. Unit: none. Range: data/biomes.json. Changed by: editing that file.
static var biomes: Dictionary = read("biomes")
## Kinds of animal and stranger, key -> name, picture, speed and what they leave. Unit: none. Range: data/creatures.json. Changed by: editing that file.
static var creatures: Dictionary = read("creatures")
## Building kinds, key -> definition. Unit: none. Range: data/buildings.json. Changed by: editing that file.
static var buildings: Dictionary = read("buildings")
## Jobs, key -> name and description, in the order people try them. Unit: none. Range: data/jobs.json. Changed by: editing that file.
static var jobs: Dictionary = read("jobs")
## What people are made from: names, pasts, looks, stories and common lines. Unit: none. Range: data/people.json. Changed by: editing that file.
static var people: Dictionary = read("people")
## Traits, key -> name, what they do and their words. Unit: none. Range: data/traits.json. Changed by: editing that file.
static var traits: Dictionary = read("traits")
## Reasons people think well or badly of each other, key -> points and words. Unit: none. Range: data/ties.json. Changed by: editing that file.
static var ties: Dictionary = read("ties")
## The hatchling: its actions, names, words and what teaches it. Unit: none. Range: data/god.json, and the forms' own actions. Changed by: editing that file.
static var god: Dictionary = Forms.own_acts(read("god"))
## Small prayers: what people ask for and in which words. Unit: none. Range: data/prayers.json. Changed by: editing that file.
static var prayers: Dictionary = read("prayers")
## Event templates, key -> text and whether it enters the Chronicle. Unit: none. Range: data/events.json. Changed by: editing that file.
static var events: Dictionary = read("events")
## The egg's lessons in order. Unit: none. Range: data/lessons.json. Changed by: editing that file.
static var lessons: Array = read("lessons")
## Goals of the first year in the order they are shown, each with words and where it points; see ui/guide.gd. Unit: none. Range: data/guide.json. Changed by: editing that file.
static var guide: Array = read("guide")
## Difficulties of a new game, key -> name, text and "tune": tuning variable -> what its start value is multiplied by. Unit: none. Range: data/difficulties.json. Changed by: editing that file.
static var difficulties: Dictionary = read("difficulties")
## Tuning variables, key -> start value, limits, unit and meaning. Unit: none. Range: data/tuning.json. Changed by: editing that file.
static var tuning: Dictionary = read("tuning")


## Reads the data file of every system.
static func _read_more() -> Dictionary:
	var out := {} # name -> contents
	for name in SYSTEMS:
		out[name] = _parse("more/" + name)
	return out


## Reads res://data/`file`.json, adds what the systems have for it, and returns it all.
static func read(file: String) -> Variant:
	var out: Variant = _parse(file) # the shared part
	for name in SYSTEMS:
		if more[name].has(file):
			if out is Array:
				out.append_array(more[name][file])
			else:
				out.merge(more[name][file])
	if file == "jobs": # people try them in order, so a new job may have to come before an old one
		out = _in_order(out)
	return out


## `jobs` with each one that has "before" moved to just before the job it names.
static func _in_order(jobs: Dictionary) -> Dictionary:
	var out := {} # the same jobs, in order
	for key in jobs:
		if jobs[key].has("before"):
			continue
		for other in jobs:
			if jobs[other].get("before", "") == key:
				out[other] = jobs[other]
		out[key] = jobs[key]
	return out


## Reads res://data/`file`.json and returns its contents.
static func _parse(file: String) -> Variant:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % file)) # file contents
	assert(parsed != null, "data/%s.json is missing or is not valid JSON" % file)
	return parsed
