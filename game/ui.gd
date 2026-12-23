class_name UI
## Shared look of every menu: fat ink outlines, flat colours, one chunky font.

const FONT: FontFile = preload("res://crew_items/hud/LilitaOne.ttf")
const INK := Color("2b1d45")
const PAPER := Color("fff6df")
const RED := Color("e8394a")
const YELLOW := Color("ffcf4d")
const BLUE := Color("2f6fe0")
const MINT := Color("7fd1a8")

static func box(color: Color, radius := 22, border := 5, shadow := 6) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.set_border_width_all(border)
	s.border_color = INK
	s.set_content_margin_all(14)
	s.content_margin_left = 22
	s.content_margin_right = 22
	if shadow > 0:
		s.shadow_color = Color(INK, 0.9)
		s.shadow_size = 1
		s.shadow_offset = Vector2(0, shadow)
	return s

static func label(text: String, size := 28, color := PAPER, outline := true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if outline:
		l.add_theme_color_override("font_outline_color", INK)
		l.add_theme_constant_override("outline_size", int(size * 0.28) + 4)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func panel(color := PAPER) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(color))
	return p

static func button(text: String, action: Callable, color := YELLOW, size := 30) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", FONT)
	b.add_theme_font_size_override("font_size", size)
	for c: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, INK)
	b.add_theme_stylebox_override("normal", box(color))
	b.add_theme_stylebox_override("hover", box(color.lightened(0.35)))
	b.add_theme_stylebox_override("pressed", box(color.darkened(0.12), 22, 5, 2))
	var f := box(Color.TRANSPARENT, 24, 5, 0)
	f.draw_center = false
	f.border_color = Color.WHITE
	f.set_expand_margin_all(6)
	b.add_theme_stylebox_override("focus", f)
	b.custom_minimum_size = Vector2(0, 66 if Game.touch else 58)
	b.pressed.connect(func() -> void:
		Sfx.play("confirm", 0.6)
		action.call())
	b.focus_entered.connect(func() -> void: Sfx.play("click", 0.5))
	b.mouse_entered.connect(func() -> void:
		if not b.disabled:
			b.grab_focus())
	return b

static func icon(name: String, size := 64.0) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load("res://crew_items/%s.png" % name)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2.ONE * size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t
