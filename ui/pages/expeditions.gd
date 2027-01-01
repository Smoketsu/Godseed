extends RefCounted
## The Expeditions page of the Village window: the party that is out and its choice, or choosing a place and people for the next one.

## Name on the page's button.
const TITLE := "Expeditions"
## Group it is listed in. One of Windows.AREAS.
const AREA := "Beyond"
## What the page is for, in one line.
const ABOUT := "Send two to four people out to look for things, people and answers."

## Place chosen for the next party. Unit: none. Range: a key of "places" in data/more/expeditions.json. Changed by: the player.
static var _place: String = "town"
## IDs of the people chosen for it. Unit: person ID. Range: any number; two to four can go. Changed by: the player.
static var _people: Array = []


## Plans a party to `place` from now on; the World map asks for this.
static func choose(place: String) -> void:
	_place = place


## Whether the page is listed for a new player yet: once the first summer is over. `sim` is the game.
static func matters(sim: Sim) -> bool:
	return Ruins.lived(sim) >= Sim.DAYS_PER_SEASON * 2


## A few words for the list beside the pages, and whether it needs the player. `sim` is the game.
static func status(sim: Sim) -> Array:
	var asks := not Expeditions.alerts(sim).is_empty() # whether the party waits for an answer
	return ["Decide" if asks else ("" if sim.state.expeditions.trip.is_empty() else "Party away"), asks]


## Fills `box` with the page about `sim`. Orders go through `send`.
static func fill(box: VBoxContainer, sim: Sim, send: Callable) -> void:
	var trip: Dictionary = sim.state.expeditions.trip # the party away
	if trip.is_empty():
		_plan(box, sim, send)
		return
	Look.label(box, "%s %s on the way to %s and back. Home on %s." % [Expeditions._names(sim, trip.people), "are", Expeditions.title(sim, trip.place), Sim.date(trip.back).to_lower()], Art.GOLD, 15, 620)
	if trip.meet == "":
		Look.label(box, "No word yet.", Art.SLATE)
		return
	Look.label(box, Expeditions.meeting(trip).text, Art.BONE, 14, 620)
	if trip.chosen >= 0:
		Look.label(box, trip.said, Art.FROST, 14, 620)
		return
	var options: Array = Expeditions.meeting(trip).options # what they could do
	for k in options.size():
		var p := Expeditions.chooser(sim, options[k]) # who would do it
		if p:
			var odds := Expeditions.chance(sim, options[k]) # how likely it is to go well
			Look.button(box, "%s (%s)" % [options[k].text.format({"who": p.name}), "safe" if odds >= 1.0 else "%d%% likely to go well" % roundi(odds * 100)], func() -> void: send.call({"do": "choose", "option": k}))
	Look.label(box, "Without an answer they do the first.", Art.SLATE, 13)


## Fills `box` with the places and people to choose from in `sim`. Setting out goes through `send`.
static func _plan(box: VBoxContainer, sim: Sim, send: Callable) -> void:
	_people = _people.filter(func(id: int) -> bool: return sim.people.has(id) and Expeditions.fit(sim, sim.people[id]))
	Look.label(box, "Two to four people take food and are gone for some days. They will ask you to decide one thing on the way.", Art.SLATE, 13, 620)
	var again := func() -> void: # draws the page again after a choice
		Look.clear(box)
		fill(box, sim, send)
	if not Expeditions.places(sim).has(_place): # searched to the end, or from another game
		_place = "town"
	for key in Expeditions.places(sim):
		var place: Dictionary = Expeditions.places(sim)[key] # one place
		var name := Expeditions.title(sim, key) # what it is called
		var line := Look.row(box) # button beside words
		var here := func() -> void: # picks this place
			choose(key)
			again.call()
		var button := Look.choice(line, name.left(1).to_upper() + name.substr(1), key == _place, here) # its button
		button.custom_minimum_size.x = 190
		Look.label(line, "%d days. %s" % [Country.days(sim, key), "Only a rumour so far." if Expeditions.rumour(sim, key) else place.text], Art.BONE if key == _place else Art.SLATE, 13, 420)
	Look.label(box, "Who goes?", Art.GOLD, 15)
	var faces := HFlowContainer.new() # everyone who could
	box.add_child(faces)
	for p in sim.living().filter(func(q: Person) -> bool: return Expeditions.fit(sim, q)):
		var choose := func() -> void: # picks or leaves out this person
			if p.id in _people:
				_people.erase(p.id)
			else:
				_people.append(p.id)
			again.call()
		Look.choice(faces, p.name, p.id in _people, choose)
	var refusal := Expeditions.refusal(sim, _place, _people) # why they can't go
	var line := Look.row(box) # setting out
	Look.button(line, "Set out", func() -> void:
		send.call({"do": "expedition", "place": _place, "people": _people.duplicate()})
		again.call()).disabled = refusal != ""
	Look.label(line, refusal if refusal else "They take about %d meals' worth of food." % ceili(Expeditions.food_for(sim, _place, _people.size()) / Factions.worth("meal")), Art.SLATE, 13)
