extends RefCounted
## The Newcomers page of the Village window: who is asking to stay, and the player's answer.

## Name on the page's button.
const TITLE := "Newcomers"
## Group it is listed in. One of Windows.AREAS.
const AREA := "People"
## What the page is for, in one line.
const ABOUT := "People who ask to stay. Say yes or no before they walk on."


## Whether the page is listed for a new player yet: once somebody asks, or the first year is over. `sim` is the game.
static func matters(sim: Sim) -> bool:
	return not sim.state.migrants.group.is_empty() or Ruins.lived(sim) >= Sim.DAYS_PER_YEAR


## A few words for the list beside the pages, and whether it needs the player. `sim` is the game.
static func status(sim: Sim) -> Array:
	var count: int = sim.state.migrants.group.size() # how many ask
	return ["%d asking" % count if count else "", count > 0]


## Fills `box` with the page about `sim`. The answer goes through `send`.
static func fill(box: VBoxContainer, sim: Sim, send: Callable) -> void:
	var group := Migrants.waiting(sim) # who is asking
	var free := sim.buildings.values().filter(func(b: Building) -> bool: return b.is_a("bed") and b.built and b.owner == 0).size() # beds nobody sleeps in
	Look.label(box, "%d people live here, and %d %s free. Groups come from the second spring, except in winter, and fewer come as the village nears %d." % [sim.residents().size(), free, "bed is" if free == 1 else "beds are", Migrants.FULL], Art.SLATE, 13, 620)
	if group.is_empty():
		Look.label(box, "Nobody is asking to stay.")
		return
	Look.label(box, "They %s. They will wait until the end of %s." % [sim.state.migrants.why, Sim.date(sim.state.migrants.until - 1).to_lower()], Art.BONE, 14, 620)
	for p in group:
		var line := Look.row(box) # picture beside words
		line.add_child(Portrait.new(p, 2.0))
		var words := VBoxContainer.new() # what they say of themselves
		line.add_child(words)
		var kin := group.filter(func(q: Person) -> bool: return p.kin.has(q.id)).map(func(q: Person) -> String: return ", %s's %s" % [q.name, p.kin[q.id]]) # family in the group
		Look.label(words, "%s, %d%s" % [p.name, p.age_years, "".join(kin)], Art.GOLD, 15)
		Look.label(words, p.bio, Art.BONE, 13, 560)
		Skills.give(p) # the same as they will have
		var best := Skills.ranked(p).slice(0, 2) # what they do best
		Look.label(words, "Best at %s" % " and ".join(best.map(func(key: String) -> String: return "%s, %d" % [Data.more.skills.own.skills[key].name.to_lower(), int(Skills.level(p, key))])), Art.LEAF, 13, 560)
		for key in p.traits:
			Look.label(words, "%s: %s" % [Data.traits[key].name, Data.traits[key].does.left(1).to_lower() + Data.traits[key].does.substr(1)], Art.FROST, 13, 560)
	var answers := Look.row(box) # the two answers
	Look.button(answers, "Take them in", func() -> void: send.call({"do": "newcomers", "welcome": true}), "Each needs a bed and about two meals a day")
	Look.button(answers, "Turn them away", func() -> void: send.call({"do": "newcomers", "welcome": false}), "They leave at once, and won't be back")
