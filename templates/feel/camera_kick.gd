class_name TplCameraKick
extends Node
## 카메라 손맛: 흔들기(shake), 시야각 조임(pinch: 큰 타격 때 몇 도 좁혔다가 돌아옴), 시야각 넓힘(kick: 돌진 때).
## Camera3D의 자식으로 붙이면 그 카메라의 위치(흔들기 몫)와 fov만 만진다. 카메라를 움직이는 다른 코드 뒤에 돈다(process_priority 높게).
##
## 쓰는 법:  var ck := TplCameraKick.new(); camera.add_child(ck)
##          ck.shake(0.4)   ck.pinch(5.0)   ck.kick(6.0)

@export var shake_meters: float = 0.35
@export var shake_decay: float = 2.6
@export var pinch_attack: float = 40.0   ## 조이러 들어가는 빠르기
@export var pinch_hold: float = 0.05     ## 조인 채 머무는 초
@export var pinch_decay: float = 28.0    ## 돌아오는 빠르기(도/초)
@export var kick_decay: float = 30.0

var _cam: Camera3D
var _base_fov: float = 70.0
var _shake: float = 0.0
var _pinch: float = 0.0
var _pinch_now: float = 0.0
var _hold: float = 0.0
var _kick: float = 0.0
var _last_offset: Vector3 = Vector3.ZERO
var _rng := RandomNumberGenerator.new()   # 꾸밈용(게임 규칙 랜덤과 따로)


func _ready() -> void:
	_cam = get_parent() as Camera3D
	_base_fov = _cam.fov if _cam else 70.0
	_rng.randomize()
	process_priority = 1000


func shake(v: float) -> void:
	_shake = minf(1.5, _shake + v)


func pinch(deg: float) -> void:
	_pinch = maxf(_pinch, deg)
	_hold = pinch_hold


func kick(deg: float) -> void:
	_kick = maxf(_kick, deg)


## 바탕 시야각을 바꿀 때(설정 등).
func set_base_fov(f: float) -> void:
	_base_fov = f


func _process(delta: float) -> void:
	if _cam == null:
		return
	_cam.position -= _last_offset   # 지난 흔들기 몫을 되돌린 뒤 새로 더한다
	_shake = maxf(0.0, _shake - delta * shake_decay)
	_last_offset = Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.5, 0.5), _rng.randf_range(-1, 1)) * _shake * _shake * shake_meters
	_cam.position += _last_offset
	if _hold > 0.0:
		_hold -= delta
	else:
		_pinch = maxf(0.0, _pinch - delta * pinch_decay)
	_pinch_now = lerpf(_pinch_now, _pinch, 1.0 - exp(-pinch_attack * delta))
	_kick = maxf(0.0, _kick - delta * kick_decay)
	_cam.fov = _base_fov + _kick - _pinch_now
