class_name TplNoticeBand
extends Control
## 엘든 링식 알림 띠: 양 끝으로 사라지는 검은 띠, 위아래 가는 금빛 줄, 가운데 글자.
## show_for(글, 초)는 잠깐 띄우고, show_key("E", "문을 연다")는 끌 때까지(키 마름모 + 할 일) 띄운다.
##
## 쓰는 법:  var band := TplNoticeBand.make(hud, -120, 720, 46, 18)   # y < 0이면 아래에서 잰다
##          band.show_key("E", "검을 뽑는다")   …   band.hide_band()

@export var fade_in: float = 0.15
@export var fade_out: float = 0.35
@export var line_color: Color = Color(0.78, 0.64, 0.4)
@export var text_color: Color = Color(0.93, 0.88, 0.78)

var _label: Label
var _key: Control
var _key_label: Label
var _t: float = 0.0
var _hold: bool = false


static func make(parent: Node, y: float, width: float, height: float, font_size: int) -> TplNoticeBand:
	var b := TplNoticeBand.new()
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.set_anchors_preset(Control.PRESET_CENTER_TOP if y >= 0.0 else Control.PRESET_CENTER_BOTTOM)
	b.offset_left = -width / 2.0
	b.offset_right = width / 2.0
	b.offset_top = y if y >= 0.0 else y - height
	b.offset_bottom = b.offset_top + height
	parent.add_child(b)
	b._build(font_size)
	return b


## 가운데가 진하고 양 끝으로 사라지는 가로 그라데이션.
static func fade_texture(c: Color, alpha: float, edge: float) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, edge, 1.0 - edge, 1.0])
	g.colors = PackedColorArray([Color(c, 0.0), Color(c, alpha), Color(c, alpha), Color(c, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 256
	t.height = 4
	return t


func _build(font_size: int) -> void:
	var bg := TextureRect.new()
	bg.texture = fade_texture(Color(0.01, 0.008, 0.006), 0.78, 0.22)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	for top in [true, false]:
		var r := TextureRect.new()
		r.texture = fade_texture(line_color, 0.55, 0.3)
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_SCALE
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		r.offset_top = 0.0 if top else -1.0
		r.offset_bottom = 1.0 if top else 0.0
		add_child(r)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(row)
	var ks: float = float(font_size) * 2.1
	_key = Control.new()
	_key.custom_minimum_size = Vector2(ks, ks)
	_key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_key.draw.connect(func() -> void:
		var c: Vector2 = _key.size * 0.5
		var r: float = minf(c.x, c.y) - 2.0
		var pts := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0), c + Vector2(0, -r)])
		_key.draw_colored_polygon(pts.slice(0, 4), Color(0.04, 0.03, 0.02, 0.85))
		_key.draw_polyline(pts, line_color, 1.5))
	row.add_child(_key)
	_key_label = Label.new()
	_key_label.add_theme_font_size_override("font_size", font_size - 3)
	_key_label.add_theme_color_override("font_color", text_color)
	_key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_key_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_key_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_key.add_child(_key_label)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", font_size)
	_label.add_theme_color_override("font_color", text_color)
	row.add_child(_label)
	modulate.a = 0.0
	visible = false


func _process(delta: float) -> void:
	if _hold or _t > 0.0:
		_t -= delta
		modulate.a = minf(1.0, modulate.a + delta / fade_in)
		return
	modulate.a = maxf(0.0, modulate.a - delta / fade_out)
	visible = modulate.a > 0.0


func show_for(text: String, secs: float) -> void:
	_label.text = text
	_key.visible = false
	_hold = false
	_t = secs
	visible = true


func show_key(key: String, text: String) -> void:
	if _hold and _label.text == text and _key_label.text == key:
		return
	if _label.text != text:   # 글이 바뀌면 살짝 밝아지며 들어온다
		_label.modulate.a = 0.0
		create_tween().tween_property(_label, "modulate:a", 1.0, 0.22)
	_label.text = text
	_key_label.text = key
	_key.visible = key != ""
	_hold = true
	visible = true


func hide_band() -> void:
	_hold = false
	_t = 0.0
