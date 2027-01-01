class_name Founding
extends RefCounted
## Makes the people a new game starts with. Everything about them comes from the game's seed and data/people.json.
## In every function here `sim` is the game and `stream` is the random stream used.

## Traits each founder gets. Unit: traits.
const TRAITS := 2
## Oldest founder, except one with a grown child here. Ageing three years a year, the first of them die of old age from about year eight. Unit: years.
const FOUNDERS_OLD := 40
## Oldest newcomer. Unit: years.
const NEWCOMERS_OLD := 42
## Most founders who share one trait. Unit: people.
const TRAIT_LIMIT := 2
## Trait pairs that work against each other, so nobody gets both.
const CLASHES := [["hoarder", "generous"], ["loner", "storyteller"], ["egg_drawn", "night_owl"]]
## What someone may have done to another on the way here, as keys of data/ties.json.
const GRUDGES: Array[String] = ["road_map", "road_food", "road_left"]
## Tries at dealing traits before a rule is let go. Unit: tries.
const TRIES := 200


## Creates `count` people. The first eight are the founders, with a past, two traits and starting ties; more than that are for speed tests.
static func make(sim: Sim, count: int) -> Array:
	var stream := sim.rng("traits") # random numbers for making people
	var words: Dictionary = Data.people # what people are made from
	var names := pick_names(stream, 8) # founders' names
	var pasts := shuffled(stream, words.pasts) # one each
	var cloths := shuffled(stream, words.cloths) # clothes, all different so people can be told apart
	var dealt := deal_traits(stream, 8) # founders' traits
	for key in Trials.GIFTS: # each game has about one of each
		if sim.rng("trials").randf() < Trials.BORN * 2.0:
			dealt[Trials.GIFTS.find(key) * 2 + sim.rng("trials").randi() % 2][1] = key
	var out: Array = [] # the people
	for k in count:
		var past: Dictionary = pasts[k % 8] # what they did before
		var p := Person.new() # the new person
		p.id = sim.new_id()
		p.name = names[k] if k < 8 else "%s %d" % [names[k % 8], floori(k / 8.0) + 1]
		p.bio = past.bio
		p.age_years = stream.randi_range(18, FOUNDERS_OLD)
		p.look = {"cloth": cloths[k % cloths.size()], "skin": words.skins[stream.randi() % words.skins.size()], "style": stream.randi_range(0, 3)}
		p.lines = past.lines.duplicate()
		p.urgent = past.urgent.duplicate()
		p.traits = dealt[k] if k < 8 else []
		for key in p.traits:
			p.lines.append_array(Data.traits[key].lines)
			p.trait_at[key] = sim.ticks(0.9) # nobody wanders off on the first morning
		for job in Data.jobs:
			p.priorities[job] = int(past.priorities.get(job, 3))
		out.append(p)
	for p in out:
		for q in out:
			if p != q:
				p.opinion[q.id] = Sim.FELLOW_OPINION
	if count >= 4:
		var some := shuffled(stream, range(mini(8, count))) # two people for each starting tie
		make_family(stream, out[some[0]], out[some[1]])
		var grudge: String = GRUDGES[stream.randi() % GRUDGES.size()] # what one did to the other on the way here
		Ties.feel(sim, out[some[2]], out[some[3]], grudge, true)
		out[some[3]].opinion[out[some[2]].id] = Sim.RIVAL_OPINION
	for p in out: # hair comes after the family has settled everyone's age
		var hairs: Array = words.greys if p.age_years > 54 else words.hairs # colours for their age
		p.look.hair = hairs[stream.randi() % hairs.size()]
	return out


## `list` in a random order, leaving the original as it was.
static func shuffled(stream: RandomNumberGenerator, list: Array) -> Array:
	var out := list.duplicate() # the copy
	for k in range(out.size() - 1, 0, -1):
		var j := stream.randi_range(0, k) # place to swap with
		var held: Variant = out[k] # one of the two swapped
		out[k] = out[j]
		out[j] = held
	return out


## `count` names, each with a different first letter while there are letters left.
static func pick_names(stream: RandomNumberGenerator, count: int) -> Array:
	var out: Array = [] # the names
	var spare: Array = [] # names whose letter is taken
	for name in shuffled(stream, Data.people.names):
		if out.any(func(other: String) -> bool: return other[0] == name[0]):
			spare.append(name)
		else:
			out.append(name)
	return (out + spare).slice(0, count)


## Traits for `count` founders: two each, no two people with the same pair, none more than twice and no clashes.
static func deal_traits(stream: RandomNumberGenerator, count: int) -> Array:
	var out: Array = [] # each person's traits
	for attempt in TRIES:
		out = []
		var deck: Array = [] # every trait, as often as it may appear
		for k in TRAIT_LIMIT:
			deck.append_array(Data.traits.keys().filter(func(key: String) -> bool: return not Data.traits[key].has("kind")))
		deck = shuffled(stream, deck)
		for k in count:
			var hand := deck.slice(k * TRAITS, (k + 1) * TRAITS) # one person's traits
			hand.sort()
			if hand[0] == hand[1] or hand in out or CLASHES.any(func(pair: Array) -> bool: return pair[0] in hand and pair[1] in hand):
				break
			out.append(hand)
		if out.size() == count:
			break
	return out


## Makes `a` and `b` family, and sets their ages to suit.
static func make_family(stream: RandomNumberGenerator, a: Person, b: Person) -> void:
	var older := a if a.age_years >= b.age_years else b # the elder of the two
	var younger := b if older == a else a # the other
	var kind: String = ["sibling", "cousin", "parent"][stream.randi() % 3] # how they are related
	if kind == "parent":
		older.age_years = maxi(older.age_years, 42)
		younger.age_years = mini(younger.age_years, older.age_years - 20)
	else:
		younger.age_years = maxi(younger.age_years, older.age_years - 12)
	older.kin[younger.id] = kind
	younger.kin[older.id] = "child" if kind == "parent" else kind
	older.opinion[younger.id] = Sim.KIN_OPINION
	younger.opinion[older.id] = Sim.KIN_OPINION


## A name for when every name has been used: that of someone dead or gone if it can be, with a number after it, such as "Bede II". `used` holds every name so far.
static func namesake(sim: Sim, stream: RandomNumberGenerator, used: Array) -> String:
	var here := sim.residents().map(func(q: Person) -> String: return q.name.get_slice(" ", 0)) # first names of those who live here
	var free: Array = Data.people.names.filter(func(name: String) -> bool: return name not in here) # names nobody here answers to
	var name: String = (free if not free.is_empty() else Data.people.names)[stream.randi() % (free.size() if not free.is_empty() else Data.people.names.size())] # the one chosen
	var count := 2 # which one of that name this is
	while "%s %s" % [name, roman(count)] in used:
		count += 1
	return "%s %s" % [name, roman(count)]


## Whole number `value`, from 1 to 39, in Roman numerals.
static func roman(value: int) -> String:
	@warning_ignore("integer_division")
	return "X".repeat(value / 10) + ["", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX"][value % 10]


## Someone new who isn't one of the founders, with a name nobody here has had and that isn't in `taken`, a past, two traits and no ties. Give them to Sim.add_person().
static func newcomer(sim: Sim, taken: Array = []) -> Person:
	var stream := sim.rng("traits") # random numbers for making people
	var words: Dictionary = Data.people # what people are made from
	var past: Dictionary = words.pasts[stream.randi() % words.pasts.size()] # what they did before
	var used := sim.people.values().map(func(q: Person) -> String: return q.name) + taken # names already used
	var names := pick_names(stream, words.names.size()).filter(func(name: String) -> bool: return name not in used) # names left
	if names.is_empty(): # a village that has had fifty people
		names = shuffled(stream, words.more_names).filter(func(name: String) -> bool: return name not in used)
	var p := Person.new() # the new person
	p.id = sim.new_id()
	p.name = names[0] if not names.is_empty() else namesake(sim, stream, used)
	p.bio = past.bio
	p.age_years = stream.randi_range(18, NEWCOMERS_OLD)
	var hairs: Array = words.greys if p.age_years > 54 else words.hairs # colours for their age
	p.look = {"cloth": words.cloths[stream.randi() % words.cloths.size()], "skin": words.skins[stream.randi() % words.skins.size()], "style": stream.randi_range(0, 3), "hair": hairs[stream.randi() % hairs.size()]}
	p.lines = past.lines.duplicate()
	p.urgent = past.urgent.duplicate()
	p.traits = deal_traits(stream, 1)[0]
	Trials.born(sim, p.traits)
	for key in p.traits:
		p.lines.append_array(Data.traits[key].lines)
		p.trait_at[key] = sim.tick + sim.ticks(0.9)
	for job in Data.jobs:
		p.priorities[job] = int(past.priorities.get(job, 3))
	return p


## The newborn child of `a` and `b`: a name nobody has had, one trait from a parent and one of their own, and looks from both. Give them to Sim.add_person().
static func child(sim: Sim, a: Person, b: Person) -> Person:
	var stream := sim.rng("traits") # random numbers for making people
	var p := newcomer(sim) # someone new, to be made younger
	var other: String = p.traits[0] # a trait of their own
	var family: Array = (a.traits + b.traits).filter(func(key: String) -> bool: return key != other and Data.traits[key].get("kind", "") != "event" and not CLASHES.any(func(pair: Array) -> bool: return key in pair and other in pair)) # traits they could take after
	p.traits = [other] + ([family[stream.randi() % family.size()]] if not family.is_empty() else [])
	p.trait_at = {}
	for key in p.traits:
		p.trait_at[key] = sim.tick
	p.age_years = 0
	p.bio = "Born at the crater."
	p.lines = Data.more.families.own.lines.duplicate()
	p.urgent = Data.more.families.own.urgent.duplicate()
	p.look.skin = [a, b][stream.randi() % 2].look.skin
	for parent in [a, b]:
		if parent.age_years <= 54:
			p.look.hair = parent.look.hair
		for id in parent.kin: # brothers and sisters
			if parent.kin[id] == "parent" and sim.people.has(id):
				sim.people[id].kin[p.id] = "sibling"
				p.kin[id] = "sibling"
	for parent in [a, b]:
		parent.kin[p.id] = "parent"
		p.kin[parent.id] = "child"
		p.opinion[parent.id] = Sim.KIN_OPINION
		parent.opinion[p.id] = Sim.KIN_OPINION
	return p
