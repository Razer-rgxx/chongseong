class_name RemoteBody
extends Node3D
## 다른 플레이어의 상자 몸. 머리 위에 닉네임과 소음 표시(속삭임 작은 파랑, 보통 노랑, 큰 소리 크고 빨강).

const COLORS: Array[Color] = [Color(0.9, 0.35, 0.3), Color(0.3, 0.7, 0.9), Color(0.5, 0.85, 0.4), Color(0.9, 0.75, 0.3)]
const NOISE_COLORS: Array[Color] = [Color(0.4, 0.6, 1.0), Color(1.0, 0.9, 0.3), Color(1.0, 0.2, 0.15)]
const NOISE_SIZES: Array[float] = [0.12, 0.2, 0.4]

var target_pos: Vector3 = Vector3.ZERO
var target_yaw: float = 0.0
var _orb: MeshInstance3D
var _orb_mat: StandardMaterial3D
var _label: Label3D
var _noise: int = -1


func setup(index: int, nick: String) -> void:
	var col: Color = COLORS[index % COLORS.size()]
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.7, 1.2, 0.4)
	body.mesh = bm
	body.position.y = 0.6
	body.material_override = _mat(col)
	add_child(body)
	var head := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(0.4, 0.4, 0.4)
	head.mesh = hm
	head.position.y = 1.4
	head.material_override = _mat(col.lightened(0.25))
	add_child(head)
	var nose := MeshInstance3D.new()   # 보는 쪽 표시
	var nm := BoxMesh.new()
	nm.size = Vector3(0.12, 0.12, 0.2)
	nose.mesh = nm
	nose.position = Vector3(0, 1.4, -0.28)
	nose.material_override = _mat(Color(0.15, 0.15, 0.15))
	add_child(nose)
	_orb = MeshInstance3D.new()
	_orb.mesh = SphereMesh.new()
	_orb_mat = StandardMaterial3D.new()
	_orb_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_orb.material_override = _orb_mat
	_orb.position.y = 2.1
	add_child(_orb)
	_label = Label3D.new()
	_label.text = nick
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.pixel_size = 0.006
	_label.position.y = 2.6
	add_child(_label)
	set_noise(0)


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	return m


func set_nick(nick: String) -> void:
	_label.text = nick


func set_noise(level: int) -> void:
	level = clampi(level, 0, 2)
	if level == _noise:
		return
	_noise = level
	(_orb.mesh as SphereMesh).radius = NOISE_SIZES[level]
	(_orb.mesh as SphereMesh).height = NOISE_SIZES[level] * 2.0
	_orb_mat.albedo_color = NOISE_COLORS[level]


func push_state(pos: Vector3, yaw: float) -> void:
	target_pos = pos
	target_yaw = yaw
	if position == Vector3.ZERO:
		position = pos


func _process(dt: float) -> void:
	position = position.lerp(target_pos, clampf(dt * 14.0, 0.0, 1.0))
	rotation.y = lerp_angle(rotation.y, target_yaw, clampf(dt * 14.0, 0.0, 1.0))
