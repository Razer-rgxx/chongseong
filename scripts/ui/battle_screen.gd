extends Control
## 탑 한 층 화면: 실시간 2D 횡스크롤(가로 화면). 규칙은 Battle(scripts/core)이 고정 틱으로 하고, 여기는 입력을 모아 넘기고 그리기만 한다.
## 층에 들어가면 먼저 상대 검 소개(이름·새긴 글·기술 3개), 누르면 결투장에서 그 층 적 검객과 바로 맞붙는다. 싸움 중에는 AI를 부르지 않는다.
## (길·졸개는 Tower.STAGE_ON으로 꺼 둠: 켜면 구덩이·발판·졸개가 있는 길을 지나 문 너머에서 결투.)
## 배경은 pixelcore로 구운 두 장(뒤 벽 시차 + 싸움 면, 좌우가 이어져 길게 깐다), 길 조각·졸개도 pixelcore.

const TOWER_SCENE: String = "res://scenes/tower.tscn"
const PORTRAIT: Vector2i = Vector2i(720, 1280)
const LANDSCAPE: Vector2i = Vector2i(1280, 720)
const WORLD_SCALE: float = 2.0
const GROUND_Y: float = 300.0
const FAR_PARALLAX: float = 0.5
const PLAYER_TEX: String = "res://assets/swordsman/player.png"
const BLUR_DIM: Shader = preload("res://assets/ui/blur_dim.gdshader")
const ENEMY_TEX: String = "res://assets/swordsman/enemy.png"

var battle: Battle
var _sword: SwordData
var _world: Node2D
var _far: Sprite2D
var _near: Sprite2D
var _terrain: StageTerrain
var _me_view: FighterView
var _foe_view: FighterView
var _mob_views: Array[MobView] = []
var _mob_layer: Node2D
## 바이옴 날씨(눈·불씨·넋)와 얼음에 느려진 끝 틱(화면용).
var _weather: BiomeLook
var _chill_until: int = 0
var _arrows: ArrowLayer
var _controls: TouchControls
var _fx: FxLayer
var _hud: Control
## 세로로 든 화면(웹에서 폰을 세로로 들었을 때): 가로로 돌리라고 알리고 싸움을 멈춘다.
var _rotate: ColorRect
var _me_bar: HpBar
var _foe_bar: HpBar
var _foe_col: VBoxContainer
var _me_hp: Label
var _foe_hp: Label
var _status: Label
var _purse: Label
var _tele: Label
var _tele_left: float = 0.0
var _end_box: PanelContainer
var _end_label: Label
var _end_detail: Label
var _again: Button
## 적 검객 그림(탑은 층, 끝없는 무리는 시드로 고른 검).
var _foe_tex_path: String = ""
## 검의 시련(Game.mode == "trial"): 위에 목숨 3칸, 이기면 카드 고르기.
var _trial: Gauntlet = null
var _lives: Array[Label] = []
var _card_panel: PanelContainer
var _card_picked: bool = false
const CARD_SPIN_SEC: float = 0.7
## 긴 시전(센 기술·무조건 승리): 모으는 동안 위 가운데에 막대(맞으면 끊긴다).
var _cast_box: VBoxContainer
var _cast_label: Label
var _cast_bar: ProgressBar
## 결투 전 상대 검 소개(보이는 동안 싸움이 멈춘다).
var _intro: PanelContainer
var _cam_x: float = 0.0
var _shake: float = 0.0
var _shake_amp: float = 4.0
## 손맛: 맞는 순간 싸움을 몇 틱 멈춘다(입력은 그대로 남아 멈춤이 풀리면 들어간다). 맞은 쪽은 그동안 떤다.
var _hitstop: int = 0
var _jitter: Node2D = null
var _sfx: Sfx
var _no_attack_note: int = 0
## 그림마다 방금 띄운 글 수(겹치지 않게 위로 쌓는다).
var _pop_stack: Dictionary = {}
var _combo: int = 0
var _combo_tick: int = -999
var _combo_lb: Label
var _combo_left: float = 0.0
var _obj_views: Dictionary = {}   # 대본 물체 id → FxSheet
## 성문 지키기(Game.mode == "defense"): 성문·자리·세운 것 그림과 세우기 손잡이.
var _def_view: DefenseView
var _def_hud: DefenseHud
var _rules: Label
var _walls: Array[ColorRect] = [null, null]
var _dark: ColorRect
var _dark_mat: ShaderMaterial

const DARK_SHADER: String = """shader_type canvas_item;
uniform vec2 hole = vec2(0.0);
uniform vec2 rect = vec2(1280.0, 720.0);
uniform float r = 110.0;
void fragment() {
	float d = distance(UV * rect, hole);
	COLOR = vec4(0.0, 0.0, 0.02, 0.93 * smoothstep(r * 0.6, r, d));
}"""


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
	var seed: int = Game.next_seed()
	var floor_no: int = Game.state.floor_no
	if Game.mode == "trial":
		# 시련: 내 검을 베낀 시련 검(얻은 기술·강화 포함)으로 이번 판 결투
		_trial = Game.trial()
		_sword = _trial.sword
		battle = _trial.make_battle(Game.state, Game.today(), Game.table)
		_foe_tex_path = _trial.foe_sprite()
	elif Game.mode == "defense":
		battle = Battle.new(_sword, Game.state, seed, Game.today(), EnemySwords.pick(seed, Game.table), null, 0, false, null, Defense.new())
		_foe_tex_path = EnemySwords.sprite_for_pick(seed)
	elif Game.mode == "endless":
		battle = Battle.new(_sword, Game.state, seed, Game.today(), EnemySwords.pick(seed, Game.table), null, 0, true)
		_foe_tex_path = EnemySwords.sprite_for_pick(seed)
	else:
		var layout: StageLayout = StageLayout.make(floor_no, seed) if Tower.STAGE_ON else null
		battle = Battle.new(_sword, Game.state, seed, Game.today(), EnemySwords.for_floor(floor_no, Game.table), layout, floor_no)
		_foe_tex_path = EnemySwords.sprite_for_floor(floor_no)
	Game.save()
	_build()
	_cam_x = _camera_target(size.x / WORLD_SCALE) if battle.foe_awake else 0.0
	if battle.defense != null:
		_begin()
	elif battle.layout == null:
		_show_intro()
	else:
		_begin()


## 싸움 시작 알림(층, 지난 판에서 이어진 기절).
func _begin() -> void:
	if battle.defense != null:
		_popup_at(_me_view, "성문 지키기", UiTheme.ACCENT, 2.2)
	elif battle.endless:
		_popup_at(_me_view, "끝없는 무리", UiTheme.ACCENT, 2.2)
		_banner("무리 %d" % battle.wave_no, 1.6, Color("ffd27a"))
	elif _trial != null:
		_popup_at(_me_view, "검의 시련 %d/%d판" % [_trial.round_no, Gauntlet.ROUNDS], UiTheme.ACCENT, 2.2)
		if _trial.is_boss_round():
			_banner("마지막 판: %s의 보스" % Biome.name_of(_trial.biome), 2.0, Color("ff6a5a"))
	else:
		_popup_at(_me_view, "%d층 · %s" % [Game.state.floor_no, Biome.name_of(battle.biome)], UiTheme.ACCENT, 2.2)
	if battle.arena != "" and battle.foe_awake:
		_banner("판 규칙: %s" % ArenaRule.info(battle.arena)["name"], 2.2, ARENA_COL)
	if battle.wave_total > 0 and not battle.foe_awake:
		_banner("졸개 무리 %d / %d" % [battle.wave_no, battle.wave_total], 1.6, Color("ffd27a"))
	if battle.start_stun_sec > 0.0:
		_popup_at(_me_view, "지난 판의 대가: %s초 기절" % String.num(battle.start_stun_sec, 1).trim_suffix(".0"), UiTheme.ACCENT, 2.5)


## 결투 전 소개: 상대 검 그림·이름·새긴 글·기술 3개(효과만 짧게). "결투 시작"을 누르면 닫히고 싸움이 돈다.
func _show_intro() -> void:
	var foe_sw: SwordData = battle.foe.sword
	_intro = PanelContainer.new()
	_intro.set_anchors_preset(Control.PRESET_CENTER)
	_intro.custom_minimum_size = Vector2(760, 0)
	_intro.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_intro.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_intro)
	move_child(_intro, _rotate.get_index())
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	_intro.add_child(col)
	if battle.endless:
		col.add_child(UiTheme.label("끝없는 무리 — %d번째 무리마다 나서는 보스 · 체력 %d부터" % [Endless.BOSS_EVERY, battle.foe.max_hp], 22, UiTheme.DIM, false))
	elif _trial != null:
		col.add_child(UiTheme.label("검의 시련 %d/%d판%s — 적 검객 · 체력 %d · 목숨 %d" % [_trial.round_no, Gauntlet.ROUNDS, " (마지막 판: 보스 검)" if _trial.is_boss_round() else "", battle.foe.max_hp, _trial.lives], 22, UiTheme.DIM, false))
	else:
		col.add_child(UiTheme.label("%d층 %s — 적 검객 · 체력 %d" % [Game.state.floor_no, Biome.name_of(battle.biome), battle.foe.max_hp], 22, UiTheme.DIM, false))
		if Biome.note_of(battle.biome) != "":
			col.add_child(UiTheme.label("이 바이옴: %s" % Biome.note_of(battle.biome), 22, Color("9fd8ff") if battle.biome == "ice" else (Color("ff9a6a") if battle.biome == "ash" else Color("b8f0c0")), false))
	if battle.arena != "":
		var ar: Dictionary = ArenaRule.info(battle.arena)
		col.add_child(UiTheme.label("판 규칙: %s — %s%s" % [ar["name"], ar["note"], " (보스와 맞붙을 때부터)" if not battle.foe_awake else ""], 24, ARENA_COL, false))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	col.add_child(row)
	var card: SwordCard = SwordCard.new()
	card.setup(foe_sw.design, foe_sw.engrave, 2)
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(card)
	var info: VBoxContainer = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 8)
	row.add_child(info)
	info.add_child(UiTheme.label(foe_sw.name, 44, UiTheme.BAD, false))
	info.add_child(UiTheme.label("새긴 글: " + ("「%s」" % foe_sw.engrave if foe_sw.engrave != "" else "없음"), 22, UiTheme.ACCENT))
	for sk: SwordData.Skill in foe_sw.skills:
		info.add_child(UiTheme.label("· %s — %s" % [sk.name, UiTheme.skill_summary(sk)], 22, UiTheme.TEXT))
	if battle.endless:
		col.add_child(UiTheme.label("졸개 무리가 끝없이 몰려오고 갈수록 많아지고 단단해진다. 보스는 쓰러뜨릴 때마다 더 세져서 다시 온다. 쓰러질 때까지 몇 무리를 버티나? (최고 %d)" % Game.state.best_waves, 22, Color("ffd27a")))
	elif battle.wave_total > 0:
		var names: PackedStringArray = []
		for k: String in ["spear", "twin", "archer"]:
			names.append(String(Mob.SOLDIERS[k]["name"]))
		col.add_child(UiTheme.label("보스 앞에 졸개 무리 %d번이 먼저 몰려온다(%s). 다 쓰러뜨리면 보스가 나선다. 화살은 베거나 뛰어넘거나 굴러 피한다." % [battle.wave_total, "·".join(names)], 22, Color("ffd27a")))
	var go: Button = UiTheme.button("결투 시작", 33)
	go.pressed.connect(func() -> void:
		_intro.queue_free()
		_intro = null
		_controls.take_input()
		_begin())
	col.add_child(go)


func _tex(path: String) -> Texture2D:
	return load(path) if ResourceLoader.exists(path) else null


## 좌우가 이어지는 그림을 길이만큼 깐다.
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

	var L: float = battle.arena_w()
	_world = Node2D.new()
	_world.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_world.scale = Vector2(WORLD_SCALE, WORLD_SCALE)
	add_child(_world)
	# 성문 지키기는 모리내 지역(강가 마을, tools/art/region_bg.js), 나머지는 바이옴 홀
	var bg_name: String = Region.bg_of("defense") if battle.defense != null else battle.biome
	_far = _tiled(BiomeLook.arena_path(bg_name, "far"), L + 960.0)
	_world.add_child(_far)
	_near = _tiled(BiomeLook.arena_path(bg_name, "near"), L)
	_world.add_child(_near)
	_terrain = StageTerrain.new()
	_terrain.setup(battle, GROUND_Y)
	_world.add_child(_terrain)
	if battle.defense != null:
		_def_view = DefenseView.new()
		_def_view.setup(battle, GROUND_Y)
		_world.add_child(_def_view)
	_mob_layer = Node2D.new()
	_world.add_child(_mob_layer)
	_sync_mob_views()
	_foe_view = FighterView.new()
	var foe_tex: Texture2D = _tex(_foe_tex_path)
	_foe_view.setup(battle.foe, foe_tex if foe_tex != null else _tex(ENEMY_TEX), battle.foe.sword.engrave)
	_world.add_child(_foe_view)
	_me_view = FighterView.new()
	_me_view.setup(battle.me, _tex(PLAYER_TEX), _sword.engrave)
	_me_view.set_cape(Wardrobe.cape_look(Game.state))
	# 판정 거리를 그려진 칼끝에 맞춘다
	battle.me.blade = _me_view.sword_view.tip_local().length()
	battle.foe.blade = _foe_view.sword_view.tip_local().length()
	_world.add_child(_me_view)
	_weather = BiomeLook.new()
	add_child(_weather)
	_weather.setup(battle.biome)
	_arrows = ArrowLayer.new()
	_arrows.battle = battle
	_arrows.ground_y = GROUND_Y
	_world.add_child(_arrows)
	for f: Fighter in [battle.me, battle.foe]:
		for k: int in f.sword.skills.size():
			FxSheet.warm(f.sword.skill_fx(k))

	# 어둠 규칙: 상대가 걸면 내 둘레만 보인다
	_dark = ColorRect.new()
	_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dark_mat = ShaderMaterial.new()
	_dark_mat.shader = Shader.new()
	_dark_mat.shader.code = DARK_SHADER
	_dark.material = _dark_mat
	_dark.visible = false
	add_child(_dark)

	_fx = FxLayer.new()
	add_child(_fx)
	_sfx = Sfx.new()
	add_child(_sfx)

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
	var me_col: VBoxContainer = _bar_column(top, "나 — " + _sword.name, UiTheme.GOOD, Battle.MAX_HP)
	_me_bar = me_col.get_meta("bar")
	_me_hp = me_col.get_meta("hp")
	_status = UiTheme.label("", 22, UiTheme.ACCENT, false)
	me_col.add_child(_status)
	_foe_col = _bar_column(top, battle.foe.sword.name, UiTheme.BAD, battle.foe.max_hp)
	_foe_bar = _foe_col.get_meta("bar")
	_foe_hp = _foe_col.get_meta("hp")
	_foe_col.modulate.a = 0.0
	_purse = UiTheme.label("", 22, UiTheme.ACCENT, false)
	_purse.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_purse.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_purse.offset_left = -600
	_purse.offset_right = -28
	_purse.offset_top = 72
	_hud.add_child(_purse)

	_tele = UiTheme.label("", 44, Color("ff8a5a"), false)
	_tele.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tele.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_tele.offset_top = 120
	_tele.offset_left = -400
	_tele.offset_right = 400
	_hud.add_child(_tele)
	_combo_lb = UiTheme.label("", 44, UiTheme.ACCENT, false)
	_combo_lb.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	_combo_lb.offset_left = 40
	_combo_lb.offset_top = -120
	_combo_lb.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.08))
	_combo_lb.add_theme_constant_override("outline_size", 8)
	_hud.add_child(_combo_lb)
	_cast_box = VBoxContainer.new()
	_cast_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_cast_box.offset_left = -260
	_cast_box.offset_right = 260
	_cast_box.offset_top = 200
	_cast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cast_box.visible = false
	_hud.add_child(_cast_box)
	_cast_label = UiTheme.label("", 24, UiTheme.ACCENT, false)
	_cast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cast_label.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.08))
	_cast_label.add_theme_constant_override("outline_size", 6)
	_cast_box.add_child(_cast_label)
	_cast_bar = ProgressBar.new()
	_cast_bar.show_percentage = false
	_cast_bar.custom_minimum_size = Vector2(0, 16)
	_cast_bar.max_value = 1.0
	_cast_bar.add_theme_stylebox_override("background", UiTheme.box(Color("14151f"), UiTheme.LINE, 0))
	_cast_box.add_child(_cast_bar)
	_rules = UiTheme.label("", 22, Color("b9a8ff"), false)
	_rules.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rules.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_rules.offset_top = 176
	_rules.offset_left = -400
	_rules.offset_right = 400
	_hud.add_child(_rules)

	if _trial != null:
		# 목숨 3칸: 싸움 화면 위 가운데
		var lives: HBoxContainer = HBoxContainer.new()
		lives.set_anchors_preset(Control.PRESET_CENTER_TOP)
		lives.offset_left = -90
		lives.offset_right = 90
		lives.offset_top = 70
		lives.alignment = BoxContainer.ALIGNMENT_CENTER
		lives.add_theme_constant_override("separation", 10)
		lives.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hud.add_child(lives)
		for i: int in Gauntlet.LIVES:
			var hl: Label = UiTheme.label("♥", 40, UiTheme.BAD, false)
			hl.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.08))
			hl.add_theme_constant_override("outline_size", 6)
			lives.add_child(hl)
			_lives.append(hl)
		_show_lives(_trial.lives)

	_controls = TouchControls.new()
	_hud.add_child(_controls)
	_controls.set_skill_count(_sword.skills.size())
	for i: int in _sword.skills.size():
		_controls.skill_names[i] = _sword.skills[i].name

	if battle.defense != null:
		# 이동 막대보다 먼저 손가락을 받는다(뒤에 붙은 것이 먼저 받는다)
		_def_hud = DefenseHud.new()
		_def_hud.setup(battle, _def_view)
		add_child(_def_hud)

	_end_box = PanelContainer.new()
	_end_box.set_anchors_preset(Control.PRESET_CENTER)
	_end_box.offset_left = -300
	_end_box.offset_right = 300
	_end_box.offset_top = -210
	_end_box.offset_bottom = 210
	_end_box.visible = false
	add_child(_end_box)
	var end_col: VBoxContainer = VBoxContainer.new()
	end_col.add_theme_constant_override("separation", 14)
	_end_box.add_child(end_col)
	_end_label = UiTheme.label("", 44, UiTheme.ACCENT, false)
	_end_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_col.add_child(_end_label)
	_end_detail = UiTheme.label("", 22, UiTheme.TEXT, true)
	_end_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_col.add_child(_end_detail)
	_again = UiTheme.button("다시 도전", 33)
	_again.pressed.connect(func() -> void: get_tree().reload_current_scene())
	end_col.add_child(_again)
	var back: Button = UiTheme.button("탑으로", 33)
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file(TOWER_SCENE))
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


## 긴 시전 막대: 나든 적이든 0.5초 넘게 모으는 중이면 보인다.
func _show_cast() -> void:
	var who: Fighter = null
	for f: Fighter in [battle.me, battle.foe]:
		if f.state == "windup" and f.skill >= 0 and f.windup_ticks > 30:
			who = f
	_cast_box.visible = who != null and not battle.over
	if who == null:
		return
	var nm: String = who.sword.skills[who.skill].name
	var left: float = float(who.windup_ticks - who.state_t) / Battle.TICK_HZ
	var mine: bool = who == battle.me
	_cast_label.text = ("「%s」 모으는 중 %.1f초 — 맞으면 끊긴다" % [nm, left]) if mine else ("적이 「%s」 모으는 중 %.1f초 — 베어서 끊어라!" % [nm, left])
	_cast_label.add_theme_color_override("font_color", UiTheme.ACCENT if mine else Color("ff8a5a"))
	var col: Color = UiTheme.GOOD if mine else UiTheme.BAD
	_cast_bar.add_theme_stylebox_override("fill", UiTheme.box(col, col, 0))
	_cast_bar.value = clampf(float(who.state_t) / float(who.windup_ticks), 0.0, 1.0)


## 목숨 칸: 남은 것은 붉게, 잃은 것은 어둡게.
func _show_lives(n: int) -> void:
	for i: int in _lives.size():
		_lives[i].add_theme_color_override("font_color", UiTheme.BAD if i < n else Color(0.25, 0.22, 0.28))


func _bar_column(parent: Control, title: String, color: Color, max_hp: int) -> VBoxContainer:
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
	var bar: HpBar = HpBar.new()
	bar.setup(color, max_hp)
	col.add_child(bar)
	col.set_meta("bar", bar)
	col.set_meta("hp", hp)
	return col


func _physics_process(_delta: float) -> void:
	_rotate.visible = size.x < size.y
	if battle == null or battle.over or _rotate.visible or _intro != null:
		return
	if _hitstop > 0:
		_hitstop -= 1
		return
	_jitter = null
	var inp: Dictionary = _controls.take_input()
	if _def_hud != null:
		inp.merge(_def_hud.take())
	var evs: Array[Dictionary] = battle.step(inp)
	for e: Dictionary in evs:
		_on_event(e)


func _view_of(e: Dictionary) -> Node2D:
	match String(e["who"]):
		"me":
			return _me_view
		"foe":
			return _foe_view
	var id: int = int(e.get("id", 0))
	return _mob_views[id] if id >= 0 and id < _mob_views.size() else _me_view


## 새로 나온 졸개(다음 무리)에게 그림을 붙인다. 졸개 번호 = 보기 번호.
func _sync_mob_views() -> void:
	for i: int in range(_mob_views.size(), battle.mobs.size()):
		var mv: MobView = MobView.new()
		mv.tint = BiomeLook.tint(battle.biome)
		mv.setup(battle.mobs[i])
		_mob_layer.add_child(mv)
		_mob_views.append(mv)


## 화면 위 가운데 큰 글(예고·무리·보스).
func _banner(text: String, sec: float, col: Color = Color("ff8a5a")) -> void:
	_tele.text = text
	_tele.add_theme_color_override("font_color", col)
	_tele_left = sec


func _on_event(e: Dictionary) -> void:
	var v: Node2D = _view_of(e)
	match String(e["kind"]):
		"telegraph":
			_banner("「%s」" % String(e["name"]), float(battle.foe.windup_ticks) / Battle.TICK_HZ + 0.3)
			_popup_at(v, String(e["name"]), Color("ff8a5a"), 0.9)
		"slash":
			var pitch: Dictionary = {"down": 0.95, "side": 1.08, "thrust": 0.8, "air": 1.18, "spin": 0.88}
			_sfx.play("swing", -6.0 if e.get("style", "down") != "thrust" else -3.0, float(pitch.get(String(e.get("style", "down")), 0.95)) + 0.03 * (battle.tick % 3))
		"mob_in":
			_sync_mob_views()
		"tw_build", "tw_up":
			var tp: Vector2 = _world.to_global(Vector2(float(e["x"]), GROUND_Y - 20.0))
			for k: int in 4:
				_fx.hit(tp, Vector2(cos(k * 1.6), -absf(sin(k * 1.6))), UiTheme.ACCENT, 1.2)
			_sfx.play("cast", -5.0, 1.1 if e["kind"] == "tw_up" else 0.9)
			_kick(0, 0.12, 2.0)
		"tw_poor":
			_sfx.play("block", -8.0, 0.6)
			if _def_hud != null:
				_def_hud.poor()
		"tw_fire":
			if _def_view != null:
				_def_view.fire(int(e["slot"]))
			_sfx.play("swing", -12.0, 1.6 if e["kind"] != "cannon" else 0.7)
		"bolt_hit":
			var bp2: Vector2 = _world.to_global(Vector2(float(e["x"]), GROUND_Y + float(e["y"])))
			var bc: Color = DefenseView.BOLT_COL.get(String(e["kind"]), Color.WHITE)
			_fx.hit(bp2, Vector2(0, -1), bc, 1.6 if float(e["r"]) > 0.0 else 0.8)
			if float(e["r"]) > 0.0:
				_kick(0, 0.12, 2.5)
				_sfx.play("heavy", -8.0, 1.2)
		"mine_boom":
			var mp: Vector2 = _world.to_global(Vector2(float(e["x"]), GROUND_Y - 10.0))
			for k: int in 5:
				_fx.hit(mp, Vector2(cos(k * 1.3), -absf(sin(k * 1.3))), Color("ff8a3a"), 1.8)
			_kick(4, 0.25, 4.0)
			_sfx.play("heavy", -3.0, 0.8)
		"gate_hit":
			if _def_view != null:
				_def_view.gate_hit()
			_sfx.play("hit", -6.0, 0.6)
		"gate_break":
			_kick(10, 0.6, 7.0)
			_sfx.play("heavy", 0.0, 0.5)
		"wall_hit":
			if _def_view != null:
				_def_view.wall_hit(int(e["slot"]))
			_sfx.play("block", -9.0, 0.8)
		"wall_break":
			var wp: Vector2 = _world.to_global(Vector2(float(e["x"]), GROUND_Y - 24.0))
			for k: int in 4:
				_fx.hit(wp, Vector2(cos(k * 1.6), -absf(sin(k * 1.6))), Color("c8a070"), 1.4)
			_kick(3, 0.2, 3.0)
			_sfx.play("heavy", -4.0, 0.9)
		"totem":
			if _def_view != null:
				_def_view.glow(int(e["slot"]))
			_fx.hit(_world.to_global(Vector2(float(e["x"]), GROUND_Y - 40.0)), Vector2(0, -1), Color("8affb0"), 1.0)
		"down":
			if bool(e.get("last", false)):
				_banner("쓰러짐", 1.6, UiTheme.BAD)
			else:
				_banner("%d" % roundi(float(e["sec"])), float(e["sec"]), UiTheme.BAD)
			_sfx.play("heavy", -2.0, 0.7)
		"revive":
			_fx.hit(_world.to_global(Vector2(battle.me.x, GROUND_Y - 30.0)), Vector2(0, -1), UiTheme.GOOD, 1.6)
			_popup_at(_me_view, "+%d" % int(e["hp"]), UiTheme.GOOD, 1.0)
			_sfx.play("cast", -4.0, 1.2)
		"wave":
			_sync_mob_views()
			if battle.defense != null:
				_banner("무리 %d" % int(e["no"]), 1.6, Color("ff6a5a") if bool(e.get("boss", false)) else Color("ffd27a"))
				_sfx.play("block", -6.0, 0.7)
				return
			_banner(("무리 %d" % int(e["no"])) if battle.endless else ("졸개 무리 %d / %d" % [int(e["no"]), int(e["total"])]), 1.6, Color("ffd27a"))
			_sfx.play("block", -6.0, 0.7)
		"wave_clear":
			if battle.defense != null:
				_popup_at(_me_view, "+%d" % int(e["gold"]), UiTheme.ACCENT, 1.2)
				_sfx.play("coin", -4.0, 0.9)
				return
			_popup_at(_me_view, "버틴 무리 %d" % int(e["cleared"]), UiTheme.GOOD, 1.2)
		"boss_down":
			_banner("보스 격파!" if battle.defense != null else "보스 격파! 더 세져서 돌아온다", 2.0, UiTheme.GOOD)
			_kick(0, 0.3, 4.0)
		"boss":
			var arn: String = (" · 판 규칙: %s" % ArenaRule.info(battle.arena)["name"]) if battle.arena != "" else ""
			_banner("보스: %s%s" % [String(e["name"]), arn], 2.4, Color("ff6a5a"))
			_kick(0, 0.35, 3.0)
			_sfx.play("heavy", -4.0, 0.7)
		"shoot":
			_sfx.play("swing", -9.0, 1.5)
		"arrow_cut":
			var at: Vector2 = _world.to_global(Vector2(float(e["x"]), GROUND_Y + float(e["y"])))
			_fx.hit(at, Vector2(-battle.me.face, -0.4), Color("ffe6a0"), 0.9)
			_popup_at(_me_view, "화살 베기!", Color("ffe6a0"), 0.7)
			_kick(3, 0.08, 2.0)
			_sfx.play("block", -4.0, 1.3)
		"blink":
			# 순간이동: 떠난 자리와 닿은 자리에 번쩍
			var col: Color = SwordPainter.glow_color((v as FighterView).fighter.sword.design)
			_fx.hit(_world.to_global(Vector2(float(e["from"]), GROUND_Y - 30.0)), Vector2(0, -1), col, 1.2)
			_fx.hit(_world.to_global(Vector2(float(e["to"]), GROUND_Y - 30.0)), Vector2(0, -1), col, 1.2)
		"heal":
			_popup_at(v, "+%d" % int(e["n"]), UiTheme.GOOD, 0.9)
		"hp_loss":
			_popup_at(v, "-%d" % int(e["n"]), UiTheme.BAD, 0.8, 0.0, 28)
		"fx":
			_world_fx(int(e["look"]), Vector2(float(e["x"]), float(e["y"])), (v as FighterView).fighter.face)
		"say":
			_popup_at(v, "“%s”" % String(e["text"]), Color("f3e6c8"), 1.6, 26.0)
		"rule":
			_tele.text = "판이 바뀐다: %s" % RULE_NAMES.get(String(e["name"]), String(e["name"]))
			_tele_left = 1.6
			_kick(0, 0.25, 3.0)
			_sfx.play("cast", -6.0, 0.8)
		"turn":
			_popup_at(v, "차례", Color("b9a8ff"), 0.6)
		"obj_hit":
			_fx.hit(_world.to_global(Vector2(float(e["x"]), GROUND_Y + float(e["y"]))), Vector2(0, -1), Color.WHITE, 0.8)
			_sfx.play("hit", -6.0)
		"obj_gone":
			if String(e.get("why", "")) == "broken":
				_fx.hit(_world.to_global(Vector2(float(e["x"]), GROUND_Y + float(e["y"]))), Vector2(0, -1), Color("ffd27a"), 1.0)
		"skill":
			_play_skill_fx(v as FighterView, e)
			_sfx.play("cast", -4.0)
			if e["who"] == "me":
				Game.save()   # 판 밖 대가(하루 횟수·금·다음 판 기절)는 쓰는 즉시 저장
			if e["who"] == "foe":
				_tele.text = ""
		"hurt":
			var mine: bool = e["who"] == "me"
			var by: String = String(e.get("by", ""))
			if by == "tower":
				# 포탑이 맞힘: 숫자만 가볍게(멈춤·흔들림 없이)
				_popup_at(v, "-%d" % int(e["dmg"]), Color("ffd27a"), 0.5)
				return
			var heavy: bool = by == "skill" or String(e.get("style", "")) in ["thrust", "spin"]
			# 내가 적을 이어 때리면 콤보 수(1초 안에 다음 타)
			if not mine and by == "slash" and (v == _foe_view or e["who"] == "mob"):
				_combo = _combo + 1 if battle.tick - _combo_tick <= 60 else 1
				_combo_tick = battle.tick
				if _combo >= 2:
					_show_combo()
			_popup_at(v, "-%d" % int(e["dmg"]), UiTheme.BAD if mine else Color.WHITE, 0.7, 0.0, 34 if heavy else 28)
			_impact(v, _hit_color(e, v), 1.8 if heavy else 1.0)
			if mine:
				_kick(6 if heavy else 5, 0.28, 5.0 if heavy else 4.0)
				_sfx.play("heavy" if heavy else "hurt", -2.0)
			else:
				_kick(8 if heavy else 4, 0.3 if heavy else 0.12, 5.0 if heavy else 2.0)
				_sfx.play("heavy" if heavy else "hit", -2.0, 0.95 + 0.05 * (battle.tick % 3))
			_jitter = v
		"dodge":
			_popup_at(v, "피함", UiTheme.GOOD, 0.7)
		"block":
			_popup_at(v, "막음", Color(0.6, 0.85, 1.0), 0.7)
			_impact(v, Color(0.6, 0.85, 1.0), 0.7)
			_kick(3, 0.1, 2.0)
			_sfx.play("block", -4.0)
		"interrupt":
			_popup_at(v, "끊겼다!", UiTheme.ACCENT, 0.9)
			if e["who"] == "foe":
				_tele.text = ""
		"no_attack":
			if e["who"] == "me" and battle.tick - _no_attack_note > 30:
				_no_attack_note = battle.tick
				_popup_at(v, "베기·기술 금지 %.1f초" % (float(battle.me.no_attack_t) / Battle.TICK_HZ), UiTheme.DIM, 0.8)
		"mob_dead":
			_popup_at(v, "+%d 동전" % int(e["coins"]), UiTheme.ACCENT, 0.9)
			_impact(v, SwordPainter.glow_color(battle.me.sword.design), 1.6)
			_kick(6, 0.18, 3.0)
			_sfx.play("kill", -2.0)
			_jitter = v
		"mob_down":
			_popup_at(v, "쓰러졌다…?", UiTheme.DIM, 0.9)
			_impact(v, Color("b8f0c0"), 1.0)
			_sfx.play("hit", -4.0, 0.8)
		"mob_revive":
			_popup_at(v, "다시 일어났다!", Color("b8f0c0"), 1.0)
			_fx.hit(_world.to_global(Vector2(float(e["x"]), GROUND_Y + float(e["y"]))), Vector2(0, -1), Color("8affb0"), 1.2)
			_sfx.play("cast", -6.0, 0.6)
		"mob_fuse":
			_popup_at(v, "불씨!", Color("ff9a5a"), 0.7, 26.0)
		"mob_guard":
			# 방패병이 앞에서 막음: 쇳소리, 푸른 불똥
			_popup_at(v, "막음", Color(0.6, 0.85, 1.0), 0.6)
			_impact(v, Color(0.75, 0.9, 1.0), 0.8)
			if String(e.get("by", "")) != "tower":
				_kick(2, 0.08, 2.0)
			_sfx.play("block", -6.0, 1.15)
		"mob_heal":
			var hp2: Vector2 = _world.to_global(Vector2(float(e["x"]), GROUND_Y + float(e["y"])))
			for k: int in 4:
				_fx.hit(hp2, Vector2(cos(k * 1.57), sin(k * 1.57)), Color("8affb0"), 1.2)
			if int(e["n"]) > 0:
				_popup_at(v, "+%d" % int(e["n"]), Color("8affb0"), 0.8)
				for o: Mob in battle.mobs:
					if o.alive() and o.id != int(e["id"]) and absf(o.x - float(e["x"])) <= float(e["r"]):
						_fx.hit(_world.to_global(Vector2(o.x, GROUND_Y - 30.0)), Vector2(0, -1), Color("8affb0"), 0.8)
			_sfx.play("cast", -8.0, 1.3)
		"mob_burst":
			var bp: Vector2 = _world.to_global(Vector2(float(e["x"]), GROUND_Y + float(e["y"])))
			for k: int in (6 if bool(e.get("bomb", false)) else 3):
				_fx.hit(bp, Vector2(cos(k * 2.1), sin(k * 2.1)), Color("ff8a3a"), 1.6)
			_kick(6, 0.2, 4.0)
			_sfx.play("heavy", -3.0, 0.75)
		"chill":
			if battle.tick > _chill_until:
				_popup_at(_me_view, "얼어서 느려짐", Color("9fd8ff"), 0.8)
			_chill_until = battle.tick + Battle.secs(float(e["sec"]))
		"coin":
			_popup_at(_me_view, "+1", UiTheme.ACCENT, 0.5)
			_sfx.play("coin", -8.0, 1.0 + 0.06 * (battle.tick % 4))
		"fall":
			_sfx.play("hurt", -3.0)
			_popup_at(_me_view, "떨어졌다 -%d" % int(e["dmg"]), UiTheme.BAD, 1.0)
			_kick(0, 0.3, 4.0)
		"drink":
			_popup_at(_me_view, "회복약…", UiTheme.DIM, 0.6)
		"drink_done":
			_popup_at(_me_view, "+%d" % int(e["heal"]), UiTheme.GOOD, 0.9)
		"gate":
			_kick(0, 0.35, 4.0)
			_tele.text = "결투: 「%s」" % battle.foe.sword.name
			_tele_left = 2.2
			_popup_at(_foe_view, "「%s」을(를) 쥔 검객" % battle.foe.sword.name, UiTheme.BAD, 2.2)
		"end":
			_finish()


## 판이 끝남: 보상을 저장에 넣고 결과 판을 띄운다.
func _finish() -> void:
	if battle.defense != null:
		_finish_defense()
		return
	if battle.endless:
		_finish_endless()
		return
	if _trial != null:
		_finish_trial()
		return
	var floor_before: int = Game.state.floor_no
	var r: Dictionary = Tower.finish(Game.state, battle.won, battle.coins)
	var got: Array[Dictionary] = Codex.record(Game.state, battle, floor_before)
	var lv: Dictionary = Level.gain(Game.state, Level.for_tower(battle.won, floor_before))
	Game.save()
	_end_box.visible = true
	var lines: PackedStringArray = []
	if battle.won:
		_end_label.text = "%d층 돌파!" % floor_before
		_end_label.add_theme_color_override("font_color", UiTheme.GOOD)
		lines.append("주운 동전 +%d · 층 보너스 +%d" % [int(r["coins"]), int(r["bonus"])])
		lines.append("변경권 조각 +1 (%d/%d)" % [Game.state.shards, Tower.SHARDS_PER_TICKET])
		if int(r["ticket"]) > 0:
			lines.append("조각이 모여 새김 변경권 +1!")
		_again.text = "%d층으로" % Game.state.floor_no
	else:
		_end_label.text = "쓰러졌다…"
		_end_label.add_theme_color_override("font_color", UiTheme.BAD)
		lines.append("주운 동전 +%d (남는다)" % int(r["coins"]))
		_again.text = "%d층 다시 도전" % Game.state.floor_no
	for ach: Dictionary in got:
		var rw: Dictionary = ach["reward"]
		lines.append("업적 「%s」! %s" % [String(ach["name"]), ("동전 +%d" % int(rw["coins"])) if rw.has("coins") else ("새김 변경권 +%d" % int(rw.get("tickets", 0)))])
	lines.append_array(Level.lines(lv))
	lines.append("가진 동전 %d" % Game.state.coins)
	_end_detail.text = "\n".join(lines)
	LevelCard.pop(self, lv)


## 끝없는 무리가 끝남: 버틴 무리 수가 기록, 버틴 무리·보스만큼 동전.
func _finish_endless() -> void:
	var r: Dictionary = Endless.finish(Game.state, battle.waves_cleared, battle.bosses_beaten, battle.coins)
	var got: Array[Dictionary] = Codex.record(Game.state, battle, 0)
	var lv: Dictionary = Level.gain(Game.state, Level.for_endless(battle.waves_cleared, battle.bosses_beaten))
	Game.save()
	_end_box.visible = true
	_end_label.text = "무리 %d 버팀!" % battle.waves_cleared
	_end_label.add_theme_color_override("font_color", UiTheme.GOOD if bool(r["new_best"]) else UiTheme.ACCENT)
	var lines: PackedStringArray = []
	lines.append("새 기록!" if bool(r["new_best"]) else "최고 기록 %d" % int(r["best"]))
	lines.append("쓰러뜨린 보스 %d" % battle.bosses_beaten)
	lines.append("주운 동전 +%d · 버틴 보상 +%d" % [int(r["coins"]), int(r["bonus"])])
	for ach: Dictionary in got:
		var rw: Dictionary = ach["reward"]
		lines.append("업적 「%s」! %s" % [String(ach["name"]), ("동전 +%d" % int(rw["coins"])) if rw.has("coins") else ("새김 변경권 +%d" % int(rw.get("tickets", 0)))])
	lines.append_array(Level.lines(lv))
	lines.append("가진 동전 %d" % Game.state.coins)
	_end_detail.text = "\n".join(lines)
	_again.text = "다시 도전"
	LevelCard.pop(self, lv)


## 성문 지키기가 끝남(성문이 부서짐): 막은 무리 수가 기록, 막은 무리·보스만큼 동전.
func _finish_defense() -> void:
	var d: Defense = battle.defense
	var r: Dictionary = Defense.finish(Game.state, d.cleared, d.bosses)
	var got: Array[Dictionary] = Codex.record(Game.state, battle, 0)
	var lv: Dictionary = Level.gain(Game.state, Level.for_defense(d.cleared, d.bosses))
	Game.save()
	_end_box.visible = true
	_end_label.text = "무리 %d 막음!" % d.cleared
	_end_label.add_theme_color_override("font_color", UiTheme.GOOD if bool(r["new_best"]) else UiTheme.ACCENT)
	var lines: PackedStringArray = []
	lines.append("새 기록!" if bool(r["new_best"]) else "최고 기록 %d" % int(r["best"]))
	lines.append("동전 +%d" % int(r["bonus"]))
	for ach: Dictionary in got:
		var rw: Dictionary = ach["reward"]
		lines.append("업적 「%s」! %s" % [String(ach["name"]), ("동전 +%d" % int(rw["coins"])) if rw.has("coins") else ("새김 변경권 +%d" % int(rw.get("tickets", 0)))])
	lines.append_array(Level.lines(lv))
	_end_detail.text = "\n".join(lines)
	_again.text = "다시 도전"
	LevelCard.pop(self, lv)


## 시련의 결투 하나가 끝남: 이기면 카드 고르기, 지면 목숨 -1, 시련이 끝나면 기록·보상.
func _finish_trial() -> void:
	_trial.finish_duel(battle.won, Game.table)
	var got: Array[Dictionary] = Codex.record(Game.state, battle, 0)
	var lv: Dictionary = Level.gain(Game.state, Level.for_trial(battle.won, _trial.over and _trial.cleared))
	_show_lives(_trial.lives)
	var lines: PackedStringArray = []
	for ach: Dictionary in got:
		var rw: Dictionary = ach["reward"]
		lines.append("업적 「%s」! %s" % [String(ach["name"]), ("동전 +%d" % int(rw["coins"])) if rw.has("coins") else ("새김 변경권 +%d" % int(rw.get("tickets", 0)))])
	lines.append_array(Level.lines(lv))
	LevelCard.pop(self, lv)
	if _trial.over:
		var r: Dictionary = _trial.finish(Game.state)
		Game.save()
		_end_box.visible = true
		if _trial.cleared:
			_end_label.text = "검의 시련 돌파!"
			_end_label.add_theme_color_override("font_color", UiTheme.GOOD)
		else:
			_end_label.text = "시련 끝: %d판 이김" % _trial.wins
			_end_label.add_theme_color_override("font_color", UiTheme.ACCENT)
		lines.insert(0, "새 기록!" if bool(r["new_best"]) else "최고 %d판" % Game.state.trial_best)
		lines.insert(1, "7판 다 깬 횟수 %d" % Game.state.trial_clears)
		lines.insert(2, "동전 +%d · 변경권 조각 +%d (%d/%d)" % [int(r["coins"]), int(r["shards"]), Game.state.shards, Tower.SHARDS_PER_TICKET])
		if int(r["ticket"]) > 0:
			lines.insert(3, "조각이 모여 새김 변경권 +%d!" % int(r["ticket"]))
		lines.append("시련에서 얻은 기술·강화는 사라진다.")
		_end_detail.text = "\n".join(lines)
		_again.text = "새 시련"
		return
	Game.save()
	if battle.won and not _trial.cards.is_empty():
		_show_cards(lines)
		return
	_end_box.visible = true
	if battle.won:
		_end_label.text = "%d판 승리!" % _trial.wins
		_end_label.add_theme_color_override("font_color", UiTheme.GOOD)
		_again.text = "%d판으로" % _trial.round_no
	else:
		_end_label.text = "쓰러졌다… 목숨 %d 남음" % _trial.lives
		_end_label.add_theme_color_override("font_color", UiTheme.BAD)
		_again.text = "%d판 다시 도전" % _trial.round_no
	_end_detail.text = "\n".join(lines)


## 카드 3장 중 하나를 고른다: 새 기술(방금 이긴 적 검의 기술) 또는 기술 강화. 고르면 다음 판.
func _show_cards(notes: PackedStringArray) -> void:
	# 검의 언덕 고르기 창의 카드 손맛: 뒤 화면이 0.2초에 걸쳐 흐려지고 어두워진다(blur_dim)
	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	var sm: ShaderMaterial = ShaderMaterial.new()
	sm.shader = BLUR_DIM
	sm.set_shader_parameter("dim", 0.0)
	dim.material = sm
	add_child(dim)
	move_child(dim, _rotate.get_index())
	create_tween().tween_method(func(v: float) -> void: sm.set_shader_parameter("dim", v), 0.0, 1.0, 0.2).set_ease(Tween.EASE_OUT)
	_card_panel = PanelContainer.new()
	_card_panel.set_anchors_preset(Control.PRESET_CENTER)
	_card_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_card_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	dim.add_child(_card_panel)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	_card_panel.add_child(col)
	var title: Label = UiTheme.label("%d판 승리! 카드 한 장을 고른다" % _trial.wins, 36, UiTheme.GOOD, false)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	var sub: Label = UiTheme.label("다음: %d/%d판%s · 목숨 %d" % [_trial.round_no, Gauntlet.ROUNDS, " (보스)" if _trial.is_boss_round() else "", _trial.lives], 22, UiTheme.DIM, false)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(sub)
	for n: String in notes:
		col.add_child(UiTheme.label(n, 20, UiTheme.ACCENT, false))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(row)
	for i: int in _trial.cards.size():
		var b: Button = _card_button(i, _trial.cards[i])
		row.add_child(b)
		# 커서·손가락 쪽으로 기울고 살짝 커지며, 아래에 카드 색 빛 받침줄(CardTilt)
		CardTilt.attach(b, Color("ffb35a") if String(_trial.cards[i]["kind"]) == "skill" else Color("8ad1ff"), 3.0)
	var under: Control = Control.new()
	under.custom_minimum_size = Vector2(0, 14)   # 빛 받침줄 자리
	col.add_child(under)


func _card_button(i: int, c: Dictionary) -> Button:
	var b: Button = Button.new()
	b.custom_minimum_size = Vector2(340, 240)
	var skill_card: bool = String(c["kind"]) == "skill"
	var edge: Color = Color("ffb35a") if skill_card else Color("8ad1ff")
	b.add_theme_stylebox_override("normal", UiTheme.box(Color("1b1a26"), edge, 14))
	b.add_theme_stylebox_override("hover", UiTheme.box(Color("26243a"), edge, 14))
	b.add_theme_stylebox_override("pressed", UiTheme.box(Color("32304a"), edge, 14))
	var v: VBoxContainer = VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 16
	v.offset_right = -16
	v.offset_top = 14
	v.offset_bottom = -14
	v.add_theme_constant_override("separation", 8)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var parts: Array[Label] = []
	if skill_card:
		var sk: SwordData.Skill = c["skill"]
		parts.append(UiTheme.label("새 기술", 20, edge, false))
		parts.append(UiTheme.label(String(c["name"]), 30, UiTheme.TEXT, true))
		parts.append(UiTheme.label("「%s」에서" % String(c["foe"]), 20, UiTheme.BAD, true))
		parts.append(UiTheme.label(UiTheme.skill_summary(sk), 20, UiTheme.DIM, true))
		parts.append(UiTheme.label("이번 시련 동안 %d번째 기술" % (_trial.sword.skills.size() + 1), 18, UiTheme.ACCENT, true))
	else:
		var lv: int = int(c["level"])
		parts.append(UiTheme.label("기술 강화", 20, edge, false))
		parts.append(UiTheme.label(String(c["name"]), 30, UiTheme.TEXT, true))
		parts.append(UiTheme.label("●".repeat(lv) + "○".repeat(Gauntlet.MAX_LEVEL - lv) + "  %d단" % lv, 24, UiTheme.ACCENT, false))
		parts.append(UiTheme.label(String(c["note"]), 22, UiTheme.GOOD, true))
	for l: Label in parts:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(l)
	b.pressed.connect(func() -> void: _pick_card(i, b))
	return b


## 고른 카드: 세로축으로 한 바퀴 돌며 위로 떠올라 사라지고(다른 카드는 흐려짐), 끝나면 고른 것을 넣고 다음 판으로.
func _pick_card(i: int, b: Button) -> void:
	if _card_picked:
		return
	_card_picked = true
	for t: Node in b.get_parent().find_children("CardTilt", "", true, false):
		t.set_process(false)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.pivot_offset = b.size * 0.5
	b.z_index = 1
	var tw: Tween = create_tween().set_parallel(true)
	for other: Node in b.get_parent().get_children():
		if other != b:
			tw.tween_property(other, "modulate:a", 0.0, 0.25)
	# 세로축으로 한 바퀴: 가로 크기를 cos로 줄였다 늘린다. 뒷면일 때(cos < 0)는 글을 숨긴다
	var face: Control = b.get_child(0) as Control
	tw.tween_property(b, "rotation", 0.0, 0.12)
	tw.tween_method(func(t: float) -> void:
		var c: float = cos(t * TAU)
		var grow: float = lerpf(1.0, 1.15, minf(t * 2.0, 1.0))
		b.scale = Vector2(c * grow, grow)
		face.visible = c >= 0.0, 0.0, 1.0, CARD_SPIN_SEC).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(b, "position:y", b.position.y - 260.0, CARD_SPIN_SEC).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(b, "modulate:a", 0.0, CARD_SPIN_SEC * 0.45).set_delay(CARD_SPIN_SEC * 0.55)
	tw.chain().tween_callback(func() -> void:
		_trial.pick(i)
		get_tree().reload_current_scene())


const ARENA_COL: Color = Color("b9a8ff")
const RULE_NAMES: Dictionary = {"turns": "턴제", "time": "시간", "gravity": "무게", "walls": "좁은 결투장", "flip": "좌우 뒤집힘", "dark": "어둠"}


## 콤보 수: 왼쪽에 크게 튀어나왔다 사라진다.
func _show_combo() -> void:
	_combo_lb.text = "%d 콤보!" % _combo
	_combo_left = 1.1
	_combo_lb.modulate.a = 1.0
	_combo_lb.pivot_offset = Vector2(0, 30)
	_combo_lb.scale = Vector2(1.6, 1.6)
	var tw: Tween = _combo_lb.create_tween()
	tw.tween_property(_combo_lb, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## 대본 fx: 이펙트 하나를 세계 (x, 땅 기준 y)에 한 번 튼다.
func _world_fx(idx: int, at: Vector2, face: int) -> void:
	if idx < 0:
		return
	var fx: FxSheet = FxSheet.new()
	fx.setup(idx, face)
	fx.position = Vector2(at.x, GROUND_Y + at.y)
	_world.add_child(fx)


## 대본 물체를 FxSheet로 그린다: 새 것은 만들고, 사라진 것은 지운다.
func _sync_objects() -> void:
	var seen: Dictionary = {}
	for o: ScriptRunner.Obj in battle.scripts.objects:
		if o.gone:
			continue
		seen[o.id] = true
		var fx: FxSheet = _obj_views.get(o.id)
		if fx == null:
			fx = FxSheet.new()
			fx.setup(o.look, o.face, 64.0 * o.size)
			fx.forever = true
			_world.add_child(fx)
			_obj_views[o.id] = fx
			fx.position = Vector2(o.x, GROUND_Y + o.y)
		var p: Vector2 = Vector2(o.x, GROUND_Y + o.y)
		if String(fx.base.get("role", "")) == "shot" and p.distance_squared_to(fx.position) > 0.5:
			var k: float = absf(fx.scale.y)
			fx.scale = Vector2(k, k)
			fx.rotation = (p - fx.position).angle()
		fx.position = p
	for id: int in _obj_views.keys():
		if not seen.has(id):
			var gone: FxSheet = _obj_views[id]
			_obj_views.erase(id)
			if is_instance_valid(gone):
				gone.queue_free()


## 판 규칙 표시줄과 어둠 덮개.
func _show_rules() -> void:
	var sc: ScriptRunner = battle.scripts
	var parts: PackedStringArray = []
	for name: String in sc.rules:
		var rd: Dictionary = sc.rules[name]
		var left: float = maxf(0.0, float(int(rd["until"]) - battle.tick) / Battle.TICK_HZ)
		var txt: String = RULE_NAMES.get(name, name)
		match name:
			"turns":
				txt += " — %s 차례" % ("내" if rd["turn"] == battle.me else "적")
			"time":
				var tv: float = float(rd.get("value", 1.0))
				txt = "시간 멈춤" if tv < 0.05 else ("시간 느림" if tv < 1.0 else "시간 빠름")
			"flip":
				txt += " (%s)" % ("내 조작" if sc.flipped(battle, battle.me) else "적 조작")
			"dark":
				txt += " (%s)" % ("내 눈" if rd["by"] != battle.me else "적 눈")
		if bool(rd.get("arena", false)) and left > 3600.0:
			parts.append("판 규칙: %s" % ArenaRule.info(battle.arena).get("name", txt))
		else:
			parts.append("%s %.1f초" % [txt, left])
	_rules.text = " · ".join(parts)
	# 좁은 결투장(walls): 벽 두 개를 세계에 그린다
	var walled: bool = sc.rules.has("walls")
	for k: int in 2:
		if _walls[k] == null:
			var w: ColorRect = ColorRect.new()
			w.color = Color(ARENA_COL, 0.55)
			w.size = Vector2(8, 420)
			w.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_world.add_child(w)
			_walls[k] = w
		_walls[k].visible = walled
		if walled:
			var wx: float = battle.left_wall - 30.0 if k == 0 else battle.right_wall + 22.0
			_walls[k].position = Vector2(wx, GROUND_Y - 420.0)
	var dark_me: bool = sc.dark_by() != null and sc.dark_by() != battle.me
	_dark.visible = dark_me
	if dark_me:
		var at: Vector2 = _world.get_global_transform() * (_me_view.position + Vector2(0, -30))
		_dark_mat.set_shader_parameter("hole", at - global_position)
		_dark_mat.set_shader_parameter("rect", size)
		_dark_mat.set_shader_parameter("r", 150.0)


## 기술의 이펙트(2000개 중 하나, 기술마다 다르다)를 세계 안에 튼다. 갈래(role)로 놓는 곳이 다르다:
## 과녁은 적 검객(깨어 있으면) 또는 앞쪽 가장 가까운 졸개, 없으면 앞 허공.
## dir 시전자 앞을 향해 · shot 칼끝에서 과녁으로 날아감 · hit 과녁 위 · self 시전자 위.
func _play_skill_fx(v: FighterView, e: Dictionary) -> void:
	if v == null:
		return
	var f: Fighter = v.fighter
	var idx: int = f.sword.skill_fx(int(e.get("skill", 0)))
	var role: String = String(FxCatalog.base_of(idx).get("role", "dir"))
	var feet: bool = FxSheet.grounded(idx)
	var tip: Vector2 = _world.to_local(v.sword_view.to_global(v.sword_view.tip_local()))
	var target: Node2D = null
	var aim: Vector2 = v.position + Vector2(f.face * 120.0, 0)
	if String(e.get("result", "")) == "self":
		role = "self"
	elif v == _foe_view or battle.foe_awake:
		target = _foe_view if v == _me_view else _me_view
	else:
		var best: float = INF
		for mv: MobView in _mob_views:
			var d: float = (mv.mob.x - f.x) * f.face
			if mv.mob.alive() and d > -10.0 and d < best:
				best = d
				target = mv
	if target != null:
		aim = target.position
	var chest_y: float = -30.0
	if target is MobView:
		chest_y = (target as MobView).chest_y()
	var fx: FxSheet = FxSheet.new()
	match role:
		"shot":
			fx.setup(idx, 1)
			_world.add_child(fx)
			fx.shoot(tip, aim + Vector2(0, chest_y))
			fx.arrived.connect(func(at: Vector2) -> void: _fx.hit(_world.to_global(at), Vector2(f.face, -0.25), SwordPainter.glow_color(f.sword.design), 1.0))
		"hit":
			fx.setup(idx, f.face)
			fx.position = aim + Vector2(0, 0.0 if feet else chest_y)
			_world.add_child(fx)
		"self":
			fx.setup(idx, f.face)
			fx.position = v.position + Vector2(0, 0.0 if feet else -30.0)
			_world.add_child(fx)
		_:
			fx.setup(idx, f.face)
			fx.position = v.position + Vector2(f.face * 14.0, 0.0 if feet else -30.0)
			_world.add_child(fx)


## 손맛: 멈춤(틱)과 화면 흔들림(초, 칸).
func _kick(stop: int, shake_sec: float, amp: float) -> void:
	_hitstop = maxi(_hitstop, stop)
	if _shake <= 0.0 or amp >= _shake_amp:
		_shake_amp = amp
	_shake = maxf(_shake, shake_sec)


## 때린 쪽 칼 빛 색(졸개가 때렸으면 붉은색).
func _hit_color(e: Dictionary, victim: Node2D) -> Color:
	if String(e.get("by", "")) == "mob":
		return Color("ff6a5a")
	var atk: Fighter = battle.foe if victim == _me_view else battle.me
	return SwordPainter.glow_color(atk.sword.design)


## 맞은 그림의 가슴께, 때린 쪽으로 조금 나온 곳에 불똥. 불똥은 맞은 쪽 뒤로 튄다.
func _impact(v: Node2D, color: Color, big: float) -> void:
	if v == null:
		return
	var src: float = battle.me.x
	if v == _me_view:
		src = battle.foe.x
		for mv: MobView in _mob_views:
			if mv.mob.alive() and absf(mv.mob.x - battle.me.x) < absf(src - battle.me.x):
				src = mv.mob.x
	var vx: float = v.fighter.x if v is FighterView else (v as MobView).mob.x
	var dir: float = signf(vx - src) if vx != src else 1.0
	var chest: Vector2 = Vector2(-dir * 6.0, -30.0) if v is FighterView else Vector2(-dir * 4.0, (v as MobView).chest_y())
	_fx.hit(v.to_global(chest), Vector2(dir, -0.25), color, big)


## 머리 위에 떠오르다 사라지는 글. punch > 0 이면 그 크기로 크게 튀어나왔다 줄어든다(맞은 숫자).
func _popup_at(v: Node2D, text: String, color: Color, dur: float, dy: float = 0.0, punch: int = 0) -> void:
	if not is_inside_tree() or v == null:
		return
	var lb: Label = UiTheme.label(text, punch if punch > 0 else 22, color, false)
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb.custom_minimum_size = Vector2(600, 0)
	_hud.add_child(lb)
	var slot: int = int(_pop_stack.get(v, 0))
	_pop_stack[v] = slot + 1
	get_tree().create_timer(0.6).timeout.connect(func() -> void: _pop_stack[v] = maxi(0, int(_pop_stack.get(v, 1)) - 1))
	var head: float = -96.0 if v is FighterView else -60.0
	var p: Vector2 = v.to_global(Vector2(0, head)) + Vector2(-300, -dy - slot * 30.0)
	lb.position = p
	var tw: Tween = lb.create_tween()
	if punch > 0:
		lb.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.08))
		lb.add_theme_constant_override("outline_size", 6)
		lb.pivot_offset = Vector2(300, punch * 0.6)
		lb.scale = Vector2(1.8, 1.8)
		tw.tween_property(lb, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lb, "position", p + Vector2(0, -40), dur)
	tw.parallel().tween_property(lb, "modulate:a", 0.0, dur).set_delay(dur * 0.5)
	tw.tween_callback(lb.queue_free)


func _camera_target(vw: float) -> float:
	var L: float = battle.arena_w()
	var lo: float = 0.0
	var want: float
	if battle.foe_awake:
		want = (battle.me.x + battle.foe.x) * 0.5 - vw * 0.5
		if battle.layout != null:
			lo = battle.layout.gate_x - 40.0
	else:
		want = battle.me.x - vw * (0.38 if battle.me.face > 0 else 0.62)
	var hi: float = maxf(lo, L - vw)
	if battle.scripts.rules.has("walls"):
		# 좁은 결투장: 벽 둘이 화면 안에 들도록
		var wl: float = battle.left_wall - 40.0
		var wr: float = battle.right_wall + 40.0 - vw
		if wr <= wl:
			return (wl + wr) * 0.5
		lo = maxf(lo, wl)
		hi = minf(hi, wr)
	return clampf(want, lo, maxf(lo, hi))


func _process(delta: float) -> void:
	if battle == null:
		return
	var vw: float = size.x / WORLD_SCALE
	_cam_x = lerpf(_cam_x, _camera_target(vw), clampf(delta * 5.0, 0.0, 1.0))
	var shake: Vector2 = Vector2.ZERO
	if _shake > 0.0:
		_shake -= delta
		var fall: float = clampf(_shake / 0.3, 0.3, 1.0)
		shake = Vector2(roundf(sin(_shake * 90.0) * _shake_amp * fall), roundf(cos(_shake * 71.0) * _shake_amp * 0.5 * fall))
	var ground_screen: float = size.y - (360.0 - GROUND_Y) * WORLD_SCALE
	_world.position = Vector2(-roundf(_cam_x) * WORLD_SCALE, ground_screen - GROUND_Y * WORLD_SCALE) + shake
	_far.position = Vector2(roundf(_cam_x * FAR_PARALLAX), 0)
	_weather.cam_x = _cam_x
	for v: FighterView in [_me_view, _foe_view]:
		var fi: Fighter = v.fighter
		v.position = Vector2(roundf(fi.x), roundf(GROUND_Y + fi.y))
		v.refresh(delta)
		var k: float = fi.mul("size")
		v.scale = Vector2(k, k)
		# 보이지 않음: 나는 흐릿하게, 적은 거의 안 보이게. 시간이 멈춘 쪽은 푸르게.
		var a: float = 1.0 if fi.visible() else (0.3 if v == _me_view else 0.06)
		var stopped: bool = fi.mul("time") * battle.scripts.world_time() < 0.05
		v.modulate = Color(0.6, 0.75, 1.0, a) if stopped else Color(1, 1, 1, a)
		if v == _me_view and battle.tick < _chill_until:
			v.modulate = Color(0.7, 0.88, 1.2, a)
	_sync_objects()
	_show_rules()
	if _def_view != null:
		_def_view.refresh(delta)
	for mv: MobView in _mob_views:
		mv.position = Vector2(roundf(mv.mob.x), roundf(GROUND_Y + mv.mob.y))
		mv.refresh(delta)
	# 멈춘 동안 맞은 쪽이 좌우로 떤다
	if _hitstop > 0 and is_instance_valid(_jitter):
		_jitter.position.x += 1.0 if (Engine.get_process_frames() / 2) % 2 == 0 else -1.0
	_me_bar.set_hp(battle.me.hp, battle.me.max_hp)
	_foe_bar.set_hp(battle.foe.hp, battle.foe.max_hp)
	_me_hp.text = "%d / %d" % [battle.me.hp, battle.me.max_hp]
	_foe_hp.text = "%d / %d" % [battle.foe.hp, battle.foe.max_hp]
	_foe_col.modulate.a = move_toward(_foe_col.modulate.a, 1.0 if battle.foe_awake else 0.0, delta * 3.0)
	var st: PackedStringArray = []
	var me: Fighter = battle.me
	if me.stun_t > 0:
		st.append("기절 %.1f초" % (float(me.stun_t) / Battle.TICK_HZ))
	if me.no_attack_t > 0:
		st.append("베기·기술 금지 %.1f초" % (float(me.no_attack_t) / Battle.TICK_HZ))
	if battle.scripts.flipped(battle, me):
		st.append("좌우 뒤집힘")
	if me.timer("no_move") > 0:
		st.append("못 걸음 %.1f초" % (float(me.timer("no_move")) / Battle.TICK_HZ))
	if me.shield_t > 0:
		st.append("막기 %.1f초" % (float(me.shield_t) / Battle.TICK_HZ))
	if Game.state.pending_stun > 0:
		st.append("다음 판 기절 %s초" % String.num(RuleWords.seconds("next_fight_stun", Game.state.pending_stun), 1).trim_suffix(".0"))
	_status.text = " · ".join(st)
	var left: float = maxf(0.0, (battle.layout.gate_x - me.x) if battle.layout != null else 0.0)
	var wait: String = ""
	if not battle.foe_awake:
		wait = " · 졸개 %d 남음 (무리 %d/%d)" % [battle.soldiers_left(), battle.wave_no, battle.wave_total] if battle.wave_total > 0 else " · 문까지 %d" % roundi(left / 10.0)
	if battle.endless:
		var now: String = ("보스 「%s」" % battle.foe.sword.name) if battle.foe_awake else ("졸개 %d 남음" % battle.soldiers_left())
		_purse.text = "무리 %d · 버팀 %d · 동전 %d · %s" % [battle.wave_no, battle.waves_cleared, battle.coins, now]
	elif battle.defense != null:
		var dd: Defense = battle.defense
		_purse.text = ("무리 %d · 막음 %d" % [dd.wave_no, dd.cleared]) + ((" · 보스 「%s」" % battle.foe.sword.name) if battle.foe_awake else "")
	elif _trial != null:
		_purse.text = "검의 시련 %d/%d판 · %d번 이김" % [_trial.round_no, Gauntlet.ROUNDS, _trial.wins]
	else:
		_purse.text = "%d층 · 동전 %d%s" % [Game.state.floor_no, battle.coins, wait]
	for i: int in _sword.skills.size():
		var cd_total: float = battle.cooldown_sec(me, i)
		_controls.skill_cd[i] = clampf(battle.cooldown_left(i) / maxf(0.1, cd_total), 0.0, 1.0)
		_controls.skill_ok[i] = battle.can_use(i)
	_controls.attack_ok = me.no_attack_t <= 0 and me.stun_t <= 0
	_controls.potion_count = mini(Game.state.potions, Tower.POTIONS_PER_RUN - battle.potions_used)
	_controls.potion_ok = battle.can_drink()
	if _combo_left > 0.0:
		_combo_left -= delta
		_combo_lb.modulate.a = clampf(_combo_left / 0.3, 0.0, 1.0)
	_show_cast()
	if _tele_left > 0.0:
		_tele_left -= delta
		if _tele_left <= 0.0:
			_tele.text = ""
