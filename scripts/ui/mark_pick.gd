class_name MarkPick
extends Control
## 새김 고르기 창(docs/hill_build.md): 밤을 이기면 각인 셋 중 하나를 영주 몸에 새긴다.
## open(options)의 각 옵션은 {key, name, text, school, from, to, unlock_text}. 카드 셋(갈래 아이콘과 색, 각인 이름, 효과 글,
## 아래에 "칼날 3 → 4"와 켜질 것). 1·2·3 키나 클릭으로 고르면 picked(i)를 내고 닫힌다.
## 뒤 화면 흐림(blur_dim.gdshader)과 카드 기울기 빛 받침줄(CardTilt)은 검 고르기 창과 같다. 글에 가운뎃점을 쓰지 않는다.

signal picked(i: int)

const BLUR_DIM: Shader = preload("res://assets/ui/blur_dim.gdshader")
const CARD_W: float = 300.0
const CARD_H: float = 290.0
## 열린 뒤 이 초 동안은 고르지 않는다(싸우다 누르던 키가 바로 먹지 않게).
@export var guard: float = 0.4

var _dim: ColorRect
var _row: HBoxContainer
var _cards: Array[PanelContainer] = []
var _t: float = 0.0
var _n: int = 0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func _ready() -> void:
	_dim = ColorRect.new()
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = BLUR_DIM
	_dim.material = sm
	add_child(_dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(box)
	var title := UiKit.label("새김", 30, UiKit.TITLE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.soft_shadow(title)
	box.add_child(title)
	var sub := UiKit.label("밤을 넘겼다. 각인 하나를 몸에 새긴다. 검이 부러져도 이 판 동안 남는다.", 15, UiKit.MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.soft_shadow(sub)
	box.add_child(sub)
	box.add_child(UiKit.ornament_rule())
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	box.add_child(gap)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 34)
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(_row)
	var gap2 := Control.new()
	gap2.custom_minimum_size = Vector2(0, 22)   # 카드 아래 빛 받침줄 자리
	box.add_child(gap2)


func is_open() -> bool:
	return visible


func open(options: Array[Dictionary]) -> void:
	for c in _row.get_children():
		c.queue_free()
	_cards.clear()
	_n = options.size()
	for i in _n:
		var card := _card(options[i], i)
		_row.add_child(card)
		_cards.append(card)
		CardTilt.attach(card, BuildBar.color(StringName(options[i].get("school", &""))), 3.0)
	_t = 0.0
	visible = true
	modulate.a = 0.0
	var sm := _dim.material as ShaderMaterial
	sm.set_shader_parameter("dim", 0.0)
	var tw := create_tween().set_parallel(true)
	tw.tween_method(func(v: float) -> void: sm.set_shader_parameter("dim", v), 0.0, 1.0, 0.2).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 1.0, 0.15)
	for i in _cards.size():   # 카드가 조금씩 늦게 아래에서 올라온다
		var c: PanelContainer = _cards[i]
		c.modulate.a = 0.0
		var tc := create_tween()
		tc.tween_interval(0.05 + 0.07 * i)
		tc.tween_property(c, "modulate:a", 1.0, 0.18)


func close() -> void:
	visible = false


func _process(delta: float) -> void:
	if visible:
		_t += delta


func _unhandled_input(ev: InputEvent) -> void:
	if not visible:
		return
	var k := ev as InputEventKey
	if k and k.pressed and not k.echo:
		var i: int = -1
		match k.keycode:
			KEY_1, KEY_KP_1:
				i = 0
			KEY_2, KEY_KP_2:
				i = 1
			KEY_3, KEY_KP_3:
				i = 2
		if i >= 0 and i < _n:
			get_viewport().set_input_as_handled()
			pick(i)


## 키보드·클릭에서. 고르면 그 카드가 번쩍이고 창이 닫힌다.
func pick(i: int) -> void:
	if not visible or _t < guard or i < 0 or i >= _n:
		return
	var c: PanelContainer = _cards[i]
	var col: Color = Color.WHITE
	var tilt := c.get_node_or_null("CardTilt") as CardTilt
	if tilt:
		col = tilt.glow
	_t = -99.0   # 닫히는 동안 다시 안 먹게
	picked.emit(i)
	var tw := create_tween()
	tw.tween_property(c, "modulate", Color(col.lightened(0.6) * 1.4, 1.0), 0.06)
	tw.tween_property(self, "modulate:a", 0.0, 0.22)
	tw.tween_callback(func() -> void:
		visible = false
		modulate.a = 1.0)


func _card(o: Dictionary, i: int) -> PanelContainer:
	var school := StringName(o.get("school", &""))
	var col: Color = BuildBar.color(school)
	var p := PanelContainer.new()
	var sb := UiKit.style(Color(col, 0.7), 2, Color(0.03, 0.026, 0.022, 0.96))
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 18
	sb.content_margin_bottom = 16
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = Vector2(CARD_W, CARD_H)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	p.gui_input.connect(func(ev: InputEvent) -> void:
		var mb := ev as InputEventMouseButton
		if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			pick(i))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	# 머리: 갈래 아이콘 + 갈래 이름(갈래 색), 오른쪽에 고르는 키
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := TextureRect.new()
	ic.texture = BuildBar.icon(school)
	ic.custom_minimum_size = Vector2(40, 40)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.modulate = Color(1.3, 1.2, 1.05)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(ic)
	var sn := UiKit.label(BuildBar.school_name(school), 16, col.lightened(0.1))
	sn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sn.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sn.size_flags_vertical = Control.SIZE_FILL
	head.add_child(sn)
	var key := UiKit.label(str(i + 1), 18, UiKit.MUTED)
	key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	key.size_flags_vertical = Control.SIZE_FILL
	head.add_child(key)
	v.add_child(head)
	# 각인 이름과 효과 글
	var nm := UiKit.label(str(o.get("name", "")), 24, UiKit.TITLE)
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(nm)
	v.add_child(UiKit.rule(0.0, col, 0.55))
	var tx := UiKit.label(str(o.get("text", "")), 15, UiKit.TEXT)
	tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tx.custom_minimum_size = Vector2(CARD_W - 40.0, 0)
	v.add_child(tx)
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(fill)
	v.add_child(_unlock_box(o, school, col))
	return p


## 카드 아래 강조: "칼날 3 → 4"와 켜질 것. 2·4·6에 닿으면 판이 갈래 빛으로 물들고 "켜진다"가 붙는다.
func _unlock_box(o: Dictionary, school: StringName, col: Color) -> PanelContainer:
	var from: int = int(o.get("from", 0))
	var to: int = int(o.get("to", from + 1))
	var unlock: String = str(o.get("unlock_text", ""))
	var hits: bool = to != from and to in BuildBar.TIERS and from < to
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(col.darkened(0.72), 0.6) if hits else Color(0, 0, 0, 0.35)
	sb.border_color = Color(col, 0.85 if hits else 0.3)
	sb.border_width_top = 1
	sb.border_width_bottom = 1
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 10
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var step := UiKit.label("%s %d → %d" % [BuildBar.school_name(school), from, to], 20, col.lightened(0.2) if hits else UiKit.TEXT)
	step.theme_type_variation = &"HeaderLabel"
	line.add_child(step)
	if hits:
		var on := UiKit.label("켜진다", 14, col.lightened(0.35))
		on.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		on.size_flags_vertical = Control.SIZE_FILL
		line.add_child(on)
	v.add_child(line)
	if unlock == "" and not hits:
		var next: int = 0
		for k in BuildBar.TIERS:
			if k > to:
				next = k
				break
		unlock = ("%d 더 모으면 다음 단계" % (next - to)) if next > 0 else "이미 끝 단계"
	if unlock != "":
		var u := UiKit.label(unlock, 15, UiKit.TEXT if hits else UiKit.MUTED)
		u.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		u.custom_minimum_size = Vector2(CARD_W - 64.0, 0)
		v.add_child(u)
	return p


## 확인 그림용: 카드 i를 마우스를 올린 모습으로.
func pose_hover(i: int, tilt: float) -> void:
	_t = guard
	modulate.a = 1.0
	(_dim.material as ShaderMaterial).set_shader_parameter("dim", 1.0)
	for k in _cards.size():
		_cards[k].modulate.a = 1.0
		var ct := _cards[k].get_node_or_null("CardTilt") as CardTilt
		if ct:
			ct.pose(tilt if k == i else 0.0, 1.0 if k == i else 0.0)
