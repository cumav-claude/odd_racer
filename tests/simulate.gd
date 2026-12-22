extends SceneTree
## Lets the computer drive a whole race without a window and checks that it went well.
## godot --headless --path . --fixed-fps 60 -s tests/simulate.gd -- <track 0-2> <driver 0-5> [level 0-2]

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	await process_frame
	var game := root.get_node("Game")
	game.track = int(a[0])
	game.driver = int(a[1])
	game.level = int(a[2]) if a.size() > 2 else 1
	game.mode = game.Mode.SINGLE
	game.autopilot = true
	change_scene_to_file("res://game/race.tscn")
	await process_frame
	await process_frame
	var race = current_scene
	var frames := 0
	var stats := {}
	var items := {}
	var bad: Array[String] = []
	while frames < 60 * 260:
		await physics_frame
		frames += 1
		for r in race.racers:
			var d: Dictionary = stats.get_or_add(r.info.name, {"spin": 0, "air": 0, "rough": 0, "boost": 0, "drift": 0, "slow": 0, "was": false, "had": "", "specials": 0, "m": 0.0})
			if race.running and not r.finished:
				d.spin += int(r.helpless() and not d.was)
				d.was = r.helpless()
				d.air += int(r.air)
				d.rough += int(absf(r.lat) > race.track.half_width)
				d.boost += int(r.boost_left > 0)
				d.drift += int(r.drifting != 0)
				d.slow += int(r.vel.length() < 6.0 and not r.helpless() and race.clock > 3.0)
				if r.item != d.had and r.item != "":
					items[r.item] = items.get(r.item, 0) + 1
				d.had = r.item
				if d.m >= 1.0 and r.meter < 0.5:
					d.specials += 1
				d.m = r.meter
			if absf(r.lat) > race.track.wall_at(r.s) + 0.5 or not r.position.is_finite() or r.position.y < race.track.surface(r.s, r.lat) - 0.6:
				bad.append("%s out of bounds at %.0f" % [r.info.name, r.s])
		if race.racers.all(func(r): return r.finished):
			break
	print("== %s  %.0f m" % [race.track.title, race.track.length])
	for i in 6:
		var r = race.at_place(i + 1)
		var d: Dictionary = stats[r.info.name]
		if not r.finished:
			bad.append(r.info.name + " never finished")
		print("%d %-14s %6.1f s  best lap %5.1f  hit %d  special %d  | %% of race: air %d rough %d boost %d drift %d slow %d%s" % [i + 1, r.info.name, r.finish_time, r.lap_times.min() if r.lap_times else 0.0, d.spin, d.specials,
			d.air * 100 / frames, d.rough * 100 / frames, d.boost * 100 / frames, d.drift * 100 / frames, d.slow * 100 / frames, "  <- you" if r.is_player else ""])
	print("items: ", items)
	print("RESULT: ", "OK" if bad.is_empty() else "PROBLEMS %s" % [bad.slice(0, 5)])
	quit(0 if bad.is_empty() else 1)
