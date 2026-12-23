class_name TouchPad
extends Control
## Buttons for phones and tablets. The kart accelerates by itself; steer with the left thumb.

var hud: Hud
var _steer_id := -1
var _from := Vector2.ZERO
var _thumb := Vector2.ZERO
var _holds := {} ## finger -> action

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _buttons() -> Dictionary:
	var s := size
	if Game.portrait:
		return {
			"drift": [Vector2(s.x - 92, s.y - 215), 74.0, "DRIFT", UI.YELLOW],
			"item": [Vector2(s.x - 222, s.y - 118), 56.0, "ITEM", UI.MINT],
			"special": [Vector2(s.x - 78, s.y - 74), 56.0, "SPECIAL", Color("ff9aa5")],
			"brake": [Vector2(s.x - 226, s.y - 246), 38.0, "STOP", UI.PAPER],
			"pause": [Vector2(s.x - 42, 172), 28.0, "II", UI.PAPER],
		}
	return {
		"drift": [Vector2(s.x - 100, s.y - 205), 76.0, "DRIFT", UI.YELLOW],
		"item": [Vector2(s.x - 232, s.y - 120), 58.0, "ITEM", UI.MINT],
		"special": [Vector2(s.x - 86, s.y - 70), 56.0, "SPECIAL", Color("ff9aa5")],
		"brake": [Vector2(s.x - 236, s.y - 240), 38.0, "STOP", UI.PAPER],
		"pause": [Vector2(s.x - 232, 40), 28.0, "II", UI.PAPER],
	}

## Where the steering ring rests until a thumb lands.
func _home() -> Vector2:
	return Vector2(130, size.y - 135)

func _process(_dt: float) -> void:
	queue_redraw()

func _input(e: InputEvent) -> void:
	if not visible or not is_visible_in_tree() or get_tree().paused:
		return
	var inv := get_global_transform_with_canvas().affine_inverse()
	if e is InputEventScreenTouch:
		var p: Vector2 = inv * e.position
		if e.pressed:
			var b := _buttons()
			for a: String in b:
				if p.distance_to(b[a][0]) < b[a][1] * 1.15:
					_holds[e.index] = a
					_press(a, true)
					return
			if p.x < size.x * 0.55 and _steer_id < 0:
				_steer_id = e.index
				_from = p
				_thumb = p
		else:
			if _holds.has(e.index):
				_press(_holds[e.index], false)
				_holds.erase(e.index)
			if e.index == _steer_id:
				_steer_id = -1
				_steer(0.0)
	elif e is InputEventScreenDrag and e.index == _steer_id:
		_thumb = inv * e.position
		# the ring follows a thumb that wanders off, so you can always steer back at once
		_from.x = clampf(_from.x, _thumb.x - 62.0, _thumb.x + 62.0)
		_steer(clampf((_thumb.x - _from.x) / 58.0, -1.0, 1.0))

func _press(a: String, on: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = a
	ev.pressed = on
	Input.parse_input_event(ev)
	queue_redraw()

func _steer(v: float) -> void:
	for pair: Array in [["right", maxf(v, 0.0)], ["left", maxf(-v, 0.0)]]:
		if pair[1] > 0.05:
			Input.action_press(pair[0], pair[1])
		else:
			Input.action_release(pair[0])

## Let go of everything, for example when the game is paused with a finger down.
func release() -> void:
	for i: int in _holds:
		_press(_holds[i], false)
	_holds.clear()
	_steer_id = -1
	_steer(0.0)

func _exit_tree() -> void:
	for a: String in ["left", "right", "drift", "brake"]:
		Input.action_release(a)

func _draw() -> void:
	var held := _steer_id >= 0
	var at := _from if held else _home()
	draw_circle(at, 70.0, Color(UI.INK, 0.35 if held else 0.22))
	draw_arc(at, 70.0, 0, TAU, 40, Color(UI.PAPER, 0.9), 5.0, true)
	for sd: float in [-1.0, 1.0]:
		draw_colored_polygon([at + Vector2(sd * 58, 0), at + Vector2(sd * 42, -12), at + Vector2(sd * 42, 12)], UI.PAPER)
	var knob := at + Vector2(clampf(_thumb.x - at.x, -58, 58) if held else 0.0, 0)
	draw_circle(knob, 31.0, UI.INK)
	draw_circle(knob, 26.0, UI.YELLOW if held else UI.PAPER)
	var me := hud.race.player
	var b := _buttons()
	for a: String in b:
		var on: bool = a in _holds.values()
		var c: Color = b[a][3]
		# buttons with nothing to do step back; a loaded one swells
		var faded: bool = (a == "item" and me.item == "") or (a == "special" and me.meter < 1.0)
		if (a == "item" or a == "special") and not faded:
			b[a][1] *= 1.0 + 0.06 * absf(sin(Time.get_ticks_msec() * 0.008))
		draw_circle(b[a][0], b[a][1] + 5.0, Color(UI.INK, 0.4 if faded else 1.0))
		draw_circle(b[a][0], b[a][1], Color(c.lightened(0.4) if on else c, 0.35 if faded else 0.92))
		if a == "item" and me.item != "":
			var r: float = b[a][1] * 0.78
			draw_texture_rect(load("res://crew_items/icons/%s.png" % me.item), Rect2(b[a][0] - Vector2(r, r), Vector2(r, r) * 2.0), false)
			continue
		var fs := int(b[a][1] * 0.42)
		var w := UI.FONT.get_string_size(b[a][2], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(UI.FONT, b[a][0] + Vector2(-w / 2, fs * 0.36), b[a][2], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UI.INK)
