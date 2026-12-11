class_name LevelCard
extends CanvasLayer
## 레벨 업·숙련 단 업 카드: 싸움이 끝나고 오른 게 있으면 결과 판 위에 뜬다. 아무 데나 누르면 닫힌다.
## 내용은 Level.gain()이 돌려준 것(보상은 이미 저장에 들어가 있다).

var _root: Control
var _closing: bool = false


## 오른 게 없으면 아무것도 안 띄운다.
static func pop(parent: Node, r: Dictionary) -> void:
	if (r.get("ups", []) as Array).is_empty() and (r.get("m_ups", []) as Array).is_empty():
		return
	var c: LevelCard = LevelCard.new()
	c.layer = 60
	parent.add_child(c)
	c._build(r)


func _build(r: Dictionary) -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = UiTheme.get_theme()
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.gui_input.connect(_on_input)
	add_child(_root)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.05, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", UiTheme.box(Color("1b1c2a"), UiTheme.ACCENT, 28))
	center.add_child(panel)
	var col: VBoxContainer = VBoxContainer.new()
	col.custom_minimum_size = Vector2(540, 0)
	col.add_theme_constant_override("separation", 10)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(col)

	var ups: Array = r.get("ups", [])
	var m_ups: Array = r.get("m_ups", [])
	var coins: int = 0
	var scrolls: int = 0
	var gifts: PackedStringArray = []
	if not ups.is_empty():
		col.add_child(_line("레벨 업!", 46, UiTheme.ACCENT))
		col.add_child(_line("검객 레벨 %d · %s" % [int(r["lv"]), Level.title(int(r["lv"]))], 26, UiTheme.TEXT))
		for u: Dictionary in ups:
			coins += int(u["coins"])
			scrolls += int(u["scrolls"])
			if String(u["title"]) != "":
				gifts.append("새 칭호 「%s」" % String(u["title"]))
			if String(u["item"]) != "":
				gifts.append(_item_name(String(u["item"])) + " 열림")
	if not m_ups.is_empty():
		if not ups.is_empty():
			col.add_child(HSeparator.new())
		col.add_child(_line("숙련 %d단" % int(r["m"]), 38 if ups.is_empty() else 30, Color("8fd3ff")))
		col.add_child(_line("「%s」이(가) 손에 더 익었다" % String(r["sword"]), 22, UiTheme.TEXT))
		for u: Dictionary in m_ups:
			coins += int(u["coins"])
			scrolls += int(u["scrolls"])
			if String(u["epithet"]) != "":
				gifts.append("검 별칭 「%s」" % String(u["epithet"]))
			if String(u["item"]) != "":
				gifts.append(_item_name(String(u["item"])) + " 열림 (검 빛 색을 따른다)")
	col.add_child(HSeparator.new())
	col.add_child(_line("동전 +%d · 무료 두루마리 +%d" % [coins, scrolls], 24, UiTheme.GOOD))
	for g: String in gifts:
		col.add_child(_line(g, 24, UiTheme.ACCENT))
	col.add_child(_line("두루마리·꾸미기는 상점 → 꾸미기에서", 18, UiTheme.DIM))
	col.add_child(_line("눌러서 닫기", 18, UiTheme.DIM))

	# 튀어 오르며 나타난다
	panel.pivot_offset = Vector2(270, 160)
	panel.scale = Vector2(0.7, 0.7)
	_root.modulate.a = 0.0
	var tw: Tween = _root.create_tween().set_parallel(true)
	tw.tween_property(_root, "modulate:a", 1.0, 0.18)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	panel.resized.connect(func() -> void: panel.pivot_offset = panel.size * 0.5)


func _item_name(key: String) -> String:
	var it: Dictionary = Wardrobe.item(key)
	var kind: String = "망토" if key.begins_with("cape:") else "검 빛"
	return "%s 「%s」" % [kind, String(it.get("name", key))]


func _line(t: String, sz: int, c: Color) -> Label:
	var l: Label = UiTheme.label(t, sz, c)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _on_input(e: InputEvent) -> void:
	if _closing:
		return
	if (e is InputEventMouseButton and (e as InputEventMouseButton).pressed) or (e is InputEventScreenTouch and (e as InputEventScreenTouch).pressed):
		_closing = true
		_root.accept_event()
		var tw: Tween = _root.create_tween()
		tw.tween_property(_root, "modulate:a", 0.0, 0.15)
		tw.tween_callback(queue_free)
