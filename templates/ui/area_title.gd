class_name TplAreaTitle
extends Control
## 새 곳에 들어설 때 화면 가운데 조금 위에 큰 이름을 천천히 띄웠다가 지운다(엘든 링의 지역 이름처럼). 글자 밑에 가는 줄 하나.
##
## 쓰는 법:  var t := TplAreaTitle.make(hud)   …   t.show_title("버려진 채석장")

@export var fade_in: float = 0.8
@export var hold: float = 2.2
@export var fade_out: float = 1.4
@export var font_size: int = 46
@export var color: Color = Color(0.95, 0.86, 0.66)
@export var line_color: Color = Color(0.78, 0.64, 0.4)
@export var height_ratio: float = 0.36   ## 화면 높이의 몇 몫에 놓을지

var _label: Label
var _t: float = -1.0


static func make(parent: Node) -> TplAreaTitle:
	var a := TplAreaTitle.new()
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	a.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(a)
	a._build()
	return a


func _build() -> void:
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.anchor_top = height_ratio
	box.anchor_bottom = height_ratio
	box.offset_left = -360
	box.offset_right = 360
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.add_theme_constant_override("separation", 6)
	add_child(box)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", font_size)
	_label.add_theme_color_override("font_color", color)
	_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	_label.add_theme_constant_override("shadow_offset_y", 2)
	_label.add_theme_constant_override("shadow_outline_size", 6)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_label)
	var r := TextureRect.new()
	r.texture = TplNoticeBand.fade_texture(line_color, 0.8, 0.3)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.custom_minimum_size = Vector2(560, 1)
	r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(r)
	modulate.a = 0.0


func show_title(text: String) -> void:
	_label.text = text
	_t = 0.0


func _process(delta: float) -> void:
	if _t < 0.0:
		return
	_t += delta
	if _t < fade_in:
		modulate.a = _t / fade_in
	elif _t < fade_in + hold:
		modulate.a = 1.0
	elif _t < fade_in + hold + fade_out:
		modulate.a = 1.0 - (_t - fade_in - hold) / fade_out
	else:
		modulate.a = 0.0
		_t = -1.0
