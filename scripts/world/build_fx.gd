class_name BuildFx
extends Node3D
## 빌드 갈래 효과 그림(docs/hill_build.md): 검기 반달, 피 터짐, 불붙음과 불 터짐, 이어지는 번개, 구른 자리 베기 선,
## 충격파, 기절 고리, 분신 베기, 단계가 켜질 때의 빛. 위치는 모두 월드 좌표(m)다(Grid.cells_to_world로 바꿔서 넘긴다).
## 하나하나 짧게 살고 스스로 지운다. 규칙과 무관한 꾸밈이라 랜덤은 이 노드의 것, 웹판(Juice.web())은 알갱이를 줄이고 빛을 끈다.
## 색은 BuildBar.color(갈래). 어두운 사실풍: 하얗게 타는 덩어리 대신 가는 선과 옅은 빛.

var _rng := RandomNumberGenerator.new()
var _web: bool = false
static var _crescent: ArrayMesh = null
static var _dot: Texture2D = null


func _ready() -> void:
	_rng.randomize()
	_web = Juice.web()


# ---------------------------------------------------------------- 칼날

## 날아가는 검기 반달: from(m)에서 dir 쪽으로 dist m를 time초에. pierce면 더 길고 밝고 꼬리가 남는다.
func slash_wave(from: Vector3, dir: Vector3, pierce: bool, dist: float = 9.0, time: float = 0.32) -> void:
	var d := Vector3(dir.x, 0.0, dir.z)
	if d.length() < 0.001:
		d = Vector3.FORWARD
	d = d.normalized()
	var col: Color = BuildBar.color(&"edge")
	var root := Node3D.new()
	add_child(root)
	root.position = from + Vector3(0, 1.0, 0)
	root.look_at(root.position + d, Vector3.UP)
	# 반달이 날아가는 쪽을 보고 서서(뒤 카메라에서 활 모양으로 보이게) 조금 앞으로 숙고 비스듬히 기운다
	var lean: float = _rng.randf_range(0.25, 0.6) * (1.0 if _rng.randf() < 0.5 else -1.0)
	root.rotate_object_local(Vector3.FORWARD, lean)
	root.rotate_object_local(Vector3.RIGHT, deg_to_rad(68.0))
	var w: float = 1.25 if pierce else 1.0
	var mat := _add_mat(Color(col.lightened(0.2), 0.95 if pierce else 0.8))
	var m := MeshInstance3D.new()
	m.mesh = _crescent_mesh()
	m.material_override = mat
	m.scale = Vector3(w * 1.5, 1.0, w * 1.1)
	root.add_child(m)
	# 안쪽의 가는 심(더 밝다)
	var core_mat := _add_mat(Color(1.0, 0.98, 0.94, 0.7))
	var core := MeshInstance3D.new()
	core.mesh = _crescent_mesh()
	core.material_override = core_mat
	core.scale = Vector3(w * 1.45, 1.0, w * 1.06)
	core.position.z = 0.04
	root.add_child(core)
	root.scale = Vector3(0.5, 0.5, 0.5)
	var to: Vector3 = root.position + d * dist * (1.25 if pierce else 1.0)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(root, "position", to, time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(root, "scale", Vector3.ONE, time * 0.35)
	tw.tween_property(mat, "albedo_color:a", 0.0, time * 0.45).set_delay(time * 0.6)
	tw.tween_property(core_mat, "albedo_color:a", 0.0, time * 0.4).set_delay(time * 0.55)
	tw.chain().tween_callback(root.queue_free)
	if pierce:   # 꿰뚫는 검기는 지나간 줄이 잠깐 남는다
		_streak(from + Vector3(0, 1.0, 0) + d * 0.6, to, 0.025, Color(col, 0.6), time + 0.15)
	_light(from + Vector3(0, 1.0, 0) + d, col, 1.2, 4.0, 0.15)


## 반달 모양(XY 판, 볼록한 쪽이 -Z 앞). 양 끝이 가늘고 투명해진다.
static func _crescent_mesh() -> ArrayMesh:
	if _crescent != null:
		return _crescent
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = 24
	var span: float = deg_to_rad(150.0)
	var outer: float = 1.0
	for i in n:
		var t0: float = float(i) / n
		var t1: float = float(i + 1) / n
		var pts: Array[Vector3] = []
		var cols: Array[Color] = []
		for t in [t0, t1]:
			var a: float = -span / 2.0 + span * t
			var thick: float = 0.36 * sin(PI * t)      # 가운데가 두껍다
			var alpha: float = pow(sin(PI * t), 0.7)
			# 바깥 가장자리(앞으로 볼록), 안쪽
			pts.append(Vector3(sin(a) * outer, 0.0, -cos(a) * outer))
			pts.append(Vector3(sin(a) * (outer - thick), 0.0, -cos(a) * (outer - thick) + thick * 0.35))
			cols.append(Color(1, 1, 1, alpha))
			cols.append(Color(1, 1, 1, alpha * 0.15))
		# pts: o0 i0 o1 i1
		for tri in [[0, 1, 2], [2, 1, 3]]:
			for k in tri:
				st.set_color(cols[k])
				st.add_vertex(pts[k])
	_crescent = st.commit()
	return _crescent


# ---------------------------------------------------------------- 피

## 쓰러뜨린 적이 피로 터진다: 검붉은 방울이 튀고 땅에 어두운 자국이 번지며 낮은 고리가 한 번.
func blood_burst(at: Vector3) -> void:
	var col: Color = BuildBar.color(&"blood")
	var dark := Color(0.32, 0.02, 0.02)
	_burst(at + Vector3(0, 1.0, 0), _n(36), 0.55, [Color(col, 0.95), Color(dark, 0.9), Color(dark, 0.0)],
		3.0, 7.0, Vector3(0, -14, 0), Vector2(0.09, 0.18), false, 70.0)
	_burst(at + Vector3(0, 0.9, 0), _n(10), 0.7, [Color(dark, 0.0), Color(dark, 0.55), Color(0.1, 0.0, 0.0, 0.0)],
		0.4, 1.4, Vector3(0, -1.5, 0), Vector2(0.5, 0.9), false, 180.0)   # 핏빛 안개
	_disc(at, 0.3, 1.9, Color(dark, 0.75), 0.9, false)
	_ring(at, 2.6, Color(col, 0.7), 0.35)


# ---------------------------------------------------------------- 원소

## 작은 불꽃(맞은 적에 붙어 타는 동안 호출 쪽이 몇 번씩 부른다).
func burn(at: Vector3) -> void:
	var col: Color = BuildBar.color(&"element")
	_burst(at + Vector3(_rng.randf_range(-0.2, 0.2), 0.9 + _rng.randf_range(-0.3, 0.3), _rng.randf_range(-0.2, 0.2)), _n(6), 0.45,
		[Color(1.0, 0.8, 0.4, 0.0), Color(col, 0.85), Color(0.4, 0.08, 0.02, 0.0)],
		0.3, 0.9, Vector3(0, 2.6, 0), Vector2(0.14, 0.26), true, 25.0)


## 타던 적이 쓰러지며 터진다: 주황 덩어리가 부풀다 꺼지고 불똥이 흩어지고 땅이 그을린다.
func burn_burst(at: Vector3) -> void:
	var col: Color = BuildBar.color(&"element")
	var mat := _add_mat(Color(col, 0.75))
	var ball := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 16
	sm.rings = 8
	ball.mesh = sm
	ball.material_override = mat
	ball.position = at + Vector3(0, 0.9, 0)
	ball.scale = Vector3.ONE * 0.3
	add_child(ball)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(ball, "scale", Vector3.ONE * 1.8, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(mat, "albedo_color", Color(0.5, 0.1, 0.02, 0.0), 0.3).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(ball.queue_free)
	_burst(at + Vector3(0, 0.9, 0), _n(30), 0.7, [Color(1.0, 0.85, 0.5, 1.0), Color(col, 0.9), Color(0.3, 0.05, 0.0, 0.0)],
		3.0, 7.5, Vector3(0, -6, 0), Vector2(0.06, 0.12), true, 180.0)
	_burst(at + Vector3(0, 1.2, 0), _n(12), 1.1, [Color(0.2, 0.17, 0.15, 0.0), Color(0.16, 0.14, 0.12, 0.55), Color(0.1, 0.1, 0.1, 0.0)],
		0.6, 1.6, Vector3(0, 1.2, 0), Vector2(0.8, 1.4), false, 60.0)   # 연기
	_disc(at, 0.4, 2.2, Color(0.05, 0.03, 0.02, 0.8), 1.4, false)
	_ring(at, 3.0, Color(col, 0.8), 0.35)
	_light(at + Vector3(0, 1.2, 0), Juice.FIRE_WARM, 3.2, 7.0, 0.3)


## 이어지는 번개: points(m, 보통 영주 → 적 → 적 …)를 차례로 잇는 지그재그. 두 번 깜빡이고 사라진다.
func chain_bolt(points: PackedVector3Array) -> void:
	if points.size() < 2:
		return
	var root := Node3D.new()
	add_child(root)
	var mat := _add_mat(Color(0.82, 0.9, 1.0, 1.0))
	var glow := _add_mat(Color(0.45, 0.6, 1.0, 0.35))
	for i in points.size() - 1:
		var a: Vector3 = points[i] + Vector3(0, 1.1, 0)
		var b: Vector3 = points[i + 1] + Vector3(0, 1.1, 0)
		var pts := _zigzag(a, b)
		for k in pts.size() - 1:
			_seg(root, pts[k], pts[k + 1], 0.045, mat)
			_seg(root, pts[k], pts[k + 1], 0.2, glow)
		_burst(b, _n(8), 0.25, [Color(0.9, 0.95, 1.0, 1.0), Color(0.5, 0.65, 1.0, 0.0)], 2.0, 5.0, Vector3(0, -4, 0), Vector2(0.04, 0.08), true, 180.0)
		_light(b, Color(0.6, 0.75, 1.0), 1.6, 4.5, 0.18)
	var tw := create_tween()
	tw.tween_interval(0.05)
	tw.tween_callback(func() -> void: root.visible = false)
	tw.tween_interval(0.035)
	tw.tween_callback(func() -> void: root.visible = true)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.12)
	tw.parallel().tween_property(glow, "albedo_color:a", 0.0, 0.12)
	tw.tween_callback(root.queue_free)


func _zigzag(a: Vector3, b: Vector3) -> Array[Vector3]:
	var n: int = maxi(3, int(a.distance_to(b) / 0.8))
	var side := (b - a).cross(Vector3.UP).normalized()
	var pts: Array[Vector3] = [a]
	for i in range(1, n):
		var t: float = float(i) / n
		var j: float = minf(0.5, a.distance_to(b) * 0.07)
		pts.append(a.lerp(b, t) + side * _rng.randf_range(-j, j) + Vector3(0, _rng.randf_range(-j, j), 0))
	pts.append(b)
	return pts


# ---------------------------------------------------------------- 바람

## 구르며 지난 자리를 벤다: from → to 위에 가는 빛줄이 그어졌다가 가늘어지며 사라진다.
func dash_cut(from: Vector3, to: Vector3) -> void:
	var col: Color = BuildBar.color(&"wind")
	var a := from + Vector3(0, 0.8, 0)
	var b := to + Vector3(0, 0.8, 0)
	var root := Node3D.new()
	add_child(root)
	var mat := _add_mat(Color(col.lightened(0.45), 0.95))
	var halo := _add_mat(Color(col, 0.3))
	var s1 := _seg(root, a, b, 0.05, mat)
	var s2 := _seg(root, a, b, 0.32, halo)
	s2.scale.y = 0.15   # 넓은 번짐은 납작한 띠
	var tw := create_tween().set_parallel(true)
	tw.tween_interval(0.04)
	tw.chain().tween_property(s1, "scale:x", 0.1, 0.22).set_ease(Tween.EASE_IN)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.25)
	tw.tween_property(halo, "albedo_color:a", 0.0, 0.2)
	tw.chain().tween_callback(root.queue_free)
	var n: int = _n(10)
	for i in n:   # 줄을 따라 작은 바람 알갱이
		var p: Vector3 = a.lerp(b, _rng.randf())
		_burst(p, 1, 0.35, [Color(col.lightened(0.3), 0.8), Color(col, 0.0)], 0.8, 2.0, Vector3(0, 1.0, 0), Vector2(0.05, 0.09), true, 180.0)


# ---------------------------------------------------------------- 쇠

## 반격 충격파: 땅을 따라 r m까지 퍼지는 고리와 바닥 번쩍임, 흙먼지.
func shock(at: Vector3, r: float) -> void:
	var col: Color = BuildBar.color(&"iron")
	_ring(at, r, Color(col.lightened(0.3), 0.9), 0.32)
	_ring(at, r * 0.7, Color(col, 0.6), 0.42)
	_disc(at, 0.3, r * 0.9, Color(col, 0.3), 0.3, true)
	_burst(at + Vector3(0, 0.2, 0), _n(20), 0.6, [Color(0.4, 0.36, 0.3, 0.0), Color(0.36, 0.32, 0.27, 0.5), Color(0.3, 0.27, 0.22, 0.0)],
		r * 1.2, r * 2.0, Vector3(0, -1.0, 0), Vector2(0.4, 0.8), false, 80.0, Vector3(0, 0.2, 0))
	_light(at + Vector3(0, 0.8, 0), col, 1.6, r + 2.0, 0.2)


## 둘레 모두 기절: r m 고리가 겹으로 맥박치고 위에 작은 마름모들이 돈다.
func stun_ring(at: Vector3, r: float, time: float = 0.9) -> void:
	var col: Color = BuildBar.color(&"iron")
	var root := Node3D.new()
	root.position = at
	add_child(root)
	var mat := _add_mat(Color(col, 0.0))
	for k in 2:
		var m := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.96 - 0.02 * k
		tm.outer_radius = 1.0
		tm.rings = 48
		tm.ring_segments = 4
		m.mesh = tm
		m.material_override = mat
		m.position.y = 0.08 + 0.04 * k
		m.scale = Vector3(r * (1.0 - 0.18 * k), 0.3, r * (1.0 - 0.18 * k))
		root.add_child(m)
	var spin := Node3D.new()
	spin.position.y = 1.9
	root.add_child(spin)
	var dm := _add_mat(Color(col.lightened(0.5), 0.0))
	var count: int = 6 if not _web else 4
	for i in count:
		var d := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.11, 0.11, 0.11)
		d.mesh = bm
		d.material_override = dm
		var a: float = TAU * i / count
		d.position = Vector3(cos(a), 0.0, sin(a)) * minf(r * 0.35, 1.0)
		d.rotation = Vector3(PI / 4.0, a, PI / 4.0)
		spin.add_child(d)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(mat, "albedo_color:a", 0.55, 0.08)
	tw.tween_property(dm, "albedo_color:a", 0.75, 0.12)
	tw.tween_property(spin, "rotation:y", TAU * 1.2, time)
	tw.tween_property(root, "scale", Vector3(1.04, 1.0, 1.04), time * 0.5).set_trans(Tween.TRANS_SINE)
	tw.chain().tween_property(mat, "albedo_color:a", 0.0, 0.25)
	tw.parallel().tween_property(dm, "albedo_color:a", 0.0, 0.25)
	tw.chain().tween_callback(root.queue_free)
	_ring(at, r, Color(col, 0.45), 0.3)


# ---------------------------------------------------------------- 사냥

## 분신이 한 번 벤다: at(m) 뒤쪽에 반투명한 사람 모양이 나타나 dir 쪽으로 칼을 휘두르고 흩어진다.
func ghost_cut(at: Vector3, dir: Vector3) -> void:
	var d := Vector3(dir.x, 0.0, dir.z)
	if d.length() < 0.001:
		d = Vector3.FORWARD
	d = d.normalized()
	var col: Color = BuildBar.color(&"hunt")
	var mat := _add_mat(Color(col, 0.0))
	var root := Node3D.new()
	add_child(root)
	root.position = at - d * 0.9
	root.look_at(root.position + d, Vector3.UP)
	var body := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.3
	cm.height = 1.55
	body.mesh = cm
	body.material_override = mat
	body.position.y = 0.85
	body.rotation.x = -0.18   # 앞으로 숙인 자세
	root.add_child(body)
	var head := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.21
	sm.height = 0.42
	head.mesh = sm
	head.material_override = mat
	head.position = Vector3(0, 1.72, -0.15)
	root.add_child(head)
	var arm := Node3D.new()   # 어깨에서 도는 칼
	arm.position = Vector3(0.3, 1.3, 0)
	arm.rotation.y = deg_to_rad(80.0)
	root.add_child(arm)
	var blade := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.05, 0.12, 1.2)
	blade.mesh = bm
	blade.material_override = mat
	blade.position = Vector3(0, -0.1, -0.75)
	arm.add_child(blade)
	# 칼이 지나간 반달
	var arc_mat := _add_mat(Color(col.lightened(0.3), 0.0))
	var arc := MeshInstance3D.new()
	arc.mesh = _crescent_mesh()
	arc.material_override = arc_mat
	arc.position = Vector3(0, 1.15, 0)
	arc.rotation.z = 0.35
	arc.scale = Vector3(1.9, 1.0, 1.9)
	root.add_child(arc)
	var tw := create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.45, 0.07)
	tw.parallel().tween_property(root, "position", at - d * 0.4, 0.07)
	tw.tween_property(arm, "rotation:y", deg_to_rad(-90.0), 0.13).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(arc_mat, "albedo_color:a", 0.85, 0.06)
	tw.tween_property(arc_mat, "albedo_color:a", 0.0, 0.2)
	tw.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.32)
	tw.parallel().tween_property(root, "position", at - d * 0.4 + Vector3(0, 0.25, 0), 0.32)
	tw.tween_callback(root.queue_free)
	_burst(at + Vector3(0, 1.0, 0), _n(10), 0.5, [Color(col.lightened(0.3), 0.7), Color(col, 0.0)], 0.4, 1.4, Vector3(0, 1.4, 0), Vector2(0.08, 0.14), true, 180.0)


# ---------------------------------------------------------------- 단계 켜짐

## 갈래 단계가 켜질 때: at(m, 보통 영주 발밑)에 그 갈래 빛기둥이 한 번 솟고 고리가 퍼진다. 화면 가장자리 빛은 BuildBar.flash.
func tier_flash(school: StringName, at: Vector3 = Vector3.ZERO) -> void:
	var col: Color = BuildBar.color(school)
	var mat := _add_mat(Color(col, 0.0))
	var m := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.55
	cy.bottom_radius = 0.9
	cy.height = 5.0
	cy.cap_top = false
	cy.cap_bottom = false
	cy.radial_segments = 20
	m.mesh = cy
	m.material_override = mat
	m.position = at + Vector3(0, 2.5, 0)
	m.scale = Vector3(0.6, 0.2, 0.6)
	add_child(m)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(mat, "albedo_color:a", 0.35, 0.1)
	tw.tween_property(m, "scale", Vector3(1.0, 1.0, 1.0), 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.chain().tween_property(mat, "albedo_color:a", 0.0, 0.45)
	tw.parallel().tween_property(m, "scale", Vector3(0.3, 1.2, 0.3), 0.45)
	tw.chain().tween_callback(m.queue_free)
	_ring(at, 3.2, Color(col.lightened(0.2), 0.85), 0.5)
	_burst(at + Vector3(0, 0.3, 0), _n(24), 0.9, [Color(col.lightened(0.4), 0.9), Color(col, 0.0)], 1.0, 2.5, Vector3(0, 2.5, 0), Vector2(0.05, 0.1), true, 40.0, Vector3(0, 1, 0))
	_light(at + Vector3(0, 1.5, 0), col, 2.0, 6.0, 0.4)


# ---------------------------------------------------------------- 공용 조각

func _n(k: int) -> int:
	return maxi(1, int(round(k * Juice.WEB_KEEP))) if _web else k


func _add_mat(c: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = c
	return mat


## a에서 b로 늘인 상자 하나(빛줄 조각).
func _seg(parent: Node3D, a: Vector3, b: Vector3, width: float, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(width, width, maxf(0.01, a.distance_to(b)))
	m.mesh = bm
	m.material_override = mat
	parent.add_child(m)
	var up := Vector3.UP if absf((b - a).normalized().y) < 0.99 else Vector3.RIGHT
	m.look_at_from_position((a + b) / 2.0, b, up)
	return m


func _streak(a: Vector3, b: Vector3, width: float, col: Color, time: float) -> void:
	var mat := _add_mat(Color(col, col.a * 0.55))
	var root := Node3D.new()
	add_child(root)
	_seg(root, a, b, width, mat)
	var tw := create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.0, time)
	tw.tween_callback(root.queue_free)


## 땅에 퍼지는 고리(0.2배에서 radius까지).
func _ring(at: Vector3, radius: float, col: Color, time: float) -> void:
	var m := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.93
	tm.outer_radius = 1.0
	tm.rings = 40
	tm.ring_segments = 4
	m.mesh = tm
	var mat := _add_mat(col)
	m.material_override = mat
	m.position = at + Vector3(0, 0.07, 0)
	m.scale = Vector3(radius, 0.3, radius) * 0.2
	add_child(m)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(m, "scale", Vector3(radius, 0.3, radius), time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(mat, "albedo_color:a", 0.0, time).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(m.queue_free)


## 땅에 번지는 둥근 자국. add면 빛(더하기), 아니면 어두운 얼룩(섞기).
func _disc(at: Vector3, r0: float, r1: float, col: Color, time: float, add: bool) -> void:
	var m := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(2, 2)
	m.mesh = q
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if add:
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_texture = _soft_dot()
	mat.albedo_color = col
	m.material_override = mat
	m.position = at + Vector3(0, 0.04 + _rng.randf() * 0.01, 0)
	m.rotation.y = _rng.randf() * TAU
	m.scale = Vector3(r0, 1, r0)
	add_child(m)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(m, "scale", Vector3(r1, 1, r1), minf(0.25, time * 0.4)).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, time * 0.6).set_delay(time * 0.4)
	tw.chain().tween_callback(m.queue_free)


## 한 번 터지는 알갱이. ramp는 시간에 따른 색(2~3개), size는 알갱이 지름 범위(m).
func _burst(at: Vector3, amount: int, life: float, ramp: Array, vmin: float, vmax: float, gravity: Vector3,
		size: Vector2, add: bool, spread: float, dir: Vector3 = Vector3.UP) -> void:
	var p := CPUParticles3D.new()
	p.amount = maxi(1, amount)
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 0.95
	p.randomness = 0.5
	p.lifetime_randomness = 0.4
	p.local_coords = false
	p.direction = dir
	p.spread = spread
	p.gravity = gravity
	p.initial_velocity_min = vmin
	p.initial_velocity_max = vmax
	p.damping_min = 1.0
	p.damping_max = 3.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 1.0
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if add:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _soft_dot()
	q.material = m
	p.mesh = q
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0.6))
	p.scale_amount_curve = curve
	p.scale_amount_min = size.x
	p.scale_amount_max = size.y
	var g := Gradient.new()
	var cols := PackedColorArray()
	var offs := PackedFloat32Array()
	for i in ramp.size():
		cols.append(ramp[i])
		offs.append(float(i) / maxf(1.0, ramp.size() - 1.0))
	g.colors = cols
	g.offsets = offs
	p.color_ramp = g
	p.position = at
	add_child(p)
	p.emitting = true
	var tw := create_tween()
	tw.tween_interval(life + 0.2)
	tw.tween_callback(p.queue_free)


## 짧은 점광원(웹판은 없음).
func _light(at: Vector3, col: Color, energy: float, rng: float, time: float) -> void:
	if _web:
		return
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.position = at
	add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "light_energy", 0.0, time).set_ease(Tween.EASE_IN)
	tw.tween_callback(l.queue_free)


static func _soft_dot() -> Texture2D:
	if _dot == null:
		_dot = HitFx._soft_dot()
	return _dot
