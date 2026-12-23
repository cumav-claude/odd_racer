class_name Brain
extends RefCounted
## A computer driver. It only presses the same buttons a person has.

var me: Racer
var taste := randf_range(-1.0, 1.0) ## everyone likes a slightly different line
var wait := randf_range(1.0, 3.0)
var nerve := randf_range(0.0, 1.0)
var _drift_time := 0.0
var _stuck := 0.0

func _init(r: Racer) -> void:
	me = r

func think(dt: float) -> void:
	var t := me.track
	var v := maxf(me.speed(), 0.0)
	var look := 9.0 + v * 0.42
	var bend := 0.0
	for i in 4:
		bend += t.curve_at(me.s + v * (0.25 + i * 0.22)) / 4.0
	# inside of the bend; + bend = left = negative side
	var want := -signf(bend) * clampf(absf(bend) * 55.0, 0.0, 1.0) * 6.0 + taste * 3.2
	want = _aim_for_things(want)
	want = clampf(want, -8.5, 8.5)
	want = clampf(want, me.lat - 7.0, me.lat + 7.0)
	var goal := t.point(me.s + look, want)
	var d := goal - me.position
	var err := angle_difference(me.yaw, atan2(d.x, d.z))
	me.steer = clampf(err * 2.7, -1.0, 1.0)
	me.gas = 1.0
	me.brake = 0.0
	if absf(err) > 1.0 and v > 16.0:
		me.gas = 0.0
		me.brake = 0.6
	if me.finished:
		me.gas = 0.45
		me.want_drift = false
		return
	# drift through real corners, let go when they open up
	if me.drifting == 0:
		_drift_time = 0.0
		me.want_drift = absf(bend) > 1.0 / 58.0 and v > 26.0 and absf(err) > 0.12 and signf(err) == signf(bend)
		if me.air and me.air_time > 0.15 and nerve > 0.35:
			me.want_drift = me._stunt_time >= 0.8 and not me._held
	else:
		_drift_time += dt
		me.want_drift = _drift_time < 3.4 and err * me.drifting > -0.22 and (absf(bend) > 1.0 / 95.0 or err * me.drifting > 0.1)
	# never sit against a wall
	_stuck = _stuck + dt if v < 4.0 and me.race.running and not me.helpless() else 0.0
	if _stuck > 1.2:
		me.gas = 0.0
		me.brake = 1.0
		me.steer = -me.steer
		if _stuck > 2.2:
			_stuck = 0.0
	_use_things(dt)

func _aim_for_things(want: float) -> float:
	for h: Thing in me.race.things:
		var ds := wrapf(h.s - me.s, -me.track.length * 0.5, me.track.length * 0.5)
		if ds < 3.0 or ds > 42.0:
			continue
		if h.good():
			if absf(h.lat - me.lat) < 6.5 and (h.kind != "item_box" or (me.item == "" and me.rolling <= 0.0)):
				return h.lat
		elif h.nasty() and absf(h.lat - want) < 3.8 and nerve > 0.15:
			return h.lat + (4.6 if want >= h.lat else -4.6)
	return want

func _use_things(dt: float) -> void:
	wait -= dt
	if wait > 0.0 or not me.race.running:
		return
	var race := me.race
	if me.meter >= 1.0:
		var gap := race.gap_ahead(me)
		var ok := false
		match me.driver % 3:
			0: ok = gap < 55.0
			1: ok = race.crowd(me, 17.0) >= 1
			2: ok = gap < 24.0
		if ok or (me.place == 1 and me.driver % 3 == 1):
			me.use_special()
			wait = randf_range(3.0, 6.0)
			return
	if me.item != "":
		var go := true
		match me.item:
			"banana_peel": go = race.gap_behind(me) < 28.0 or randf() < 0.004
			"party_horn", "onion_bomb": go = race.crowd(me, 15.0) >= 1
			"stinky_sock": go = me.place > 1
			"rocket_sneaker": go = absf(me.track.curve_at(me.s + 30.0)) < 1.0 / 80.0
			"tear_balloon", "boomerang_phone": go = race.gap_ahead(me) < 45.0
		if go:
			me.use_item()
			wait = randf_range(4.0, 9.0)
