class_name GodMind
extends RefCounted
## The hatchling's mind: its needs, how it chooses what to do, and how it learns. GodDoer carries out what it chooses.
##
## Each action in data/god.json has a _try_ function here. It returns {} when the action makes no sense now, or a chance to do it:
##   urge  how much a need calls for it, 0 to 1
##   steps steps for GodDoer, with ["deed"] where the thing is done
##   who   the person it is about, if any
##   keys, promised  things to reserve, as in Brain.task
##   object  replaces the action's second tag, so that lessons about one person stay about them
## The best score wins: urge + 0.8 × habit + temperament (-0.5 to 0.5) + a little chance (0 to 0.1).
## In every function here `sim` is the game, `g` is the hatchling, `act` is an action's key and `key` is a situation (four tags joined by "|").

## How much a habit counts beside a need. Unit: multiplier.
const HABIT_WEIGHT := 0.8
## Most that chance adds to a score. Unit: score.
const CHANCE := 0.1
## Score below which nothing is worth doing. Unit: score.
const LEAST := 0.3
## Food in its belly below which it eats whatever it has learned, so no lesson can starve it. Unit: need points.
const STARVING := 0.15
## Deeds it remembers for praise and scolding. Unit: deeds.
const DEEDS := 8
## Most trust it can gain in a day. Unit: share.
const TRUST_A_DAY := 0.08
## Extra trust from the first kind touch of a day: a stroke, a meal or a thrown stick. Unit: share.
const FIRST_TOUCH := 0.05
## Why the first kind touch of the day counts, as its panel says it. It is also how the first one is told from the rest.
const FIRST := "your first kind touch"
## Trust lost each morning once it has gone two days or more without the hand. Unit: share.
const NEGLECT := 0.02
## Trust above which it owns up, and below which it hides things and won't ask to play. Unit: share.
const HIGH := 0.6
## See HIGH. Unit: share.
const LOW := 0.35
## Time in which a deed is still the obvious thing to judge. Unit: ticks.
const JUST_NOW := 80
## What doesn't wait for a meal.
const AT_ONCE := ["cower", "flee", "fume", "tantrum"]
## What it does about hunger. Unit: none.
const EATS := ["eat_store", "eat_ground", "snatch", "barge"]
## How far it sees people it can copy. Unit: tiles.
const SEES := 9.0
## Share of a full lesson that people's own thanks and complaints teach it. Unit: share.
const PEOPLE_TEACH := 0.12
## Degrees colder than a person that it finds comfortable. Unit: degrees C.
const FUR := 8.0
## Fondness above which it grieves for someone. Unit: opinion points.
const LOVED := 25


## Brings the hatchling into the world beside the egg, and has it follow whoever is closest to it.
static func hatch(sim: Sim) -> void:
	var g := God.new() # the hatchling
	g.id = sim.new_id()
	var stream := sim.rng("god") # its random numbers
	var names: Array = Data.god.names # names people might give it
	g.name = names[stream.randi() % names.size()]
	g.age_years = 0
	g.cell = sim.doorstep()
	g.hunger = 0.4
	g.rest = 0.9
	g.warmth = 0.8
	g.company = 0.5
	g.born = sim.tick
	for axis in g.temper:
		g.temper[axis] = snappedf(stream.randf_range(-0.5, 0.5), 0.01)
	Mortal.reborn(sim, g)
	sim.god = g
	sim.egg.cold = false
	g.caretaker = _closest(sim, g)
	for p in sim.living():
		g.opinion[p.id] = 20 if p.id == g.caretaker else 5
		p.god_opinion = 20 if p.id == g.caretaker else 0
	var keeper := sim.being(g.caretaker) # who it follows
	if keeper:
		keeper.speak(Data.god.names_it[0].format({"god": g.name}), sim.tick + 80)
	sim.note("hatch", g, keeper)


## The person best suited to look after it: whoever it likes best, then who sat with the egg most, then who does the egg job first. 0 if nobody is left.
static func _closest(sim: Sim, g: God) -> int:
	var best: Person = null # best so far
	var rank := func(p: Person) -> Array: return [g.opinion.get(p.id, 0), sim.egg.sitters.get(p.id, 0), 1 if Traits.has(p, "egg_drawn") else 0, -p.priorities.get("tend", 0) if p.priorities.get("tend", 0) else -9] # what counts, most important first
	for p in sim.living():
		if best == null or rank.call(p) > rank.call(best):
			best = p
	return best.id if best else 0


## Moves it forward one tick.
static func update(sim: Sim) -> void:
	var g := sim.god # shorthand
	var days := 1.0 / sim.day_ticks() # share of a day in one tick
	var asleep: bool = g.task.get("job", "").begins_with("sleep_") and g.path.is_empty() # already lying down
	g.hunger = maxf(0.0, g.hunger - sim.tune.hunger_per_day / Forms.of(sim).gulp * days * (0.6 if asleep else 1.0))
	if not asleep:
		g.rest = maxf(0.0, g.rest - sim.tune.rest_per_day * days)
		g.play = maxf(0.0, g.play - sim.tune.god_play_per_day * days)
		g.company = maxf(0.0, g.company - sim.tune.god_company_per_day * Forms.of(sim).lonely * days)
	if sim.tick % Sim.SLOW == 0:
		_update_slowly(sim, g)
	if sim.tick < g.held_until:
		return
	if not g.order.is_empty() and sim.tick >= g.order.at:
		_obey(sim, g)
	if not g.task.is_empty():
		sim._god_doer.run(sim, g)
	elif sim.tick >= g.think_at:
		g.think_at = sim.tick + 8
		think(sim, g)


## Slower changes: warmth, safety, company, copying and giving up a task for something urgent.
static func _update_slowly(sim: Sim, g: God) -> void:
	var days := Sim.SLOW / sim.day_ticks() # share of a day since the last update
	var felt := sim.temp_at(g.cell) + Den.warmth(sim, g) + FUR * (1 + Growing.size(sim)) # air temperature, helped by fur, and by its size
	g.warmth = clampf(g.warmth + clampf((felt - sim.tune.comfort_temp) * sim.tune.warmth_rate, -5.0, 5.0) * days, 0.0, 1.0)
	g.safety = minf(g.safety, 0.25) if sim.storm else minf(1.0, g.safety + sim.tune.god_calm_per_day * days)
	if sim.living().any(func(p: Person) -> bool: return p.cell.z == g.cell.z and WorldMap.distance(p.cell, g.cell) < 4.0):
		g.company = minf(1.0, g.company + 0.012)
	if not g.sorry.is_empty() and sim.tick >= g.sorry.until:
		g.sorry = {}
	if not Giant.big(sim, g) and not sim.can_get(g, sim.doorstep()): # shut in by a wall: it squeezes out, since it can't take one down
		var gap := sim.map.nearest_where(g.cell, 12, func(c: Vector3i) -> bool: return sim.map.can_reach(sim.doorstep(), c)) # closest tile on the right side
		if gap != Vector3i.MAX:
			sim._god_doer.stop(sim, g)
			g.cell = gap
	var keeper := sim.being(g.caretaker) # who looks after it
	if keeper == null or not keeper.alive or keeper.gone:
		g.caretaker = _closest(sim, g)
		if g.caretaker:
			sim.note("god_keeper", g, sim.being(g.caretaker))
	elif sim.tick % (Sim.SLOW * 15) == 0:
		_copy_work(sim, g, keeper)
	var act: String = g.doing.get("act", "") # what it is doing
	if not g.task.is_empty() and not g.task.ordered and act not in AT_ONCE + ["fight", "guard"] and (g.safety < 0.3 or (g.hunger < STARVING and act not in EATS and sim._brain.food_for(sim, g))):
		sim._god_doer.stop(sim, g)
		g.think_at = sim.tick


## Things settled each morning: trust falls if nobody touched it, and it grows a little more like its caretaker.
static func morning(sim: Sim) -> void:
	var g := sim.god # shorthand
	g.alone = 0 if g.cared else g.alone + 1
	if g.alone > 1 and g.trust > LOW: # one busy day is forgiven, and neglect alone never makes it wary
		trusts(g, maxf(-NEGLECT, LOW - g.trust), "two days or more without you")
	g.trust_before = g.trust_why
	g.trust_why = {}
	g.cared = false
	g.trust_today = 0.0
	var keeper := sim.being(g.caretaker) # who it lives with
	if keeper:
		for key in keeper.traits:
			for axis in Data.god.trait_tempers[key]:
				shift(g, axis, Data.god.trait_tempers[key][axis] * 0.02)


## Moves temperament `axis` by `by`, within limits.
static func shift(g: God, axis: String, by: float) -> void:
	g.temper[axis] = clampf(g.temper[axis] + by, -1.0, 1.0)


## Changes its trust in the player by `by`, for the reason `why`, in words for its panel. Only so much can be gained in a day.
static func trusts(g: God, by: float, why: String) -> void:
	if by > 0.0:
		by = minf(by, TRUST_A_DAY - g.trust_today)
		g.trust_today += by
	var was := g.trust # trust before
	g.trust = clampf(g.trust + by, 0.0, 1.0)
	if not is_equal_approx(g.trust, was):
		g.trust_why[why] = g.trust_why.get(why, 0.0) + g.trust - was


## The first kind touch of a day adds FIRST_TOUCH.
static func _touched(g: God) -> void:
	if not g.trust_why.has(FIRST):
		trusts(g, FIRST_TOUCH, FIRST)


## Its trust for its panel, as [text, tone] pairs: how much, what changed it today and yesterday, and what would raise it.
static func trust_lines(g: God) -> Array:
	var out := [["Trust %d of 100: %s" % [roundi(g.trust * 100), "it trusts you" if g.trust >= HIGH else ("it is not sure of you yet" if g.trust >= LOW else "it is wary of you")], "title"]] # the lines
	for day in [["Today", g.trust_why], ["Yesterday", g.trust_before]]:
		if not day[1].is_empty():
			var total: float = day[1].values().reduce(func(sum: float, x: float) -> float: return sum + x, 0.0) # the day's change
			out.append(["%s: %s" % [day[0], ", ".join(day[1].keys().map(func(why: String) -> String: return "%s %s" % [why, points(day[1][why])]))], "good" if total > 0.0 else "bad"])
	if g.trust < 1.0:
		if not g.trust_why.has(FIRST):
			out.append(["No kind touch yet today. The first stroke, meal or thrown stick adds %s." % points(FIRST_TOUCH), "plain"])
		elif TRUST_A_DAY - g.trust_today > 0.001:
			out.append(["Stroke it, play fetch or feed it when hungry for up to %s more today." % points(TRUST_A_DAY - g.trust_today), "quiet"])
		else:
			out.append(["It can't gain more trust today. Come back tomorrow.", "quiet"])
	return out


## `by`, a share, as signed points out of 100, such as "+1.5".
static func points(by: float) -> String:
	return "%s%s" % ["+" if by > 0.0 else "-", String.num(absf(by) * 100.0, 1).trim_suffix(".0")]


## Chooses the next thing to do.
static func think(sim: Sim, g: God) -> void:
	var stream := sim.rng("god") # its random numbers
	var mind: GDScript = GodMind # this script, so that its functions can be called by name
	var best := {} # best chance so far
	var best_score := LEAST # its score
	for act in Forms.acts(sim):
		if sim.tick < g.act_at.get(act, 0) or (g.hunger < STARVING and act not in EATS + AT_ONCE):
			continue
		var option: Dictionary = mind.call("_try_" + act, sim, g) if act not in ["fetch", "come"] else {} # a chance to do it
		if option.is_empty():
			continue
		option.act = act
		option.key = situation(act, option.get("object", ""))
		var parts := weigh(g, option) # what speaks for it
		var score: float = parts.need + parts.habit + parts.temper + stream.randf() * CHANCE + Vows.pull(sim, g, act, option.key) # how much it wants to
		if g.hunger < STARVING and act not in ["barge"] + AT_ONCE:
			score = 2.0 + parts.habit + Vows.pull(sim, g, act, option.key) # what it learned only decides where the food comes from
		if score > best_score:
			best = option
			best_score = score
	if g.stick != Vector3i.MAX and (best.is_empty() or best_score < 1.0) and g.hunger >= STARVING:
		best = _try_fetch(sim, g)
	if best.is_empty():
		best = {"act": "", "key": "", "steps": [["go", _near(sim, sim.being(g.caretaker), g)], ["wait", 3]], "why": "Watching"}
	start(sim, g, best)


## What speaks for `option`, a chance to do something: its need, habit and temper parts of the score.
static func weigh(g: God, option: Dictionary) -> Dictionary:
	var fit := 0.0 # how well it suits its temperament
	for axis in Data.god.acts[option.act].fit:
		fit += Data.god.acts[option.act].fit[axis] * g.temper[axis]
	return {"need": option.urge, "habit": HABIT_WEIGHT * habit(g, option.key), "temper": clampf(fit, -1.0, 1.0) * 0.5}


## Starts doing `option`, and settles the reason its thought bubble shows. `ordered` is true when the player pointed.
static func start(sim: Sim, g: God, option: Dictionary, ordered: bool = false) -> void:
	var info: Dictionary = Forms.acts(sim).get(option.act, {}) # the action
	var plan := Brain.task(option.act, info.get("label", "Looking around"), option.steps, option.get("keys", []), option.get("promised", [])) # the task
	plan.ordered = ordered
	sim._brain.begin(sim, g, plan)
	g.doing = {"act": option.act, "key": option.key, "who": option.who.id if option.get("who") else 0, "why": option.get("why", "")}
	if option.act == "":
		return
	g.act_at[option.act] = sim.tick + sim.ticks(info.rest)
	if ordered:
		g.doing.why = Forms.acts(sim).come.thought
	else:
		g.doing.why = _why(sim, g, option)


## The main reason for `option` in a few words: whichever of need, habit and temperament counts most.
static func _why(sim: Sim, g: God, option: Dictionary) -> String:
	var info: Dictionary = Forms.acts(sim)[option.act] # the action
	var parts := weigh(g, option) # what speaks for it
	if parts.habit > maxf(parts.need, parts.temper) and g.habits[option.key].by:
		var by: String = g.habits[option.key].by # who taught it
		return "You like this" if by == "you" else "%s does this" % by
	return info.thought


## The situation for action `act`; `object` replaces its second tag if given.
static func situation(act: String, object: String = "") -> String:
	var tags: Array = Data.god.acts[act].tags.duplicate() # the four tags
	if object:
		tags[1] = object
	return "|".join(tags)


## How many tags situations `a` and `b` share, as the share of a lesson that carries over: 1 for all four, 0.5 for three, else 0.
static func match_share(a: String, b: String) -> float:
	var x := a.split("|") # tags of one
	var y := b.split("|") # tags of the other
	var same := 0 # tags shared
	for k in 4:
		same += int(x[k] == y[k])
	return 1.0 if same == 4 else (0.5 if same == 3 else 0.0)


## How much it favours situation `key`, from -1 to 1. One it has never met starts at half of the most similar one.
static func habit(g: God, key: String) -> float:
	if not g.habits.has(key):
		var near := 0.0 # strongest similar habit
		for other in g.habits:
			if match_share(key, other) == 0.5 and absf(g.habits[other].value) > absf(near):
				near = g.habits[other].value
		g.habits[key] = {"value": near * 0.5, "count": 0, "by": ""}
	return g.habits[key].value


## One lesson about situation `key`. `feedback` is 1 for praise and -1 for scolding; `weight` is below 1 for late or second-hand lessons;
## `by` is who taught it. Every lesson makes the habit harder to move, and similar situations move half as much.
static func lesson(sim: Sim, g: God, key: String, feedback: float, weight: float, by: String) -> void:
	habit(g, key)
	weight *= Growing.learns(sim) * Vows.firm(sim, key) * (Forms.of(sim).hand if by == "you" else 1.0)
	for other in g.habits:
		var share := match_share(key, other) # how much of it carries over
		if share == 0.0:
			continue
		var h: Dictionary = g.habits[other] # the habit being moved
		h.value += sim.tune.god_learn_rate / (1.0 + 0.5 * h.count) * share * weight * (feedback - h.value)
		h.count += share * weight
		if share == 1.0 or h.by == "":
			h.by = by


## What the hand would teach it about now, or empty: something it did in the last few seconds, else what it is about to do, else its last deed of the day.
## Each deed and each plan can be judged once.
static func lesson_now(sim: Sim, g: God) -> Dictionary:
	var last: Dictionary = g.deeds[-1] if not g.deeds.is_empty() else {} # its last deed
	if not last.is_empty() and (last.judged or sim.tick - last.tick >= sim.day_ticks()):
		last = {}
	if not last.is_empty() and sim.tick - last.tick < JUST_NOW:
		return last
	var act: String = g.doing.get("act", "") if not g.task.is_empty() else "" # what it is busy with
	if act and Forms.acts(sim)[act].deed and not g.doing.has("judged") and g.task.steps.slice(g.task.at).any(func(step: Array) -> bool: return step[0] in ["deed", "bring"]):
		return {"plan": true, "key": g.doing.key, "text": Forms.acts(sim)[act].label.left(1).to_lower() + Forms.acts(sim)[act].label.substr(1), "tick": sim.tick}
	return last


## It has just done `act` in situation `key` to `who` (or nobody). `what` fills {what} in the words. People react, and it may know it was wrong.
static func did(sim: Sim, g: God, act: String, key: String, who: Person = null, what: String = "") -> void:
	var info: Dictionary = Forms.acts(sim)[act] # the action
	if info.deed == "":
		return
	var keeper := sim.being(g.caretaker) # who looks after it
	var words := {"who": who.name if who else "", "what": what, "god": g.name, "keeper": keeper.name if keeper else "nobody"} # fills the words
	var text: String = info.deed.format(words) # what it did
	g.deeds.append({"act": act, "key": key, "text": text, "tick": sim.tick, "who": who.id if who else 0, "judged": false})
	g.deeds = g.deeds.slice(-DEEDS)
	var first := "first_god_%s" % act # remembers that it has happened
	sim.note("god_did" if sim.tally.has(first) else "god_did_first", g, who, text)
	sim.tally[first] = 1
	if g.task.get("ordered", false):
		lesson(sim, g, key, 1.0, 0.3, "you") # it slowly becomes what it is made to do
	if info.get("pose", "") == "proud":
		g.proud_until = sim.tick + 40
	if info.has("naughty") and habit(g, key) < -0.05:
		g.guilty_until = sim.tick + 60
		g.sorry = {"text": text, "until": sim.tick + sim.ticks(0.2)}
	if who and act in ["comfort", "play_person", "give"]:
		who.god_came = sim.tick
	var judge := who if who else _witness(sim, g, act) # who has something to say about it
	if judge and info.has("feel"):
		_react(sim, g, judge, info, words, key)


## For something done to nobody in particular, the nearest person who saw it and minds, or null.
static func _witness(sim: Sim, g: God, act: String) -> Person:
	var best: Person = null # nearest so far
	for p in sim.living():
		if p.cell.z == g.cell.z and WorldMap.distance(p.cell, g.cell) < SEES and p.awake() and (best == null or WorldMap.distance(p.cell, g.cell) < WorldMap.distance(best.cell, g.cell)):
			best = p
	return best if Forms.acts(sim)[act].has("feel") else null


## `judge` thinks better or worse of it for the action described by `info`, says so, and teaches it a little. `words` fills their words.
static func _react(sim: Sim, g: God, judge: Person, info: Dictionary, words: Dictionary, key: String) -> void:
	feels(judge, int(info.feel), info.deed.format(words))
	if info.has("stop"):
		judge.god_wrong = {"key": key, "stop": info.stop, "tick": sim.tick}
	g.opinion[judge.id] = clampi(g.opinion.get(judge.id, 0) + (4 if info.feel > 0 else -3), -100, 100)
	if info.has("mood"):
		judge.remember("god", info.mood[0].format(words), info.mood[1], sim.tick + sim.ticks(0.8))
	if judge.awake():
		judge.speak(info.react[sim.rng("god").randi() % info.react.size()].format(words), sim.tick + 45)
		lesson(sim, g, key, signf(info.feel), PEOPLE_TEACH, judge.name)


## `p` thinks `points` better or worse of it, because it `why`.
static func feels(p: Person, points: int, why: String) -> void:
	p.god_opinion = clampi(p.god_opinion + points, -100, 100)
	if p.god_reason == "" or points * p.god_opinion > 0: # the reason shown must explain the number beside it
		p.god_reason = why


## Watches event `kind`, done by `who` to `whom`, and may learn to do the same.
static func watch(sim: Sim, kind: String, who: Person, whom: Person) -> void:
	var g := sim.god # shorthand
	for act in Forms.acts(sim):
		var from: String = Forms.acts(sim)[act].get("copies", {}).get(kind.trim_suffix("_first"), "") # whose act it copies: "who" or "whom"
		var teacher := who if from == "who" else (whom if from == "whom" else null) # the one it watches
		if teacher and teacher != g and teacher.cell.z == g.cell.z and WorldMap.distance(teacher.cell, g.cell) < SEES and not g.task.get("job", "").begins_with("sleep_"):
			_copy(sim, g, act, teacher, 1.0)


## Watches its caretaker `keeper` at work, now and then.
static func _copy_work(sim: Sim, g: God, keeper: Person) -> void:
	if keeper.cell.z != g.cell.z or WorldMap.distance(keeper.cell, g.cell) > SEES or not keeper.path.is_empty():
		return
	for act in Forms.acts(sim):
		if keeper.task.get("job", "") in Forms.acts(sim)[act].get("jobs", []):
			_copy(sim, g, act, keeper, 0.4)


## Learns to do `act` from `teacher`, with `weight` as the strength of the example. Tells the player the first time it matters.
static func _copy(sim: Sim, g: God, act: String, teacher: Person, weight: float) -> void:
	var key := situation(act) # what it learns about
	if act == "growl":
		return # it needs no lesson: it already growls at whoever its caretaker can't stand
	var before := habit(g, key) # habit until now
	lesson(sim, g, key, 1.0, sim.tune.god_copy_rate * Forms.of(sim).copies * weight * (1.0 if teacher.id == g.caretaker else 0.35), teacher.name)
	if before < 0.15 and g.habits[key].value >= 0.15:
		sim.tally.copied = sim.tally.get("copied", 0) + 1
		sim.note("god_copied", g, teacher, Forms.acts(sim)[act].name.left(1).to_lower() + Forms.acts(sim)[act].name.substr(1))


## What it shows without any panel: "calm", "wary", "hungry", "playful", "guilty", "afraid", "angry", "proud", or "asleep".
static func pose(sim: Sim) -> String:
	var g := sim.god # shorthand
	var act: String = g.doing.get("act", "") if not g.task.is_empty() else "" # what it is doing
	if act.begins_with("sleep_") and g.path.is_empty():
		return "asleep"
	if act in ["cower", "flee"] or (g.safety < 0.4 and act not in ["fight", "guard", "fume", "tantrum"]):
		return "afraid"
	if act in ["growl", "howl", "fight", "guard", "fume", "tantrum"]:
		return Forms.acts(sim)[act].pose
	if sim.tick < g.guilty_until or act in ["own_up", "slink"]:
		return "guilty"
	if sim.tick < g.proud_until:
		return "proud"
	if act and Forms.acts(sim)[act].pose != "calm":
		return Forms.acts(sim)[act].pose
	if g.hunger < 0.35:
		return "hungry"
	if g.trust < LOW or not g.order.is_empty():
		return "wary"
	return "playful" if g.play < 0.3 else "calm"


## Words for its thought bubble.
static func thought(sim: Sim) -> String:
	var g := sim.god # shorthand
	if sim.tick < g.held_until:
		return "Let go"
	if not g.order.is_empty():
		return "Do I have to?" if g.order.at - sim.tick > 25 else "You pointed"
	return g.doing.get("why", "") if not g.task.is_empty() and not Forms.hidden(sim) else ""


## The hand does `act`: "stroke", "slap", "feed", "hold", "point" or "throw", the last two at tile `c`.
static func hand(sim: Sim, act: String, c: Vector3i) -> void:
	var g := sim.god # shorthand
	if act != "hold":
		g.cared = g.cared or act != "slap"
	Temper.hand(sim, act)
	match act:
		"stroke", "slap":
			_judge(sim, g, 1 if act == "stroke" else -1)
		"feed":
			_feed(sim, g)
		"hold":
			sim._god_doer.stop(sim, g)
			g.held_until = sim.tick + 50
			g.order = {}
		"point":
			var wait := lerpf(60.0, 4.0, g.trust) * lerpf(0.5, 1.3, (g.style() + 1.0) / 2.0) # how long it makes the player wait
			g.held_until = 0
			g.order = {"cell": c, "at": sim.tick + roundi(wait * (1.0 - 0.6 * habit(g, situation("come")))) + 1}
		"throw":
			_touched(g)
			g.stick = c
			if not g.task.get("ordered", false):
				sim._god_doer.stop(sim, g)
				g.think_at = sim.tick + 3


## The hand praises (`feedback` 1) or scolds (-1) the last thing it did. With nothing to judge, a stroke is only kind and a slap only frightens it.
static func _judge(sim: Sim, g: God, feedback: int) -> void:
	var deed := lesson_now(sim, g) # what the lesson is about
	if deed.has("plan"):
		g.doing.judged = true
		if feedback < 0: # caught before it happened
			sim._god_doer.stop(sim, g)
			g.think_at = sim.tick + 10
	elif not deed.is_empty():
		deed.judged = true
	if not deed.is_empty():
		var delay := lerpf(1.0, 0.2, clampf((sim.tick - deed.tick) / sim.day_ticks(), 0.0, 1.0)) # late lessons count for less
		lesson(sim, g, deed.key, feedback, delay, "you")
		g.raised = (g.raised + [feedback]).slice(-10)
	if feedback > 0:
		g.company = minf(1.0, g.company + 0.15)
		g.safety = minf(1.0, g.safety + 0.3)
		g.proud_until = sim.tick + 40 if not deed.is_empty() else g.proud_until
		g.guilty_until = 0
		_touched(g)
		trusts(g, 0.01, "strokes")
	else:
		g.safety = maxf(0.0, g.safety - (0.2 if not deed.is_empty() else 0.45))
		g.guilty_until = sim.tick + 60
		trusts(g, -0.01 if not deed.is_empty() else -0.04, "slaps" if not deed.is_empty() else "slaps for nothing")
	g.sorry = {}


## Food the hand could give it, or null. Walls don't stop the hand, so a big god can be fed from a store it can't get into.
static func hand_food(sim: Sim, g: God) -> Item:
	return sim._brain.food_for(sim, g) if not Giant.big(sim, g) else Giant.nearest_food(sim)


## The hand gives it a meal, or whatever food there is.
static func _feed(sim: Sim, g: God) -> void:
	var food := hand_food(sim, g) # what to give it
	if food == null or g.hunger > 0.9:
		return
	var each: float = Data.items[food.kind].food / Growing.belly(sim) # hunger restored by one piece
	var amount := mini(clampi(roundi((1.0 - g.hunger) / each), 1, int(6 * Growing.belly(sim))), food.count - food.reserved) # pieces given
	_touched(g)
	trusts(g, 0.02 if g.hunger < 0.5 else 0.005, "meals from you")
	g.hunger = minf(1.0, g.hunger + each * amount)
	Strength.fed(sim, food.kind, amount)
	sim.remove_item(food, amount)


## Does what the player pointed at. An order against a habit costs trust.
static func _obey(sim: Sim, g: God) -> void:
	var c: Vector3i = g.order.cell # where they pointed
	g.order = {}
	sim._god_doer.stop(sim, g)
	var option := _order_at(sim, g, c) # what suits that tile
	if option.is_empty():
		g.doing = {}
		return
	if not option.has("key"):
		option.key = situation(option.act, option.get("object", ""))
	if habit(g, option.key) < -0.3:
		trusts(g, -0.02, "orders it hated")
		g.guilty_until = sim.tick + 60
	start(sim, g, option, true)


## What it should do at tile `c`: eat, carry, sleep, use its strength, guard something, get warm, sit with someone, or just go there. Empty if it can't get there.
static func _order_at(sim: Sim, g: God, c: Vector3i) -> Dictionary:
	var i := WorldMap.index(c) # the tile
	for p in sim.living():
		if p.cell == c:
			return {"act": "comfort", "who": p, "object": "p%d" % p.id, "steps": [["meet", p.id], ["nuzzle", p.id], ["deed"]]}
	var item: Item = sim.items.get(sim.map.item_at[i]) # stack there
	if item and item.count > item.reserved and sim.can_get(g, c):
		if Data.items[item.kind].food > 0:
			return _eat(sim, g, item)
		var plan := sim._brain._store(sim, g, item) # carry it to the store
		if not plan.is_empty():
			return {"act": "haul", "steps": plan.steps + [["deed"]], "keys": plan.held, "promised": plan.promised}
	var b: Building = sim.buildings.get(sim.map.building_at[i]) # building there
	if b and b.built and b.is_a("bed") and b.owner >= 0 and Growing.size(sim) == 0 and sim.can_get(g, c):
		return {"act": "sleep_bed", "who": sim.being(b.owner), "steps": [["go", c], ["deed"], ["doze"]]}
	if b and b.lit:
		return {"act": "warm", "steps": [["near", c], ["stay", 8]]}
	if Strength.can_block(sim):
		var job := Strength.haul_tree(sim, g, c) if sim.map.feature[i] == WorldMap.Feature.TREE else (Strength.plough(sim, g, c) if sim.map.zone[i] == WorldMap.Zone.FIELD else (Strength.show(sim, c) if sim.can_get(g, c) and Strength.gap(sim, c) else {})) # heavy work there
		if not job.is_empty():
			return job
	if b and b.built and sim.god_form == "serpent":
		return Serpent.show(sim, g, b)
	var spot := sim.map.nearest_where(c, 4, func(t: Vector3i) -> bool: return sim.can_get(g, t)) # closest tile it can stand on
	return {} if spot == Vector3i.MAX else {"act": "come", "steps": [["go", spot], ["deed"], ["stay", 8]]}


## Someone it loved has died. `p` is who.
static func lost(sim: Sim, p: Person) -> void:
	var g := sim.god # shorthand
	if g.opinion.get(p.id, 0) < LOVED:
		return
	g.mourns[p.id] = sim.tick + sim.ticks(5.0)
	g.safety = 0.2
	g.company = 0.0
	shift(g, "bold", -0.2)
	shift(g, "gentle", 0.15 if g.temper.gentle >= 0.0 else -0.15)
	sim.note("god_grief", g, p)


## A tile for `g` beside person `p`, or near the egg's shell if there is nobody.
static func _near(sim: Sim, p: Person, g: God) -> Vector3i:
	var c := p.cell if p and p.here() else sim.doorstep() # where to go
	var spot := sim.map.nearest_where(c, 5, func(t: Vector3i) -> bool: return t != c and sim.can_get(g, t)) # a free tile there
	return g.cell if spot == Vector3i.MAX else spot


## Nearest living person who passes `test` (person -> bool), is within `reach` tiles and can be reached, or null.
static func _nearest(sim: Sim, g: God, reach: float, test: Callable) -> Person:
	var best: Person = null # nearest so far
	for p in sim.living():
		var d := WorldMap.distance(p.cell, g.cell) # how far they are
		if d < reach and (best == null or d < WorldMap.distance(best.cell, g.cell)) and test.call(p) and sim.can_get(g, p.cell):
			best = p
	return best


## True if `p` is up and about.
static func _awake(p: Person) -> bool:
	return p.awake()


## Chance to eat stack `food`.
static func _eat(sim: Sim, g: God, food: Item) -> Dictionary:
	var each: float = Data.items[food.kind].food / Growing.belly(sim) # hunger restored by one piece
	var amount := mini(clampi(roundi((1.0 - g.hunger) / each), 1, int(6 * Growing.belly(sim))), food.count - food.reserved) # pieces to eat
	return {"act": "eat_store", "urge": 1.0 - g.hunger, "steps": [["go", food.cell], ["take", food.id, amount], ["deed"], ["eat", false]], "promised": [[food.id, amount]]}


## Hungry, and there is food in the stores.
static func _try_eat_store(sim: Sim, g: God) -> Dictionary:
	var food := sim._brain.food_for(sim, g) if g.hunger < Serpent.eats_at(sim) else null # what it would eat
	return {} if food == null else _eat(sim, g, food)


## Hungry, and people have put food out for it.
static func _try_eat_ground(sim: Sim, g: God) -> Dictionary:
	if g.hunger > 0.7:
		return {}
	var best: Item = null # the nearest of it
	for i in sim.map.zone_cells(WorldMap.Zone.FEEDING):
		var item: Item = sim.items.get(sim.map.item_at[i]) # what lies there
		if item and Data.items[item.kind].food > 0 and item.count > item.reserved and (best == null or [WorldMap.distance(item.cell, g.cell), item.id] < [WorldMap.distance(best.cell, g.cell), best.id]) and sim.can_get(g, item.cell):
			best = item
	if best == null:
		return {}
	var option := _eat(sim, g, best) # eating it
	option.urge += 0.25
	return option


## Bored, and it has a place of its own to play.
static func _try_play_ground(sim: Sim, g: God) -> Dictionary:
	var spot := Den.place(sim, WorldMap.Zone.PLAY) if g.play < 0.65 and not sim.is_night() else Vector3i.MAX # where
	return {} if spot == Vector3i.MAX else {"urge": (1.0 - g.play) * 1.1, "steps": [["go", spot], ["frolic"], ["deed"]]}


## Sleepy, and it has a den.
static func _try_sleep_den(sim: Sim, g: God) -> Dictionary:
	var urge := _sleepy(sim, g) # how much it wants to sleep
	var spot := Den.place(sim, WorldMap.Zone.DEN) if urge > 0.0 else Vector3i.MAX # where
	return {} if spot == Vector3i.MAX else {"urge": urge + 0.5, "steps": [["go", spot], ["doze"], ["deed"]]}


## Sleepy, too big for a hearth, and with no den: the crops are soft.
static func _try_sleep_crops(sim: Sim, g: God) -> Dictionary:
	var urge := _sleepy(sim, g) if Growing.size(sim) > 0 else 0.0 # how much it wants to sleep
	if urge == 0.0 or Den.place(sim, WorldMap.Zone.DEN) != Vector3i.MAX:
		return {}
	var i := sim._brain._nearest_cell(sim, g, sim.map.zone_cells(WorldMap.Zone.FIELD), false, func(k: int) -> bool: return sim.map.feature[k] == WorldMap.Feature.CROP and WorldMap.distance(WorldMap.cell_of(k), g.cell) < 40.0) # where
	return {} if i < 0 else {"urge": urge + 0.2, "steps": [["go", WorldMap.cell_of(i)], ["flatten"]]}


## Hungry, and somebody near has food in their hands.
static func _try_snatch(sim: Sim, g: God) -> Dictionary:
	if g.hunger > 0.6:
		return {}
	var p := _nearest(sim, g, 10.0, func(q: Person) -> bool: return q.carry_count > 0 and Data.items[q.carry_kind].food > 0 and q.hunger > 0.05) # who has it
	return {} if p == null else {"urge": 1.05 - g.hunger, "who": p, "steps": [["meet", p.id], ["snatch", p.id], ["deed"], ["eat", false]]}


## Somebody near is hungry, and there is food to bring.
static func _try_give(sim: Sim, g: God) -> Dictionary:
	var p := _nearest(sim, g, 25.0, func(q: Person) -> bool: return q.hunger < 0.4 and _awake(q) and q.task.get("job", "") != "eat") # who
	var food := sim._brain.food_for(sim, g) if p else null # what to bring
	if food == null:
		return {}
	return {"urge": 0.55 - p.hunger, "who": p, "steps": [["go", food.cell], ["take", food.id, 1], ["meet", p.id], ["hand_over", p.id], ["deed"]], "promised": [[food.id, 1]]}


## There is plenty of raw food, and nothing of its own buried yet.
static func _try_bury(sim: Sim, g: God) -> Dictionary:
	if sim.food_stock(true) < 20 or sim.items.values().any(func(item: Item) -> bool: return item.keeper == g.id):
		return {}
	var food := sim._brain._nearest_item(sim, g, func(kind: String) -> bool: return Data.items[kind].has("cook"), 4) # what to bury
	var map := sim.map # shorthand
	var spot := Vector3i.MAX if food == null else map.nearest_where(sim.egg.cell + Vector3i(4, -3, 0), 10, func(c: Vector3i) -> bool: return sim.can_get(g, c) and map.zone[WorldMap.index(c)] == 0 and map.item_at[WorldMap.index(c)] == 0 and map.building_at[WorldMap.index(c)] == 0) # where
	return {} if spot == Vector3i.MAX else {"urge": 0.2, "steps": [["go", food.cell], ["take", food.id, 4], ["go", spot], ["bury"], ["deed"]], "promised": [[food.id, 4]]}


## A log lies outside the store.
static func _try_haul(sim: Sim, g: God) -> Dictionary:
	if sim.is_night():
		return {}
	var log := sim._brain._nearest_item(sim, g, func(kind: String) -> bool: return kind == "wood") # wood to carry
	if log == null or Brain.store_rank(sim, "wood", log.cell) > 0 or WorldMap.distance(log.cell, g.cell) > 30.0:
		return {}
	var plan := sim._brain._store(sim, g, log) # the way to the store
	return {} if plan.is_empty() else {"urge": 0.15 + 0.2 * (1.0 - g.play), "steps": plan.steps + [["deed"]], "keys": plan.held, "promised": plan.promised}


## Too big to get to something it badly wants, and it has whined for long enough.
static func _try_barge(sim: Sim, g: God) -> Dictionary:
	return Giant.barge(sim, g)


## Strong enough to carry whole trees, and some are marked.
static func _try_haul_tree(sim: Sim, g: God) -> Dictionary:
	return {} if sim.is_night() or g.hunger < 0.3 else Strength.haul_tree(sim, g)


## Strong enough to plough, and there is a field to do.
static func _try_plough(sim: Sim, g: God) -> Dictionary:
	return {} if sim.is_night() or g.hunger < 0.3 else Strength.plough(sim, g)


## People are grooming it.
static func _try_stand(sim: Sim, g: God) -> Dictionary:
	return Groom.stands(sim, g)


## Somebody shelters against its side.
static func _try_shelter(sim: Sim, g: God) -> Dictionary:
	return Shelter.lies(sim, g)


## About to lose its temper.
static func _try_fume(sim: Sim, g: God) -> Dictionary:
	return Temper.fume(sim, g)


## Out of patience.
static func _try_tantrum(sim: Sim, g: God) -> Dictionary:
	return Temper.tantrum(sim, g)


## Trees are burning, and it can put them out.
static func _try_douse(sim: Sim, g: God) -> Dictionary:
	return Slime.douse(sim, g)


## Bored, and somebody's fire is right there.
static func _try_snuff(sim: Sim, g: God) -> Dictionary:
	return Slime.snuff(sim, g)


## Somebody is ill, and it can take that into itself.
static func _try_draw(sim: Sim, g: God) -> Dictionary:
	return Slime.draw(sim, g)


## Something is worth guarding.
static func _try_coil(sim: Sim, g: God) -> Dictionary:
	return Serpent.coil(sim, g)


## It was shown a gap to lie in, and enemies are about.
static func _try_block(sim: Sim, g: God) -> Dictionary:
	return Strength.watch(sim, g)


## Bored, and somebody near is at work.
static func _try_play_person(sim: Sim, g: God) -> Dictionary:
	if g.play > 0.65 or sim.is_night():
		return {}
	var p := _nearest(sim, g, 12.0, func(q: Person) -> bool: return _awake(q) and q.task.get("job", "") not in ["eat", "warm", "help", "play", "heal", "rest"] and not q.task.get("ordered", false) and q.hunger > 0.3 and q.warmth > 0.4 and q.god_opinion > -20 and not q.id in sim.singers) # who
	return {} if p == null else {"urge": (1.0 - g.play) * 0.8, "who": p, "object": "p%d" % p.id, "steps": [["meet", p.id], ["romp", p.id], ["deed"]]}


## Bored, and something is growing in a field.
static func _try_dig(sim: Sim, g: God) -> Dictionary:
	if g.play > 0.6 or sim.is_night():
		return {}
	var i := sim._brain._nearest_cell(sim, g, sim.map.zone_cells(WorldMap.Zone.FIELD), false, func(k: int) -> bool: return sim.map.feature[k] == WorldMap.Feature.CROP and WorldMap.distance(WorldMap.cell_of(k), g.cell) < 25.0) # the plant
	return {} if i < 0 else {"urge": (1.0 - g.play) * 0.85, "steps": [["go", WorldMap.cell_of(i)], ["dig", WorldMap.cell_of(i)], ["deed"]], "keys": ["c%d" % i]}


## Somebody is unhappy or cold.
static func _try_comfort(sim: Sim, g: God) -> Dictionary:
	var p := _nearest(sim, g, 20.0, func(q: Person) -> bool: return _awake(q) and (q.mood < 45.0 or q.warmth < 0.3)) # who
	return {} if p == null else {"urge": 0.3 + maxf((45.0 - p.mood) / 90.0, 0.3 - p.warmth) + g.opinion.get(p.id, 0) / 300.0, "who": p, "object": "p%d" % p.id, "steps": [["meet", p.id], ["nuzzle", p.id], ["deed"]]}


## Lonely, and its caretaker is awake.
static func _try_follow(sim: Sim, g: God) -> Dictionary:
	var p := sim.being(g.caretaker) # who to follow
	return {} if p == null or not _awake(p) or not sim.can_get(g, p.cell) else {"urge": 0.3 + (1.0 - g.company) * 0.6, "who": p, "steps": [["trot", p.id, 8]]}


## Cold, and a fire burns.
static func _try_warm(sim: Sim, g: God) -> Dictionary:
	return {} if g.warmth > 0.5 or sim.fires().is_empty() else {"urge": 1.1 - g.warmth, "steps": [["go", sim._brain._by_fire(sim, g, 1)], ["stay", 12]]}


## How much it wants to sleep: when tired, and more at night.
static func _sleepy(sim: Sim, g: God) -> float:
	return (1.0 - g.rest) + (0.35 if sim.is_night() else 0.0) if g.rest < (0.85 if sim.is_night() else 0.3) else 0.0


## Sleepy, and a fire burns, or there is nowhere else.
static func _try_sleep_fire(sim: Sim, g: God) -> Dictionary:
	var urge := _sleepy(sim, g) # how much it wants to sleep
	return {} if urge == 0.0 else {"urge": urge, "steps": [["go", sim._brain._by_fire(sim, g, 1)], ["doze"], ["deed"]]}


## Sleepy, and its caretaker has a bed.
static func _try_sleep_near(sim: Sim, g: God) -> Dictionary:
	var urge := _sleepy(sim, g) # how much it wants to sleep
	if urge == 0.0:
		return {}
	for b in sim.buildings.values():
		if b.is_a("bed") and b.built and b.owner == g.caretaker:
			var spot := sim.map.nearest_where(b.cell, 2, func(t: Vector3i) -> bool: return t != b.cell and sim.can_get(g, t) and sim.map.building_at[WorldMap.index(t)] == 0) # floor beside it
			if spot != Vector3i.MAX:
				return {"urge": urge + 0.05, "who": sim.being(b.owner), "steps": [["go", spot], ["doze"], ["deed"]]}
	return {}


## Sleepy, and somebody's bed is empty.
static func _try_sleep_bed(sim: Sim, g: God) -> Dictionary:
	var urge := _sleepy(sim, g) # how much it wants to sleep
	if urge == 0.0 or Growing.size(sim) > 0:
		return {}
	for b in sim.buildings.values():
		if b.is_a("bed") and b.built and b.owner > 0 and not b.removing and Traits.sleeper(sim, g, b) == null and sim.can_get(g, b.cell):
			return {"urge": urge + 0.05, "who": sim.being(b.owner), "steps": [["go", b.cell], ["deed"], ["doze"]]}
	return {}


## People are singing or telling a story.
static func _try_sing(sim: Sim, g: God) -> Dictionary:
	var p := sim.being(sim.singers[0]) if not sim.singers.is_empty() else null # someone singing
	return {} if p == null or not p.here() or not sim.can_get(g, p.cell) else {"urge": 0.4, "steps": [["go", _near(sim, p, g)], ["howl", 5], ["deed"]]}


## Lonely at night, with its caretaker asleep.
static func _try_howl(sim: Sim, g: God) -> Dictionary:
	var p := sim.being(g.caretaker) # who it misses
	return {} if g.company > 0.45 or not sim.is_night() or (p and _awake(p)) else {"urge": (1.0 - g.company) * 0.8, "steps": [["howl", 4], ["wake"], ["deed"]]}


## Rested and fed by day, with somewhere to go.
static func _try_roam(sim: Sim, g: God) -> Dictionary:
	if sim.is_night() or sim.is_evening() or sim.storm or g.hunger < 0.5 or g.rest < 0.4 or g.warmth < 0.5:
		return {}
	var aim := sim.egg.cell + Vector3i(sim.rng("god").randi_range(-30, 30), sim.rng("god").randi_range(-30, 30), 0) # where it would go
	return {} if not sim.can_get(g, aim) or WorldMap.distance(aim, g.cell) < 14.0 else {"urge": 0.15 + 0.25 * (1.0 - g.play), "steps": [["go", aim], ["sniff", 6], ["go", sim.doorstep()], ["bring"]]}


## Somebody its caretaker can't stand is near.
static func _try_growl(sim: Sim, g: God) -> Dictionary:
	var keeper := sim.being(g.caretaker) # whose side it takes
	var p := _nearest(sim, g, 8.0, func(q: Person) -> bool: return _awake(q) and keeper.opinion.get(q.id, 0) < Ties.SOUR) if keeper else null # who
	return {} if p == null else {"urge": 0.4, "who": p, "object": "p%d" % p.id, "steps": [["meet", p.id], ["snarl", p.id], ["deed"]]}


## Bored, and on good enough terms with the player to ask.
static func _try_invite(sim: Sim, g: God) -> Dictionary:
	return {} if g.play > 0.55 or g.trust < LOW or g.stick != Vector3i.MAX or sim.is_night() else {"urge": (1.0 - g.play) * 0.9, "steps": [["ask", 12]]}


## Someone it loved has a grave.
static func _try_grave(sim: Sim, g: God) -> Dictionary:
	for b in sim.buildings.values():
		if b.kind == "grave" and g.mourns.has(b.owner) and sim.spot_by(g, b.cell, true) != Vector3i.MAX:
			return {"urge": 0.6 if sim.tick < g.mourns[b.owner] else 0.3, "who": sim.being(b.owner), "object": "p%d" % b.owner, "steps": [["near", b.cell], ["stay", 12], ["deed"]]}
	return {}


## Frightened.
static func _try_cower(sim: Sim, g: God) -> Dictionary:
	return {} if g.safety > 0.35 else {"urge": 1.2 - g.safety, "steps": [["go", _near(sim, sim.being(g.caretaker), g)], ["stay", 5]]}


## An enemy is near, and it is well enough to fight.
static func _try_fight(sim: Sim, g: God) -> Dictionary:
	var c := Squads.threat(sim, g.cell, Squads.NOTICE * 1.5) if g.condition > Squads.SHAKEN else null # who
	return {} if c == null or not sim.can_get(g, c.cell) else {"urge": 0.8, "steps": [["fight", c.id], ["deed", Data.creatures[c.kind].one]]}


## An enemy is near someone it is fond of.
static func _try_guard(sim: Sim, g: God) -> Dictionary:
	var p := _nearest(sim, g, 15.0, func(q: Person) -> bool: return g.opinion.get(q.id, 0) >= LOVED and Squads.threat(sim, q.cell, Squads.NOTICE) != null) if g.condition > Squads.SHAKEN and not Squads.enemies(sim).is_empty() else null # who
	return {} if p == null else {"urge": 0.8 + g.opinion[p.id] / 500.0, "who": p, "object": "p%d" % p.id, "steps": [["meet", p.id], ["guard", p.id], ["deed"]]}


## An enemy is near. Badly hurt, it always runs.
static func _try_flee(sim: Sim, g: God) -> Dictionary:
	var c := Squads.threat(sim, g.cell, Squads.NOTICE) # who from
	return {} if c == null else {"urge": 0.8 if g.condition > Squads.SHAKEN else 3.0, "steps": [["go", Squads.refuge(sim, g, c)], ["stay", 3]]}


## Did wrong, knows it, and trusts the player with it.
static func _try_own_up(_sim: Sim, g: God) -> Dictionary:
	return {} if g.sorry.is_empty() or g.trust < HIGH or g.style() < -0.4 else {"urge": 0.7, "steps": [["face"], ["confess", "own_up"], ["stay", 8]]}


## Did wrong, knows it, and expects to be hurt for it.
static func _try_slink(sim: Sim, g: God) -> Dictionary:
	if g.sorry.is_empty() or (g.trust > LOW and g.style() > -0.4):
		return {}
	var aim := sim.egg.cell + Vector3i(sim.rng("god").randi_range(-12, 12), sim.rng("god").randi_range(-12, 12), 0) # where to hide
	return {"urge": 0.7, "steps": [["go", aim if sim.can_get(g, aim) else g.cell], ["confess", "slink"], ["stay", 10]]}


## A stick lies where the player threw it.
static func _try_fetch(sim: Sim, g: God) -> Dictionary:
	if not sim.can_get(g, g.stick):
		g.stick = Vector3i.MAX
		return {}
	return {"act": "fetch", "key": situation("fetch"), "urge": 0.5, "steps": [["go", g.stick], ["grab"], ["go", g.cell], ["deed"]]}


## True if the hatchling can get to tile `c`, or close to it.
static func can_go(sim: Sim, c: Vector3i) -> bool:
	return sim.map.nearest_where(c, 4, func(t: Vector3i) -> bool: return sim.can_get(sim.god, t)) != Vector3i.MAX


## Situation `key` in words, such as "Gets people to play with it (Tov)".
static func habit_name(sim: Sim, key: String) -> String:
	var tags := key.split("|") # its four tags
	for act in Forms.acts(sim):
		var same: Array = Forms.acts(sim)[act].tags # the action's own tags
		if tags[0] == same[0] and tags[2] == same[2] and tags[3] == same[3] and (tags[1] == same[1] or tags[1].begins_with("p")):
			var about := sim.being(int(tags[1].substr(1))) if tags[1] != same[1] else null # who it is about
			if about or tags[1] == same[1]:
				return Forms.acts(sim)[act].name + (" (%s)" % about.name if about else "")
	return key


## Its `count` strongest habits, strongest first, as situations.
static func top_habits(g: God, count: int) -> Array:
	var keys := g.habits.keys().filter(func(key: String) -> bool: return absf(g.habits[key].value) >= 0.05) # those worth telling
	keys.sort_custom(func(a: String, b: String) -> bool: return absf(g.habits[a].value) > absf(g.habits[b].value))
	return keys.slice(0, count)


## Its temperament in a few words.
static func nature(g: God) -> String:
	var words: Array[String] = [] # one for each axis
	for axis in g.temper:
		var how: float = g.temper[axis] # -1 to 1
		if absf(how) >= 0.12:
			words.append(("a little " if absf(how) < 0.4 else "") + Data.god.tempers[axis][1 if how > 0.0 else 0].to_lower())
	var text := ", ".join(words) if not words.is_empty() else "not set yet" # all of them
	return text.left(1).to_upper() + text.substr(1)
