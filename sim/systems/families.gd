class_name Families
extends RefCounted
## People grow older, form couples, have children and die of old age.
##
## Person.more.families holds, for those who have any of it
##   partner  ID of their partner, 0 for none
##   due      day their child will be born, 0 for none; only the one who carries it has it
##   part     the part of a year they have lived since they last turned a year older
##   size     how large to draw them: below 1 for children
## In every function here `sim` is the game, and `p` and `q` are people.

## Age from which children help with light work. Unit: years.
const HELPS := 6
## What children do. Keys of data/jobs.json.
const LIGHT := ["tend", "cook", "farm", "haul", "clean", "study"]
## Opinion two people need of each other to become a couple. Unit: opinion points.
const FOND := 25
## Most years between partners. Unit: years.
const GAP := 15
## Age after which nobody has children. Unit: years.
const FERTILE := 45
## Days from expecting a child to its birth, for people who age with the calendar. Unit: days.
const CARRIED := 15
## Village size above which nobody plans a child. Unit: people.
const CROWDED := 80
## Food needed before a couple plans a child. Unit: days for everyone.
const ENOUGH := 3.0
## Age from which old age may kill. Unit: years.
const OLD := 55
## Chance of dying in a quarter of a year of life at 75, rising with the square of the years past OLD. Unit: share.
const OLD_AGE := 0.2


## What this system keeps about `p`.
static func mine(p: Person) -> Dictionary:
	if not p.more.has("families"):
		p.more.families = {"partner": 0, "due": 0, "part": 0.0, "size": 1.0}
	return p.more.families


## Whole years that people have aged since `day`.
static func aged(sim: Sim, day: int) -> int:
	return floori((sim.day - day) * sim.tune.ageing / Sim.DAYS_PER_YEAR)


## `chance`, drawn once in a quarter of a year of someone's life, as a chance for one season of the calendar. Those who age three times as fast live through three quarters in it.
static func in_season(sim: Sim, chance: float) -> float:
	return 1.0 - pow(1.0 - minf(1.0, chance), sim.tune.ageing)


## How long a child is carried. Unit: days.
static func carried(sim: Sim) -> int:
	return maxi(1, roundi(CARRIED / maxf(1.0, sim.tune.ageing)))


## The partner of `p`, or null if they have none who is alive and lives here.
static func partner(sim: Sim, p: Person) -> Person:
	var q: Person = sim.people.get(p.more.families.partner) if p.more.has("families") else null # who it is
	return q if q and q.alive and not q.gone else null


## Couples form and part, and children are born.
static func new_day(sim: Sim) -> void:
	for p in sim.living():
		var q := partner(sim, p) # who they are with
		if q and p.opinion.get(q.id, 0) < Ties.SOUR and q.here():
			_part(sim, p, q)
		if p.more.has("families") and p.more.families.due and sim.day >= p.more.families.due:
			_born(sim, p)
	var single := Government.adults(sim).filter(func(p: Person) -> bool: return partner(sim, p) == null) # who is free
	single.sort_custom(func(a: Person, b: Person) -> bool: return a.age_years < b.age_years or (a.age_years == b.age_years and a.id < b.id)) # the young find each other first, so that there are children
	for a in single.size():
		for b in range(a + 1, single.size()):
			if _suited(single[a], single[b]) and partner(sim, single[a]) == null and partner(sim, single[b]) == null and sim.rng("families").randf() < sim.tune.courtship_rate:
				join(sim, single[a], single[b])


## True if `p` and `q` could become a couple.
static func _suited(p: Person, q: Person) -> bool:
	return p.opinion.get(q.id, 0) >= FOND and q.opinion.get(p.id, 0) >= FOND and absi(p.age_years - q.age_years) <= GAP and p.age_years >= 18 and q.age_years >= 18 and not p.kin.has(q.id)


## `p` and `q` become a couple.
static func join(sim: Sim, p: Person, q: Person) -> void:
	for pair in [[p, q], [q, p]]:
		mine(pair[0]).partner = pair[1].id
		pair[0].kin[pair[1].id] = "partner"
		Ties.feel(sim, pair[0], pair[1], "partner", true)
	sim.note("couple", p, q)


## `p` can't stand `q` any more, and the two part.
static func _part(sim: Sim, p: Person, q: Person) -> void:
	for pair in [[p, q], [q, p]]:
		mine(pair[0]).partner = 0
		pair[0].kin.erase(pair[1].id)
	Ties.feel(sim, q, p, "parted")
	sim.note("parted", p, q)


## The child `p` carries is born beside them. The other parent may have died since.
static func _born(sim: Sim, p: Person) -> void:
	p.more.families.due = 0
	var other: Person = sim.people.get(p.more.families.get("with", 0)) # the other parent
	var baby := Founding.child(sim, p, other) # the child
	_grow(baby)
	sim.add_person(baby, p.cell)
	Miracles.inherit(baby, p, other)
	sim.note("born", baby, null, "%s and %s" % [p.name, other.name])


## Everyone is a season older, some of the old die, and couples may plan a child.
static func new_season(sim: Sim) -> void:
	for p in sim.residents():
		var own := mine(p) # what is kept about them
		own.part += sim.tune.ageing / 4.0
		var years := floori(own.part) # whole years to add
		own.part -= years
		if years:
			var before: int = p.age_years # until now
			p.age_years += years
			_grow(p)
			if before < Government.ADULT and p.age_years >= Government.ADULT:
				sim.note("of_age", p)
				Lives.grown(sim, p)
			if before < OLD and p.age_years >= OLD:
				var greys: Array = Data.people.greys # colours hair may turn
				p.look.hair = greys[p.id % greys.size()]
	var stream := sim.rng("families") # random numbers for families
	for p in sim.living():
		if sim.day >= Sim.DAYS_PER_YEAR and p.age_years >= OLD and stream.randf() < in_season(sim, OLD_AGE * pow((p.age_years - OLD) / 20.0, 2.0)):
			sim._die(p, "old age")
	if sim.residents().size() >= CROWDED or Government.food_days(sim) < ENOUGH:
		return
	for p in sim.living():
		var q := partner(sim, p) # who they are with
		if q and q.here() and p.id < q.id and p.age_years <= FERTILE and q.age_years <= FERTILE and mine(p).due == 0 and stream.randf() < in_season(sim, sim.tune.birth_rate) / (1.0 + _young(sim, p)):
			mine(p).due = sim.day + carried(sim)
			mine(p)["with"] = q.id
			sim.note("expecting", p, q)


## Children of `p` who are still growing up here.
static func _young(sim: Sim, p: Person) -> int:
	return p.kin.keys().filter(func(id: int) -> bool: return p.kin[id] == "parent" and sim.people.has(id) and sim.people[id].alive and not sim.people[id].gone and sim.people[id].age_years < Government.ADULT).size()


## Sets how large `p` is drawn for their age.
static func _grow(p: Person) -> void:
	mine(p).size = clampf(lerpf(0.45, 1.0, p.age_years / float(Government.ADULT)), 0.45, 1.0)


## Children under six don't work, and those under sixteen only do light `job`s.
static func can_work(_sim: Sim, p: Person, job: String) -> bool:
	return p.age_years >= Government.ADULT or (p.age_years >= HELPS and job in LIGHT)


## A child on the way cheers both parents.
static func mood(sim: Sim, p: Person) -> Array:
	var q := partner(sim, p) # who they are with
	return [["A child on the way", 4.0]] if q and (mine(p).due or mine(q).due) else []


## Says who the partner of `p` is and whether a child is coming, on the Ties tab. `tab` is the open tab.
static func person_lines(sim: Sim, p: Person, tab: String) -> Array:
	var out: Array = [] # the lines
	var q := partner(sim, p) # who they are with
	if tab == "ties" and q:
		out.append(["Together with %s" % q.name, "good"])
		var due := maxi(mine(p).due, mine(q).due) # when the child comes
		if due:
			out.append(["Expecting a child in %d days" % maxi(1, due - sim.day), "good"])
	return out
