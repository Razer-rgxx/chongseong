extends Node3D
## 새 언덕 장면(핵심 고리, docs/core_loop.md). 꽂힌 검 세 자루(이긴 것은 어둡게)와 대장간. 걸어가 E로 결투를 시작하거나 대장간에 든다.
## 이동 WASD(카메라 기준), 카메라는 마우스 오른쪽 누르고 끌기 또는 ← →. 땅·하늘은 HillBuilder를 그대로 쓴다.

const WALK: float = 4.2
const REACH: float = 2.6
const SWORD_AT: Array = [Vector3(-5.0, 0.0, -1.0), Vector3(0.0, 0.0, -3.5), Vector3(5.0, 0.0, -1.0)]
const FORGE_AT: Vector3 = Vector3(12.0, 0.0, 6.0)
const BOUNDS: Rect2 = Rect2(8.0, 4.0, 52.0, 34.0)

var data: CoreData
var meta: Meta
var _env: Environment
var _sun: DirectionalLight3D
var _cam: Camera3D
var _hero: CoreFighter
var _band: Band
var _fade: ColorRect
var _title: Label
var _yaw: float = 0.0
var _drag: bool = false
var _leaving: bool = false
var _near: int = -2   # -1 대장간, 0.. 상대, -2 없음
var _lights: Array[OmniLight3D] = []
var _forge_light := OmniLight3D.new()
var _t: float = 0.0
var _foe_nodes: Array[Node3D] = []


func _ready() -> void:
	GameSettings.ensure()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var game := GameData.load_default()
	data = CoreData.load_default(true)
	meta = Meta.load_or_new()
	Grid.size = Vector2i(34, 22)
	var we := WorldEnvironment.new()
	_env = CoreStage.environment()
	we.environment = _env
	add_child(we)
	_sun = DirectionalLight3D.new()
	add_child(_sun)
	HillBuilder.build(self, _env, game.forms)
	CoreStage.dusk(_env, _sun)
	_cam = Camera3D.new()
	_cam.fov = 55.0
	add_child(_cam)
	_planted_swords(game)
	_forge()
	var form: FormData = game.forms[1] if game.forms.size() > 1 else null
	_hero = CoreFighter.new()
	add_child(_hero)
	_hero.setup(form, 1, 101, Color.WHITE, Color(0.33, 0.34, 0.4), Color(0.7, 0.72, 0.78), Color(0.18, 0.2, 0.28), false)
	var start: Vector3 = CoreStage.ARENA + Vector3(2.8, 0, 4.5)
	if not is_nan(CoreSession.spawn.x):
		start = CoreSession.spawn
	_hero.position = start
	_hero.rotation.y = PI
	_build_ui()
	WebQuality.apply(self, _env, _sun, _cam)


func _planted_swords(game: GameData) -> void:
	for i in data.foes.size():
		var f: CoreFoeData = data.foes[i]
		var form: FormData = game.forms[(i + 1) % game.forms.size()] if not game.forms.is_empty() else null
		var sw := SwordModel.make(form, 1 + i, 300 + i * 41, f.color)
		sw.basis = Basis.from_euler(Vector3(PI + 0.07 * (i - 1), 0.5 + i, 0.05))
		var at: Vector3 = CoreStage.ARENA + SWORD_AT[i]
		sw.scale = Vector3.ONE * 1.7
		sw.position = at + Vector3(0, 1.05, 0)
		add_child(sw)
		var won: bool = meta.core_sword.has_won(f.id)
		var holder := Node3D.new()
		holder.position = at
		add_child(holder)
		if won:
			CoreStage.darken(sw, 0.65)
		else:
			var l := OmniLight3D.new()
			l.light_color = f.color.lerp(Color(1.0, 0.7, 0.4), 0.4)
			l.light_energy = 0.9
			l.omni_range = 4.0
			l.position = Vector3(0, 1.0, 0)
			holder.add_child(l)
			_lights.append(l)
		_foe_nodes.append(sw)


func _forge() -> void:
	var at: Vector3 = CoreStage.ARENA + FORGE_AT
	var root := Node3D.new()
	root.position = at
	root.rotation.y = -0.6
	add_child(root)
	if VillageModels.available("forge_shed"):
		VillageModels.put(root, "forge_shed", Vector3(0, 0, -1.2), 0.0, 1.0)
	if VillageModels.available("forge_furnace"):
		VillageModels.put(root, "forge_furnace", Vector3(-1.1, 0, 0.2), 0.0, 1.0)
	if VillageModels.available("anvil"):
		VillageModels.put(root, "anvil", Vector3(0.7, 0, 0.8), 0.0, 1.0)
	else:
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.5, 0.8, 0.9)
		b.mesh = bm
		b.position = Vector3(0.7, 0.4, 0.8)
		root.add_child(b)
	_forge_light.light_color = Color(1.0, 0.5, 0.2)
	_forge_light.light_energy = 1.8
	_forge_light.omni_range = 7.0
	_forge_light.position = Vector3(-0.8, 1.1, 0.6)
	root.add_child(_forge_light)


func _build_ui() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(root)
	UiKit.vignette(root)
	_title = CoreStage.sword_title(root, meta.core_sword.title())
	_band = Band.make(root, -90.0, 640.0, 54.0, 24)
	_fade = CoreStage.fade_in(root, 0.9)


func _unhandled_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_RIGHT:
		_drag = mb.pressed
	var mm := event as InputEventMouseMotion
	if mm != null and _drag:
		_yaw -= mm.relative.x * 0.006
	var k := event as InputEventKey
	if k != null and k.pressed and not k.echo and k.physical_keycode == KEY_E:
		_interact()
	var jb := event as InputEventJoypadButton
	if jb != null and jb.pressed and jb.button_index == JOY_BUTTON_A:
		_interact()
	if k != null and k.pressed and not k.echo and k.physical_keycode == KEY_ESCAPE:
		get_tree().change_scene_to_file("res://scenes/title/title.tscn")


func _interact() -> void:
	if _leaving or _near == -2:
		return
	_leaving = true
	CoreSession.spawn = _hero.position
	if _near == -1:
		CoreStage.go(self, _fade, GameMode.FORGE)
	else:
		CoreSession.foe_index = _near
		CoreStage.go(self, _fade, GameMode.DUEL)


func _process(delta: float) -> void:
	_t += delta
	var dir := Vector2.ZERO
	if not _leaving:
		dir = _move_input()
		_yaw -= (float(Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_LEFT))) * 1.6 * delta
	# 카메라 기준 이동: 화면 위쪽이 앞
	var fwd := Vector3(-sin(_yaw), 0.0, -cos(_yaw))
	var right := Vector3(cos(_yaw), 0.0, -sin(_yaw))
	var v: Vector3 = (right * dir.x + fwd * -dir.y)
	if v.length() > 0.05:
		v = v.normalized() * WALK
		_hero.position += v * delta
		_hero.position.x = clampf(_hero.position.x, BOUNDS.position.x, BOUNDS.end.x)
		_hero.position.z = clampf(_hero.position.z, BOUNDS.position.y, BOUNDS.end.y)
		var want: float = atan2(-v.x, -v.z)
		_hero.rotation.y = lerp_angle(_hero.rotation.y, want, clampf(delta * 12.0, 0.0, 1.0))
	_hero.pose(null, 0.0, delta)
	_near_check()
	for i in _lights.size():
		_lights[i].light_energy = 0.8 + 0.2 * sin(_t * 1.7 + i * 2.0)
	_forge_light.light_energy = 1.7 + 0.35 * sin(_t * 9.0) * sin(_t * 3.1)
	var pos: Vector3 = _hero.position + Vector3(sin(_yaw) * 4.6, 2.1, cos(_yaw) * 4.6)
	_cam.position = _cam.position.lerp(pos, clampf(delta * 6.0, 0.0, 1.0)) if _t > 0.2 else pos
	_cam.look_at(_hero.position + Vector3(0, 1.5, 0) + Vector3(-sin(_yaw), 0, -cos(_yaw)) * 2.5, Vector3.UP)


func _move_input() -> Vector2:
	var d := Vector2(float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)), float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W)))
	var pad := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if pad.length() > 0.25:
		d += pad
	return d.limit_length(1.0)


func _near_check() -> void:
	if _leaving:
		return
	var best: int = -2
	var bd: float = REACH
	for i in _foe_nodes.size():
		var dist: float = Vector2(_hero.position.x - _foe_nodes[i].position.x, _hero.position.z - _foe_nodes[i].position.z).length()
		if dist < bd:
			bd = dist
			best = i
	var fd: float = Vector2(_hero.position.x - (CoreStage.ARENA.x + FORGE_AT.x), _hero.position.z - (CoreStage.ARENA.z + FORGE_AT.z)).length()
	if fd < REACH + 1.0 and fd < bd:
		best = -1
	_near = best
	if best == -2:
		_band.hide_band()
	elif best == -1:
		_band.show_key("E", "대장간")
	else:
		var f: CoreFoeData = data.foes[best]
		_band.show_key("E", ("다시 겨룬다 · " if meta.core_sword.has_won(f.id) else "결투 · ") + f.display_name)
