extends SceneTree
## Checks that every golden trophy and hoop can be reached at racing speed, cones fall, and the ghost comes back.
## godot --headless --path . --fixed-fps 60 -s tests/extras.gd

var bad := 0

func check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	bad += int(not ok)

func open(game: Node, track: int, mode: int):
	game.track = track
	game.mode = mode
	change_scene_to_file("res://game/race.tscn")
	await process_frame
	await process_frame
	var race = current_scene
	race._time = 5.3
	while not race.running:
		await physics_frame
	return race

## Drives the player along a lane, starting some metres before s.
func run(race, s: float, lat: float, before: float, frames: int) -> void:
	var p = race.player
	p.s = fposmod(s - before, race.track.length)
	p.lat = lat
	p.position = race.track.point(p.s, lat)
	p.position.y = race.track.surface(p.s, lat)
	p.air = false
	p.vy = 0.0
	for f in frames:
		var fw: Vector3 = race.track.forward_at(p.s + 4.0)
		p.yaw = atan2(fw.x, fw.z) + clampf((p.lat - lat) * 0.05, -0.4, 0.4)
		p.vel = p.forward() * 46.0
		p.stun = 0.0
		p.safe = 9.0
		await physics_frame

func _initialize() -> void:
	await process_frame
	var game := root.get_node("Game")
	var keep: Dictionary = game.golds.duplicate(true)
	for t in game.TRACKS.size():
		game.golds = {}
		var race = await open(game, t, game.Mode.TIME)
		var covered: Array[int] = []
		var tr = race.track
		for k in range(0, int(tr.length), 2):
			for lat in [-10.5, -5.0, 0.0, 5.0, 10.5]:
				var p: Vector3 = tr.point(k, lat)
				if not tr.flag(tr.in_cave, k - 7.0) and not tr.flag(tr.in_cave, k) and not tr.flag(tr.in_cave, k + 7.0) and tr.height_at(p.x, p.z) > p.y and tr.height_at(p.x, p.z) < p.y + 9.0:
					covered.append(k)
		check(covered.is_empty(), "%s: no land on the road %s" % [tr.title, covered.slice(0, 8)])
		for i in race.track.golds.size():
			var g: Vector3 = race.track.golds[i]
			await run(race, g.x * race.track.length, g.z, 45.0, 75)
			check(i in game.golds.get(game.track_key(), []), "%s: trophy %d can be reached" % [race.track.title, i + 1])
		for r in race.track.ramps:
			race.player.boost_left = 0.0
			await run(race, r.x * race.track.length, r.y, 25.0, 85)
			var hoop = race.things.filter(func(x): return x.kind == "hoop" and x.lat == r.y)
			check(hoop.any(func(h): return not h._served.is_empty()), "%s: hoop behind the ramp at %.2f" % [race.track.title, r.x])
		await run(race, race.track.pins[0] * race.track.length, 0.0, 30.0, 70)
		check(race._smash_times.size() >= 4, "%s: cones fall (%d)" % [race.track.title, race._smash_times.size()])
	# ghost
	game.track = 3
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://ghost_midnight_carnival.dat"))
	var race = await open(game, 3, game.Mode.TIME)
	race.track.laps = 1
	race.player.brain = load("res://game/brain.gd").new(race.player)
	while not race.player.finished:
		await physics_frame
	await physics_frame
	race = await open(game, 3, game.Mode.TIME)
	check(race._ghost != null, "the ghost is there on the second try")
	if race._ghost:
		var from: Vector3 = race._ghost.position
		for i in 300:
			await physics_frame
		check(race._ghost.position.distance_to(from) > 60.0, "and it drives")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://ghost_midnight_carnival.dat"))
	game.golds = keep
	game._save()
	print("RESULT: ", "OK" if bad == 0 else "PROBLEMS")
	quit(bad)
