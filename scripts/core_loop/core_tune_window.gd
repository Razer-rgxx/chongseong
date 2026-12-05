class_name CoreTuneWindow
extends PanelContainer
## 시험용 수치 조절 창(F2). 결투 장면은 흘리기 틈·준비/회복·피해·휘청임·상대별 버릇, 대장간 장면은 힘 칸·망치 수.
## 슬라이더는 바로 먹는다. "저장"은 user://core_tuning.cfg에 남겨 다음 실행에도 적용, "되돌리기"는 리소스 기본값.
## 글자는 창 안에만(세계에 글자를 띄우지 않는다).

const KEY: Key = KEY_F2

var _data: CoreData
var _rows: VBoxContainer
var _status: Label


## mode: "duel"(foe 필요) 또는 "forge". 부모 CanvasLayer 아래에 F2로 켜고 끄는 창을 단다.
static func attach(parent: Node, data: CoreData, mode: String, foe: CoreFoeData = null) -> CoreTuneWindow:
	var w := CoreTuneWindow.new()
	w.name = "CoreTuneWindow"
	w._data = data
	w.visible = false
	parent.add_child(w)
	w._build(mode, foe)
	return w


func _build(mode: String, foe: CoreFoeData) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	offset_left = -430.0
	offset_right = -12.0
	offset_top = 12.0
	offset_bottom = -12.0
	add_theme_stylebox_override("panel", UiKit.style(Color(UiKit.LINE, 0.5), 1, Color(0.03, 0.025, 0.02, 0.94)))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	add_child(col)
	col.add_child(UiKit.label("수치 조절 (F2)", 20, UiKit.TITLE))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(sc)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 3)
	sc.add_child(_rows)
	if mode == "duel":
		_section("결투")
		for f in CoreTuneStore.DUEL:
			_slider(_data.tuning, f)
		if foe != null:
			_section("상대: " + foe.display_name)
			for f in CoreTuneStore.FOE:
				_slider(foe, f)
	else:
		_section("대장간")
		for f in CoreTuneStore.FORGE:
			_slider(_data.tuning, f)
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 8)
	col.add_child(btns)
	btns.add_child(UiKit.button("저장", _on_save))
	btns.add_child(UiKit.button("되돌리기", _on_reset.bind(mode, foe)))
	btns.add_child(UiKit.button("닫기", func() -> void: visible = false))
	for b in btns.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status = UiKit.label("", 14, UiKit.MUTED)
	col.add_child(_status)


func _section(t: String) -> void:
	var l := UiKit.label(t, 16, UiKit.LINE)
	l.add_theme_constant_override("line_spacing", 4)
	_rows.add_child(l)


func _slider(o: Object, f: Array) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var name := UiKit.label(f[1], 14, UiKit.TEXT)
	name.custom_minimum_size = Vector2(150, 0)
	row.add_child(name)
	var s := HSlider.new()
	s.min_value = f[2]
	s.max_value = f[3]
	s.step = f[4]
	s.value = float(o.get(f[0]))
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.custom_minimum_size = Vector2(120, 22)
	s.focus_mode = Control.FOCUS_NONE
	row.add_child(s)
	var v := UiKit.label(_fmt(s.value, f[4]), 14, UiKit.TITLE)
	v.custom_minimum_size = Vector2(44, 0)
	row.add_child(v)
	s.value_changed.connect(func(x: float) -> void:
		var cur: Variant = o.get(f[0])
		o.set(f[0], int(x) if typeof(cur) == TYPE_INT else x)
		v.text = _fmt(x, f[4]))
	s.set_meta("o", o)
	s.set_meta("p", f[0])
	_rows.add_child(row)


static func _fmt(x: float, step: float) -> String:
	return str(int(x)) if step >= 1.0 else ("%.2f" % x)


func _on_save() -> void:
	CoreTuneStore.save(_data)
	_status.text = "저장했다. 다음 실행에도 적용된다."


func _on_reset(mode: String, foe: CoreFoeData) -> void:
	CoreTuneStore.reset(_data)
	for c in get_children():
		c.queue_free()
	await get_tree().process_frame
	_build(mode, foe)
	_status.text = "기본값으로 되돌렸다."
	visible = true


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode == KEY:
		visible = not visible
		get_viewport().set_input_as_handled()
