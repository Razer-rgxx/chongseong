extends Control
## 턴제 결투 화면(세로). 규칙은 TurnDuel·TurnRun(scripts/core)이 하고, 여기는 고른 행동을 넘기고 결과를 연출만 한다.
## 매 턴: 아래 단추로 내 행동을 고르면 → 적이 몰래 고른 행동이 그때 드러나고 → 두 검객이 동시에 움직여 결과가 뜬다.
## 적이 무엇을 할지는 미리 보이지 않는다(쉬는 중·모으는 중처럼 몸에 드러난 상태만 보인다).
## 위: 적 체력·자세 / 가운데: 결투장 / 아래: 내 체력·자세, 지난 턴, 행동 단추.
## 검객 그림은 FighterView를 그대로 쓰고, 그림용 Fighter(꼭두각시)의 동작만 화면이 바꾼다(싸움 규칙은 돌리지 않는다).
## 싸움 중에는 AI를 부르지 않는다.

const TOWER_SCENE: String = "res://scenes/tower.tscn"
const PORTRAIT: Vector2i = Vector2i(720, 1280)
const WORLD_SCALE: float = 2.0
const GROUND_Y: float = 300.0
## 결투장 칸 위 끝(화면 좌표). 아래 끝은 행동 단추 줄 수에 맞춘다(단추는 화면 아래에 붙는다).
const ARENA_TOP: float = 184.0
const BASIC_H: float = 132.0
const SKILL_H: float = 104.0
const GAP: float = 8.0
const ME_X: float = 100.0
const FOE_X: float = 260.0
const PLAYER_TEX: String = "res://assets/swordsman/player.png"
const ENEMY_TEX: String = "res://assets/swordsman/enemy.png"
const ME_COL: Color = Color("7fd1a8")
const FOE_COL: Color = Color("d9626b")
const ACT_COL: Dictionary = {"slash": Color("ffd27a"), "heavy": Color("ff7a5a"), "guard": Color("8ac8ff"), "roll": Color("b8e0a0"),
	"rest": Color("7fd1a8"), "skill": Color("c48aff"), "charge": Color("ff9a3a"), "stunned": Color("9aa3a8")}
const STEP_SEC: float = 1.0 / 60.0
const PANEL_FILL: Color = Color(0.09, 0.09, 0.14, 0.96)


## 자세 칸(POSTURE_MAX칸, 차면 무너진다).
class Pips:
	extends Control
	var n: int = 0

	func _init() -> void:
		custom_minimum_size = Vector2(TurnDuel.POSTURE_MAX * 26, 12)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for i: int in TurnDuel.POSTURE_MAX:
			var on: bool = i < n
			var c: Color = Color(1, 1, 1, 0.16)
			if on:
				c = Color("ff6a5a") if n >= TurnDuel.POSTURE_MAX - 2 else Color("e8c170")
			draw_rect(Rect2(i * 26.0, 2, 22, 8), c)


var run: TurnRun
var duel: TurnDuel
var _arena: Control
var _world: Node2D
var _me_view: FighterView
var _foe_view: FighterView
var _me_pup: Fighter
var _foe_pup: Fighter
## 꼭두각시 동작이 남은 시간(초), 끝나면 서 있기(또는 쉼·쓰러짐).
var _pup_left: Dictionary = {}
var _pup_acc: float = 0.0
var _weather: BiomeLook
var _fx: FxLayer
var _sfx: Sfx
var _hud: Control
var _head: Label
var _streak: Label
var _me_bar: HpBar
var _foe_bar: HpBar
var _me_hp: Label
var _foe_hp: Label
var _foe_name: Label
var _me_pips: Pips
var _foe_pips: Pips
var _me_state: Label
var _foe_state: Label
var _foe_tag: Label
var _clash: HBoxContainer
var _clash_lbs: Array[Label] = []
var _clash_tw: Tween
var _banner_tw: Tween
var _banner_lb: Label
var _log: Label
var _basic: HBoxContainer
var _skills: GridContainer
var _act_btns: Array[Button] = []
var _go_on: Button
var _end_box: Control
var _busy: bool = false
var _shake: float = 0.0
var _biome: String = "castle"
var _arena_h: float = 520.0
var _ground: float = 420.0


func _ready() -> void:
	theme = UiTheme.get_theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var w: Window = get_window()
	if w != null:
		w.content_scale_size = PORTRAIT
	run = Game.turn_ladder()
	_build()
	_start_duel()


func _tex(path: String) -> Texture2D:
	return load(path) if path != "" and ResourceLoader.exists(path) else null


func _tiled(path: String, length: float) -> Sprite2D:
	var s: Sprite2D = Sprite2D.new()
	s.texture = _tex(path)
	s.centered = false
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	s.region_enabled = true
	s.region_rect = Rect2(0, 0, length, 360)
	return s


func _panel(fill: Color = PANEL_FILL, border: Color = UiTheme.LINE, pad: int = 12) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiTheme.box(fill, border, pad))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _build() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = UiTheme.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	# 세로 배치: 아래부터 행동 단추 → 지난 턴 → 내 칸, 남은 가운데가 결투장
	var rows: int = ceili(run.sword.skills.size() / 3.0)
	var acts_h: float = BASIC_H + 10.0 + rows * SKILL_H + (rows - 1) * GAP
	var acts_top: float = PORTRAIT.y - 16.0 - acts_h
	var log_top: float = acts_top - 58.0
	var me_top: float = log_top - 104.0
	_arena_h = me_top - 8.0 - ARENA_TOP
	_ground = _arena_h - 100.0
	# 결투장(가운데 칸만 보이게 자른다)
	_arena = Control.new()
	_arena.clip_contents = true
	_arena.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arena.position = Vector2(0, ARENA_TOP)
	_arena.size = Vector2(PORTRAIT.x, _arena_h)
	add_child(_arena)
	_world = Node2D.new()
	_world.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_world.scale = Vector2(WORLD_SCALE, WORLD_SCALE)
	_arena.add_child(_world)
	_weather = BiomeLook.new()
	_arena.add_child(_weather)
	# 결투장 위아래 가장자리를 어둡게(칸이 또렷이 보이게)
	for top: bool in [true, false]:
		var g: TextureRect = TextureRect.new()
		var grad: GradientTexture2D = GradientTexture2D.new()
		grad.gradient = Gradient.new()
		grad.gradient.colors = PackedColorArray([Color(UiTheme.BG, 0.95), Color(UiTheme.BG, 0.0)])
		grad.fill_from = Vector2(0, 0) if top else Vector2(0, 1)
		grad.fill_to = Vector2(0, 1) if top else Vector2(0, 0)
		g.texture = grad
		g.stretch_mode = TextureRect.STRETCH_SCALE
		g.mouse_filter = Control.MOUSE_FILTER_IGNORE
		g.position = Vector2(0, 0 if top else _arena_h - 40)
		g.size = Vector2(PORTRAIT.x, 40)
		_arena.add_child(g)
	_fx = FxLayer.new()
	add_child(_fx)
	_sfx = Sfx.new()
	add_child(_sfx)

	_hud = Control.new()
	_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud)

	# 맨 위: 나가기 | 판·턴 | 연승
	var head: HBoxContainer = HBoxContainer.new()
	head.position = Vector2(20, 14)
	head.size = Vector2(PORTRAIT.x - 40, 48)
	_hud.add_child(head)
	var back: Button = UiTheme.button("나가기", 18)
	back.custom_minimum_size = Vector2(104, 44)
	back.pressed.connect(_quit_run)
	head.add_child(back)
	_head = UiTheme.label("", 24, UiTheme.TEXT, false)
	_head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_head.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(_head)
	_streak = UiTheme.label("", 20, UiTheme.ACCENT, false)
	_streak.custom_minimum_size = Vector2(104, 0)
	_streak.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_streak.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(_streak)

	# 적 칸
	var fc: Array = _fighter_panel(Vector2(20, 72), FOE_COL)
	_foe_name = fc[0]
	_foe_hp = fc[1]
	_foe_bar = fc[2]
	_foe_pips = fc[3]
	_foe_state = fc[4]

	# 결투장 위 글: 적 머리 위 상태 꼬리표, 맞부딪친 두 행동, 큰 알림
	_foe_tag = UiTheme.label("", 18, ACT_COL["charge"], false)
	_foe_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_foe_tag.custom_minimum_size = Vector2(320, 0)
	_outline(_foe_tag, 5)
	_hud.add_child(_foe_tag)
	# 맞부딪친 두 행동(내 것 · 대 · 적 것)
	_clash = HBoxContainer.new()
	_clash.alignment = BoxContainer.ALIGNMENT_CENTER
	_clash.add_theme_constant_override("separation", 22)
	_clash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k: int in 3:
		var cl: Label = UiTheme.label("", 32 if k != 1 else 22, UiTheme.DIM, false)
		cl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_outline(cl, 7)
		_clash.add_child(cl)
		_clash_lbs.append(cl)
	_clash_lbs[1].text = "대"
	_clash.position = Vector2(0, ARENA_TOP + 40)
	_clash.size = Vector2(PORTRAIT.x, 48)
	_clash.modulate.a = 0.0
	_hud.add_child(_clash)
	_banner_lb = UiTheme.label("", 40, UiTheme.ACCENT, false)
	_banner_lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_lb.position = Vector2(0, ARENA_TOP + 130)
	_banner_lb.size = Vector2(PORTRAIT.x, 50)
	_outline(_banner_lb, 8)
	_banner_lb.modulate.a = 0.0
	_hud.add_child(_banner_lb)

	# 내 칸
	var mc: Array = _fighter_panel(Vector2(20, me_top), ME_COL)
	mc[0].text = "나"
	_me_hp = mc[1]
	_me_bar = mc[2]
	_me_pips = mc[3]
	_me_state = mc[4]

	# 지난 턴
	_log = UiTheme.label("", 18, UiTheme.DIM, true)
	_log.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_log.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_log.position = Vector2(24, log_top)
	_log.size = Vector2(PORTRAIT.x - 48, 52)
	_hud.add_child(_log)

	# 행동 단추: 기본 5개 한 줄 + 기술 3칸 격자
	var acts: VBoxContainer = VBoxContainer.new()
	acts.position = Vector2(20, acts_top)
	acts.size = Vector2(PORTRAIT.x - 40, 0)
	acts.add_theme_constant_override("separation", 10)
	_hud.add_child(acts)
	_basic = HBoxContainer.new()
	_basic.add_theme_constant_override("separation", 8)
	acts.add_child(_basic)
	_skills = GridContainer.new()
	_skills.columns = 3
	_skills.add_theme_constant_override("h_separation", 8)
	_skills.add_theme_constant_override("v_separation", 8)
	acts.add_child(_skills)
	_go_on = UiTheme.button("", 26)
	_go_on.custom_minimum_size = Vector2(0, acts_h)
	_go_on.pressed.connect(func() -> void: _play("guard"))
	_go_on.visible = false
	acts.add_child(_go_on)


func _outline(l: Label, n: int) -> void:
	l.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.07))
	l.add_theme_constant_override("outline_size", n)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE


## 검객 칸: [이름, 체력 글, 체력바, 자세 칸, 상태 글]
func _fighter_panel(at: Vector2, color: Color) -> Array:
	var p: PanelContainer = _panel(PANEL_FILL, Color(color, 0.45), 12)
	p.position = at
	p.size = Vector2(PORTRAIT.x - 40, 0)
	_hud.add_child(p)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	p.add_child(col)
	var row: HBoxContainer = HBoxContainer.new()
	col.add_child(row)
	var name_lb: Label = UiTheme.label("", 22, color, false)
	name_lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lb.clip_text = true
	row.add_child(name_lb)
	var hp: Label = UiTheme.label("", 22, UiTheme.TEXT, false)
	row.add_child(hp)
	var bar: HpBar = HpBar.new()
	bar.setup(color, 1)
	col.add_child(bar)
	var prow: HBoxContainer = HBoxContainer.new()
	prow.add_theme_constant_override("separation", 10)
	col.add_child(prow)
	prow.add_child(UiTheme.label("자세", 16, UiTheme.DIM, false))
	var pips: Pips = Pips.new()
	pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	prow.add_child(pips)
	var st: Label = UiTheme.label("", 16, Color("ff9a6a"), false)
	st.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	st.clip_text = true
	prow.add_child(st)
	return [name_lb, hp, bar, pips, st]


# ---------- 결투 시작 ----------

func _start_duel() -> void:
	duel = run.make_duel(Game.table)
	# 턴제 결투는 구지가하 지역(달밤 산꼭대기 돌 마당, tools/art/region_bg.js)
	_biome = Region.bg_of("turn")
	for c: Node in _world.get_children():
		c.queue_free()
	_world.add_child(_tiled(BiomeLook.arena_path(_biome, "far"), 800.0))
	_world.add_child(_tiled(BiomeLook.arena_path(_biome, "near"), 800.0))
	_weather.setup("castle")
	_foe_pup = Fighter.new(duel.foe.name, duel.foe.sword, FOE_X, -1, duel.foe.max_hp)
	_me_pup = Fighter.new("나", duel.me.sword, ME_X, 1, duel.me.max_hp)
	_foe_view = FighterView.new()
	var ft: Texture2D = _tex(run.foe_sprite())
	_foe_view.setup(_foe_pup, ft if ft != null else _tex(ENEMY_TEX), duel.foe.sword.engrave)
	_foe_view.position = Vector2(FOE_X, GROUND_Y)
	_world.add_child(_foe_view)
	_me_view = FighterView.new()
	_me_view.setup(_me_pup, _tex(PLAYER_TEX), run.sword.engrave)
	_me_view.set_cape(Wardrobe.cape_look(Game.state))
	_me_view.position = Vector2(ME_X, GROUND_Y)
	_world.add_child(_me_view)
	_pup_left = {}
	_me_bar.setup(ME_COL, duel.me.max_hp)
	_foe_bar.setup(FOE_COL, duel.foe.max_hp)
	_foe_name.text = duel.foe.name
	_log.text = "적이 무엇을 할지는 안 보인다. 막기는 베기를, 베기는 강베기를, 강베기는 막기를 이긴다. 적은 내 버릇을 읽는다."
	_build_actions()
	_refresh()
	_banner("%d판 — %s" % [run.stage(), duel.foe.name], 1.6, UiTheme.ACCENT)
	_sfx.play("block", -6.0, 0.7)


func _build_actions() -> void:
	for box: Container in [_basic, _skills]:
		for c: Node in box.get_children():
			c.queue_free()
	_act_btns = []
	var basics: Array = [["slash", "베기", "피해 %d\n강베기를 이김" % TurnDuel.ME_SLASH], ["heavy", "강베기", "피해 %d\n막기를 부숨" % TurnDuel.ME_HEAVY],
		["guard", "막기", "베기를\n튕겨냄"], ["roll", "구르기", "다 피함\n연속 X"], ["rest", "숨 고르기", "체력 +%d\n자세 -2" % TurnDuel.REST_HEAL]]
	for b: Array in basics:
		_act_btns.append(_action_button(_basic, String(b[0]), -1, String(b[1]), String(b[2]), BASIC_H))
	for i: int in duel.me.sword.skills.size():
		var sk: SwordData.Skill = duel.me.sword.skills[i]
		_act_btns.append(_action_button(_skills, "skill", i, sk.name, "", SKILL_H))


func _action_button(parent: Container, act: String, i: int, title: String, sub: String, h: float) -> Button:
	var b: Button = UiTheme.button("", 18)
	b.custom_minimum_size = Vector2(0, h)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_contents = true
	b.focus_mode = Control.FOCUS_NONE
	var v: VBoxContainer = VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 10
	v.offset_right = -8
	v.offset_top = 12
	v.offset_bottom = -8
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var t: Label = UiTheme.label(title, 22 if act != "skill" else 19, ACT_COL.get(act, UiTheme.TEXT), false)
	t.clip_text = true
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(t)
	var s: Label = UiTheme.label(sub, 15, UiTheme.DIM, true)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(s)
	b.set_meta("act", act)
	b.set_meta("i", i)
	b.set_meta("sub", s)
	b.pressed.connect(func() -> void: _play(act, i))
	parent.add_child(b)
	return b


func _unhandled_input(ev: InputEvent) -> void:
	if not (ev is InputEventKey) or not ev.pressed or ev.echo or _busy or duel == null or duel.over:
		return
	var k: Key = (ev as InputEventKey).keycode
	if _go_on.visible and (k == KEY_SPACE or k == KEY_ENTER):
		_play("guard")
		return
	var n: int = int(k) - int(KEY_1)
	if n >= 0 and n < _act_btns.size() and not _act_btns[n].disabled and _basic.visible:
		_play(String(_act_btns[n].get_meta("act")), int(_act_btns[n].get_meta("i")))


# ---------- 화면 갱신 ----------

func _refresh() -> void:
	_head.text = "%d판 · 턴 %d" % [duel.stage, duel.turn]
	_streak.text = "%d연승" % run.wins
	_me_bar.set_hp(duel.me.hp, duel.me.max_hp)
	_foe_bar.set_hp(duel.foe.hp, duel.foe.max_hp)
	_me_hp.text = "%d / %d" % [duel.me.hp, duel.me.max_hp]
	_foe_hp.text = "%d / %d" % [duel.foe.hp, duel.foe.max_hp]
	_me_pips.n = duel.me.posture
	_me_pips.queue_redraw()
	_foe_pips.n = duel.foe.posture
	_foe_pips.queue_redraw()
	_me_state.text = _state_text(duel.me)
	_foe_state.text = _state_text(duel.foe)
	# 적 머리 위: 몸에 드러난 상태만(무엇을 할지는 안 보인다)
	var tag: String = ""
	var tag_col: Color = ACT_COL["charge"]
	if not duel.over:
		if duel.foe.stun > 0:
			tag = "무너짐 — 피해 2배!" if duel.foe.broken else "쉬는 중"
			tag_col = UiTheme.ACCENT
		elif not duel.foe.charge.is_empty():
			tag = "「%s」 모으는 중 — 치면 끊긴다" % duel.foe.sword.skills[int(duel.foe.charge["i"])].name
	_foe_tag.text = tag
	_foe_tag.add_theme_color_override("font_color", tag_col)
	# 단추
	var why: String = duel.forced()
	_basic.visible = why == "" and not duel.over
	_skills.visible = _basic.visible
	_go_on.visible = why != "" and not duel.over
	if why == "stunned":
		_go_on.text = "계속 — 쉬는 중 (%d턴)" % duel.me.stun
	elif why == "charge":
		_go_on.text = "계속 — 「%s」 모으는 중" % duel.me.sword.skills[int(duel.me.charge["i"])].name
	_go_on.disabled = _busy
	for b: Button in _act_btns:
		var act: String = b.get_meta("act")
		var i: int = b.get_meta("i")
		b.disabled = _busy or not duel.can(act, i)
		var sub: Label = b.get_meta("sub")
		if act == "skill":
			var t: String = TurnDuel.effect_text(duel._eff(duel.me, i))
			if duel.me.cd[i] > 0:
				t = "%d턴 뒤 · %s" % [duel.me.cd[i], t]
			elif not duel.me.sword.skills[i].costs.is_empty():
				t += " · 대가"
			sub.text = t
		elif act == "roll":
			sub.text = "방금 굴렀다" if duel.me.last == "roll" else ("발 묶임" if duel.me.no_move > 0 else "다 피함\n연속 X")


func _state_text(s: TurnDuel.Duelist) -> String:
	var p: PackedStringArray = []
	if s.broken:
		p.append("무너짐")
	elif s.stun > 0:
		p.append("쉼 %d턴" % s.stun)
	if not s.charge.is_empty():
		p.append("모으는 중")
	if s.no_attack > 0:
		p.append("공격 금지 %d턴" % s.no_attack)
	if s.no_move > 0:
		p.append("구르기 금지 %d턴" % s.no_move)
	return " · ".join(p)


func _process(delta: float) -> void:
	_world.position = Vector2(0, _ground - GROUND_Y * WORLD_SCALE)
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 2.5)
		_world.position += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 8.0 * _shake
	# 꼭두각시 동작: 60틱으로 동작 칸을 넘긴다(그림만)
	_pup_acc += delta
	while _pup_acc >= STEP_SEC:
		_pup_acc -= STEP_SEC
		for f: Fighter in [_me_pup, _foe_pup]:
			if f != null:
				f.state_t += 1
	for f: Fighter in [_me_pup, _foe_pup]:
		if f != null and _pup_left.has(f):
			_pup_left[f] = float(_pup_left[f]) - delta
			if float(_pup_left[f]) <= 0.0:
				_pup_left.erase(f)
				_rest_pose(f)
	if _me_view != null and is_instance_valid(_me_view):
		_me_view.refresh(delta)
		_foe_view.refresh(delta)
		var head: Vector2 = _foe_view.to_global(Vector2(0, -100))
		_foe_tag.position = Vector2(clampf(head.x - 160.0, 8.0, size.x - 328.0), head.y - 24.0)


## 동작이 끝난 뒤 자세: 쓰러짐 · 쉼(기절) · 모으는 중 · 서 있기
func _rest_pose(f: Fighter) -> void:
	var s: TurnDuel.Duelist = duel.me if f == _me_pup else duel.foe
	f.stun_t = 0
	if not s.alive():
		_pose(f, "dead", 0.0)
	elif not s.charge.is_empty():
		_pose(f, "windup", 0.0)
	elif s.stun > 0:
		f.stun_t = 1
		_pose(f, "idle", 0.0)
	else:
		_pose(f, "idle", 0.0)


func _pose(f: Fighter, state: String, sec: float, kind: String = "down") -> void:
	f.state = state
	f.state_t = 0
	f.slash_kind = kind
	if sec > 0.0:
		_pup_left[f] = sec
	else:
		_pup_left.erase(f)


# ---------- 한 턴 ----------

func _play(act: String, i: int = -1) -> void:
	if _busy or duel == null or duel.over:
		return
	_busy = true
	_refresh()
	var ev: Array[Dictionary] = duel.play(act, i)
	var mine: Dictionary = ev[0]
	var theirs: Dictionary = ev[1]
	# 적이 몰래 고른 행동이 이제 드러난다
	_show_clash(mine, theirs)
	_act_anim(_me_pup, _me_view, mine, 1)
	_act_anim(_foe_pup, _foe_view, theirs, -1)
	await get_tree().create_timer(0.34).timeout
	if not is_inside_tree():
		return
	var lines: PackedStringArray = []
	for e: Dictionary in ev.slice(2):
		var l: String = _on_event(e)
		if l != "":
			lines.append(l)
	# 무너짐은 맨 뒤에(원인 → 결과 순서로 읽히게)
	var broke: PackedStringArray = []
	for l: String in lines:
		if l.ends_with("무너짐"):
			broke.append(l)
	for l: String in broke:
		lines.erase(l)
		lines.append(l)
	_log.text = "%s  ·  %s\n%s" % [_act_line("나", mine, duel.me), _act_line("적", theirs, duel.foe), "  ".join(lines) if not lines.is_empty() else "주고받은 것 없음"]
	_me_bar.set_hp(duel.me.hp, duel.me.max_hp)
	_foe_bar.set_hp(duel.foe.hp, duel.foe.max_hp)
	await get_tree().create_timer(0.6).timeout
	if not is_inside_tree():
		return
	_slide(_me_view, ME_X, 0.18)
	_slide(_foe_view, FOE_X, 0.18)
	_busy = false
	_refresh()
	if duel.over:
		_duel_over()


func _act_name(a: Dictionary, s: TurnDuel.Duelist) -> String:
	var act: String = a["act"]
	if act == "skill" and int(a["i"]) >= 0:
		return "「%s」" % s.sword.skills[int(a["i"])].name
	return String(TurnDuel.ACT_NAMES.get(act, act))


func _act_line(who: String, a: Dictionary, s: TurnDuel.Duelist) -> String:
	return "%s %s" % [who, _act_name(a, s)]


## 맞부딪친 두 행동을 결투장 위에 크게(왼쪽 나, 오른쪽 적).
func _show_clash(mine: Dictionary, theirs: Dictionary) -> void:
	_clash_lbs[0].text = _act_name(mine, duel.me)
	_clash_lbs[0].add_theme_color_override("font_color", ACT_COL.get(String(mine["act"]), UiTheme.TEXT))
	_clash_lbs[2].text = _act_name(theirs, duel.foe)
	_clash_lbs[2].add_theme_color_override("font_color", ACT_COL.get(String(theirs["act"]), UiTheme.TEXT))
	_clash.modulate.a = 1.0
	_clash.scale = Vector2(1.25, 1.25)
	_clash.pivot_offset = _clash.size * 0.5
	if _clash_tw != null:
		_clash_tw.kill()
	var tw: Tween = _clash.create_tween()
	_clash_tw = tw
	tw.tween_property(_clash, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.9)
	tw.tween_property(_clash, "modulate:a", 0.0, 0.3)


## 기술 이펙트: 그 검의 기술 이펙트(두루마리로 골라 붙인 것이 있으면 그것)를 결투장에 튼다.
func _skill_fx(v: FighterView, s: TurnDuel.Duelist, i: int, dir: int) -> void:
	var idx: int = s.sword.skill_fx(i)
	var other: FighterView = _foe_view if dir > 0 else _me_view
	var role: String = String(FxCatalog.base_of(idx).get("role", "dir"))
	var feet: bool = FxSheet.grounded(idx)
	var fx: FxSheet = FxSheet.new()
	fx.setup(idx, dir if role != "shot" else 1, 150.0)
	match role:
		"shot":
			_world.add_child(fx)
			fx.shoot(v.position + Vector2(dir * 20.0, -34.0), other.position + Vector2(0, -30.0))
		"hit":
			fx.position = other.position + Vector2(0, 0.0 if feet else -30.0)
			_world.add_child(fx)
		"self":
			fx.position = v.position + Vector2(0, 0.0 if feet else -30.0)
			_world.add_child(fx)
		_:
			fx.position = v.position + Vector2(dir * 20.0, 0.0 if feet else -30.0)
			_world.add_child(fx)


func _slide(v: Node2D, x: float, sec: float) -> void:
	v.create_tween().tween_property(v, "position:x", x, sec)


func _act_anim(f: Fighter, v: FighterView, a: Dictionary, dir: int) -> void:
	var act: String = a["act"]
	var home: float = ME_X if dir > 0 else FOE_X
	var mid: Vector2 = v.to_global(Vector2(0, -40))
	match act:
		"slash":
			_pose(f, "slash", 0.5, "down")
			_slide(v, home + dir * 40.0, 0.12)
			_sfx.play("swing", -6.0, 0.95)
		"heavy":
			_pose(f, "slash", 0.6, "spin")
			_slide(v, home + dir * 52.0, 0.2)
			_sfx.play("heavy", -5.0, 0.8)
		"skill":
			_pose(f, "cast", 0.6)
			_skill_fx(v, duel.me if dir > 0 else duel.foe, int(a["i"]), dir)
			_sfx.play("cast", -5.0)
		"charge":
			_pose(f, "windup", 0.0)
			_fx.play("swirl", ACT_COL["charge"], mid, mid, 0.8)
			_sfx.play("cast", -8.0, 0.7)
		"guard":
			_pose(f, "aim", 0.5)
			var g: Vector2 = v.to_global(Vector2(dir * 18, -40))
			_fx.play("swirl", ACT_COL["guard"], g, g, 0.7)
		"roll":
			_pose(f, "roll", 0.45)
			_slide(v, home - dir * 40.0, 0.3)
		"rest":
			_pose(f, "cast", 0.5)
		"stunned":
			f.stun_t = 1
			_pose(f, "idle", 0.0)


## 일어난 일 하나: 연출하고 기록 한 토막을 돌려준다.
func _on_event(e: Dictionary) -> String:
	var me_side: bool = e["who"] == "me"
	var v: FighterView = _me_view if me_side else _foe_view
	var f: Fighter = _me_pup if me_side else _foe_pup
	var at: Vector2 = v.to_global(Vector2(0, -40))
	var dir: Vector2 = Vector2(-1 if me_side else 1, -0.4)
	var who: String = "나" if me_side else "적"
	match String(e["kind"]):
		"hit":
			var n: int = int(e["n"])
			var big: bool = n >= 6 or bool(e["broken"])
			_pose(f, "hurt", 0.4)
			_fx.hit(at, dir, Color("ff6a5a") if big else Color("ffe6a0"), 1.4 if big else 0.9)
			_sfx.play("heavy" if big else "hit", -2.0)
			_shake = maxf(_shake, 0.6 if big else 0.3)
			var note: String = " ×2" if bool(e["broken"]) else (" 절반" if bool(e["halved"]) else "")
			_popup(v, "-%d%s" % [n, note], UiTheme.BAD if me_side else Color("ffd27a"), 34 if big else 28)
			return "%s -%d" % [who, n]
		"parry":
			# who = 막은 쪽: 벤 쪽이 튕겨나 피해·자세
			var other: FighterView = _foe_view if me_side else _me_view
			_pose(_foe_pup if me_side else _me_pup, "hurt", 0.4)
			_fx.hit(v.to_global(Vector2((1 if me_side else -1) * 20, -44)), Vector2(0, -1), Color.WHITE, 1.3)
			_sfx.play("block", -2.0, 1.3)
			_shake = maxf(_shake, 0.4)
			_popup(v, "튕겨냄!", ACT_COL["guard"], 30)
			_popup(other, "-%d" % int(e["n"]), UiTheme.BAD if me_side == false else Color("ffd27a"), 26)
			return "%s 튕겨냄 (-%d)" % [who, int(e["n"])]
		"outsped":
			# who = 강베기가 끊긴 쪽
			_popup(v, "강베기 끊김!", ACT_COL["slash"], 26)
			_sfx.play("block", -4.0, 1.1)
			return "%s 강베기 끊김" % who
		"crush":
			_popup(v, "막기 부서짐!", ACT_COL["heavy"], 26)
			_shake = maxf(_shake, 0.5)
			return "%s 막기 부서짐" % who
		"miss":
			_popup(v, "피함", UiTheme.GOOD if me_side else UiTheme.DIM, 24)
			_sfx.play("swing", -9.0, 1.4)
			return "%s 피함" % who
		"bind":
			_popup(v, "묶임 %d턴" % int(e["n"]), ACT_COL["guard"], 24)
			return "%s 묶임" % who
		"win_now":
			_banner("즉시 승리!", 1.6, ACT_COL["skill"])
			return "즉시 승리"
		"interrupt":
			_popup(v, "끊김!", ACT_COL["charge"], 30)
			_sfx.play("block", -3.0, 0.8)
			return "%s 기술 끊김" % who
		"break":
			_banner("%s 자세가 무너졌다!" % ("내" if me_side else "적"), 1.3, UiTheme.BAD if me_side else UiTheme.ACCENT)
			_sfx.play("kill", -3.0, 0.9)
			_shake = 1.0
			_pose(f, "hurt", 0.5)
			return "%s 무너짐" % who
		"heal":
			if int(e["n"]) > 0:
				_popup(v, "+%d" % int(e["n"]), UiTheme.GOOD, 24)
				return "%s +%d" % [who, int(e["n"])]
			return ""
		"cost":
			if me_side:
				_popup(v, String(e["text"]), Color("ff9a6a"), 18)
				return "대가: %s" % String(e["text"])
			return ""
	return ""


func _popup(v: Node2D, text: String, color: Color, sz: int) -> void:
	var lb: Label = UiTheme.label(text, sz, color, false)
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb.custom_minimum_size = Vector2(300, 0)
	_outline(lb, 6)
	_hud.add_child(lb)
	var stack: int = int(v.get_meta("pops", 0))
	v.set_meta("pops", stack + 1)
	get_tree().create_timer(0.5).timeout.connect(func() -> void:
		if is_instance_valid(v):
			v.set_meta("pops", maxi(0, int(v.get_meta("pops", 1)) - 1)))
	var head: Vector2 = v.to_global(Vector2(0, -96))
	var p: Vector2 = Vector2(clampf(head.x - 150.0, 0.0, size.x - 300.0), head.y - stack * 32.0 - 20.0)
	lb.position = p
	lb.pivot_offset = Vector2(150, sz * 0.6)
	lb.scale = Vector2(1.6, 1.6)
	var tw: Tween = lb.create_tween()
	tw.tween_property(lb, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lb, "position", p + Vector2(0, -36), 0.9)
	tw.parallel().tween_property(lb, "modulate:a", 0.0, 0.9).set_delay(0.45)
	tw.tween_callback(lb.queue_free)


func _banner(text: String, sec: float, col: Color) -> void:
	_banner_lb.text = text
	_banner_lb.add_theme_color_override("font_color", col)
	_banner_lb.modulate.a = 1.0
	if _banner_tw != null:
		_banner_tw.kill()
	var tw: Tween = _banner_lb.create_tween()
	_banner_tw = tw
	tw.tween_interval(sec)
	tw.tween_property(_banner_lb, "modulate:a", 0.0, 0.4)


# ---------- 결투 끝 ----------

func _duel_over() -> void:
	run.finish_duel(duel)
	var lv: Dictionary = Level.gain(Game.state, Level.for_turn(duel.won))
	Game.save()
	_refresh()
	_pose(_me_pup if not duel.won else _foe_pup, "dead", 0.0)
	_sfx.play("kill" if duel.won else "hurt", -2.0)
	_end_box = ColorRect.new()
	(_end_box as ColorRect).color = Color(0.02, 0.02, 0.04, 0.7)
	_end_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.add_child(_end_box)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_box.add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiTheme.box(PANEL_FILL, UiTheme.ACCENT if duel.won else UiTheme.BAD, 28))
	center.add_child(panel)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	col.custom_minimum_size = Vector2(560, 0)
	panel.add_child(col)
	if duel.won:
		col.add_child(_center(UiTheme.label("이겼다", 44, UiTheme.ACCENT, false)))
		col.add_child(_center(UiTheme.label("%d연승 · %d턴" % [run.wins, duel.turn], 24, UiTheme.TEXT, false)))
		col.add_child(_center(UiTheme.label("다음 상대는 더 세다.", 20, UiTheme.DIM, false)))
		if run.start_stun > 0:
			col.add_child(_center(UiTheme.label("판 밖 대가: 다음 판 처음 %d턴 쉼" % run.start_stun, 20, Color("ff9a6a"), false)))
		for ln: String in Level.lines(lv):
			col.add_child(_center(UiTheme.label(ln, 20, Color("8fd3ff"), false)))
		var next: Button = UiTheme.button("다음 결투 (%d판)" % run.stage(), 26)
		next.pressed.connect(_next_duel)
		col.add_child(next)
		var stop: Button = UiTheme.button("여기서 그만 · 동전 %d" % (run.wins * TurnRun.COINS_PER_WIN), 20)
		stop.pressed.connect(_quit_run)
		col.add_child(stop)
	else:
		var res: Dictionary = run.finish(Game.state)
		Game.save()
		col.add_child(_center(UiTheme.label("졌다", 44, UiTheme.BAD, false)))
		col.add_child(_center(UiTheme.label("%d연승 · 동전 +%d" % [int(res["wins"]), int(res["coins"])], 24, UiTheme.TEXT, false)))
		col.add_child(_center(UiTheme.label("새 기록!" if bool(res["new_best"]) else "최고 %d연승" % Game.state.turn_best, 20, UiTheme.ACCENT if bool(res["new_best"]) else UiTheme.DIM, false)))
		for ln: String in Level.lines(lv):
			col.add_child(_center(UiTheme.label(ln, 20, Color("8fd3ff"), false)))
		var back: Button = UiTheme.button("탑으로", 26)
		back.pressed.connect(func() -> void: get_tree().change_scene_to_file(TOWER_SCENE))
		col.add_child(back)
	LevelCard.pop(self, lv)


func _center(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _next_duel() -> void:
	if _end_box != null:
		_end_box.queue_free()
		_end_box = null
	_start_duel()


## 나가기: 이긴 만큼 동전·기록을 넣고 탑으로.
func _quit_run() -> void:
	if _busy:
		return
	if not run.over:
		run.finish(Game.state)
		Game.save()
	get_tree().change_scene_to_file(TOWER_SCENE)
