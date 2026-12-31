extends RefCounted
## The Families page of the Village window: couples, children and the old.

## Name on the page's button.
const TITLE := "Families"
## Group it is listed in. One of Windows.AREAS.
const AREA := "People"


## A few words for the list beside the pages, and whether it needs the player. `sim` is the game.
static func status(sim: Sim) -> Array:
	var children := sim.residents().filter(func(p: Person) -> bool: return p.age_years < Government.ADULT).size() # how many
	return ["" if children == 0 else ("1 child" if children == 1 else "%d children" % children), false]


## Fills `box` with the page about `sim`. There is nothing to order here, so `_send` isn't used.
static func fill(box: VBoxContainer, sim: Sim, _send: Callable) -> void:
	Look.label(box, "People who grow fond of each other become couples, and couples have children while there is food. Children help from %d and are adults at %d. From %d, old age may take anyone." % [Families.HELPS, Government.ADULT, Families.OLD], Art.SLATE, 13, 620)
	var people := sim.residents() # everyone who lives here
	Look.label(box, "Couples", Art.GOLD, 15)
	var pairs := people.filter(func(p: Person) -> bool: return Families.partner(sim, p) != null and p.id < Families.partner(sim, p).id) # one of each couple
	for p in pairs:
		var q := Families.partner(sim, p) # the other
		var due := maxi(Families.mine(p).due, Families.mine(q).due) # when their child comes
		Look.label(box, "%s and %s%s" % [p.name, q.name, ", expecting a child in %d days" % maxi(1, due - sim.day) if due else ""])
	if pairs.is_empty():
		Look.label(box, "None yet.", Art.SLATE, 13)
	for group in [["Children", people.filter(func(p: Person) -> bool: return p.age_years < Government.ADULT)], ["Old", people.filter(func(p: Person) -> bool: return p.age_years >= Families.OLD)]]:
		Look.label(box, group[0], Art.GOLD, 15)
		Look.label(box, ", ".join(group[1].map(func(p: Person) -> String: return "%s, %d" % [p.name, p.age_years])) if not group[1].is_empty() else "None.", Art.BONE if not group[1].is_empty() else Art.SLATE, 14, 620)
