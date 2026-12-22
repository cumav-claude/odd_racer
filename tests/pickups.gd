extends SceneTree
## Drives over a row of boxes right after the rivals did, and checks that the player still gets an item.
## godot --headless --path . --fixed-fps 60 -s tests/pickups.gd

func _initialize() -> void:
	await process_frame
	var game := root.get_node("Game")
	game.mode = game.Mode.SINGLE
	change_scene_to_file("res://game/race.tscn")
	await process_frame
	await process_frame
	var race = current_scene
	while not race.running:
		await physics_frame
	var got := 0
	var tries := 0
	for row in race.track.item_rows:
		for lat in [-7.5, -5.0, 0.0, 2.5, 7.5]:
			tries += 1
			var s0: float = row * race.track.length
			var i := 0
			for r in race.racers:
				# everyone passes in a line, the player last and half a second later
				var back: float = -14.0 if not r.is_player else -40.0
				r.s = s0 + back
				r.lat = lat if r.is_player else [-7.5, -2.5, 2.5, 7.5, 0.0][i]
				r.position = race.track.point(r.s, r.lat)
				r.yaw = atan2(race.track.forward_at(r.s).x, race.track.forward_at(r.s).z)
				r.vel = r.forward() * 42.0
				r.item = ""
				r.rolling = 0.0
				r.stun = 0.0
				r.air = false
				i += 0 if r.is_player else 1
			var ok := false
			for f in 130:
				# keep to the lane, through bends as well
				var p = race.player
				var fw: Vector3 = race.track.forward_at(p.s + 4.0)
				p.yaw = atan2(fw.x, fw.z) + clampf((p.lat - lat) * 0.05, -0.4, 0.4)
				p.vel = p.forward() * 42.0
				await physics_frame
				ok = ok or race.player.rolling > 0.0 or race.player.item != ""
			got += int(ok)
			if not ok:
				print("missed: row at %.0f m, aimed %.1f, now at %.0f m, %.1f to the side, stunned %s" % [s0, lat, race.player.s, race.player.lat, race.player.helpless()])
	print("player got an item on %d of %d passes" % [got, tries])
	print("RESULT: ", "OK" if got == tries else "PROBLEMS")
	quit(0 if got == tries else 1)
