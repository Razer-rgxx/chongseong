extends Control
## 검의 탑(세로 화면): 위에 가진 것 줄, 아래에 탭 줄(상점 · 가방 · 전투 · 검 · 설정). 탭을 누르면 가운데 화면이 바뀐다.
## 한 판 = 한 층(결투장에서 그 층 적 검객과 결투). 보상·상점 규칙은 Tower·Shop(scripts/core)에 있다.

const BATTLE_SCENE: String = "res://scenes/battle.tscn"
const TURN_SCENE: String = "res://scenes/turn.tscn"
const WARDROBE_SCENE: String = "res://scenes/wardrobe.tscn"
const FORGE_SCENE: String = "res://scenes/forge.tscn"
const TOP_H: float = 84.0
const TAB_H: float = 140.0
## 탭: id, 이름, 그림 칸(kit.png 아래 줄)
const TABS: Array = [["shop", "상점", 0], ["bag", "가방", 1], ["codex", "도감", -1], ["battle", "전투", 2], ["forge", "검", 3], ["settings", "설정", 4]]

var _pages: Dictionary = {}
var _tab_btns: Dictionary = {}
var _tab: String = ""
var _forge: Control

# 위 줄
var _top_floor: Label
var _top_xp: ProgressBar
var _top_counts: Dictionary = {}
# 전투
var _floor_label: Label
## 머리 그림(지금 층의 바이옴 배경).
var _head_pic: TextureRect
var _best_label: Label
var _notes: Label
var _go_btn: Button
var _mode_btns: Dictionary = {}
## 싸움 방식 카드: id, 이름(시련이 맨 앞 칸).
const MODES: Array = [["trial", "검의 시련"], ["tower", "검의 탑"], ["endless", "끝없는 무리"], ["turn", "턴제 결투"]]
var _mode_help: Label
var _card_box: HBoxContainer
# 상점
var _status: Label
var _shop_rows: Dictionary = {}
var _grow_rows: Dictionary = {}
var _grow_title: Label
# 가방
var _bag_box: VBoxContainer
var _codex_box: VBoxContainer
# 설정
var _key_edit: LineEdit
var _key_state: Label
var _set_status: Label
var _waiting_key: bool = false


func _ready() -> void:
	theme = UiTheme.get_theme()
	var bg: ColorRect = ColorRect.new()
	bg.color = UiTheme.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var content: Control = Control.new()
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.offset_top = TOP_H
	content.offset_bottom = -TAB_H
	add_child(content)

	_pages["battle"] = _battle_page()
	_pages["shop"] = _shop_page()
	_pages["bag"] = _bag_page()
	_pages["codex"] = _codex_page()
	_forge = (load(FORGE_SCENE) as PackedScene).instantiate()
	_forge.connect("sword_changed", _refresh)
	_pages["forge"] = _forge
	_pages["settings"] = _settings_page()
	for id: String in _pages:
		var p: Control = _pages[id]
		p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		content.add_child(p)

	add_child(_top_bar())
	add_child(_tab_bar())
	set_process(false)

	# 처음 켰고 아직 검이 없으면 먼저 "검" 탭(한 번만). 아니면 마지막에 보던 탭.
	var first: String = String(Game.get_meta("hub_tab", "battle"))
	if Game.state.sword == null and not Game.has_meta("forge_shown"):
		Game.set_meta("forge_shown", true)
		first = "forge"
	_show(first)


# ---------- 틀: 위 줄 · 탭 줄 ----------

func _top_bar() -> Control:
	var bar: PanelContainer = PanelContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_bottom = TOP_H
	var sb: StyleBoxFlat = UiTheme.box(Color("14151f"), UiTheme.LINE, 10)
	sb.border_width_left = 0
	sb.border_width_right = 0
	sb.border_width_top = 0
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	bar.add_theme_stylebox_override("panel", sb)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	bar.add_child(row)
	# 검객 레벨 · 층, 아래에 경험치 막대(누르면 가방에서 자세히)
	var lvbox: VBoxContainer = VBoxContainer.new()
	lvbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lvbox.alignment = BoxContainer.ALIGNMENT_CENTER
	lvbox.add_theme_constant_override("separation", 4)
	lvbox.mouse_filter = Control.MOUSE_FILTER_STOP
	lvbox.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			_show("bag"))
	row.add_child(lvbox)
	_top_floor = UiTheme.label("", 26, UiTheme.ACCENT, false)
	_top_floor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lvbox.add_child(_top_floor)
	_top_xp = _xp_bar(10)
	_top_xp.custom_minimum_size = Vector2(150, 10)
	_top_xp.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	lvbox.add_child(_top_xp)
	for id: String in ["coins", "shard", "ticket", "potion"]:
		var chip: HBoxContainer = HBoxContainer.new()
		chip.add_theme_constant_override("separation", 4)
		row.add_child(chip)
		var ic: TextureRect = _icon(StageTerrain.icon(id), Vector2(40, 44))
		chip.add_child(ic)
		var n: Label = UiTheme.label("", 24, UiTheme.TEXT, false)
		n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		chip.add_child(n)
		_top_counts[id] = n
	return bar


func _tab_bar() -> Control:
	var bar: PanelContainer = PanelContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -TAB_H
	var sb: StyleBoxFlat = UiTheme.box(Color("14151f"), UiTheme.LINE, 6)
	sb.border_width_left = 0
	sb.border_width_right = 0
	sb.border_width_bottom = 0
	bar.add_theme_stylebox_override("panel", sb)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	bar.add_child(row)
	for t: Array in TABS:
		var id: String = t[0]
		var big: bool = id == "battle"
		var b: Button = Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_stretch_ratio = 1.35 if big else 1.0
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func() -> void: _show(id))
		row.add_child(b)
		var vb: VBoxContainer = VBoxContainer.new()
		vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", 2)
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(vb)
		var tab_tex: Texture2D = StageTerrain.tab_icon(int(t[2])) if int(t[2]) >= 0 else _portrait("res://assets/swordsman/player.png")
		var ic: TextureRect = _icon(tab_tex, Vector2(72, 78) if big else Vector2(56, 60))
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(ic)
		var lb: Label = UiTheme.label(String(t[1]), 26 if big else 22, UiTheme.DIM, false)
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(lb)
		_tab_btns[id] = {"btn": b, "icon": ic, "label": lb, "big": big}
	return bar


func _show(id: String) -> void:
	if not _pages.has(id):
		id = "battle"
	_tab = id
	Game.set_meta("hub_tab", id)
	for k: String in _pages:
		(_pages[k] as Control).visible = k == id
	for k: String in _tab_btns:
		var on: bool = k == id
		var r: Dictionary = _tab_btns[k]
		var fill: Color = Color("2c2f45") if on else (Color("1d1f30") if r["big"] else Color(0, 0, 0, 0))
		var edge: Color = UiTheme.ACCENT if on else (UiTheme.LINE if r["big"] else Color(0, 0, 0, 0))
		var sb: StyleBoxFlat = UiTheme.box(fill, edge, 4)
		for st: String in ["normal", "hover", "pressed"]:
			(r["btn"] as Button).add_theme_stylebox_override(st, sb)
		(r["icon"] as TextureRect).modulate = Color.WHITE if on else Color(0.6, 0.6, 0.66)
		(r["label"] as Label).add_theme_color_override("font_color", UiTheme.ACCENT if on else UiTheme.DIM)
	_refresh()


# ---------- 탭 화면 ----------

func _scroll_page(margin_top: int = 24) -> Array:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 0)
	scroll.add_child(col)
	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 32)
	margin.add_theme_constant_override("margin_top", margin_top)
	margin.add_theme_constant_override("margin_bottom", 32)
	var body: VBoxContainer = VBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	margin.add_child(body)
	return [scroll, col, margin, body]


func _battle_page() -> Control:
	var parts: Array = _scroll_page()
	var col: VBoxContainer = parts[1]
	var body: VBoxContainer = parts[3]
	# 머리 그림: 노을 홀(싸움판 뒤 벽) 위에 층 번호
	var head: Control = Control.new()
	head.custom_minimum_size = Vector2(0, 300)
	head.clip_contents = true
	col.add_child(head)
	var pic: TextureRect = TextureRect.new()
	_head_pic = pic
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	head.add_child(pic)
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.04, 0.03, 0.07, 0.35)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	head.add_child(shade)
	var hcol: VBoxContainer = VBoxContainer.new()
	hcol.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hcol.offset_left = 32
	hcol.offset_top = 32
	hcol.add_theme_constant_override("separation", 0)
	head.add_child(hcol)
	hcol.add_child(UiTheme.label("검의 탑", 33, UiTheme.TEXT, false))
	_floor_label = UiTheme.label("", 88, UiTheme.ACCENT, false)
	hcol.add_child(_floor_label)
	_best_label = UiTheme.label("", 22, UiTheme.TEXT, false)
	hcol.add_child(_best_label)
	col.add_child(parts[2])

	var panel: PanelContainer = PanelContainer.new()
	body.add_child(panel)
	_card_box = HBoxContainer.new()
	_card_box.add_theme_constant_override("separation", 18)
	panel.add_child(_card_box)
	_notes = UiTheme.label("", 22, UiTheme.ACCENT)
	body.add_child(_notes)
	_go_btn = UiTheme.button("", 33)
	_go_btn.custom_minimum_size = Vector2(0, 96)
	_go_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(TURN_SCENE if Game.mode == "turn" else BATTLE_SCENE))
	body.add_child(_go_btn)
	# 싸움 방식 카드(2열 격자): 검의 시련 / 검의 탑 / 끝없는 무리
	var modes: GridContainer = GridContainer.new()
	modes.columns = 2
	modes.add_theme_constant_override("h_separation", 12)
	modes.add_theme_constant_override("v_separation", 12)
	body.add_child(modes)
	for m: Array in MODES:
		var mb: Button = UiTheme.button("", 22)
		mb.toggle_mode = true
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.custom_minimum_size = Vector2(0, 116)
		var v: VBoxContainer = VBoxContainer.new()
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.offset_left = 16
		v.offset_right = -12
		v.offset_top = 12
		v.offset_bottom = -10
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mb.add_child(v)
		var t: Label = UiTheme.label(String(m[1]), 28, UiTheme.TEXT, false)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(t)
		var sub: Label = UiTheme.label("", 18, UiTheme.DIM, true)
		sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(sub)
		mb.set_meta("sub", sub)
		var id: String = m[0]
		mb.pressed.connect(func() -> void:
			Game.mode = id
			_refresh_battle())
		modes.add_child(mb)
		_mode_btns[id] = mb
	_mode_help = UiTheme.label("", 22, UiTheme.DIM)
	body.add_child(_mode_help)
	return parts[0]


func _shop_page() -> Control:
	var parts: Array = _scroll_page()
	var col: VBoxContainer = parts[1]
	var body: VBoxContainer = parts[3]
	col.add_child(parts[2])
	body.add_child(UiTheme.label("상점", 44, UiTheme.ACCENT))
	# 꾸미기: 이펙트 두루마리 · 기술 이펙트 · 망토 · 검 빛·오라(동전 쓰는 곳)
	var deco: Button = UiTheme.button("", 22)
	deco.custom_minimum_size = Vector2(0, 120)
	deco.pressed.connect(func() -> void: get_tree().change_scene_to_file(WARDROBE_SCENE))
	var dv: VBoxContainer = VBoxContainer.new()
	dv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dv.offset_left = 20
	dv.offset_top = 16
	dv.offset_right = -16
	dv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	deco.add_child(dv)
	var dt: Label = UiTheme.label("꾸미기 · 이펙트 두루마리", 28, UiTheme.ACCENT, false)
	dt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dv.add_child(dt)
	var ds: Label = UiTheme.label("두루마리를 펴서 이펙트를 모으고 기술에 붙인다 · 망토 색 · 검 빛 색 · 오라", 18, UiTheme.DIM, true)
	ds.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dv.add_child(ds)
	body.add_child(deco)
	for it: Dictionary in Shop.ITEMS:
		body.add_child(_shop_row(it))
	# 검 단련: 들고 있는 검에 남는다(보관함에 넣어도 그대로)
	_grow_title = UiTheme.label("검 단련", 32, UiTheme.ACCENT, false)
	body.add_child(_grow_title)
	body.add_child(UiTheme.label("들고 있는 검을 키운다. 단련은 그 검에 남고, 보관함에 넣었다 다시 들어도 그대로다.", 20, UiTheme.DIM))
	for t: Dictionary in Growth.TRACKS:
		body.add_child(_grow_row(t))
	_status = UiTheme.label("", 22, UiTheme.GOOD)
	body.add_child(_status)
	return parts[0]


func _codex_page() -> Control:
	var parts: Array = _scroll_page()
	var col: VBoxContainer = parts[1]
	var body: VBoxContainer = parts[3]
	col.add_child(parts[2])
	body.add_child(UiTheme.label("도감", 44, UiTheme.ACCENT))
	_codex_box = VBoxContainer.new()
	_codex_box.add_theme_constant_override("separation", 12)
	body.add_child(_codex_box)
	return parts[0]


## 검객 그림판의 첫 칸(서기)에서 몸만 잘라 얼굴 그림으로.
func _portrait(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	var a: AtlasTexture = AtlasTexture.new()
	a.atlas = load(path)
	var k: float = FighterView.sheet_scale(a.atlas)
	a.region = Rect2(Vector2(18, 6) * k, Vector2(58, 86) * k)
	return a


func _refresh_codex() -> void:
	var st: SaveState = Game.state
	for c: Node in _codex_box.get_children():
		c.queue_free()
	# 기록
	var rec: Dictionary = st.records
	_codex_box.add_child(UiTheme.label("기록 — 최고 층 %d · 최고 콤보 %d · 벤 화살 %d · 쓰러뜨린 졸개 %d · 이긴 보스 %d" % [
		st.best_floor, int(rec.get("best_combo", 0)), int(rec.get("arrows_cut", 0)), int(rec.get("soldiers", 0)), int(rec.get("bosses", 0))], 22, UiTheme.DIM))
	# 적
	var es: Array[Dictionary] = Codex.entries()
	var met: int = 0
	for e: Dictionary in es:
		if Codex.beaten(st, String(e["id"])) > 0:
			met += 1
	_codex_box.add_child(UiTheme.label("적 (%d / %d 쓰러뜨림)" % [met, es.size()], 30, UiTheme.ACCENT, false))
	for i: int in es.size():
		_codex_box.add_child(_codex_row(es[i], i))
	# 업적
	_codex_box.add_child(UiTheme.label("업적 (%d / %d)" % [st.achieved.size(), Codex.ACHIEVEMENTS.size()], 30, UiTheme.ACCENT, false))
	for a: Dictionary in Codex.ACHIEVEMENTS:
		var done: bool = st.achieved.has(a["id"])
		var p: PanelContainer = PanelContainer.new()
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		p.add_child(row)
		var mark: Label = UiTheme.label("✓" if done else "·", 34, UiTheme.GOOD if done else UiTheme.DIM, false)
		mark.custom_minimum_size = Vector2(40, 0)
		row.add_child(mark)
		var txt: VBoxContainer = VBoxContainer.new()
		txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(txt)
		txt.add_child(UiTheme.label(String(a["name"]), 26, UiTheme.TEXT if done else UiTheme.DIM, false))
		txt.add_child(UiTheme.label(String(a["desc"]), 20, UiTheme.DIM))
		var rw: Dictionary = a["reward"]
		row.add_child(UiTheme.label(("동전 %d" % int(rw["coins"])) if rw.has("coins") else ("변경권 %d" % int(rw.get("tickets", 0))), 22, UiTheme.ACCENT if not done else UiTheme.DIM, false))
		_codex_box.add_child(p)


func _codex_row(e: Dictionary, i: int) -> PanelContainer:
	var st: SaveState = Game.state
	var id: String = e["id"]
	var seen: bool = Codex.seen(st, id)
	var n: int = Codex.beaten(st, id)
	var p: PanelContainer = PanelContainer.new()
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	p.add_child(row)
	var ic: TextureRect = _icon(_portrait(String(e["sprite"])), Vector2(72, 122))
	ic.modulate = Color.WHITE if seen else Color(0, 0, 0, 0.85)
	row.add_child(ic)
	var txt: VBoxContainer = VBoxContainer.new()
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(txt)
	var where: String = "졸개" if e["kind"] == "soldier" else "보스 · %d층부터" % (i - 2)
	txt.add_child(UiTheme.label(String(e["name"]) if seen else "???", 28, UiTheme.TEXT if seen else UiTheme.DIM, false))
	txt.add_child(UiTheme.label(where, 20, UiTheme.ACCENT, false))
	txt.add_child(UiTheme.label(String(e["desc"]) if seen else "아직 만나지 못했다.", 20, UiTheme.DIM))
	row.add_child(UiTheme.label("%d번 쓰러뜨림" % n if n > 0 else ("만남" if seen else ""), 22, UiTheme.GOOD if n > 0 else UiTheme.DIM, false))
	return p


func _bag_page() -> Control:
	var parts: Array = _scroll_page()
	var col: VBoxContainer = parts[1]
	var body: VBoxContainer = parts[3]
	col.add_child(parts[2])
	body.add_child(UiTheme.label("가방", 44, UiTheme.ACCENT))
	_bag_box = VBoxContainer.new()
	_bag_box.add_theme_constant_override("separation", 14)
	body.add_child(_bag_box)
	return parts[0]


func _settings_page() -> Control:
	var parts: Array = _scroll_page()
	var col: VBoxContainer = parts[1]
	var body: VBoxContainer = parts[3]
	col.add_child(parts[2])
	body.add_child(UiTheme.label("설정", 44, UiTheme.ACCENT))
	body.add_child(UiTheme.label("Claude API 키", 26, UiTheme.TEXT, false))
	body.add_child(UiTheme.label("검을 새길 때 쓴다. 이 기기 안(user://api_key.txt)에만 저장한다. 없으면 기본 검.", 20, UiTheme.DIM))
	if OS.has_feature("web"):
		body.add_child(UiTheme.label("웹: 키가 있으면 브라우저에서 바로 부른다. claude.ai 링크 안에서는 다른 주소가 막혀 있어, 키가 없거나 안 되면 보는 사람의 Claude 계정으로 새긴다(처음에 허락 한 번).", 20, UiTheme.DIM))
	# API 키: 붙여 넣으면 user://api_key.txt 에만 저장(코드·git에 넣지 않음). 화면엔 가려서 보인다.
	_key_state = UiTheme.label("", 22, UiTheme.DIM)
	body.add_child(_key_state)
	_key_edit = LineEdit.new()
	_key_edit.secret = true
	_key_edit.placeholder_text = "API 키 붙여 넣기"
	_key_edit.custom_minimum_size = Vector2(0, 64)
	_key_edit.add_theme_font_size_override("font_size", 22)
	_key_edit.context_menu_enabled = true
	body.add_child(_key_edit)
	var key_row: HBoxContainer = HBoxContainer.new()
	key_row.add_theme_constant_override("separation", 10)
	body.add_child(key_row)
	if WebKeyBox.available():
		# 웹: 게임 글자 칸은 브라우저 붙여넣기가 안 된다 → 페이지 위에 진짜 입력 칸을 띄운다.
		_key_edit.visible = false
		var open_btn: Button = UiTheme.button("키 넣기 (붙여넣기)", 22)
		open_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		open_btn.size_flags_stretch_ratio = 2.0
		open_btn.pressed.connect(func() -> void:
			WebKeyBox.open()
			_waiting_key = true
			set_process(true))
		key_row.add_child(open_btn)
	else:
		var paste_btn: Button = UiTheme.button("붙여넣기", 22)
		paste_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		paste_btn.pressed.connect(func() -> void:
			var clip: String = DisplayServer.clipboard_get().strip_edges()
			_key_edit.text = clip
			_set_status.text = "붙여 넣었다. 저장을 누른다." if clip != "" else "클립보드가 비어 있다")
		key_row.add_child(paste_btn)
		var key_save: Button = UiTheme.button("저장", 22)
		key_save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		key_save.pressed.connect(_on_key_save)
		key_row.add_child(key_save)
	var key_del: Button = UiTheme.button("지우기", 22)
	key_del.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	key_del.pressed.connect(func() -> void:
		ClaudeClient.save_key("")
		_key_edit.text = ""
		_set_status.text = "키를 지웠다"
		_refresh())
	key_row.add_child(key_del)
	_set_status = UiTheme.label("", 22, UiTheme.GOOD)
	body.add_child(_set_status)
	return parts[0]


func _shop_row(it: Dictionary) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	p.add_child(row)
	row.add_child(_icon(StageTerrain.icon(String(it["id"])), Vector2(72, 78)))
	var txt: VBoxContainer = VBoxContainer.new()
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(txt)
	txt.add_child(UiTheme.label(String(it["name"]), 26, UiTheme.TEXT, false))
	txt.add_child(UiTheme.label(String(it["desc"]), 20, UiTheme.DIM))
	var why: Label = UiTheme.label("", 18, UiTheme.BAD, false)
	txt.add_child(why)
	var buy: Button = UiTheme.button("%d 동전" % int(it["price"]), 22)
	buy.custom_minimum_size = Vector2(150, 72)
	buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var id: String = it["id"]
	buy.pressed.connect(func() -> void: _buy(id))
	row.add_child(buy)
	_shop_rows[id] = {"btn": buy, "why": why}
	return p


func _grow_row(t: Dictionary) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	p.add_child(row)
	var txt: VBoxContainer = VBoxContainer.new()
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(txt)
	var name_lb: Label = UiTheme.label(String(t["name"]), 26, UiTheme.TEXT, false)
	txt.add_child(name_lb)
	txt.add_child(UiTheme.label(String(t["desc"]), 20, UiTheme.DIM))
	var why: Label = UiTheme.label("", 18, UiTheme.BAD, false)
	txt.add_child(why)
	var buy: Button = UiTheme.button("", 22)
	buy.custom_minimum_size = Vector2(150, 72)
	buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var id: String = t["id"]
	buy.pressed.connect(func() -> void: _grow(id))
	row.add_child(buy)
	_grow_rows[id] = {"btn": buy, "why": why, "name": name_lb}
	return p


func _grow(id: String) -> void:
	if Growth.buy(Game.state, id, Game.table):
		Game.save()
		_status.text = "단련했다: %s %d단" % [String(Growth.track(id)["name"]), Growth.level(Game.state.sword, id)]
	_refresh()


## 얇은 경험치 막대.
func _xp_bar(h: int, fill: Color = UiTheme.ACCENT) -> ProgressBar:
	var bar: ProgressBar = ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, h)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg: StyleBoxFlat = UiTheme.box(Color("2a2b3c"), Color("2a2b3c"), 0)
	bg.set_corner_radius_all(h / 2)
	var fg: StyleBoxFlat = UiTheme.box(fill, fill, 0)
	fg.set_corner_radius_all(h / 2)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)
	return bar


func _icon(tex: Texture2D, sz: Vector2) -> TextureRect:
	var ic: TextureRect = TextureRect.new()
	ic.texture = tex
	ic.custom_minimum_size = sz
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return ic


func _buy(id: String) -> void:
	if Shop.buy(Game.state, id, Game.today()):
		Game.save()
		_status.text = "샀다: %s" % String(Shop.item(id)["name"])
	_refresh()


## 웹: 페이지 위 입력 칸이 닫히기를 기다렸다가 키를 저장한다.
func _process(_delta: float) -> void:
	if not _waiting_key:
		set_process(false)
		return
	var r: Dictionary = WebKeyBox.poll()
	if not r["done"]:
		return
	_waiting_key = false
	set_process(false)
	var k: Variant = r.get("key")
	if k == null:
		return
	if String(k).strip_edges().is_empty():
		_set_status.text = "빈 칸이라 저장하지 않았다"
		return
	_set_status.text = "키를 저장했다" if ClaudeClient.save_key(String(k)) else "키를 저장하지 못했다"
	_refresh()


func _on_key_save() -> void:
	if _key_edit.text.strip_edges().is_empty():
		return
	_set_status.text = "키를 저장했다" if ClaudeClient.save_key(_key_edit.text) else "키를 저장하지 못했다"
	_key_edit.text = ""
	_refresh()


# ---------- 새로 고침 ----------

func _refresh() -> void:
	var st: SaveState = Game.state
	_top_floor.text = "Lv %d · %d층" % [st.lv, st.floor_no]
	_top_xp.max_value = Level.need(st.lv)
	_top_xp.value = st.xp if st.lv < Level.MAX_LV else Level.need(st.lv)
	(_top_counts["coins"] as Label).text = str(st.coins)
	(_top_counts["shard"] as Label).text = "%d/%d" % [st.shards, Tower.SHARDS_PER_TICKET]
	(_top_counts["ticket"] as Label).text = str(st.tickets)
	(_top_counts["potion"] as Label).text = str(st.potions)
	match _tab:
		"battle":
			_refresh_battle()
		"shop":
			_refresh_shop()
		"bag":
			_refresh_bag()
		"codex":
			_refresh_codex()
		"forge":
			_forge.call("refresh")
		"settings":
			_key_state.text = "API 키: 있음" if ClaudeClient.has_key() else "API 키: 없음"


func _notes_list() -> PackedStringArray:
	var st: SaveState = Game.state
	var notes: PackedStringArray = []
	if st.pending_stun > 0:
		notes.append("다음 판 시작 %s초 기절" % String.num(RuleWords.seconds("next_fight_stun", st.pending_stun), 1).trim_suffix(".0"))
	if st.crack.max() > 0:
		notes.append("검에 금: 기술 세기 %s" % ", ".join(st.crack.map(func(c: int) -> String: return "-%d" % c)))
	return notes


func _refresh_battle() -> void:
	var st: SaveState = Game.state
	var sword: SwordData = Game.current_sword()
	var endless: bool = Game.mode == "endless"
	var trial: Gauntlet = Game.gauntlet if Game.gauntlet != null and not Game.gauntlet.over else null
	for id: String in _mode_btns:
		(_mode_btns[id] as Button).button_pressed = id == Game.mode
	var subs: Dictionary = {
		"trial": ("이어서: %d/%d판 · 목숨 %d" % [trial.round_no, Gauntlet.ROUNDS, trial.lives]) if trial != null else "목숨 3 · 결투 7판 · 최고 %d판" % st.trial_best,
		"tower": "%d층 · %s" % [st.floor_no, Biome.name_of(Biome.for_floor(st.floor_no))],
		"endless": "최고 %d무리" % st.best_waves,
		"turn": ("이어서: %d연승 중" % Game.turn_run.wins) if Game.turn_run != null and not Game.turn_run.over else "최고 %d연승" % st.turn_best,
	}
	for id: String in _mode_btns:
		((_mode_btns[id] as Button).get_meta("sub") as Label).text = String(subs[id])
	var head_biome: String = "castle" if endless or Game.mode == "turn" else Biome.for_floor(st.floor_no)
	if Game.mode == "trial":
		head_biome = trial.biome if trial != null else "castle"
	var head_path: String = BiomeLook.arena_path(head_biome, "far")
	_head_pic.texture = load(head_path) if ResourceLoader.exists(head_path) else null
	if Game.mode == "trial":
		_floor_label.text = "검의 시련"
		_best_label.text = "이긴 판 최고 %d · 7판 다 깬 횟수 %d" % [st.trial_best, st.trial_clears]
		if trial != null:
			_go_btn.text = "시련 이어서 (%d/%d판 · 목숨 %d)" % [trial.round_no, Gauntlet.ROUNDS, trial.lives]
		else:
			_go_btn.text = "시련에 들어간다"
		_mode_help.text = "목숨 3개로 적 검객과 결투를 %d판 연달아 한다(졸개 없음). 지면 목숨 -1, 0이 되면 끝. 이길 때마다 카드 3장 중 하나: 이긴 적 검의 기술을 내 4·5번째 기술로 붙이거나, 내 기술 강화(1단 위력 +30%%, 2단 재사용 대기 -30%%, 3단 대가 시간 -40%%). 마지막 판은 바이옴 보스 검. 시련에서 얻은 건 끝나면 사라진다." % Gauntlet.ROUNDS
	elif Game.mode == "turn":
		var tr: TurnRun = Game.turn_run if Game.turn_run != null and not Game.turn_run.over else null
		_floor_label.text = "턴제 결투"
		_best_label.text = "최고 %d연승" % st.turn_best
		_go_btn.text = ("이어서 (%d연승 중)" % tr.wins) if tr != null else "결투를 신청한다"
		_mode_help.text = "한 턴씩 주고받는 결투. 나와 적이 몰래 행동을 하나씩 고르고 동시에 드러난다: 막기는 베기를 튕겨내고, 베기는 느린 강베기를 끊고, 강베기는 막기를 부순다. 구르기는 다 피하지만 두 턴 연달아 못 한다. 적은 내 버릇을 읽으니 섞어 써라. 자세가 꽉 차면 무너져 한 턴 쉬고 피해 2배. 모으는 기술은 쳐서 끊는다. 질 때까지 연승, 이긴 판마다 동전 %d." % TurnRun.COINS_PER_WIN
	elif endless:
		_floor_label.text = "끝없는 무리"
		_best_label.text = "가장 많이 버틴 무리 %d · 깬 가장 높은 층 %d" % [st.best_waves, st.best_floor]
		_go_btn.text = "무리 속으로 들어간다"
		_mode_help.text = "졸개 무리가 끝없이 몰려오고 갈수록 많아지고 단단해진다. %d번째 무리마다 보스 검객(쓰러뜨릴 때마다 더 세짐). 쓰러질 때까지 버틴 무리 수가 기록이고, 버틴 무리·보스만큼 동전." % Endless.BOSS_EVERY
	else:
		var bi: String = Biome.for_floor(st.floor_no)
		_floor_label.text = "%d층" % st.floor_no
		_best_label.text = "%s%s · 깬 가장 높은 층 %d · 싸움 %d번, %d번 이김" % [Biome.name_of(bi), (" (%s)" % Biome.note_of(bi)) if Biome.note_of(bi) != "" else "", st.best_floor, st.battles, st.wins]
		_go_btn.text = "%d층으로 올라간다" % st.floor_no
		_mode_help.text = "층에 들어가면 그 층의 검객과 바로 결투. 층마다 상대 검이 바뀌고 조금씩 세진다. 이기면 다음 층, 동전, 변경권 조각."
	var notes: PackedStringArray = _notes_list()
	_notes.text = "\n".join(notes)
	_notes.visible = not notes.is_empty()
	for c: Node in _card_box.get_children():
		c.queue_free()
	var card: SwordCard = SwordCard.new()
	card.setup(sword.design, sword.engrave, 2)
	_card_box.add_child(card)
	var info: VBoxContainer = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_card_box.add_child(info)
	info.add_child(UiTheme.label(Level.sword_title(sword) + ("" if st.sword != null else " (기본 검)"), 26, UiTheme.ACCENT))
	if st.sword != null:
		var m: int = Level.mastery_of(sword.mastery_xp)
		var pg: Vector2i = Level.mastery_progress(sword.mastery_xp)
		info.add_child(UiTheme.label("숙련 %d/%d단 %s" % [m, Level.MAX_MASTERY, ("· 다음 단까지 %d" % (pg.y - pg.x)) if m < Level.MAX_MASTERY else "· 끝까지 익혔다"], 20, Color("8fd3ff")))
	if Growth.describe(sword) != "":
		info.add_child(UiTheme.label("단련: " + Growth.describe(sword), 20, UiTheme.GOOD))
	for i: int in 3:
		var sk: SwordData.Skill = sword.skills[i]
		info.add_child(UiTheme.label("%s — %s" % [sk.name, UiTheme.skill_summary(sk)], 20, UiTheme.TEXT))


func _refresh_shop() -> void:
	for id: String in _shop_rows:
		var why: String = Shop.why_not(Game.state, id, Game.today())
		var r: Dictionary = _shop_rows[id]
		(r["btn"] as Button).disabled = why != ""
		(r["why"] as Label).text = why
		(r["why"] as Label).visible = why != ""
	var sw: SwordData = Game.state.sword
	_grow_title.text = "검 단련 — %s" % (sw.name if sw != null else "기본 검")
	for id: String in _grow_rows:
		var t: Dictionary = Growth.track(id)
		var g: Dictionary = _grow_rows[id]
		var lv: int = Growth.level(sw, id)
		var pr: int = Growth.price(sw, id) if sw != null else int(t["prices"][0])
		(g["name"] as Label).text = "%s  %d/%d" % [String(t["name"]), lv, int(t["max"])]
		(g["btn"] as Button).text = "%d 동전" % pr if pr >= 0 else "끝"
		var why: String = Growth.why_not(Game.state, id)
		(g["btn"] as Button).disabled = why != ""
		(g["why"] as Label).text = why if why != "다 올림" else ""
		(g["why"] as Label).visible = why != "" and why != "다 올림"


## 가방 맨 위: 검객 레벨 · 칭호 · 경험치 · 다음 보상 · 무료 두루마리.
func _level_panel() -> PanelContainer:
	var st: SaveState = Game.state
	var p: PanelContainer = PanelContainer.new()
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	var head: HBoxContainer = HBoxContainer.new()
	v.add_child(head)
	var nm: Label = UiTheme.label("검객 레벨 %d" % st.lv, 30, UiTheme.ACCENT, false)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(nm)
	head.add_child(UiTheme.label("「%s」" % Level.title(st.lv), 26, UiTheme.TEXT, false))
	var bar: ProgressBar = _xp_bar(14)
	bar.max_value = Level.need(st.lv)
	bar.value = st.xp if st.lv < Level.MAX_LV else Level.need(st.lv)
	v.add_child(bar)
	if st.lv >= Level.MAX_LV:
		v.add_child(UiTheme.label("끝 레벨", 20, UiTheme.DIM))
	else:
		var nx: Dictionary = Level.level_reward(st.lv + 1)
		var gifts: PackedStringArray = ["동전 %d" % int(nx["coins"]), "무료 두루마리 %d" % int(nx["scrolls"])]
		if String(nx["item"]) != "":
			gifts.append(("망토" if String(nx["item"]).begins_with("cape:") else "검 빛") + " 「%s」" % String(Wardrobe.item(String(nx["item"]))["name"]))
		if String(nx["title"]) != "":
			gifts.append("칭호 「%s」" % String(nx["title"]))
		v.add_child(UiTheme.label("경험치 %d / %d · 다음 레벨: %s" % [st.xp, Level.need(st.lv), ", ".join(gifts)], 20, UiTheme.DIM))
	v.add_child(UiTheme.label("어느 모드든 싸움이 끝나면 경험치. 든 검(새긴 검)은 숙련도도 함께 오른다(5·10단 별칭, 10단 한몸 망토). 보상은 꾸미기뿐, 싸움 숫자는 그대로.", 18, UiTheme.DIM))
	if st.free_scrolls > 0:
		v.add_child(UiTheme.label("무료 두루마리 %d장 — 상점 → 꾸미기에서 편다" % st.free_scrolls, 22, UiTheme.GOOD))
	return p


func _refresh_bag() -> void:
	var st: SaveState = Game.state
	for c: Node in _bag_box.get_children():
		c.queue_free()
	_bag_box.add_child(_level_panel())
	var rows: Array = [
		["potion", "회복약", "%d / %d" % [st.potions, Shop.MAX_POTIONS], "한 층에 %d번까지. 약 단추(P)로 마신다." % Tower.POTIONS_PER_RUN],
		["ticket", "새김 변경권", str(st.tickets), "\"검\" 탭에서 검을 다시 새길 때 하나 쓴다."],
		["shard", "변경권 조각", "%d / %d" % [st.shards, Tower.SHARDS_PER_TICKET], "층을 깰 때마다 하나. %d개면 변경권 하나." % Tower.SHARDS_PER_TICKET],
		["coins", "동전", str(st.coins), "층을 깨면 받는다. 상점에서 쓴다."],
	]
	for r: Array in rows:
		var p: PanelContainer = PanelContainer.new()
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		p.add_child(row)
		row.add_child(_icon(StageTerrain.icon(String(r[0])), Vector2(72, 78)))
		var txt: VBoxContainer = VBoxContainer.new()
		txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(txt)
		txt.add_child(UiTheme.label(String(r[1]), 26, UiTheme.TEXT, false))
		txt.add_child(UiTheme.label(String(r[3]), 20, UiTheme.DIM))
		var n: Label = UiTheme.label(String(r[2]), 33, UiTheme.ACCENT, false)
		n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(n)
		_bag_box.add_child(p)
	var notes: PackedStringArray = _notes_list()
	if not notes.is_empty():
		_bag_box.add_child(UiTheme.label("검에 걸린 것", 26, UiTheme.TEXT, false))
		_bag_box.add_child(UiTheme.label("\n".join(notes), 22, UiTheme.ACCENT))
