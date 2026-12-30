extends SceneTree
## Measures simulation speed. Run:  godot --headless --script tests/bench.gd -- 50
## The number is how many people to simulate; 50 if left out. At the fastest speed the game needs 60 ticks a second,
## and one tick must fit in a 16.7 ms frame along with the drawing.


## Plays two days with a scripted player and prints how long each tick took.
func _initialize() -> void:
	var words := OS.get_cmdline_user_args() # words after "--"
	var count := int(words[0]) if words else 50 # people to simulate
	var sim := Sim.start(1, count) # the game measured
	Bot.new().play(sim, 1)
	sim.drop("turnip", 600, sim.egg.cell + Vector3i(6, 6, 0))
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
