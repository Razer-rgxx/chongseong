extends Control
## 검의 탑(세로 화면): 지금 층·가진 것, "N층으로 올라간다", 상점, 검 다시 새기기.
## 한 판 = 한 층(길을 지나 문 너머 적 검객과 결투). 보상·상점 규칙은 Tower·Shop(scripts/core)에 있다.

const BATTLE_SCENE: String = "res://scenes/battle.tscn"
const FORGE_SCENE: String = "res://scenes/forge.tscn"
const FAR_TEX: String = "res://assets/arena/far.png"

var _floor_label: Label
var _best_label: Label
var _stats: Label
var _notes: Label
var _go_btn: Button
var _status: Label
var _shop_rows: Dictionary = {}
var _card_box: HBoxContainer


func _ready() -> void:
	theme = UiTheme.get_theme()
	# 처음 켰고 아직 검이 없으면 먼저 검 만들기로(한 번만)
	if Game.state.sword == null and not Game.has_meta("forge_shown"):
		Game.set_meta("forge_shown", true)
		get_tree().change_scene_to_file.call_deferred(FORGE_SCENE)
		return
	var bg: ColorRect = ColorRect.new()
	bg.color = UiTheme.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 0)
	scroll.add_child(col)

	# 머리 그림: 노을 홀(싸움판 뒤 벽) 위에 층 번호
	var head: Control = Control.new()
	head.custom_minimum_size = Vector2(0, 340)
	head.clip_contents = true
	col.add_child(head)
	var pic: TextureRect = TextureRect.new()
	pic.texture = load(FAR_TEX) if ResourceLoader.exists(FAR_TEX) else null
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
	hcol.offset_top = 40
	hcol.add_theme_constant_override("separation", 0)
	head.add_child(hcol)
	hcol.add_child(UiTheme.label("검의 탑", 33, UiTheme.TEXT, false))
	_floor_label = UiTheme.label("", 88, UiTheme.ACCENT, false)
	hcol.add_child(_floor_label)
	_best_label = UiTheme.label("", 22, UiTheme.TEXT, false)
	hcol.add_child(_best_label)

	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 32)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 48)
	col.add_child(margin)
	var body: VBoxContainer = VBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	margin.add_child(body)

	# 내 검
	var panel: PanelContainer = PanelContainer.new()
	body.add_child(panel)
	_card_box = HBoxContainer.new()
	_card_box.add_theme_constant_override("separation", 18)
	panel.add_child(_card_box)

	_stats = UiTheme.label("", 22, UiTheme.TEXT)
	body.add_child(_stats)
	_notes = UiTheme.label("", 22, UiTheme.ACCENT)
	body.add_child(_notes)

	_go_btn = UiTheme.button("", 33)
	_go_btn.custom_minimum_size = Vector2(0, 96)
	_go_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(BATTLE_SCENE))
	body.add_child(_go_btn)
	body.add_child(UiTheme.label("길의 구덩이를 넘고 졸개를 베며 문까지 간다. 문이 닫히면 그 층의 검객과 결투. 이기면 다음 층, 동전, 변경권 조각.", 22, UiTheme.DIM))

	# 상점
	var shop_title: Label = UiTheme.label("상점", 44, UiTheme.ACCENT)
	body.add_child(shop_title)
	for it: Dictionary in Shop.ITEMS:
		body.add_child(_shop_row(it))
	_status = UiTheme.label("", 22, UiTheme.GOOD)
	body.add_child(_status)

	var forge_btn: Button = UiTheme.button("검 다시 새기기 (새김 변경권)", 22)
	forge_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(FORGE_SCENE))
	body.add_child(forge_btn)
	_refresh()


func _shop_row(it: Dictionary) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	p.add_child(row)
	var ic: TextureRect = TextureRect.new()
	ic.texture = StageTerrain.icon(String(it["id"]))
	ic.custom_minimum_size = Vector2(72, 78)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	row.add_child(ic)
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


func _buy(id: String) -> void:
	if Shop.buy(Game.state, id, Game.today()):
		Game.save()
		_status.text = "샀다: %s" % String(Shop.item(id)["name"])
	_refresh()


func _refresh() -> void:
	var st: SaveState = Game.state
	var sword: SwordData = Game.current_sword()
	_floor_label.text = "%d층" % st.floor_no
	_best_label.text = "깬 가장 높은 층 %d · 싸움 %d번, %d번 이김" % [st.best_floor, st.battles, st.wins]
	_go_btn.text = "%d층으로 올라간다" % st.floor_no
	_stats.text = "동전 %d · 변경권 조각 %d/%d · 새김 변경권 %d · 회복약 %d" % [st.coins, st.shards, Tower.SHARDS_PER_TICKET, st.tickets, st.potions]
	var notes: PackedStringArray = []
	if st.pending_stun > 0:
		notes.append("다음 판 시작 %s초 기절" % String.num(RuleWords.seconds("next_fight_stun", st.pending_stun), 1).trim_suffix(".0"))
	if st.crack.max() > 0:
		notes.append("검에 금: 기술 세기 %s" % ", ".join(st.crack.map(func(c: int) -> String: return "-%d" % c)))
	for i: int in 3:
		var left: int = st.uses_left(i, Game.today())
		if left >= 0:
			notes.append("「%s」 오늘 %d번 남음" % [sword.skills[i].name, left])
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
	info.add_child(UiTheme.label(sword.name + ("" if st.sword != null else " (기본 검)"), 26, UiTheme.ACCENT))
	for i: int in 3:
		var sk: SwordData.Skill = sword.skills[i]
		info.add_child(UiTheme.label("%s — %s" % [sk.name, RuleWords.describe_list(sk.effects, false)], 20, UiTheme.TEXT))
	for id: String in _shop_rows:
		var why: String = Shop.why_not(st, id, Game.today())
		var r: Dictionary = _shop_rows[id]
		(r["btn"] as Button).disabled = why != ""
		(r["why"] as Label).text = why
		(r["why"] as Label).visible = why != ""
