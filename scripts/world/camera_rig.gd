extends Camera3D
## 카메라. 기본은 3인칭(영주 등 뒤, 마우스로 둘러봄). V로 쿼터뷰(위에서 비스듬히)와 바꾼다.
## 목표를 부드럽게 따라가고, 휠로 거리를 바꾸고, 맞힐 때 흔들린다.

enum Mode { THIRD, QUARTER }

@export var mode: Mode = Mode.THIRD

@export_group("3인칭")
@export var third_distance: float = 8.0
## 어깨 너머로 보도록 오른쪽으로 비키는 거리(m).
@export var shoulder: float = 0.7
## 바라보는 점의 높이(m).
@export var look_height: float = 1.6
@export var pitch_min_deg: float = -5.0
@export var pitch_max_deg: float = 60.0
@export var mouse_sensitivity: float = 0.0035

@export_group("쿼터뷰")
@export var pitch_deg: float = 55.0
@export var distance: float = 22.0

@export_group("공통")
@export var zoom_min: float = 0.55
@export var zoom_max: float = 1.8
@export var follow_speed: float = 24.0
## 흔들림 1일 때 몇 m까지 흔들리는지.
@export var shake_meters: float = 0.9
@export var shake_decay: float = 2.5

@export_group("모션 블러")
## 0이면 끈다. 1이면 한 프레임 동안 움직인 만큼 그대로 번진다.
@export var motion_blur: float = 0.5
## 이 거리(m) 안은 번지지 않는다(영주와 바로 앞의 적은 또렷하게).
@export var blur_mask_near: float = 9.0
## 빠르게 움직일 때 화면 가장자리가 가운데로 빨려 드는 세기(main이 돌진·갈고리 때 올린다).
var speed_blur: float = 0.0
## false면 번짐 판을 아예 그리지 않는다(웹판, WebQuality).
var blur_allowed: bool = true
## 이 값이 follow_speed보다 크면 그만큼 빨리 따라간다(갈고리로 멀리 날아갈 때 main이 올린다).
var follow_boost: float = 0.0
## 시야각을 잠깐 넓히는 값(도). 줄어들며 원래대로 돌아온다.
var fov_kick: float = 0.0
@export var fov_kick_decay: float = 18.0
## 큰 베기·마무리 때 시야각을 잠깐 좁혔다 돌아오는 값(도, 흔들기·fov_kick과 따로). 수치는 Juice.FOV_PINCH_*.
var fov_pinch: float = 0.0
## 39단계 말: 탄 정도(0~1, 장면이 HorseData.camera_blend초에 걸쳐 바꾼다). 탔으면 거리 × ride_far, 보는 점이 ride_up m 높아진다.
var ride: float = 0.0
var ride_far: float = 1.35
var ride_up: float = 0.9

var target: Vector3 = Vector3.ZERO
var zoom: float = 1.0
var shake: float = 0.0
## 3인칭에서 바라보는 방향(라디안). 0이면 -Z(북쪽)를 본다.
var yaw: float = 0.0
var pitch: float = deg_to_rad(22.0)
var _focus: Vector3 = Vector3.ZERO
## 화면 흔들림 전용. 게임 규칙의 랜덤(Rules.rng)과 따로 둔다.
var _rng := RandomNumberGenerator.new()
var _blur: MeshInstance3D = null
var _blur_mat: ShaderMaterial = null
var _prev_xf: Transform3D = Transform3D.IDENTITY
var _base_fov: float = 75.0
var _pinch_now: float = 0.0
var _pinch_hold: float = 0.0
var _radial: float = 0.0
## 타격 반동(2026-11-30, docs/hit_juice.md "11. 카메라 타격 반동"): 기울기(롤)·살짝 다가감·맞은 쪽으로 밀림.
## 셋 다 임계 감쇠 용수철이라 확 들어갔다가 튕기지 않고 감속하며 돌아온다. 수치는 Juice.CAM_*.
var _roll: float = 0.0
var _roll_v: float = 0.0
var _push: float = 0.0
var _push_v: float = 0.0
var _jolt: Vector3 = Vector3.ZERO
var _jolt_v: Vector3 = Vector3.ZERO
## 가림(2026-12-01): 3인칭에서 영주와 카메라 사이에 높은 막힘(목책·집)이 있으면 카메라를 그 앞으로 당긴다.
## 칸 단위 막힘(Rect2, [중심 Vector2, 반지름])을 장면이 넣는다. 비어 있으면 아무것도 안 한다.
var occluders_rects: Array[Rect2] = []
var occluders_circles: Array = []
## 막힘의 높이(m, 영주 발 기준). 카메라 선이 이보다 낮게 지나가면 가린 것으로 본다.
var occluder_height: float = 3.6
var _occl: float = 1.0


func _ready() -> void:
	GameSettings.ensure()   # 27단계: 저장한 소리 크기·키를 처음 한 번 적용
	_base_fov = fov
	_blur = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2.0, 2.0)
	_blur.mesh = q
	_blur_mat = ShaderMaterial.new()
	_blur_mat.shader = preload("res://scripts/world/motion_blur.gdshader")
	# 다른 반투명(베기 빛, 불꽃)보다 먼저 그려서 그것들은 번지지 않게
	_blur_mat.render_priority = -128
	_blur.material_override = _blur_mat
	_blur.extra_cull_margin = 16384.0
	_blur.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_blur)
	_prev_xf = global_transform


func snap() -> void:
	_focus = target


func add_shake(v: float) -> void:
	shake = maxf(shake, v)


func toggle_mode() -> void:
	mode = Mode.QUARTER if mode == Mode.THIRD else Mode.THIRD


func third() -> bool:
	return mode == Mode.THIRD


## 3인칭에서 카메라가 보는 앞쪽(땅 위, 칸 좌표 방향).
func forward_cells() -> Vector2:
	return Vector2(-sin(yaw), -cos(yaw))


## 입력(x 오른쪽, y 아래 = 뒤)을 카메라 기준의 땅 위 방향으로 바꾼다. 쿼터뷰는 화면 그대로.
func relative_move(v: Vector2) -> Vector2:
	if mode == Mode.QUARTER:
		return v
	var f := forward_cells()
	var r := Vector2(-f.y, f.x)
	return r * v.x + f * -v.y


func look(delta: Vector2) -> void:
	var sens: float = mouse_sensitivity * GameSettings.mouse()   # 27단계: 설정의 감도 배수
	yaw -= delta.x * sens
	pitch = clampf(pitch + delta.y * sens, deg_to_rad(pitch_min_deg), deg_to_rad(pitch_max_deg))


func _process(delta: float) -> void:
	_focus = _focus.lerp(target, 1.0 - exp(-maxf(follow_speed, follow_boost) * delta))
	shake = maxf(0.0, shake - delta * shake_decay)
	var sh: Vector3 = Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.5, 0.5), _rng.randf_range(-1, 1)) * shake * shake_meters
	_spring(delta)
	if mode == Mode.THIRD:
		var back := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
		var right := Vector3(cos(yaw), 0.0, -sin(yaw))
		var pivot: Vector3 = _focus + Vector3(0.0, look_height + ride_up * ride, 0.0) + right * shoulder
		var dist: float = third_distance * lerpf(1.0, ride_far, ride) / zoom
		# 몸통 높이(발 + 0.9m)에서 카메라까지의 선으로 본다(머리 위 선은 목책 위로 지나가도 몸은 가려진다)
		var chest: Vector3 = pivot - Vector3(0.0, look_height + ride_up * ride - 0.9, 0.0)
		var want: float = _occlusion(chest, pivot + back * dist)
		# 가릴 때는 바로 당기고, 풀릴 때는 천천히 물러난다
		_occl = want if want < _occl else lerpf(_occl, want, 1.0 - exp(-4.0 * delta))
		global_position = pivot + back * (dist * _occl - _push) + sh * 0.4 + _jolt
		look_at(pivot + sh * 0.4 + _jolt * 0.5, Vector3.UP)
	else:
		var p: float = deg_to_rad(pitch_deg)
		var off: Vector3 = Vector3(0.0, sin(p), cos(p)) * (distance * lerpf(1.0, ride_far, ride) / zoom - _push * Juice.CAM_PUSH_QUARTER)
		global_position = _focus + off + sh + _jolt
		look_at(_focus + sh + _jolt * 0.5, Vector3.UP)
	if absf(_roll) > 0.0001:
		rotate_object_local(Vector3(0, 0, 1), _roll)
	fov_kick = maxf(0.0, fov_kick - delta * fov_kick_decay)
	# 조임: 목표(fov_pinch)로 빠르게 들어가고(attack), 잠깐 머문 뒤(hold) 일정 속도로 돌아온다. 3인칭·쿼터뷰 같다.
	if _pinch_hold > 0.0:
		_pinch_hold -= delta
	else:
		fov_pinch = maxf(0.0, fov_pinch - delta * Juice.FOV_PINCH_DECAY)
	_pinch_now = lerpf(_pinch_now, fov_pinch, 1.0 - exp(-Juice.FOV_PINCH_ATTACK * delta))
	fov = _base_fov + fov_kick - _pinch_now
	_radial = lerpf(_radial, speed_blur, 1.0 - exp(-12.0 * delta))
	if _blur:
		_blur.visible = blur_allowed and (motion_blur > 0.0 or _radial > 0.001)
		_blur_mat.set_shader_parameter("prev_view", Projection(_prev_xf.affine_inverse()))
		_blur_mat.set_shader_parameter("strength", motion_blur)
		_blur_mat.set_shader_parameter("mask_near", blur_mask_near)
		_blur_mat.set_shader_parameter("radial", _radial)
	_prev_xf = global_transform


## 영주(pivot) → 카메라(cam) 선이 막힘을 지나면 그 앞까지의 비율(0.2~1), 아니면 1.
func _occlusion(pivot: Vector3, cam: Vector3) -> float:
	if occluders_rects.is_empty() and occluders_circles.is_empty():
		return 1.0
	var steps: int = 32
	var start := Vector2(pivot.x, pivot.z) / Grid.CELL
	for i in range(1, steps + 1):
		var t: float = float(i) / steps
		var p: Vector3 = pivot.lerp(cam, t)
		if p.y - _focus.y >= occluder_height:
			continue
		var c := Vector2(p.x, p.z) / Grid.CELL
		if c.distance_to(start) < 0.6:   # 영주 바로 옆(등진 벽에 붙은 칸)은 세지 않는다
			continue
		var hit: bool = false
		for r in occluders_rects:
			if r.grow(0.35).has_point(c):
				hit = true
				break
		if not hit:
			for o in occluders_circles:
				if c.distance_to(o[0] as Vector2) <= float(o[1]) + 0.35:
					hit = true
					break
		if hit:
			return clampf((float(i) - 1.0) / steps, 0.15, 1.0)
	return 1.0


## 시야각을 deg도 좁힌다(줄어들며 돌아온다). 더 큰 값이 이미 있으면 그대로 둔다.
func pinch(deg: float) -> void:
	fov_pinch = maxf(fov_pinch, deg)
	_pinch_hold = Juice.FOV_PINCH_HOLD


## 타격 반동: dir = 맞은 쪽(영주 → 적, 월드), power 0~(작은 타격 CAM_POWER_HIT, 큰 베기 1, 쓰러뜨림 CAM_POWER_FINISH).
## 화면 오른쪽에서 맞으면 오른쪽으로 기운다. 크기는 용수철의 꼭대기 값이 Juice 값 × power가 되게 맞춘다.
func impact(dir: Vector3, power: float) -> void:
	if power <= 0.0:
		return
	var flat := Vector3(dir.x, 0.0, dir.z)
	var side: float = signf(flat.dot(global_transform.basis.x))
	if side == 0.0:
		side = 1.0 if _rng.randf() < 0.5 else -1.0
	var e: float = 2.718281828
	_roll_v += -side * deg_to_rad(Juice.CAM_TILT_DEG) * power * Juice.CAM_TILT_W * e
	_push_v += Juice.CAM_PUSH * power * Juice.CAM_PUSH_W * e
	if flat.length_squared() > 0.0001:
		_jolt_v += flat.normalized() * Juice.CAM_JOLT * power * Juice.CAM_JOLT_W * e


## 임계 감쇠 용수철(작은 걸음으로 나눠 안정하게). 너무 쌓이지 않게 자른다.
func _spring(delta: float) -> void:
	var steps: int = maxi(1, ceili(delta / 0.004))
	var h: float = delta / steps
	var wr: float = Juice.CAM_TILT_W
	var wp: float = Juice.CAM_PUSH_W
	var wj: float = Juice.CAM_JOLT_W
	for i in steps:
		_roll_v += (-wr * wr * _roll - 2.0 * wr * _roll_v) * h
		_roll += _roll_v * h
		_push_v += (-wp * wp * _push - 2.0 * wp * _push_v) * h
		_push += _push_v * h
		_jolt_v += (-wj * wj * _jolt - 2.0 * wj * _jolt_v) * h
		_jolt += _jolt_v * h
	_roll = clampf(_roll, -deg_to_rad(Juice.CAM_TILT_MAX), deg_to_rad(Juice.CAM_TILT_MAX))
	_push = clampf(_push, -0.2, Juice.CAM_PUSH_MAX)
	_jolt = _jolt.limit_length(Juice.CAM_JOLT * 2.5)


func kick(deg: float) -> void:
	fov_kick = maxf(fov_kick, deg)


func _unhandled_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed:
		return
	if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
		zoom = clampf(zoom * 1.1, zoom_min, zoom_max)
	elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		zoom = clampf(zoom / 1.1, zoom_min, zoom_max)


## 화면 위의 한 점이 가리키는 땅(높이 0) 위치. 땅을 안 가리키면 null. 쿼터뷰에서 마우스로 겨눌 때 쓴다.
func ground_point(screen: Vector2) -> Variant:
	var o: Vector3 = project_ray_origin(screen)
	var d: Vector3 = project_ray_normal(screen)
	if absf(d.y) < 0.0001:
		return null
	var t: float = -o.y / d.y
	if t < 0.0:
		return null
	return o + d * t
