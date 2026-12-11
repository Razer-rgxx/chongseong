extends Control
## 꾸미기 화면(세로): 동전으로 이펙트 두루마리를 펴고, 모은 이펙트를 기술에 붙이고, 망토·검 빛·오라를 바꾼다.
## 규칙(값·뽑기·저장)은 Wardrobe(scripts/core)에 있고, 여기는 보여 주고 누른 것을 넘기기만 한다.
## 위: 미리 보기(주인공이 서 있다가 가끔 벤다, 고른 이펙트를 튼다) / 가운데 칸 4개 / 아래: 칸 내용.

const TOWER_SCENE: String = "res://scenes/tower.tscn"
const PLAYER_TEX: String = "res://assets/swordsman/player.png"
const PREVIEW_H: float = 300.0
const PAGE: int = 12
const TABS: Array = [["scroll", "두루마리"], ["skill", "기술 이펙트"], ["cape", "망토"], ["sword", "검 빛·오라"]]


## 이펙트 하나를 되풀이해 트는 칸(모은 이펙트 고르기·뽑은 결과).
class FxCell:
	extends Control
	var fx_index: int = -1
	var _fx: FxSheet = null
	var _left: float = 0.0
	var cap: float = 70.0

	func _init(idx: int, sz: Vector2, p_cap: float) -> void:
		fx_index = idx
		cap = p_cap
		custom_minimum_size = sz
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_left -= delta
		if _left <= 0.0 or _fx == null or not is_instance_valid(_fx):
			if _fx != null and is_instance_valid(_fx):
				_fx.queue_free()
			_fx = FxSheet.new()
			_fx.setup(fx_index, 1, cap)
			# 작은 그림도 칸에 맞게 키운다(점 그림이라 정수 배에 가깝게)
			var b: Dictionary = FxCatalog.base_of(fx_index)
			if not b.is_empty():
				var k: float = cap / maxf(1.0, maxf(float(b["w"]), float(b["h"])))
				_fx.scale = Vector2(k, k)
			_fx.position = Vector2(size.x * 0.5, size.y * (0.82 if FxSheet.grounded(fx_index) else 0.5))
			_fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			add_child(_fx)
			_left = 1.7


var _coins: Label
var _status: Label
var _stage: Control
var _view: FighterView
var _pup: Fighter
var _pup_acc: float = 0.0
var _slash_left: float = 2.0
var _tab: String = "scroll"
var _tab_btns: Dictionary = {}
var _body: VBoxContainer
## 기술 이펙트 칸: 고르는 중인 기술(-1이면 목록), 모은 이펙트 쪽수
var _pick_skill: int = -1
var _page: int = 0
var _last_draw: Array[Dictionary] = []


func _ready() -> void:
	theme = UiTheme.get_theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if Game.state.sword == null:
		Game.state.set_sword(DefaultSword.make(Game.table))
	var bg: ColorRect = ColorRect.new()
	bg.color = UiTheme.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var col: VBoxContainer = VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.add_theme_constant_override("separation", 0)
	add_child(col)
	col.add_child(_top_bar())
	col.add_child(_preview())
	col.add_child(_tab_row())
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	var margin: MarginContainer = MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	scroll.add_child(margin)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 14)
	margin.add_child(_body)
	_status = UiTheme.label("", 20, UiTheme.GOOD, false)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.custom_minimum_size = Vector2(0, 34)
	col.add_child(_status)
	_show(String(Game.get_meta("wardrobe_tab", "scroll")))


func _top_bar() -> Control:
	var bar: PanelContainer = PanelContainer.new()
	var sb: StyleBoxFlat = UiTheme.box(Color("14151f"), UiTheme.LINE, 10)
	sb.border_width_left = 0
	sb.border_width_right = 0
	sb.border_width_top = 0
	sb.content_margin_left = 16
	sb.content_margin_right = 20
	bar.add_theme_stylebox_override("panel", sb)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	bar.add_child(row)
	var back: Button = UiTheme.button("돌아가기", 20)
	back.custom_minimum_size = Vector2(130, 56)
	back.pressed.connect(func() -> void:
		Game.save()
		get_tree().change_scene_to_file(TOWER_SCENE))
	row.add_child(back)
	var t: Label = UiTheme.label("꾸미기", 30, UiTheme.ACCENT, false)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(t)
	var chip: HBoxContainer = HBoxContainer.new()
	chip.add_theme_constant_override("separation", 4)
	chip.custom_minimum_size = Vector2(130, 0)
	chip.alignment = BoxContainer.ALIGNMENT_END
	row.add_child(chip)
	var ic: TextureRect = TextureRect.new()
	ic.texture = StageTerrain.icon("coins")
	ic.custom_minimum_size = Vector2(36, 40)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	chip.add_child(ic)
	_coins = UiTheme.label("", 24, UiTheme.TEXT, false)
	_coins.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	chip.add_child(_coins)
	return bar


## 미리 보기: 결투장 뒤 벽 앞에 주인공(망토·검 빛·오라가 바로 보인다).
func _preview() -> Control:
	_stage = Control.new()
	_stage.custom_minimum_size = Vector2(0, PREVIEW_H)
	_stage.clip_contents = true
	var pic: TextureRect = TextureRect.new()
	var path: String = BiomeLook.arena_path("castle", "far")
	pic.texture = load(path) if ResourceLoader.exists(path) else null
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pic.modulate = Color(0.6, 0.6, 0.7)
	_stage.add_child(pic)
	_build_view()
	return _stage


func _build_view() -> void:
	if _view != null and is_instance_valid(_view):
		_view.queue_free()
	var sw: SwordData = Game.state.sword
	_pup = Fighter.new("나", sw, 0.0, 1, 30)
	_view = FighterView.new()
	_view.setup(_pup, load(PLAYER_TEX), sw.engrave)
	_view.set_cape(Wardrobe.cape_look(Game.state))
	_view.scale = Vector2(2.4, 2.4)
	_view.position = Vector2(300, PREVIEW_H - 28)
	_stage.add_child(_view)


func _tab_row() -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	for t: Array in TABS:
		var id: String = t[0]
		var b: Button = UiTheme.button(String(t[1]), 20)
		b.custom_minimum_size = Vector2(0, 64)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func() -> void: _show(id))
		row.add_child(b)
		_tab_btns[id] = b
	return row


func _show(id: String) -> void:
	_tab = id if _tab_btns.has(id) else "scroll"
	Game.set_meta("wardrobe_tab", _tab)
	for k: String in _tab_btns:
		var on: bool = k == _tab
		var sb: StyleBoxFlat = UiTheme.box(Color("2c2f45") if on else Color("191a28"), UiTheme.ACCENT if on else UiTheme.LINE, 4)
		for st: String in ["normal", "hover", "pressed"]:
			(_tab_btns[k] as Button).add_theme_stylebox_override(st, sb)
		(_tab_btns[k] as Button).add_theme_color_override("font_color", UiTheme.ACCENT if on else UiTheme.DIM)
	_refresh()


func _refresh() -> void:
	_coins.text = str(Game.state.coins)
	for c: Node in _body.get_children():
		c.queue_free()
	match _tab:
		"scroll":
			_scroll_page()
		"skill":
			_skill_page()
		"cape":
			_cape_page()
		"sword":
			_sword_page()


func _say(text: String, good: bool = true) -> void:
	_status.text = text
	_status.add_theme_color_override("font_color", UiTheme.GOOD if good else UiTheme.BAD)


func _process(delta: float) -> void:
	if _pup == null:
		return
	_pup_acc += delta
	while _pup_acc >= 1.0 / 60.0:
		_pup_acc -= 1.0 / 60.0
		_pup.state_t += 1
	# 가끔 벤다(검 빛 색이 베기 궤적·잔상에 보이게)
	_slash_left -= delta
	if _slash_left <= 0.0:
		if _pup.state == "slash":
			_pup.state = "idle"
			_slash_left = 2.2
		else:
			_pup.state = "slash"
			_pup.slash_kind = ["down", "side", "thrust"][randi() % 3]
			_slash_left = 0.5
		_pup.state_t = 0
	if is_instance_valid(_view):
		_view.refresh(delta)


## 미리 보기에 이펙트를 튼다(주인공 앞).
func _preview_fx(idx: int) -> void:
	if idx < 0:
		return
	var fx: FxSheet = FxSheet.new()
	fx.setup(idx, 1, 110.0)
	fx.scale *= 2.0
	var feet: bool = FxSheet.grounded(idx)
	fx.position = Vector2(470, PREVIEW_H - 28 - (0.0 if feet else 80.0))
	_stage.add_child(fx)
	_pup.state = "cast"
	_pup.state_t = 0
	_slash_left = 1.0


# ---------- 칸: 두루마리 ----------

func _scroll_page() -> void:
	var st: SaveState = Game.state
	var card: PanelContainer = _panel()
	_body.add_child(card)
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)
	v.add_child(UiTheme.label("이펙트 두루마리", 30, UiTheme.ACCENT, false))
	v.add_child(UiTheme.label("펴면 이펙트 2000개 중 하나가 나온다. 그린 이펙트는 희귀(%d%%). 모은 이펙트는 '기술 이펙트' 칸에서 아무 기술에나 붙인다. 겹치면 동전 %d을 돌려준다." % [roundi(Wardrobe.RARE_CHANCE * 100), Wardrobe.DUP_REFUND], 18, UiTheme.DIM))
	v.add_child(UiTheme.label("모은 이펙트 %d / %d" % [st.fx_owned.size(), FxCatalog.count()], 20, UiTheme.TEXT, false))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	if st.free_scrolls > 0:
		var fb: Button = UiTheme.button("무료 %d장 펴기" % mini(10, st.free_scrolls), 24)
		fb.custom_minimum_size = Vector2(0, 80)
		fb.add_theme_color_override("font_color", UiTheme.GOOD)
		fb.pressed.connect(func() -> void: _open_scrolls(mini(10, Game.state.free_scrolls), true))
		v.add_child(fb)
	for n: int in [1, 10]:
		var b: Button = UiTheme.button("%d장 · 동전 %d" % [n, Wardrobe.scroll_price(n)], 22)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 80)
		b.disabled = not Wardrobe.can_draw(st, n)
		b.pressed.connect(func() -> void: _open_scrolls(n))
		row.add_child(b)
	if not _last_draw.is_empty():
		_body.add_child(UiTheme.label("방금 편 두루마리", 22, UiTheme.TEXT, false))
		var grid: GridContainer = GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 10)
		_body.add_child(grid)
		for r: Dictionary in _last_draw:
			var tag: String = "새것" if bool(r["new"]) else "겹침 +%d" % Wardrobe.DUP_REFUND
			if bool(r["rare"]):
				tag = "희귀 · " + tag
			grid.add_child(_fx_card(int(r["fx"]), String(r["name"]), tag, UiTheme.ACCENT if bool(r["rare"]) else (UiTheme.GOOD if bool(r["new"]) else UiTheme.DIM), Callable()))


func _open_scrolls(n: int, free: bool = false) -> void:
	var got: Array[Dictionary] = Wardrobe.draw_free(Game.state, n) if free else Wardrobe.draw(Game.state, n)
	if got.is_empty():
		_say("무료 두루마리 없음" if free else "동전 모자람", false)
		return
	Game.save()
	_last_draw = got
	var fresh: int = 0
	var rare: int = 0
	for r: Dictionary in got:
		fresh += 1 if bool(r["new"]) else 0
		rare += 1 if bool(r["rare"]) else 0
	_say("새 이펙트 %d개%s" % [fresh, (" · 희귀 %d" % rare) if rare > 0 else ""])
	_preview_fx(int(got[got.size() - 1]["fx"]))
	_refresh()


## 이펙트 카드: 되풀이 미리 보기 + 이름 + 꼬리표. on_press가 있으면 눌러서 고른다.
func _fx_card(idx: int, nm: String, tag: String, tag_col: Color, on_press: Callable) -> Control:
	var b: Button = Button.new()
	b.custom_minimum_size = Vector2(0, 186)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	b.clip_contents = true
	if on_press.is_valid():
		b.pressed.connect(on_press)
	else:
		b.pressed.connect(func() -> void: _preview_fx(idx))
	var v: VBoxContainer = VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 6
	v.offset_right = -6
	v.offset_top = 6
	v.offset_bottom = -6
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var cell: FxCell = FxCell.new(idx, Vector2(0, 112), 112.0)
	v.add_child(cell)
	var l: Label = UiTheme.label(nm, 16, UiTheme.TEXT, false)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(l)
	if tag != "":
		var t: Label = UiTheme.label(tag, 14, tag_col, false)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(t)
	return b


# ---------- 칸: 기술 이펙트 ----------

func _skill_page() -> void:
	var sw: SwordData = Game.state.sword
	if _pick_skill >= 0 and _pick_skill < sw.skills.size():
		_picker_page(_pick_skill)
		return
	_body.add_child(UiTheme.label("%s — 기술마다 이펙트를 고른다. 고른 이펙트는 이 검에 남는다(싸움은 그대로, 보이는 것만)." % sw.name, 18, UiTheme.DIM))
	for k: int in sw.skills.size():
		var sk: SwordData.Skill = sw.skills[k]
		var p: PanelContainer = _panel()
		_body.add_child(p)
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		p.add_child(row)
		var cell: FxCell = FxCell.new(sw.skill_fx(k), Vector2(120, 108), 104.0)
		row.add_child(cell)
		var txt: VBoxContainer = VBoxContainer.new()
		txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		txt.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(txt)
		txt.add_child(UiTheme.label(sk.name, 24, UiTheme.TEXT, false))
		txt.add_child(UiTheme.label(("고른 이펙트: " if sk.fx_pick >= 0 else "자동: ") + FxCatalog.name_of(sw.skill_fx(k)), 18, UiTheme.ACCENT if sk.fx_pick >= 0 else UiTheme.DIM, false))
		var btns: VBoxContainer = VBoxContainer.new()
		btns.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(btns)
		var see: Button = UiTheme.button("보기", 18)
		see.custom_minimum_size = Vector2(110, 46)
		see.pressed.connect(func() -> void: _preview_fx(sw.skill_fx(k)))
		btns.add_child(see)
		var ch: Button = UiTheme.button("바꾸기", 18)
		ch.custom_minimum_size = Vector2(110, 46)
		ch.pressed.connect(func() -> void:
			_pick_skill = k
			_page = 0
			_refresh())
		btns.add_child(ch)
	if Game.state.fx_owned.is_empty():
		_body.add_child(UiTheme.label("아직 모은 이펙트가 없다. '두루마리' 칸에서 펴 보자.", 20, UiTheme.BAD))


func _picker_page(k: int) -> void:
	var sw: SwordData = Game.state.sword
	var head: HBoxContainer = HBoxContainer.new()
	_body.add_child(head)
	var back: Button = UiTheme.button("목록", 18)
	back.custom_minimum_size = Vector2(100, 50)
	back.pressed.connect(func() -> void:
		_pick_skill = -1
		_refresh())
	head.add_child(back)
	var t: Label = UiTheme.label("「%s」에 붙일 이펙트" % sw.skills[k].name, 22, UiTheme.ACCENT, false)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(t)
	var auto: Button = UiTheme.button("자동으로 되돌리기", 18)
	auto.custom_minimum_size = Vector2(0, 50)
	auto.disabled = sw.skills[k].fx_pick < 0
	auto.pressed.connect(func() -> void: _apply_fx(k, -1))
	_body.add_child(auto)
	var all: Array[int] = Wardrobe.owned_fx(Game.state)
	if all.is_empty():
		_body.add_child(UiTheme.label("모은 이펙트가 없다. '두루마리' 칸에서 펴 보자.", 20, UiTheme.BAD))
		return
	var pages: int = ceili(all.size() / float(PAGE))
	_page = clampi(_page, 0, pages - 1)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_body.add_child(grid)
	for j: int in range(_page * PAGE, mini(all.size(), (_page + 1) * PAGE)):
		var idx: int = all[j]
		var tag: String = "지금 붙음" if sw.skills[k].fx_pick == idx else ("희귀" if not FxCatalog.is_proc(idx) else "")
		grid.add_child(_fx_card(idx, FxCatalog.name_of(idx), tag, UiTheme.ACCENT, func() -> void: _apply_fx(k, idx)))
	if pages > 1:
		var nav: HBoxContainer = HBoxContainer.new()
		nav.add_theme_constant_override("separation", 12)
		_body.add_child(nav)
		var prev: Button = UiTheme.button("이전", 20)
		prev.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		prev.disabled = _page == 0
		prev.pressed.connect(func() -> void:
			_page -= 1
			_refresh())
		nav.add_child(prev)
		var pl: Label = UiTheme.label("%d / %d" % [_page + 1, pages], 20, UiTheme.DIM, false)
		pl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		nav.add_child(pl)
		var nxt: Button = UiTheme.button("다음", 20)
		nxt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nxt.disabled = _page >= pages - 1
		nxt.pressed.connect(func() -> void:
			_page += 1
			_refresh())
		nav.add_child(nxt)


func _apply_fx(k: int, idx: int) -> void:
	if Wardrobe.set_skill_fx(Game.state, k, idx):
		Game.save()
		var sw: SwordData = Game.state.sword
		_say("「%s」 → %s" % [sw.skills[k].name, ("자동(" + FxCatalog.name_of(sw.skill_fx(k)) + ")") if idx < 0 else FxCatalog.name_of(idx)])
		_preview_fx(sw.skill_fx(k))
		_refresh()


# ---------- 칸: 망토 · 검 빛·오라 ----------

func _cape_page() -> void:
	_body.add_child(UiTheme.label("주인공 망토 색. 한 번 사면 언제든 갈아입는다.", 18, UiTheme.DIM))
	var grid: GridContainer = _swatch_grid()
	for c0: Dictionary in Wardrobe.CAPES:
		var c: Dictionary = c0
		if c0["id"] == "bond":
			c = c0.duplicate()
			c["hue"] = float(int(Game.state.sword.design.get("glow_hue", 200)) if Game.state.sword != null else 200)
		var col: Color = Color("5a4e92") if float(c["hue"]) < 0.0 else Color.from_hsv(float(c["hue"]) / 360.0, clampf(0.6 * float(c["sat"]), 0.0, 1.0), clampf(0.5 * float(c["val"]), 0.0, 1.0))
		grid.add_child(_swatch("cape:" + String(c["id"]), String(c["name"]), col))


func _sword_page() -> void:
	var sw: SwordData = Game.state.sword
	_body.add_child(UiTheme.label("들고 있는 검(%s)의 빛 색과 오라. 빛 색은 베기 궤적·잔상·홈 빛에 보인다. 한 번 사면 어느 검에나 바른다." % sw.name, 18, UiTheme.DIM))
	_body.add_child(UiTheme.label("검 빛 색", 24, UiTheme.TEXT, false))
	var g1: GridContainer = _swatch_grid()
	for g: Dictionary in Wardrobe.GLOWS:
		g1.add_child(_swatch("glow:" + String(g["id"]), String(g["name"]), Color.from_hsv(float(g["hue"]) / 360.0, 0.72, 1.0)))
	_body.add_child(UiTheme.label("검 오라", 24, UiTheme.TEXT, false))
	var g2: GridContainer = _swatch_grid()
	var aura_cols: Array[Color] = [Color(0.3, 0.3, 0.35), Color("ff8a3a"), Color("fff27a"), Color("9fe0ff"), Color("4a3a5a"), Color("ffe9b0"),
		Color("ff9cc8"), Color("c8b8ff"), Color("6cb8ff"), Color("8ce04a"), Color("bff0e0")]
	for n: int in SwordDesign.AURAS.size():
		g2.add_child(_swatch("aura:%d" % n, SwordDesign.AURAS[n], aura_cols[n % aura_cols.size()]))


func _swatch_grid() -> GridContainer:
	var grid: GridContainer = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_body.add_child(grid)
	return grid


## 색 칸 하나: 색 · 이름 · (값 / 입음 / 있음). 누르면 사거나 입는다.
func _swatch(key: String, nm: String, col: Color) -> Button:
	var st: SaveState = Game.state
	var b: Button = Button.new()
	b.custom_minimum_size = Vector2(0, 132)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	var worn: bool = Wardrobe.worn(st, key)
	if worn:
		var sb: StyleBoxFlat = UiTheme.box(Color("2c2f45"), UiTheme.ACCENT, 4)
		for s: String in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(s, sb)
	var v: VBoxContainer = VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 8
	v.offset_right = -8
	v.offset_top = 10
	v.offset_bottom = -6
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var sw: ColorRect = ColorRect.new()
	sw.color = col
	sw.custom_minimum_size = Vector2(0, 52)
	sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(sw)
	var l: Label = UiTheme.label(nm, 18, UiTheme.TEXT, false)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(l)
	var lock: String = Wardrobe.lock_tag(key)
	var tag: String = "입음" if worn else ("있음" if Wardrobe.owned(st, key) else (lock if lock != "" else "동전 %d" % Wardrobe.price(key)))
	if lock != "" and not Wardrobe.owned(st, key):
		sw.color = sw.color.darkened(0.55)
	var t: Label = UiTheme.label(tag, 15, UiTheme.ACCENT if worn else (UiTheme.GOOD if Wardrobe.owned(st, key) else UiTheme.DIM), false)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(t)
	b.pressed.connect(func() -> void: _press_swatch(key, nm))
	return b


func _press_swatch(key: String, nm: String) -> void:
	var st: SaveState = Game.state
	if not Wardrobe.owned(st, key):
		var why: String = Wardrobe.why_not(st, key)
		if why != "":
			_say("%s: %s" % [nm, why], false)
			return
		Wardrobe.buy(st, key)
		_say("%s 샀다" % nm)
	else:
		_say("%s" % nm)
	Wardrobe.wear(st, key)
	Game.save()
	_build_view()
	_refresh()


func _panel() -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiTheme.box(Color(0.1, 0.1, 0.16), UiTheme.LINE, 14))
	return p
