class_name Thing
extends Node3D
## Anything on the road that is not a kart: pick-ups, traps, things in flight.
## Lives in lap coordinates (s = metres along, lat = metres right), so nothing can leave the track.

const SIZE := {"item_box": 1.55, "daisy_coin": 2.2, "banana_peel": 1.25, "tear_balloon": 1.7, "boomerang_phone": 2.3, "homing_glove": 1.9,
	"stinky_sock": 1.5, "angry_duck": 2.1, "onion_bomb": 1.9}
const SMASH := {"cone": "track/grumpy_cone", "tyres": "track/tyre_stack", "carton": "scenery/giant_shoebox"}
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
var fling := Vector3.ZERO ## a smashed thing on its way to the clouds
var side := 1.0
var height := 0.0
var _arm: MeshInstance3D
var _pivot: Node3D
var _done: Array[Racer] = []
var _nap := 0
var _slept := 0.0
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
	return kind in ["banana_peel", "puddle", "snail", "lob", "roller"] or (kind == "puncher" and absf(lat) < 12.0)

func _dress() -> void:
	match kind:
		"puddle":
			body = MeshInstance3D.new()
			body.mesh = load("res://crew_karts/effects/shapes/puddle.res")
			body.scale = Vector3.ONE * 2.4
			body.rotation.y = _spin
		"cone", "tyres", "carton":
			body = load("res://crew_items/%s.tscn" % SMASH[kind]).instantiate()
			body.scale = Vector3.ONE * {"cone": 1.7, "tyres": 1.4, "carton": 0.8}[kind]
			body.rotation.y = _spin
		"gold":
			body = load("res://crew_items/track/trophy.tscn").instantiate()
			body.scale = Vector3.ONE * 1.1
		"hoop":
			body = Node3D.new()
			for ring: Array in [[4.7, 4.0, Color("ffcf4d")], [4.0, 3.7, Color("ff4fd0")]]:
				var tor := TorusMesh.new()
				tor.outer_radius = ring[0]
				tor.inner_radius = ring[1]
				tor.rings = 28
				tor.ring_segments = 8
				var m := race.track._mesh(tor, race.track._toon(ring[2], 0.14), Vector3.ZERO, body)
				m.rotation.x = PI / 2
		"puncher":
			body = load("res://crew_items/items/homing_glove.tscn").instantiate()
			body.scale = Vector3.ONE * 3.4
			var rod := CylinderMesh.new()
			rod.top_radius = 0.55
			rod.bottom_radius = 0.55
			rod.height = 1.0
			_arm = race.track._mesh(rod, race.track._toon(Color("fff6df"), 0.15), Vector3.ZERO, self)
			_arm.rotation.z = PI / 2
		"roller":
			body = Node3D.new()
			_pivot = Node3D.new()
			body.add_child(_pivot)
			match race.track.roller:
				"onion":
					var o: Node3D = load("res://crew_items/items/onion_bomb.tscn").instantiate()
					o.scale = Vector3.ONE * 3.4
					o.position.y = -3.0
					_pivot.add_child(o)
				"coin":
					var c: Node3D = load("res://crew_items/items/daisy_coin.tscn").instantiate()
					c.scale = Vector3.ONE * 6.4
					c.position.y = -5.0
					c.rotation.y = 0.0
					body.rotation.y = PI / 2
					_pivot.add_child(c)
				_:
					race.track._mesh(race.track._ball(3.2), race.track._toon(Color("f4fbff"), 0.25), Vector3.ZERO, _pivot)
					for k in 5:
						race.track._mesh(race.track._ball(0.8), race.track._toon(Color("c9defa"), 0.0), Vector3(sin(k * 1.3), sin(k * 2.1 + 1.0), cos(k * 1.7)).normalized() * 2.7, _pivot)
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
	for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		mi.visibility_range_end = 120.0 if SMASH.has(kind) else 230.0
	if kind in ["boomerang_phone", "homing_glove", "puncher"]:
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
	body.position.y = up + height
	var f := race.track.forward_at(s)
	if kind == "snail":
		body.rotation.y = atan2(race.track.right_at(s).x, race.track.right_at(s).z) + (0.0 if cos(age * 0.55 + _spin) > 0.0 else PI)
	elif kind in ["item_box", "banana_peel"]:
		body.rotation.y = atan2(-f.x, -f.z) # look at whoever comes along
	elif kind == "puncher":
		var into := race.track.right_at(s) * -side
		body.rotation.y = atan2(into.x, into.z)
		var reach := absf(side * (race.track.wall_at(s) + 8.0) - lat)
		_arm.position = race.track.right_at(s) * side * reach * 0.5 + Vector3.UP * (up + 2.0)
		_arm.scale.y = maxf(reach, 0.1)
		_arm.rotation = Vector3(0, atan2(into.x, into.z) + PI / 2, PI / 2)
	elif kind in ["gold", "hoop"]:
		body.rotation.y = atan2(-f.x, -f.z)
	elif kind == "roller":
		body.rotation.y = atan2(f.x, f.z) + (PI / 2 if race.track.roller == "coin" else 0.0)
	elif kind == "daisy_coin":
		body.rotation.y = atan2(f.x, f.z)
	elif life > 0.0 and kind not in ["puddle", "lob"]:
		body.rotation.y = atan2(f.x, f.z) + (PI if fly < 0.0 else 0.0)

func tick(dt: float) -> void:
	# things that stand still doze until somebody comes near
	if _nap > 0:
		_nap -= 1
		_slept += dt
		return
	dt += _slept
	_slept = 0.0
	if fling == Vector3.ZERO and (SMASH.has(kind) or kind in ["item_box", "daisy_coin", "gold", "hoop", "puddle", "banana_peel"]):
		var close := INF
		for r in race.racers:
			close = minf(close, absf(race.apart(r.s, s)))
		_nap = clampi(int((close - 12.0) / 1.6), 0, 10)
	age += dt
	if fling != Vector3.ZERO:
		fling.y -= 30.0 * dt
		position += fling * dt
		body.rotation += Vector3(7.0, 5.0, 3.0) * dt
		if fling.y < -45.0:
			fling = Vector3.ZERO
			visible = false
			gone = 9.0
			body.rotation = Vector3(0, _spin, 0)
		return
	if gone > 0.0:
		gone -= dt
		if gone <= 0.0:
			visible = true
			body.rest()
			_place()
			reset_physics_interpolation()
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
		"cone", "tyres", "carton":
			for r in race.racers:
				if _near(r, 3.0) and r.vel.length() > 9.0:
					fling = r.vel * randf_range(0.75, 1.05) + Vector3(randf_range(-9, 9), randf_range(13, 21), randf_range(-9, 9))
					Sfx.at("squish" if kind == "tyres" else "bump", position, 0.7)
					r.add_meter(0.02)
					if r.is_player:
						race.smashed(self)
					return
			return # nothing else to do, and it does not move
		"gold":
			up = sin(age * 2.5) * 0.3
			if _near(race.player, 3.9) and not race.player.finished:
				race.found_gold(self)
				life = 0.01
		"hoop":
			body.scale = Vector3.ONE * (1.0 + 0.04 * sin(age * 5.0))
			for r in race.racers:
				if age > _served.get(r, 0.0) and absf(race.apart(r.s, s)) < 2.0 and absf(r.lat - lat) < 4.6 and absf(r.position.y + 1.5 - position.y - height) < 5.0:
					_served[r] = age + 3.0
					r.boost(1.4)
					r.add_meter(0.1)
					Sfx.at("shield", position)
					race.burst("bird_boost", position + Vector3.UP * height, 1.5)
					if r.is_player:
						race.say("THROUGH THE HOOP!", UI.YELLOW)
		"puncher":
			# wobbles as a warning, then pow
			var t := fmod(age + _spin, 3.6)
			var out := race.track.wall_at(s) + 4.5
			var want := out + sin(age * 30.0) * 0.25 * float(t > 1.9)
			if t > 2.5:
				want = lerpf(out, 0.5, smoothstep(2.5, 2.68, t) - smoothstep(3.05, 3.6, t))
			lat = side * want
			if t > 2.5 and t < 3.2:
				for r in race.racers:
					if _near(r, 4.4) and r.spin_out(null, "punched by a wall"):
						r.vel = race.track.right_at(s) * -side * 24.0 + race.track.forward_at(s) * 10.0
						race.burst("banana_special", position + Vector3.UP * 2)
						Sfx.at("punch", position)
		"roller":
			height = 3.2
			lat = clampf(lat + sin(age * 1.1 + _spin) * 5.0 * dt, -8.5, 8.5)
			if race.track.roller == "coin":
				_pivot.rotation.z += dt * 5.0
			else:
				_pivot.rotation.x -= dt * 5.0
			_trap(4.0, "flattened by a giant " + {"onion": "onion", "snow": "snowball", "coin": "coin"}[race.track.roller], false)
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
	return absf(r.position.y - position.y - (height if kind == "gold" else 0.0)) < (7.0 if kind == "item_box" else 4.0) and Vector2(r.position.x - position.x, r.position.z - position.z).length_squared() < dist * dist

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
