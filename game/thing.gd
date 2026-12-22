class_name Thing
extends Node3D
## Anything on the road that is not a kart: pick-ups, traps, things in flight.
## Lives in lap coordinates (s = metres along, lat = metres right), so nothing can leave the track.

const SIZE := {"item_box": 1.55, "daisy_coin": 2.2, "banana_peel": 1.25, "tear_balloon": 1.7, "boomerang_phone": 2.3, "homing_glove": 1.9,
	"stinky_sock": 1.5, "angry_duck": 2.1, "onion_bomb": 1.9}
const LIFE := {"banana_peel": 60.0, "tear_balloon": 0.9, "boomerang_phone": 2.4, "homing_glove": 6.0, "stinky_sock": 5.0, "angry_duck": 22.0,
	"puddle": 11.0, "lob": 1.9}

var race: Race
var kind := ""
var maker: Racer
var target: Racer
var s := 0.0
var lat := 0.0
var up := 0.0
var fly := 0.0 ## metres per second along the lap
var life := 0.0 ## 0 = stays
var age := 0.0
var gone := 0.0 ## a pick-up that is waiting to come back
var body: Node3D
var _spin := randf() * TAU
var _done: Array[Racer] = []
var _served := {} ## racer -> when this box works for them again

static func create(r: Race, what: String, at_s: float, at_lat: float, by: Racer = null, aim: Racer = null) -> Thing:
	var t := Thing.new()
	t.race = r
	t.kind = what
	t.s = fposmod(at_s, r.track.length)
	t.lat = clampf(at_lat, -r.track.half_width - 3.0, r.track.half_width + 3.0)
	t.maker = by
	t.target = aim
	t.life = LIFE.get(what, 0.0)
	r.add_child(t)
	r.things.append(t)
	t._dress()
	t._place()
	t.reset_physics_interpolation()
	return t

func good() -> bool:
	return kind == "item_box" or (kind == "daisy_coin" and gone <= 0.0)

func nasty() -> bool:
	return kind in ["banana_peel", "puddle", "snail", "lob"]

func _dress() -> void:
	match kind:
		"puddle":
			body = MeshInstance3D.new()
			body.mesh = load("res://crew_karts/effects/shapes/puddle.res")
			body.scale = Vector3.ONE * 2.4
			body.rotation.y = _spin
		"snail":
			body = load("res://crew_decor/landmarks/sneaker_snail.tscn").instantiate()
			body.scale = Vector3.ONE * 1.5
		"lob":
			body = Node3D.new()
			var m := StandardMaterial3D.new()
			m.albedo_color = Color("ff6a2b") if race.track.grip > 0.9 else Color("e9f6ff")
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			for i in 4:
				var b := MeshInstance3D.new()
				var ball := SphereMesh.new()
				ball.radius = randf_range(0.9, 1.6)
				ball.height = ball.radius * 2.0
				ball.radial_segments = 16
				ball.rings = 8
				b.mesh = ball
				b.material_override = m
				b.position = Vector3(randf_range(-0.8, 0.8), randf_range(0.4, 1.6), randf_range(-0.8, 0.8))
				body.add_child(b)
			_target_ring(5.0)
		_:
			body = load("res://crew_items/items/%s.tscn" % kind).instantiate()
			body.scale = Vector3.ONE * SIZE[kind]
	add_child(body)
	if kind in ["boomerang_phone", "homing_glove"]:
		body.play("Fly")
	elif kind == "stinky_sock":
		body.play("Throw")

func _target_ring(r: float) -> void:
	var ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.outer_radius = r
	tor.inner_radius = r - 0.5
	tor.rings = 32
	tor.ring_segments = 4
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("e8394a")
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.mesh = tor
	ring.material_override = m
	ring.scale.y = 0.25
	add_child(ring)

func _place() -> void:
	position = race.track.point(s, lat)
	position.y = race.track.surface(s, lat)
	body.position.y = up
	var f := race.track.forward_at(s)
	if kind == "snail":
		body.rotation.y = atan2(race.track.right_at(s).x, race.track.right_at(s).z) + (0.0 if cos(age * 0.55 + _spin) > 0.0 else PI)
	elif kind in ["item_box", "banana_peel"]:
		body.rotation.y = atan2(-f.x, -f.z) # look at whoever comes along
	elif kind == "daisy_coin":
		body.rotation.y = atan2(f.x, f.z)
	elif life > 0.0 and kind not in ["puddle", "lob"]:
		body.rotation.y = atan2(f.x, f.z) + (PI if fly < 0.0 else 0.0)

func tick(dt: float) -> void:
	age += dt
	if gone > 0.0:
		gone -= dt
		if gone <= 0.0:
			visible = true
			body.rest()
		# a box that a rival just opened still has something in it for you
		if kind != "item_box":
			return
	s = fposmod(s + fly * dt, race.track.length)
	match kind:
		"item_box":
			up = 0.5 + sin(age * 3.0 + _spin) * 0.2
			for r in race.racers:
				if age > _served.get(r, 0.0) and _near(r, 3.7):
					_served[r] = age + 2.0
					if gone <= 0.0:
						_take("Open", 1.1)
					Sfx.at("pop", position)
					race.burst("banana_boost", position + Vector3.UP * 2)
					if r.item == "" and r.rolling <= 0.0:
						r.rolling = 1.1
					elif r.is_player and r.item != "":
						race.hud.nudge()
					r.add_meter(0.07)
					break
		"daisy_coin":
			up = 0.1 + sin(age * 4.0 + s) * 0.12
			for r in race.racers:
				if _near(r, 2.7):
					_take("Collect", 7.0)
					r.coins = mini(10, r.coins + 1)
					r.add_meter(0.045)
					if r.is_player:
						Sfx.play("tier", 0.45, 1.0 + r.coins * 0.05)
					break
		"banana_peel":
			_trap(2.6, "slipped on a peel by")
		"puddle":
			_trap(3.4, "soaked by")
		"snail":
			lat = sin(age * 0.55 + _spin) * race.track.half_width * 0.75
			_trap(3.0, "bumped a snail", false)
		"homing_glove":
			up = 1.0 + sin(age * 14.0) * 0.2
			_chase(74.0, 16.0)
			for r in race.racers:
				if r != maker and _near(r, 3.3):
					race.burst("banana_special", position + Vector3.UP * 2)
					Sfx.at("punch", position)
					r.spin_out(maker, "punched by")
					life = 0.01
					break
		"stinky_sock":
			up = 2.0 + sin(minf(age * 2.0, PI)) * 3.0
			_chase(90.0, 34.0)
			if target and (_near(target, 4.0) or life - dt <= 0.0) and target.safe <= 0.0 and not target.finished:
				Sfx.at("squish", position)
				race.sock(target, maker)
				life = 0.01
		"boomerang_phone":
			# out, and back to the thrower
			up = 1.0
			if age < 1.15:
				fly = maker.speed() + 52.0
			elif maker:
				var back := race.apart(maker.s, s)
				fly = clampf(back * 4.0, -45.0, 60.0)
				lat = move_toward(lat, maker.lat, 14.0 * dt)
				if absf(back) < 4.0:
					life = 0.01
			for r in race.racers:
				if r != maker and r not in _done and _near(r, 4.2):
					_done.append(r)
					if r.photo(maker):
						body.play("Flash")
						Sfx.at("shutter", position)
						if r.is_player:
							race.flash()
		"tear_balloon":
			up = 1.0 + sin(minf(age / 0.9, 1.0) * PI) * 5.0
			for r in race.racers:
				if r != maker and age > 0.1 and _near(r, 3.0) and up < 4.5:
					life = 0.01
			if life - dt <= 0.0:
				race.blast(position, 5.5, maker, "splashed by", "monkey_special", "pop")
				create(race, "puddle", s, lat, maker)
		"angry_duck":
			# waddles all the way to first place. Used by the leader, it waits for company
			up = absf(sin(age * 11.0)) * 0.5
			var boom := life - dt <= 0.0
			if target:
				_chase(66.0, 15.0)
				boom = boom or _near(target, 4.5)
			elif age > 1.0:
				for r in race.racers:
					boom = boom or _near(r, 6.0)
			if boom:
				life = 0.01
				race.blast(position, 9.0, maker, "ducked by", "banana_special", "boom")
		"lob":
			up = 42.0 * (life / 1.9)
			body.rotation.x += dt * 5.0
			if life - dt <= 0.0:
				race.blast(position, 5.0, null, "hit by a volcano burp", "banana_special" if race.track.grip > 0.9 else "monkey_special", "boom")
	_place()
	if life > 0.0:
		life -= dt
		if life <= 0.0:
			race.things.erase(self)
			queue_free()

func _chase(cruise: float, closing: float) -> void:
	fly = cruise
	if target == null:
		return
	var gap := race.apart(target.s, s)
	if absf(gap) < 14.0:
		lat = move_toward(lat, target.lat, 0.45)
		fly = clampf(target.speed() + signf(gap) * closing, -20.0, 95.0)
	else:
		lat = move_toward(lat, 0.0, 0.1)

func _near(r: Racer, dist: float) -> bool:
	return absf(r.position.y - position.y) < (7.0 if kind == "item_box" else 4.0) and Vector2(r.position.x - position.x, r.position.z - position.z).length_squared() < dist * dist

func _take(clip: String, seconds: float) -> void:
	gone = seconds
	await body.play(clip)
	if kind == "item_box":
		body.rest() # boxes never leave the road
	elif gone > 0.0:
		visible = false

func _trap(dist: float, what: String, once := true) -> void:
	for r in race.racers:
		if (r == maker and age < 1.2) or not _near(r, dist) or r.air or r.finished:
			continue
		var shielded := r.shield > 0.0
		var hit := r.spin_out(maker, what)
		if once and (hit or shielded):
			life = 0.01
		return
