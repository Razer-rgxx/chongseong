class_name FocusFx
extends CanvasLayer
## 화면 집중(2026-11-30 사용자: "화면 집중되는 거 강조"): 큰 타격·마무리·마무리 슬로모션 순간에
## 가장자리가 어두워지며 조여 들고 집중선이 맞은 자리로 모인다. 규칙과 무관한 화면 꾸밈, 값은 Juice "9. 화면 집중".
## 어느 장면이든 FocusFx.pulse(tree, 세기, 초, 화면 점)만 부르면 루트에 하나 얹혀 돈다(HUD 아래 층).

static var _node: FocusFx = null

var _rect: ColorRect
var _mat: ShaderMaterial
var _amount: float = 0.0      ## 지금 세기
var _peak: float = 0.0        ## 이번 펄스의 세기
var _hold: float = 0.0        ## 꽉 찬 채 머무는 남은 실제 초
var _fade: float = 0.3        ## 풀리는 실제 초
var _center := Vector2(0.5, 0.5)
var _step_acc: float = 0.0
var _step: float = 0.0


## amount 0~1, secs: 꽉 찬 채 머무는 실제 초(슬로모션이어도 실제 시간), at: 화면 좌표 0~1(맞은 자리).
static func pulse(tree: SceneTree, amount: float, secs: float, at: Vector2 = Vector2(-1, -1)) -> void:
	if tree == null or tree.root == null:
		return
	if not is_instance_valid(_node):
		_node = FocusFx.new()
		tree.root.add_child.call_deferred(_node)
	_node._start(amount, secs, at)


## 장면의 규칙을 지켜본다: 적을 쓰러뜨릴 때마다 그 자리로 화면 집중(허수아비는 빼고).
static func watch(rules: Rules, scene: Node) -> void:
	rules.enemy_died.connect(func(e: Enemy) -> void:
		if not is_instance_valid(scene) or not scene.is_inside_tree() or (e.data and e.data.still):
			return
		var at: Vector3 = Grid.cells_to_world(e.pos) + Vector3(0, 1.0, 0)
		pulse(scene.get_tree(), Juice.FOCUS_FINISH, Juice.FOCUS_FINISH_TIME, screen_of(scene.get_viewport(), at)))


## 3D 위치를 화면 점(0~1)으로(카메라가 없거나 뒤면 가운데).
static func screen_of(vp: Viewport, at: Vector3) -> Vector2:
	var cam: Camera3D = vp.get_camera_3d() if vp else null
	if cam == null or cam.is_position_behind(at):
		return Vector2(0.5, 0.5)
	var p: Vector2 = cam.unproject_position(at)
	var sz: Vector2 = vp.get_visible_rect().size
	return Vector2(clampf(p.x / sz.x, 0.1, 0.9), clampf(p.y / sz.y, 0.1, 0.9))


func _init() -> void:
	layer = -1   # 3D 위, HUD·창 아래
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://scripts/world/focus_fx.gdshader")
	_mat.set_shader_parameter("lines", float(Juice.FOCUS_LINES_WEB if Juice.web() else Juice.FOCUS_LINES))
	_rect.material = _mat
	_rect.visible = false
	add_child(_rect)


func _start(amount: float, secs: float, at: Vector2) -> void:
	if amount * Juice.FOCUS_MAX < _amount * 0.8 and _hold > 0.0:
		return   # 더 센 집중이 이미 돌고 있다
	_peak = clampf(amount * Juice.FOCUS_MAX, 0.0, 1.0)
	_amount = maxf(_amount, _peak * 0.6)   # 바로 대부분 차고, 나머지는 _process에서
	_hold = secs
	_fade = Juice.FOCUS_FADE
	if at.x >= 0.0:
		_center = at


func _process(_delta: float) -> void:
	var dt: float = clampf(_delta / maxf(0.05, Engine.time_scale), 0.0, 0.1)   # 슬로모션을 되돌린 실제 시간
	if _hold > 0.0:
		_hold -= dt
		_amount = move_toward(_amount, _peak, dt * Juice.FOCUS_ATTACK)
	else:
		_amount = move_toward(_amount, 0.0, dt * _peak / maxf(0.01, _fade))
	_rect.visible = _amount > 0.002
	if not _rect.visible:
		return
	_step_acc += dt
	if _step_acc >= Juice.FOCUS_FLICKER:   # 선이 새로 흩어진다(떨림)
		_step_acc = 0.0
		_step += 1.0
	var sz: Vector2 = get_viewport().get_visible_rect().size
	_mat.set_shader_parameter("amount", _amount)
	_mat.set_shader_parameter("center", _center)
	_mat.set_shader_parameter("aspect", sz.x / maxf(1.0, sz.y))
	_mat.set_shader_parameter("step_t", _step)
