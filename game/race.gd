class_name Race
extends Node3D
## Runs one race: grid, countdown, places, items, camera, finish.

const ITEMS := ["banana_peel", "tear_balloon", "boomerang_phone", "homing_glove", "stinky_sock", "party_horn", "rocket_sneaker", "beanie_shield", "angry_duck", "onion_bomb"]
## How often each item comes, from first place to last.
const ODDS := {
	"banana_peel": [7, 4, 2, 1, 0, 0], "tear_balloon": [3, 4, 4, 3, 1, 1], "boomerang_phone": [1, 3, 4, 4, 3, 2], "homing_glove": [0, 4, 5, 5, 4, 3],
	"stinky_sock": [0, 2, 3, 3, 3, 2], "party_horn": [3, 2, 2, 2, 1, 1], "rocket_sneaker": [1, 2, 3, 4, 7, 9], "beanie_shield": [6, 3, 2, 1, 1, 1],
	"angry_duck": [0, 0, 1, 2, 3, 4], "onion_bomb": [2, 3, 3, 3, 2, 2]}
const INTRO := 5.4

var track: Track
var racers: Array[Racer] = []
var player: Racer
var things: Array[Thing] = []
var running := false
var over := false ## the player has crossed the line and the results are up
var clock := 0.0
var hud: Hud
var cam := Camera3D.new()

var _time := 0.0
var _counted := 0
var _shake := 0.0
var _cam_yaw := 0.0
var _cam_up := 0.0
var _lob := 2.0
var _order: Array[Racer] = []
var _done_time := 0.0
var _gas_held := 0.0
var _bumps := {}
var _cheering := false
var replay := -1.0 ## seconds into the replay, -1 = off
var _tapes := {}
var _replay_skip := false
var _roll_wait := 1.0
var _boom_wait := 3.0
var _smash_times: Array[float] = []
var _skids: MultiMesh
var _skid_next := 0
var _trail: PackedFloat32Array = [] ## what the ghost will do next time
var _ghost: CrewKart
var _ghost_trail: PackedFloat32Array = []
var _was_place := 0
var _slow_time := 0.0

func _ready() -> void:
	track = load(Game.TRACKS[Game.track]).instantiate()
	add_child(track)
	cam.far = 1400.0
	cam.fov = 64.0
	add_child(cam)
	cam.make_current()
	# the player starts near the back, the others are shuffled
	var others: Array[int] = [0, 1, 2, 3, 4, 5]
	others.erase(Game.driver)
	others.shuffle()
	var grid: Array[int] = others.slice(0, 4)
	grid.append(Game.driver)
	grid.append(others[4])
	if Game.mode == Game.Mode.TIME:
		grid = [Game.driver]
	for i in grid.size():
		var r := Racer.new()
		add_child(r)
		r.is_player = grid[i] == Game.driver
		r.setup(self, grid[i], -7.0 - i * 6.5, -4.6 if i % 2 == 0 else 4.6)
		if r.is_player:
			player = r
		if not r.is_player or Game.autopilot:
			r.brain = Brain.new(r)
		racers.append(r)
		r.place = i + 1
	_order = racers.duplicate()
	for t in track.item_rows:
		for lat: float in [-8.4, -4.2, 0.0, 4.2, 8.4]:
			Thing.create(self, "item_box", t * track.length, lat)
	if Game.mode == Game.Mode.TIME:
		player.item = "rocket_sneaker"
	_scatter_coins()
	_place_fun()
	_make_skids()
	if Game.mode == Game.Mode.TIME:
		_load_ghost()
	_go_easy()
	for t in track.snail_crossings:
		Thing.create(self, "snail", t * track.length, 0.0)
	hud = Hud.new()
	hud.race = self
	add_child(hud)
	_cam_yaw = player.yaw
	_cam_up = player.position.y
	Sfx.music(track.music)

## Arcs of coins on the inside of the corners.
func _scatter_coins() -> void:
	var s := 70.0
	while s < track.length - 60.0:
		var near_box := false
		for t in track.item_rows:
			near_box = near_box or absf(t * track.length - s) < 34.0
		if not near_box:
			var side := -signf(track.curve_at(s + 9.0)) * 5.5
			for i in 4:
				Thing.create(self, "daisy_coin", s + i * 5.0, side)
			s += 85.0
		s += 12.0

## Hoops behind ramps, cones to bowl over, stacks to smash, gloves and hidden trophies.
func _place_fun() -> void:
	for r in track.ramps:
		Thing.create(self, "hoop", r.x * track.length + 32.0, r.y).height = 5.2
	for t in track.pins:
		for row in 4:
			for k in row + 1:
				Thing.create(self, "cone", t * track.length + row * 3.2, (k - row * 0.5) * 3.2)
	for p in track.punchers:
		var g := Thing.create(self, "puncher", p.x * track.length, p.y * 20.0)
		g.side = p.y
	var found: Array = Game.golds.get(Game.track_key(), [])
	for i in track.golds.size():
		if i not in found:
			var q := track.golds[i]
			var g := Thing.create(self, "gold", q.x * track.length, q.z)
			g.height = q.y
			g.set_meta("number", i)
	var s := 150.0
	var n := 0
	while s < track.length - 80.0:
		var sd := 1.0 if n % 2 == 0 else -1.0
		if track.wall_at(s) > track.half_width + 6.0 and track.wall_at(s + 9.0) > track.half_width + 6.0:
			var what: String = ["tyres", "cone", "carton"][n % 3]
			for k in 3:
				Thing.create(self, what, s + k * 4.2, sd * (track.half_width + 2.6))
		s += 68.0
		n += 1

func smashed(t: Thing) -> void:
	_smash_times.append(_time)
	while _smash_times[0] < _time - 1.6:
		_smash_times.pop_front()
	if _smash_times.size() == 3:
		say("SMASHING!", UI.MINT)
	elif _smash_times.size() == 6 and t.kind == "cone":
		say("STRIKE!", UI.YELLOW)
		Sfx.play("cheer", 0.6)
		player.boost(1.2)

func found_gold(t: Thing) -> void:
	Game.add_gold(t.get_meta("number"))
	Sfx.play("ready", 1.0)
	Sfx.play("cheer", 0.5)
	burst("banana_special", t.position + Vector3.UP * t.height)
	say("GOLDEN TROPHY %d/%d!" % [Game.golds.get(Game.track_key(), []).size(), Game.GOLDS_PER_TRACK], UI.YELLOW)
	if Game.all_gold():
		say("GOLDEN KARTS UNLOCKED!", UI.YELLOW)
	player.add_meter(0.3)

## Tyre marks of all karts, one draw call. The oldest are used again.
func _make_skids() -> void:
	_skids = MultiMesh.new()
	_skids.transform_format = MultiMesh.TRANSFORM_3D
	var q := PlaneMesh.new()
	q.size = Vector2(0.7, 1.0)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.08, 0.05, 0.14, 0.3)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = m
	_skids.mesh = q
	_skids.instance_count = 900
	for i in 900:
		_skids.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -50, 0)))
	var n := MultiMeshInstance3D.new()
	n.multimesh = _skids
	n.custom_aabb = AABB(Vector3(-900, -100, -900), Vector3(1800, 300, 1800))
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(n)

func skid(at: Vector3, v: Vector3, up: Vector3) -> void:
	var along := (v - up * v.dot(up)).normalized()
	if along == Vector3.ZERO:
		return
	var side := up.cross(along).normalized()
	_skids.set_instance_transform(_skid_next, Transform3D(Basis(side, up, along * maxf(0.4, v.length() / 28.0)), at + up * 0.07))
	_skid_next = (_skid_next + 1) % 900

# --- your best run drives along in black and white ---------------------------------------------

func _ghost_file() -> String:
	return "user://ghost_%s.dat" % Game.track_key()

func _load_ghost() -> void:
	var f := FileAccess.open(_ghost_file(), FileAccess.READ)
	if f == null:
		return
	var d: Variant = f.get_var()
	if not d is Dictionary or d.get("length", 0.0) != snappedf(track.length, 0.1):
		return # recorded on an older layout
	_ghost_trail = d.trail
	_ghost = load(Game.DRIVERS[d.driver].scene).instantiate()
	add_child(_ghost)
	_ghost._photo(1.0)
	_ghost.drive(0.0, 1.0)
	_ghost.set_meta("time", d.time)
	_move_ghost()

func _move_ghost() -> void:
	var at := clock * 15.0
	var i := int(at) * 4
	if i + 7 >= _ghost_trail.size():
		_ghost.visible = false
		return
	var u := at - int(at)
	var a := Vector3(_ghost_trail[i], _ghost_trail[i + 1], _ghost_trail[i + 2])
	var b := Vector3(_ghost_trail[i + 4], _ghost_trail[i + 5], _ghost_trail[i + 6])
	_ghost.position = a.lerp(b, u)
	_ghost.rotation.y = lerp_angle(_ghost_trail[i + 3], _ghost_trail[i + 7], u)

func _save_ghost() -> void:
	if Game.autopilot or (_ghost and _ghost.get_meta("time") <= player.finish_time):
		return
	var f := FileAccess.open(_ghost_file(), FileAccess.WRITE)
	if f:
		f.store_var({"time": player.finish_time, "driver": player.driver, "length": snappedf(track.length, 0.1), "trail": _trail})
	if _ghost:
		say("YOU BEAT YOUR GHOST!", UI.YELLOW)

# --- keep it smooth -----------------------------------------------------------------------------

## Watches the frame rate and drops the expensive extras on slow machines.
func _process(dt: float) -> void:
	if not running or Game.slim >= 3 or dt > 0.5:
		return
	_slow_time = clampf(_slow_time + (dt if dt > 1.0 / 40.0 else -dt * 1.5), 0.0, 5.0)
	if _slow_time > 2.5:
		_slow_time = 0.0
		Game.slim += 1
		_go_easy()

func _go_easy() -> void:
	Game.sharpness()
	if Game.slim >= 1:
		track.environment.glow_enabled = false
		track.sun.directional_shadow_max_distance = 60.0
	if Game.slim >= 2:
		if track.air:
			track.air.amount = track.air.amount / 2
	if Game.slim >= 3:
		track.sun.shadow_enabled = false

func _physics_process(dt: float) -> void:
	if replay >= 0.0:
		_replay_tick(dt) # everything else holds its breath
		return
	_time += dt
	if not running and _counted < 4:
		_countdown(dt)
	_steer_player(dt)
	if running:
		clock += dt
	if running:
		for r in racers:
			if not r.is_player and not r.finished:
				# gentle elastic: the pack waits a little for you and does not run away
				var gap := player.progress - r.progress
				r.top_scale = float(Game.LEVELS[Game.level].ai) * (1.0 + clampf(gap / 170.0, -0.09, 0.10))
			r.tick(dt)
		_collide()
		_ranks()
		_volcano(dt)
		_events(dt)
	else:
		for r in racers:
			r.look.idle()
	for t: Thing in things.duplicate():
		t.tick(dt)
	_camera(dt)
	if track.air:
		track.air.visible = not track.flag(track.in_cave, player.s) # no snow in the cave

func _steer_player(dt: float) -> void:
	var g := Input.get_action_strength("gas")
	if Game.touch:
		g = 1.0 if Input.get_action_strength("brake") == 0.0 else 0.0
	_gas_held = _gas_held + dt if g > 0.0 else 0.0
	if player.brain:
		return
	player.gas = g
	player.brake = Input.get_action_strength("brake")
	player.steer = Input.get_axis("right", "left")
	player.want_drift = Input.is_action_pressed("drift")

## The phone rang, or you looked at another tab.
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT] and Game.touch and running and not over and hud and not get_tree().paused:
		hud.pause()

func _unhandled_input(e: InputEvent) -> void:
	if replay > 0.3 and (e.is_action_pressed("item") or e.is_action_pressed("drift") or (e is InputEventMouseButton and e.pressed)):
		_replay_skip = true
	elif e.is_action_pressed("pause") and not over:
		hud.pause()
	elif not running and _time < INTRO - 0.2 and (e.is_action_pressed("item") or e.is_action_pressed("drift") or (e is InputEventMouseButton and e.pressed)):
		_time = INTRO - 0.1
	elif player.brain == null:
		if e.is_action_pressed("item"):
			player.use_item()
		elif e.is_action_pressed("special"):
			player.use_special()

func _countdown(_dt: float) -> void:
	var t := _time - INTRO
	if t < 0.0:
		return
	if _counted == 0:
		_counted = 1
		hud.start()
		track.lights.play("Countdown")
		hud.stamp("count_3")
		Sfx.play("beep", 0.6)
	elif _counted < 3 and t >= _counted:
		_counted += 1
		hud.stamp("count_%d" % (4 - _counted))
		Sfx.play("beep", 0.6)
	elif _counted == 3 and t >= 3.0:
		_counted = 4
		running = true
		hud.stamp("go")
		Sfx.play("go", 0.6)
		for r in racers:
			if r.brain and randf() < 0.45:
				r.boost(0.9)
		# press gas just before GO for a flying start
		if player.brain == null and _gas_held > 0.05 and (_gas_held < 1.0 or Game.touch):
			player.boost(1.3)
			Sfx.play("boost", 0.8)
			say("FLYING START!", UI.MINT)

func _ranks() -> void:
	for r in racers:
		var lap := floori(r.progress / track.length)
		if lap > r.lap and not r.finished:
			r.lap = lap
			if lap > 0:
				var total := 0.0
				for x in r.lap_times:
					total += x
				r.lap_times.append(clock - total)
			if lap >= track.laps:
				r.finish_time = clock
				r.cross_line()
				if r.is_player:
					_player_done()
			elif r.is_player and lap > 0:
				Sfx.play("lap", 0.7)
				if Game.mode == Game.Mode.TIME:
					r.item = "rocket_sneaker"
				if lap == track.laps - 1:
					hud.stamp("final_lap")
					Sfx.music(track.music, 1.1)
				else:
					say("LAP %d" % (lap + 1), Color.WHITE)
	_order.sort_custom(func(a: Racer, b: Racer) -> bool:
		if a.finished != b.finished:
			return a.finished
		if a.finished:
			return a.finish_time < b.finish_time
		return a.progress > b.progress)
	for i in _order.size():
		_order[i].place = i + 1

func _player_done() -> void:
	over = true
	_done_time = _time
	hud.stamp("finish")
	Sfx.play("cheer", 1.0)
	if Game.mode == Game.Mode.TIME:
		_save_ghost()
	Sfx.play("lap", 0.8)
	_ranks_now()
	if player.place <= 3:
		player.celebrate()
		burst("banana_special", player.position + Vector3.UP * 3)
	await get_tree().create_timer(1.7, false).timeout
	await _play_replay()
	if player.place <= 3:
		player.celebrate()
	await get_tree().create_timer(0.4, false).timeout
	# whoever is still driving keeps the place they have now
	var order: Array[int] = []
	for r in _order:
		order.append(r.driver)
	var best := INF
	for x in player.lap_times:
		best = minf(best, x)
	var record := Game.finish_race(order, best)
	hud.results(_order, best, record)

## The crossing of the line once more, slowly, from the side of the road.
func _play_replay() -> void:
	for r in racers:
		_tapes[r] = r.tape.duplicate()
		r.look._photo(0.0)
		r.look.anim.play("Drive")
		r._ribbon.clear()
	hud.replay(true)
	Sfx.play("shutter", 0.7)
	replay = 0.0
	_replay_skip = false
	while replay >= 0.0:
		await get_tree().physics_frame
	for r in racers:
		r._tilt.transform = Transform3D.IDENTITY
		r._tilt.reset_physics_interpolation()
	hud.replay(false)
	cam.position = player.position + Vector3(sin(player.yaw + 2.6) * 11.0, 4.2, cos(player.yaw + 2.6) * 11.0)
	_done_time = _time
	cam.look_at(player.position + Vector3.UP * 2.0)
	cam.reset_physics_interpolation()

## Runs after the karts have moved, and puts their looks back where they were.
func _replay_tick(dt: float) -> void:
	# the tape ends 1.7 s after the finish; show from 1.6 s before it, at half speed
	const RATE := 60.0
	var total: int = _tapes[player].size()
	var line := maxi(0, total - int(1.7 * RATE))
	if replay == 0.0:
		_tape_at = maxf(0.0, line - 1.6 * RATE)
	else:
		_tape_at += dt * RATE * (0.18 if absf(_tape_at - line) < 10.0 else 0.6)
	var i := int(_tape_at)
	if i >= mini(total - 2, line + int(0.7 * RATE)) or _replay_skip:
		replay = -1.0
		return
	var u := _tape_at - i
	for r in racers:
		var t: Array = _tapes[r]
		var k := clampi(i - (total - t.size()), 0, t.size() - 2)
		r._tilt.global_transform = (t[k] as Transform3D).interpolate_with(t[k + 1], u)
	var p: Vector3 = (_tapes[player][i] as Transform3D).origin
	var eye := track.point(9.0, 12.5) + Vector3.UP * 2.4
	cam.look_at_from_position(eye, p + Vector3.UP * 1.6)
	cam.fov = clampf(1500.0 / maxf(12.0, eye.distance_to(p)), 26.0, 62.0)
	if replay == 0.0:
		cam.reset_physics_interpolation()
		for r in racers:
			r._tilt.reset_physics_interpolation()
	replay += dt

var _tape_at := 0.0

func _ranks_now() -> void:
	_order.sort_custom(func(a: Racer, b: Racer) -> bool:
		if a.finished and b.finished:
			return a.finish_time < b.finish_time
		return a.finished or (not b.finished and a.progress > b.progress))
	for i in _order.size():
		_order[i].place = i + 1

func _collide() -> void:
	for i in racers.size():
		for j in range(i + 1, racers.size()):
			var a := racers[i]
			var b := racers[j]
			var d := b.position - a.position
			if absf(d.y) > 3.0:
				continue
			d.y = 0.0
			var dist := d.length()
			var reach := Racer.RADIUS * 2.0
			if dist >= reach or dist < 0.01:
				continue
			var n := d / dist
			# boosting and beanies carry more weight
			var wa := 1.6 if a.boost_left > 0.0 or a.shield > 0.0 else 1.0
			var wb := 1.6 if b.boost_left > 0.0 or b.shield > 0.0 else 1.0
			var push := reach - dist
			a.position -= n * push * wb / (wa + wb)
			b.position += n * push * wa / (wa + wb)
			var hit := (a.vel - b.vel).dot(n)
			if hit > 0.0:
				a.vel -= n * hit * 1.25 * wb / (wa + wb)
				b.vel += n * hit * 1.25 * wa / (wa + wb)
				var key := i * 10 + j
				if hit > 4.0 and _time > _bumps.get(key, 0.0):
					_bumps[key] = _time + 0.4
					Sfx.at("bump", a.position, clampf(hit / 14.0, 0.3, 1.0))
					if a.is_player or b.is_player:
						shake(0.25)

func _events(dt: float) -> void:
	track.wildlife.tick(dt, racers)
	if Engine.get_physics_frames() % 12 == 0:
		# the crowd goes wild where you drive
		var near := false
		for st in track.stands:
			var close := st.position.distance_to(player.position) < 48.0
			near = near or close
			(st.get_node("Model/AnimationPlayer") as AnimationPlayer).speed_scale = 2.6 if close else 1.0
		if near and not _cheering:
			Sfx.play("cheer", 0.35)
		_cheering = near
	if Game.mode == Game.Mode.TIME:
		if not player.finished and Engine.get_physics_frames() % 4 == 0 and _trail.size() < 40000:
			_trail.append_array([player.position.x, player.position.y, player.position.z, player.yaw])
		if _ghost:
			_move_ghost()
	elif player.place != _was_place:
		# whoever just got past you has something to say about it
		if _was_place > 0 and player.place > _was_place and not player.finished and clock > 6.0:
			hud.talk(at_place(player.place - 1), "pass")
		_was_place = player.place
	if track.roll_zone != Vector2.ZERO:
		_roll_wait -= dt
		var z := track.roll_zone * track.length
		if _roll_wait <= 0.0 and player.s > z.x - 160.0 and player.s < z.y:
			_roll_wait = randf_range(2.6, 4.2)
			var at := minf(z.y, player.s + 190.0)
			if at > z.x + 40.0:
				var t := Thing.create(self, "roller", at, randf_range(-7, 7))
				t.fly = -14.0
				t.life = (at - z.x) / 14.0
	if track.fireworks:
		_boom_wait -= dt
		if _boom_wait <= 0.0:
			_boom_wait = randf_range(0.5, 1.8)
			var where := track.point(player.s + randf_range(70, 190), randf_range(35, 100) * [-1.0, 1.0].pick_random()) + Vector3.UP * randf_range(30, 60)
			burst("banana_special", where, randf_range(3.0, 5.5))
			Sfx.at("pop", player.position, 0.22)

func _volcano(dt: float) -> void:
	if track.lob_zone == Vector2.ZERO:
		return
	_lob -= dt
	if _lob <= 0.0:
		_lob = randf_range(0.9, 2.0)
		var span := track.lob_zone * track.length
		if player.s > span.x - 40.0 and player.s < span.y:
			Thing.create(self, "lob", clampf(player.s + player.speed() * 1.9 + randf_range(-6, 34), span.x, span.y), randf_range(-8, 8))
			Sfx.play("burp", 0.35)

# --- items ----------------------------------------------------------------------------------

func apart(a: float, b: float) -> float:
	return wrapf(a - b, -track.length * 0.5, track.length * 0.5)

func at_place(p: int) -> Racer:
	return _order[p - 1] if p >= 1 and p <= _order.size() else null

func gap_ahead(r: Racer) -> float:
	var o := at_place(r.place - 1)
	return o.progress - r.progress if o and not o.finished else INF

func gap_behind(r: Racer) -> float:
	var o := at_place(r.place + 1)
	return r.progress - o.progress if o else INF

func crowd(r: Racer, reach: float) -> int:
	var n := 0
	for o in racers:
		if o != r and o.safe <= 0.0 and o.position.distance_to(r.position) < reach:
			n += 1
	return n

func pick_item(r: Racer) -> String:
	if Game.mode == Game.Mode.TIME:
		return "rocket_sneaker" # nobody to throw things at
	var total := 0
	for i: String in ITEMS:
		total += ODDS[i][r.place - 1]
	var x := randi() % total
	for i: String in ITEMS:
		x -= ODDS[i][r.place - 1]
		if x < 0:
			return i
	return ITEMS[0]

func use_item(r: Racer, i: String) -> void:
	var back := r.is_player and r.brain == null and Input.is_action_pressed("look_back")
	match i:
		"banana_peel":
			Thing.create(self, i, r.s - 4.5, r.lat, r)
			Sfx.at("drop", r.position)
		"tear_balloon":
			var t := Thing.create(self, i, r.s + (-3.0 if back else 3.0), r.lat, r)
			t.fly = -20.0 if back else r.speed() + 34.0
			Sfx.at("throw", r.position)
		"boomerang_phone":
			var t := Thing.create(self, i, r.s + 3.0, r.lat, r)
			t.fly = r.speed() + 52.0
			Sfx.at("throw", r.position)
		"homing_glove", "stinky_sock":
			var aim := at_place(r.place - 1)
			if aim == null or aim.finished:
				aim = at_place(r.place + 1) if i == "stinky_sock" else null
			Thing.create(self, i, r.s + 4.0, r.lat, r, aim).fly = 74.0
			Sfx.at("throw", r.position)
			if aim and aim.is_player:
				say("LOOK OUT!", UI.RED)
		"party_horn":
			_show_off(r, i, "Blow")
			Sfx.at("burp", r.position, 1.0)
			Sfx.at("go", r.position, 0.6)
			burst("bird_special", r.position + Vector3.UP * 2)
			for t: Thing in things.duplicate():
				if t.life > 0.0 and t.maker != r and t.position.distance_to(r.position) < 18.0:
					t.life = 0.01
			for o in racers:
				if o != r and o.position.distance_to(r.position) < 14.0 and o.spin_out(r, "honked by"):
					o.vel += (o.position - r.position).normalized() * 22.0
		"rocket_sneaker":
			r.boost(2.2)
			_show_off(r, i, "Burn", 2.0)
			Sfx.at("boost", r.position)
		"beanie_shield":
			r.put_on_beanie()
			Sfx.at("shield", r.position)
		"angry_duck":
			var first := at_place(1)
			var t := Thing.create(self, i, r.s + (-5.0 if first == r else 5.0), r.lat, r, null if first == r or first.finished else first)
			t.fly = 66.0 if t.target else 0.0
			Sfx.at("squish", r.position, 1.0)
			if t.target and t.target.is_player:
				say("ANGRY DUCK IS COMING!", UI.YELLOW)
		"onion_bomb":
			_show_off(r, i, "Burst")
			Sfx.at("cry", r.position)
			burst("monkey_special", r.position + Vector3.UP * 2)
			for o in racers:
				if o != r and o.position.distance_to(r.position) < 22.0 and o.safe <= 0.0 and not o.finished:
					if o.shield <= 0.0:
						o.rain = 4.5
						report(r, o, "made to cry by")
					o.slow(4.5, 0.74)

## Holds an item above the kart for a moment.
func _show_off(r: Racer, i: String, clip: String, seconds := 1.0) -> void:
	var n: CrewProp = load("res://crew_items/items/%s.tscn" % i).instantiate()
	n.position.y = 5.2
	n.scale = Vector3.ONE * 2.0
	r.add_child(n)
	n.play(clip)
	await get_tree().create_timer(seconds, false).timeout
	if is_instance_valid(n):
		n.queue_free()

func sock(r: Racer, by: Racer) -> void:
	if r.shield > 0.0:
		r.spin_out(by, "")
		return
	r.sock = 4.0
	r.slow(2.5, 0.8)
	report(by, r, "socked by")

func blast(where: Vector3, reach: float, by: Racer, what: String, fx: String, sound: String) -> void:
	burst(fx, where + Vector3.UP * 1.5)
	Sfx.at(sound, where)
	if where.distance_to(player.position) < 30.0:
		shake(0.5)
	for r in racers:
		if r != by and r.position.distance_to(where) < reach:
			r.spin_out(by, what)

func special(r: Racer) -> void:
	match r.driver % 3:
		0:
			var n := 0
			flash(0.35 if r.is_player else 0.0)
			for p in range(r.place - 1, 0, -1):
				var o := at_place(p)
				if n < 3 and o.progress - r.progress < 65.0 and o.photo(r):
					n += 1
					if o.is_player:
						flash()
			if n == 0: # nobody ahead: catch whoever is on your tail
				for o in racers:
					if o != r and n < 1 and o.position.distance_to(r.position) < 25.0 and o.photo(r):
						n += 1
		1:
			burst("monkey_special", r.position + r.forward() * 3.0 + Vector3.UP * 0.5)
			for o in racers:
				if o != r and o.position.distance_to(r.position) < 17.0:
					o.spin_out(r, "soaked by")
			for i in 2:
				Thing.create(self, "puddle", r.s - 6.0 - i * 6.0, r.lat + (i * 2 - 1) * 4.0, r)
		2:
			Sfx.at("punch", r.position)
			for o in racers:
				var d := o.position - r.position
				if o != r and d.length() < 26.0 and d.normalized().dot(r.forward()) > 0.55 and o.spin_out(r, "knocked out by"):
					o.vel = r.forward() * 30.0
					burst("banana_special", o.position + Vector3.UP * 2)

func burst(fx: String, where: Vector3, size := 1.0) -> void:
	var n: Node3D = load("res://crew_karts/effects/%s.tscn" % fx).instantiate()
	n.position = where
	n.scale = Vector3.ONE * size
	add_child(n)
	for p: CPUParticles3D in n.find_children("*", "CPUParticles3D"):
		p.one_shot = true
		p.explosiveness = 0.95
		p.restart()
	get_tree().create_timer(2.5, false).timeout.connect(n.queue_free)

# --- what the player sees ----------------------------------------------------------------------

func say(text: String, color: Color) -> void:
	if hud:
		hud.shout(text, color)

func report(by: Racer, victim: Racer, what: String) -> void:
	if victim.is_player and what != "":
		say("%s %s" % [what.to_upper(), by.info.short.to_upper()] if by and by != victim else ("OOPS!" if by else what.to_upper()), UI.RED)
		if by and by != victim:
			hud.talk(by, "gloat")
	elif by and by.is_player:
		hud.talk(victim, "hit")
		say("GOT %s!" % victim.info.short.to_upper(), UI.MINT)
		by.add_meter(0.08)

func flash(strength := 1.0) -> void:
	if strength > 0.0:
		hud.flash(strength)

func shake(v: float) -> void:
	_shake = minf(1.2, _shake + v)

func _camera(dt: float) -> void:
	var p := player.position
	if not running and _time < INTRO:
		# three quick looks at the course, then settle behind the kart
		var shot := int(_time / 1.8)
		var u := fmod(_time, 1.8) / 1.8
		var from: Vector3
		var to: Vector3
		if shot == 0:
			var mid := track.length * track.views.x
			from = track.point(mid - 30 + u * 14, -9) + Vector3.UP * (17 - u * 3)
			to = track.point(mid + 34) + Vector3.UP * 2
		elif shot == 1:
			var mid2 := track.length * track.views.y
			from = track.point(mid2 + u * 16, 13) + Vector3.UP * 9
			to = track.point(mid2 + 44) + Vector3.UP * 3
		else:
			from = track.point(26 - u * 8, 6 - u * 9) + Vector3.UP * (4.0 + u)
			to = track.point(-14) + Vector3.UP * 2.5
		cam.look_at_from_position(from, to)
		if fmod(_time, 1.8) < dt * 1.5:
			cam.reset_physics_interpolation()
		return
	var v := player.speed()
	var back := 1.0
	if player.brain == null and Input.is_action_pressed("look_back") and running:
		back = -1.0
	if over:
		# a slow circle around the winner (or not)
		var a := player.yaw + PI * 0.8 + (_time - _done_time) * 0.45
		var spot := p + Vector3(sin(a) * 11.0, 4.2, cos(a) * 11.0)
		var here := track.locate(spot, player.s)
		spot.y = maxf(spot.y, track.surface(here.x, here.y) + 2.0)
		cam.look_at_from_position(cam.position.lerp(spot, 1.0 - exp(-4.0 * dt)), p + Vector3.UP * 2.2)
		cam.fov = lerpf(cam.fov, 58.0, 0.05)
		cam.h_offset = lerpf(cam.h_offset, 3.4 if hud._results and not Game.portrait else 0.0, 0.06) # make room for the table
		return
	# follow the direction of travel more than the nose, so drifts look sideways
	var aim := player.yaw
	if player.vel.length() > 8.0 and v > 0.0:
		aim = lerp_angle(aim, atan2(player.vel.x, player.vel.z), 0.45)
	_cam_yaw = lerp_angle(_cam_yaw, aim, 1.0 - exp(-7.5 * dt))
	_cam_up = lerpf(_cam_up, p.y, 1.0 - exp(-9.0 * dt))
	var f := Vector3(sin(_cam_yaw), 0, cos(_cam_yaw)) * back
	var dist := 11.0 + clampf(v / 46.0, 0.0, 1.4) * 1.6
	var eye := Vector3(p.x, _cam_up, p.z) - f * dist + Vector3.UP * 5.9
	_shake = maxf(0.0, _shake - dt * 2.4)
	if _shake > 0.0:
		eye += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * _shake * _shake * 0.5
	var goal := Vector3(p.x, lerpf(_cam_up, p.y, 0.5), p.z) + f * 7.0 + Vector3.UP * 1.9
	cam.look_at_from_position(eye, goal)
	if _time < INTRO + dt * 2.0 or back != signf(_last_back):
		cam.reset_physics_interpolation()
	_last_back = back
	cam.keep_aspect = Camera3D.KEEP_WIDTH if Game.portrait else Camera3D.KEEP_HEIGHT
	cam.fov = lerpf(cam.fov, 63.0 + clampf(v / 46.0, 0.0, 1.0) * 7.0 + (13.0 if player.boost_left > 0.0 else 0.0), 1.0 - exp(-6.0 * dt))

var _last_back := 1.0
