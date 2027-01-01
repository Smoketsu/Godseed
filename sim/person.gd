class_name Person
extends SimRecord
## One resident: their needs, their mind and what they are doing.

## Permanent ID. Unit: none. Range: 1 upward. Changed by: set once, never reused.
var id: int = 0
## Given name. Unit: none. Range: any text. Changed by: set once.
var name: String = ""
## One line about their past. Unit: none. Range: any text. Changed by: set once.
var bio: String = ""
## Age. Unit: years. Range: 0 to 100. Changed by: each season, by the tuning value ageing; see Families.
var age_years: int = 30
## Look: hair, cloth and skin colours as hex text, and style, the hair shape number. Unit: none. Range: style 0 to 3. Changed by: set once.
var look: Dictionary = {}
## Things only this person says. Unit: none. Range: any lines. Changed by: set once.
var lines: Array = []
## What only this person says when "cold", "hungry" or "tired", need -> line. Unit: none. Range: those keys, or empty. Changed by: set once.
var urgent: Dictionary = {}
## Family, person ID -> what this person is to them, such as "sister". Unit: none. Range: any number. Changed by: set once.
var kin: Dictionary = {}
## What they do that others wouldn't. Unit: none. Range: up to three keys of data/traits.json; none in saves from before traits. Changed by: set once.
var traits: Array = []
## Tick before which they don't act on a trait again, trait key -> tick. Unit: ticks. Range: 0 upward. Changed by: acting on it, or failing to.
var trait_at: Dictionary = {}
## True if the player follows them. It changes nothing in the simulation. Unit: none. Range: true or false; three living people at most. Changed by: the player.
var pinned: bool = false
## True once they have had their wake. Unit: none. Range: true or false; matters only after death. Changed by: a wake.
var mourned: bool = false
## What was said about them at their wake, and by whom. Unit: none. Range: any text, "" if nothing was. Changed by: their wake.
var eulogy: String = ""
## How closely they are simulated. Unit: none. Range: "full", "simple" or "record"; the first game uses only "full". Changed by: nothing yet.
var detail: String = "full"
## False once they have died. Unit: none. Range: true or false. Changed by: condition reaching 0.
var alive: bool = true
## True while they are off the map, such as on an expedition. Unit: none. Range: true or false. Changed by: Sim.go_away(), Sim.come_back().
var away: bool = false
## True once they have left for good. Unit: none. Range: true or false. Changed by: Sim.leave().
var gone: bool = false
## Map they are on. Unit: map ID. Range: 0, the only map so far. Changed by: nothing yet.
var map_id: int = 0
## Tile and layer (z is -1 below, 0 ground, 1 above). Unit: tiles. Range: inside the map. Changed by: walking, stairs.
var cell: Vector3i = Vector3i.ZERO
## Tiles still to walk, nearest first. Unit: tiles. Range: any length. Changed by: path-finding, walking.
var path: Array = []
## Distance walked toward the next tile. Unit: tiles. Range: 0 to 1.42. Changed by: walk_speed.
var move: float = 0.0
## Food in the belly; 1 is full. Unit: need points. Range: 0 to 1. Changed by: hunger_per_day, eating.
var hunger: float = 1.0
## How rested they are; 1 is fresh. Unit: need points. Range: 0 to 1. Changed by: rest_per_day, sleeping.
var rest: float = 1.0
## How warm they are; 1 is comfortable. Unit: need points. Range: 0 to 1. Changed by: air temperature, fires, rooms.
var warmth: float = 1.0
## How much company they have had; 1 is plenty. Unit: need points. Range: 0 to 1. Changed by: company_per_day, being near others.
var company: float = 1.0
## Overall state of mind. Unit: points. Range: 0 to 100. Changed by: needs, memories, the egg.
var mood: float = 50.0
## Overall health. At 0 they die. Unit: share. Range: 0 to 1. Changed by: starving, freezing, bleeding, wounds gone bad, recovery.
var condition: float = 1.0
## Their wounds. Each has part, kind, size, worst, bleeding, care and bad; see Body. Unit: see Body. Range: any number. Changed by: accidents, attacks, treatment, healing.
var wounds: Array = []
## What old wounds have cost for good, body part -> loss. Unit: share. Range: 0 to 0.5 for each part. Changed by: large wounds healing badly.
var scars: Dictionary = {}
## The illness they have: kind, sick (how far it has gone), fight (how far they have fought it off) and care (how well they were looked after). Unit: share. Range: one, or empty; 0 to 1 each. Changed by: catching it, Body, treatment.
var illness: Dictionary = {}
## Day until which they can't catch flu again. Unit: days. Range: 0 upward. Changed by: getting over the flu.
var immune_until: int = 0
## What the systems in Data.SYSTEMS keep about this person, system -> plain data. Unit: see each system. Range: any. Changed by: those systems.
var more: Dictionary = {}
## What they are good at, key -> "level" and the day it was last "used". Unit: levels, days. Range: level 0 to 20; empty for creatures. Changed by: Skills.give(), work, time.
var skills: Dictionary = {}
## Skills they learn twice as fast. Unit: skill keys. Range: 1 or 2 of them. Changed by: Skills.give().
var passions: Array = []
## What they wear and carry for fighting, slot ("weapon" or "coat") -> kind and wear, and its mark if it isn't plain. Unit: wear is a share. Range: wear 0 (new) to 1 (worn out). Changed by: picking things up, blows, cold days.
var gear: Dictionary = {}
## Squad they fight in. Unit: squad number. Range: 0 for none, 1 to Squads.COUNT. Changed by: the player.
var squad: int = 0
## Whether they are called up: they do no work, and go and fight where they are told. Unit: none. Range: true or false. Changed by: the player, their death.
var drafted: bool = false
## Whether they were called up only by being sent somewhere, so that cancelling the order puts them back to work. Unit: none. Range: true or false. Changed by: the player.
var sent: bool = false
## Tile to hold while called up. Unit: tiles. Range: inside the map; Vector3i.MAX to stay where they are, Vector3i.MIN to attack `foe`. Changed by: the player.
var post: Vector3i = Vector3i.MAX
## Who they fight now, or last fought. Unit: ID. Range: 0 for nobody, or someone who may be gone. Changed by: blows, the player.
var foe: int = 0
## Tick before which they can't strike again. Unit: ticks. Range: 0 upward. Changed by: striking.
var strike_at: int = 0
## True while they have collapsed: they can't move, eat or refuse anything. Unit: none. Range: true or false. Changed by: condition passing Body.COLLAPSE and Body.GET_UP.
var fallen: bool = false
## Recent memories that move mood: key, text, value (mood points) and until (tick). Unit: see each field. Range: value -30 to 30. Changed by: events; each fades when its time is up.
var memories: Array = []
## How they feel about others, person ID -> opinion. Unit: points. Range: -100 to 100. Changed by: talking and singing together, and every entry of ties.
var opinion: Dictionary = {}
## Why they feel so. Each entry has who (person ID), key (in data/ties.json), count (times), points (opinion moved), until (tick it wears off, 0 for never) and at (tick it last counted). Unit: see each field. Range: one entry for each person and reason. Changed by: what others do to them, time.
var ties: Array = []
## What they think of the hatchling. Unit: points. Range: -100 to 100. Changed by: what it does to them.
var god_opinion: int = 0
## The last thing it did that changed god_opinion. Unit: none. Range: any text, "" if nothing has. Changed by: what it does to them.
var god_reason: String = ""
## The last wrong it did them: key (situation), stop (what they want it to do) and tick. Unit: see each field. Range: one, or empty. Changed by: what it does to them.
var god_wrong: Dictionary = {}
## Tick when it last came to sit, play or share with them. Unit: ticks. Range: 0 upward. Changed by: what it does to them.
var god_came: int = 0
## Kinds of small prayer they have already said. Unit: none. Range: keys of data/prayers.json. Changed by: Prayers.open().
var asked: Array = []
## Season in which they last prayed, counted from the start of the game. Unit: seasons. Range: -1 for never, upward. Changed by: Prayers.open().
var asked_season: int = -1
## Tick before which they don't set out to help a friend again. Unit: ticks. Range: 0 upward. Changed by: setting out.
var help_at: int = 0
## Work priorities, job key -> level. Unit: none. Range: 1 (first) to 4 (last), 0 for never. Changed by: the Work panel.
var priorities: Dictionary = {}
## What they are doing: job, label, steps, at (current step), work (seconds done), held and promised things, ordered. Empty when idle. Unit: see each field. Range: see Brain.task. Changed by: Brain, Doer, orders.
var task: Dictionary = {}
## Kind of item in their hands. Unit: none. Range: "" or a key of data/items.json. Changed by: picking up, putting down.
var carry_kind: String = ""
## Pieces in their hands. Unit: pieces. Range: 0 to 20. Changed by: picking up, putting down.
var carry_count: int = 0
## Freshness of carried food. Unit: share. Range: 0 to 1. Changed by: the stack it came from.
var carry_fresh: float = 1.0
## What sets the item in their hands apart; see Quality. Unit: none. Range: a mark; it means nothing while their hands are empty. Changed by: the stack it came from.
var carry_mark: Dictionary = {}
## Tick at which they next look for something to do. Unit: ticks. Range: 0 upward. Changed by: finishing or failing a task.
var think_at: int = 0
## Tick until which they refuse work after a breakdown. Unit: ticks. Range: 0 upward. Changed by: very low mood.
var break_until: int = 0
## Words they said last. They go in the Chronicle, and are never shown over their head. Unit: none. Range: any text. Changed by: talking, singing, urgent needs.
var say: String = ""
## Tick at which they finish saying it. Unit: ticks. Range: 0 upward. Changed by: speaking.
var say_until: int = 0
## Who they said it to. Unit: person ID. Range: 0 for nobody in particular. Changed by: speaking.
var say_to: int = 0
## True until the Chronicle has written it down, which happens within a tick. Unit: none. Range: true or false. Changed by: speaking, Sim._write_down().
var say_new: bool = false


## The bed or ground, meal or cold: remembers `text` with key `key`, worth `value` mood points, until tick `until`.
## A memory with the same key is replaced, so repeats never pile up.
func remember(key: String, text: String, value: float, until: int) -> void:
	memories = memories.filter(func(m: Dictionary) -> bool: return m.key != key)
	memories.append({"key": key, "text": text, "value": value, "until": until})


## Says `text`, which takes until tick `until`, to person ID `to`, or 0 for nobody in particular.
func speak(text: String, until: int, to: int = 0) -> void:
	say = text
	say_until = until
	say_to = to
	say_new = true


## False while they are asleep or have collapsed.
func awake() -> bool:
	return not fallen and task.get("job", "") != "sleep"


## True if they are alive and on the map.
func here() -> bool:
	return alive and not away and not gone
