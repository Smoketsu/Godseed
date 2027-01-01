extends RefCounted
## Tests of the forms the god can have. `t` is the test runner, tests/run_tests.gd.


func test_a_form_changes_what_it_does_and_how_it_is_told(t: SceneTree) -> void:
	var act: Dictionary = Data.god.acts.bury.merged({"name": "Hums"}, true) # an action only the made-up form has
	Forms.all().test = {"name": "Test", "text": "", "skips": ["dig"], "acts": {"fetch": {"deed": "rolled the stick back"}, "hum": act}, "words": {Data.events.hatch.text: "{egg} seeped out."}}
	Data.god.acts.erase("hum")
	Forms.own_acts(Data.god)
	var sim := Sim.start(3, 8, "forest", "test") # a game with it
	var dog := Sim.start(3) # one with a canine
	t.check(Forms.acts(sim).fetch.deed == "rolled the stick back" and Forms.acts(sim).fetch.tags == Data.god.acts.fetch.tags, "its own words are missing, or the rest is lost")
	t.check(Forms.acts(sim).has("hum") and not Forms.acts(sim).has("dig"), "the wrong actions: %s" % [Forms.acts(sim).keys()])
	t.check(Forms.acts(dog).has("dig") and not Forms.acts(dog).has("hum") and Forms.acts(dog).fetch.deed == "brought the stick back", "the canine changed")
	GodMind.hatch(sim)
	t.check(sim.events[-1].text == "%s seeped out." % sim.god.name, "the chronicle says %s" % sim.events[-1].text)
	t.check(Sim.restore(sim.snapshot()).god_form == "test", "a save forgets the form")
	Forms.all().erase("test")
	Forms._acts.erase("test")
	Data.god.acts.erase("hum")


func test_an_older_save_has_a_canine(t: SceneTree) -> void:
	var save := Sim.start(3).snapshot() # a save
	save.erase("god_form")
	t.check(Sim.restore(save).god_form == "canine", "it should be a canine")
	t.check(Forms.all().has(Forms.chance(3)) and Forms.chance(3) == Forms.chance(3), "chance picks no form")


func test_every_form_is_complete(t: SceneTree) -> void:
	var said := "" # everything the game's own files say
	for folder in ["res://sim/", "res://sim/systems/", "res://ui/", "res://data/", "res://data/more/"]:
		for file in DirAccess.get_files_at(folder):
			if (file.ends_with(".gd") or file.ends_with(".json")) and file != "forms.json":
				said += FileAccess.get_file_as_string(folder + file)
	for form in Forms.all():
		var info: Dictionary = Forms.all()[form] # its entry
		t.check(info.roads.size() == 3 and ["name", "text", "hand", "copies", "lonely", "anger"].all(func(key: String) -> bool: return info.has(key)), "%s lacks a part" % form)
		t.check(info.roads[2] > 1 or info.has("ways"), "%s doesn't say where it can go" % form)
		for words in info.get("words", {}):
			t.check(said.contains('"%s"' % words), "%s has words for something nobody says: %s" % [form, words])
		for act in info.get("acts", {}):
			t.check(info.acts[act].has("tags") == (Data.god.acts[act].get("form", "") == form), "%s changes the tags of %s, or that action is nowhere" % [form, act])
		var sheet: Texture2D = Art.god_sheet(form) # its pictures
		t.check(Vector2(sheet.get_size()) == Vector2(Art.GOD_SIZE.x * Art.POSES.size() + 32, Art.GOD_SIZE.y * Art.BELIEFS.size()), "%s has a sheet of %s" % [form, sheet.get_size()])
