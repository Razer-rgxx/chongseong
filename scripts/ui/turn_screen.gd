extends Control
## 턴제 결투 화면(가로). 규칙은 TurnDuel·TurnRun(scripts/core)이 하고, 여기는 고른 행동을 넘기고 결과를 연출만 한다.
## 매 턴: 적 머리 위에 다음 행동(의도)이 보이고 → 아래 단추로 내 행동을 고르면 → 두 검객이 동시에 움직이고 결과가 뜬다.
## 검객 그림은 FighterView를 그대로 쓰고, 그림용 Fighter(꼭두각시)의 동작만 화면이 바꾼다(싸움 규칙은 돌리지 않는다).
## 싸움 중에는 AI를 부르지 않는다.

const TOWER_SCENE: String = "res://scenes/tower.tscn"
const PORTRAIT: Vector2i = Vector2i(720, 1280)
const LANDSCAPE: Vector2i = Vector2i(1280, 720)
const WORLD_SCALE: float = 2.0
const GROUND_Y: float = 300.0
const GROUND_SCREEN: float = 470.0
const ME_X: float = 215.0
const FOE_X: float = 425.0
const PLAYER_TEX: String = "res://assets/swordsman/player.png"
const ENEMY_TEX: String = "res://assets/swordsman/enemy.png"
const ME_COL: Color = Color("7fd1a8")
const FOE_COL: Color = Color("d9626b")
## 의도별 색과 대처 요령(말풍선 아래 한 줄).
const ACT_COL: Dictionary = {"slash": Color("ffd27a"), "heavy": Color("ff6a5a"), "skill": Color("c48aff"), "charge": Color("ff9a3a"),
	"guard": Color("8ac8ff"), "rest": Color("7fd1a8"), "stunned": Color("9aa3a8")}
const ACT_TIP: Dictionary = {"slash": "막으면 튕겨낸다", "heavy": "막아도 절반 · 구르면 다 피한다", "skill": "구르면 피한다",
	"charge": "지금 치면 끊긴다", "guard": "베면 튕겨진다 · 기술은 절반", "rest": "빈틈: 마음껏 쳐라", "stunned": "쉬는 중: 마음껏 쳐라"}
const STEP_SEC: float = 1.0 / 60.0


## 자세 칸(POSTURE_MAX칸, 차면 무너진다).
class Pips:
	extends Control
	var n: int = 0
	var color: Color = Color.WHITE
	var right: bool = false

	func _init() -> void:
		custom_minimum_size = Vector2(0, 12)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w: float = 22.0
		for i: int in TurnDuel.POSTURE_MAX:
			var x: float = (size.x - (i + 1) * (w + 4.0)) if right else i * (w + 4.0)
			var on: bool = i < n
			var c: Color = color if on else Color(1, 1, 1, 0.22)
			if on and n >= TurnDuel.POSTURE_MAX - 1:
				c = Color("ff6a5a")
			draw_rect(Rect2(x, 2, w, 8), c)


var run: TurnRun
var duel: TurnDuel
var _world: Node2D
var _far: Sprite2D
var _near: Sprite2D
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
var _me_bar: HpBar
var _foe_bar: HpBar
var _me_hp: Label
var _foe_hp: Label
var _foe_name: Label
var _me_pips: Pips
var _foe_pips: Pips
var _me_state: Label
var _foe_state: Label
var _turn_label: Label
var _bubble: PanelContainer
var _bubble_title: Label
var _bubble_text: Label
var _bubble_tip: Label
var _actions: HBoxContainer
var _act_btns: Array[Button] = []
var _go_on: Button
var _log: Label
var _log_lines: PackedStringArray = []
var _banner_lb: Label
var _end_box: CenterContainer
var _rotate: ColorRect
var _busy: bool = false
var _shake: float = 0.0
var _biome: String = "castle"


func _set_landscape(on: bool) -> void:
	var w: Window = get_window()
	if w == null:
		return
	w.content_scale_size = LANDSCAPE if on else PORTRAIT
	if OS.has_feature("mobile"):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR_LANDSCAPE if on else DisplayServer.SCREEN_PORTRAIT)
	elif not OS.has_feature("web") and not OS.has_feature("headless") and DisplayServer.get_name() != "headless" and not Engine.is_embedded_in_editor():
		w.size = Vector2i(960, 540) if on else Vector2i(405, 720)


func _ready() -> void:
	theme = UiTheme.get_theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_set_landscape(true)
	run = Game.turn_ladder()
	_build()
	_start_duel()


func _exit_tree() -> void:
	_set_landscape(false)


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


func _build() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = Color("08070c")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_world = Node2D.new()
	_world.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_world.scale = Vector2(WORLD_SCALE, WORLD_SCALE)
	add_child(_world)
	_weather = BiomeLook.new()
	add_child(_weather)
	_fx = FxLayer.new()
	add_child(_fx)
	_sfx = Sfx.new()
	add_child(_sfx)

	_hud = Control.new()
	_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud)
	# 위: 내 체력·자세 | 판·턴 | 적 체력·자세
	var top: HBoxContainer = HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 28
	top.offset_right = -28
	top.offset_top = 16
	top.add_theme_constant_override("separation", 36)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(top)
	var mc: Array = _side_column(top, "나", ME_COL, false)
	_me_bar = mc[0]
	_me_hp = mc[1]
	_me_pips = mc[2]
	_me_state = mc[3]
	var mid: VBoxContainer = VBoxContainer.new()
	mid.custom_minimum_size = Vector2(220, 0)
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(mid)
	_turn_label = UiTheme.label("", 24, UiTheme.ACCENT, false)
	_turn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(_turn_label)
	var back: Button = UiTheme.button("그만두기", 18)
	back.custom_minimum_size = Vector2(0, 40)
	back.pressed.connect(_quit_run)
	mid.add_child(back)
	var fc: Array = _side_column(top, "", FOE_COL, true)
	_foe_bar = fc[0]
	_foe_hp = fc[1]
	_foe_pips = fc[2]
	_foe_state = fc[3]
	_foe_name = fc[4]

	# 적 의도 말풍선(적 머리 위)
	_bubble = PanelContainer.new()
	_bubble.add_theme_stylebox_override("panel", UiTheme.box(Color(0.06, 0.05, 0.1, 0.9), UiTheme.LINE, 10))
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_bubble)
	var bv: VBoxContainer = VBoxContainer.new()
	bv.add_theme_constant_override("separation", 2)
	_bubble.add_child(bv)
	_bubble_title = UiTheme.label("다음 행동", 16, UiTheme.DIM, false)
	bv.add_child(_bubble_title)
	_bubble_text = UiTheme.label("", 26, UiTheme.TEXT, false)
	bv.add_child(_bubble_text)
	_bubble_tip = UiTheme.label("", 16, UiTheme.DIM, false)
	bv.add_child(_bubble_tip)

	_banner_lb = UiTheme.label("", 40, UiTheme.ACCENT, false)
	_banner_lb.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner_lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_lb.custom_minimum_size = Vector2(900, 0)
	_banner_lb.position = Vector2(-450, 268)
	_banner_lb.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.08))
	_banner_lb.add_theme_constant_override("outline_size", 8)
	_banner_lb.modulate.a = 0.0
	_hud.add_child(_banner_lb)

	# 아래: 지난 턴 기록 + 행동 단추
	var bottom: PanelContainer = PanelContainer.new()
	bottom.add_theme_stylebox_override("panel", UiTheme.box(Color(0.04, 0.035, 0.07, 0.92), Color(0, 0, 0, 0), 10))
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_top = -196
	_hud.add_child(bottom)
	var bcol: VBoxContainer = VBoxContainer.new()
	bcol.add_theme_constant_override("separation", 6)
	bottom.add_child(bcol)
	_log = UiTheme.label("", 18, UiTheme.DIM, false)
	_log.custom_minimum_size = Vector2(0, 44)
	_log.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	bcol.add_child(_log)
	_actions = HBoxContainer.new()
	_actions.add_theme_constant_override("separation", 8)
	bcol.add_child(_actions)
	_go_on = UiTheme.button("", 26)
	_go_on.custom_minimum_size = Vector2(0, 110)
	_go_on.pressed.connect(func() -> void: _play("guard"))
	_go_on.visible = false
	bcol.add_child(_go_on)

	_rotate = ColorRect.new()
	_rotate.color = Color(0.03, 0.03, 0.05, 0.96)
	_rotate.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rotate.visible = false
	add_child(_rotate)
	var rl: Label = UiTheme.label("화면을 가로로 돌려 주세요", 32, UiTheme.TEXT)
	rl.set_anchors_preset(Control.PRESET_CENTER)
	rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rotate.add_child(rl)


## [bar, hp글, 자세칸, 상태글, 이름글]
func _side_column(parent: Control, title: String, color: Color, right: bool) -> Array:
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 4)
	parent.add_child(col)
	var row: HBoxContainer = HBoxContainer.new()
	col.add_child(row)
	var name_lb: Label = UiTheme.label(title, 22, color, false)
	var hp: Label = UiTheme.label("", 22, UiTheme.DIM, false)
	var sp: Control = Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if right:
		row.add_child(hp)
		row.add_child(sp)
		row.add_child(name_lb)
	else:
		row.add_child(name_lb)
		row.add_child(sp)
		row.add_child(hp)
	var bar: HpBar = HpBar.new()
	bar.setup(color, 1)
	col.add_child(bar)
	var prow: HBoxContainer = HBoxContainer.new()
	col.add_child(prow)
	var pl: Label = UiTheme.label("자세", 16, UiTheme.DIM, false)
	var pips: Pips = Pips.new()
	pips.right = right
	pips.color = Color("e8c170")
	pips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if right:
		prow.add_child(pips)
		prow.add_child(pl)
	else:
		prow.add_child(pl)
		prow.add_child(pips)
	var st: Label = UiTheme.label("", 16, Color("ff9a6a"), false)
	if right:
		st.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	col.add_child(st)
	return [bar, hp, pips, st, name_lb]


# ---------- 결투 시작 ----------

func _start_duel() -> void:
	duel = run.make_duel(Game.table)
	_biome = Biome.IDS[((run.stage() - 1) / 3) % Biome.IDS.size()]
	for c: Node in _world.get_children():
		c.queue_free()
	_far = _tiled(BiomeLook.arena_path(_biome, "far"), 1600.0)
	_world.add_child(_far)
	_near = _tiled(BiomeLook.arena_path(_biome, "near"), 1600.0)
	_world.add_child(_near)
	_weather.setup(_biome)
	_foe_pup = Fighter.new(duel.foe.name, duel.foe.sword, FOE_X, -1, duel.foe.max_hp)
	_me_pup = Fighter.new("나", duel.me.sword, ME_X, 1, duel.me.max_hp)
	_foe_view = FighterView.new()
	var ft: Texture2D = _tex(run.foe_sprite())
	_foe_view.setup(_foe_pup, ft if ft != null else _tex(ENEMY_TEX), duel.foe.sword.engrave)
	_foe_view.position = Vector2(FOE_X, GROUND_Y)
	_world.add_child(_foe_view)
	_me_view = FighterView.new()
	_me_view.setup(_me_pup, _tex(PLAYER_TEX), run.sword.engrave)
	_me_view.position = Vector2(ME_X, GROUND_Y)
	_world.add_child(_me_view)
	_pup_left = {}
	_me_bar.setup(ME_COL, duel.me.max_hp)
	_foe_bar.setup(FOE_COL, duel.foe.max_hp)
	_foe_name.text = duel.foe.name
	_log_lines = []
	_log.text = "적의 다음 행동을 보고 맞받아칠 행동을 고른다. 베기는 막아서 튕겨내고, 강베기·기술은 구르고, 모으는 기술은 쳐서 끊는다."
	_build_actions()
	_refresh()
	_banner("%d판 — %s" % [run.stage(), duel.foe.name], 1.8, UiTheme.ACCENT)
	_sfx.play("block", -6.0, 0.7)


func _build_actions() -> void:
	for c: Node in _actions.get_children():
		c.queue_free()
	_act_btns = []
	var basics: Array = [["slash", "베기", "피해 %d" % TurnDuel.ME_SLASH], ["guard", "막기", "베기 튕김 · 절반"],
		["roll", "구르기", "다 피함 · 연속 X"], ["rest", "숨 고르기", "회복 %d · 자세 -2" % TurnDuel.REST_HEAL]]
	for b: Array in basics:
		_act_btns.append(_action_button(String(b[0]), -1, String(b[1]), String(b[2]), "%d" % (_act_btns.size() + 1)))
	for i: int in duel.me.sword.skills.size():
		var sk: SwordData.Skill = duel.me.sword.skills[i]
		_act_btns.append(_action_button("skill", i, sk.name, "", "%d" % (_act_btns.size() + 1)))


func _action_button(act: String, i: int, title: String, sub: String, key: String) -> Button:
	var b: Button = UiTheme.button("", 18)
	b.custom_minimum_size = Vector2(0, 110)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_contents = true
	var v: VBoxContainer = VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 8
	v.offset_right = -6
	v.offset_top = 6
	v.offset_bottom = -4
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var t: Label = UiTheme.label("%s %s" % [key, title], 20 if act != "skill" else 17, UiTheme.TEXT, false)
	t.clip_text = true
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(t)
	var s: Label = UiTheme.label(sub, 14, UiTheme.DIM, true)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(s)
	b.set_meta("act", act)
	b.set_meta("i", i)
	b.set_meta("sub", s)
	b.pressed.connect(func() -> void: _play(act, i))
	_actions.add_child(b)
	return b


func _unhandled_input(ev: InputEvent) -> void:
	if not (ev is InputEventKey) or not ev.pressed or ev.echo or _busy or duel == null or duel.over:
		return
	var k: Key = (ev as InputEventKey).keycode
	if _go_on.visible and (k == KEY_SPACE or k == KEY_ENTER):
		_play("guard")
		return
	var n: int = int(k) - int(KEY_1)
	if n >= 0 and n < _act_btns.size() and not _act_btns[n].disabled and _actions.visible:
		_play(String(_act_btns[n].get_meta("act")), int(_act_btns[n].get_meta("i")))


# ---------- 화면 갱신 ----------

func _refresh() -> void:
	_turn_label.text = "%d판 · 턴 %d\n%d연승 중" % [duel.stage, duel.turn, run.wins]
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
	# 의도 말풍선
	_bubble.visible = not duel.over
	if not duel.over:
		var parts: PackedStringArray = []
		for it: Dictionary in duel.shown:
			parts.append(duel.intent_text(it))
		_bubble_text.text = "  또는  ".join(parts)
		var a: String = String(duel.intent.get("act", ""))
		var col: Color = ACT_COL.get(a, UiTheme.TEXT) if duel.shown.size() == 1 else UiTheme.TEXT
		_bubble_text.add_theme_color_override("font_color", col)
		_bubble_title.text = "다음 행동" if duel.shown.size() == 1 else "다음 행동 (둘 중 하나)"
		_bubble_tip.text = String(ACT_TIP.get(a, "")) if duel.shown.size() == 1 else "섞여 보인다: 막기가 안전하다"
		if a == "stunned" and duel.foe.broken:
			_bubble_tip.text = "무너짐: 이번 턴 피해 2배!"
		_bubble.reset_size()
	# 단추
	var why: String = duel.forced()
	_actions.visible = why == "" and not duel.over
	_go_on.visible = why != "" and not duel.over
	if why == "stunned":
		_go_on.text = "계속 — 쉬는 중 (%d턴)" % duel.me.stun
	elif why == "charge":
		var sk: SwordData.Skill = duel.me.sword.skills[int(duel.me.charge["i"])]
		_go_on.text = "계속 — 「%s」 모으는 중 (맞으면 끊긴다)" % sk.name
	for b: Button in _act_btns:
		var act: String = b.get_meta("act")
		var i: int = b.get_meta("i")
		b.disabled = _busy or not duel.can(act, i)
		if act == "skill":
			var e: Dictionary = duel._eff(duel.me, i)
			var sub: String = TurnDuel.effect_text(e)
			if duel.me.cd[i] > 0:
				sub = "대기 %d턴 · %s" % [duel.me.cd[i], sub]
			if not duel.me.sword.skills[i].costs.is_empty():
				sub += " · 대가"
			(b.get_meta("sub") as Label).text = sub
		elif act == "roll" and duel.me.last == "roll":
			(b.get_meta("sub") as Label).text = "방금 굴렀다"
		elif act == "roll":
			(b.get_meta("sub") as Label).text = "다 피함 · 연속 X"
	_go_on.disabled = _busy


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
	_rotate.visible = size.x < size.y
	_world.position = Vector2(0, GROUND_SCREEN - GROUND_Y * WORLD_SCALE)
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
		var head: Vector2 = _world.get_global_transform() * (_foe_view.position + Vector2(0, -110))
		_bubble.position = Vector2(clampf(head.x - _bubble.size.x * 0.5, 16.0, size.x - _bubble.size.x - 16.0), head.y - _bubble.size.y)
	if _banner_lb.modulate.a > 0.0:
		_banner_lb.position.x = size.x * 0.5 - _banner_lb.size.x * 0.5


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
	# 1) 둘이 동시에 움직인다
	_act_anim(_me_pup, _me_view, mine, 1)
	_act_anim(_foe_pup, _foe_view, theirs, -1)
	await get_tree().create_timer(0.32).timeout
	if not is_inside_tree():
		return
	# 2) 결과
	var lines: PackedStringArray = ["%s / %s" % [_act_line("나", mine, duel.me), _act_line(duel.foe.name, theirs, duel.foe)]]
	for e: Dictionary in ev.slice(2):
		var l: String = _on_event(e)
		if l != "":
			lines.append(l)
	_log.text = "턴 %d: %s" % [duel.turn - (0 if duel.over else 1), "  ".join(lines)]
	_me_bar.set_hp(duel.me.hp, duel.me.max_hp)
	_foe_bar.set_hp(duel.foe.hp, duel.foe.max_hp)
	await get_tree().create_timer(0.55).timeout
	if not is_inside_tree():
		return
	for v: FighterView in [_me_view, _foe_view]:
		_slide(v, ME_X if v == _me_view else FOE_X, 0.18)
	_busy = false
	_refresh()
	if duel.over:
		_duel_over()


func _act_line(who: String, a: Dictionary, s: TurnDuel.Duelist) -> String:
	var act: String = a["act"]
	if act == "skill" and int(a["i"]) >= 0:
		return "%s 「%s」" % [who, s.sword.skills[int(a["i"])].name]
	return "%s %s" % [who, String(TurnDuel.ACT_NAMES.get(act, act))]


func _act_anim(f: Fighter, v: FighterView, a: Dictionary, dir: int) -> void:
	var act: String = a["act"]
	var home: float = ME_X if dir > 0 else FOE_X
	match act:
		"slash":
			_pose(f, "slash", 0.5, "down")
			_slide(v, home + dir * 34.0, 0.12)
			_sfx.play("swing", -6.0, 0.95)
		"heavy":
			_pose(f, "slash", 0.6, "spin")
			_slide(v, home + dir * 46.0, 0.16)
			_sfx.play("heavy", -5.0, 0.8)
		"skill":
			_pose(f, "cast", 0.6)
			var e: Dictionary = duel._eff(duel.me if dir > 0 else duel.foe, int(a["i"]))
			var from: Vector2 = v.to_global(Vector2(0, -40))
			var other: FighterView = _foe_view if dir > 0 else _me_view
			var to: Vector2 = other.to_global(Vector2(0, -40))
			if int(e["dmg"]) > 0 or bool(e["win"]):
				_fx.play("beam", ACT_COL["skill"], from, to, 1.2)
			elif int(e["bind"]) > 0:
				_fx.play("rain", Color("8ac8ff"), to, to, 1.0)
			elif int(e["heal"]) > 0:
				_fx.play("burst", UiTheme.GOOD, from, from, 1.0)
			else:
				_fx.play("swirl", Color("c48aff"), from, from, 1.0)
			_sfx.play("cast", -5.0)
		"charge":
			_pose(f, "windup", 0.0)
			_fx.play("swirl", ACT_COL["charge"], v.to_global(Vector2(0, -40)), v.to_global(Vector2(0, -40)), 0.8)
			_sfx.play("cast", -8.0, 0.7)
		"guard":
			_pose(f, "aim", 0.5)
			_fx.play("swirl", ACT_COL["guard"], v.to_global(Vector2(dir * 18, -40)), v.to_global(Vector2(dir * 18, -40)), 0.7)
		"roll":
			_pose(f, "roll", 0.45)
			_slide(v, home - dir * 44.0, 0.3)
		"rest":
			_pose(f, "cast", 0.5)
		"stunned":
			f.stun_t = 1
			_pose(f, "idle", 0.0)


func _slide(v: Node2D, x: float, sec: float) -> void:
	v.create_tween().tween_property(v, "position:x", x, sec)


## 일어난 일 하나: 연출하고 기록 한 줄을 돌려준다.
func _on_event(e: Dictionary) -> String:
	var me_side: bool = e["who"] == "me"
	var v: FighterView = _me_view if me_side else _foe_view
	var f: Fighter = _me_pup if me_side else _foe_pup
	var at: Vector2 = v.to_global(Vector2(0, -40))
	var dir: Vector2 = Vector2(-1 if me_side else 1, -0.4)
	match String(e["kind"]):
		"hit":
			var n: int = int(e["n"])
			var big: bool = n >= 6 or bool(e["broken"])
			_pose(f, "hurt", 0.4)
			_fx.hit(at, dir, Color("ffe6a0") if not big else Color("ff6a5a"), 1.4 if big else 0.9)
			_sfx.play("heavy" if big else "hit", -2.0)
			_shake = maxf(_shake, 0.6 if big else 0.3)
			_popup(v, "-%d%s" % [n, " (2배)" if bool(e["broken"]) else (" (절반)" if bool(e["halved"]) else "")], Color("ffd27a") if not me_side else UiTheme.BAD, 30 if big else 24)
			return "%s -%d" % ["나" if me_side else "적", n]
		"parry":
			# who = 막은 쪽: 벤 쪽이 튕겨나 피해·자세
			var other: FighterView = _foe_view if me_side else _me_view
			var of: Fighter = _foe_pup if me_side else _me_pup
			_pose(of, "hurt", 0.4)
			_fx.hit(v.to_global(Vector2((1 if me_side else -1) * 20, -44)), Vector2(0, -1), Color.WHITE, 1.3)
			_sfx.play("block", -2.0, 1.3)
			_shake = maxf(_shake, 0.4)
			_popup(v, "튕겨냄!", Color("8ac8ff"), 30)
			_popup(other, "-%d · 자세 +%d" % [int(e["n"]), TurnDuel.PARRY_POSTURE], Color("ffd27a"), 20)
			return "%s 튕겨냄" % ("내가" if me_side else "적이")
		"miss":
			_popup(v, "피함", UiTheme.GOOD if me_side else UiTheme.DIM, 24)
			_sfx.play("swing", -9.0, 1.4)
			return "%s 피함" % ("내가" if me_side else "적이")
		"bind":
			_popup(v, "묶임 %d턴" % int(e["n"]), Color("8ac8ff"), 24)
			return "%s 묶임" % ("내가" if me_side else "적이")
		"win_now":
			_banner("즉시 승리!", 1.6, Color("c48aff"))
			return "즉시 승리"
		"interrupt":
			_popup(v, "끊김!", Color("ff9a3a"), 30)
			_sfx.play("block", -3.0, 0.8)
			return "%s 기술이 끊김" % ("내" if me_side else "적")
		"break":
			_banner("%s 자세가 무너졌다!" % ("내" if me_side else "적"), 1.4, Color("ff6a5a") if me_side else UiTheme.ACCENT)
			_sfx.play("kill", -3.0, 0.9)
			_shake = 1.0
			_pose(f, "hurt", 0.5)
			return "무너짐"
		"heal":
			if int(e["n"]) > 0:
				_popup(v, "+%d" % int(e["n"]), UiTheme.GOOD, 24)
			return ""
		"cost":
			if me_side:
				_popup(v, String(e["text"]), Color("ff9a6a"), 18)
				return "대가: %s" % String(e["text"])
			return ""
		"end":
			return ""
	return ""


func _popup(v: Node2D, text: String, color: Color, sz: int) -> void:
	var lb: Label = UiTheme.label(text, sz, color, false)
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb.custom_minimum_size = Vector2(400, 0)
	lb.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.08))
	lb.add_theme_constant_override("outline_size", 6)
	_hud.add_child(lb)
	var stack: int = int(v.get_meta("pops", 0))
	v.set_meta("pops", stack + 1)
	get_tree().create_timer(0.5).timeout.connect(func() -> void:
		if is_instance_valid(v):
			v.set_meta("pops", maxi(0, int(v.get_meta("pops", 1)) - 1)))
	var p: Vector2 = v.to_global(Vector2(0, -100)) + Vector2(-200, -stack * 30.0 - 20.0)
	lb.position = p
	lb.pivot_offset = Vector2(200, sz * 0.6)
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
	_banner_lb.scale = Vector2.ONE
	var tw: Tween = _banner_lb.create_tween()
	tw.tween_interval(sec)
	tw.tween_property(_banner_lb, "modulate:a", 0.0, 0.4)


# ---------- 결투 끝 ----------

func _duel_over() -> void:
	run.finish_duel(duel)
	_refresh()
	_pose(_me_pup if not duel.won else _foe_pup, "dead", 0.0)
	_sfx.play("kill" if duel.won else "hurt", -2.0)
	_end_box = CenterContainer.new()
	_end_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.add_child(_end_box)
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiTheme.box(Color(0.06, 0.05, 0.1, 0.95), UiTheme.ACCENT if duel.won else UiTheme.BAD, 24))
	_end_box.add_child(panel)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	col.custom_minimum_size = Vector2(560, 0)
	panel.add_child(col)
	if duel.won:
		col.add_child(_center(UiTheme.label("이겼다!  %d연승" % run.wins, 40, UiTheme.ACCENT, false)))
		col.add_child(_center(UiTheme.label("%d턴 만에 %s을(를) 꺾었다. 다음 상대는 더 세다." % [duel.turn, duel.foe.name], 20, UiTheme.DIM)))
		if run.start_stun > 0:
			col.add_child(_center(UiTheme.label("판 밖 대가: 다음 판 처음 %d턴 쉼" % run.start_stun, 20, Color("ff9a6a"))))
		var next: Button = UiTheme.button("다음 결투 (%d판)" % run.stage(), 26)
		next.pressed.connect(_next_duel)
		col.add_child(next)
		var stop: Button = UiTheme.button("여기서 그만 (동전 %d)" % (run.wins * TurnRun.COINS_PER_WIN), 20)
		stop.pressed.connect(_quit_run)
		col.add_child(stop)
	else:
		var res: Dictionary = run.finish(Game.state)
		Game.save()
		col.add_child(_center(UiTheme.label("졌다", 40, UiTheme.BAD, false)))
		col.add_child(_center(UiTheme.label("%d연승 · 동전 +%d%s" % [int(res["wins"]), int(res["coins"]), "  · 새 기록!" if bool(res["new_best"]) else ""], 24, UiTheme.ACCENT, false)))
		col.add_child(_center(UiTheme.label("최고 %d연승" % Game.state.turn_best, 20, UiTheme.DIM, false)))
		var back: Button = UiTheme.button("탑으로", 26)
		back.pressed.connect(func() -> void: get_tree().change_scene_to_file(TOWER_SCENE))
		col.add_child(back)


func _center(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _next_duel() -> void:
	if _end_box != null:
		_end_box.queue_free()
		_end_box = null
	_start_duel()


## 그만두기: 이긴 만큼 동전·기록을 넣고 탑으로.
func _quit_run() -> void:
	if _busy:
		return
	if not run.over:
		run.finish(Game.state)
		Game.save()
	get_tree().change_scene_to_file(TOWER_SCENE)
