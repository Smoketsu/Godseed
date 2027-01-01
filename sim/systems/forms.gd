class_name Forms
extends RefCounted
## The forms the god can have. Everything that differs between them is in data/more/forms.json, one entry for each in "forms", so that a new form is mostly a new entry:
##   name, text  what the player reads when choosing the egg
##   acts        what it does differently, action -> the parts of data/god.json's entry that change. An action that isn't there yet is this form's own,
##               needs every part, and a _try_ function in GodMind
##   skips       actions of data/god.json that this form never does
##   words       sentences about it that differ, as written for the canine -> as they are for this form
## sim.god_form is the form of this game's god. It is chosen with the egg, and stays the same when the god dies and hatches again.
## In every function here `sim` is the game.

## Actions of each form, form -> what acts() returns. Unit: none. Range: filled as each form is first needed. Changed by: acts().
static var _acts: Dictionary = {}


## Every form, key -> its entry.
static func all() -> Dictionary:
	return Data.more.forms.own.forms


## The entry of this god's form.
static func of(sim: Sim) -> Dictionary:
	return all()[sim.god_form]


## The form that goes with `seed_value` when the player leaves it to chance.
static func chance(seed_value: int) -> String:
	return all().keys()[hash([seed_value, "form"]) % all().size()]


## What this god can do, action -> its entry as in data/god.json, with what its form changes.
static func acts(sim: Sim) -> Dictionary:
	if not _acts.has(sim.god_form):
		var out := {} # the actions
		for act in Data.god.acts:
			var info: Dictionary = Data.god.acts[act] # as the canine does it
			if info.get("form", sim.god_form) == sim.god_form and act not in of(sim).get("skips", []):
				out[act] = of(sim).get("acts", {}).get(act, {}).merged(info)
		_acts[sim.god_form] = out
	return _acts[sim.god_form]


## `god`, the contents of data/god.json, with the actions that only one form has, each marked with its "form".
static func own_acts(god: Dictionary) -> Dictionary:
	for form in all():
		for act in all()[form].get("acts", {}):
			if not god.acts.has(act):
				god.acts[act] = all()[form].acts[act].merged({"form": form})
	return god


## The sentence `text`, written for the canine, as it is for this god.
static func say(sim: Sim, text: String) -> String:
	return of(sim).get("words", {}).get(text, text)
