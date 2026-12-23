extends SceneTree
## Plays a whole cup through the real menus with simulated key presses.
## godot --headless --path . --fixed-fps 60 -s tests/play_cup.gd

var log_lines: Array[String] = []

func press(action: String, on := true, strength := 1.0) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = on
	e.strength = strength
	Input.parse_input_event(e)

func tap(action: String) -> void:
	press(action)
	await wait(4)
	press(action, false)
	await wait(4)

func wait(n: int) -> void:
	for i in n:
		await physics_frame

func check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		log_lines.append(what)

func _initialize() -> void:
	await process_frame
	var game := root.get_node("Game")
	game.driver = 1
	change_scene_to_file("res://game/menu.tscn")
	await wait(30)
	await tap("ui_accept") # Sock Cup
	await wait(10)
	await tap("ui_accept") # Sad Monkey is focused
	await wait(10)
	check(game.driver == 1 and game.mode == game.Mode.CUP, "menus reach the cup page with the chosen driver")
	await tap("ui_accept") # Start the cup
	for round_no in game.TRACKS.size():
		await wait(120)
		var race = current_scene
		check(race.name == "Race" and game.track == round_no, "race %d loads" % (round_no + 1))
		await race_with_keys(race, round_no == 0)
		var waited := 0
		while race.hud._results == null and waited < 1200: # the replay comes first
			waited += 1
			await physics_frame
		await wait(70)
		check(race.hud._results != null, "results are shown, place %d in %.1f s" % [race.player.place, race.player.finish_time])
		await tap("ui_accept")
	await wait(120)
	check(current_scene.name == "Menu" and game.cup_order.size() == 6, "podium after the last race, points %s" % [game.cup_points])
	var sum := 0
	for p in game.cup_points:
		sum += p
	check(sum == 28 * game.TRACKS.size(), "points add up")
	check(game.records.size() == game.TRACKS.size(), "lap records are saved")
	print("RESULT: ", "OK" if log_lines.is_empty() else "PROBLEMS")
	quit(log_lines.size())

func race_with_keys(race: Node, try_pause: bool) -> void:
	race.track.laps = 1 # enough to see the whole flow, and three times faster
	var me = race.player
	check(me.brain == null, "a person is driving")
	# the brain decides, but its wishes go through the keyboard
	var ghost = load("res://game/brain.gd").new(me)
	var used := {}
	var frames := 0
	var paused := false
	while not me.finished and frames < 60 * 240:
		frames += 1
		if race._time > 5.4 + 2.4:
			press("gas")
		if race.running:
			var had_item: String = me.item
			var steer: float = me.steer
			var want: bool = me.want_drift
			me.item = ""
			var m: float = me.meter
			me.meter = 0.0
			ghost.think(1.0 / 60.0)
			me.item = had_item
			me.meter = m
			press("left", me.steer > 0.05, maxf(me.steer, 0.0))
			press("right", me.steer < -0.05, maxf(-me.steer, 0.0))
			press("drift", me.want_drift)
			press("brake", me.brake > 0.0)
			me.steer = steer
			me.want_drift = want
			if had_item != "" and frames % 90 == 0:
				used[had_item] = true
				await tap("item")
			if m >= 1.0 and frames % 60 == 0:
				used["special"] = true
				await tap("special")
		if try_pause and not paused and race.clock > 8.0:
			paused = true
			await tap("pause")
			var t: float = race.clock
			await wait(30)
			check(paused and race.clock - t < 0.05, "pause stops the race")
			await tap("pause")
			await wait(5)
			check(race.clock > t, "and it goes on")
		await physics_frame
	for a: String in ["gas", "left", "right", "drift", "brake"]:
		press(a, false)
	check(me.finished, "the player finishes; used %s" % [used.keys()])
