class_name ShhPlayer
extends CharacterBody3D
## 1인칭 몸. 이동·점프·등반(그룹 "grip" 면에 붙기)·스태미나·낙하 높이 측정.
## 내 몸은 내 PC가 책임진다(위치를 호스트로 보낸다).

signal landed(drop: float, kind: int)

var stamina: float = Tuning.STAMINA_MAX
var hanging: bool = false
var last_drop: float = 0.0
var last_kind: int = FallRules.Kind.NONE
var controls_on: bool = true

var _head: Node3D
var camera: Camera3D
var _pitch: float = 0.0
var _normal: Vector3 = Vector3.ZERO     # 붙은 면의 바깥 방향
var _peak_y: float = 0.0
var _airborne: bool = false


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	add_child(cs)
	_head = Node3D.new()
	_head.position.y = Tuning.EYE_HEIGHT
	add_child(_head)
	camera = Camera3D.new()
	camera.fov = 80.0
	camera.near = 0.05
	camera.far = 400.0
	_head.add_child(camera)
	camera.current = true
	_peak_y = global_position.y


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * Tuning.MOUSE_SENS)
		_pitch = clampf(_pitch - event.relative.y * Tuning.MOUSE_SENS, -1.45, 1.45)
		_head.rotation.x = _pitch


func look_at_dir(yaw: float, pitch: float) -> void:
	rotation.y = yaw
	_pitch = pitch
	_head.rotation.x = pitch


func yaw() -> float:
	return rotation.y


func flags() -> int:
	return NetCodec.FLAG_CLIMBING if hanging else 0


func _physics_process(dt: float) -> void:
	var move_in := Vector2.ZERO
	var want_grab: bool = false
	var jump: bool = false
	if controls_on:
		move_in = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		want_grab = Input.is_action_pressed("grab")
		jump = Input.is_action_just_pressed("jump")
	var floor_now: bool = is_on_floor()
	if hanging:
		_hang_step(dt, move_in, want_grab, jump)
	else:
		if want_grab and Stamina.can_grab(stamina) and _try_grab():
			hanging = true
			velocity = Vector3.ZERO
		else:
			_walk_step(dt, move_in, jump, floor_now)
	stamina = Stamina.step(stamina, dt, hanging, is_on_floor() and not hanging)
	_track_fall()


func _walk_step(dt: float, move_in: Vector2, jump: bool, on_floor: bool) -> void:
	var dir: Vector3 = (global_transform.basis * Vector3(move_in.x, 0.0, move_in.y)).normalized() * Tuning.WALK_SPEED
	var accel: float = 14.0 if on_floor else 3.0
	velocity.x = move_toward(velocity.x, dir.x, accel * dt)
	velocity.z = move_toward(velocity.z, dir.z, accel * dt)
	if on_floor:
		velocity.y = Tuning.JUMP_SPEED if jump else -0.5
	else:
		velocity.y -= Tuning.GRAVITY * dt
	move_and_slide()


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to, 1, [get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(q)


func _is_grip(hit: Dictionary) -> bool:
	if hit.is_empty():
		return false
	var c: Object = hit.collider
	return c is Node and (c as Node).is_in_group("grip") and absf((hit.normal as Vector3).y) < 0.6


## 눈앞의 잡을 수 있는 면에 붙는다.
func _try_grab() -> bool:
	var from: Vector3 = camera.global_position
	var fwd: Vector3 = -camera.global_transform.basis.z
	var hit: Dictionary = _ray(from, from + fwd * Tuning.GRAB_REACH)
	if not _is_grip(hit):
		return false
	_normal = Vector3((hit.normal as Vector3).x, 0.0, (hit.normal as Vector3).z).normalized()
	return true


func _release(push: Vector3 = Vector3.ZERO) -> void:
	hanging = false
	velocity = push
	_airborne = true
	_peak_y = global_position.y


func _hang_step(dt: float, move_in: Vector2, want_grab: bool, jump: bool) -> void:
	if not want_grab or Stamina.should_slip(stamina):
		_release()   # 놓거나 힘이 빠져 미끄러진다
		return
	if jump:
		_release(_normal * 3.0 + Vector3.UP * 3.5)
		return
	var chest: Vector3 = global_position + Vector3.UP * 1.0
	var hit: Dictionary = _ray(chest, chest - _normal * 1.0)
	var climb_up: float = -move_in.y
	if _is_grip(hit):
		_normal = Vector3((hit.normal as Vector3).x, 0.0, (hit.normal as Vector3).z).normalized()
	elif climb_up > 0.1 and _mantle():
		return
	else:
		_release()   # 잡을 면이 끝났다
		return
	var right: Vector3 = Vector3.UP.cross(_normal)
	velocity = (Vector3.UP * climb_up + right * move_in.x) * Tuning.CLIMB_SPEED - _normal * 1.0
	move_and_slide()


## 면 위쪽 끝을 넘어 평평한 곳으로 올라선다.
func _mantle() -> bool:
	var probe: Vector3 = global_position - _normal * 0.7 + Vector3.UP * 2.2
	var hit: Dictionary = _ray(probe, probe + Vector3.DOWN * 2.6)
	if hit.is_empty() or (hit.normal as Vector3).y < 0.7:
		return false
	global_position = (hit.position as Vector3) + Vector3.UP * 0.05
	hanging = false
	velocity = Vector3.ZERO
	_airborne = false
	_peak_y = global_position.y
	return true


## 낙하 높이: 공중에서 가장 높았던 y에서 착지 y를 뺀다. 매달리면 다시 잰다.
func _track_fall() -> void:
	if hanging:
		_peak_y = global_position.y
		_airborne = false
		return
	if is_on_floor():
		if _airborne:
			last_drop = FallRules.drop_height(_peak_y, global_position.y)
			last_kind = FallRules.classify(last_drop)
			landed.emit(last_drop, last_kind)
		_airborne = false
		_peak_y = global_position.y
	else:
		if not _airborne:
			_airborne = true
			_peak_y = global_position.y
		_peak_y = maxf(_peak_y, global_position.y)
