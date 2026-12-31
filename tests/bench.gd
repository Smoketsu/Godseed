extends SceneTree
## Measures simulation speed. Run:  godot --headless --script tests/bench.gd -- 80 100
## The first number is how many people to simulate, 50 if left out. With a second number, a village of eight first grows for that many days,
## then people join until there are enough and the god becomes as large as a house: the most that a long game asks for.
## At the fastest speed the game needs 60 ticks a second, and one tick must fit in a 16.7 ms frame along with the drawing.


## Plays two days with a scripted player and prints how long each tick took.
func _initialize() -> void:
	var words := OS.get_cmdline_user_args() # words after "--"
	var count := int(words[0]) if words else 50 # people to simulate
	var days := int(words[1]) if words.size() > 1 else 0 # days that a small village grows first
	var sim := Sim.start(1, 8 if days else count) # the game measured
	var bot := Bot.new() # who plays it
	bot.play(sim, maxi(1, days))
	while sim.living().size() < count:
		sim.add_person(Founding.newcomer(sim), sim.doorstep())
	if days and sim.god:
		sim.god.age_years = 14.0
	sim.drop("turnip", 600, sim.egg.cell + Vector3i(6, 6, 0))
	bot.play(sim, maxi(1, days) + 1)
	var times: Array[float] = [] # milliseconds each tick took
	for k in 3000:
		var began := Time.get_ticks_usec() # when this tick began
		sim.step()
		times.append((Time.get_ticks_usec() - began) / 1000.0)
	times.sort()
	var total := 0.0 # milliseconds for all ticks
	for time in times:
		total += time
	print("%d people: average %.2f ms a tick, 99%% under %.2f ms, slowest %.2f ms" % [sim.living().size(), total / times.size(), times[int(times.size() * 0.99)], times[-1]])
	quit()
