class_name TouchPad
extends Control
## Buttons for phones and tablets. The kart accelerates by itself; steer with the left thumb.

var hud: Hud
var _steer_id := -1
var _from := Vector2.ZERO
var _holds := {} ## finger -> action

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _buttons() -> Dictionary:
	var s := size
	return {
		"drift": [Vector2(s.x - 110, s.y - 250), 82.0, "DRIFT", UI.YELLOW],
		"item": [Vector2(s.x - 275, s.y - 220), 60.0, "ITEM", UI.MINT],
		"special": [Vector2(s.x - 100, s.y - 80), 58.0, "SPECIAL", Color("ff9aa5")],
		"brake": [Vector2(290, s.y - 70), 46.0, "STOP", UI.PAPER],
		"pause": [Vector2(s.x - 280, 46), 30.0, "II", UI.PAPER],
	}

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
			if p.x < size.x * 0.5:
				_steer_id = e.index
				_from = p
		else:
			if _holds.has(e.index):
				_press(_holds[e.index], false)
				_holds.erase(e.index)
			if e.index == _steer_id:
				_steer_id = -1
				_steer(0.0)
	elif e is InputEventScreenDrag and e.index == _steer_id:
		_steer(clampf((inv * e.position - _from).x / 75.0, -1.0, 1.0))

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

func _exit_tree() -> void:
	for a: String in ["left", "right", "drift", "brake"]:
		Input.action_release(a)

func _draw() -> void:
	var b := _buttons()
	for a: String in b:
		var on: bool = a in _holds.values()
		var c: Color = b[a][3]
		draw_circle(b[a][0], b[a][1] + 5.0, UI.INK)
		draw_circle(b[a][0], b[a][1], Color(c.lightened(0.4) if on else c, 0.92))
		var fs := int(b[a][1] * 0.42)
		var w := UI.FONT.get_string_size(b[a][2], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(UI.FONT, b[a][0] + Vector2(-w / 2, fs * 0.36), b[a][2], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UI.INK)
