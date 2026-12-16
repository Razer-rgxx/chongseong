class_name GiantLevel
extends Node3D
## 상자로 만든 누운 거인(등을 대고 누움, 머리는 -Z, 발은 +Z). 해 질 녘.
## 잡을 수 있는 면은 옷(바지·허리띠·윗옷·소매·양말)이고 그룹 "grip"에 넣는다. 맨살(손·목·머리)은 못 잡는다.
## 잡을 면에는 밝은 주름 띠를 둘러 눈에 띄게 한다.

const CLOTH: Color = Color(0.28, 0.36, 0.55)
const CLOTH_LIGHT: Color = Color(0.55, 0.65, 0.9)
const BELT: Color = Color(0.45, 0.28, 0.14)
const SKIN: Color = Color(0.85, 0.62, 0.5)

var spawn_points: Array[Vector3] = []
var basket_pos: Vector3 = Vector3(7.0, 0.0, 37.0)   # 탈출 바구니 자리(아직 기능 없음)


func build() -> void:
	_environment()
	# 바닥(침대 밑 땅)
	_box("Floor", Vector3(0, -0.5, 0), Vector3(160, 1, 200), Color(0.22, 0.17, 0.13), false)
	# 발치(양말, 발바닥이 위를 봄)와 다리(바지)
	for s in [-1.0, 1.0]:
		_box("Foot", Vector3(3.0 * s, 2.0, 29.0), Vector3(3.4, 4.0, 6.0), CLOTH, true)
		_box("Leg", Vector3(3.0 * s, 2.5, 15.0), Vector3(3.6, 5.0, 22.0), CLOTH, true)
	# 엉덩이, 허리띠, 가슴
	_box("Hips", Vector3(0, 3.0, 2.0), Vector3(10.0, 6.0, 4.0), CLOTH, true)
	_box("Belt", Vector3(0, 4.2, -1.2), Vector3(11.0, 8.4, 2.4), BELT, true)
	_box("Chest", Vector3(0, 4.0, -9.0), Vector3(12.0, 8.0, 17.0), CLOTH, true)
	# 팔(소매)과 손
	for s in [-1.0, 1.0]:
		_box("Sleeve", Vector3(7.7 * s, 1.6, -8.0), Vector3(3.2, 3.2, 16.0), CLOTH, true)
		_box("Hand", Vector3(7.7 * s, 0.8, 1.9), Vector3(2.8, 1.6, 3.8), SKIN, false)
	# 목과 머리(맨살)
	_box("Neck", Vector3(0, 1.5, -19.5), Vector3(4.0, 3.0, 3.0), SKIN, false)
	_box("Head", Vector3(0, 3.5, -24.0), Vector3(7.0, 7.0, 8.0), SKIN, false)
	_basket()
	spawn_points = [Vector3(-3.0, 0.2, 37.0), Vector3(-1.0, 0.2, 38.5), Vector3(1.0, 0.2, 37.0), Vector3(3.0, 0.2, 38.5)]


func _mat(c: Color, unshaded: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _box(label: String, center: Vector3, size: Vector3, color: Color, grip: bool) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = label
	body.position = center
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(color)
	body.add_child(mi)
	if grip:
		body.add_to_group("grip")
		_folds(body, size)
	add_child(body)
	return body


## 잡을 면 표시: 몸 둘레에 밝은 주름 띠(충돌 없음, 보이기만).
func _folds(body: Node3D, size: Vector3) -> void:
	var long_axis: int = size.max_axis_index()
	var length: float = size[long_axis]
	var n: int = int(length / 2.0)
	for i in n:
		var t: float = -length * 0.5 + (i + 0.5) * (length / float(n))
		var band := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var bs: Vector3 = size + Vector3.ONE * 0.12
		bs[long_axis] = 0.22
		bm.size = bs
		band.mesh = bm
		var c: Color = CLOTH_LIGHT if long_axis != 1 else CLOTH_LIGHT.lightened(0.1)
		band.material_override = _mat(c)
		var p: Vector3 = Vector3.ZERO
		p[long_axis] = t
		band.position = p
		body.add_child(band)


func _basket() -> void:
	var root := Node3D.new()
	root.name = "Basket"
	root.position = basket_pos
	add_child(root)
	var col: Color = Color(0.7, 0.5, 0.25)
	for d in [[Vector3(0, 0.6, 1.6), Vector3(3.2, 1.2, 0.2)], [Vector3(0, 0.6, -1.6), Vector3(3.2, 1.2, 0.2)],
			[Vector3(1.6, 0.6, 0), Vector3(0.2, 1.2, 3.2)], [Vector3(-1.6, 0.6, 0), Vector3(0.2, 1.2, 3.2)], [Vector3(0, 0.05, 0), Vector3(3.2, 0.1, 3.2)]]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = d[1]
		mi.mesh = bm
		mi.material_override = _mat(col)
		mi.position = d[0]
		root.add_child(mi)


func _environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.18, 0.2, 0.42)
	sky_mat.sky_horizon_color = Color(0.95, 0.55, 0.35)
	sky_mat.ground_horizon_color = Color(0.5, 0.35, 0.3)
	sky_mat.ground_bottom_color = Color(0.15, 0.12, 0.1)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.72, 0.5)
	sun.light_energy = 1.3
	sun.rotation_degrees = Vector3(-18.0, -50.0, 0.0)
	sun.shadow_enabled = true
	add_child(sun)
