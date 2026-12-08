extends Control
## 싸움 화면: 실시간 2D 횡스크롤(가로 화면). 규칙은 Battle(scripts/core)이 고정 틱으로 하고, 여기는 입력을 모아 넘기고 그리기만 한다.
## 배경은 pixelcore로 구운 두 장(뒤 벽 시차 + 싸움 면), 검객은 pixelcore 프레임 + 짜 맞춘 검. 싸움 중에는 AI를 부르지 않는다.

const FORGE_SCENE: String = "res://scenes/forge.tscn"
const PORTRAIT: Vector2i = Vector2i(720, 1280)
const LANDSCAPE: Vector2i = Vector2i(1280, 720)
const WORLD_SCALE: float = 2.0
const GROUND_Y: float = 300.0
const FAR_TEX: String = "res://assets/arena/far.png"
const NEAR_TEX: String = "res://assets/arena/near.png"
const PLAYER_TEX: String = "res://assets/swordsman/player.png"
const ENEMY_TEX: String = "res://assets/swordsman/enemy.png"

var battle: Battle
var _sword: SwordData
var _world: Node2D
var _far: Sprite2D
var _near: Sprite2D
var _me_view: FighterView
var _foe_view: FighterView
var _controls: TouchControls
var _fx: FxLayer
var _hud: Control
## 세로로 든 화면(웹에서 폰을 세로로 들었을 때): 가로로 돌리라고 알리고 싸움을 멈춘다.
var _rotate: ColorRect
var _me_bar: ProgressBar
var _foe_bar: ProgressBar
var _me_hp: Label
var _foe_hp: Label
var _status: Label
var _tele: Label
var _tele_left: float = 0.0
var _end_box: PanelContainer
var _end_label: Label
var _cam_x: float = 0.0
var _shake: float = 0.0
var _no_attack_note: int = 0
## 검객마다 방금 띄운 글 수(겹치지 않게 위로 쌓는다).
var _pop_stack: Dictionary = {}


func _enter_tree() -> void:
	_set_landscape(true)


func _exit_tree() -> void:
	_set_landscape(false)


## 싸움은 가로 화면. 나갈 때 세로로 돌려 둔다.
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
	if Game.state.sword == null:
		Game.state.set_sword(DefaultSword.make(Game.table))
	_sword = Game.state.sword
	battle = Battle.new(_sword, Game.state, Game.next_seed(), Game.today())
	Game.save()
	_build()
	_popup_at(_foe_view, "「%s」을(를) 쥔 검객" % battle.foe.sword.name, UiTheme.BAD, 2.2)
	if battle.start_stun_sec > 0.0:
		_popup_at(_me_view, "지난 판의 대가: %s초 기절" % String.num(battle.start_stun_sec, 1).trim_suffix(".0"), UiTheme.ACCENT, 2.5)


func _tex(path: String) -> Texture2D:
	return load(path) if ResourceLoader.exists(path) else null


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
	_far = Sprite2D.new()
	_far.texture = _tex(FAR_TEX)
	_far.centered = false
	_world.add_child(_far)
	_near = Sprite2D.new()
	_near.texture = _tex(NEAR_TEX)
	_near.centered = false
	_world.add_child(_near)
	_foe_view = FighterView.new()
	_foe_view.setup(battle.foe, _tex(ENEMY_TEX), battle.foe.sword.engrave)
	_world.add_child(_foe_view)
	_me_view = FighterView.new()
	_me_view.setup(battle.me, _tex(PLAYER_TEX), _sword.engrave)
	_world.add_child(_me_view)

	_fx = FxLayer.new()
	add_child(_fx)

	_hud = Control.new()
	_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud)
	var top: HBoxContainer = HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 28
	top.offset_right = -28
	top.offset_top = 18
	top.add_theme_constant_override("separation", 40)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(top)
	var me_col: VBoxContainer = _bar_column(top, "나 — " + _sword.name, UiTheme.GOOD)
	_me_bar = me_col.get_meta("bar")
	_me_hp = me_col.get_meta("hp")
	_status = UiTheme.label("", 22, UiTheme.ACCENT, false)
	me_col.add_child(_status)
	var foe_col: VBoxContainer = _bar_column(top, battle.foe.sword.name, UiTheme.BAD)
	_foe_bar = foe_col.get_meta("bar")
	_foe_hp = foe_col.get_meta("hp")

	_tele = UiTheme.label("", 44, Color("ff8a5a"), false)
	_tele.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tele.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_tele.offset_top = 120
	_tele.offset_left = -400
	_tele.offset_right = 400
	_hud.add_child(_tele)

	_controls = TouchControls.new()
	_hud.add_child(_controls)
	for i: int in 3:
		_controls.skill_names[i] = _sword.skills[i].name

	_end_box = PanelContainer.new()
	_end_box.set_anchors_preset(Control.PRESET_CENTER)
	_end_box.offset_left = -260
	_end_box.offset_right = 260
	_end_box.offset_top = -150
	_end_box.offset_bottom = 150
	_end_box.visible = false
	add_child(_end_box)
	var end_col: VBoxContainer = VBoxContainer.new()
	end_col.add_theme_constant_override("separation", 14)
	_end_box.add_child(end_col)
	_end_label = UiTheme.label("", 44, UiTheme.ACCENT, false)
	_end_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_col.add_child(_end_label)
	var again: Button = UiTheme.button("다시 싸운다", 33)
	again.pressed.connect(func() -> void: get_tree().reload_current_scene())
	end_col.add_child(again)
	var back: Button = UiTheme.button("검으로 돌아간다", 33)
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file(FORGE_SCENE))
	end_col.add_child(back)

	_rotate = ColorRect.new()
	_rotate.color = Color(0.03, 0.03, 0.05, 0.94)
	_rotate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rotate.visible = false
	add_child(_rotate)
	var hint: Label = UiTheme.label("폰을 가로로 돌려 주세요", 44, UiTheme.ACCENT, false)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rotate.add_child(hint)


func _bar_column(parent: Control, title: String, color: Color) -> VBoxContainer:
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(col)
	var row: HBoxContainer = HBoxContainer.new()
	col.add_child(row)
	row.add_child(UiTheme.label(title, 22, color, false))
	var sp: Control = Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp)
	var hp: Label = UiTheme.label("", 22, UiTheme.DIM, false)
	row.add_child(hp)
	var bar: ProgressBar = ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 18)
	bar.max_value = Battle.MAX_HP
	bar.add_theme_stylebox_override("background", UiTheme.box(Color("14151f"), UiTheme.LINE, 0))
	bar.add_theme_stylebox_override("fill", UiTheme.box(color, color, 0))
	col.add_child(bar)
	col.set_meta("bar", bar)
	col.set_meta("hp", hp)
	return col


func _physics_process(_delta: float) -> void:
	_rotate.visible = size.x < size.y
	if battle == null or battle.over or _rotate.visible:
		return
	var evs: Array[Dictionary] = battle.step(_controls.take_input())
	for e: Dictionary in evs:
		_on_event(e)


func _view_of(who: String) -> FighterView:
	return _me_view if who == "me" else _foe_view


func _on_event(e: Dictionary) -> void:
	var v: FighterView = _view_of(String(e["who"]))
	match String(e["kind"]):
		"telegraph":
			_tele.text = "「%s」" % String(e["name"])
			_tele_left = float(Battle.TELEGRAPH) / Battle.TICK_HZ + 0.3
			_popup_at(v, String(e["name"]), Color("ff8a5a"), 0.9)
		"skill":
			_play_skill_fx(v, e)
			var col: Color = UiTheme.ACCENT if e["who"] == "me" else Color("ff8a5a")
			_popup_at(v, "「%s」" % String(e["name"]), col, 1.2)
			var nm: String = String(e.get("cost_name", ""))
			var cost: String = RuleWords.describe_list(e["cost"], true)
			_popup_at(v, "대가: %s%s" % [(nm + " — ") if nm != "" else "", cost], UiTheme.DIM if e["who"] == "foe" else UiTheme.TEXT, 2.0)
			if e["who"] == "me":
				Game.save()   # 판 밖 대가(하루 횟수·금·다음 판 기절)는 쓰는 즉시 저장
			if e["who"] == "foe":
				_tele.text = ""
		"hurt":
			_popup_at(v, "-%d" % int(e["dmg"]), UiTheme.BAD if e["who"] == "me" else Color.WHITE, 0.7)
			if e["who"] == "me":
				_shake = 0.25
		"dodge":
			_popup_at(v, "피함", UiTheme.GOOD, 0.7)
		"block":
			_popup_at(v, "막음", Color(0.6, 0.85, 1.0), 0.7)
		"interrupt":
			_popup_at(v, "끊겼다!", UiTheme.ACCENT, 0.9)
			if e["who"] == "foe":
				_tele.text = ""
		"no_attack":
			if e["who"] == "me" and battle.tick - _no_attack_note > 30:
				_no_attack_note = battle.tick
				_popup_at(v, "베기·기술 금지 %.1f초" % (float(battle.me.no_attack_t) / Battle.TICK_HZ), UiTheme.DIM, 0.8)
		"end":
			Game.save()
			_end_box.visible = true
			_end_label.text = "이겼다!" if battle.won else "졌다…"
			_end_label.add_theme_color_override("font_color", UiTheme.GOOD if battle.won else UiTheme.BAD)


func _play_skill_fx(v: FighterView, e: Dictionary) -> void:
	var f: Fighter = v.fighter
	var target: FighterView = _foe_view if v == _me_view else _me_view
	var from: Vector2 = v.sword_view.to_global(v.sword_view.tip_local())
	var to: Vector2 = target.to_global(Vector2(0, -36))
	if String(e.get("result", "")) == "self":
		to = v.to_global(Vector2(0, -36))
	var strength: float = 1.0 + Balance.effect_score(e["effects"], Game.table) / 20.0
	_fx.play(f.sword.fx_kind, Color.from_hsv(f.sword.fx_hue / 360.0, 0.7, 1.0), from, to, strength)


## 검객 머리 위에 떠오르다 사라지는 글.
func _popup_at(v: FighterView, text: String, color: Color, dur: float, dy: float = 0.0) -> void:
	if not is_inside_tree():
		return
	var lb: Label = UiTheme.label(text, 22, color, false)
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb.custom_minimum_size = Vector2(600, 0)
	_hud.add_child(lb)
	var slot: int = int(_pop_stack.get(v, 0))
	_pop_stack[v] = slot + 1
	get_tree().create_timer(0.6).timeout.connect(func() -> void: _pop_stack[v] = maxi(0, int(_pop_stack.get(v, 1)) - 1))
	var p: Vector2 = v.to_global(Vector2(0, -96)) + Vector2(-300, -dy - slot * 30.0)
	lb.position = p
	var tw: Tween = lb.create_tween()
	tw.tween_property(lb, "position", p + Vector2(0, -40), dur)
	tw.parallel().tween_property(lb, "modulate:a", 0.0, dur).set_delay(dur * 0.5)
	tw.tween_callback(lb.queue_free)


func _process(delta: float) -> void:
	if battle == null:
		return
	var vw: float = size.x / WORLD_SCALE
	var target: float = clampf((battle.me.x + battle.foe.x) * 0.5 - vw * 0.5, 0.0, maxf(0.0, Battle.ARENA_W - vw))
	_cam_x = lerpf(_cam_x, target, clampf(delta * 6.0, 0.0, 1.0))
	var shake: Vector2 = Vector2.ZERO
	if _shake > 0.0:
		_shake -= delta
		shake = Vector2(roundf(sin(_shake * 90.0) * 4.0), 0)
	var ground_screen: float = size.y - (360.0 - GROUND_Y) * WORLD_SCALE
	_world.position = Vector2(-roundf(_cam_x) * WORLD_SCALE, ground_screen - GROUND_Y * WORLD_SCALE) + shake
	if _far.texture:
		var fw: float = _far.texture.get_width()
		var k: float = (fw - vw) / maxf(1.0, Battle.ARENA_W - vw)
		_far.position = Vector2(roundf(_cam_x * (1.0 - clampf(k, 0.0, 1.0))), 0)
	for v: FighterView in [_me_view, _foe_view]:
		v.position = Vector2(roundf(v.fighter.x), roundf(GROUND_Y + v.fighter.y))
		v.refresh(delta)
	_me_bar.value = battle.me.hp
	_foe_bar.value = battle.foe.hp
	_me_hp.text = "%d / %d" % [battle.me.hp, Battle.MAX_HP]
	_foe_hp.text = "%d / %d" % [battle.foe.hp, Battle.MAX_HP]
	var st: PackedStringArray = []
	var me: Fighter = battle.me
	if me.stun_t > 0:
		st.append("기절 %.1f초" % (float(me.stun_t) / Battle.TICK_HZ))
	if me.no_attack_t > 0:
		st.append("베기·기술 금지 %.1f초" % (float(me.no_attack_t) / Battle.TICK_HZ))
	if me.shield_t > 0:
		st.append("막기 %.1f초" % (float(me.shield_t) / Battle.TICK_HZ))
	if Game.state.pending_stun > 0:
		st.append("다음 판 기절 %s초" % String.num(RuleWords.seconds("next_fight_stun", Game.state.pending_stun), 1).trim_suffix(".0"))
	_status.text = " · ".join(st)
	for i: int in 3:
		var cd_total: float = battle.cooldown_sec(me, i)
		_controls.skill_cd[i] = clampf(battle.cooldown_left(i) / maxf(0.1, cd_total), 0.0, 1.0)
		_controls.skill_ok[i] = battle.can_use(i)
	_controls.attack_ok = me.no_attack_t <= 0 and me.stun_t <= 0
	if _tele_left > 0.0:
		_tele_left -= delta
		if _tele_left <= 0.0:
			_tele.text = ""
