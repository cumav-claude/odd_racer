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

func _physics_process(dt: float) -> void:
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
	else:
		for r in racers:
			r.look.idle()
	for t: Thing in things.duplicate():
		t.tick(dt)
	_camera(dt)

func _steer_player(dt: float) -> void:
	var g := Input.get_action_strength("gas")
	if hud and hud.touch and hud.touch.visible:
		g = 1.0 if Input.get_action_strength("brake") == 0.0 else 0.0
	_gas_held = _gas_held + dt if g > 0.0 else 0.0
	if player.brain:
		return
	player.gas = g
	player.brake = Input.get_action_strength("brake")
	player.steer = Input.get_axis("right", "left")
	player.want_drift = Input.is_action_pressed("drift")

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("pause") and not over:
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
		if player.brain == null and _gas_held > 0.05 and (_gas_held < 1.0 or hud.touch.visible):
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
	Sfx.play("lap", 0.8)
	_ranks_now()
	if player.place <= 3:
		player.celebrate()
		burst("banana_special", player.position + Vector3.UP * 3)
	await get_tree().create_timer(3.2, false).timeout
	# whoever is still driving keeps the place they have now
	var order: Array[int] = []
	for r in _order:
		order.append(r.driver)
	var best := INF
	for x in player.lap_times:
		best = minf(best, x)
	var record := Game.finish_race(order, best)
	hud.results(_order, best, record)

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
	elif by and by.is_player:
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
	cam.fov = lerpf(cam.fov, 63.0 + clampf(v / 46.0, 0.0, 1.0) * 7.0 + (13.0 if player.boost_left > 0.0 else 0.0), 1.0 - exp(-6.0 * dt))

var _last_back := 1.0
