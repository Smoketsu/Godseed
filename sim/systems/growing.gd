class_name Growing
extends RefCounted
## The god's age and size, what it can do by itself, and Hearth becoming Village. data/more/growing.json holds the sizes, stages and words.
## Its mind ages with time, but its body only grows once enough people live here.
##
## sim.state.growing holds
##   size    the god's body: 0 for a dog, 1 for a horse, 2 for a house
##   lived   the god's age in years, with parts of a year
##   stage   the settlement's stage: 0 for Hearth, 1 for Village
##   mend_at tick from which the god may heal someone by itself again
## In every function here `sim` is the game and `p` is a person.

## Size it is drawn at, for each size of body. Unit: multiplier.
const SCALES: Array[float] = [1.0, 1.8, 3.2]
## The most people's portions it eats in a day, for each size of body. Unit: portions.
const APPETITES: Array[float] = [2.5, 4.0, 15.0]
## Portions added by each year of age, until its size's limit. Unit: portions a year.
const PORTION_A_YEAR := 0.5
## How much more a Devourer eats. Unit: share.
const GREED := 0.25
## Age from which it works miracles by itself. Unit: years.
const MENDS_AT := 6.0
## How near someone hurt must be. Unit: tiles.
const MENDS_NEAR := 12.0
## Mark its own miracle leaves. Unit: Mark points.
const MENDS_MARK := 5.0
## Time between two of its own miracles. Unit: days.
const MENDS_REST := 2.0
## Hunger that one costs it. Unit: need points.
const MENDS_COST := 0.3
## The mood that the festival leaves. Unit: mood points.
const FESTIVAL := 15.0


## What a new game remembers.
static func start(_sim: Sim) -> Dictionary:
	return {"size": 0, "lived": 0.0, "stage": 0, "mend_at": 0}


## What this system remembers, or the start of it for the first moments of a game, before systems begin.
static func _mine(sim: Sim) -> Dictionary:
	return sim.state.get("growing", {"size": 0, "lived": 0.0, "stage": 0, "mend_at": 0})


## The size of the god's body: 0 for a dog, 1 for a horse, 2 for a house.
static func size(sim: Sim) -> int:
	return _mine(sim).size


## The god's size as an entry of "sizes": name, age, people and ichor.
static func now(sim: Sim) -> Dictionary:
	return Data.more.growing.own.sizes[size(sim)]


## The god's age. Unit: years.
static func age(sim: Sim) -> float:
	return _mine(sim).lived


## The settlement's stage: 0 for Hearth, 1 for Village.
static func stage(sim: Sim) -> int:
	return _mine(sim).stage


## How large the god is drawn, as a multiplier.
static func scale(sim: Sim) -> float:
	return SCALES[size(sim)]


## How many people's portions the god eats in a day.
static func appetite(sim: Sim) -> float:
	var most: float = APPETITES[size(sim)] # the limit for its body
	return (most if size(sim) == 2 else minf(most, 1.0 + age(sim) * PORTION_A_YEAR)) * (1.0 + GREED * Belief.power(sim, "devourer"))


## People's portions in one full meal: those of a day, or of several for a form that eats seldom.
static func belly(sim: Sim) -> float:
	return appetite(sim) * Forms.of(sim).gulp


## How fast the god learns at its age, beside a hatchling, as a multiplier.
static func learns(sim: Sim) -> float:
	return 1.0 if age(sim) < 6.0 or Forms.of(sim).get("steady", false) else 0.67 if age(sim) < 16.0 else 0.33


## Each day the god is a little older, and its body may grow.
static func new_day(sim: Sim) -> void:
	var g := sim.god # shorthand
	if g == null:
		return
	var state: Dictionary = sim.state.growing # shorthand
	if state.lived == 0.0: # also for saves from before the god aged
		state.lived = (sim.tick - g.born) / sim.day_ticks() / Sim.DAYS_PER_YEAR * sim.tune.god_age_rate
	var before := int(state.lived) # age in whole years until now
	state.lived += sim.tune.god_age_rate / Sim.DAYS_PER_YEAR
	if int(state.lived) > before:
		sim.note("god_birthday", null, null, "%d" % int(state.lived))
	var sizes: Array = Data.more.growing.own.sizes # what each size needs
	if state.size + 1 < sizes.size() and state.lived >= sizes[state.size + 1].age and sim.residents().size() >= sizes[state.size + 1].people:
		state.size += 1
		Belief.settle(sim)
		Giant.grew(sim)
		Temper.grew(sim)
		sim.note("god_grew", null, null, Forms.say(sim, now(sim).name).to_lower())


## From age 6 the god may heal someone near it by itself, if it is kind and well fed.
static func update(sim: Sim) -> void:
	var g := sim.god # shorthand
	var state: Dictionary = sim.state.growing # shorthand
	if g == null or state.lived < MENDS_AT or sim.tick < state.mend_at or not g.awake() or g.hunger < 0.5 or g.temper.gentle < -0.3:
		return
	for p in sim.living():
		if (p.condition < 0.6 or Body.pain(p) > 0.4) and p.cell.z == g.cell.z and WorldMap.distance(p.cell, g.cell) < MENDS_NEAR and can_mend(sim, p):
			state.mend_at = sim.tick + sim.ticks(MENDS_REST)
			g.hunger = maxf(0.0, g.hunger - MENDS_COST)
			for w in p.wounds:
				w.size *= 0.5
				w.bleeding = 0.0
			p.condition = minf(1.0, p.condition + 0.25)
			Body.stand_or_fall(sim, p)
			Miracles.gain(sim, p, MENDS_MARK)
			GodMind.feels(p, 10, "It lay down beside me")
			sim.note("god_mends", p)
			return


## True if the god may heal `p` itself: never against their will, and never into a new level of the Mark. Only the player makes that choice.
static func can_mend(sim: Sim, p: Person) -> bool:
	return not Miracles.refuses(p) and Miracles.level_at(minf(Miracles.TOP, Miracles.mark(p) + MENDS_MARK * sim.tune.miracle_mark)) == Miracles.level(p)


## What Hearth needs to become Village, as [words, true if it is so] pairs.
static func needs(sim: Sim) -> Array:
	return [["%d of %d people" % [sim.residents().size(), sim.tune.village_people], sim.residents().size() >= sim.tune.village_people], ["A shrine", not Worship.shrines(sim).is_empty()], ["A god aged %d, now %d" % [Data.more.growing.own.sizes[1].age, int(age(sim))], age(sim) >= Data.more.growing.own.sizes[1].age]]


## Warnings about the god's health and its egg, which open this system's page.
static func alerts(sim: Sim) -> Array:
	return Mortal.warnings(sim)


## The player's order {"do": "stage"}: holds the festival that makes Hearth a Village. `order` is the order.
static func command(sim: Sim, order: Dictionary) -> bool:
	if order.do != "stage":
		return false
	if stage(sim) > 0 or not needs(sim).all(func(one: Array) -> bool: return one[1]):
		return true
	sim.state.growing.stage = 1
	sim.note("village")
	var old := sim.living() # everyone, oldest first
	old.sort_custom(func(a: Person, b: Person) -> bool: return a.age_years > b.age_years)
	for k in mini(old.size(), Data.more.growing.own.tale.size()):
		old[k].speak(Data.more.growing.own.tale[k], sim.tick + 120)
	for p in old:
		p.remember("festival", "The night we became a village", FESTIVAL, sim.tick + sim.ticks(Sim.DAYS_PER_SEASON))
		choose_work(p)
	return true


## `p` puts the work they have a passion for before everything else, unless they were told never to do it.
static func choose_work(p: Person) -> void:
	var jobs: Dictionary = Data.more.skills.own.jobs # job -> the skill it uses
	for job in jobs:
		if jobs[job] in p.passions and p.priorities.get(job, 0) > 0:
			p.priorities[job] = 1


## Why the player can't give direct orders now, or "". A village only takes them in an emergency: someone has collapsed, a storm, or an enemy on the map.
static func no_orders(sim: Sim) -> String:
	if stage(sim) == 0 or sim.storm or sim.living().any(func(p: Person) -> bool: return p.fallen) or not Squads.enemies(sim).is_empty():
		return ""
	return "A village chooses its own tasks. Direct orders are for emergencies"


## The god's age and size, for its panel. `_g` is the god.
static func god_lines(sim: Sim, _g: God) -> Array:
	return [["Age %d, %s, eats for %s" % [int(age(sim)), Forms.say(sim, now(sim).name).to_lower(), String.num(appetite(sim), 1)], "plain"]]
