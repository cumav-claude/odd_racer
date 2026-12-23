class_name Racer
extends Node3D
## One kart on the track: driving, drifting, boosting, getting hit. The looks come from CrewKart.
## Race calls tick() once per physics frame. The nose points along +Z.

const TOP := 46.0
const GRAVITY := 34.0
const TIERS := [0.75, 1.7, 2.9]
const TIER_BOOST := [0.0, 0.7, 1.3, 2.1]
const TIER_COLOR := [Color.TRANSPARENT, Color("4fc3ff"), Color("ffb52e"), Color("ff4fd0")]
const RADIUS := 2.3

var race: Race
var track: Track
var driver := 0
var info := {}
var is_player := false
var brain: Brain ## null = a person drives

# input
var gas := 0.0
var brake := 0.0
var steer := 0.0 ## 1 = left
var want_drift := false

# state
var vel := Vector3.ZERO
var yaw := 0.0
var vy := 0.0
var air := false
var air_time := 0.0
var s := 0.0
var lat := 0.0
var progress := 0.0
var lap := 0
var place := 1
var lap_times: Array[float] = []
var finished := false
var finish_time := 0.0
var top_scale := 1.0 ## the computer's level and catch-up

var drifting := 0 ## 1 = left, -1 = right
var charge := 0.0
var tier := 0
var boost_left := 0.0
var trick := false
var stunts := 0 ## how many in this jump
var _stunt_time := 1.0 ## 0 to 1
var _stunt_kind := 0
var _held := false
var _dust: CPUParticles3D
var _dust_time := 0.0
var _mark := 0
var _ribbon: Ribbon
var _blob: MeshInstance3D
var _flames: Array[MeshInstance3D] = []
var _flame := 0.0
var tape: Array[Transform3D] = [] ## the last seconds, for the replay
var draft := 0.0
var coins := 0
var meter := 0.0 ## special, 0 to 1
var item := ""
var rolling := 0.0 ## item roulette

var stun := 0.0
var frozen := 0.0
var safe := 0.0
var shield := 0.0
var slowed := 0.0
var slow_by := 1.0
var sock := 0.0 ## a sock on your screen
var rain := 0.0 ## onion tears
var wrong_way := 0.0
var special_busy := 0.0

var look: CrewKart
var _tilt := Node3D.new()
var _hop := 0.0
var _lean := 0.0
var _roll := 0.0
var _up := Vector3.UP
var _water: Node3D
var _sparks: Array[CPUParticles3D] = []
var _spark_mat: StandardMaterial3D
var _beanie: CrewProp
var _over: Sprite3D ## sticker above the kart: phone, onion...
var _cloud: Node3D
var _engine: AudioStreamPlayer
var _skid: AudioStreamPlayer
var _rough: AudioStreamPlayer
var _wall_wait := 0.0
var _shield_gone := 0.0

func setup(r: Race, number: int, start_s: float, start_lat: float) -> void:
	race = r
	track = r.track
	driver = number
	info = Game.DRIVERS[number]
	s = fposmod(start_s, track.length)
	lat = start_lat
	progress = start_s if start_s < 0.0 else start_s - track.length
	lap = -1
	var f := track.forward_at(s)
	yaw = atan2(f.x, f.z)
	position = track.point(s, lat)
	rotation.y = yaw
	add_child(_tilt)
	look = (load(info.scene) as PackedScene).instantiate()
	_tilt.add_child(look)
	var paint := Game.paint_of(driver, is_player)
	if paint != "":
		var tex: Texture2D = load(paint)
		for m in look._toon:
			var t: Texture2D = m.get_shader_parameter("tex")
			if t and t.resource_path.contains("kart_kart_paint"):
				m.set_shader_parameter("tex", tex)
	_water = look.find_child("TankWater", true, false)
	if _water:
		# the tank is the special meter, so the clips must leave it alone
		for clip in look.anim.get_animation_list():
			var a := look.anim.get_animation(clip)
			for i in range(a.get_track_count() - 1, -1, -1):
				if String(a.track_get_path(i)).contains("TankWater"):
					a.remove_track(i)
	look.special_hit.connect(_special_lands)
	_spark_mat = StandardMaterial3D.new()
	_spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for x: float in [-1.7, 1.7]:
		var p := CPUParticles3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.16
		ball.height = 0.32
		ball.radial_segments = 6
		ball.rings = 3
		ball.material = _spark_mat
		p.mesh = ball
		p.amount = 14
		p.lifetime = 0.35
		p.position = Vector3(x, 0.3, -2.0)
		p.direction = Vector3(0, 0.8, -1)
		p.spread = 35.0
		p.initial_velocity_min = 6.0
		p.initial_velocity_max = 11.0
		p.gravity = Vector3(0, -18, 0)
		p.emitting = false
		_tilt.add_child(p)
		_sparks.append(p)
	_dust = CPUParticles3D.new()
	var puff := SphereMesh.new()
	puff.radius = 0.5
	puff.height = 1.0
	puff.radial_segments = 8
	puff.rings = 4
	var pm := StandardMaterial3D.new()
	pm.albedo_color = track.ground_a.lightened(0.45)
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.material = pm
	_dust.mesh = puff
	_dust.amount = 14
	_dust.lifetime = 0.55
	_dust.position = Vector3(0, 0.3, -2.2)
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust.emission_box_extents = Vector3(1.8, 0.1, 0.4)
	_dust.direction = Vector3(0, 1, -0.6)
	_dust.spread = 30.0
	_dust.initial_velocity_min = 1.5
	_dust.initial_velocity_max = 4.0
	_dust.gravity = Vector3(0, 1.0, 0)
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 0.35))
	shrink.add_point(Vector2(0.3, 1))
	shrink.add_point(Vector2(1, 0))
	_dust.scale_amount_curve = shrink
	_dust.emitting = false
	add_child(_dust)
	if Game.lite:
		var disc := QuadMesh.new()
		disc.size = Vector2(5.2, 6.6)
		disc.orientation = PlaneMesh.FACE_Y
		_blob = MeshInstance3D.new()
		_blob.mesh = disc
		var bm := ShaderMaterial.new()
		bm.shader = preload("res://game/shaders/blob.gdshader")
		_blob.material_override = bm
		add_child(_blob)
	_ribbon = Ribbon.new()
	add_child(_ribbon)
	var fm := ShaderMaterial.new()
	fm.shader = preload("res://game/shaders/flame.gdshader")
	for spot: Node3D in look.boost_fx.get_children():
		var cone := CylinderMesh.new()
		cone.top_radius = 0.02
		cone.bottom_radius = 0.42
		cone.height = 2.4
		cone.cap_bottom = false
		cone.radial_segments = 12
		var fl := MeshInstance3D.new()
		fl.mesh = cone
		fl.material_override = fm
		fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# the tip points backwards
		fl.rotation.x = -PI / 2
		fl.position = spot.position
		fl.visible = false
		fl.set_meta("root", spot.position)
		look.add_child(fl)
		_flames.append(fl)
	_beanie = load("res://crew_items/items/beanie_shield.tscn").instantiate()
	_beanie.scale = Vector3.ONE * 3.3
	_beanie.position.y = 1.5
	_beanie.visible = false
	_tilt.add_child(_beanie)
	_over = Sprite3D.new()
	_over.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_over.pixel_size = 0.011
	_over.position.y = 6.2
	_over.visible = false
	add_child(_over)
	if is_player:
		_engine = Sfx.loop("engine")
		_skid = Sfx.loop("drift")
		_rough = Sfx.loop("offroad")
		for a: AudioStreamPlayer in [_engine, _skid, _rough]:
			add_child(a)

func forward() -> Vector3:
	return Vector3(sin(yaw), 0, cos(yaw))

func speed() -> float:
	return vel.dot(forward())

func top_speed() -> float:
	var t := TOP * float(info.top) * top_scale * (1.0 + coins * 0.006)
	if slowed > 0.0 and shield <= 0.0:
		t *= slow_by
	if boost_left > 0.0:
		return t * 1.36
	if absf(lat) > track.half_width + 0.5 and not air:
		t *= 0.55
	# downhill is quick, uphill is work
	t *= 1.0 - clampf(track.slope_at(s), -0.3, 0.3) * 0.45
	return t

func helpless() -> bool:
	return stun > 0.0 or frozen > 0.0

# --- driving ------------------------------------------------------------------------------

func tick(dt: float) -> void:
	for k: String in ["stun", "frozen", "safe", "shield", "slowed", "sock", "rain", "boost_left", "special_busy", "_wall_wait", "_shield_gone"]:
		set(k, maxf(0.0, get(k) - dt))
	if rolling > 0.0:
		rolling -= dt
		if rolling <= 0.0:
			item = race.pick_item(self)
			if is_player:
				Sfx.play("ready", 0.6)
	if race.running and not finished:
		add_meter(dt * (0.012 + 0.004 * (place - 1)))
	if brain:
		brain.think(dt)
	var ok := not helpless()
	var g := gas if ok else 0.0
	var b := brake if ok else 0.0
	var st := clampf(steer, -1.0, 1.0) if ok else 0.0
	var fw := forward()
	var f := vel.dot(fw)
	var side := vel - fw * f
	var grounded := not air or air_time < 0.1

	_drift(dt, st, f, ok, grounded)

	# speed
	var top := top_speed()
	if grounded:
		if boost_left > 0.0 and ok:
			f = move_toward(f, top, 75.0 * dt)
		elif g > 0.0 and f < top:
			f += (30.0 * float(info.accel) * (1.0 - f / top) + 4.0) * g * dt
		elif f > top:
			f = move_toward(f, top, 30.0 * dt)
		elif g <= 0.0:
			f = move_toward(f, 0.0, (9.0 if ok else 28.0) * dt)
		if b > 0.0 and boost_left <= 0.0:
			f = move_toward(f, -13.0, (60.0 if f > 0.0 else 22.0) * b * dt)
	if frozen > 0.0:
		f = move_toward(f, 0.0, 90.0 * dt)

	# turning
	var turn := 0.0
	if drifting != 0:
		turn = drifting * (1.12 + 0.78 * st * drifting)
	else:
		turn = st * 1.95 * float(info.turn) * clampf(absf(f) / 11.0, 0.0, 1.0) * (1.0 - 0.3 * clampf(absf(f) / TOP, 0.0, 1.0)) * (1.0 if f >= -0.5 else -1.0)
	if not grounded:
		turn *= 0.45
	yaw += turn * dt

	# grip: the sideways part of the speed melts away
	var hold := (3.4 if drifting != 0 else 9.0) * lerpf(1.0, track.grip, 0.75)
	if not grounded:
		hold = 0.6
	side *= exp(-hold * dt)
	vel = fw * f + side
	vel.y = 0.0

	# move, and see where on the lap that is
	var before := s
	position += vel * dt
	var at := track.locate(position, s)
	s = at.x
	lat = at.y
	_walls()
	var ds := wrapf(s - before, -track.length * 0.5, track.length * 0.5)
	progress += ds
	wrong_way = wrong_way + dt if ds < -0.04 and f > 4.0 else 0.0

	_height(dt, ok)
	if track.on_pad(s, lat) and not air:
		if boost_left < 0.5:
			Sfx.at("boost", position, 0.8)
			track.react(track.pads, position, "Boost")
		boost(0.9)
	_slipstream(dt, f)
	_show(dt, st, f, turn)

func _drift(dt: float, st: float, f: float, ok: bool, grounded: bool) -> void:
	if drifting == 0:
		if want_drift and ok and grounded and absf(st) > 0.3 and f > 17.0:
			drifting = int(signf(st))
			charge = 0.0
			tier = 0
			_hop = 0.24
			look.drift(true)
			if is_player:
				Sfx.play("hop", 0.5)
		elif want_drift and not _held and air and air_time > 0.08 and ok and _stunt_time >= 0.75:
			# stunts in the air pay out on landing. Steer for a roll, brake or nothing for a flip
			trick = true
			stunts += 1
			_stunt_time = 0.0
			_stunt_kind = 0 if absf(st) < 0.3 else (1 if st > 0.0 else 2)
			_hop = 0.0
			Sfx.at("throw", position, 0.5)
	else:
		if grounded:
			_skid_marks()
			charge += dt * (0.85 + 0.45 * maxf(0.0, st * drifting))
			add_meter(dt * 0.045)
		var t := 0
		for x: float in TIERS:
			if charge > x:
				t += 1
		if t != tier:
			tier = t
			_spark_mat.albedo_color = TIER_COLOR[t]
			if is_player:
				Sfx.play("tier", 0.7, 0.9 + t * 0.15)
		if not want_drift or not ok or f < 12.0:
			if ok and not want_drift and tier > 0:
				boost(TIER_BOOST[tier])
				Sfx.at("boost", position, 0.6 + tier * 0.12)
				if is_player and tier == 3:
					race.say("SUPER DRIFT!", TIER_COLOR[3])
			end_drift()

func _skid_marks() -> void:
	_mark = (_mark + 1) % 2
	if _mark == 0:
		var side := Vector3(cos(yaw), 0, -sin(yaw))
		for x: float in [-1.7, 1.7]:
			race.skid(position + side * x - forward() * 1.8, vel, _up)

func end_drift() -> void:
	drifting = 0
	charge = 0.0
	tier = 0
	look.drift(false)

func _walls() -> void:
	var edge := track.wall_at(s) - RADIUS * 0.6
	if absf(lat) <= edge:
		return
	var out := track.right_at(s) * signf(lat)
	out.y = 0.0
	out = out.normalized()
	position -= out * (absf(lat) - edge)
	lat = signf(lat) * edge
	var push := vel.dot(out)
	if push > 0.0:
		vel -= out * push * 1.45
		vel *= 1.0 - clampf(push / 60.0, 0.0, 0.5)
		# nudge the nose back along the track so nobody gets stuck
		var along := track.forward_at(s)
		if forward().dot(along) > -0.2:
			yaw = lerp_angle(yaw, atan2(along.x, along.z), 0.18)
		if push > 5.0 and _wall_wait <= 0.0:
			_wall_wait = 0.4
			Sfx.at("squish", position, clampf(push / 18.0, 0.3, 1.0))
			track.squish_near(s, signf(lat))
			if is_player:
				race.shake(push * 0.02)

func _height(dt: float, ok: bool) -> void:
	var floor_y := track.surface(s, lat)
	if air:
		air_time += dt
		vy -= GRAVITY * dt
		position.y += vy * dt
		if position.y <= floor_y:
			position.y = floor_y
			air = false
			if air_time > 0.35:
				Sfx.at("bump", position, 0.5)
				look.scale = Vector3(1.12, 0.8, 1.12)
				_dust_time = 0.25
				if trick and ok:
					boost(0.6 + 0.5 * stunts)
					add_meter(0.06 * stunts)
					Sfx.at("boost", position, 0.7)
					if is_player:
						race.say(["STYLISH!", "DOUBLE STUNT!", "TRIPLE! SOCKS OFF!", "TOO MUCH! WOW!"][mini(stunts, 4) - 1], UI.YELLOW)
			trick = false
			stunts = 0
			_stunt_time = 1.0
			air_time = 0.0
			vy = 0.0
	else:
		var flying := position.y + vy * dt - 0.5 * GRAVITY * dt * dt
		if flying > floor_y + 0.22 and vel.length() > 18.0:
			air = true
			air_time = 0.0
			track.react(track.ramp_nodes, position, "Wobble")
			vy = clampf(vy, -4.0, 17.0)
			if track.off_ramp(s, lat):
				vy += 5.5
			position.y = flying
		else:
			vy = clampf((floor_y - position.y) / dt, -17.0, 17.0)
			position.y = floor_y

func _slipstream(dt: float, f: float) -> void:
	var tow := false
	if f > 28.0 and boost_left <= 0.0 and not helpless():
		for r: Racer in race.racers:
			if r != self and r.vel.length() > 24.0:
				var d := r.position - position
				var ahead := d.dot(forward())
				if ahead > 4.0 and ahead < 17.0 and absf(d.dot(Vector3(cos(yaw), 0, -sin(yaw)))) < 2.6:
					tow = true
	draft = draft + dt if tow else maxf(0.0, draft - dt * 2.0)
	if draft > 1.1:
		draft = 0.0
		boost(0.8)
		if is_player:
			race.say("SLIPSTREAM!", Color.WHITE)
			Sfx.play("boost", 0.6)

func boost(seconds: float) -> void:
	boost_left = maxf(boost_left, seconds)

func add_meter(v: float) -> void:
	if not is_player:
		v *= 0.6 # five rivals with a special each is plenty
	var was := meter
	meter = clampf(meter + v, 0.0, 1.0)
	if is_player and was < 1.0 and meter >= 1.0 and not finished:
		Sfx.play("ready", 0.8)

# --- things that happen to you ---------------------------------------------------------------

## Returns false if the kart was protected.
func spin_out(by: Racer, what: String) -> bool:
	if safe > 0.0 or helpless() or finished:
		return false
	if shield > 0.0:
		_pop_shield()
		return false
	stun = 1.25
	safe = 7.0 if is_player else 5.0
	vel *= 0.25
	boost_left = 0.0
	end_drift()
	_lose_coins()
	look.hit()
	Sfx.at("spin", position, 0.8)
	add_meter(0.08)
	race.report(by, self, what)
	return true

func photo(by: Racer) -> bool:
	if safe > 0.0 or helpless() or finished:
		return false
	if shield > 0.0:
		_pop_shield()
		return false
	frozen = 1.7
	safe = 5.0
	boost_left = 0.0
	end_drift()
	_lose_coins()
	look.freeze_photo(1.7)
	race.report(by, self, "photobombed")
	return true

func put_on_beanie() -> void:
	shield = 9.0
	_beanie.play("PopOn")

func _pop_shield() -> void:
	shield = 0.0
	safe = 1.0
	_shield_gone = 0.6
	_beanie.play("Hit")
	Sfx.at("squish", position)

func slow(seconds: float, factor: float) -> void:
	if shield > 0.0 or finished:
		return
	slowed = maxf(slowed, seconds)
	slow_by = factor

func _lose_coins() -> void:
	coins = maxi(0, coins - 3)
	if is_player:
		race.shake(0.9)

func use_special() -> void:
	if meter < 1.0 or helpless() or special_busy > 0.0 or finished or not race.running:
		return
	meter = 0.0
	special_busy = 2.6
	look.special()
	Sfx.at(["shutter", "cry", "throw"][driver % 3], position)
	if driver % 3 == 2:
		boost(1.6)
	else:
		boost(0.5)

func _special_lands() -> void:
	if not helpless():
		race.special(self)

func use_item() -> void:
	if item == "" or helpless() or finished or not race.running:
		return
	var i := item
	item = ""
	race.use_item(self, i)

func cross_line() -> void:
	finished = true
	brain = Brain.new(self)
	item = ""
	shield = 0.0
	slowed = 0.0
	want_drift = false
	end_drift()

func celebrate() -> void:
	look.win()
	look._busy = true # so the end of a boost does not cut the party short

# --- looks ----------------------------------------------------------------------------------

func _show(dt: float, st: float, f: float, turn: float) -> void:
	var fw := forward()
	var a := track.surface(s + 2.0, lat)
	var b := track.surface(s - 2.0, lat)
	var slope := (a - b) / 4.0 * signf(track.forward_at(s).dot(fw) + 0.001)
	if air:
		slope = clampf(vy / 45.0, -0.35, 0.35)
	var across := 0.0 if air else clampf((track.surface(s, lat + 1.5) - track.surface(s, lat - 1.5)) / 3.0, -0.3, 0.3)
	_up = _up.lerp((Vector3.UP - fw * slope - track.right_at(s) * across).normalized(), 1.0 - exp(-12.0 * dt)).normalized()
	var x := _up.cross(fw).normalized()
	basis = Basis(x, _up, x.cross(_up).normalized())
	_hop = maxf(0.0, _hop - dt)
	_tilt.position.y = sin(_hop / 0.24 * PI) * 0.7
	_lean = lerpf(_lean, drifting * 0.42 + st * 0.06, 1.0 - exp(-9.0 * dt))
	_held = want_drift
	_stunt_time = minf(1.0, _stunt_time + dt / 0.42)
	var whirl := smoothstep(0.0, 1.0, _stunt_time) * TAU if _stunt_time < 1.0 else 0.0
	_roll = lerpf(_roll, -turn * 0.05 * clampf(f / TOP, 0, 1), 0.2)
	_tilt.rotation = Vector3(-whirl if _stunt_kind == 0 else 0.0, _lean, _roll + (whirl * (1.0 if _stunt_kind == 2 else -1.0) if _stunt_kind > 0 else 0.0))
	_tilt.position.y += sin(whirl * 0.5) * 1.6
	_dust_time = maxf(0.0, _dust_time - dt)
	_dust.emitting = not air and (_dust_time > 0.0 or (absf(lat) > track.half_width and f > 8.0) or (drifting != 0 and tier == 0))
	look.scale = look.scale.lerp(Vector3.ONE, 1.0 - exp(-9.0 * dt))
	if not finished or not race.over:
		if frozen <= 0.0:
			look.drive(st if drifting == 0 else float(drifting), absf(f) / TOP)
	if boost_left > 0.05 and not look._boosting and not helpless():
		look.boost(boost_left)
	for p in _sparks:
		p.emitting = tier > 0
	if _blob:
		var gap := position.y - track.surface(s, lat)
		_blob.position.y = 0.09 - gap
		_blob.scale = Vector3.ONE * clampf(1.0 - gap * 0.07, 0.4, 1.0)
	_flame = move_toward(_flame, 1.0 if boost_left > 0.0 else 0.0, dt * 6.0)
	for fl in _flames:
		fl.visible = _flame > 0.02
		var long := _flame * randf_range(0.8, 1.15)
		fl.scale = Vector3(_flame, maxf(long, 0.01), _flame)
		fl.position = fl.get_meta("root") + Vector3(0, 0, -1.2 * long)
	var streak := 0.0 if air else (1.0 if boost_left > 0.0 else (0.45 + 0.2 * tier if tier > 0 else 0.0))
	var side_v := Vector3(cos(yaw + _lean), 0, -sin(yaw + _lean)) * 1.7
	var rear := position - Vector3(sin(yaw + _lean), 0, cos(yaw + _lean)) * 2.0
	_ribbon.push(rear + side_v, rear - side_v, TIER_COLOR[tier] if tier > 0 else Color("ff8a2b"), streak)
	tape.append(_tilt.global_transform)
	if tape.size() > 210:
		tape.pop_front()
	_beanie.visible = _shield_gone > 0.0 or (shield > 0.0 and (shield > 1.5 or fmod(shield, 0.25) > 0.1))
	if _water:
		_water.scale.y = lerpf(_water.scale.y, maxf(0.05, meter), 0.1)
	var tag := "" if is_player else ("stinky_sock" if sock > 0.0 else ("onion_bomb" if rain > 0.0 else ""))
	_over.visible = tag != ""
	if tag != "":
		_over.texture = load("res://crew_items/icons/%s.png" % tag)
		_over.position.y = 6.2 + sin(Time.get_ticks_msec() * 0.008) * 0.25
	if rain > 0.0 and _cloud == null:
		_cloud = load("res://crew_decor/landmarks/crying_cloud.tscn").instantiate()
		_cloud.position.y = 10.5
		_cloud.scale = Vector3.ONE * 0.9
		add_child(_cloud)
	elif rain <= 0.0 and _cloud:
		_cloud.queue_free()
		_cloud = null
	if is_player:
		var hum := clampf(absf(f) / TOP, 0.0, 1.5)
		_engine.pitch_scale = lerpf(_engine.pitch_scale, 0.75 + hum * 1.25 + (0.25 if air else 0.0), 0.15)
		_engine.volume_db = linear_to_db(0.16 + 0.1 * hum)
		_skid.volume_db = linear_to_db(0.22 if drifting != 0 and not air else 0.0001)
		_skid.pitch_scale = 0.9 + tier * 0.12
		_rough.volume_db = linear_to_db(0.4 * hum if absf(lat) > track.half_width and not air else 0.0001)
