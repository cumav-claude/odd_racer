class_name Hud
extends CanvasLayer
## Everything drawn over the race.

var race: Race
var touch: TouchPad

var _root := Control.new()
var _place := TextureRect.new()
var _place_text: Label
var _lap: Label
var _time: Label
var _coins: Label
var _item: TextureRect
var _slot: Control
var _hint: Label
var _meter: TextureProgressBar
var _meter_text: Label
var _portrait: TextureRect
var _wrong: TextureRect
var _shouts: VBoxContainer
var _flash := ColorRect.new()
var _socks: Array[TextureRect] = []
var _tears: ColorRect
var _list: VBoxContainer
var _rows: Array[Control] = []
var _lines: Control
var _map: Control
var _card: Control
var _place_was := 0
var _roll := 0.0
var _map_box := Rect2()
var _pause: Control
var _bars: Control
var _bubble: PanelContainer
var _bubble_pic: TextureRect
var _bubble_text: Label
var _bubble_time := 0.0
const LINES := {
	"hit": [["My good side!", "Unfollowed!", "Delete that!", "Blocked. Reported."], ["Why me? Always me.", "I was already sad.", "*sniff*", "That's going in my diary."], ["Lucky punch!", "I slipped. On myself.", "Best of three!", "Ow, my peel!"]],
	"gloat": [["Say cheese!", "Posted it!", "That got 12 likes!", "Smile for the crew!"], ["Sorry! Not sorry. Sorry.", "Now we both cry.", "I feel worse. A bit better.", "Have a tissue."], ["Ding ding ding!", "K.O., baby!", "Peel out!", "Float like a fruit fly!"]],
	"pass": [["Zoom! Selfie time!", "You're in my background.", "Bye, extra!", "New lap, new me."], ["Oh no, I'm winning.", "Please don't be mad.", "Coming through... sorry.", "Is this what joy is?"], ["Too slow, smoothie!", "Eat my peel!", "Jab, jab, overtake!", "Bananas go faster!"]],
}
var _results: Control

func _ready() -> void:
	layer = 5
	process_mode = PROCESS_MODE_ALWAYS
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_build_overlays()
	_card = _pin(VBoxContainer.new(), 0.5, 1.0, Vector2(-400, -210), Vector2(800, 180))
	_card.alignment = BoxContainer.ALIGNMENT_END
	_card.add_child(UI.label(race.track.title, 68, UI.YELLOW))
	_card.add_child(UI.label(race.track.tagline, 28))
	_build_hud()
	touch = TouchPad.new()
	touch.hud = self
	_root.add_child(touch)
	Game.layout_changed.connect(_layout)
	_layout()
	_hud_visible(false)

func _move(c: Control, ax: float, ay: float, at: Vector2, scale := 1.0) -> void:
	var size := Vector2(c.offset_right - c.offset_left, c.offset_bottom - c.offset_top)
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay
	c.offset_left = at.x
	c.offset_top = at.y
	c.offset_right = at.x + size.x
	c.offset_bottom = at.y + size.y
	c.pivot_offset = Vector2(size.x * ax, size.y * ay)
	c.scale = Vector2.ONE * scale
	c.set_meta("rest", scale)

## Moves things out of the way of thumbs, and fits them on an upright phone.
func _layout() -> void:
	var t := Game.touch
	var up := Game.portrait
	touch.visible = t and not race.over
	var meter: Control = _meter.get_parent()
	if not t:
		_move(_place, 0, 1, Vector2(18, -178))
		_move(_place_text, 0, 1, Vector2(18, -172))
		_move(meter, 1, 1, Vector2(-420, -140), 0.8 if up else 1.0)
		_move(_map, 1, 0, Vector2(-236, 16), 0.75 if up else 1.0)
	else:
		# the place moves up to the left edge, the bottom corners belong to the thumbs
		_move(_place, 0, 0, Vector2(12, 190) if up else Vector2(12, 122), 0.62)
		_move(_place_text, 0, 0, Vector2(12, 190) if up else Vector2(12, 122), 0.62)
		_move(meter, 0.5, 0.0 if up else 1.0, Vector2(-200, 92) if up else Vector2(-215, -122), 0.62 if up else 0.72)
		_move(_map, 1, 0, Vector2(-228, 8), 0.62 if up else 0.8)
	_place.pivot_offset = Vector2(0, 0) if t else Vector2(115, 80)
	_list.modulate.a = 0.0 if t else 1.0
	_move(_slot, 0.5, 0, Vector2(-66, 8), 0.72 if t else 1.0)
	_move(_shouts, 0.5, 0, Vector2(-400, 235 if up else (112 if t else 176)), 0.72 if t else 1.0)
	_move(_bubble, 0, 0, Vector2(16, (300 if up else 226) if t else 142), 0.8 if t else 1.0)
	_move(_card, 0.5, 1.0, Vector2(-400, -210), 0.62 if up else 1.0)
	_place_scale = 0.62 if t else 1.0
	if _results:
		_fit_panel(_results.get_child(0))
	if _pause:
		_fit_panel(_pause.get_child(0).get_child(0))

## Shrinks a panel until it fits on the screen.
func _fit_panel(p: Control) -> void:
	await get_tree().process_frame
	if not is_instance_valid(p):
		return
	var room := _root.size - Vector2(24, 20)
	var k := minf(1.0, minf(room.x / p.size.x, room.y / p.size.y))
	p.pivot_offset = p.size * 0.5
	p.scale = Vector2.ONE * k
	if _results and p == _results.get_child(0):
		if Game.portrait:
			p.anchor_left = 0.5
			p.anchor_right = 0.5
			p.grow_horizontal = Control.GROW_DIRECTION_BOTH
			p.offset_left = 0
			p.offset_right = 0
		else:
			p.pivot_offset = Vector2(p.size.x, p.size.y * 0.5)

var _place_scale := 1.0

func _pin(c: Control, ax: float, ay: float, offset: Vector2, size: Vector2) -> Control:
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay
	c.offset_left = offset.x
	c.offset_top = offset.y
	c.offset_right = offset.x + size.x
	c.offset_bottom = offset.y + size.y
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(c)
	return c

func _fit(t: TextureRect, path: String) -> TextureRect:
	if path != "":
		t.texture = load(path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return t

func _build_overlays() -> void:
	_lines = Control.new()
	_lines.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.draw.connect(_draw_lines)
	_root.add_child(_lines)
	# onion tears: a wobbly, blurry view
	_tears = ColorRect.new()
	_tears.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tears.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/shaders/tears.gdshader")
	_tears.material = m
	_tears.visible = false
	_root.add_child(_tears)
	for i in 3:
		var t := _fit(TextureRect.new(), "res://crew_items/icons/stinky_sock.png")
		_pin(t, [0.3, 0.68, 0.5][i], [0.42, 0.36, 0.68][i], Vector2(-150, -150), Vector2(300, 300))
		t.pivot_offset = Vector2(150, 150)
		t.rotation = [-0.5, 0.35, 1.2][i]
		t.visible = false
		_socks.append(t)
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.color = Color.WHITE
	_flash.modulate.a = 0.0
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_flash)

func _build_hud() -> void:
	_fit(_place, "")
	_pin(_place, 0, 1, Vector2(18, -178), Vector2(230, 160))
	_place.pivot_offset = Vector2(115, 80)
	_place_text = UI.label("", 104, Color("8fd3ff"))
	_pin(_place_text, 0, 1, Vector2(18, -172), Vector2(230, 150))
	var left := VBoxContainer.new()
	_pin(left, 0, 0, Vector2(24, 16), Vector2(300, 120))
	left.add_theme_constant_override("separation", -4)
	_lap = UI.label("", 44, UI.YELLOW)
	_time = UI.label("0:00.00", 30)
	for l: Label in [_lap, _time]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		left.add_child(l)
	var c := HBoxContainer.new()
	c.add_child(UI.icon("icons/daisy_coin", 46))
	_coins = UI.label("0", 32)
	c.add_child(_coins)
	left.add_child(c)
	_slot = _pin(Control.new(), 0.5, 0, Vector2(-66, 12), Vector2(132, 132))
	_slot.pivot_offset = Vector2(66, 66)
	var frame := _fit(TextureRect.new(), "res://crew_items/hud/item_slot.png")
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	_slot.add_child(frame)
	_item = _fit(TextureRect.new(), "res://crew_items/icons/item_box.png")
	_hint = UI.label("", 25, UI.YELLOW)
	_hint.position = Vector2(-134, 124)
	_hint.size = Vector2(400, 34)
	_slot.add_child(_hint)
	_item.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 24)
	_slot.add_child(_item)
	# special meter with the driver's face
	var m := _pin(Control.new(), 1, 1, Vector2(-420, -140), Vector2(400, 126))
	_meter = TextureProgressBar.new()
	_meter.texture_under = load("res://crew_items/hud/meter_frame.png")
	_meter.texture_progress = load("res://crew_items/hud/meter_fill.png")
	_meter.max_value = 1.0
	_meter.step = 0.001
	_meter.scale = Vector2.ONE * 0.5
	_meter.position = Vector2(0, 58)
	m.add_child(_meter)
	_meter_text = UI.label("", 26)
	_meter_text.position = Vector2(0, 26)
	_meter_text.size = Vector2(310, 34)
	m.add_child(_meter_text)
	_portrait = _fit(TextureRect.new(), portrait(race.player.driver))
	_portrait.position = Vector2(292, 14)
	_portrait.size = Vector2(108, 108)
	_portrait.pivot_offset = Vector2(54, 54)
	m.add_child(_portrait)
	# minimap
	_map = _pin(Control.new(), 1, 0, Vector2(-236, 16), Vector2(220, 190))
	_map.draw.connect(_draw_map)
	_map_box = Rect2(race.track.map_points[0], Vector2.ZERO)
	for p in race.track.map_points:
		_map_box = _map_box.expand(p)
	# running order
	_list = _pin(VBoxContainer.new(), 0, 0.5, Vector2(20, -128), Vector2(150, 260))
	_list.add_theme_constant_override("separation", 2)
	for i in (race.racers.size() if race.racers.size() > 1 else 0):
		var h := HBoxContainer.new()
		var pic := _fit(TextureRect.new(), portrait(0))
		pic.custom_minimum_size = Vector2(38, 38)
		h.add_child(UI.label(str(i + 1), 22))
		h.add_child(pic)
		h.add_child(UI.label("", 19))
		_list.add_child(h)
		_rows.append(h)
	_shouts = _pin(VBoxContainer.new(), 0.5, 0, Vector2(-400, 176), Vector2(800, 170))
	_shouts.add_theme_constant_override("separation", -8)
	_bubble = UI.panel()
	_pin(_bubble, 0, 0, Vector2(20, 142), Vector2(10, 10))
	_bubble.get_theme_stylebox("panel").set_content_margin_all(8)
	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 10)
	_bubble.add_child(bh)
	_bubble_pic = _fit(TextureRect.new(), portrait(0))
	_bubble_pic.custom_minimum_size = Vector2(58, 58)
	bh.add_child(_bubble_pic)
	_bubble_text = UI.label("", 24, UI.INK, false)
	bh.add_child(_bubble_text)
	_bubble.visible = false
	_wrong = _fit(TextureRect.new(), "res://crew_items/hud/wrong_way.png")
	_pin(_wrong, 0.5, 0.5, Vector2(-270, -110), Vector2(540, 150))
	_wrong.visible = false

static func portrait(d: int) -> String:
	return "res://game/art/portrait_%d.png" % d if d > 2 else "res://crew_items/icons/driver_%s.png" % ["bird", "monkey", "banana"][d]

func _hud_visible(on: bool) -> void:
	for c: Control in [_place, _place_text, _lap.get_parent(), _slot, _meter.get_parent(), _map, _list]:
		c.visible = on
	touch.modulate.a = 1.0 if on else 0.0
	if race.racers.size() == 1:
		_place.visible = false
		_place_text.visible = false

func start() -> void:
	_hud_visible(true)
	var t := create_tween()
	t.tween_property(_card, "modulate:a", 0.0, 0.3)

func _process(dt: float) -> void:
	var p := race.player
	var slow := maxf(dt, 0.001)
	_lap.text = "LAP %d/%d" % [clampi(p.lap + 1, 1, race.track.laps), race.track.laps]
	_time.text = Game.time_text(p.finish_time if p.finished else race.clock)
	_coins.text = str(p.coins)
	if race.racers.size() > 1 and _place_was != p.place:
		_place_was = p.place
		_place.texture = load("res://crew_items/hud/place_%d.png" % p.place) if p.place <= 3 else null
		_place_text.text = "" if p.place <= 3 else "%dth" % p.place
		_pop(_place, 1.35, _place_scale)
	# item, spinning like a fruit machine while it is being chosen
	if p.rolling > 0.0:
		_roll -= slow
		if _roll <= 0.0:
			_roll = 0.07
			_item.texture = load("res://crew_items/icons/%s.png" % Race.ITEMS.pick_random())
			if not get_tree().paused:
				Sfx.play("click", 0.3, 1.4)
		_item.visible = true
	else:
		if p.item != "" and (not _item.visible or _roll != 0.0):
			_item.texture = load("res://crew_items/icons/%s.png" % p.item)
			_pop(_slot, 1.3)
			_roll = 0.0
		_item.visible = p.item != ""
	_hint.text = "" if p.item == "" or p.rolling > 0.0 else ("" if Game.touch else "PRESS E")
	_hint.modulate.a = 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.01)
	_meter.value = 0.0625 + 0.875 * p.meter
	var ready_now := p.meter >= 1.0
	var beat := absf(sin(Time.get_ticks_msec() * 0.008))
	_meter_text.text = ("%s!" % p.info.special.to_upper()) + ("" if Game.touch or not ready_now else "  [Q]")
	_meter_text.modulate = UI.YELLOW if ready_now else Color(1, 1, 1, 0.75)
	_meter.tint_progress = Color.WHITE.lerp(UI.YELLOW, beat) if ready_now else Color.WHITE
	_portrait.scale = Vector2.ONE * (1.0 + (0.14 * beat if ready_now else 0.0))
	_wrong.visible = p.wrong_way > 0.8 and fmod(p.wrong_way, 0.6) < 0.4 and not p.finished
	for i in _socks.size():
		_socks[i].visible = p.sock > 0.0
		_socks[i].modulate.a = clampf(p.sock, 0.0, 0.95)
		_socks[i].position.y += slow * 14.0 if p.sock > 0.0 else 0.0
		if p.sock <= 0.0:
			_socks[i].offset_top = -150
			_socks[i].offset_bottom = 150
	_tears.visible = p.rain > 0.0
	if _tears.visible:
		(_tears.material as ShaderMaterial).set_shader_parameter("amount", clampf(p.rain, 0.0, 1.0))
	for i in _rows.size():
		var r := race.at_place(i + 1)
		_rows[i].get_child(1).texture = load(portrait(r.driver))
		_rows[i].get_child(2).text = r.info.short
		for k: int in [0, 2]:
			_rows[i].get_child(k).modulate = UI.YELLOW if r.is_player else Color.WHITE
	_bubble_time -= slow
	if _bubble_time <= 0.0 or race.over:
		_bubble.visible = false
	_map.queue_redraw()
	_lines.queue_redraw()

## You drove through a box with your hands full.
func nudge() -> void:
	_pop(_slot, 1.25)

func _pop(c: Control, size: float, rest := 0.0) -> void:
	if rest == 0.0:
		rest = c.get_meta("rest", 1.0)
	c.scale = Vector2.ONE * size * rest
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(c, "scale", Vector2.ONE * rest, 0.35)

func _draw_map() -> void:
	var size := _map.size
	var k := minf((size.x - 24) / _map_box.size.x, (size.y - 24) / _map_box.size.y)
	var mid := _map_box.get_center()
	var to_map := func(q: Vector2) -> Vector2: return (q - mid) * -k + size * 0.5
	var pts: PackedVector2Array = []
	for i in range(0, race.track.count, 4):
		pts.append(to_map.call(race.track.map_points[i]))
	pts.append(pts[0])
	_map.draw_polyline(pts, UI.INK, 15.0, true)
	_map.draw_polyline(pts, UI.PAPER, 8.0, true)
	_map.draw_circle(pts[0], 5.0, UI.RED)
	for i in range(race.racers.size(), 0, -1):
		var r := race.at_place(i)
		if not r.is_player:
			_dot(to_map.call(Vector2(r.position.x, r.position.z)), 6.5, r.info.color)
	for t in race.things:
		if t.kind == "angry_duck":
			_dot(to_map.call(Vector2(t.position.x, t.position.z)), 5.0, Color.YELLOW)
	_dot(to_map.call(Vector2(race.player.position.x, race.player.position.z)), 10.0, race.player.info.color, Color.WHITE)

func _dot(at: Vector2, r: float, color: Color, ring := UI.INK) -> void:
	_map.draw_circle(at, r + 3.0, UI.INK)
	_map.draw_circle(at, r + 1.5, ring)
	_map.draw_circle(at, r, color)

func _draw_lines() -> void:
	if race.player.boost_left <= 0.0 or race.over or get_tree().paused:
		return
	var c := _lines.size / 2
	var far := c.length()
	for i in 26:
		var a := randf() * TAU
		var d := Vector2.from_angle(a)
		var inner := far * randf_range(0.62, 0.85)
		var w := d.orthogonal() * randf_range(3, 9)
		_lines.draw_colored_polygon([c + d * inner, c + d * (far + 60) + w, c + d * (far + 60) - w], Color(1, 1, 1, 0.5))

## Black bars and a blinking sign while the finish is shown again.
func replay(on: bool) -> void:
	_hud_visible(false)
	if _bars:
		_bars.queue_free()
		_bars = null
	if not on:
		return
	_bars = Control.new()
	_bars.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_bars)
	for top: float in [0.0, 1.0]:
		var b := ColorRect.new()
		b.color = UI.INK
		b.anchor_right = 1.0
		b.anchor_top = top
		b.anchor_bottom = top
		b.offset_top = -74.0 * top
		b.offset_bottom = 74.0 * (1.0 - top)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bars.add_child(b)
	var l := UI.label("REPLAY", 44, UI.RED)
	l.position = Vector2(34, 10)
	_bars.add_child(l)
	var t := l.create_tween().set_loops()
	t.tween_property(l, "modulate:a", 0.25, 0.4)
	t.tween_property(l, "modulate:a", 1.0, 0.4)

## A rival has something to say.
func talk(r: Racer, mood: String) -> void:
	if r == null or r.is_player or _bubble_time > -2.5 or race.over:
		return
	_bubble_time = 2.6
	_bubble_pic.texture = load(portrait(r.driver))
	_bubble_text.text = (LINES[mood][r.driver % 3] as Array).pick_random()
	_bubble.visible = true
	_bubble.reset_size()
	_pop(_bubble, 1.2)
	Sfx.play("hop", 0.5, [1.5, 0.7, 1.1][r.driver % 3])

# --- words ----------------------------------------------------------------------------------

func shout(text: String, color: Color) -> void:
	if race.over:
		return
	while _shouts.get_child_count() > 2:
		var old := _shouts.get_child(0)
		_shouts.remove_child(old)
		old.queue_free()
	var l := UI.label(text, 40, color)
	_shouts.add_child(l)
	var t := l.create_tween()
	l.modulate.a = 0.0
	t.tween_property(l, "modulate:a", 1.0, 0.1)
	t.tween_interval(1.4)
	t.tween_property(l, "modulate:a", 0.0, 0.3)
	t.tween_callback(l.queue_free)

## One of the big pictures: count_3, go, final_lap, finish.
func stamp(picture: String) -> void:
	var t := _fit(TextureRect.new(), "res://crew_items/hud/%s.png" % picture)
	_pin(t, 0.5, 0.4, Vector2(-330, -130), Vector2(660, 260))
	t.pivot_offset = Vector2(330, 130)
	var k := 0.72 if Game.portrait else 1.0
	t.scale = Vector2.ONE * 1.9 * k
	t.modulate.a = 0.0
	var w := t.create_tween()
	w.tween_property(t, "scale", Vector2.ONE * k, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	w.parallel().tween_property(t, "modulate:a", 1.0, 0.1)
	w.tween_interval(0.45 if picture.begins_with("count") else 1.3)
	w.tween_property(t, "modulate:a", 0.0, 0.2)
	w.tween_callback(t.queue_free)

func flash(strength: float) -> void:
	_flash.modulate.a = strength
	create_tween().tween_property(_flash, "modulate:a", 0.0, 0.5)

# --- pause and results ---------------------------------------------------------------------------

func _cover() -> Control:
	var c := ColorRect.new()
	c.color = Color(UI.INK, 0.55)
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(c)
	var mid := CenterContainer.new()
	mid.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.add_child(mid)
	return c

func pause() -> void:
	if _pause:
		resume()
		return
	touch.release()
	get_tree().paused = true
	_pause = _cover()
	var p := UI.panel()
	_pause.get_child(0).add_child(p)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 420
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	v.add_child(UI.label("Pit stop", 52, UI.RED))
	var go := UI.button("Keep racing", resume, UI.MINT)
	v.add_child(go)
	v.add_child(UI.button("Start again", func() -> void: Game.goto("res://game/race.tscn")))
	v.add_child(UI.button("Quit to menu", func() -> void: Game.goto("res://game/menu.tscn"), Color("ff9aa5")))
	if not Game.touch:
		v.add_child(UI.label("Drift: Space or Shift    Item: E    Special: Q\nIn the air, press drift for stunts\nLook back: R (hold it to throw balloons backwards)", 18, UI.INK, false))
	go.grab_focus()
	_fit_panel(p)

func resume() -> void:
	if _pause:
		_pause.queue_free()
		_pause = null
		get_tree().paused = false

func _unhandled_input(e: InputEvent) -> void:
	if _pause and e.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		resume()

func results(order: Array[Racer], best: float, record: bool) -> void:
	_hud_visible(false)
	touch.visible = false
	_results = Control.new()
	_results.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_results)
	var p := UI.panel()
	p.anchor_left = 1.0
	p.anchor_right = 1.0
	p.anchor_top = 0.5
	p.anchor_bottom = 0.5
	p.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	p.offset_right = -40
	p.offset_left = -40
	_results.add_child(p)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 470
	v.add_theme_constant_override("separation", 7)
	p.add_child(v)
	var cup := Game.mode == Game.Mode.CUP
	var me := race.player
	var head: String = "Time trial" if order.size() == 1 else ["You won!", "So close!", "On the podium!", "Not bad", "Sad trombone", "At least you tried"][me.place - 1]
	v.add_child(UI.label(head, 48, UI.RED))
	if order.size() > 1:
		for i in order.size():
			var r := order[i]
			var row := PanelContainer.new()
			var st := UI.box(UI.YELLOW if r.is_player else Color("ffffff"), 14, 3, 0)
			st.set_content_margin_all(3)
			st.content_margin_left = 12
			st.content_margin_right = 14
			row.add_theme_stylebox_override("panel", st)
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 10)
			row.add_child(h)
			var num := UI.label(str(i + 1), 28, UI.INK, false)
			num.custom_minimum_size.x = 24
			h.add_child(num)
			var pic := _fit(TextureRect.new(), portrait(r.driver))
			pic.custom_minimum_size = Vector2(44, 44)
			h.add_child(pic)
			var n := UI.label(r.info.name, 25, UI.INK, false)
			n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			n.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			h.add_child(n)
			h.add_child(UI.label("+%d   %d pts" % [Game.POINTS[i], Game.cup_points[r.driver]] if cup else (Game.time_text(r.finish_time) if r.finished else "still out"), 23, UI.INK, false))
			v.add_child(row)
	v.add_child(UI.label("Your time %s     Best lap %s" % [Game.time_text(me.finish_time), Game.time_text(best)], 22, UI.INK, false))
	if record:
		v.add_child(UI.label("NEW LAP RECORD!", 32, UI.YELLOW))
	var next := "To the podium!" if cup and Game.track == Game.TRACKS.size() - 1 else ("Next race" if cup else "Back to menu")
	var b := UI.button(next, Game.next_race, UI.MINT)
	if not cup:
		v.add_child(UI.button("Race again", func() -> void: Game.goto("res://game/race.tscn")))
	v.add_child(b)
	_fit_panel(p)
	# wait a moment: thumbs are still on the drift button
	await get_tree().create_timer(0.9).timeout
	b.grab_focus()
