extends Control
## 검객 레벨 화면(세로): 머리(주인공 · 레벨 방패 · 칭호 · 경험치 막대), 레벨 보상 길(가로로 민다), 든 검의 숙련 길.
## 글 설명 없이 그림 카드로 보인다. 규칙은 Level(scripts/core/level.gd).

const TOWER_SCENE: String = "res://scenes/tower.tscn"
const PLAYER_TEX: String = "res://assets/swordsman/player.png"
const TOP_H: float = 84.0
const HEAD_H: float = 300.0
const LV_COL_W: float = 168.0
const M_COL_W: float = 150.0
const GOLD: Color = Color("f2c14e")
const SKY: Color = Color("8fd3ff")

var _pup: Fighter
var _view: FighterView
var _acc: float = 0.0
var _lv_scroll: ScrollContainer
var _m_scroll: ScrollContainer


## 보상 길의 마디(수 동그라미 + 앞뒤 줄).
class TrackNode extends Control:
	var n: int = 0
	var reached: bool = false
	var reached_next: bool = false
	var current: bool = false
	var col: Color = Color("f2c14e")
	var first: bool = false
	var last: bool = false
	var _t: float = 0.0

	func _process(delta: float) -> void:
		if current:
			_t += delta
			queue_redraw()

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var dim: Color = Color("2b2c40")
		if not first:
			draw_rect(Rect2(0, c.y - 5, c.x, 10), col if reached else dim)
		if not last:
			draw_rect(Rect2(c.x, c.y - 5, size.x - c.x, 10), col if reached_next else dim)
		var rad: float = 26.0
		if current:
			draw_circle(c, rad + 8.0 + 3.0 * sin(_t * 4.0), Color(col, 0.25))
		draw_circle(c, rad, col.darkened(0.5) if reached else Color("1a1b28"))
		draw_circle(c, rad - 4.0, col if reached else Color("34364d"))


func _ready() -> void:
	theme = UiTheme.get_theme()
	var bg: ColorRect = ColorRect.new()
	bg.color = UiTheme.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var col: VBoxContainer = VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.add_theme_constant_override("separation", 0)
	add_child(col)
	col.add_child(_top_bar())
	col.add_child(_head())
	col.add_child(_section_bar(GOLD))
	_lv_scroll = _level_track()
	col.add_child(_lv_scroll)
	col.add_child(_section_bar(SKY))
	col.add_child(_mastery_head())
	_m_scroll = _mastery_track()
	col.add_child(_m_scroll)
	_center_tracks.call_deferred()


func _top_bar() -> Control:
	var bar: PanelContainer = PanelContainer.new()
	bar.custom_minimum_size = Vector2(0, TOP_H)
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
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file(TOWER_SCENE))
	row.add_child(back)
	var sp: Control = Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp)
	var ic: TextureRect = TextureRect.new()
	ic.texture = StageTerrain.icon("coins")
	ic.custom_minimum_size = Vector2(36, 40)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	row.add_child(ic)
	var c: Label = UiTheme.label(str(Game.state.coins), 24, UiTheme.TEXT, false)
	c.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(c)
	return bar


## 머리: 결투장 벽 앞 주인공 + 레벨 방패 + 칭호 깃발 + 경험치 막대(열 때 차오른다).
func _head() -> Control:
	var st: SaveState = Game.state
	var head: Control = Control.new()
	head.custom_minimum_size = Vector2(0, HEAD_H)
	head.clip_contents = true
	var pic: TextureRect = TextureRect.new()
	var path: String = BiomeLook.arena_path("castle", "far")
	pic.texture = load(path) if ResourceLoader.exists(path) else null
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pic.modulate = Color(0.45, 0.42, 0.55)
	head.add_child(pic)
	var sw: SwordData = Game.current_sword()
	_pup = Fighter.new("나", sw, 0.0, 1, 30)
	_view = FighterView.new()
	_view.setup(_pup, load(PLAYER_TEX), sw.engrave)
	_view.set_cape(Wardrobe.cape_look(st))
	_view.scale = Vector2(2.3, 2.3)
	_view.position = Vector2(190, HEAD_H - 18)
	head.add_child(_view)
	var badge: LevelBadge = LevelBadge.make(st.lv, 150.0)
	badge.position = Vector2(430, 22)
	head.add_child(badge)
	# 칭호 깃발
	var rib: RewardCard = RewardCard.make({"kind": "title", "name": Level.title(st.lv)}, Vector2(250, 92))
	rib.position = Vector2(380, 172)
	head.add_child(rib)
	# 경험치 막대 + 수
	var bar: ProgressBar = _xp_bar(22, GOLD)
	bar.position = Vector2(370, 268)
	bar.size = Vector2(320, 22)
	bar.max_value = Level.need(st.lv)
	bar.value = 0
	head.add_child(bar)
	var full: float = float(st.xp) if st.lv < Level.MAX_LV else float(Level.need(st.lv))
	bar.create_tween().tween_property(bar, "value", full, 0.7).set_delay(0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var num: Label = UiTheme.label("%d / %d" % [st.xp, Level.need(st.lv)] if st.lv < Level.MAX_LV else "MAX", 16, Color.WHITE, false)
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	num.position = bar.position
	num.size = bar.size
	num.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	num.add_theme_constant_override("outline_size", 5)
	head.add_child(num)
	return head


func _section_bar(c: Color) -> Control:
	var r: ColorRect = ColorRect.new()
	r.color = Color(c, 0.55)
	r.custom_minimum_size = Vector2(0, 3)
	return r


func _xp_bar(h: int, fill: Color) -> ProgressBar:
	var bar: ProgressBar = ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, h)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg: StyleBoxFlat = UiTheme.box(Color("1d1e2c"), Color(0, 0, 0, 0.6), 0)
	bg.set_border_width_all(2)
	bg.set_corner_radius_all(h / 2)
	var fg: StyleBoxFlat = UiTheme.box(fill, fill.lightened(0.3), 0)
	fg.set_corner_radius_all(h / 2)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)
	return bar


func _scroll(h: float) -> ScrollContainer:
	var sc: ScrollContainer = ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, h)
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return sc


## 한 칸: (깃발) · 큰 카드 · 작은 카드들 · 마디.
func _column(w: float, cards: Array[Dictionary], n: int, cur: int, last_n: int, first_n: int, c: Color, big: Vector2, chip: Vector2, label_col: Color) -> Control:
	var got: bool = n <= cur
	var hot: bool = n == cur + 1
	var colm: VBoxContainer = VBoxContainer.new()
	colm.custom_minimum_size = Vector2(w, 0)
	colm.add_theme_constant_override("separation", 8)
	colm.alignment = BoxContainer.ALIGNMENT_END
	var main: Dictionary = cards[0]
	var rest: Array[Dictionary] = cards.slice(1)
	var title: Dictionary = {}
	for x: Dictionary in rest:
		if x["kind"] in ["title", "epithet"]:
			title = x
	rest = rest.filter(func(x: Dictionary) -> bool: return not (x["kind"] in ["title", "epithet"]))
	if main["kind"] in ["title", "epithet"]:
		title = main
		main = rest.pop_front()
	if not title.is_empty():
		var rib: RewardCard = RewardCard.make(title, Vector2(big.x, maxf(52.0, big.y * 0.36)), got, false)
		colm.add_child(_centered(rib, w))
	var mc: RewardCard = RewardCard.make(main, big, got, hot)
	colm.add_child(_centered(mc, w))
	if not rest.is_empty():
		var row: HBoxContainer = HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 6)
		var cw: float = (big.x - 6.0 * (rest.size() - 1)) / rest.size()
		for x: Dictionary in rest:
			row.add_child(RewardCard.make(x, Vector2(cw, chip.y), got, false))
		colm.add_child(row)
	var node: TrackNode = TrackNode.new()
	node.custom_minimum_size = Vector2(w, 70)
	node.n = n
	node.col = c
	node.reached = got
	node.reached_next = n + 1 <= cur
	node.current = hot
	node.first = n == first_n
	node.last = n == last_n
	var nl: Label = UiTheme.label(str(n), 24, Color("1a1208") if got else label_col, false)
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	node.add_child(nl)
	colm.add_child(node)
	return colm


func _centered(c: Control, w: float) -> Control:
	var box: CenterContainer = CenterContainer.new()
	box.custom_minimum_size = Vector2(w, c.custom_minimum_size.y)
	box.add_child(c)
	return box


func _level_track() -> ScrollContainer:
	var st: SaveState = Game.state
	var sc: ScrollContainer = _scroll(430.0)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.add_child(row)
	row.add_child(_pad(20))
	for lv: int in range(2, Level.MAX_LV + 1):
		var cards: Array[Dictionary] = RewardCard.level_cards(Level.level_reward(lv))
		row.add_child(_column(LV_COL_W, cards, lv, st.lv, Level.MAX_LV, 2, GOLD, Vector2(146, 176), Vector2(0, 78), UiTheme.DIM))
	row.add_child(_pad(20))
	return sc


func _pad(w: float) -> Control:
	var c: Control = Control.new()
	c.custom_minimum_size = Vector2(w, 0)
	return c


## 숙련 머리: 든 검 그림 + 숙련 방패 + 별칭.
func _mastery_head() -> Control:
	var st: SaveState = Game.state
	var row: HBoxContainer = HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 108)
	row.add_theme_constant_override("separation", 16)
	row.add_child(_pad(12))
	var sw: SwordData = Game.current_sword()
	var card: SwordCard = SwordCard.new()
	card.setup(sw.design, sw.engrave, 1)
	var holder: Control = Control.new()
	holder.custom_minimum_size = Vector2(card.custom_minimum_size.x, 100)
	card.position = Vector2(0, (100 - card.custom_minimum_size.y) * 0.5)
	holder.add_child(card)
	if st.sword == null:
		holder.modulate = Color(0.4, 0.4, 0.45)
	row.add_child(holder)
	var m: int = Level.mastery_of(st.sword.mastery_xp) if st.sword != null else 0
	var badge: LevelBadge = LevelBadge.make(m, 84.0, SKY)
	var bh: Control = Control.new()
	bh.custom_minimum_size = Vector2(84, 100)
	badge.position = Vector2(0, 4)
	bh.add_child(badge)
	row.add_child(bh)
	var v: VBoxContainer = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 8)
	row.add_child(v)
	v.add_child(UiTheme.label(Level.sword_title(sw) if st.sword != null else sw.name, 24, SKY if st.sword != null else UiTheme.DIM, false))
	if st.sword != null:
		var bar: ProgressBar = _xp_bar(14, SKY)
		bar.custom_minimum_size = Vector2(300, 14)
		bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		var pg: Vector2i = Level.mastery_progress(st.sword.mastery_xp)
		bar.max_value = maxi(1, pg.y)
		bar.value = 0
		bar.create_tween().tween_property(bar, "value", float(pg.x) if m < Level.MAX_MASTERY else float(bar.max_value), 0.7).set_delay(0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		v.add_child(bar)
	row.add_child(_pad(12))
	return row


func _mastery_track() -> ScrollContainer:
	var st: SaveState = Game.state
	var sc: ScrollContainer = _scroll(320.0)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.add_child(row)
	row.add_child(_pad(20))
	var m: int = Level.mastery_of(st.sword.mastery_xp) if st.sword != null else -1
	for k: int in range(1, Level.MAX_MASTERY + 1):
		var cards: Array[Dictionary] = RewardCard.mastery_cards(Level.mastery_reward(k))
		row.add_child(_column(M_COL_W, cards, k, m, Level.MAX_MASTERY, 1, SKY, Vector2(124, 110), Vector2(0, 54), UiTheme.DIM))
	row.add_child(_pad(20))
	if st.sword == null:
		sc.modulate = Color(0.45, 0.45, 0.5)
	return sc


## 지금 레벨·단이 가운데 오게 민다.
func _center_tracks() -> void:
	await get_tree().process_frame
	var st: SaveState = Game.state
	var target: float = 20.0 + (st.lv - 1) * LV_COL_W + LV_COL_W * 0.5 - size.x * 0.5
	_lv_scroll.scroll_horizontal = int(maxf(0.0, target))
	if st.sword != null:
		var m: int = Level.mastery_of(st.sword.mastery_xp)
		_m_scroll.scroll_horizontal = int(maxf(0.0, 20.0 + m * M_COL_W + M_COL_W * 0.5 - size.x * 0.5))


func _process(delta: float) -> void:
	if _pup == null:
		return
	_acc += delta
	while _acc >= 1.0 / 60.0:
		_acc -= 1.0 / 60.0
		_pup.state_t += 1
	_view.refresh(delta)
