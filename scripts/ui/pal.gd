class_name Pal
extends RefCounted
## docs/art_style.md 팔레트와 화면 공용 도구(글자, 단추, 배경).

const INK := Color("#1b1d2b")
const INK2 := Color("#2c2f45")
const STONE := Color("#4f6a6a")
const STONE2 := Color("#7c9a8f")
const CLOAK := Color("#2a2433")
const CLOAK2 := Color("#3d3448")
const SKIN := Color("#f2e6cf")
const SKIN2 := Color("#d9c3a5")
const HAIR := Color("#e8d6a0")
const HAIR2 := Color("#b89f6a")
const EYE := Color("#a9d8f0")
const WINE := Color("#7a2b3a")
const WINE2 := Color("#b0475a")
const CYAN := Color("#55e0e0")
const MAGENTA := Color("#e055c8")
const TEXT := Color("#efe9dc")
const BG := Color("#1f2a33")     ## 남색과 탁한 청록 사이 단색

static var _font: Font


static func font() -> Font:
	if _font == null:
		_font = load("res://assets/fonts/NotoSerifKR-subset.ttf") as Font
	return _font


static func label(text: String, size: int = 20, color: Color = TEXT, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(INK, 0.9))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func box(fill: Color, line: Color, width: int = 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = line
	s.set_border_width_all(width)
	s.set_content_margin_all(10)
	return s


static func button(text: String, size: int = 22) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_color_override("font_hover_color", HAIR)
	b.add_theme_color_override("font_pressed_color", CYAN)
	b.add_theme_color_override("font_disabled_color", Color(STONE2, 0.5))
	b.add_theme_stylebox_override("normal", box(Color(INK, 0.85), STONE))
	b.add_theme_stylebox_override("hover", box(Color(INK2, 0.95), STONE2))
	b.add_theme_stylebox_override("pressed", box(Color(CLOAK, 1.0), CYAN))
	b.add_theme_stylebox_override("disabled", box(Color(INK, 0.6), Color(STONE, 0.4)))
	return b


## 단색 배경 + 비네트. 화면 맨 아래에 깐다.
static func backdrop() -> Control:
	var root := Control.new()
	root.size = Vector2(1280, 720)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var c := ColorRect.new()
	c.color = BG
	c.size = Vector2(1280, 720)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(c)
	var g := Gradient.new()
	g.set_color(0, Color(INK, 0.0))
	g.set_color(1, Color(INK, 0.95))
	g.add_point(0.55, Color(INK, 0.25))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.45)
	t.fill_to = Vector2(1.08, 1.08)
	t.width = 256
	t.height = 256
	var v := TextureRect.new()
	v.texture = t
	v.stretch_mode = TextureRect.STRETCH_SCALE
	v.size = Vector2(1280, 720)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(v)
	return root
