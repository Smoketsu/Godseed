class_name Body
extends RefCounted
## Bodies: wounds, bleeding, healing, scars, and who treats whom. data/more/body.json holds the parts, kinds of wound, accidents and words.
##
## Each entry of Person.wounds has
##   part   where it is, a key of "parts" in data/more/body.json
##   kind   what it is, a key of "kinds" there
##   size   how much of the part it takes away now, 0 to 1
##   worst  how large it was at its worst, 0 to 1
##   bleeding  how open it is, 1 for fully open to 0 for closed
##   care   how well it was treated, 0 for not at all to 1
##   why    how it happened, in words, or "" for a blow
##   by     what struck the blow, in words, if a creature did
##   bad    true once it has gone bad: it stops healing and drains health until someone treats it again
## In every function here `sim` is the game, `p` is the person, and `key` is a body part.

## Health below which someone collapses. Unit: share.
const COLLAPSE := 0.25
## Health at which they get up again. Unit: share.
const GET_UP := 0.4
## Total size of wounds above which someone goes to bed. Unit: share of one part.
const BED_WOUNDS := 0.35
## Health below which someone with wounds goes to bed. Unit: share.
const BED_HEALTH := 0.5
## Warmth below which someone who has fallen is carried indoors before anyone treats them. Unit: share of full warmth.
const FREEZING := 0.7
## Warmth from which someone can be counted on to help others, not only themselves. Unit: share of full warmth.
const SHIVERS := 0.15
## How fast someone who has fallen and lies still bleeds, so there is time to carry them in once the fight is over. Unit: share of a standing person's bleeding.
const DOWN := 0.1
## How much of the bleeding stops by itself in a day. Unit: share of a fully open wound.
const CLOTS := 0.5
## Health lost in a day to a wound as large as its part that has gone bad. Unit: share.
const BAD_HARM := 0.9
## How well a wound can be treated with bare hands and clean water. Unit: share.
const PLAIN_CARE := 0.5
## How much better each level of medicine makes it. Unit: share.
const SKILL_CARE := 0.02
## How much better herbs make it, once the village has studied them. Unit: share.
const HERBS := 0.1
## How much better a butcher makes it. Unit: share.
const STEADY := 0.1
## How well a wound is treated with a bandage. Unit: share.
const BANDAGE_CARE := 0.9
## How well people treat themselves, beside being treated by someone else. Unit: multiplier.
const ALONE := 0.5
## Size a wound must have reached to leave a scar. Unit: share.
const SCARS := 0.4
## Hunger below which someone in bed is brought food. Unit: need points.
const BED_HUNGRY := 0.35
## How far an illness must have gone to show. Unit: share.
const SHOWS := 0.25
## How far an illness must have gone to put someone in bed. Unit: share.
const BED_SICK := 0.4
## How near someone must be to catch an illness. Unit: tiles.
const CATCHES := 2.5
## Warmth below which the cold may settle in the lungs. Unit: need points.
const DAMP := 0.25
## How much better herbs make the care of an illness. Unit: share.
const HERB_CARE := 0.3
## How much farther someone ill goes for a bed apart from the others. Unit: tiles.
const APART := 30.0
## Seconds it takes to treat someone. Unit: seconds.
const TREAT_TIME := 5.0


## Condition of body part `key`, from 0 (useless) to 1 (sound).
static func part_health(p: Person, key: String) -> float:
	var left: float = 1.0 - p.scars.get(key, 0.0) # what is left of it
	for w in p.wounds:
		if w.part == key:
			left -= w.size
	return maxf(0.0, left)


## Total size of the wounds of `p`.
static func pain(p: Person) -> float:
	return p.wounds.reduce(func(sum: float, w: Dictionary) -> float: return sum + w.size, 0.0)


## How fast `p` walks for their wounds and age, as a multiplier. A useless leg still lets them limp.
static func walk_pace(p: Person) -> float:
	return lerpf(0.35, 1.0, minf(part_health(p, "legs"), part_health(p, "feet"))) * Losses.left(p, "walk") * Lives.spry(p)


## How fast `p` works for their wounds and illness, as a multiplier.
static func work_pace(p: Person) -> float:
	return lerpf(0.35, 1.0, minf(part_health(p, "arms"), part_health(p, "hands"))) * lerpf(1.0, 0.5, minf(1.0, p.illness.get("sick", 0.0))) * Losses.left(p, "work")


## True if `p` should be in bed.
static func needs_bed(p: Person) -> bool:
	return p.fallen or p.illness.get("sick", 0.0) > BED_SICK or (not p.wounds.is_empty() and (pain(p) > BED_WOUNDS or p.condition < BED_HEALTH))


## True if `p` lies in a bed, asleep or not.
static func in_bed(p: Person) -> bool:
	if p.task.is_empty() or not p.path.is_empty():
		return false
	var step: Array = p.task.steps[p.task.at] # what they are doing
	return step[0] in ["sleep", "lie"] and step[1] > 0


## Wound `w`, an entry of Person.wounds, in words, such as "Bitten leg".
static func words(w: Dictionary) -> String:
	return "%s %s" % [Data.more.body.own.kinds[w.kind].name, Data.more.body.own.parts[w.part].name]


## Gives `p` a wound of `kind` on part `key`, taking away `size` of it. `cause` says how, with {part} for the part; it goes in the Chronicle unless it is "".
static func hurt(sim: Sim, p: Person, kind: String, key: String, size: float, cause: String) -> void:
	size *= Trials.share(p, "hurt")
	p.wounds.append({"part": key, "kind": kind, "size": size, "worst": size, "bleeding": 1.0, "care": 0.0, "bad": false, "why": cause.format({"part": Data.more.body.own.parts[key].name})})
	if cause:
		sim.note("hurt", p, null, cause.format({"part": Data.more.body.own.parts[key].name}))
	if not p.fallen and not p is God:
		p.speak(Data.more.body.own.ouch[sim.rng("body").randi() % Data.more.body.own.ouch.size()], sim.tick + 45)


## A part for a blow to land on, chosen from `keys` with larger parts more likely.
static func pick_part(sim: Sim, keys: Array) -> String:
	var total: float = keys.reduce(func(sum: float, key: String) -> float: return sum + Data.more.body.own.parts[key].weight, 0.0) # all their weights
	var left := sim.rng("body").randf() * total # weight still to pass
	for key in keys:
		left -= Data.more.body.own.parts[key].weight
		if left <= 0.0:
			return key
	return keys.back()


## `p` has just finished a piece of work of `kind` (a key of "accidents" in data/more/body.json), which may have hurt them.
## The first accident comes for certain on the second day, and is small, so that everyone learns to treat wounds before it matters.
static func risk(sim: Sim, p: Person, kind: String) -> void:
	var info: Dictionary = Data.more.body.own.accidents[kind] # what can happen
	var stream := sim.rng("body") # random numbers for bodies
	var early: bool = sim.day >= 1 and not sim.tally.has("hurt") # whether the first accident is due
	if sim.tune.accident_rate <= 0.0 or not (stream.randf() < info.chance * sim.tune.accident_rate or early):
		return
	var size := 0.22 if early else stream.randf_range(0.1, 0.35) * (2.0 if stream.randf() < 0.12 else 1.0) # how bad it is
	hurt(sim, p, info.kind, pick_part(sim, info.parts), size, info.text)
	p.task.steps = p.task.steps.slice(0, p.task.at + 1) # they drop the rest of it


## Wounds bleed, heal and go bad. `days` is the time since the last update. Returns the health they cost, per day.
static func harm(sim: Sim, p: Person, days: float) -> float:
	var harm := _sicken(sim, p, days) # health lost per day
	for w in p.wounds:
		harm += w.size * w.bleeding * Data.more.body.own.kinds[w.kind].bleeds * sim.tune.bleed_harm * (DOWN if p.fallen else 1.0)
		w.bleeding = maxf(0.0, w.bleeding - CLOTS * days)
		Losses.risk(sim, p, w, days)
		if w.bad:
			harm += w.size * BAD_HARM
			if p.illness.is_empty() and not p is God and sim.rng("body").randf() < Data.more.body.own.illness.fever.catch * sim.tune.illness_rate * sim.map.land().illness * days:
				sicken(sim, p, "fever")
			continue
		w.size -= sim.tune.heal_per_day * days * (1.5 if in_bed(p) else 1.0) * (1.0 if w.care > 0.0 else 0.5)
		if sim.rng("body").randf() < sim.tune.infection_rate * w.size * (1.0 - w.care) * days:
			w.bad = true
			w.care = 0.0
			sim.note("wound_bad", p, null, words(w).to_lower())
		if w.size <= 0.0 and w.worst >= SCARS and sim.rng("body").randf() > w.care:
			p.scars[w.part] = minf(0.5, p.scars.get(w.part, 0.0) + w.worst * 0.3)
			sim.note("scar", p, null, Data.more.body.own.parts[w.part].scar)
	p.wounds = p.wounds.filter(func(w: Dictionary) -> bool: return w.size > 0.0)
	return harm


## The illness of `p` grows while their body fights it, and the race ends when they have fought it off. Someone well may catch one from people near,
## or lung rot from long cold. `days` is the time since the last update. Returns the health it costs, per day.
static func _sicken(sim: Sim, p: Person, days: float) -> float:
	var kinds: Dictionary = Data.more.body.own.illness # how each behaves
	if p.illness.is_empty():
		var stream := sim.rng("body") # random numbers for bodies
		if p.warmth < DAMP and stream.randf() < kinds.lungs.chill * sim.tune.illness_rate * sim.map.land().illness * days:
			sicken(sim, p, "lungs")
			return 0.0
		for q in sim.living():
			var ill: String = q.illness.get("kind", "") # what they have
			if ill == "" or q == p or q.illness.sick <= SHOWS or kinds[ill].catch <= 0.0 or ill == "fever" or (ill == "flu" and sim.day < p.immune_until) or q.cell.z != p.cell.z or WorldMap.distance(p.cell, q.cell) >= CATCHES:
				continue
			if stream.randf() < kinds[ill].catch * (sim.tune.flu_rate if ill == "flu" else sim.tune.illness_rate) * days:
				sicken(sim, p, ill)
			break
		return 0.0
	var info: Dictionary = kinds[p.illness.kind] # how theirs behaves
	var own := p.illness # shorthand
	own.sick = minf(1.0, own.sick + info.grows * days * (1.0 - 0.6 * own.care))
	var cause_left: bool = own.kind == "fever" and p.wounds.any(func(w: Dictionary) -> bool: return w.bad) # a fever can't pass while the wound is bad
	if not cause_left and (own.care > 0.0 or not info.get("care_only", false)):
		own.fight += info.fights * days * (1.5 if in_bed(p) else 1.0) * (0.5 if p.hunger < 0.2 or p.warmth < (0.6 if own.kind == "lungs" else 0.3) else 1.0) * (0.5 + own.care if own.kind != "flu" else 1.0)
	if own.fight >= 1.0:
		p.illness = {}
		if own.kind == "flu":
			p.immune_until = sim.day + Sim.DAYS_PER_YEAR
	return info.harm * maxf(0.0, own.sick - 0.7) / 0.3


## `p` comes down with `kind`, a key of "illness" in data/more/body.json, unless they are ill already.
static func sicken(sim: Sim, p: Person, kind: String = "flu") -> void:
	if not p.illness.is_empty():
		return
	p.illness = {"kind": kind, "sick": Data.more.body.own.illness[kind].starts, "fight": 0.0, "care": 0.0}
	sim.note("ill", p, null, ailment(p))


## The illness of `p` in words, such as "the flu".
static func ailment(p: Person) -> String:
	return Data.more.body.own.illness[p.illness.kind].name


## Someone who digs in ruins may breathe in husk sickness. `p` is who.
static func ruins(sim: Sim, p: Person) -> void:
	if sim.day >= Sim.DAYS_PER_YEAR and sim.rng("body").randf() < Data.more.body.own.illness.husk.ruin * sim.tune.illness_rate * sim.map.land().husk:
		sicken(sim, p, "husk")


## Flu may arrive with any day of autumn or winter, while nobody has it.
static func new_day(sim: Sim) -> void:
	var people := sim.living().filter(func(p: Person) -> bool: return sim.day >= p.immune_until) # who could catch it
	if sim.season() >= 2 and not people.is_empty() and sim.living().all(func(p: Person) -> bool: return p.illness.is_empty()) and sim.rng("body").randf() < Data.more.body.own.illness.flu.season_chance * sim.tune.flu_rate * sim.map.land().illness:
		sicken(sim, people[sim.rng("body").randi() % people.size()])


## Pain and illness lower the mood of `p`.
static func mood(_sim: Sim, p: Person) -> Array:
	var out: Array = [] # the reasons
	if not p.wounds.is_empty():
		out.append(["In pain", -minf(25.0, pain(p) * 30.0)])
	if not p.illness.is_empty():
		out.append(["Down with " + ailment(p), -10.0 * p.illness.sick])
	return out


## Warns about people who are hurt or ill with nobody on the way to them.
static func alerts(sim: Sim) -> Array:
	var waiting := sim.living().filter(func(p: Person) -> bool: return untreated(p) and not sim.held.has("t%d" % p.id)) # who they are
	return [] if waiting.is_empty() else [["%s: hurt or ill, and nobody is treating them. Raise Treat in people's work" % sim._names(waiting), {"window": "work"}]]


## What is wrong with `p`, worst first, for the Health tab of their card. `tab` is the open tab.
static func person_lines(_sim: Sim, p: Person, tab: String) -> Array:
	var out: Array = [] # the lines
	if tab != "health":
		return out
	var worst := p.wounds.duplicate() # largest first
	worst.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.size > b.size)
	for w in worst:
		out.append(["%s, %d%%, %s" % [words(w), roundi(w.size * 100), "gone bad" if w.bad else ("healing" if w.care > 0.0 else "untreated")], "good" if w.care > 0.0 else "bad"])
	if not p.illness.is_empty():
		out.append(["%s, %d%% fought off%s. %s" % [ailment(p).trim_prefix("the ").capitalize(), mini(99, roundi(p.illness.fight * 100)), "" if p.illness.care > 0.0 else ", untreated", Data.more.body.own.illness[p.illness.kind].note], "bad"])
	for key in p.scars:
		out.append(["Has a %s" % Data.more.body.own.parts[key].scar, "plain"])
	return out


## Step ["treat", person ID]: sees to someone. They stop what they are doing for it. `step` is the step.
static func do_treat(sim: Sim, p: Person, step: Array) -> int:
	var q := sim.being(step[1]) # who is hurt
	if not q.here() or not (untreated(q) or Workplaces.waits(sim, q)) or q.cell.z != p.cell.z or WorldMap.distance(p.cell, q.cell) > 2.5 + Giant.girth(sim, p, q):
		return Doer.FAILED
	if q != p and not q is God and q.awake() and q.task.get("job", "") not in ["rest", "heal"]:
		sim._doer.stop(sim, q)
		sim._brain.begin(sim, q, Brain.task("rest", "Being looked after", [["wait", TREAT_TIME * 2.0]]))
	if not sim._doer._work(sim, p, TREAT_TIME):
		return Doer.RUNNING
	treat(sim, p, q)
	return Doer.DONE


## Step ["carry", person ID, bed ID]: carries someone who has collapsed to a bed. `step` is the step.
static func do_carry(sim: Sim, p: Person, step: Array) -> int:
	var q: Person = sim.people[step[1]] # who is carried
	var bed: Building = sim.buildings.get(step[2]) # where to
	if not q.here() or not q.fallen or bed == null or Traits.sleeper(sim, q, bed):
		return Doer.FAILED
	var result := sim._doer._walk(sim, p, ["go", bed.cell, "loaded"]) # the way there
	q.cell = p.cell
	if result == Doer.DONE:
		sim._doer.stop(sim, q)
		sim._brain.begin(sim, q, Brain.task("down", "Collapsed", [["lie", bed.id]]))
		sim.note("carried", p, q)
	return result


## Step ["lie", bed ID or 0]: lies there until well enough to be up, or hungry or cold enough to have to be.
static func do_lie(sim: Sim, p: Person, _step: Array) -> int:
	p.rest = minf(1.0, p.rest + sim.tune.sleep_per_day / sim.day_ticks())
	if p.fallen:
		return Doer.RUNNING
	return Doer.DONE if not needs_bed(p) or (p.hunger < 0.2 and sim.tick % 50 == 0) or (p.warmth < 0.12 and sim.temp_at(p.cell) < sim.tune.comfort_temp) else Doer.RUNNING


## Lets `p` collapse or get up, as their health allows.
static func stand_or_fall(sim: Sim, p: Person) -> void:
	if p.fallen and p.condition >= GET_UP:
		p.fallen = false
	elif not p.fallen and p.condition < COLLAPSE:
		p.fallen = true
		sim.note("fell", p)
	if p.fallen and p.task.get("job", "") != "down":
		var bed: int = p.task.steps[p.task.at][1] if in_bed(p) else 0 # the bed they are in, if any
		sim._doer.stop(sim, p)
		sim._brain.begin(sim, p, Brain.task("down", "Collapsed", [["lie", bed]]))


## True if `p` has a wound nobody has treated, one that has gone bad, or an illness that shows and nobody has seen to.
static func untreated(p: Person) -> bool:
	return p.wounds.any(func(w: Dictionary) -> bool: return w.care == 0.0) or (p.illness.get("sick", 0.0) > SHOWS and p.illness.care == 0.0)


## What `q` needs from others now: "treat", "carry", "feed", or "" for nothing.
static func need(sim: Sim, q: Person) -> String:
	if q.fallen and q.warmth < FREEZING and not in_bed(q) and sim.temp_at(q.cell) < sim.tune.comfort_temp - 5.0 and free_bed(sim, q): # the cold kills sooner than the bleeding does
		return "carry"
	if untreated(q) or Workplaces.waits(sim, q):
		return "treat"
	if q.fallen and not in_bed(q) and free_bed(sim, q):
		return "carry"
	if q.hunger < BED_HUNGRY and q.task.get("job", "") in ["rest", "down"]:
		return "feed"
	return ""


## The person `p` should see to now, or null. The nearest person able to does it; those who should be in bed themselves come last, and treating oneself last of all.
static func patient(sim: Sim, p: Person) -> Person:
	if p.fallen or p.age_years < Families.HELPS or p.priorities.get("heal", 0) == 0:
		return null
	for q in sim.beings():
		if q is God and Growing.size(sim) > 0: # a crew sees to it: see Groom
			continue
		if (q.wounds.is_empty() and q.illness.is_empty() and not q.fallen) or sim.held.has("t%d" % q.id) or need(sim, q) == "" or (q == p and need(sim, q) != "treat"):
			continue
		var cost := func(r: Person) -> float: return WorldMap.distance(r.cell, q.cell) + (200.0 if r == q else (100.0 if needs_bed(r) else 0.0)) # how poorly placed someone is to help
		var best := p # best placed so far
		for r in sim.living():
			if r != p and r.age_years >= Families.HELPS and not r.fallen and r.awake() and r.warmth > SHIVERS and not Squads.threat(sim, r.cell, Squads.NOTICE) and r.priorities.get("heal", 0) > 0 and r.task.get("job", "") != "heal" and not r.task.get("ordered", false) and cost.call(r) < cost.call(best) and sim.map.can_reach(r.cell, q.cell):
				best = r
		if best == p and sim.map.can_reach(p.cell, q.cell):
			return q
	return null


## Task: see to whoever `p` should, or lie down if they need to. Empty if nobody needs it. `brain` plans it.
static func urgent(sim: Sim, p: Person, brain: Brain) -> Dictionary:
	var plan := _help(sim, p, brain) # someone else first
	return lie_down(sim, p, brain) if plan.is_empty() and needs_bed(p) else plan


## Task: see to whoever `p` should, planned with `brain`. Empty if nobody needs it.
static func _help(sim: Sim, p: Person, brain: Brain) -> Dictionary:
	var q := patient(sim, p) # who needs help
	if q == null:
		return {}
	var hold := ["t%d" % q.id] # so nobody else sets out too
	match need(sim, q):
		"treat":
			var steps := [["meet", q.id], ["treat", q.id]] # what to do
			var cure := Workplaces.medicine(sim, p, brain, q) # medicine to bring
			if cure and WorldMap.distance(p.cell, cure.cell) < 60.0:
				return Brain.task("heal", "Bringing %s %s" % ["themselves" if q == p else q.name, Data.items[cure.kind].one], [["go", cure.cell], ["take", cure.id, 1]] + steps, hold, [[cure.id, 1]])
			var cloth := brain._nearest_item(sim, p, func(kind: String) -> bool: return kind == "bandage") if not q.wounds.is_empty() else null # a bandage to bring
			if cloth and WorldMap.distance(p.cell, cloth.cell) < 40.0:
				return Brain.task("heal", "Bandaging %s" % ("themselves" if q == p else q.name), [["go", cloth.cell], ["take", cloth.id, 1]] + steps, hold, [[cloth.id, 1]])
			return Brain.task("heal", "Treating %s" % ("their own wounds" if q == p else q.name), steps, hold)
		"carry":
			return Brain.task("heal", "Carrying %s to bed" % q.name, [["meet", q.id], ["carry", q.id, free_bed(sim, q).id]], hold)
	var food := brain.food_for(sim, p) # what to bring
	if food == null:
		return {}
	var each: float = Data.items[food.kind].food # hunger restored by one piece
	var amount := mini(clampi(roundi((1.0 - q.hunger) / each), 1, 4), food.count - food.reserved) # pieces to bring
	return Brain.task("heal", "Bringing %s food" % q.name, [["go", food.cell], ["take", food.id, amount], ["meet", q.id], ["give", q.id, amount * each, "fed"]], hold, [[food.id, amount]])


## True if somebody else sleeps close enough to bed `b` to catch what `p` has.
static func shared(sim: Sim, p: Person, b: Building) -> bool:
	return sim.buildings.values().any(func(other: Building) -> bool: return other != b and other.is_a("bed") and other.owner != 0 and other.owner != p.id and other.cell.z == b.cell.z and WorldMap.distance(other.cell, b.cell) < CATCHES)


## The bed `p` should lie in: their own, or the nearest nobody else owns or lies in. Someone with a catching illness looks for one apart from the others. Null if there is none.
static func free_bed(sim: Sim, p: Person) -> Building:
	var best: Building = null # best so far
	var catching: bool = not p.illness.is_empty() and p.illness.kind != "fever" and Data.more.body.own.illness[p.illness.kind].catch > 0.0 # whether others should sleep apart from them
	for b in sim.buildings.values():
		if not b.is_a("bed") or not b.built or b.removing or Traits.sleeper(sim, p, b) or not sim.map.can_reach(p.cell, b.cell):
			continue
		if b.owner == p.id and not (catching and shared(sim, p, b)):
			return b
		if (b.owner == 0 or b.owner == p.id) and (best == null or WorldMap.distance(p.cell, b.cell) + (APART if catching and shared(sim, p, b) else 0.0) < WorldMap.distance(p.cell, best.cell) + (APART if catching and shared(sim, p, best) else 0.0)):
			best = b
	return best


## Task: lie down until well enough to be up, in a bed if there is one, else by a fire. `brain` finds the fire.
static func lie_down(sim: Sim, p: Person, brain: Brain) -> Dictionary:
	var bed := free_bed(sim, p) # where to lie
	if bed:
		return Brain.task("rest", "Resting in bed", [["go", bed.cell], ["lie", bed.id]])
	return Brain.task("rest", "Resting", [["go", brain._by_fire(sim, p, 1)], ["lie", 0]])


## `medic` treats every wound of `p`.
static func treat(sim: Sim, medic: Person, p: Person) -> void:
	var cures: Array = Data.items[medic.carry_kind].get("cures", []) if medic.carry_kind else [] # illnesses that what they brought is good for
	var bound := (medic.carry_kind == "bandage" or "fever" in cures) and not p.wounds.is_empty() # whether they brought a bandage or a salve
	var well := Quality.effect(medic.carry_mark) if bound or not cures.is_empty() else 1.0 # how well that was made
	if bound or not cures.is_empty():
		medic.carry_kind = ""
		medic.carry_count = 0
	var care := (BANDAGE_CARE * well if bound else PLAIN_CARE) * (ALONE if medic == p else 1.0) + (Skills.level(medic, "medicine") - Skills.PLAIN) * SKILL_CARE + (STEADY if Traits.has(medic, "butcher") else 0.0) + (HERBS if Research.knows(sim, "herbs") else 0.0) # how well it is done
	care = clampf(care, 0.1, 1.0)
	for w in p.wounds:
		if w.care == 0.0 or (w.bad and "fever" in cures):
			w.care = 1.0 if "fever" in cures else care
			w.bad = false
			w.bleeding *= 0.0 if bound else 1.0 - care
	if not p.illness.is_empty():
		var right: bool = p.illness.kind in cures # whether they brought the right medicine
		p.illness.dosed = right or p.illness.care > 0.0 # nobody comes back more than once
		p.illness.care = 1.0 if right else clampf(care + (HERB_CARE if Research.knows(sim, "herbs") else 0.0), 0.1, 1.0)
		if right:
			p.illness.fight += Workplaces.CURES * well
	var wounded := not p.wounds.is_empty() # whether it was more than an illness
	sim.note_first("treated", medic, "", p)
	if wounded and sim.god == null:
		sim._learn("wound")
	if medic == p:
		return
	if p is God:
		p.opinion[medic.id] = mini(100, p.opinion.get(medic.id, 0) + 10)
		return
	Ties.feel(sim, p, medic, "tended")
	medic.speak(Data.more.body.own.treat[sim.rng("body").randi() % Data.more.body.own.treat.size()], sim.tick + 45, p.id)
	if p.awake():
		p.speak(Data.more.body.own.thanks[sim.rng("body").randi() % Data.more.body.own.thanks.size()], sim.tick + 46, medic.id)
