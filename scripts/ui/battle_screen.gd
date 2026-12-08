extends Control
## 싸움 화면: 적 한 마리, 내 체력 5칸, 매 턴 기술 3개 중 하나. 싸움 중에는 AI를 부르지 않는다.
## 규칙은 Battle(scripts/core)이 하고, 여기는 보여 주기만 한다.

const FORGE_SCENE: String = "res://scenes/forge.tscn"
const ENEMY_TEX: String = "res://assets/enemy/rat_king.png"
const ENEMY_PX: int = 5

var battle: Battle
var _sword: SwordData
var _enemy: TextureRect
var _enemy_bar: ProgressBar
var _enemy_hp_label: Label
var _hearts: HeartsView
var _status: Label
var _story: Label
var _cost: Label
var _enemy_line: Label
var _buttons: Array[Button] = []
var _skip_btn: Button
var _end_box: VBoxContainer
var _end_label: Label
var _fx: FxLayer
var _view: SwordCard
var _locked: bool = false


func _ready() -> void:
	theme = UiTheme.get_theme()
	if Game.state.sword == null:
		Game.state.set_sword(DefaultSword.make(Game.table))
	_sword = Game.state.sword
	battle = Battle.new(_sword, Game.state, Game.next_seed(), Game.today())
	Game.save()
	_build()
	if battle.stun > 0:
		_story.text = "지난 판의 대가: %d턴 못 움직인다" % battle.stun
	else:
		_story.text = "%s이(가) 길을 막는다." % Battle.ENEMY_NAME
	_refresh()


func _build() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = UiTheme.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	margin.add_theme_constant_override("margin_top", 40)
	margin.add_theme_constant_override("margin_bottom", 36)
	add_child(margin)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	margin.add_child(col)

	# 적
	var top: HBoxContainer = HBoxContainer.new()
	col.add_child(top)
	top.add_child(UiTheme.label(Battle.ENEMY_NAME, 33, UiTheme.BAD, false))
	var sp: Control = Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	_enemy_hp_label = UiTheme.label("", 22, UiTheme.DIM, false)
	top.add_child(_enemy_hp_label)
	_enemy_bar = ProgressBar.new()
	_enemy_bar.show_percentage = false
	_enemy_bar.custom_minimum_size = Vector2(0, 24)
	_enemy_bar.max_value = battle.enemy_max
	_enemy_bar.add_theme_stylebox_override("background", UiTheme.box(Color("14151f"), UiTheme.LINE, 0))
	_enemy_bar.add_theme_stylebox_override("fill", UiTheme.box(UiTheme.BAD, UiTheme.BAD, 0))
	col.add_child(_enemy_bar)

	var stage: CenterContainer = CenterContainer.new()
	stage.custom_minimum_size = Vector2(0, 400)
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(stage)
	_enemy = TextureRect.new()
	_enemy.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_enemy.stretch_mode = TextureRect.STRETCH_SCALE
	if ResourceLoader.exists(ENEMY_TEX):
		var tex: Texture2D = load(ENEMY_TEX)
		_enemy.texture = tex
		_enemy.custom_minimum_size = tex.get_size() * ENEMY_PX
	else:
		_enemy.custom_minimum_size = Vector2(320, 320)
	stage.add_child(_enemy)

	_story = UiTheme.label("", 22, UiTheme.TEXT)
	_story.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_story.custom_minimum_size = Vector2(0, 60)
	col.add_child(_story)
	_cost = UiTheme.label("", 22, UiTheme.ACCENT)
	_cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_cost)
	_enemy_line = UiTheme.label("", 22, UiTheme.DIM)
	_enemy_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_enemy_line)

	# 나
	var me: HBoxContainer = HBoxContainer.new()
	me.add_theme_constant_override("separation", 18)
	col.add_child(me)
	_view = SwordCard.new()
	_view.setup(_sword.design, _sword.engrave, 2)
	me.add_child(_view)
	var me_col: VBoxContainer = VBoxContainer.new()
	me_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	me.add_child(me_col)
	_hearts = HeartsView.new()
	me_col.add_child(_hearts)
	_status = UiTheme.label("", 22, UiTheme.DIM)
	me_col.add_child(_status)

	for i: int in _sword.skills.size():
		var b: Button = UiTheme.button("", 22)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(0, 92)
		b.pressed.connect(_on_skill.bind(i))
		col.add_child(b)
		_buttons.append(b)
	_skip_btn = UiTheme.button("몸이 굳었다 — 턴 넘기기", 22)
	_skip_btn.pressed.connect(_on_skip)
	col.add_child(_skip_btn)

	_end_box = VBoxContainer.new()
	_end_box.add_theme_constant_override("separation", 10)
	col.add_child(_end_box)
	_end_label = UiTheme.label("", 44, UiTheme.ACCENT)
	_end_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_box.add_child(_end_label)
	var again: Button = UiTheme.button("다시 싸운다", 22)
	again.pressed.connect(func() -> void: get_tree().reload_current_scene())
	_end_box.add_child(again)
	var back: Button = UiTheme.button("검으로 돌아간다", 22)
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file(FORGE_SCENE))
	_end_box.add_child(back)

	_fx = FxLayer.new()
	add_child(_fx)


func _refresh() -> void:
	_enemy_bar.value = battle.enemy_hp
	_enemy_hp_label.text = "%d / %d" % [battle.enemy_hp, battle.enemy_max]
	_hearts.set_hp(battle.me_hp)
	var st: PackedStringArray = []
	if battle.shield > 0:
		st.append("막기 %d" % battle.shield)
	if battle.enemy_skip > 0:
		st.append("적 쉼 %d" % battle.enemy_skip)
	if battle.no_attack > 0:
		st.append("공격 못 함 %d" % battle.no_attack)
	if battle.stun > 0:
		st.append("못 움직임 %d" % battle.stun)
	if Game.state.pending_stun > 0:
		st.append("다음 판 못 움직임 %d" % Game.state.pending_stun)
	_status.text = " · ".join(st) if not st.is_empty() else "턴 %d" % (battle.turn + 1)
	for i: int in _buttons.size():
		var sk: SwordData.Skill = _sword.skills[i]
		var b: Button = _buttons[i]
		var left: int = Game.state.uses_left(i, battle.date)
		var extra: String = ""
		if left >= 0:
			extra = "  (오늘 %d번 남음)" % left
		if Game.state.crack[i] > 0:
			extra += "  (금 -%d)" % Game.state.crack[i]
		b.text = "%s\n%s%s" % [sk.name, RuleWords.describe_list(battle.power(i), false), extra]
		b.disabled = _locked or not battle.can_use(i)
		b.visible = not battle.over
	_skip_btn.visible = not battle.over and battle.stun > 0
	_skip_btn.disabled = _locked
	_end_box.visible = battle.over
	if battle.over:
		_end_label.text = "이겼다!" if battle.won else "졌다…"
		_end_label.add_theme_color_override("font_color", UiTheme.GOOD if battle.won else UiTheme.BAD)


func _enemy_center() -> Vector2:
	return _enemy.global_position + _enemy.size / 2.0


func _on_skill(i: int) -> void:
	if _locked or not battle.can_use(i):
		return
	var ev: Dictionary = battle.use_skill(i)
	Game.save()
	var sk: SwordData.Skill = _sword.skills[i]
	_story.text = "「%s」 %s" % [sk.name, sk.text]
	var nm: String = String(ev.get("cost_name", ""))
	_cost.text = "대가: %s%s" % [(nm + " — ") if nm != "" else "", RuleWords.describe_list(ev["cost"], true)]
	var strength: float = 1.0 + Balance.effect_score(ev["effects"], Game.table) / 20.0
	_fx.play(_sword.fx_kind, Color.from_hsv(_sword.fx_hue / 360.0, 0.7, 1.0), _view.sprite.to_global(_view.sprite.tip_local()), _enemy_center(), strength)
	if ev.get("blocked", false):
		_enemy_line.text = "공격 못 함: 칼이 닿지 않았다"
	else:
		_hit_enemy()
	await _play_enemy(ev)


func _on_skip() -> void:
	if _locked:
		return
	var ev: Dictionary = battle.skip_turn()
	Game.save()
	_story.text = "몸이 굳어 움직이지 못한다."
	_cost.text = ""
	await _play_enemy(ev)


func _hit_enemy() -> void:
	var tw: Tween = create_tween()
	_enemy.modulate = Color(3, 3, 3)
	tw.tween_property(_enemy, "modulate", Color.WHITE, 0.25)


func _play_enemy(ev: Dictionary) -> void:
	_locked = true
	_refresh_hp_only()
	await get_tree().create_timer(0.55).timeout
	var e: Dictionary = ev.get("enemy", {})
	if e.has("skip"):
		_enemy_line.text = "%s이(가) 움직이지 못한다." % Battle.ENEMY_NAME
	elif e.has("shielded"):
		_enemy_line.text = "%s의 공격을 막았다." % Battle.ENEMY_NAME
	elif e.has("dmg"):
		_enemy_line.text = "%s의 공격! 체력 -%d" % [Battle.ENEMY_NAME, int(e["dmg"])]
		_shake()
	else:
		_enemy_line.text = ""
	_locked = false
	_refresh()


func _refresh_hp_only() -> void:
	_enemy_bar.value = battle.enemy_hp
	_enemy_hp_label.text = "%d / %d" % [battle.enemy_hp, battle.enemy_max]
	for b: Button in _buttons:
		b.disabled = true
	_skip_btn.disabled = true


func _shake() -> void:
	var tw: Tween = create_tween()
	for k: int in 4:
		tw.tween_property(self, "position", Vector2(12 if k % 2 == 0 else -12, 0), 0.04)
	tw.tween_property(self, "position", Vector2.ZERO, 0.04)
