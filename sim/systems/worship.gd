class_name Worship
extends RefCounted
## The shrine, faith and ichor. Faith comes from people who are still their own; ichor from a well-fed god. Miracles spend both.
##
## sim.state.worship holds faith, ichor, opened (true once the first shrine has stood), today and yesterday (faith made on each day).
## Person.more.worship holds devotion (0 to 1) and day (the last day they worshipped).
## In every function here `sim` is the game and `p` is a person.

## Village size above which more people make no more faith in all, as each visit is worth less. Unit: people.
const CHOIR := 20.0
## Mark at which someone stops making faith. Unit: Mark points.
const FREE := 25.0
## Seconds one visit to the shrine takes. Unit: seconds.
const VISIT := 6.0
## Food in the god's belly above which it makes ichor. Unit: need points.
const FED := 0.5
## Share of the way devotion moves each morning toward what their life here gives them reason for. Unit: share.
const DRIFT := 0.15
## Devotion a granted prayer adds. Unit: share.
const GRANTED := 0.1


## What a new game remembers.
static func start(_sim: Sim) -> Dictionary:
	return {"faith": 0.0, "ichor": 0.0, "opened": false, "today": 0.0, "yesterday": 0.0}


## What `p` keeps about worship. Someone new to it puts it before ordinary work, since it takes a moment once a day.
static func soul(p: Person) -> Dictionary:
	if not p.more.has("worship"):
		p.more.worship = {"devotion": 0.5, "day": -1}
		if p.priorities.get("worship", 3) == 3:
			p.priorities.worship = 2
	return p.more.worship


## How willingly `p` worships, from 0 to 1.
static func devotion(p: Person) -> float:
	return p.more.get("worship", {"devotion": 0.5}).devotion


## Changes the devotion of `p` by `by`.
static func move(p: Person, by: float) -> void:
	soul(p).devotion = clampf(devotion(p) + by, 0.0, 1.0)


## True if `p` is still their own, and so can make faith.
static func is_free(p: Person) -> bool:
	return Miracles.mark(p) < FREE


## Every finished shrine.
static func shrines(sim: Sim) -> Array:
	return sim.buildings.values().filter(func(b: Building) -> bool: return b.built and Data.buildings[b.kind].has("shrine"))


## Share of the village that is still free. The Marked who were killed or driven out still count, so getting rid of them never helps.
static func free_share(sim: Sim) -> float:
	var here := sim.residents() # everyone who lives here
	var lost := sim.people.values().filter(func(p: Person) -> bool: return (p.gone or p.more.get("deeds", {}).get("victim", false)) and not is_free(p)).size() # the Marked who were got rid of
	return here.filter(is_free).size() / maxf(1.0, here.size() + lost)


## Faith that one visit by `p` makes. If everyone worships every day this adds up to the formula in the design document.
static func worth(sim: Sim, p: Person) -> float:
	return sim.tune.faith_rate * devotion(p) * free_share(sim) * minf(1.0, CHOIR / maxf(1.0, sim.living().size())) if is_free(p) else 0.0


## Adds `faith` and `ichor`, which may be below 0, within what the shrine can hold.
static func add(sim: Sim, faith: float, ichor: float) -> void:
	var state: Dictionary = sim.state.worship # shorthand
	state.faith = clampf(state.faith + faith, 0.0, sim.tune.faith_cap)
	state.ichor = clampf(state.ichor + ichor, 0.0, sim.tune.ichor_cap)


## Ichor the god makes in a day now.
static func ichor_a_day(sim: Sim) -> float:
	return sim.tune.ichor_per_day * Growing.now(sim).ichor if sim.god and sim.god.hunger > FED and not shrines(sim).is_empty() else 0.0


## Opens the first shrine with enough for one Mend, and gathers ichor.
static func update(sim: Sim) -> void:
	if not sim.state.worship.opened and not shrines(sim).is_empty():
		sim.state.worship.opened = true
		add(sim, sim.tune.first_faith, sim.tune.first_ichor)
		sim.note("shrine_open")
	add(sim, 0.0, ichor_a_day(sim) * Sim.SLOW / sim.day_ticks())


## Starts a new day's count.
static func new_day(sim: Sim) -> void:
	sim.state.worship.yesterday = sim.state.worship.today
	sim.state.worship.today = 0.0


## Each morning devotion moves toward what people think of the god and of their life here.
static func dawn(sim: Sim) -> void:
	for p in sim.living():
		var reason := clampf(0.5 + p.god_opinion / 150.0 + (p.mood - 50.0) / 150.0, 0.0, 1.0) # what they have reason for
		move(p, (reason - devotion(p)) * DRIFT)


## A granted prayer deepens the devotion of whoever asked. `event` is what was recorded.
static func event(sim: Sim, event: Dictionary) -> void:
	if event.kind == "prayer_granted":
		move(sim.people[event.who], GRANTED)


## Task: visit the shrine, once a day, for job `key`. `brain` finds the way.
static func job(sim: Sim, p: Person, brain: Brain, key: String) -> Dictionary:
	if key != "worship" or sim.is_night() or soul(p).day == sim.day or worth(sim, p) <= 0.0:
		return {}
	var shrine := brain._nearest_building(sim, p, func(b: Building) -> bool: return Data.buildings[b.kind].has("shrine") and not b.removing) # where to go
	return {} if shrine == null else Brain.task("worship", "Worshipping", [["near", shrine.cell], ["worship"]])


## Step ["worship"]: kneels, sings under their breath and makes faith.
static func do_worship(sim: Sim, p: Person, _step: Array) -> int:
	p.task.work += Doer.TICK
	if p.task.work < VISIT:
		return Doer.RUNNING
	var made := worth(sim, p) # faith from this visit
	soul(p).day = sim.day
	sim.state.worship.today += made
	add(sim, made, 0.0)
	p.remember("worship", "Knelt at the shrine", 2, sim.tick + sim.ticks(0.5))
	var words: Array = Data.more.worship.own.lines # what people murmur there
	if sim.rng("worship").randf() < 0.4:
		p.speak(words[sim.rng("worship").randi() % words.size()], sim.tick + 45)
	sim.note_first("worship", p)
	return Doer.DONE


## How `p` stands with the god, for the Thoughts tab of their card. `tab` is the open tab.
static func person_lines(sim: Sim, p: Person, tab: String) -> Array:
	if tab != "thoughts" or shrines(sim).is_empty():
		return []
	return [["Devotion %d%%%s" % [roundi(devotion(p) * 100), "" if is_free(p) else ", but they can't make faith any more"], "plain" if is_free(p) else "bad"]]


## Faith and ichor for the top bar, once there is a shrine.
static func counts(sim: Sim) -> Array:
	if not sim.state.worship.opened:
		return []
	return [["Faith", str(floori(sim.state.worship.faith)), "Made by people at the shrine. Miracles spend it"], ["Ichor", str(floori(sim.state.worship.ichor)), "The god's golden blood. It makes more while well fed. Miracles spend it"]]


## What the shrine, building `b`, holds.
static func building_lines(sim: Sim, b: Building) -> Array:
	if not b.built or not Data.buildings[b.kind].has("shrine"):
		return []
	return [["%d faith of %d, %.1f ichor of %d" % [floori(sim.state.worship.faith), sim.tune.faith_cap, sim.state.worship.ichor, sim.tune.ichor_cap], "plain"]]
