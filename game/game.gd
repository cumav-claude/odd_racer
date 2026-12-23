extends Node
## Autoload "Game": who races where, points, settings, saved records, scene changes.

const DRIVERS := [
	{"name": "Selfie Bird", "short": "Bird", "scene": "res://crew_karts/bird_kart.tscn", "paint": "", "color": Color("e8394a"), "top": 1.02, "accel": 0.92, "turn": 1.0,
		"special": "Photobomb", "about": "Freezes up to three rivals ahead in a black and white photo."},
	{"name": "Sad Monkey", "short": "Monkey", "scene": "res://crew_karts/monkey_kart.tscn", "paint": "", "color": Color("3fb8b0"), "top": 0.99, "accel": 1.0, "turn": 1.1,
		"special": "Meltdown", "about": "Cries so hard that everyone close by spins out. Leaves puddles."},
	{"name": "Boxer Banana", "short": "Banana", "scene": "res://crew_karts/banana_kart.tscn", "paint": "", "color": Color("ffb81f"), "top": 1.0, "accel": 1.12, "turn": 0.98,
		"special": "Knockout", "about": "Dashes forward and punches whoever is in the way."},
	{"name": "Night Bird", "short": "Night Bird", "scene": "res://crew_karts/bird_kart.tscn", "paint": "res://game/art/bird_alt.png", "color": Color("4fa3ff"), "top": 1.02, "accel": 0.92, "turn": 1.0,
		"special": "Photobomb", "about": "Freezes up to three rivals ahead in a black and white photo."},
	{"name": "Berry Monkey", "short": "Berry", "scene": "res://crew_karts/monkey_kart.tscn", "paint": "res://game/art/monkey_alt.png", "color": Color("ff7ab8"), "top": 0.99, "accel": 1.0, "turn": 1.1,
		"special": "Meltdown", "about": "Cries so hard that everyone close by spins out. Leaves puddles."},
	{"name": "Unripe Banana", "short": "Unripe", "scene": "res://crew_karts/banana_kart.tscn", "paint": "res://game/art/banana_alt.png", "color": Color("6cc24a"), "top": 1.0, "accel": 1.12, "turn": 0.98,
		"special": "Knockout", "about": "Dashes forward and punches whoever is in the way."},
]
const TRACKS := ["res://tracks/sock_meadow.tscn", "res://tracks/meltdown_volcano.tscn", "res://tracks/brain_freeze.tscn", "res://tracks/midnight_carnival.tscn"]
const GOLDS_PER_TRACK := 3
const LEVELS := [{"name": "Sleepy", "ai": 0.88}, {"name": "Grumpy", "ai": 0.95}, {"name": "Furious", "ai": 1.0}]
const POINTS := [10, 7, 5, 3, 2, 1]

enum Mode {CUP, SINGLE, TIME}

var mode := Mode.CUP
var driver := 0
var track := 0
var level := 1
var cup_points: Array[int] = [0, 0, 0, 0, 0, 0]
var cup_order: Array[int] = [] ## drivers in finishing order, shown on the podium after a cup
var show_podium := false
var autopilot := false ## the computer drives for you (used by the tests)
var records := {}
var trophies := {}
var golds := {} ## track -> numbers of the golden trophies already found
var gold_paint := false
signal layout_changed ## the screen turned, or a finger replaced the keyboard

var touch := false ## playing with thumbs
var lite := false ## phone graphics: fewer and nearer things, no real shadows
var portrait := false
var slim := 0 ## graphics savings, raised by itself on slow machines
var volume_music := 0.7
var volume_sound := 0.9

var _fade: ColorRect
var _busy := false

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	_bind()
	_load()
	# iPads call themselves Macs, but Macs have no touch screen
	touch = OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios") or (OS.has_feature("web_macos") and DisplayServer.is_touchscreen_available())
	lite = touch
	get_window().size_changed.connect(_fit_screen)
	_fit_screen()
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = Color("2b1d45")
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.modulate.a = 0.0
	layer.add_child(_fade)
	var l := UI.label("Lacing up...", 54)
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_fade.add_child(l)

## Phones get a smaller canvas, so everything on it is big enough for a finger.
func _fit_screen() -> void:
	var w := get_window()
	var size := Vector2(w.size)
	portrait = size.y > size.x * 1.05
	var short := 540 if touch else 720
	w.content_scale_size = Vector2i(short, int(short * 16.0 / 9.0)) if portrait else Vector2i(int(short * 16.0 / 9.0), short)
	sharpness()
	layout_changed.emit()

## Phones have far more pixels than they can fill with 3D sixty times a second.
func sharpness() -> void:
	var w := get_window()
	var scale := 1.0
	if lite:
		scale = clampf(600.0 / maxf(1.0, minf(w.size.x, w.size.y)), 0.3, 1.0)
	w.scaling_3d_scale = scale * [1.0, 1.0, 0.75, 0.6][slim]
	w.msaa_3d = Viewport.MSAA_DISABLED if lite or slim > 0 else Viewport.MSAA_2X
	w.mesh_lod_threshold = 5.0 if lite else 1.0

func _input(e: InputEvent) -> void:
	# whatever you use last decides which controls are shown
	var now := touch
	if e is InputEventScreenTouch:
		now = true
	elif (e is InputEventKey or e is InputEventJoypadButton) and e.pressed:
		now = false
	if now != touch:
		touch = now
		_fit_screen()

func _bind() -> void:
	var map := {
		"gas": [KEY_W, KEY_UP, JOY_BUTTON_A, JOY_AXIS_TRIGGER_RIGHT],
		"brake": [KEY_S, KEY_DOWN, JOY_BUTTON_B, JOY_AXIS_TRIGGER_LEFT],
		"left": [KEY_A, KEY_LEFT, JOY_BUTTON_DPAD_LEFT],
		"right": [KEY_D, KEY_RIGHT, JOY_BUTTON_DPAD_RIGHT],
		"drift": [KEY_SPACE, KEY_SHIFT, JOY_BUTTON_RIGHT_SHOULDER],
		"item": [KEY_E, KEY_ENTER, JOY_BUTTON_X],
		"special": [KEY_Q, KEY_CTRL, JOY_BUTTON_Y],
		"look_back": [KEY_R, JOY_BUTTON_LEFT_SHOULDER],
		"pause": [KEY_ESCAPE, KEY_P, JOY_BUTTON_START],
	}
	for a: String in map:
		InputMap.add_action(a, 0.25)
		for i in map[a].size():
			var code: int = map[a][i]
			var e: InputEvent
			if code >= 32 and not (a in ["gas", "brake"] and i == 3):
				e = InputEventKey.new()
				e.physical_keycode = code
			elif i == 3:
				e = InputEventJoypadMotion.new()
				e.axis = code
				e.axis_value = 1.0
			else:
				e = InputEventJoypadButton.new()
				e.button_index = code
			InputMap.action_add_event(a, e)
	for pair: Array in [["left", -1.0], ["right", 1.0]]:
		var m := InputEventJoypadMotion.new()
		m.axis = JOY_AXIS_LEFT_X
		m.axis_value = pair[1]
		InputMap.action_add_event(pair[0], m)

func goto(path: String) -> void:
	if _busy:
		return
	_busy = true
	var t := create_tween()
	t.tween_property(_fade, "modulate:a", 1.0, 0.25)
	await t.finished
	await get_tree().process_frame
	get_tree().paused = false
	get_tree().change_scene_to_file(path)
	for i in 14:
		await get_tree().process_frame
	t = create_tween()
	t.tween_property(_fade, "modulate:a", 0.0, 0.4)
	_busy = false

func track_key() -> String:
	return TRACKS[track].get_file().get_basename()

func gold_count() -> int:
	var n := 0
	for k: String in golds:
		n += golds[k].size()
	return n

func all_gold() -> bool:
	return gold_count() >= TRACKS.size() * GOLDS_PER_TRACK

func add_gold(number: int) -> void:
	if autopilot:
		return
	var have: Array = golds.get_or_add(track_key(), [])
	if number not in have:
		have.append(number)
		gold_paint = gold_paint or all_gold()
		_save()

## The kart texture for a driver. Golden for a person who found every trophy.
func paint_of(d: int, person: bool) -> String:
	if person and gold_paint and all_gold():
		return "res://game/art/%s_gold.png" % ["bird", "monkey", "banana"][d % 3]
	return DRIVERS[d].paint

func start_cup() -> void:
	mode = Mode.CUP
	track = 0
	cup_points.fill(0)
	goto("res://game/race.tscn")

## Called when a race is over. order = driver numbers, winner first.
func finish_race(order: Array[int], best_lap: float) -> bool:
	var key: String = TRACKS[track].get_file().get_basename()
	var record := false
	if best_lap > 0.0 and not autopilot and (not records.has(key) or best_lap < records[key]):
		records[key] = best_lap
		record = true
	if mode == Mode.CUP:
		for i in order.size():
			cup_points[order[i]] += POINTS[i]
		if track == TRACKS.size() - 1:
			cup_order = standings()
			var place := cup_order.find(driver)
			if place < 3 and not autopilot:
				trophies[str(level)] = mini(place, trophies.get(str(level), 9))
	_save()
	return record

func standings() -> Array[int]:
	var o: Array[int] = [0, 1, 2, 3, 4, 5]
	o.sort_custom(func(a: int, b: int) -> bool: return cup_points[a] > cup_points[b] or (cup_points[a] == cup_points[b] and a < b))
	return o

func next_race() -> void:
	if mode == Mode.CUP:
		if track < TRACKS.size() - 1:
			track += 1
			goto("res://game/race.tscn")
		else:
			show_podium = true
			goto("res://game/menu.tscn")
	else:
		goto("res://game/menu.tscn")

func set_volume(music: float, sound: float) -> void:
	volume_music = music
	volume_sound = sound
	Sfx.apply_volume()
	_save()

func _save() -> void:
	var c := ConfigFile.new()
	c.set_value("save", "records", records)
	c.set_value("save", "trophies", trophies)
	c.set_value("save", "golds", golds)
	c.set_value("save", "gold_paint", gold_paint)
	c.set_value("save", "music", volume_music)
	c.set_value("save", "sound", volume_sound)
	c.save("user://odd_racer.cfg")

func _load() -> void:
	var c := ConfigFile.new()
	if c.load("user://odd_racer.cfg") == OK:
		records = c.get_value("save", "records", {})
		trophies = c.get_value("save", "trophies", {})
		golds = c.get_value("save", "golds", {})
		gold_paint = c.get_value("save", "gold_paint", false)
		volume_music = c.get_value("save", "music", 0.7)
		volume_sound = c.get_value("save", "sound", 0.9)

static func time_text(t: float) -> String:
	return "%d:%05.2f" % [int(t / 60.0), fmod(t, 60.0)]
