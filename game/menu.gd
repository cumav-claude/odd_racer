extends Node3D
## Title, driver choice, race choice, options and the podium, all on one little stage.

var cam := Camera3D.new()
var ui := Control.new()
var stage := Node3D.new()
var karts: Array[CrewKart] = []
var _turn := 0.0
var _pick := 0
var _page: Control
var _cam_from := Vector3(0, 3.6, 17)
var _cam_to := Vector3(0, 2.6, 0)
var _cam_goal := _cam_from
var _look_goal := _cam_to
var _back := Callable()
var _rebuild := Callable()
var _shape := ""

func _ready() -> void:
	_scene()
	var layer := CanvasLayer.new()
	add_child(layer)
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(ui)
	_pick = Game.driver
	_shape = str(Game.touch, Game.portrait)
	Game.layout_changed.connect(_on_layout)
	Sfx.music("music_menu")
	if Game.show_podium:
		Game.show_podium = false
		_podium()
	else:
		_title()

func _put(path: String, at: Vector3, yaw := 0.0, size := 1.0) -> Node3D:
	var n: Node3D = load("res://%s.tscn" % path).instantiate()
	n.position = at
	n.rotation.y = yaw
	n.scale = Vector3.ONE * size
	add_child(n)
	return n

func _scene() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.radiance_size = Sky.RADIANCE_SIZE_32
	var sm := ShaderMaterial.new()
	sm.shader = load("res://game/shaders/sky.gdshader")
	for k: Array in [["top", Color("2b86e6")], ["low", Color("bfeaff")], ["cloud", Color("ffffff")]]:
		sm.set_shader_parameter(k[0], k[1])
	env.sky.sky_material = sm
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 32, 0)
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.75
	sun.directional_shadow_max_distance = 70.0
	add_child(sun)
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE * 1200
	g.mesh = pm
	var gm := ShaderMaterial.new()
	gm.shader = load("res://game/shaders/ground.gdshader")
	for k: Array in [["col_a", Color("8ed973")], ["col_b", Color("79ca66")], ["fog", Color("bfeaff")]]:
		gm.set_shader_parameter(k[0], k[1])
	g.material_override = gm
	add_child(g)
	_put("crew_decor/landmarks/crying_hill", Vector3(-34, 0, -48), 0.35)
	_put("crew_decor/landmarks/sleepy_sun", Vector3(38, 30, -170), -0.1, 1.1)
	_put("crew_decor/landmarks/burping_volcano", Vector3(48, 0, -62), -0.5, 1.2)
	_put("crew_decor/landmarks/sneaker_house_red", Vector3(20, 0, -24), -0.5, 1.1)
	_put("crew_decor/landmarks/beanie_balloon_pink", Vector3(-15, 14, -50), 0.3, 1.1)
	_put("crew_decor/plants/sock_tree", Vector3(-14, 0, -11), 0.2, 1.2)
	_put("crew_decor/plants/lollipop_tree", Vector3(12.5, 0, -8), -0.2, 1.2)
	_put("crew_items/scenery/daisy", Vector3(-19, 0, -6), 0.4, 0.9)
	_put("crew_items/scenery/banana_palm", Vector3(26, 0, -9), 0, 1.2)
	_put("crew_decor/plants/beanie_tree", Vector3(-26, 0, -18), 0.4, 1.4)
	_put("crew_items/scenery/bush_pink", Vector3(16, 0, -3), -0.3)
	_put("crew_items/scenery/bush_mint", Vector3(-11.5, 0, -6), 0.3)
	_put("crew_decor/ground/mushroom_gang", Vector3(9.5, 0, -5), -0.3, 1.1)
	_put("crew_decor/ground/flower_patch", Vector3(-8, 0, 3), 0, 1.2)
	add_child(stage)
	cam.fov = 42.0
	cam.far = 900.0
	add_child(cam)
	cam.make_current()
	cam.look_at_from_position(_cam_from, _cam_to)

func _kart(d: int, at: Vector3, yaw := 0.0, size := 1.0, person := false) -> CrewKart:
	var k := make_kart(d)
	k.position = at
	k.rotation.y = yaw
	k.scale = Vector3.ONE * size
	stage.add_child(k)
	paint(k, d, person)
	karts.append(k)
	return k

static func make_kart(d: int) -> CrewKart:
	return (load(Game.DRIVERS[d].scene) as PackedScene).instantiate()

static func paint(k: CrewKart, d: int, person := false) -> void:
	var file := Game.paint_of(d, person)
	if file == "":
		return
	for m in k._toon:
		var t: Texture2D = m.get_shader_parameter("tex")
		if t and t.resource_path.contains("kart_kart_paint"):
			m.set_shader_parameter("tex", load(file))

func _clear_stage() -> void:
	for c in stage.get_children():
		c.queue_free()
	karts.clear()

func _process(dt: float) -> void:
	_cam_from = _cam_from.lerp(_cam_goal, 1.0 - exp(-4.0 * dt))
	_cam_to = _cam_to.lerp(_look_goal, 1.0 - exp(-4.0 * dt))
	var sway := Vector3(sin(Time.get_ticks_msec() * 0.0003) * 0.7, sin(Time.get_ticks_msec() * 0.0005) * 0.2, 0)
	cam.look_at_from_position(_cam_from + sway, _cam_to)
	if _turn != 0.0 and karts.size() == 1:
		karts[0].rotation.y += _turn * dt

func _unhandled_input(e: InputEvent) -> void:
	if (e.is_action_pressed("ui_cancel") or e.is_action_pressed("pause")) and _back.is_valid():
		Sfx.play("click", 0.6)
		_back.call()

## The phone was turned: build the page again for the new shape.
func _on_layout() -> void:
	cam.keep_aspect = Camera3D.KEEP_WIDTH if Game.portrait else Camera3D.KEEP_HEIGHT
	var shape := str(Game.touch, Game.portrait)
	if shape != _shape and _rebuild.is_valid():
		_shape = shape
		_rebuild.call()
	else:
		_squeeze()

## Shrinks anything that is wider or taller than the screen, towards the edge it hangs on.
func _squeeze() -> void:
	var page := _page
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_instance_valid(page) or page != _page:
		return
	for c: Control in page.get_children():
		var need := c.get_combined_minimum_size()
		var k := minf(1.0, minf((page.size.x - 20.0) / maxf(need.x, 1.0), (page.size.y - 20.0) / maxf(need.y, 1.0)))
		c.pivot_offset = c.size * Vector2(c.anchor_left, c.anchor_top)
		c.scale = Vector2.ONE * k

## Side by side, or two by two on an upright phone.
func _row(offset_bottom: float, gap: int, wrap := true) -> Container:
	var row: Container
	if Game.portrait and wrap:
		row = GridContainer.new()
		(row as GridContainer).columns = 2
		row.add_theme_constant_override("h_separation", 12)
		row.add_theme_constant_override("v_separation", 14)
	else:
		row = HBoxContainer.new()
		row.add_theme_constant_override("separation", gap)
	row.anchor_left = 0.5
	row.anchor_right = 0.5
	row.anchor_top = 1.0
	row.anchor_bottom = 1.0
	row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	row.offset_bottom = offset_bottom
	_page.add_child(row)
	return row

## Starts an empty page. "back" is what Escape does.
func _new_page(back := Callable()) -> Control:
	if _page:
		_page.queue_free()
	_back = back
	_page = Control.new()
	_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(_page)
	cam.keep_aspect = Camera3D.KEEP_WIDTH if Game.portrait else Camera3D.KEEP_HEIGHT
	_squeeze()
	return _page

func _column(ax: float, ay: float, width: float, offset := Vector2.ZERO) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.anchor_left = ax
	v.anchor_right = ax
	v.anchor_top = ay
	v.anchor_bottom = ay
	v.offset_left = offset.x - (width / 2 if ax == 0.5 else (width if ax == 1.0 else 0.0))
	v.offset_right = v.offset_left + width
	v.offset_top = offset.y
	v.offset_bottom = offset.y
	v.grow_vertical = Control.GROW_DIRECTION_BOTH if ay == 0.5 else (Control.GROW_DIRECTION_BEGIN if ay == 1.0 else Control.GROW_DIRECTION_END)
	v.add_theme_constant_override("separation", 12)
	_page.add_child(v)
	return v

# --- pages -------------------------------------------------------------------------------------

func _title() -> void:
	_rebuild = _title
	_new_page()
	_clear_stage()
	_turn = 0.0
	_kart(0, Vector3(-6.3, 0, 0), 0.45)
	_kart(1, Vector3(0, 0, 1.8), 0.0)
	_kart(2, Vector3(6.3, 0, 0), -0.45)
	_cam_goal = Vector3(0, 5.4, 30) if Game.portrait else Vector3(0, 4.4, 24)
	_look_goal = Vector3(0, 4.6, 0)
	var top := _column(0.5, 0, 1000, Vector2(0, 14))
	top.add_theme_constant_override("separation", -20)
	var name_row := HBoxContainer.new()
	name_row.alignment = BoxContainer.ALIGNMENT_CENTER
	name_row.add_theme_constant_override("separation", 26)
	name_row.add_child(UI.label("ODD", 128, UI.YELLOW))
	name_row.add_child(UI.label("RACER", 128, UI.RED))
	top.add_child(name_row)
	var row := _row(-34, 18)
	var first := UI.button("Sock Cup", func() -> void: _choose(Game.Mode.CUP), UI.YELLOW, 38)
	row.add_child(first)
	row.add_child(UI.button("Quick race", func() -> void: _choose(Game.Mode.SINGLE), UI.MINT))
	row.add_child(UI.button("Time trial", func() -> void: _choose(Game.Mode.TIME), Color("9ad0ff")))
	row.add_child(UI.button("How to play", _help, UI.PAPER))
	row.add_child(UI.button("Sound", _options, UI.PAPER))
	if OS.has_feature("web_android"):
		row.add_child(UI.button("Full screen", func() -> void: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN), UI.PAPER))
	if not OS.has_feature("web") and not OS.has_feature("mobile"):
		row.add_child(UI.button("Quit", get_tree().quit, Color("ff9aa5")))
	first.grab_focus()

func _choose(mode: Game.Mode) -> void:
	Game.mode = mode
	_rebuild = func() -> void: _choose(mode)
	_new_page(_title)
	_cam_goal = Vector3(0, 4.6, 19) if Game.portrait else Vector3(0.6, 4.2, 18)
	_look_goal = Vector3(0, 1.4, 0) if Game.portrait else Vector3(0.6, 2.0, 0)
	_turn = 0.5
	var head := _column(0.5, 0, 900, Vector2(0, 14))
	head.add_child(UI.label("Who is driving?", 60, UI.YELLOW))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.anchor_left = 0.0
	grid.anchor_top = 0.5
	grid.anchor_bottom = 0.5
	grid.offset_left = 46
	grid.grow_vertical = Control.GROW_DIRECTION_BOTH
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 18)
	if Game.portrait:
		grid.anchor_left = 0.5
		grid.anchor_right = 0.5
		grid.anchor_top = 1.0
		grid.anchor_bottom = 1.0
		grid.offset_left = 0
		grid.offset_bottom = -170
		grid.grow_horizontal = Control.GROW_DIRECTION_BOTH
		grid.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_page.add_child(grid)
	var info := UI.panel()
	info.anchor_left = 1.0
	info.anchor_right = 1.0
	info.anchor_top = 0.5
	info.anchor_bottom = 0.5
	info.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	info.grow_vertical = Control.GROW_DIRECTION_BOTH
	info.offset_right = -46
	info.offset_left = -46
	if Game.portrait:
		info.anchor_left = 0.5
		info.anchor_right = 0.5
		info.anchor_top = 0.0
		info.anchor_bottom = 0.0
		info.offset_left = 0
		info.offset_right = 0
		info.offset_top = 104
		info.grow_horizontal = Control.GROW_DIRECTION_BOTH
		info.grow_vertical = Control.GROW_DIRECTION_END
	_page.add_child(info)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 300
	v.add_theme_constant_override("separation", 8)
	info.add_child(v)
	var show := func(d: int) -> void:
		_pick = d
		_clear_stage()
		_kart(d, Vector3(0, 0, 0), 0.5, 1.0, true)
		for c in v.get_children():
			c.queue_free()
		var f: Dictionary = Game.DRIVERS[d]
		v.add_child(UI.label(f.name, 38, f.color))
		for stat: Array in [["Top speed", (f.top - 0.96) / 0.07], ["Get-up", (f.accel - 0.8) / 0.36], ["Turning", (f.turn - 0.9) / 0.23]]:
			var h := HBoxContainer.new()
			var l := UI.label(stat[0], 21, UI.INK, false)
			l.custom_minimum_size.x = 105
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			h.add_child(l)
			var bar := ProgressBar.new()
			bar.show_percentage = false
			bar.max_value = 1.0
			bar.value = stat[1]
			bar.custom_minimum_size = Vector2(180, 20)
			bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var bg := UI.box(Color.WHITE, 9, 3, 0)
			var fill := UI.box(f.color, 9, 3, 0)
			for sb: StyleBoxFlat in [bg, fill]:
				sb.set_content_margin_all(0)
			bar.add_theme_stylebox_override("background", bg)
			bar.add_theme_stylebox_override("fill", fill)
			h.add_child(bar)
			v.add_child(h)
		v.add_child(UI.label("Special: %s" % f.special, 25, UI.RED, false))
		var a := UI.label(f.about, 20, UI.INK, false)
		a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(a)
	var buttons: Array[Button] = []
	for d in 6:
		var b := UI.button("", func() -> void:
			if not Game.touch: # a tap only shows the driver, "Let's go" confirms
				Game.driver = d
				_races(), Game.DRIVERS[d].color.lightened(0.45))
		b.custom_minimum_size = Vector2(112, 112)
		b.icon = load(Hud.portrait(d))
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		for st: String in ["normal", "hover", "pressed"]:
			b.get_theme_stylebox(st).set_content_margin_all(8)
		b.focus_entered.connect(func() -> void: show.call(d))
		grid.add_child(b)
		buttons.append(b)
	var bot := HBoxContainer.new()
	bot.anchor_top = 1.0
	bot.anchor_bottom = 1.0
	bot.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bot.offset_left = 46
	bot.offset_bottom = -30
	_page.add_child(bot)
	bot.add_theme_constant_override("separation", 16)
	bot.add_child(UI.button("Back", _title, UI.PAPER, 26))
	if Game.all_gold():
		var gold := UI.button("Golden kart: %s" % ("on" if Game.gold_paint else "off"), func() -> void: pass, UI.YELLOW, 26)
		gold.pressed.connect(func() -> void:
			Game.gold_paint = not Game.gold_paint
			gold.text = "Golden kart: %s" % ("on" if Game.gold_paint else "off")
			show.call(_pick))
		bot.add_child(gold)
	elif not Game.portrait:
		bot.add_child(UI.label("Golden trophies found: %d/%d. Find them all for a golden kart!" % [Game.gold_count(), Game.TRACKS.size() * Game.GOLDS_PER_TRACK], 22))
	if Game.touch:
		bot.add_child(UI.button("Let's go!", func() -> void:
			Game.driver = _pick
			_races(), UI.YELLOW, 32))
	buttons[_pick].grab_focus()

func _races() -> void:
	var mode := Game.mode
	_rebuild = _races
	_new_page(func() -> void: _choose(mode))
	_clear_stage()
	_kart(Game.driver, Vector3(0, 0, 0), 0.5, 1.0, true)
	_cam_goal = Vector3(0, 4.6, 21) if Game.portrait else Vector3(0, 4.6, 20)
	_look_goal = Vector3(0, 1.0, 0)
	var top := _column(0.5, 0, 1100, Vector2(0, 14))
	top.add_child(UI.label({Game.Mode.CUP: "Sock Cup: %d races" % Game.TRACKS.size(), Game.Mode.SINGLE: "Where to?", Game.Mode.TIME: "Race the clock"}[mode], 58, UI.YELLOW))
	if mode != Game.Mode.TIME:
		var lv := HBoxContainer.new()
		lv.alignment = BoxContainer.ALIGNMENT_CENTER
		lv.add_theme_constant_override("separation", 14)
		lv.add_child(UI.label("Rivals:", 28))
		var group := ButtonGroup.new()
		for i in Game.LEVELS.size():
			var won: String = {0: "  gold", 1: "  silver", 2: "  bronze"}.get(int(Game.trophies.get(str(i), 9)), "") if mode == Game.Mode.CUP else ""
			var b := UI.button(Game.LEVELS[i].name + won, func() -> void: Game.level = i, UI.PAPER, 24)
			b.toggle_mode = true
			b.button_group = group
			b.button_pressed = i == Game.level
			b.add_theme_stylebox_override("pressed", UI.box(UI.YELLOW))
			lv.add_child(b)
		top.add_child(lv)
	var row := _row(-124 if Game.touch else -110, 16)
	var colors := [UI.MINT, Color("ff9d6b"), Color("b8dcff"), Color("d9a8ff")]
	var first: Button
	for i in Game.TRACKS.size():
		var t: String = Game.TRACKS[i].get_file().get_basename()
		var best := "Best lap %s" % Game.time_text(Game.records[t]) if Game.records.has(t) else "No record yet"
		var text := "%s\n%s\nTrophies %d/%d" % [t.capitalize(), best, Game.golds.get(t, []).size(), Game.GOLDS_PER_TRACK]
		if mode == Game.Mode.CUP:
			var p := UI.panel(colors[i])
			p.add_child(UI.label("%d. %s" % [i + 1, text], 23, UI.INK, false))
			row.add_child(p)
		else:
			var b := UI.button(text, func() -> void:
				Game.track = i
				Game.goto("res://game/race.tscn"), colors[i], 25)
			row.add_child(b)
			if i == Game.track:
				first = b
	var bot := _row(-28, 18, false)
	bot.add_child(UI.button("Back", func() -> void: _choose(mode), UI.PAPER, 26))
	if mode == Game.Mode.CUP:
		first = UI.button("Start the cup!", Game.start_cup, UI.YELLOW, 34)
		bot.add_child(first)
	first.grab_focus()

func _help() -> void:
	_rebuild = _help
	_new_page(_title)
	var p := UI.panel()
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	_page.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	v.add_child(UI.label("How to play", 44, UI.RED))
	var keys := GridContainer.new()
	keys.columns = 3
	keys.add_theme_constant_override("h_separation", 34)
	v.add_child(keys)
	var table: Array = [["", "Your thumbs", ""], ["Drive", "It goes by itself", ""], ["Steer", "Slide your left thumb", ""], ["Hop and drift", "Hold DRIFT while steering", ""], ["Use item", "Tap the item button", ""], ["Special", "Tap SPECIAL when it pulses", ""]]
	if not Game.touch:
		table = [["", "Keyboard", "Gamepad"], ["Drive and steer", "WASD or arrows", "A / RT and left stick"], ["Brake, reverse", "S or down", "B / LT"],
			["Hop and drift", "Space or Shift", "RB"], ["Use item", "E or Enter", "X"], ["Special", "Q or Ctrl", "Y"], ["Look back", "R", "LB"]]
	for r: Array in table:
		for i in 3:
			var l := UI.label(r[i], 21, UI.INK if r[0] != "" else UI.RED, false)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			keys.add_child(l)
	var tips := UI.label("Hold drift through a corner. Blue, orange, pink sparks: let go for a bigger boost. Press drift in the air for stunts, steer for a roll. Fly through hoops. Look for golden trophies!" + ("" if Game.touch else " Press gas on the last beat of the countdown."), 20, UI.INK, false)
	tips.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tips.custom_minimum_size.x = 470 if Game.portrait else 900
	v.add_child(tips)
	var items := GridContainer.new()
	items.columns = 2 if Game.portrait else 4
	items.add_theme_constant_override("h_separation", 16)
	v.add_child(items)
	for it: Array in [["banana_peel", "Drop it behind you"], ["tear_balloon", "Splash and puddle"], ["boomerang_phone", "Freezes in a photo"], ["homing_glove", "Hunts the kart ahead"],
			["stinky_sock", "Blocks a rival's view"], ["party_horn", "Blasts all around you"], ["rocket_sneaker", "A long boost"], ["beanie_shield", "Blocks one hit"],
			["angry_duck", "Waddles to 1st, bang"], ["onion_bomb", "Everyone near cries"], ["daisy_coin", "Speed and special"], ["item_box", "Drive into it"]]:
		var h := HBoxContainer.new()
		h.add_child(UI.icon("icons/" + it[0], 46))
		h.add_child(UI.label(it[1], 17, UI.INK, false))
		items.add_child(h)
	var b := UI.button("Got it", _title, UI.MINT)
	v.add_child(b)
	b.grab_focus()

func _options() -> void:
	_rebuild = _options
	_new_page(_title)
	var p := UI.panel()
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	_page.add_child(p)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 460
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	v.add_child(UI.label("Sound", 44, UI.RED))
	var sliders: Array[HSlider] = []
	for i in 2:
		v.add_child(UI.label(["Music", "Effects"][i], 26, UI.INK, false))
		var s := HSlider.new()
		s.max_value = 1.0
		s.step = 0.05
		s.value = [Game.volume_music, Game.volume_sound][i]
		s.custom_minimum_size.y = 44
		sliders.append(s)
		v.add_child(s)
	for s in sliders:
		s.value_changed.connect(func(_v: float) -> void:
			Game.set_volume(sliders[0].value, sliders[1].value)
			Sfx.play("pop", 0.5))
	var b := UI.button("Done", _title, UI.MINT)
	v.add_child(b)
	sliders[0].grab_focus()

func _podium() -> void:
	_rebuild = Callable()
	_new_page(_title)
	_clear_stage()
	_turn = 0.0
	var pod: Node3D = load("res://crew_items/track/podium.tscn").instantiate()
	pod.scale = Vector3.ONE * 1.35
	stage.add_child(pod)
	var at := [Vector3(-0.0, 2.8, 0), Vector3(6.0, 1.98, 0), Vector3(-6.0, 1.45, 0)]
	for i in 3:
		var k := _kart(Game.cup_order[i], at[i], [0.0, -0.25, 0.25][i], 0.85, Game.cup_order[i] == Game.driver)
		k.win()
	var cup: Node3D = load("res://crew_items/track/trophy.tscn").instantiate()
	cup.position = Vector3(0, 0, 7)
	cup.scale = Vector3.ONE * 0.9
	stage.add_child(cup)
	_cam_goal = Vector3(0, 7.0, 36) if Game.portrait else Vector3(0, 6.2, 25)
	_look_goal = Vector3(0, 4.4, 0)
	Sfx.play("cheer")
	var place := Game.cup_order.find(Game.driver) + 1
	var top := _column(0.5, 0, 1100, Vector2(0, 12))
	top.add_theme_constant_override("separation", 0)
	top.add_child(UI.label(["You won the Sock Cup!", "Silver socks!", "Bronze socks!", "Fourth. The wooden sock.", "Fifth. The hill feels you.", "Last, but with style."][place - 1], 64, UI.YELLOW))
	var line := ""
	var wrap := "\n" if Game.portrait else "    "
	for i in 6:
		line += "%d. %s %d%s" % [i + 1, Game.DRIVERS[Game.cup_order[i]].short, Game.cup_points[Game.cup_order[i]], wrap]
	top.add_child(UI.label(line.strip_edges(), 25))
	var bot := _column(0.5, 1.0, 320, Vector2(0, -28))
	var b := UI.button("Back to the start", _title, UI.MINT)
	bot.add_child(b)
	b.grab_focus()
	for i in 6:
		await get_tree().create_timer(1.1).timeout
		if not is_instance_valid(pod):
			return
		var n: Node3D = load("res://crew_karts/effects/banana_special.tscn").instantiate()
		n.position = Vector3(randf_range(-9, 9), 7.5, randf_range(-3, 3))
		stage.add_child(n)
		for p: CPUParticles3D in n.find_children("*", "CPUParticles3D"):
			p.restart()
