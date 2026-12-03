class_name HillDress
extends RefCounted
## 언덕을 "칼이 수없이 꽂힌 옛 전쟁의 언덕"으로 채우는 꾸밈(2026-12-03 플레이테스트: "넓고 텅 빈 갈색 평지").
## 규칙과 무관한 그림뿐이다: 막힘 표·충돌·Rules.rng를 쓰지 않고, 꾸밈 rng는 자체 시드다.
##  - edge: 한 번 짓는다. 싸움터 가장자리 바로 밖(3m~)의 무너진 돌담·말뚝 울타리 잔해·방패와 투구 더미·부러진 깃발·
##    꽂힌 녹슨 검 무리(SwordForest, 빛기둥 없음), 북쪽 오르막의 옛 방어선과 무너진 망루 하나.
##  - apply_zone: 구역이 바뀔 때마다 HillBuilder.ZONE_DRESS의 세트로 땅 질감 값(흙길·이끼·그을림·눈·찬빛)과
##    싸움터 안 낮은 것(풀 무더기·작은 돌·뼈 조각), 가장자리 바위·덤불, 안개 띠, 눈발을 바꾼다.
## 싸움터 안에는 발목 아래 높이(0.35m 미만)만 둔다. 손잡이 빛기둥(HiltView)과 사건 표시(HzView)가 묻히지 않게.
## 물건은 거의 MultiMesh라 그리는 값이 작다. 웹판(WebQuality.on)은 수를 WEB_KEEP만큼 줄인다.
## 노드 이름에 "ground"를 넣어 PropKick 자동 훑기에서 뺀다(구역마다 지우는 것을 붙잡지 않게).

const SEED: int = 4242
const WEB_KEEP: float = 0.45
## 오르는 길(땅 셰이더 path와 같다): x = 싸움터 가운데 + AMP × sin(z × FREQ + PHASE)
const PATH_AMP: float = 6.0
const PATH_FREQ: float = 0.08
const PATH_PHASE: float = 1.2
## 가장자리 꾸밈이 서는 거리(싸움터 밖 m). 적은 1칸(2m) 밖에서 올라오니 그보다 바깥.
const EDGE_NEAR: float = 3.0
## 무너진 망루: 싸움터 가운데에서 (x, z) m
const TOWER_AT := Vector2(30.0, -78.0)
const BANNER_SHADER: Shader = preload("res://scripts/world/hill_banner.gdshader")
const FOG_SHADER: Shader = preload("res://scripts/world/hill_fog.gdshader")

static var _mesh: Dictionary = {}


static func path_params() -> Vector4:
	return Vector4(HillBuilder._w * 0.5, PATH_AMP, PATH_FREQ, PATH_PHASE)


static func path_x(z: float) -> float:
	return HillBuilder._w * 0.5 + PATH_AMP * sin(z * PATH_FREQ + PATH_PHASE)


static func _keep(n: int) -> int:
	return int(n * WEB_KEEP) if WebQuality.on() else n


static func _gy(x: float, z: float) -> float:
	return HillBuilder.height(x, z)


# ---------------------------------------------------------------- 메시(한 번 만들어 둔다)

## 여러 기본 도형을 재질마다 한 겹으로 합친 메시 하나. parts: [[Mesh, Transform3D, Material], ...]
static func _merge(parts: Array) -> ArrayMesh:
	var am := ArrayMesh.new()
	var by: Dictionary = {}
	var order: Array = []
	for p in parts:
		var m: Material = p[2]
		if not by.has(m):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			by[m] = st
			order.append(m)
		(by[m] as SurfaceTool).append_from(p[0] as Mesh, 0, p[1] as Transform3D)
	for m in order:
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, (by[m] as SurfaceTool).commit_to_arrays())
		am.surface_set_material(am.get_surface_count() - 1, m)
	return am


static func _cyl(top: float, bottom: float, h: float, sides: int = 8) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = sides
	c.rings = 1
	return c


static func _sph(r: float, h: float, hemi: bool = false, seg: int = 10) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = h
	s.radial_segments = seg
	s.rings = 5
	s.is_hemisphere = hemi
	return s


static func _boxm(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


static func _t(pos: Vector3, rot: Vector3 = Vector3.ZERO, sc: Vector3 = Vector3.ONE) -> Transform3D:
	return Transform3D(Basis.from_euler(rot).scaled(sc), pos)


static func rust() -> StandardMaterial3D:
	if not _mesh.has("m_rust"):
		var m: StandardMaterial3D = VillageBuilder.noise_mat("hill_rust", Color(0.1, 0.06, 0.04), Color(0.36, 0.2, 0.1), 0.45, 0.09, 0.85).duplicate() as StandardMaterial3D
		m.metallic = 0.35
		m.uv1_world_triplanar = false
		_mesh["m_rust"] = m
	return _mesh["m_rust"]


static func _wood() -> StandardMaterial3D:
	if not _mesh.has("m_wood"):
		var m: StandardMaterial3D = VillageBuilder.noise_mat("hill_oldwood", Color(0.08, 0.065, 0.05), Color(0.26, 0.21, 0.16), 0.6, 0.12, 1.0).duplicate() as StandardMaterial3D
		m.uv1_world_triplanar = false
		_mesh["m_wood"] = m
	return _mesh["m_wood"]


static func _bone() -> StandardMaterial3D:
	if not _mesh.has("m_bone"):
		var m: StandardMaterial3D = VillageBuilder.noise_mat("hill_bone", Color(0.42, 0.39, 0.33), Color(0.66, 0.62, 0.53), 0.3, 0.2, 0.9).duplicate() as StandardMaterial3D
		m.uv1_world_triplanar = false
		_mesh["m_bone"] = m
	return _mesh["m_bone"]


static func _stone() -> StandardMaterial3D:
	return VillageBuilder.wall_stone()


static func get_mesh(kind: String) -> Mesh:
	if _mesh.has(kind):
		return _mesh[kind]
	var m: Mesh = null
	match kind:
		"block":   # 돌담 돌(1m 상자, 자리마다 늘인다)
			m = _merge([[_boxm(Vector3.ONE), _t(Vector3(0, 0.5, 0)), _stone()]])
		"stake":   # 말뚝(높이 1m, 뾰족한 끝)
			m = _merge([[_cyl(0.1, 0.12, 0.82, 7), _t(Vector3(0, 0.41, 0)), VillageBuilder.bark()], [_cyl(0.0, 0.1, 0.18, 7), _t(Vector3(0, 0.91, 0)), _wood()]])
		"stub":    # 부러진 말뚝(날카롭게 쪼개진 윗면 대신 기울어진 짧은 토막)
			m = _merge([[_cyl(0.09, 0.12, 1.0, 7), _t(Vector3(0, 0.5, 0)), VillageBuilder.bark()], [_boxm(Vector3(0.08, 0.3, 0.05)), _t(Vector3(0.03, 1.1, 0), Vector3(0, 0, 0.25)), _wood()]])
		"rail":    # 쓰러진 가로대(길이 1m, z축)
			m = _merge([[_cyl(0.06, 0.07, 1.0, 6), _t(Vector3(0, 0.06, 0), Vector3(PI / 2, 0, 0)), VillageBuilder.bark()]])
		"shield":  # 둥근 나무 방패(반지름 0.38m, 누운 모양: 앞이 +y)
			m = _merge([[_cyl(0.38, 0.38, 0.035, 14), _t(Vector3(0, 0.02, 0)), _wood()], [_cyl(0.395, 0.395, 0.03, 14), _t(Vector3(0, 0.015, 0)), rust()], [_sph(0.09, 0.09, true, 10), _t(Vector3(0, 0.035, 0)), rust()], [_boxm(Vector3(0.05, 0.012, 0.74)), _t(Vector3(0.12, 0.04, 0)), rust()]])
		"kite":    # 연 모양 방패(세워 기대는 판)
			m = _merge([[_boxm(Vector3(0.6, 0.85, 0.04)), _t(Vector3(0, 0.42, 0)), _wood()], [_boxm(Vector3(0.42, 0.42, 0.04)), _t(Vector3(0, -0.02, 0), Vector3(0, 0, PI / 4)), _wood()], [_boxm(Vector3(0.66, 0.05, 0.05)), _t(Vector3(0, 0.84, 0.0)), rust()], [_boxm(Vector3(0.05, 0.9, 0.05)), _t(Vector3(0, 0.4, 0.02)), rust()]])
		"helmet":  # 녹슨 투구(반구 + 테 + 코가리개)
			m = _merge([[_sph(0.15, 0.17, true, 12), _t(Vector3(0, 0.0, 0)), rust()], [_cyl(0.16, 0.16, 0.03, 12), _t(Vector3(0, 0.015, 0)), rust()], [_boxm(Vector3(0.03, 0.11, 0.02)), _t(Vector3(0, -0.04, 0.155)), rust()], [_sph(0.025, 0.05, false, 6), _t(Vector3(0, 0.17, 0)), rust()]])
		"plate":   # 가슴받이(납작한 반구)
			m = _merge([[_sph(0.24, 0.24, true, 12), _t(Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.55, 1.3)), rust()], [_boxm(Vector3(0.5, 0.03, 0.06)), _t(Vector3(0, 0.02, 0.28)), rust()]])
		"bone":    # 긴 뼈(누운 모양, x축 0.45m)
			m = _merge([[_cyl(0.022, 0.026, 0.4, 6), _t(Vector3(0, 0.03, 0), Vector3(0, 0, PI / 2)), _bone()], [_sph(0.04, 0.06, false, 6), _t(Vector3(0.21, 0.03, 0)), _bone()], [_sph(0.045, 0.06, false, 6), _t(Vector3(-0.21, 0.03, 0)), _bone()]])
		"skull":
			m = _merge([[_sph(0.1, 0.17, false, 10), _t(Vector3(0, 0.08, 0), Vector3.ZERO, Vector3(1.0, 1.0, 1.15)), _bone()], [_boxm(Vector3(0.11, 0.05, 0.08)), _t(Vector3(0, 0.02, 0.09)), _bone()]])
		"pole":    # 깃대(높이 1m)
			m = _merge([[_cyl(0.045, 0.055, 1.0, 6), _t(Vector3(0, 0.5, 0)), _wood()]])
		"arrow":   # 꽂힌 화살(0.7m)
			m = _merge([[_cyl(0.008, 0.008, 0.7, 4), _t(Vector3(0, 0.35, 0)), _wood()], [_boxm(Vector3(0.002, 0.12, 0.04)), _t(Vector3(0, 0.62, 0)), VillageBuilder.plain(Color(0.2, 0.18, 0.16))], [_boxm(Vector3(0.04, 0.12, 0.002)), _t(Vector3(0, 0.62, 0)), VillageBuilder.plain(Color(0.2, 0.18, 0.16))]])
		"shrub":   # 마른 덤불
			m = _shrub_mesh()
	_mesh[kind] = m
	return m


static func _shrub_mesh() -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 7:
		var a: float = TAU * float(i) / 7.0 + rng.randf_range(-0.3, 0.3)
		var d := Vector3(cos(a) * rng.randf_range(0.3, 0.7), 1.0, sin(a) * rng.randf_range(0.3, 0.7)).normalized()
		HillBuilder._branch(st, Vector3(cos(a) * 0.05, -0.05, sin(a) * 0.05), d, rng.randf_range(0.7, 1.2), 0.025, 2, rng)
	st.generate_normals()
	var mesh := st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.13, 0.1, 0.075)
	m.roughness = 1.0
	mesh.surface_set_material(0, m)
	return mesh


# ---------------------------------------------------------------- 자리

## 싸움터 둘레 길이 t(m, 북쪽 변 서→동, 동쪽 변, 남쪽 변 동→서, 서쪽 변)에서 밖으로 d m인 자리와 바깥 방향·변 방향.
static func _perim(t: float, d: float) -> Array:
	var w: float = HillBuilder._w
	var dd: float = HillBuilder._d
	var per: float = 2.0 * (w + dd)
	t = fposmod(t, per)
	var p := Vector2.ZERO
	var n := Vector2.ZERO
	if t < w:
		p = Vector2(t, 0.0)
		n = Vector2(0, -1)
	elif t < w + dd:
		p = Vector2(w, t - w)
		n = Vector2(1, 0)
	elif t < 2.0 * w + dd:
		p = Vector2(w - (t - w - dd), dd)
		n = Vector2(0, 1)
	else:
		p = Vector2(0.0, dd - (t - 2.0 * w - dd))
		n = Vector2(-1, 0)
	return [p + n * d, n, n.orthogonal()]


## 오르는 길(북·남 변을 지나는 자리) 가까이인가.
static func _on_path(p: Vector2, gap: float) -> bool:
	return absf(p.x - path_x(p.y)) < gap and (p.y < 0.0 or p.y > HillBuilder._d)


## 땅에 놓는 변환: 땅 기울기에 살짝 맞추고 yaw로 돈다.
static func _ground_xf(x: float, z: float, yaw: float, s: Vector3, tilt: Vector3 = Vector3.ZERO, sink: float = 0.0) -> Transform3D:
	var b := Basis(Vector3.UP, yaw) * Basis.from_euler(tilt) * Basis.from_scale(s)
	return Transform3D(b, Vector3(x, _gy(x, z) - sink, z))


# ---------------------------------------------------------------- 한 번 짓는 둘레

static func edge(parent: Node3D, _forms: Array[FormData]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var root := Node3D.new()
	root.name = "HillEdgeGround"
	parent.add_child(root)
	var bag: Dictionary = {}   # 메시 이름 -> Array[Transform3D]
	var swords: Array[Transform3D] = []
	var per: float = 2.0 * (HillBuilder._w + HillBuilder._d)
	var t: float = rng.randf_range(0.0, 4.0)
	var kinds: Array[String] = ["wall", "wall", "palisade", "heap", "heap", "banner", "swords", "swords", "swords"]
	while t < per:
		var kind: String = kinds[rng.randi() % kinds.size()]
		var d: float = rng.randf_range(EDGE_NEAR + 0.5, EDGE_NEAR + 4.0)
		var at: Array = _perim(t, d)
		if not _on_path(at[0], 5.0):
			match kind:
				"wall":
					_wall(bag, rng, at[0], at[2], rng.randf_range(5.0, 10.0), 0.8, 2.1)
				"palisade":
					_palisade(bag, rng, at[0], at[2])
				"heap":
					_heap(bag, swords, rng, at[0])
				"banner":
					_banner(root, rng, at[0], at[1])
					_heap(bag, swords, rng, at[0] + (at[2] as Vector2) * 1.5)
				"swords":
					_sword_cluster(swords, rng, at[0], rng.randi_range(5, 12), 2.2)
		t += rng.randf_range(5.0, 9.0)
	# 둘레 전체에 흩어진 녹슨 검(가까울수록 많이)과 화살
	for i in _keep(260):
		var at: Array = _perim(rng.randf() * per, EDGE_NEAR + pow(rng.randf(), 1.6) * 40.0)
		var p: Vector2 = at[0]
		if _on_path(p, 3.0):
			continue
		swords.append(SwordForest.stuck(rng, p.x, p.y, _gy(p.x, p.y), rng.randf_range(0.9, 1.15), 0.55, rng.randf_range(0.2, 0.75)))
	for i in _keep(140):
		var at: Array = _perim(rng.randf() * per, EDGE_NEAR + rng.randf() * 18.0)
		var p: Vector2 = at[0]
		_add(bag, "arrow", _ground_xf(p.x, p.y, rng.randf() * TAU, Vector3.ONE, Vector3(rng.randf_range(-0.6, 0.6), 0, rng.randf_range(-0.6, 0.6)), 0.15))
	_north_slope(root, bag, swords, rng)
	_tower(root, rng)
	_flush(root, bag, 170.0)
	var meshes: Array[Mesh] = SwordForest.variants()
	SwordForest.plant(root, meshes, swords, rng, not WebQuality.on(), 230.0)


static func _add(bag: Dictionary, kind: String, xf: Transform3D) -> void:
	if not bag.has(kind):
		bag[kind] = [] as Array[Transform3D]
	(bag[kind] as Array[Transform3D]).append(xf)


static func _flush(root: Node3D, bag: Dictionary, far: float) -> void:
	for kind in bag:
		var xs: Array[Transform3D] = bag[kind]
		if xs.is_empty():
			continue
		var mmi := HillBuilder._multi(root, get_mesh(kind), xs, kind in ["block", "stake", "stub", "kite", "pole"] and not WebQuality.on())
		mmi.name = "ground_" + kind
		mmi.visibility_range_end = far if kind != "block" else far * 1.6


## 무너진 돌담 한 토막: 변을 따라 길이 len, 높이 lo~hi, 군데군데 무너져 빈 자리와 흩어진 돌.
static func _wall(bag: Dictionary, rng: RandomNumberGenerator, c: Vector2, along: Vector2, len: float, lo: float, hi: float) -> void:
	var yaw: float = atan2(along.x, along.y)
	var n: int = int(len / 0.9)
	var top: float = rng.randf_range(lo, hi)
	for i in n:
		var p: Vector2 = c + along * ((float(i) - n * 0.5) * 0.9)
		var h: float = top * (0.35 + 0.65 * absf(sin(float(i) * 0.7 + rng.randf() * 0.8))) * rng.randf_range(0.6, 1.0)
		if rng.randf() < 0.18:
			continue   # 무너져 빈 자리
		# 두 줄로 쌓은 돌
		var rows: int = maxi(1, int(h / 0.38))
		for r in rows:
			var bh: float = rng.randf_range(0.28, 0.42)
			var y: float = float(r) * 0.36
			var off: Vector2 = along * rng.randf_range(-0.12, 0.12)
			var x: Vector3 = Vector3(rng.randf_range(0.8, 1.0), bh, rng.randf_range(0.5, 0.75))
			var xf := _ground_xf(p.x + off.x, p.y + off.y, yaw + rng.randf_range(-0.12, 0.12), Vector3(x.z, x.y, x.x), Vector3(rng.randf_range(-0.06, 0.06), 0, rng.randf_range(-0.06, 0.06)), 0.08)
			xf.origin.y += y
			_add(bag, "block", xf)
	# 무너져 흩어진 돌
	for k in n:
		var p: Vector2 = c + along * rng.randf_range(-len * 0.6, len * 0.6) + along.orthogonal() * rng.randf_range(-1.8, 1.8)
		var s: float = rng.randf_range(0.3, 0.6)
		_add(bag, "block", _ground_xf(p.x, p.y, rng.randf() * TAU, Vector3(s * 1.3, s * 0.7, s), Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4)), s * 0.25))


## 말뚝 울타리 잔해: 기울고 부러진 말뚝 한 줄과 쓰러진 가로대.
static func _palisade(bag: Dictionary, rng: RandomNumberGenerator, c: Vector2, along: Vector2) -> void:
	var n: int = rng.randi_range(5, 10)
	var yaw: float = atan2(along.x, along.y)
	for i in n:
		var p: Vector2 = c + along * ((float(i) - n * 0.5) * 0.55)
		if rng.randf() < 0.25:
			continue
		var broken: bool = rng.randf() < 0.55
		var h: float = rng.randf_range(0.5, 1.1) if broken else rng.randf_range(1.6, 2.3)
		var tilt := Vector3(rng.randf_range(-0.35, 0.35), 0, rng.randf_range(-0.35, 0.35))
		_add(bag, "stub" if broken else "stake", _ground_xf(p.x, p.y, rng.randf() * TAU, Vector3(1.0, h, 1.0), tilt, 0.1))
	for k in rng.randi_range(1, 2):
		var p: Vector2 = c + along * rng.randf_range(-1.5, 1.5) + along.orthogonal() * rng.randf_range(-0.8, 0.8)
		_add(bag, "rail", _ground_xf(p.x, p.y, yaw + rng.randf_range(-0.5, 0.5), Vector3(1.0, 1.0, rng.randf_range(1.8, 3.0)), Vector3(0, 0, rng.randf_range(-0.1, 0.1))))


## 쓰러진 갑옷 더미: 방패·투구·가슴받이·누운 검·뼈.
static func _heap(bag: Dictionary, swords: Array[Transform3D], rng: RandomNumberGenerator, c: Vector2) -> void:
	for k in rng.randi_range(2, 4):
		var p: Vector2 = c + Vector2(rng.randf_range(-1.4, 1.4), rng.randf_range(-1.4, 1.4))
		_add(bag, "shield", _ground_xf(p.x, p.y, rng.randf() * TAU, Vector3.ONE * rng.randf_range(0.85, 1.1), Vector3(rng.randf_range(-0.35, 0.35), 0, rng.randf_range(-0.35, 0.35))))
	if rng.randf() < 0.7:   # 기대 세운 연 방패
		var p: Vector2 = c + Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0))
		_add(bag, "kite", _ground_xf(p.x, p.y, rng.randf() * TAU, Vector3.ONE, Vector3(rng.randf_range(-0.5, -0.25), 0, rng.randf_range(-0.1, 0.1)), 0.15))
	for k in rng.randi_range(1, 3):
		var p: Vector2 = c + Vector2(rng.randf_range(-1.6, 1.6), rng.randf_range(-1.6, 1.6))
		_add(bag, "helmet", _ground_xf(p.x, p.y, rng.randf() * TAU, Vector3.ONE, Vector3(rng.randf_range(-0.9, 0.9), 0, rng.randf_range(-0.9, 0.9)), 0.02))
	if rng.randf() < 0.6:
		var p: Vector2 = c + Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0))
		_add(bag, "plate", _ground_xf(p.x, p.y, rng.randf() * TAU, Vector3.ONE, Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3)), 0.02))
	for k in rng.randi_range(2, 5):
		var p: Vector2 = c + Vector2(rng.randf_range(-1.8, 1.8), rng.randf_range(-1.8, 1.8))
		_add(bag, "bone", _ground_xf(p.x, p.y, rng.randf() * TAU, Vector3.ONE * rng.randf_range(0.8, 1.2), Vector3(0, 0, rng.randf_range(-0.2, 0.2))))
	if rng.randf() < 0.5:
		var p: Vector2 = c + Vector2(rng.randf_range(-1.2, 1.2), rng.randf_range(-1.2, 1.2))
		_add(bag, "skull", _ground_xf(p.x, p.y, rng.randf() * TAU, Vector3.ONE, Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.4, 0.4)), 0.03))
	# 누운 검(칼날이 땅과 나란하게)
	for k in rng.randi_range(1, 3):
		var p: Vector2 = c + Vector2(rng.randf_range(-1.5, 1.5), rng.randf_range(-1.5, 1.5))
		var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, PI / 2 + rng.randf_range(-0.08, 0.08))
		swords.append(Transform3D(b, Vector3(p.x, _gy(p.x, p.y) + 0.03, p.y)))
	_sword_cluster(swords, rng, c, rng.randi_range(1, 3), 1.6)


## 꽂힌 녹슨 검 무리: 크게 기울고(규칙의 손잡이와 다르게) 빛기둥이 없다.
static func _sword_cluster(swords: Array[Transform3D], rng: RandomNumberGenerator, c: Vector2, n: int, spread: float) -> void:
	for k in n:
		var p: Vector2 = c + Vector2(rng.randf_range(-spread, spread), rng.randf_range(-spread, spread))
		if HillBuilder.outside(p.x, p.y) < EDGE_NEAR - 0.5:
			continue
		swords.append(SwordForest.stuck(rng, p.x, p.y, _gy(p.x, p.y), rng.randf_range(0.9, 1.2), 0.6, rng.randf_range(0.2, 0.8)))


## 깃대 부러진 깃발: 기운 깃대 위에 해진 천(바람에 조금 흔들린다). 몇 개뿐이라 노드로 둔다.
static func _banner(root: Node3D, rng: RandomNumberGenerator, c: Vector2, out: Vector2) -> void:
	var n := Node3D.new()
	n.name = "ground_banner"
	var h: float = rng.randf_range(2.6, 3.8)
	var lean := Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3))
	n.transform = Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_euler(lean), Vector3(c.x, _gy(c.x, c.y) - 0.2, c.y))
	root.add_child(n)
	var pole := MeshInstance3D.new()
	pole.mesh = get_mesh("pole")
	pole.scale = Vector3(1.0, h, 1.0)
	n.add_child(pole)
	var bar := MeshInstance3D.new()
	bar.mesh = get_mesh("pole")
	bar.scale = Vector3(0.8, 1.1, 0.8)
	bar.rotation = Vector3(0, 0, -PI / 2 + rng.randf_range(-0.12, 0.12))
	bar.position = Vector3(0.0, h - 0.15, 0)
	n.add_child(bar)
	var cloth := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.0, 1.7)
	q.subdivide_width = 4
	q.subdivide_depth = 8
	cloth.mesh = q
	cloth.position = Vector3(0.0, h - 0.15 - 0.85, 0.0)
	cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = BANNER_SHADER
	var cols: Array[Color] = [Color(0.28, 0.06, 0.05), Color(0.08, 0.08, 0.09), Color(0.32, 0.24, 0.1), Color(0.1, 0.14, 0.22)]
	m.set_shader_parameter("cloth", cols[rng.randi() % cols.size()])
	m.set_shader_parameter("seed", rng.randf())
	cloth.material_override = m
	n.add_child(cloth)
	cloth.position.x = 0.55   # 가로대에 매달린다
	pole.visibility_range_end = 180.0
	cloth.visibility_range_end = 180.0
	bar.visibility_range_end = 180.0


## 북쪽 오르막: 옛 방어선(무너진 돌담 세 줄), 그 사이 꽂힌 검과 갑옷 더미. 오르는 길은 비워 둔다.
static func _north_slope(root: Node3D, bag: Dictionary, swords: Array[Transform3D], rng: RandomNumberGenerator) -> void:
	var w: float = HillBuilder._w
	for row in [14.0, 30.0, 52.0]:
		var z: float = -_flat_out() - row
		var x: float = -25.0
		while x < w + 25.0:
			var len: float = rng.randf_range(5.0, 12.0)
			var cx: float = x + len * 0.5
			if absf(cx - path_x(z)) > 5.0 + len * 0.5:
				_wall(bag, rng, Vector2(cx, z + rng.randf_range(-2.0, 2.0)), Vector2(1, 0).rotated(rng.randf_range(-0.12, 0.12)), len, 0.6, 1.8)
			x += len + rng.randf_range(2.0, 9.0)
	for i in _keep(380):
		var p := Vector2(rng.randf_range(-40.0, w + 40.0), -_flat_out() - pow(rng.randf(), 1.3) * 75.0)
		if absf(p.x - path_x(p.y)) < 2.5:
			continue
		swords.append(SwordForest.stuck(rng, p.x, p.y, _gy(p.x, p.y), rng.randf_range(0.9, 1.2), 0.55, rng.randf_range(0.2, 0.8)))
	for i in _keep(12):
		var p := Vector2(rng.randf_range(-20.0, w + 20.0), -_flat_out() - rng.randf_range(4.0, 55.0))
		if absf(p.x - path_x(p.y)) < 4.0:
			continue
		_heap(bag, swords, rng, p)
	for i in 3:
		var p := Vector2(path_x(-14.0 - i * 18.0) + (4.5 if i % 2 == 0 else -4.5), -_flat_out() - 9.0 - i * 18.0)
		_banner(root, rng, p, Vector2(0, -1))


static func _flat_out() -> float:
	return HillBuilder.FLAT + 1.0


## 무너진 망루 하나(랜드마크): 북쪽 오르막 위, 깨진 윗단과 창틈, 둘레의 무너진 돌.
static func _tower(root: Node3D, rng: RandomNumberGenerator) -> void:
	var c := Vector2(HillBuilder._w * 0.5 + TOWER_AT.x, HillBuilder._d * 0.5 + TOWER_AT.y)
	var base: float = _gy(c.x, c.y) - 1.5
	var n := Node3D.new()
	n.name = "ground_tower"
	n.position = Vector3(c.x, base, c.y)
	root.add_child(n)
	var st: Material = _stone()
	var body := MeshInstance3D.new()
	body.mesh = _cyl(3.0, 3.5, 13.0, 16)
	body.position.y = 6.5
	body.material_override = st
	n.add_child(body)
	var dark := VillageBuilder.plain(Color(0.02, 0.02, 0.025), 1.0)
	# 깨진 윗단: 둘레 돌출부가 높이가 제각각이고 한쪽이 크게 무너졌다
	for i in 14:
		var a: float = TAU * float(i) / 14.0
		if i >= 9 and i <= 11:
			continue
		var hh: float = rng.randf_range(0.6, 2.8) * (0.4 if i == 8 or i == 12 else 1.0)
		var b := MeshInstance3D.new()
		b.mesh = _boxm(Vector3(1.2, hh, 0.9))
		b.position = Vector3(cos(a) * 3.1, 13.0 + hh * 0.5, sin(a) * 3.1)
		b.rotation.y = -a
		b.material_override = st
		n.add_child(b)
	for i in 4:   # 창틈
		var a: float = TAU * float(i) / 4.0 + 0.5
		var s := MeshInstance3D.new()
		s.mesh = _boxm(Vector3(0.3, 1.4, 0.2))
		s.position = Vector3(cos(a) * 3.22, 5.0 + float(i % 2) * 4.0, sin(a) * 3.22)
		s.rotation.y = -a + PI / 2
		s.material_override = dark
		n.add_child(s)
	var bag: Dictionary = {}
	for i in 26:
		var a: float = rng.randf() * TAU
		var r: float = rng.randf_range(3.6, 9.0)
		var p: Vector2 = c + Vector2(cos(a), sin(a)) * r
		var sc: float = rng.randf_range(0.5, 1.3)
		_add(bag, "block", _ground_xf(p.x, p.y, rng.randf() * TAU, Vector3(sc * 1.2, sc * 0.8, sc), Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4)), sc * 0.3))
	_wall(bag, rng, c + Vector2(-9.0, 2.0), Vector2(1, 0.25).normalized(), 9.0, 1.0, 3.2)
	_flush(n.get_parent() as Node3D, bag, 500.0)


# ---------------------------------------------------------------- 구역마다 바뀌는 것

## 구역 세트를 입힌다: 땅 셰이더 값, 둘레 풀, 하늘 빛, 그리고 "HillZoneGround" 아래의 물건을 새로 짓는다.
## 돌려주는 사전: {"fog_color": 낮 안개 빛, "fog_density": 장면 안개}.
static func apply_zone(parent: Node3D, index: int, zone_name: String) -> Dictionary:
	var z: Dictionary = HillBuilder.zone_set(index, zone_name)
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED + 101 * (index + 1)
	var tm: ShaderMaterial = HillBuilder.terrain_material
	if tm:
		tm.set_shader_parameter("rut_amt", float(z.rut))
		tm.set_shader_parameter("moss_amt", float(z.moss))
		tm.set_shader_parameter("scorch_amt", float(z.scorch))
		tm.set_shader_parameter("snow_amt", float(z.snow))
		tm.set_shader_parameter("snow_line", float(z.snow_line))
		tm.set_shader_parameter("cold", float(z.cold))
		tm.set_shader_parameter("damp", float(z.damp))
		tm.set_shader_parameter("rocky", float(z.rocky))
		tm.set_shader_parameter("scorch_seed", float(index) * 1.37 + 0.5)
	if HillBuilder.grass_multimesh:
		var mm: MultiMesh = HillBuilder.grass_multimesh
		mm.visible_instance_count = int(mm.instance_count * float(z.grass) * (WebQuality.GRASS_KEEP if WebQuality.on() else 1.0))
	if HillBuilder.grass_material:
		HillBuilder.grass_material.set_shader_parameter("tip_color", z.tip)
		HillBuilder.grass_material.set_shader_parameter("dry_color", z.dry)
	if HillBuilder.sky_material:
		HillBuilder.sky_material.set_shader_parameter("tint", Color(1, 1, 1).lerp(Color(0.88, 0.94, 1.06), float(z.cold)))
	var old: Node = parent.get_node_or_null("HillZoneGround")
	if old:
		parent.remove_child(old)
		old.queue_free()
	var root := Node3D.new()
	root.name = "HillZoneGround"
	parent.add_child(root)
	_zone_floor(root, rng, z)
	_zone_edge(root, rng, z)
	if float(z.fog) > 0.0:
		_fog_band(root, float(z.fog), z.fog_color)
	if int(z.flakes) > 0:
		_flakes(root, _keep(int(z.flakes)), float(z.cold))
	return {"fog_color": z.fog_color, "fog_density": float(z.fog_density)}


## 싸움터 안 낮은 것: 풀 무더기(가장자리와 무리), 작은 돌, 뼈 조각. 모두 0.35m 아래.
static func _zone_floor(root: Node3D, rng: RandomNumberGenerator, z: Dictionary) -> void:
	var w: float = HillBuilder._w
	var d: float = HillBuilder._d
	if HillBuilder.tuft and HillBuilder.grass_material:
		var xs: Array[Transform3D] = []
		var cs: Array[Color] = []
		var n: int = _keep(int(z.tufts) * 2)
		var centers: Array[Vector2] = []
		for i in 14:
			centers.append(Vector2(rng.randf_range(2.0, w - 2.0), rng.randf_range(2.0, d - 2.0)))
		for i in n:
			var p: Vector2
			if rng.randf() < 0.55:   # 가장자리 띠
				p = _perim(rng.randf() * 2.0 * (w + d), -rng.randf_range(0.3, 3.5))[0]
			else:   # 무더기
				p = centers[rng.randi() % centers.size()] + Vector2(rng.randf_range(-1.6, 1.6), rng.randf_range(-1.6, 1.6))
			if absf(p.x - path_x(p.y)) < 2.2:
				continue
			p = p.clamp(Vector2(0.2, 0.2), Vector2(w - 0.2, d - 0.2))
			var s: float = rng.randf_range(0.6, 1.0)
			xs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.7, 1.0), s)), Vector3(p.x, -0.03, p.y)))
			cs.append(Color(rng.randf(), rng.randf() * rng.randf(), rng.randf(), 1.0))
		if not xs.is_empty():
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.mesh = HillBuilder.tuft
			mm.instance_count = xs.size()
			for i in xs.size():
				mm.set_instance_transform(i, xs[i])
				mm.set_instance_custom_data(i, cs[i])
			var mmi := MultiMeshInstance3D.new()
			mmi.name = "ground_tufts"
			mmi.multimesh = mm
			mmi.material_override = HillBuilder.grass_material
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mmi.visibility_range_end = 70.0
			root.add_child(mmi)
	var bag: Dictionary = {}
	for i in _keep(int(z.bones)):
		var p := Vector2(rng.randf_range(1.0, w - 1.0), rng.randf_range(1.0, d - 1.0))
		_add(bag, "skull" if rng.randf() < 0.12 else "bone", _ground_xf(p.x, p.y, rng.randf() * TAU, Vector3.ONE * rng.randf_range(0.6, 1.0), Vector3(0, 0, rng.randf_range(-0.15, 0.15)), 0.02))
	_flush(root, bag, 60.0)
	var rocks: Array[Dictionary] = HillBuilder.rock_parts()
	if not rocks.is_empty():
		var by: Array = []
		for r in rocks.size():
			by.append([] as Array[Transform3D])
		for i in _keep(int(z.stones)):
			var p := Vector2(rng.randf_range(0.5, w - 0.5), rng.randf_range(0.5, d - 0.5))
			var k: int = rng.randi() % rocks.size()
			var part: Dictionary = rocks[k]
			var s: float = rng.randf_range(0.07, 0.22)
			(by[k] as Array[Transform3D]).append(HillBuilder._on_ground(p.x, p.y, rng.randf() * TAU, s, rng.randf_range(-0.3, 0.3), 0.35, part.size.y) * (part.xf as Transform3D))
		for k in rocks.size():
			if (by[k] as Array).is_empty():
				continue
			var mmi := HillBuilder._multi(root, rocks[k].mesh, by[k], false, rocks[k].mat)
			mmi.name = "ground_pebbles"
			mmi.visibility_range_end = 55.0


## 가장자리 밖 바위 무리와 마른 덤불(구역마다 수가 다르다).
static func _zone_edge(root: Node3D, rng: RandomNumberGenerator, z: Dictionary) -> void:
	var per: float = 2.0 * (HillBuilder._w + HillBuilder._d)
	var rocks: Array[Dictionary] = HillBuilder.rock_parts()
	if not _mesh.has("big_rocks"):
		_mesh["big_rocks"] = HillBuilder._parts("boulder_01") + HillBuilder._parts("rock_face_01")
	var big: Array[Dictionary] = []
	big.assign(_mesh["big_rocks"])
	if not rocks.is_empty():
		for c in int(z.boulders):
			var at: Array = _perim(rng.randf() * per, rng.randf_range(EDGE_NEAR + 1.0, EDGE_NEAR + 9.0))
			var center: Vector2 = at[0]
			if _on_path(center, 5.0):
				continue
			for k in rng.randi_range(2, 5):
				var p: Vector2 = center + Vector2(rng.randf_range(-2.2, 2.2), rng.randf_range(-2.2, 2.2))
				if HillBuilder.outside(p.x, p.y) < EDGE_NEAR:
					continue
				var part: Dictionary = rocks[rng.randi() % rocks.size()]
				var s: float = rng.randf_range(0.7, 1.8)
				var mi := HillBuilder._put(root, part.mesh, HillBuilder._on_ground(p.x, p.y, rng.randf() * TAU, s, rng.randf_range(-0.2, 0.2), 0.3, part.size.y) * (part.xf as Transform3D), 160.0, true, part.mat)
				mi.name = "ground_rock"
			if not big.is_empty() and rng.randf() < 0.45:
				var f: Dictionary = big[rng.randi() % big.size()]
				var p2: Vector2 = center + (at[1] as Vector2) * 2.5
				var mi2 := HillBuilder._put(root, f.mesh, HillBuilder._on_ground(p2.x, p2.y, rng.randf() * TAU, rng.randf_range(1.0, 1.8), 0.0, 0.35, f.size.y) * (f.xf as Transform3D), 220.0, true, f.mat)
				mi2.name = "ground_boulder"
	var xs: Array[Transform3D] = []
	for i in _keep(int(z.shrubs)):
		var at: Array = _perim(rng.randf() * per, rng.randf_range(EDGE_NEAR - 0.5, EDGE_NEAR + 14.0))
		var p: Vector2 = at[0]
		if _on_path(p, 3.0):
			continue
		var s: float = rng.randf_range(0.6, 1.3)
		xs.append(_ground_xf(p.x, p.y, rng.randf() * TAU, Vector3(s, s * rng.randf_range(0.7, 1.1), s)))
	if not xs.is_empty():
		var mmi := HillBuilder._multi(root, get_mesh("shrub"), xs, false)
		mmi.name = "ground_shrubs"
		mmi.visibility_range_end = 120.0


## 안개 띠: 싸움터 바깥 둘레를 감싸는 낮은 안개 판 몇 겹(싸움터 위는 비운다).
static func _fog_band(root: Node3D, k: float, col: Color) -> void:
	var c := Vector3(HillBuilder._w * 0.5, 0.0, HillBuilder._d * 0.5)
	for layer in [[-6.0, 0.9], [1.2, 0.55], [9.0, 0.4], [22.0, 0.3]]:
		var mi := MeshInstance3D.new()
		mi.name = "ground_fog"
		var pm := PlaneMesh.new()
		pm.size = Vector2(700.0, 700.0)
		mi.mesh = pm
		mi.position = c + Vector3(0, float(layer[0]), 0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := ShaderMaterial.new()
		m.shader = FOG_SHADER
		m.set_shader_parameter("strength", float(layer[1]) * k)
		m.set_shader_parameter("fog_color", col * 1.15)
		m.set_shader_parameter("hole", Vector4(c.x, c.z, HillBuilder._w * 0.5 + 6.0, HillBuilder._d * 0.5 + 6.0))
		mi.material_override = m
		root.add_child(mi)


## 눈발: 싸움터를 덮는 작은 입자(바람에 비스듬히).
static func _flakes(root: Node3D, n: int, cold: float) -> void:
	var p := CPUParticles3D.new()
	p.name = "ground_flakes"
	p.amount = n
	p.lifetime = 5.0
	p.preprocess = 5.0
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(HillBuilder._w * 0.5 + 22.0, 1.0, HillBuilder._d * 0.5 + 22.0)
	p.position = Vector3(HillBuilder._w * 0.5 - 6.0, 11.0, HillBuilder._d * 0.5)
	p.direction = Vector3(0.6, -1.0, 0.2)
	p.spread = 12.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 3.0
	p.gravity = Vector3(1.2 + cold * 2.0, -1.4, 0.3)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var q := QuadMesh.new()
	q.size = Vector2(0.06, 0.06)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.86, 0.9, 0.95, 0.75)
	q.material = m
	p.mesh = q
	root.add_child(p)
