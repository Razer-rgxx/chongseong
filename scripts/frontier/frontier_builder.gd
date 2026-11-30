class_name FrontierBuilder
extends RefCounted
## 변경 땅(마을 약탈 4단계, docs/village_raid.md): 마을 남쪽의 거친 변방. 마른 풀 언덕, 바위, 드문 숲, 부서진 옛 길, 개울 하나.
## 규칙과 상관없는 그림이라 고정 시드의 따로 된 랜덤만 쓴다(Rules.rng를 부르지 않는다).
## 땅 셰이더·풀·전나무·잎 없는 나무·바위는 HillBuilder의 것(Poly Haven 질감·모델)을 그대로 쓰고, 마른 빛으로 칠만 바꾼다.
## 길이는 m, 칸 좌표는 1칸 = 2m(Grid.CELL). 원점 = 변경 땅 칸 (0,0), +x 동쪽, +z 남쪽. 북쪽 가운데(entry)가 마을 남쪽 길로 이어진다.
## 마을 자리(sites, 칸)는 남의 마을의 원점(마을 칸 (0,0))이다. 그 마을 사각형(RaidVillage.size())에 SITE_PAD를 더한 곳을 평평하게(높이 site_y) 비운다.
## 높이(walk_height)는 setup/build에 받은 크기·자리·입구로 정해진다. 장면은 build를 먼저 부르거나, 규칙 쪽에서 쓸 때는 setup만 부른다.

const WATER_Y: float = -0.7
## 마을 사각형 둘레로 평평하게 비우는 폭(칸)과, 그 밖으로 원래 땅에 이어지는 폭(칸).
const SITE_PAD: float = 3.0
const SITE_BLEND: float = 9.0
## 꾸밈(나무·바위·풀)을 두지 않는 마을 둘레 폭(칸).
const SITE_CLEAR: float = 6.0
## 마른 풀 빛(HillBuilder 땅·풀 셰이더에 준다).
const GROUND_GRASS_TINT: Color = Color(0.6, 0.55, 0.43)
const GROUND_DIRT_TINT: Color = Color(0.52, 0.47, 0.42)
const GRASS_BASE: Color = Color(0.22, 0.2, 0.11)
const GRASS_TIP: Color = Color(0.4, 0.36, 0.22)
const GRASS_DRY: Color = Color(0.44, 0.38, 0.26)
## 막힘(칸, [가운데, 반지름]): 들어선 나무와 큰 바위. build가 채운다(장면이 Rules.set_blockers에 넘길 수 있게).
static var circles: Array = []

static var _size_c: Vector2 = Vector2(200.0, 160.0)
static var _sites: Array[Vector2] = []
static var _entry: Vector2 = Vector2(100.0, 0.0)
static var _site_y: PackedFloat32Array = PackedFloat32Array()
static var _n: FastNoiseLite
static var _hills: FastNoiseLite
static var _road_m: PackedVector2Array = PackedVector2Array()
static var _mats: Dictionary = {}


## 크기(칸)·마을 자리(칸, 마을 원점)·입구(칸)를 받아 높이를 정한다. build가 부르니 장면은 따로 부르지 않아도 된다.
static func setup(size: Vector2, sites: Array[Vector2], entry: Vector2) -> void:
	_size_c = size
	_sites = sites.duplicate()
	_entry = entry
	_n = FastNoiseLite.new()
	_n.seed = 41
	_n.frequency = 0.014
	_n.fractal_octaves = 3
	_hills = FastNoiseLite.new()
	_hills.seed = 43
	_hills.frequency = 0.0055
	_hills.fractal_octaves = 3
	_road_m = _spline(_road_cells(), 6)
	_site_y = PackedFloat32Array()
	for s in _sites:
		var c: Vector2 = (s + RaidVillage.size() / 2.0) * Grid.CELL
		_site_y.append(_raw(c.x, c.y))


# ---------------------------------------------------------------- 높이

## 걸을 때의 높이(m). 칸 좌표를 받는다. 마을 자리와 그 둘레는 평평하다(site_y).
static func walk_height(cells: Vector2) -> float:
	return height(cells.x * Grid.CELL, cells.y * Grid.CELL)


## 마을 자리 i의 땅 높이(m). 남의 마을은 Vector3(자리 × 2m, site_y, …)에 놓는다.
static func site_y(i: int) -> float:
	if _n == null:
		setup(_size_c, _sites, _entry)
	return _site_y[i] if i >= 0 and i < _site_y.size() else 0.0


static func world_x() -> float:
	return _size_c.x * Grid.CELL


static func world_z() -> float:
	return _size_c.y * Grid.CELL


## 개울 가운데 줄(m): 서쪽에서 동쪽으로 땅 한가운데보다 조금 남쪽을 굽이친다.
static func brook_z(x: float) -> float:
	return world_z() * 0.58 + 22.0 * sin(x * 0.018 + 0.7) + 8.0 * sin(x * 0.051 + 2.0)


static func _outside(x: float, z: float) -> float:
	return Vector2(x - clampf(x, 0.0, world_x()), z - clampf(z, 0.0, world_z())).length()


## 마을 자리 둘레의 평평함(0~1)과 그 자리 번호.
static func _site_mask(x: float, z: float) -> Vector2:
	var best: float = 0.0
	var at: int = -1
	var sz: Vector2 = RaidVillage.size()
	for i in _sites.size():
		var r := Rect2(_sites[i] * Grid.CELL, sz * Grid.CELL).grow(SITE_PAD * Grid.CELL)
		var dx: float = maxf(maxf(r.position.x - x, x - r.end.x), 0.0)
		var dz: float = maxf(maxf(r.position.y - z, z - r.end.y), 0.0)
		var k: float = 1.0 - smoothstep(0.0, SITE_BLEND * Grid.CELL, Vector2(dx, dz).length())
		if k > best:
			best = k
			at = i
	return Vector2(best, at)


## 개울과 마을 자리를 빼 땅: 굴곡, 큰 언덕, 둘레의 오르막(북쪽 입구는 틈).
static func _raw(x: float, z: float) -> float:
	var h: float = 3.0 + _n.get_noise_2d(x, z) * 1.3 + (_hills.get_noise_2d(x, z) * 0.5 + 0.5) * 8.0
	# 개울 둘레는 낮고 너른 골짜기
	var v: float = exp(-pow((z - brook_z(x)) / 26.0, 2.0))
	h = lerpf(h, 2.0 + _n.get_noise_2d(x * 1.7, z * 1.7) * 0.4, v * 0.85)
	var e: float = _outside(x, z)
	var gap: float = smoothstep(9.0, 26.0, absf(x - _entry.x * Grid.CELL)) if z < 40.0 else 1.0
	h += (18.0 * smoothstep(0.0, 80.0, e) + e * 0.05) * lerpf(0.25, 1.0, gap)
	# 안쪽 가장자리 띠: 땅 끝이 언덕으로 막혀 보이게(입구만 틈)
	var inner: float = minf(minf(x, world_x() - x), minf(z, world_z() - z))
	h += 5.0 * (1.0 - smoothstep(0.0, 16.0, inner)) * gap
	return h


## 땅 높이(m).
static func height(x: float, z: float) -> float:
	if _n == null:
		setup(_size_c, _sites, _entry)
	var h: float = _raw(x, z)
	var sm: Vector2 = _site_mask(x, z)
	var w: float = exp(-pow((z - brook_z(x)) / 4.5, 2.0)) * (1.0 - sm.x)
	h = lerpf(h, -1.8, w * 0.95)
	if sm.x > 0.0:
		h = lerpf(h, _site_y[int(sm.y)], sm.x)
	return h


# ---------------------------------------------------------------- 옛 길

## 길 자리(칸): 입구에서 남쪽으로 굽이치다 개울을 건너 남쪽 끝까지.
static func _road_cells() -> PackedVector2Array:
	var ex: float = _entry.x
	var X: float = _size_c.x
	var Z: float = _size_c.y
	var pts := PackedVector2Array([
		Vector2(ex, -14.0), Vector2(ex, 6.0), Vector2(ex - 6.0, 22.0), Vector2(ex - 18.0, 40.0),
		Vector2(ex - 10.0, 62.0), Vector2(ex + 6.0, Z * 0.58), Vector2(ex + 2.0, Z * 0.72),
		Vector2(ex + 16.0, Z * 0.86), Vector2(ex + 10.0, Z + 12.0)])
	for i in pts.size():
		pts[i] = Vector2(clampf(pts[i].x, 8.0, X - 8.0), pts[i].y)
	return pts


static func road_dist(x: float, z: float) -> float:
	var best: float = 1e9
	for p in _road_m:
		best = minf(best, Vector2(x, z).distance_squared_to(p))
	return sqrt(best)


static func _spline(pts: PackedVector2Array, per: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in pts.size() - 1:
		var p0: Vector2 = pts[maxi(i - 1, 0)] * Grid.CELL
		var p1: Vector2 = pts[i] * Grid.CELL
		var p2: Vector2 = pts[i + 1] * Grid.CELL
		var p3: Vector2 = pts[mini(i + 2, pts.size() - 1)] * Grid.CELL
		for k in per:
			out.append(p1.cubic_interpolate(p2, p0, p3, float(k) / per))
	out.append(pts[pts.size() - 1] * Grid.CELL)
	return out


# ---------------------------------------------------------------- 짓기

## 변경 땅 하나를 root 아래에 짓는다. root에 WorldEnvironment가 없으면 하늘·안개·해(Sun)까지 만든다(있으면 그 Environment에 하늘만 깐다).
static func build(root: Node3D, size: Vector2, sites: Array[Vector2], entry: Vector2) -> void:
	setup(size, sites, entry)
	circles = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	_environment(root)
	var holder := Node3D.new()
	holder.name = "Frontier"
	root.add_child(holder)
	_terrain(holder)
	_water(holder)
	_road(holder, rng)
	_gate(holder)
	_ruins(holder, rng)
	_trees(holder, rng)
	_rocks(holder, rng)
	_reeds(holder, rng)
	_grass(holder, rng)


static func _environment(root: Node3D) -> void:
	var we: WorldEnvironment = null
	for c in root.get_children():
		if c is WorldEnvironment:
			we = c
	if we == null:
		we = WorldEnvironment.new()
		we.name = "Environment"
		var e := Environment.new()
		e.ambient_light_color = Color(0.7, 0.6, 0.55)
		e.ambient_light_energy = 0.45
		e.tonemap_mode = Environment.TONE_MAPPER_ACES
		e.tonemap_exposure = 0.95
		e.tonemap_white = 6.0
		e.ssao_enabled = true
		e.glow_enabled = true
		e.glow_intensity = 0.6
		e.glow_bloom = 0.05
		e.fog_enabled = true
		e.fog_light_color = Color(0.42, 0.34, 0.29)
		e.fog_density = 0.0038
		e.fog_aerial_perspective = 0.6
		e.fog_sky_affect = 0.2
		e.adjustment_enabled = true
		e.adjustment_contrast = 1.06
		e.adjustment_saturation = 0.7
		we.environment = e
		root.add_child(we)
		var sun := DirectionalLight3D.new()
		sun.name = "Sun"
		sun.light_color = Color(1.0, 0.78, 0.6)
		sun.light_energy = 0.9
		sun.shadow_enabled = true
		sun.directional_shadow_max_distance = 140.0
		sun.rotation = Vector3(deg_to_rad(-28.0), deg_to_rad(-140.0), 0.0)
		root.add_child(sun)
	HillBuilder.apply_sky(we.environment, Color(1.0, 0.8, 0.66), 0.72)


static func _mat(key: String, c: Color, rough: float = 1.0) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	_mats[key] = m
	return m


static func _stone() -> Material:
	return VillageMaterials.get_mat("stone_wall_02", Color(0.3, 0.3, 0.31), 3.0, Color(0.56, 0.54, 0.52))


## 한 축의 격자: 땅 안은 2m, 밖으로 갈수록 넓힌다.
static func _axis(world: float) -> PackedFloat32Array:
	var left: Array[float] = []
	var s: float = 2.0
	var q: float = -8.0
	while q > -600.0:
		s = minf(s * 1.12, 40.0)
		q -= s
		left.append(q)
	left.reverse()
	var a := PackedFloat32Array(left)
	var x: float = -8.0
	while x <= world + 8.0:
		a.append(x)
		x += 2.0
	s = 2.0
	q = x - 2.0
	while q < world + 600.0:
		s = minf(s * 1.12, 40.0)
		q += s
		a.append(q)
	return a


static func _terrain(parent: Node3D) -> void:
	var ax := _axis(world_x())
	var az := _axis(world_z())
	var n: int = ax.size()
	var nz: int = az.size()
	var verts := PackedVector3Array()
	verts.resize(n * nz)
	for j in nz:
		for i in n:
			verts[j * n + i] = Vector3(ax[i], height(ax[i], az[j]), az[j])
	var norms := PackedVector3Array()
	norms.resize(n * nz)
	for j in nz:
		var j0: int = maxi(j - 1, 0)
		var j1: int = mini(j + 1, nz - 1)
		for i in n:
			var i0: int = maxi(i - 1, 0)
			var i1: int = mini(i + 1, n - 1)
			var dx: Vector3 = verts[j * n + i1] - verts[j * n + i0]
			var dz: Vector3 = verts[j1 * n + i] - verts[j0 * n + i]
			norms[j * n + i] = dz.cross(dx).normalized()
	var idx := PackedInt32Array()
	idx.resize((n - 1) * (nz - 1) * 6)
	var k: int = 0
	for j in nz - 1:
		for i in n - 1:
			var a: int = j * n + i
			var c: int = a + n
			idx[k] = a
			idx[k + 1] = a + 1
			idx[k + 2] = c
			idx[k + 3] = a + 1
			idx[k + 4] = c + 1
			idx[k + 5] = c
			k += 6
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.name = "Terrain"
	mi.mesh = mesh
	var m: Material = HillBuilder._terrain_mat()
	if m is ShaderMaterial:
		var sm := m as ShaderMaterial
		sm.set_shader_parameter("arena", Vector4(-9000.0, -9000.0, -8000.0, -8000.0))
		sm.set_shader_parameter("grass_tint", GROUND_GRASS_TINT)
		sm.set_shader_parameter("dirt_tint", GROUND_DIRT_TINT)
	mi.material_override = m
	parent.add_child(mi)


static func _water(parent: Node3D) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.13, 0.19, 0.2, 0.8)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.06
	m.metallic = 0.25
	var pm := PlaneMesh.new()
	pm.size = Vector2(world_x() + 40.0, 90.0)
	var mi := MeshInstance3D.new()
	mi.name = "Brook"
	mi.mesh = pm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(world_x() / 2.0, WATER_Y, world_z() * 0.58)
	parent.add_child(mi)


## 땅에 붙는 띠(pts는 m). 이어진 점들만 받는다.
static func _ribbon(parent: Node3D, pts: PackedVector2Array, half: float, lift: float, m: Material, name: String) -> void:
	if pts.size() < 2:
		return
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var run: float = 0.0
	for i in pts.size():
		var a: Vector2 = pts[maxi(i - 1, 0)]
		var b: Vector2 = pts[mini(i + 1, pts.size() - 1)]
		var d: Vector2 = (b - a).normalized()
		var nrm := Vector2(-d.y, d.x)
		if i > 0:
			run += pts[i].distance_to(pts[i - 1])
		for s in [-1.0, 1.0]:
			var q: Vector2 = pts[i] + nrm * half * s
			verts.append(Vector3(q.x, height(q.x, q.y) + lift, q.y))
			norms.append(Vector3.UP)
			uvs.append(Vector2(run / 4.0, 0.5 + 0.5 * s))
		if i > 0:
			var o: int = (i - 1) * 2
			idx.append_array([o, o + 2, o + 1, o + 1, o + 2, o + 3])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = mesh
	var mm: Material = m.duplicate()
	if mm is BaseMaterial3D:
		(mm as BaseMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


## 부서진 옛 길: 흙길이 군데군데 끊기고(풀에 묻힘), 남은 곳에는 박힌 돌이 드문드문. 개울은 디딤돌로 건넌다.
static func _road(parent: Node3D, rng: RandomNumberGenerator) -> void:
	var dirt: Material = VillageBuilder.dirt()
	var run := PackedVector2Array()
	var part: int = 0
	for i in _road_m.size():
		var p: Vector2 = _road_m[i]
		var broken: bool = _n.get_noise_2d(p.x * 3.1 + 500.0, p.y * 3.1) < -0.18 and p.y > 40.0
		var wet: bool = absf(p.y - brook_z(p.x)) < 7.0
		if broken or wet or _site_mask(p.x, p.y).x > 0.5:
			if run.size() >= 2:
				_ribbon(parent, run, 1.9, 0.05, dirt, "Road%d" % part)
				part += 1
			run = PackedVector2Array()
			continue
		run.append(p)
	if run.size() >= 2:
		_ribbon(parent, run, 1.9, 0.05, dirt, "Road%d" % part)
	# 길에 박힌 납작한 돌(옛 포장)
	var st: Material = _stone()
	var flat := BoxMesh.new()
	flat.size = Vector3(1.0, 0.18, 0.8)
	var xs: Array[Transform3D] = []
	for i in range(0, _road_m.size(), 1):
		var p: Vector2 = _road_m[i]
		if absf(p.y - brook_z(p.x)) < 7.0 or p.y < 0.0 or p.y > world_z():
			continue
		for k in 2:
			if rng.randf() > 0.45:
				continue
			var q: Vector2 = p + Vector2(rng.randf_range(-1.6, 1.6), rng.randf_range(-1.6, 1.6))
			var s: float = rng.randf_range(0.6, 1.3)
			xs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, 1.0, s)), Vector3(q.x, height(q.x, q.y) + 0.02, q.y)))
	var mmi: MultiMeshInstance3D = HillBuilder._multi(parent, flat, xs, false, st)
	mmi.name = "Paving"
	mmi.visibility_range_end = 120.0
	# 개울 디딤돌
	for i in _road_m.size():
		var p: Vector2 = _road_m[i]
		if absf(p.y - brook_z(p.x)) < 6.0:
			for k in 3:
				var q: Vector2 = p + Vector2(rng.randf_range(-1.2, 1.2), rng.randf_range(-0.6, 0.6))
				var b := VillageBuilder.cyl(parent, 0.45, 0.6, 1.4, Vector3(q.x, WATER_Y - 0.4, q.y), st, 7)
				b.rotation.y = rng.randf() * TAU


## 북쪽 입구: 기울어진 옛 문기둥 둘과 쓰러진 가로대(마을 남쪽 길에서 내려오는 곳).
static func _gate(parent: Node3D) -> void:
	var wood: Material = VillageBuilder.timber()
	var c: Vector2 = Vector2(_entry.x * Grid.CELL, 6.0)
	for sx in [-1.0, 1.0]:
		var at := Vector3(c.x + sx * 3.4, height(c.x + sx * 3.4, c.y), c.y)
		var p := VillageBuilder.box(parent, Vector3(0.36, 4.2, 0.36), at + Vector3(0, 1.9, 0), wood, Vector3(0.0, 0.0, sx * 0.06))
		p.name = "GatePost"
	var beam := VillageBuilder.box(parent, Vector3(5.6, 0.3, 0.3), Vector3(c.x + 1.2, height(c.x + 1.2, c.y + 1.5) + 0.18, c.y + 1.5), wood, Vector3(0.0, 0.35, 0.05))
	beam.name = "GateBeam"


## 옛 길가의 무너진 돌담 조각과 이정석.
static func _ruins(parent: Node3D, rng: RandomNumberGenerator) -> void:
	var st: Material = _stone()
	var placed: int = 0
	var tries: int = 0
	while placed < 9 and tries < 400:
		tries += 1
		var p: Vector2 = _road_m[rng.randi() % _road_m.size()]
		var side: float = -1.0 if rng.randf() < 0.5 else 1.0
		var q: Vector2 = p + Vector2(side * rng.randf_range(4.0, 9.0), rng.randf_range(-3.0, 3.0))
		if not _clear(q, 2.0) or q.y < 20.0 or q.y > world_z() - 20.0:
			continue
		var yaw: float = rng.randf() * TAU
		var dir := Vector3(sin(yaw), 0.0, cos(yaw))
		var len: int = rng.randi_range(2, 5)
		for k in len:
			var at: Vector2 = q + Vector2(dir.x, dir.z) * float(k) * 1.4
			var hh: float = rng.randf_range(0.4, 1.6) * (1.0 - float(k) / float(len + 1) * 0.6)
			VillageBuilder.box(parent, Vector3(0.7, hh, 1.4), Vector3(at.x, height(at.x, at.y) + hh / 2.0 - 0.1, at.y), st, Vector3(0, yaw, rng.randf_range(-0.06, 0.06)))
		for k in 3:   # 흩어진 돌
			var at: Vector2 = q + Vector2(rng.randf_range(-2.5, 2.5), rng.randf_range(-2.5, 2.5))
			VillageBuilder.box(parent, Vector3(0.5, 0.3, 0.4), Vector3(at.x, height(at.x, at.y) + 0.1, at.y), st, Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, 0))
		circles.append([q / Grid.CELL + Vector2(dir.x, dir.z) * float(len) * 0.35, 0.6])
		placed += 1
	# 이정석: 길가에 드문드문 선 낮은 돌기둥
	var i: int = 30
	while i < _road_m.size():
		var p: Vector2 = _road_m[i]
		var q: Vector2 = p + Vector2(3.2, 0.0)
		if q.y > 4.0 and q.y < world_z() - 4.0 and _site_mask(q.x, q.y).x <= 0.0 and absf(q.y - brook_z(q.x)) > 8.0:
			VillageBuilder.box(parent, Vector3(0.45, 1.3, 0.3), Vector3(q.x, height(q.x, q.y) + 0.5, q.y), st, Vector3(0.0, rng.randf() * TAU, rng.randf_range(-0.15, 0.15)))
		i += 28


## 꾸밈을 둘 수 있는 자리인가(m): 마을 자리·길·개울·입구 밖.
static func _clear(p: Vector2, road_gap: float = 4.5) -> bool:
	var sz: Vector2 = RaidVillage.size()
	for s in _sites:
		if Rect2(s * Grid.CELL, sz * Grid.CELL).grow(SITE_CLEAR * Grid.CELL).has_point(p):
			return false
	if absf(p.x - _entry.x * Grid.CELL) < 14.0 and p.y < 30.0:
		return false
	if absf(p.y - brook_z(p.x)) < 5.0:
		return false
	return road_dist(p.x, p.y) >= road_gap


## 드문 숲: 잡음이 높은 곳에만 전나무 무리, 그 밖은 외톨이 마른 나무. 땅 밖 둘레는 짙게.
static func _trees(parent: Node3D, rng: RandomNumberGenerator) -> void:
	var grove := FastNoiseLite.new()
	grove.seed = 47
	grove.frequency = 0.011
	var pines: Array = [[], [], []]
	var bares: Array = [[], [], [], []]
	var WX: float = world_x()
	var WZ: float = world_z()
	var tries: int = 0
	var n: int = 0
	while n < 1100 and tries < 60000:
		tries += 1
		var x: float = rng.randf_range(-90.0, WX + 90.0)
		var z: float = rng.randf_range(-70.0, WZ + 90.0)
		var e: float = _outside(x, z)
		var inside: bool = e <= 0.0
		var g: float = grove.get_noise_2d(x, z)
		if inside:
			if g < 0.28 and rng.randf() > 0.012:
				continue
			if g >= 0.28 and rng.randf() > 0.35:
				continue
		elif e > 60.0 + 30.0 * rng.randf() or (g < 0.0 and rng.randf() > 0.25):
			continue
		if z < 0.0 and absf(x - _entry.x * Grid.CELL) < 16.0:
			continue
		if not _clear(Vector2(x, z), 4.5):
			continue
		var h: float = height(x, z)
		var s: float = rng.randf_range(0.85, 1.6)
		var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(x, h - 0.1, z))
		var bare: bool = (inside and g < 0.28) or rng.randf() < 0.12
		if bare:
			bares[n % 4].append(xf)
		else:
			pines[n % 3].append(xf)
		if inside:
			circles.append([Vector2(x, z) / Grid.CELL, 0.35])
		n += 1
	for v in 3:
		var xs: Array[Transform3D] = []
		xs.assign(pines[v])
		var mmi: MultiMeshInstance3D = HillBuilder._multi(parent, HillBuilder.pine(v), xs, true, HillBuilder.pine_mat())
		mmi.name = "Pines%d" % v
		mmi.visibility_range_end = 320.0
	for v in 4:
		var xs: Array[Transform3D] = []
		xs.assign(bares[v])
		var mmi: MultiMeshInstance3D = HillBuilder._multi(parent, HillBuilder.bare_tree(v), xs, true, HillBuilder.bark())
		mmi.name = "BareTrees%d" % v
		mmi.visibility_range_end = 260.0


## 바위: 이끼 낀 바위 조각(흩어짐), 큰 바위, 언덕 위의 바위 벼랑, 쓰러진 통나무와 그루터기(Poly Haven).
static func _rocks(parent: Node3D, rng: RandomNumberGenerator) -> void:
	var moss: Array[Dictionary] = HillBuilder.rock_parts()
	var boulder: Array[Dictionary] = HillBuilder._parts("boulder_01")
	var faces: Array[Dictionary] = HillBuilder._parts("rock_face_01") + HillBuilder._parts("rock_face_02")
	var logs: Array[Dictionary] = HillBuilder._parts("dead_tree_trunk_02") + HillBuilder._parts("tree_stump_01")
	var WX: float = world_x()
	var WZ: float = world_z()
	var holder := Node3D.new()
	holder.name = "Rocks"
	parent.add_child(holder)
	var plan: Array = [[moss, 150, 0.8, 2.2, 170.0, 0.0], [boulder, 26, 1.2, 2.4, 260.0, 0.0], [faces, 14, 1.0, 1.8, 320.0, 5.0], [logs, 22, 0.9, 1.3, 140.0, 0.0]]
	for row in plan:
		var parts: Array[Dictionary] = []
		parts.assign(row[0])
		var count: int = row[1]
		var placed: int = 0
		var tries: int = 0
		while placed < count and tries < count * 40:
			tries += 1
			var x: float = rng.randf_range(10.0, WX - 10.0)
			var z: float = rng.randf_range(12.0, WZ - 10.0)
			if not _clear(Vector2(x, z), 3.5):
				continue
			var h: float = height(x, z)
			if h < float(row[5]):   # 바위 벼랑은 높은 언덕 위만
				continue
			var s: float = rng.randf_range(float(row[2]), float(row[3]))
			var at := Vector3(x, h, z)
			var mi: MeshInstance3D
			if parts.is_empty():
				mi = VillageBuilder.box(holder, Vector3(1.4, 1.0, 1.1) * s, at + Vector3(0, 0.3 * s, 0), _stone(), Vector3(0, rng.randf() * TAU, 0))
			else:
				var part: Dictionary = parts[rng.randi() % parts.size()]
				mi = HillBuilder.put_flat(holder, part, at, rng.randf() * TAU, s)
				var r: float = maxf((part.size as Vector3).x, (part.size as Vector3).z) * s * 0.4
				if r > 0.5:
					circles.append([Vector2(x, z) / Grid.CELL, r / Grid.CELL])
			mi.visibility_range_end = float(row[4])
			placed += 1


## 개울가 갈대.
static func _reeds(parent: Node3D, rng: RandomNumberGenerator) -> void:
	var xs: Array[Transform3D] = []
	var tries: int = 0
	while xs.size() < 420 and tries < 8000:
		tries += 1
		var x: float = rng.randf_range(4.0, world_x() - 4.0)
		var side: float = -1.0 if rng.randf() < 0.5 else 1.0
		var z: float = brook_z(x) + side * rng.randf_range(4.0, 8.0)
		if road_dist(x, z) < 3.0 or _site_mask(x, z).x > 0.0:
			continue
		var h: float = rng.randf_range(0.9, 1.6)
		var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.2, 0.2))
		xs.append(Transform3D(b.scaled(Vector3(1, h, 1)), Vector3(x, height(x, z) + h / 2.0 - 0.05, z)))
	var rm := BoxMesh.new()
	rm.size = Vector3(0.04, 1.0, 0.04)
	var mmi: MultiMeshInstance3D = HillBuilder._multi(parent, rm, xs, false, _mat("reed", Color(0.3, 0.27, 0.13)))
	mmi.name = "Reeds"
	mmi.visibility_range_end = 90.0


## 마른 풀(HillBuilder 풀 셰이더를 누런빛으로). 마을 자리·길·물 위에는 없다.
static func _grass(parent: Node3D, rng: RandomNumberGenerator) -> void:
	var mesh: Mesh = HillBuilder._tuft_mesh(rng)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	var xs: Array[Transform3D] = []
	var cs: Array[Color] = []
	var tries: int = 0
	var sz: Vector2 = RaidVillage.size()
	while xs.size() < 24000 and tries < 90000:
		tries += 1
		var x: float = rng.randf_range(4.0, world_x() - 4.0)
		var z: float = rng.randf_range(4.0, world_z() - 4.0)
		if road_dist(x, z) < 2.4:
			continue
		var skip: bool = false
		for s in _sites:
			if Rect2(s * Grid.CELL, sz * Grid.CELL).grow(1.0).has_point(Vector2(x, z)):
				skip = true
				break
		if skip:
			continue
		var h: float = height(x, z)
		if h < -0.3:
			continue
		var slope: float = absf(height(x + 1.0, z) - h) + absf(height(x, z + 1.0) - h)
		if slope > 1.0:
			continue
		var s: float = rng.randf_range(0.7, 1.45)
		xs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.5), s)), Vector3(x, h - 0.03, z)))
		cs.append(Color(rng.randf(), 0.45 + 0.55 * rng.randf(), rng.randf(), 1.0))
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
		mm.set_instance_custom_data(i, cs[i])
	var mat := ShaderMaterial.new()
	mat.shader = HillBuilder.GRASS_SHADER
	mat.set_shader_parameter("base_color", GRASS_BASE)
	mat.set_shader_parameter("tip_color", GRASS_TIP)
	mat.set_shader_parameter("dry_color", GRASS_DRY)
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Grass"
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = 80.0
	parent.add_child(mmi)
