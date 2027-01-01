class_name GodDoer
extends Doer
## Carries out what the hatchling chose. It shares walking, taking, eating and storing with people, and adds the steps only it does.
## In every function here `sim` is the game, `p` is the hatchling, and `step` is the step: its name, then its details.


## The being that `step` names, if it is close enough to touch, else null.
func _touch(sim: Sim, p: Person, step: Array) -> Person:
	var q := sim.being(step[1]) # who it reached for
	return q if q and q.here() and q.cell.z == p.cell.z and WorldMap.distance(p.cell, q.cell) < 2.5 + Giant.half(sim) else null


## Step ["deed", what]: the thing is done; now it can be praised or scolded. `what` is optional and fills {what} in the words.
func _do_deed(sim: Sim, p: Person, step: Array) -> int:
	var doing: Dictionary = (p as God).doing # what it was doing
	GodMind.did(sim, p, doing.act, doing.key, sim.being(doing.who), step[1] if step.size() > 1 else "")
	return DONE


## Step ["snatch", person ID]: takes the food out of someone's hands.
func _do_snatch(sim: Sim, p: Person, step: Array) -> int:
	var q := _touch(sim, p, step) # who has the food
	if q == null or q.carry_count <= 0 or Data.items[q.carry_kind].food <= 0:
		return FAILED
	p.carry_kind = q.carry_kind
	p.carry_count = q.carry_count
	p.carry_fresh = q.carry_fresh
	p.carry_mark = q.carry_mark
	q.carry_kind = ""
	q.carry_count = 0
	sim._doer.stop(sim, q)
	q.think_at = sim.tick + 20
	return DONE


## Step ["hand_over", person ID]: gives someone the food it carries.
func _do_hand_over(sim: Sim, p: Person, step: Array) -> int:
	var q := _touch(sim, p, step) # who eats
	if q == null or p.carry_count <= 0:
		return FAILED
	q.hunger = minf(1.0, q.hunger + Data.items[p.carry_kind].food * p.carry_count)
	p.carry_count = 0
	p.carry_kind = ""
	return DONE


## Step ["bury"]: hides food only it knows of.
func _do_bury(sim: Sim, p: Person, _step: Array) -> int:
	if not _spend(p, 3.0):
		return RUNNING
	var count := p.carry_count # pieces buried
	p.carry_count = 0
	sim.drop(p.carry_kind, count, p.cell, p.carry_fresh, p.id, p.carry_mark)
	p.carry_kind = ""
	return DONE


## Step ["put"]: puts down what it carries on the tile it went to, which a big body only reaches.
func _do_put(sim: Sim, p: Person, step: Array) -> int:
	var to: Array = p.task.steps[p.task.at - 1] # how it got here
	if p.carry_count <= 0 or to[0] != "go" or not Giant.at(sim, p, to[1]):
		return super(sim, p, step)
	var count := p.carry_count # pieces put down
	p.carry_count = 0
	sim.drop(p.carry_kind, count, to[1], p.carry_fresh, 0, p.carry_mark)
	p.carry_kind = ""
	return DONE


## Adds a tick to `p`'s current step and returns true once `seconds` have passed.
func _spend(p: Person, seconds: float) -> bool:
	p.task.work += TICK
	return p.task.work >= seconds


## Step ["romp", person ID]: someone puts down their work to play with it.
func _do_romp(sim: Sim, p: Person, step: Array) -> int:
	var q := _touch(sim, p, step) # who plays
	if q == null:
		return FAILED
	if p.task.work == 0.0:
		sim._doer.stop(sim, q)
		sim._brain.begin(sim, q, Brain.task("play", "Playing with %s" % p.name, [["wait", 5]]))
	if not _spend(p, 5.0):
		return RUNNING
	(p as God).play = minf(1.0, (p as God).play + 0.45)
	p.company = minf(1.0, p.company + 0.3)
	q.company = minf(1.0, q.company + 0.3)
	return DONE


## Step ["dig", tile]: digs up a plant.
func _do_dig(sim: Sim, p: Person, step: Array) -> int:
	var i := WorldMap.index(step[1]) # the plant's tile
	if sim.map.feature[i] != WorldMap.Feature.CROP:
		return FAILED
	if not _spend(p, 3.0):
		return RUNNING
	sim.map.set_feature(i, WorldMap.Feature.NONE)
	(p as God).play = minf(1.0, (p as God).play + 0.35)
	return DONE


## Step ["nuzzle", person ID]: leans on someone, which warms and cheers them.
func _do_nuzzle(sim: Sim, p: Person, step: Array) -> int:
	var q := _touch(sim, p, step) # who it sits with
	if q == null:
		return FAILED
	q.warmth = minf(1.0, q.warmth + 0.006)
	if not _spend(p, 4.0):
		return RUNNING
	q.company = minf(1.0, q.company + 0.4)
	p.company = minf(1.0, p.company + 0.2)
	return DONE


## Step ["trot", person ID, seconds]: keeps close to someone wherever they go.
func _do_trot(sim: Sim, p: Person, step: Array) -> int:
	var q := sim.being(step[1]) # who to follow
	if q == null or not q.here() or _spend(p, step[2]):
		return DONE
	if WorldMap.distance(p.cell, q.cell) > 2.5 + Giant.half(sim) or q.cell.z != p.cell.z or not p.path.is_empty():
		if not p.path.is_empty() and WorldMap.distance(p.path.back(), q.cell) > 3.0:
			p.path = []
		if _walk(sim, p, ["near", q.cell]) == FAILED:
			return FAILED
	return RUNNING


## Step ["stay", seconds]: lies down here for a while.
func _do_stay(_sim: Sim, p: Person, step: Array) -> int:
	return DONE if _spend(p, step[1]) else RUNNING


## Step ["doze"]: sleeps until rested, or until hunger wakes it.
func _do_doze(sim: Sim, p: Person, _step: Array) -> int:
	p.rest = minf(1.0, p.rest + sim.tune.sleep_per_day / sim.day_ticks())
	return DONE if p.hunger < 0.1 or (p.rest >= 1.0 and not sim.is_night()) or (p.rest > 0.8 and sim.day_time > 0.27 and sim.day_time < 0.5) else RUNNING


## Step ["howl", seconds]: throws its head back.
func _do_howl(_sim: Sim, p: Person, step: Array) -> int:
	return DONE if _spend(p, step[1]) else RUNNING


## Step ["wake"]: everyone in earshot is kept awake by its howling.
func _do_wake(sim: Sim, p: Person, _step: Array) -> int:
	for q in sim.living():
		if q.cell.z == p.cell.z and WorldMap.distance(q.cell, p.cell) < 12.0:
			q.rest = maxf(0.0, q.rest - 0.04)
			q.remember("howling", Forms.say(sim, "Kept awake by howling"), -4, sim.tick + sim.ticks(0.6))
	p.company = minf(1.0, p.company + 0.25)
	return DONE


## Step ["sniff", seconds]: looks around somewhere new.
func _do_sniff(_sim: Sim, p: Person, step: Array) -> int:
	if not _spend(p, step[1]):
		return RUNNING
	(p as God).play = minf(1.0, (p as God).play + 0.3)
	return DONE


## Step ["bring"]: drops what it found by the shell.
func _do_bring(sim: Sim, p: Person, _step: Array) -> int:
	var find: Dictionary = Data.god.finds[sim.rng("god").randi() % Data.god.finds.size()] # what it found
	sim.drop(find.item, int(find.count), p.cell)
	p.task.steps.append(["deed", Forms.say(sim, find.text)])
	return DONE


## Step ["snarl", person ID]: shows its teeth.
func _do_snarl(sim: Sim, p: Person, step: Array) -> int:
	if _touch(sim, p, step) == null:
		return FAILED
	return DONE if _spend(p, 2.5) else RUNNING


## Step ["ask", seconds]: bows to the player and waits. Being ignored by a hand that hasn't touched it that day costs a little trust.
func _do_ask(_sim: Sim, p: Person, step: Array) -> int:
	if not _spend(p, step[1]):
		return RUNNING
	if not (p as God).cared:
		GodMind.trusts(p, -0.01, "you ignored it when it asked to play")
	return DONE


## Step ["face"]: turns to the player.
func _do_face(_sim: Sim, p: Person, _step: Array) -> int:
	return DONE if _spend(p, 1.0) else RUNNING


## Step ["confess", action]: owns up to what it did, or hides from it. Either way the matter is closed.
func _do_confess(sim: Sim, p: Person, step: Array) -> int:
	var g := p as God # shorthand
	if g.sorry.is_empty():
		return DONE
	var text: String = g.sorry.text # what it did
	g.sorry = {}
	GodMind.did(sim, g, step[1], GodMind.situation(step[1]), null, text)
	return DONE


## Step ["grab"]: picks up the stick.
func _do_grab(_sim: Sim, p: Person, _step: Array) -> int:
	var g := p as God # shorthand
	g.stick = Vector3i.MAX
	g.play = minf(1.0, g.play + 0.4)
	GodMind.trusts(g, 0.015, "fetching your stick")
	return DONE
