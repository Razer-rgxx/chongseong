extends Node3D
## 결투 장면(핵심 고리, docs/core_loop.md). 규칙은 CoreDuel이 30Hz 틱으로 돌리고 여기는 입력을 모아 넘기고 그린다.
## 입력: 좌클릭 짧게 = 빠른 베기, 길게 눌렀다 떼기 = 무거운 베기(칼이 위로 올라가며 빛남), 우클릭 누르고 있기 = 받기
## (키보드 J / K·Space, 패드 A·RT / B·LT). 맞기 직전에 받기를 누르면 흘리기. Esc는 언덕으로. F2는 수치 조절 창.
## 세계에는 글자를 띄우지 않는다. 체력·이름·알림은 엘든 링식 화면 글자다.

const HILL: String = GameMode.HILL
const FOE_DIST: float = 2.5
const SHAKE_DECAY: float = 7.0

var data: CoreData
var meta: Meta
var duel: CoreDuel
var foe_data: CoreFoeData
var _env: Environment
var _sun: DirectionalLight3D
var _cam: Camera3D
var _sfx: Sfx
var _fx: HitFx
var _me: CoreFighter
var _foe: CoreFighter
var _acc: float = 0.0
var _atk: bool = false
var _blk: bool = false
var _shake: float = 0.0
var _ui: CanvasLayer
var _root: Control
var _fade: ColorRect
var _band: Band
var _title: Label
var _me_bar: LifeBar
var _foe_bar: LifeBar
var _flash: ColorRect
var _leaving: bool = false
var _end_ready: bool = false
var _t: float = 0.0
var _rng := RandomNumberGenerator.new()   # 꾸밈용(규칙의 시드와 따로)


func _ready() -> void:
	GameSettings.ensure()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_rng.randomize()
	var game := GameData.load_default()
	data = CoreData.load_default(true)
	meta = Meta.load_or_new()
	foe_data = data.foes[clampi(CoreSession.foe_index, 0, data.foes.size() - 1)]
	duel = CoreDuel.new(data, foe_data, meta.core_sword, int(Time.get_unix_time_from_system()) ^ int(Time.get_ticks_usec()))
	Grid.size = Vector2i(34, 22)
	var we := WorldEnvironment.new()
	_env = CoreStage.environment()
	we.environment = _env
	add_child(we)
	_sun = DirectionalLight3D.new()
	add_child(_sun)
	HillBuilder.build(self, _env, game.forms)
	CoreStage.dusk(_env, _sun, 0.35)
	_cam = Camera3D.new()
	_cam.fov = 52.0
	add_child(_cam)
	_sfx = Sfx.new()
	add_child(_sfx)
	_fx = HitFx.new()
	add_child(_fx)
	_build_fighters(game)
	_build_ui()
	_connect()
	_place_camera(0.0)
	CoreTuneWindow.attach(_ui, data, "duel", foe_data)
	_band.show_for(foe_data.display_name, 2.0)


func _build_fighters(game: GameData) -> void:
	var form: FormData = game.forms[1] if game.forms.size() > 1 else null
	var mine: Color = Color(0.7, 0.72, 0.78)
	if not meta.core_sword.inlays.is_empty():
		mine = Color.html(str(meta.core_sword.inlays[-1]["col"]))
	var c: Vector3 = CoreStage.ARENA
	_me = CoreFighter.new()
	add_child(_me)
	_me.setup(form, 1, 101, Color.WHITE, Color(0.33, 0.34, 0.4), mine, Color(0.18, 0.2, 0.28), false)
	_me.position = c + Vector3(-FOE_DIST, 0, 0)
	_me.rotation.y = -PI / 2.0
	_foe = CoreFighter.new()
	add_child(_foe)
	var fc: Color = foe_data.color
	_foe.setup(game.forms[0] if not game.forms.is_empty() else null, 0, 17 + foe_data.order, Color.WHITE, fc.darkened(0.55), foe_data.prize_color, fc.darkened(0.7), true)
	_foe.position = c + Vector3(FOE_DIST, 0, 0)
	_foe.rotation.y = PI / 2.0
	# 칼 새김 색은 내 칼 둘레의 옅은 빛으로
	_me.glow.light_color = mine


func _build_ui() -> void:
	_ui = CanvasLayer.new()
	add_child(_ui)
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_root)
	UiKit.vignette(_root)
	_flash = ColorRect.new()
	_flash.color = Color(1.0, 0.92, 0.75, 0.0)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_flash)
	_title = CoreStage.sword_title(_root, meta.core_sword.title())
	# 내 체력: 왼쪽 위
	_me_bar = LifeBar.new()
	_me_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_me_bar.position = Vector2(24, 24)
	_root.add_child(_me_bar)
	_me_bar.set_hp(duel.me.hp, duel.me.max_hp)
	# 상대: 아래 가운데, 이름 위에 체력 막대(엘든 링 우두머리 막대)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	box.offset_top = -120.0
	box.offset_bottom = -40.0
	box.offset_left = -300.0
	box.offset_right = 300.0
	box.alignment = BoxContainer.ALIGNMENT_END
	box.add_theme_constant_override("separation", 2)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(box)
	var nm := UiKit.label(foe_data.display_name, 20, UiKit.TEXT)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.soft_shadow(nm)
	box.add_child(nm)
	_foe_bar = LifeBar.new()
	_foe_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(_foe_bar)
	_foe_bar.set_hp(duel.foe.hp, duel.foe.max_hp)
	_band = Band.make(_root, 110.0, 640.0, 54.0, 24)
	_fade = CoreStage.fade_in(_root, 0.7)


func _connect() -> void:
	duel.swung.connect(_on_swung)
	duel.parried.connect(_on_parried)
	duel.blocked.connect(_on_blocked)
	duel.guard_broken.connect(_on_guard_broken)
	duel.hit.connect(_on_hit)
	duel.scarred.connect(_on_scarred)
	duel.ended.connect(_on_ended)


# ---------------------------------------------------------------- 신호

func _mid() -> Vector3:
	return CoreStage.ARENA + Vector3(0, 1.3, 0)


func _on_swung(by_me: bool, heavy: bool, feint: bool) -> void:
	if feint:
		return
	var who: CoreFighter = _me if by_me else _foe
	_sfx.play(&"swish_big" if heavy else &"swish", who.chest(), -2.0)


func _on_parried(by_me: bool) -> void:
	_sfx.play(&"hit_big", _mid(), 0.0, 1.5)
	_fx.sparks(_mid(), Vector3(0, 0.6, 0), true)
	_fx.sparks(_mid(), Vector3(0, 0.3, 1.0), true)
	_fx.hit_light(_mid(), true, 1.6, Color(1.0, 0.9, 0.65))
	_shake = maxf(_shake, 0.35)
	_flash.color.a = 0.28
	_band.show_for("흘렸다" if by_me else "흘렸다 · 내가 휘청", 0.8)


func _on_blocked(by_me: bool, heavy: bool) -> void:
	_sfx.play(&"hit", _mid(), 0.0)
	var guarder: CoreFighter = _me if by_me else _foe
	_fx.sparks(guarder.chest() + Vector3(0, 0.1, 0) + guarder.global_transform.basis.z * -0.5, (_foe.position - _me.position).normalized() * (-1.0 if by_me else 1.0), heavy)
	_shake = maxf(_shake, 0.2 if not heavy else 0.3)
	if by_me:
		_band.show_for("받았다 · 칼에 상처", 0.8)


func _on_guard_broken(by_me: bool) -> void:
	_sfx.play(&"break", _mid())
	_shake = maxf(_shake, 0.4)
	_band.show_for("자세가 깨졌다" if by_me else "막기를 깼다", 0.9)


func _on_hit(by_me: bool, heavy: bool, _dmg: float, was_stag: bool) -> void:
	var target: CoreFighter = _foe if by_me else _me
	var dir: Vector3 = (_foe.position - _me.position).normalized() * (1.0 if by_me else -1.0)
	_fx.blood(target.chest(), dir, heavy)
	_sfx.play(&"hit_big" if heavy else &"hit_flesh", target.chest(), 0.0)
	_shake = maxf(_shake, 0.45 if heavy else 0.25)
	if was_stag and by_me:
		_band.show_for("휘청인 상대를 맞혔다", 0.8)
	_sync_bars()


func _on_scarred(r: Dictionary) -> void:
	meta.save()
	_title.text = meta.core_sword.title()
	var tw := create_tween()
	_title.modulate = Color(1.0, 0.6, 0.5)
	tw.tween_property(_title, "modulate", Color.WHITE, 0.6)


func _on_ended(win: bool) -> void:
	meta.save()
	_band.show_for("쓰러뜨렸다" if win else "쓰러졌다 · 칼에 상처만 남는다", 3.0)
	await get_tree().create_timer(1.6).timeout
	if _leaving or not is_inside_tree():
		return
	_end_ready = true
	var prize: String = ""
	if win and not meta.core_sword.prizes.is_empty():
		prize = "전리품: " + str(meta.core_sword.prizes[-1]["n"]) + " · "
	_band.show_key("E", prize + "언덕으로")


# ---------------------------------------------------------------- 입력

func _unhandled_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null:
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_atk = mb.pressed
			_end_click(mb.pressed)
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			_blk = mb.pressed
	var k := event as InputEventKey
	if k != null and not k.echo:
		match k.physical_keycode:
			KEY_J:
				_atk = k.pressed
			KEY_K, KEY_SPACE:
				_blk = k.pressed
			KEY_E:
				if k.pressed:
					_end_click(true)
			KEY_ESCAPE:
				if k.pressed:
					_leave()
	var jb := event as InputEventJoypadButton
	if jb != null:
		if jb.button_index == JOY_BUTTON_A or jb.button_index == JOY_BUTTON_RIGHT_SHOULDER:
			_atk = jb.pressed
			_end_click(jb.pressed)
		elif jb.button_index == JOY_BUTTON_B or jb.button_index == JOY_BUTTON_LEFT_SHOULDER:
			_blk = jb.pressed
	var jm := event as InputEventJoypadMotion
	if jm != null:
		if jm.axis == JOY_AXIS_TRIGGER_RIGHT:
			_atk = jm.axis_value > 0.5
		elif jm.axis == JOY_AXIS_TRIGGER_LEFT:
			_blk = jm.axis_value > 0.5


func _end_click(pressed: bool) -> void:
	if pressed and _end_ready:
		_leave()


func _leave() -> void:
	if _leaving:
		return
	_leaving = true
	meta.save()
	CoreSession.spawn = Vector3(NAN, 0, 0)
	CoreStage.go(self, _fade, HILL)


# ---------------------------------------------------------------- 매 화면

func _process(delta: float) -> void:
	_t += delta
	if not _leaving:
		_acc += minf(delta, 0.1)
		var d: float = duel.dt()
		while _acc >= d and not duel.over:
			_acc -= d
			duel.step(_atk, _blk)
	_me.pose(duel.me, duel.charge_amount(), delta)
	_foe.pose(duel.foe, 0.0, delta)
	_sync_bars()
	_flash.color.a = maxf(0.0, _flash.color.a - delta * 1.6)
	_place_camera(delta)


func _sync_bars() -> void:
	_me_bar.set_hp(duel.me.hp, duel.me.max_hp)
	_foe_bar.set_hp(duel.foe.hp, duel.foe.max_hp)


## 3인칭: 내 어깨 뒤쪽 위에서 상대를 본다. 맞으면 흔들린다. 쓰러지면 천천히 물러난다.
func _place_camera(delta: float) -> void:
	_shake *= exp(-delta * SHAKE_DECAY)
	var c: Vector3 = CoreStage.ARENA
	var back: float = 3.4 + (1.2 if duel.over else 0.0)
	var pos: Vector3 = _me.position + Vector3(-back + 0.8, 1.9, 3.0)
	var look: Vector3 = c + Vector3(0.6, 1.25, 0.0)
	pos += Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * _shake * 0.25
	_cam.position = pos
	_cam.look_at(look, Vector3.UP)
