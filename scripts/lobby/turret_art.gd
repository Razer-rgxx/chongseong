class_name TurretArt
extends RefCounted
## 마을 터렛 14종의 모양(docs/village_raid.md "터렛 시대별 목록", 3·4단계 팀 약속). 기본 도형 + 마을 질감으로 짓는다.
## 원점 = 바닥 가운데, +Y 위, 앞은 -Z(쏘는 터렛의 머리 "Head"가 -Z를 본다), 1칸 = 2m.
## 시대: 당대 = 나무·쇠, 과거 = 돌·청동·룬 빛, 미래 = 검은 금속·네온(청록·자홍).
## 칼 터렛(blade)은 도는 칼날을 "Blade" 자식으로 둔다(TurretFx.blade가 돌린다). 숨는 함정(spikes, mine)은 set_shown으로 숨기고 드러낸다.
## 모델이 들어오면 _build_<id> 하나씩 바꿔 끼운다.

const NEON_CYAN := Color(0.15, 0.95, 1.0)
const NEON_PINK := Color(1.0, 0.18, 0.72)
const RUNE_BLUE := Color(0.45, 0.78, 1.0)
const FIRE := Color(1.0, 0.5, 0.15)
const BRASS := Color(0.78, 0.6, 0.3)

const IDS: Array[StringName] = [&"crossbow", &"brazier", &"spikes", &"palisade", &"manual_blade",
	&"rune_pillar", &"dragon_maw", &"bone_fence", &"bronze_wheel",
	&"rail_turret", &"tesla_coil", &"mine", &"laser_wall", &"cyber_blade"]


## 터렛 하나를 짓는다. 모르는 id면 기본 상자.
static func build(id: StringName) -> Node3D:
	var n := Node3D.new()
	n.name = "Turret_" + String(id)
	n.set_meta(&"turret", id)
	match id:
		&"crossbow": _crossbow(n)
		&"brazier": _brazier(n)
		&"spikes": _spikes(n)
		&"palisade": _palisade(n)
		&"manual_blade": _manual_blade(n)
		&"rune_pillar": _rune_pillar(n)
		&"dragon_maw": _dragon_maw(n)
		&"bone_fence": _bone_fence(n)
		&"bronze_wheel": _bronze_wheel(n)
		&"rail_turret": _rail_turret(n)
		&"tesla_coil": _tesla_coil(n)
		&"mine": _mine(n)
		&"laser_wall": _laser_wall(n)
		&"cyber_blade": _cyber_blade(n)
		_:
			VillageBuilder.box(n, Vector3(1.2, 1.2, 1.2), Vector3(0, 0.6, 0), VillageBuilder.timber())
	return n


## 숨는 함정(spikes, mine): on이면 드러나고(가시가 솟고 불이 켜진다), 아니면 땅에 희미한 자국만 남는다.
## 다른 터렛에는 아무 일도 안 한다.
static func set_shown(node: Node3D, on: bool) -> void:
	if node == null:
		return
	var armed := node.get_node_or_null("Armed") as Node3D
	var cover := node.get_node_or_null("Cover") as Node3D
	if armed:
		armed.visible = on
	if cover:
		cover.visible = not on
	node.set_meta(&"shown", on)


## 빈 터렛 자리: 땅 위 희미한 놋쇠빛 고리와 낮은 말뚝 넷(글자 없음).
static func slot_marker() -> Node3D:
	var n := Node3D.new()
	n.name = "TurretSlot"
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.98
	t.outer_radius = 1.06
	t.rings = 32
	t.ring_segments = 6
	ring.mesh = t
	ring.scale = Vector3(1.0, 0.25, 1.0)
	ring.position.y = 0.02
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(BRASS.r, BRASS.g, BRASS.b, 0.45)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	ring.material_override = m
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(ring)
	var stake := VillageBuilder.plain(Color(0.42, 0.33, 0.2), 0.6, 0.5)
	for k in 4:
		var a: float = PI * 0.25 + k * PI * 0.5
		var s := VillageBuilder.cyl(n, 0.03, 0.05, 0.32, Vector3(cos(a) * 1.02, 0.16, sin(a) * 1.02), stake, 6)
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		VillageBuilder.ball(n, 0.05, Vector3(cos(a) * 1.02, 0.34, sin(a) * 1.02), VillageBuilder.plain(BRASS, 0.35, 0.9))
	return n


# ---------------------------------------------------------------- 재질

static func _iron() -> Material:
	return VillageBuilder.plain(Color(0.16, 0.16, 0.17), 0.45, 0.85)


static func _bronze() -> Material:
	return VillageBuilder.plain(Color(0.52, 0.34, 0.15), 0.32, 0.9)


static func _bone() -> Material:
	return VillageBuilder.noise_mat("turret_bone", Color(0.42, 0.38, 0.3), Color(0.68, 0.63, 0.52), 0.8, 0.25, 0.75)


static func _black() -> Material:
	return VillageBuilder.plain(Color(0.05, 0.055, 0.065), 0.28, 0.85)


static func _dark() -> Material:
	return VillageBuilder.plain(Color(0.11, 0.115, 0.13), 0.4, 0.75)


static func _rope() -> Material:
	return VillageBuilder.plain(Color(0.36, 0.3, 0.2), 0.95)


# ---------------------------------------------------------------- 도형 도우미

## a에서 b로 가는 둥근 막대.
static func _rod(p: Node3D, a: Vector3, b: Vector3, r: float, m: Material, sides: int = 8, r2: float = -1.0) -> MeshInstance3D:
	var d: Vector3 = b - a
	var mi := VillageBuilder.cyl(p, r if r2 < 0.0 else r2, r, d.length(), (a + b) * 0.5, m, sides)
	mi.basis = _align(d.normalized())
	return mi


## +Y를 dir로 돌리는 바탕.
static func _align(dir: Vector3) -> Basis:
	var up := Vector3.UP
	if absf(dir.dot(up)) > 0.999:
		return Basis() if dir.y > 0.0 else Basis(Vector3.RIGHT, PI)
	var axis: Vector3 = up.cross(dir).normalized()
	return Basis(axis, up.angle_to(dir))


static func _cone(p: Node3D, r: float, h: float, at: Vector3, m: Material, sides: int = 8) -> MeshInstance3D:
	return VillageBuilder.cyl(p, 0.0, r, h, at, m, sides)


static func _torus(p: Node3D, r_in: float, r_out: float, at: Vector3, m: Material, rings: int = 24) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = r_in
	t.outer_radius = r_out
	t.rings = rings
	t.ring_segments = 8
	mi.mesh = t
	mi.material_override = m
	mi.position = at
	p.add_child(mi)
	return mi


static func _light(p: Node3D, at: Vector3, c: Color, e: float, r: float) -> void:
	if WebQuality.on():
		return
	var o := OmniLight3D.new()
	o.light_color = c
	o.light_energy = e
	o.omni_range = r
	o.position = at
	o.shadow_enabled = false
	p.add_child(o)


static func _sub(p: Node3D, name: String, at: Vector3 = Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.name = name
	n.position = at
	p.add_child(n)
	return n


# ================================================================ 당대: 나무·쇠

## 쇠뇌탑: 네 다리 나무 망루 위에 도는 쇠뇌("Head").
static func _crossbow(n: Node3D) -> void:
	var wood := VillageBuilder.timber()
	var iron := _iron()
	var h: float = 2.1
	for k in 4:
		var a: float = PI * 0.25 + k * PI * 0.5
		_rod(n, Vector3(cos(a) * 0.95, 0.0, sin(a) * 0.95), Vector3(cos(a) * 0.62, h, sin(a) * 0.62), 0.08, wood, 6)
	for y in [0.7, 1.4]:   # 엇걸린 띠장
		for k in 4:
			var a0: float = PI * 0.25 + k * PI * 0.5
			var a1: float = a0 + PI * 0.5
			var r: float = lerpf(0.95, 0.62, y / h)
			_rod(n, Vector3(cos(a0) * r, y, sin(a0) * r), Vector3(cos(a1) * r, y, sin(a1) * r), 0.045, wood, 5)
	VillageBuilder.box(n, Vector3(1.55, 0.12, 1.55), Vector3(0, h + 0.06, 0), VillageBuilder.planks())
	for k in 4:   # 낮은 난간
		var a: float = k * PI * 0.5
		VillageBuilder.box(n, Vector3(1.5, 0.08, 0.06), Vector3(cos(a) * 0.74, h + 0.42, sin(a) * 0.74), wood, Vector3(0, a + PI * 0.5, 0))
		VillageBuilder.cyl(n, 0.04, 0.04, 0.4, Vector3(cos(a + PI * 0.25) * 1.04, h + 0.25, sin(a + PI * 0.25) * 1.04), wood, 5)
	var head := _sub(n, "Head", Vector3(0, h + 0.12, 0))
	VillageBuilder.cyl(head, 0.12, 0.16, 0.35, Vector3(0, 0.17, 0), iron, 8)
	var bow := _sub(head, "Bow", Vector3(0, 0.45, 0))
	VillageBuilder.box(bow, Vector3(0.14, 0.12, 1.3), Vector3(0, 0, 0.05), wood)   # 개머리
	VillageBuilder.box(bow, Vector3(0.05, 0.05, 1.0), Vector3(0, 0.07, -0.1), iron)   # 홈
	for sx in [-1.0, 1.0]:   # 활 팔
		_rod(bow, Vector3(0, 0.02, -0.55), Vector3(sx * 0.62, 0.02, -0.35), 0.035, iron, 6, 0.02)
		_rod(bow, Vector3(sx * 0.62, 0.02, -0.35), Vector3(0, 0.06, 0.12), 0.006, _rope(), 4)   # 시위
	_rod(bow, Vector3(0, 0.1, 0.1), Vector3(0, 0.1, -0.75), 0.015, wood, 5)   # 걸린 화살
	_cone(bow, 0.035, 0.1, Vector3(0, 0.1, -0.8), iron, 5).rotation.x = -PI * 0.5
	VillageBuilder.box(head, Vector3(0.4, 0.3, 0.06), Vector3(0, 0.62, 0.35), iron)   # 방패판


## 불 화로: 돌 받침 위 쇠 화로, 숯불과 불길.
static func _brazier(n: Node3D) -> void:
	var stone := VillageBuilder.stone()
	var iron := _iron()
	VillageBuilder.cyl(n, 0.62, 0.75, 0.35, Vector3(0, 0.175, 0), stone, 10)
	for k in 3:   # 쇠 다리
		var a: float = k * TAU / 3.0
		_rod(n, Vector3(cos(a) * 0.5, 0.35, sin(a) * 0.5), Vector3(cos(a) * 0.32, 1.0, sin(a) * 0.32), 0.05, iron, 6)
	VillageBuilder.cyl(n, 0.72, 0.36, 0.42, Vector3(0, 1.15, 0), iron, 14)   # 그릇
	_torus(n, 0.68, 0.76, Vector3(0, 1.36, 0), iron)
	for k in 8:   # 그릇 가장자리 가시
		var a: float = k * TAU / 8.0
		_cone(n, 0.04, 0.22, Vector3(cos(a) * 0.73, 1.47, sin(a) * 0.73), iron, 5)
	VillageBuilder.cyl(n, 0.62, 0.62, 0.06, Vector3(0, 1.33, 0), VillageBuilder.glow(Color(0.9, 0.25, 0.05), 2.5), 14)   # 숯
	var flame := _sub(n, "Flame", Vector3(0, 1.36, 0))
	var f1 := VillageBuilder.glow(FIRE, 4.0)
	var f2 := VillageBuilder.glow(Color(1.0, 0.82, 0.4), 5.0)
	_cone(flame, 0.42, 0.9, Vector3(0, 0.45, 0), f1, 7)
	for k in 5:
		var a: float = k * TAU / 5.0 + 0.3
		_cone(flame, 0.16, 0.55 + 0.1 * (k % 2), Vector3(cos(a) * 0.32, 0.28, sin(a) * 0.32), f1, 5)
	_cone(flame, 0.2, 0.6, Vector3(0, 0.3, 0), f2, 6)
	_light(n, Vector3(0, 2.0, 0), FIRE, 2.2, 6.0)


## 가시 함정: 땅에 박힌 나무 틀과 쇠 가시("Armed"), 숨으면 흙 덮개("Cover")만.
static func _spikes(n: Node3D) -> void:
	var wood := VillageBuilder.timber()
	var iron := _iron()
	for k in 4:   # 낮은 틀
		var a: float = k * PI * 0.5
		VillageBuilder.box(n, Vector3(1.7, 0.08, 0.14), Vector3(cos(a) * 0.8, 0.04, sin(a) * 0.8), wood, Vector3(0, a + PI * 0.5, 0))
	var armed := _sub(n, "Armed")
	VillageBuilder.box(armed, Vector3(1.5, 0.04, 1.5), Vector3(0, 0.02, 0), VillageBuilder.plain(Color(0.12, 0.09, 0.07)))
	for ix in 5:
		for iz in 5:
			var p := Vector3(-0.6 + ix * 0.3, 0.0, -0.6 + iz * 0.3)
			var hh: float = 0.42 + 0.12 * float((ix * 3 + iz * 7) % 3)
			_cone(armed, 0.05, hh, p + Vector3(0, hh * 0.5, 0), iron, 5)
	var cover := _sub(n, "Cover")
	VillageBuilder.box(cover, Vector3(1.5, 0.03, 1.5), Vector3(0, 0.02, 0), VillageBuilder.dirt())
	for k in 6:   # 덮은 지푸라기 몇 가닥
		var a: float = k * 1.1
		VillageBuilder.box(cover, Vector3(0.5, 0.015, 0.03), Vector3(cos(a) * 0.35, 0.045, sin(a) * 0.4), _rope(), Vector3(0, a, 0))
	set_shown(n, true)


## 목책: 길이 4m(2칸), 끝을 깎은 통나무 줄과 가로대, 뒤 버팀목.
static func _palisade(n: Node3D) -> void:
	var bark := VillageBuilder.bark()
	var wood := VillageBuilder.timber()
	var count: int = 11
	for k in count:
		var x: float = -1.9 + k * 3.8 / float(count - 1)
		var hh: float = 2.0 + 0.18 * float((k * 5) % 3)
		VillageBuilder.cyl(n, 0.16, 0.17, hh, Vector3(x, hh * 0.5, 0), bark, 7)
		_cone(n, 0.16, 0.42, Vector3(x, hh + 0.21, 0), wood, 7)
	for y in [0.55, 1.55]:
		VillageBuilder.box(n, Vector3(4.1, 0.14, 0.1), Vector3(0, y, 0.2), wood)
	for x in [-1.3, 1.3]:   # 버팀목(뒤 +Z)
		_rod(n, Vector3(x, 0.0, 1.0), Vector3(x, 1.5, 0.2), 0.07, wood, 6)
	var iron := _iron()
	for x in [-1.3, 0.0, 1.3]:
		VillageBuilder.box(n, Vector3(0.08, 0.06, 0.12), Vector3(x, 1.55, 0.27), iron)


## 수동 칼 터렛: 쇠테 두른 나무 기둥, 옆에 크랭크 손잡이, 위에 네 날 쇠 칼바퀴("Blade", 저절로 돈다).
static func _manual_blade(n: Node3D) -> void:
	var wood := VillageBuilder.timber()
	var iron := _iron()
	VillageBuilder.box(n, Vector3(1.3, 0.25, 1.3), Vector3(0, 0.125, 0), wood)
	VillageBuilder.cyl(n, 0.28, 0.34, 1.0, Vector3(0, 0.75, 0), VillageBuilder.bark(), 10)
	for y in [0.4, 1.05]:
		VillageBuilder.cyl(n, 0.36, 0.36, 0.07, Vector3(0, y, 0), iron, 12)
	# 크랭크: 옆 톱니바퀴 + 굽은 손잡이
	var crank := _sub(n, "Crank", Vector3(0.38, 0.8, 0))
	var gear := VillageBuilder.cyl(crank, 0.22, 0.22, 0.06, Vector3(0.04, 0, 0), iron, 12)
	gear.rotation.z = PI * 0.5
	for k in 8:
		var a: float = k * TAU / 8.0
		VillageBuilder.box(crank, Vector3(0.06, 0.08, 0.08), Vector3(0.04, cos(a) * 0.25, sin(a) * 0.25), iron, Vector3(a, 0, 0))
	_rod(crank, Vector3(0.07, 0, 0), Vector3(0.22, 0, 0), 0.03, iron, 6)
	_rod(crank, Vector3(0.22, 0, 0), Vector3(0.22, -0.28, 0), 0.025, iron, 6)
	_rod(crank, Vector3(0.22, -0.28, 0), Vector3(0.4, -0.28, 0), 0.035, wood, 6)
	# 칼바퀴
	var blade := _sub(n, "Blade", Vector3(0, 1.3, 0))
	VillageBuilder.cyl(blade, 0.22, 0.22, 0.14, Vector3.ZERO, iron, 10)
	VillageBuilder.cyl(blade, 0.08, 0.08, 0.3, Vector3(0, 0.12, 0), iron, 8)
	var edge := VillageBuilder.plain(Color(0.55, 0.55, 0.56), 0.22, 0.95)
	for k in 4:
		var a: float = k * TAU / 4.0
		var arm := _sub(blade, "Arm%d" % k)
		arm.rotation.y = a
		VillageBuilder.box(arm, Vector3(0.95, 0.05, 0.08), Vector3(0.65, 0, 0), iron)   # 팔
		VillageBuilder.box(arm, Vector3(0.75, 0.025, 0.2), Vector3(0.82, 0, -0.1), edge, Vector3(0, 0.12, 0))   # 날
	_rod(n, Vector3(0, 1.6, 0), Vector3(0, 1.75, 0), 0.04, iron, 6)


# ================================================================ 과거: 돌·청동·룬 빛

## 룬 돌기둥: 계단 받침 위 깎은 돌기둥, 네 면의 룬 줄, 위에 떠 있는 수정("Head").
static func _rune_pillar(n: Node3D) -> void:
	var stone := VillageBuilder.wall_stone()
	var rune := VillageBuilder.glow(RUNE_BLUE, 3.5)
	VillageBuilder.box(n, Vector3(1.6, 0.25, 1.6), Vector3(0, 0.125, 0), stone)
	VillageBuilder.box(n, Vector3(1.2, 0.25, 1.2), Vector3(0, 0.375, 0), stone)
	var pillar := VillageBuilder.cyl(n, 0.3, 0.44, 2.4, Vector3(0, 1.7, 0), stone, 4)
	pillar.rotation.y = PI * 0.25
	for k in 4:   # 룬 줄: 면마다 끊긴 빛 조각
		var a: float = k * PI * 0.5
		var out := Vector3(sin(a), 0, cos(a))
		for j in 5:
			var y: float = 0.85 + j * 0.42
			var r: float = lerpf(0.44, 0.3, (y - 0.5) / 2.4) * 0.72 + 0.012
			var w: float = 0.08 + 0.06 * float((j + k) % 2)
			VillageBuilder.box(n, Vector3(w, 0.2, 0.02), out * r + Vector3(0, y, 0), rune, Vector3(0, a, 0.3 * float(j % 2) - 0.15))
	VillageBuilder.box(n, Vector3(0.5, 0.1, 0.5), Vector3(0, 2.95, 0), stone)
	var head := _sub(n, "Head", Vector3(0, 3.45, 0))
	var crystal := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.24
	sm.height = 0.8
	sm.radial_segments = 4
	sm.rings = 2
	crystal.mesh = sm
	crystal.material_override = VillageBuilder.glow(Color(0.5, 0.8, 1.0), 1.6)
	head.add_child(crystal)
	_torus(head, 0.36, 0.4, Vector3.ZERO, _bronze()).rotation.x = PI * 0.5
	_light(n, Vector3(0, 3.4, 0), RUNE_BLUE, 1.6, 5.0)


## 용숨 화구: 돌 받침 위 앞(-Z)으로 내민 돌 용머리. 길게 뻗은 주둥이, 벌린 아래턱 속 불, 불빛 눈, 뒤로 휜 뿔, 목 비늘.
static func _dragon_maw(n: Node3D) -> void:
	var stone := VillageBuilder.wall_stone()
	var dark := VillageBuilder.plain(Color(0.17, 0.16, 0.15), 0.85)
	var tooth := VillageBuilder.plain(Color(0.72, 0.68, 0.58), 0.6)
	var fire := VillageBuilder.glow(FIRE, 4.5)
	VillageBuilder.cyl(n, 0.75, 0.85, 0.3, Vector3(0, 0.15, 0), stone, 8)
	# 굽은 목: 받침에서 앞으로 숙이며 올라오는 마디
	var neck: Array[Vector3] = [Vector3(0, 0.3, 0.35), Vector3(0, 0.85, 0.3), Vector3(0, 1.3, 0.05), Vector3(0, 1.5, -0.3)]
	for j in 3:
		_rod(n, neck[j], neck[j + 1], 0.36 - j * 0.04, stone, 8, 0.32 - j * 0.04)
		VillageBuilder.ball(n, 0.34 - j * 0.04, neck[j + 1], stone)
		_cone(n, 0.09, 0.32, neck[j] + Vector3(0, 0.25, 0.3), dark, 5).rotation.x = 0.9   # 등 가시
	var head := _sub(n, "Head", Vector3(0, 1.55, -0.45))
	head.rotation.x = 0.12
	head.scale = Vector3.ONE * 1.35
	VillageBuilder.box(head, Vector3(0.62, 0.42, 0.55), Vector3(0, 0.06, 0.0), stone)   # 머리뼈
	var snout := _rod(head, Vector3(0, 0.1, -0.2), Vector3(0, 0.08, -0.95), 0.26, stone, 6, 0.15)   # 윗주둥이(앞으로 가늘어진다)
	snout.scale = Vector3(1.0, 1.0, 0.75)
	VillageBuilder.box(head, Vector3(0.5, 0.1, 0.12), Vector3(0, 0.22, -0.2), dark)   # 눈두덩
	for sx in [-1.0, 1.0]:
		VillageBuilder.ball(head, 0.035, Vector3(sx * 0.12, 0.2, -0.88), dark)   # 콧구멍
		VillageBuilder.box(head, Vector3(0.12, 0.06, 0.05), Vector3(sx * 0.24, 0.16, -0.24), fire)   # 눈
		var horn: Array[Vector3] = [Vector3(sx * 0.22, 0.24, 0.18), Vector3(sx * 0.32, 0.5, 0.45), Vector3(sx * 0.36, 0.62, 0.85)]
		_rod(head, horn[0], horn[1], 0.08, dark, 6, 0.06)
		_rod(head, horn[1], horn[2], 0.06, dark, 6, 0.0)
		_cone(head, 0.05, 0.3, Vector3(sx * 0.36, 0.0, 0.15), dark, 5).rotation = Vector3(PI * 0.5, 0, sx * 0.5)   # 볼 가시
		for k in 3:   # 윗니
			_cone(head, 0.025, 0.1, Vector3(sx * 0.14, -0.03, -0.5 - k * 0.14), tooth, 4).rotation.x = PI
	var jaw := _sub(head, "Jaw", Vector3(0, -0.12, 0.1))
	jaw.rotation.x = 0.42   # 벌린 아래턱
	VillageBuilder.box(jaw, Vector3(0.4, 0.1, 0.78), Vector3(0, -0.02, -0.42), dark)
	for sx in [-1.0, 1.0]:
		for k in 2:
			_cone(jaw, 0.022, 0.09, Vector3(sx * 0.13, 0.07, -0.55 - k * 0.14), tooth, 4)
	VillageBuilder.box(head, Vector3(0.32, 0.16, 0.7), Vector3(0, -0.06, -0.42), fire, Vector3(0.2, 0, 0))   # 입속 불
	_light(n, Vector3(0, 1.4, -1.3), FIRE, 1.8, 5.0)


## 거인 뼈 울타리: 길이 4m. 땅에 누운 거인 등뼈에서 갈비뼈가 한쪽(+X)으로 휘어 솟고, 끝에 큰 머리뼈.
static func _bone_fence(n: Node3D) -> void:
	var bone := _bone()
	var old := VillageBuilder.noise_mat("turret_bone_old", Color(0.36, 0.33, 0.27), Color(0.6, 0.56, 0.46), 1.0, 0.2, 0.8)
	var dark := VillageBuilder.plain(Color(0.24, 0.17, 0.12), 0.9)
	_rod(n, Vector3(-2.1, 0.22, 0.1), Vector3(2.0, 0.22, 0.1), 0.17, old, 8)   # 등뼈 줄기
	for k in 7:   # 등뼈 마디
		var x: float = -1.95 + k * 0.62
		VillageBuilder.cyl(n, 0.26, 0.26, 0.16, Vector3(x, 0.22, 0.1), bone, 8).rotation.z = PI * 0.5
		_cone(n, 0.08, 0.32, Vector3(x, 0.5, 0.18), old, 5).rotation.x = 0.3
	for k in 6:   # 갈비뼈: 마디 넷으로 +X 쪽으로 활처럼 휜다
		var x: float = -1.85 + k * 0.72
		var hh: float = 2.1 + 0.35 * float(k % 2) + 0.15 * float(k % 3)
		var pts: Array[Vector3] = []
		for j in 5:
			var t: float = j / 4.0
			pts.append(Vector3(x + sin(t * PI * 0.62) * 0.75, 0.2 + t * hh, 0.05 - sin(t * PI) * 0.12))
		for j in 4:
			_rod(n, pts[j], pts[j + 1], 0.13 - j * 0.025, bone, 7, 0.12 - j * 0.03 if j < 3 else 0.01)
			if j > 0:
				VillageBuilder.ball(n, 0.13 - j * 0.025, pts[j], bone)
	for y in [0.8, 1.5]:   # 엮은 가죽끈
		_rod(n, Vector3(-1.9, y, 0.0), Vector3(1.85, y, 0.0), 0.022, dark, 5)
	var skull := _sub(n, "Skull", Vector3(-2.3, 0.0, 0.1))   # 등뼈 끝의 큰 머리뼈
	VillageBuilder.ball(skull, 0.42, Vector3(0, 0.36, 0), bone, Vector3(1.0, 0.85, 1.15))
	VillageBuilder.box(skull, Vector3(0.36, 0.2, 0.4), Vector3(0, 0.18, -0.42), old)
	for sx in [-1.0, 1.0]:
		VillageBuilder.ball(skull, 0.1, Vector3(sx * 0.17, 0.45, -0.36), VillageBuilder.plain(Color(0.04, 0.03, 0.02)))
		_cone(skull, 0.07, 0.5, Vector3(sx * 0.38, 0.7, 0.05), old, 6).rotation.z = -sx * 0.6


## 청동 칼 바퀴: 돌 받침과 청동 굴대, 위에 휜 날이 달린 청동 바퀴("Blade")와 룬 빛 바퀴통.
static func _bronze_wheel(n: Node3D) -> void:
	var stone := VillageBuilder.wall_stone()
	var bronze := _bronze()
	var rune := VillageBuilder.glow(RUNE_BLUE, 3.0)
	VillageBuilder.cyl(n, 0.7, 0.85, 0.4, Vector3(0, 0.2, 0), stone, 8)
	VillageBuilder.cyl(n, 0.5, 0.62, 0.3, Vector3(0, 0.55, 0), stone, 8)
	VillageBuilder.cyl(n, 0.14, 0.18, 0.75, Vector3(0, 1.05, 0), bronze, 10)
	for k in 8:   # 받침 룬
		var a: float = k * TAU / 8.0
		VillageBuilder.box(n, Vector3(0.12, 0.2, 0.02), Vector3(sin(a) * 0.79, 0.22, cos(a) * 0.79), rune, Vector3(0, a, 0))
	var blade := _sub(n, "Blade", Vector3(0, 1.35, 0))
	_torus(blade, 0.95, 1.08, Vector3.ZERO, bronze, 32)
	VillageBuilder.cyl(blade, 0.26, 0.26, 0.16, Vector3.ZERO, bronze, 12)
	VillageBuilder.cyl(blade, 0.16, 0.16, 0.18, Vector3.ZERO, rune, 12)
	var edge := VillageBuilder.plain(Color(0.78, 0.55, 0.25), 0.2, 0.95)
	for k in 6:
		var a: float = k * TAU / 6.0
		var arm := _sub(blade, "Spoke%d" % k)
		arm.rotation.y = a
		VillageBuilder.box(arm, Vector3(0.78, 0.05, 0.06), Vector3(0.6, 0, 0), bronze)   # 바퀴살
		# 바퀴 밖으로 휜 낫 날(세 조각으로 굽힌다)
		for j in 3:
			VillageBuilder.box(arm, Vector3(0.24, 0.025, 0.1 - j * 0.025), Vector3(1.12 + j * 0.16, 0, -0.05 - j * j * 0.07), edge, Vector3(0, 0.25 + j * 0.35, 0))


# ================================================================ 미래: 검은 금속·네온

## 레일 포탑: 육각 받침 위 도는 머리("Head")에 긴 두 줄 레일과 그 사이 청록 빛, 뒤의 축전기.
static func _rail_turret(n: Node3D) -> void:
	var black := _black()
	var dark := _dark()
	var cyan := VillageBuilder.glow(NEON_CYAN, 4.0)
	VillageBuilder.cyl(n, 0.85, 0.95, 0.35, Vector3(0, 0.175, 0), dark, 6)
	_torus(n, 0.83, 0.88, Vector3(0, 0.36, 0), cyan, 6).scale = Vector3(1, 0.4, 1)
	VillageBuilder.cyl(n, 0.4, 0.55, 0.65, Vector3(0, 0.67, 0), black, 6)
	var head := _sub(n, "Head", Vector3(0, 1.1, 0))
	VillageBuilder.box(head, Vector3(0.85, 0.5, 0.95), Vector3(0, 0.1, 0.1), black)
	VillageBuilder.box(head, Vector3(0.6, 0.42, 0.5), Vector3(0, 0.12, 0.75), dark)   # 축전기
	for k in 3:
		VillageBuilder.box(head, Vector3(0.62, 0.04, 0.06), Vector3(0, 0.0 + k * 0.12, 1.01), cyan)
	for sx in [-1.0, 1.0]:   # 레일 둘
		VillageBuilder.box(head, Vector3(0.1, 0.16, 2.0), Vector3(sx * 0.14, 0.15, -0.95), black)
		VillageBuilder.box(head, Vector3(0.02, 0.05, 1.9), Vector3(sx * 0.085, 0.15, -0.95), cyan)
	for k in 3:   # 레일 고리
		VillageBuilder.box(head, Vector3(0.44, 0.28, 0.07), Vector3(0, 0.15, -0.35 - k * 0.6), dark)
	VillageBuilder.box(head, Vector3(0.18, 0.06, 0.16), Vector3(0.3, 0.38, 0.0), VillageBuilder.glow(NEON_PINK, 3.0))   # 겨눔 눈
	_light(n, Vector3(0, 1.3, -1.2), NEON_CYAN, 0.9, 3.5)


## 전류 코일: 검은 받침에 구리 감은 기둥, 위에 빛나는 고리(자홍·청록).
static func _tesla_coil(n: Node3D) -> void:
	var black := _black()
	var copper := VillageBuilder.plain(Color(0.6, 0.3, 0.16), 0.3, 0.9)
	var cyan := VillageBuilder.glow(NEON_CYAN, 3.5)
	var pink := VillageBuilder.glow(NEON_PINK, 4.0)
	VillageBuilder.cyl(n, 0.75, 0.85, 0.3, Vector3(0, 0.15, 0), black, 8)
	for k in 4:   # 받침 버팀
		var a: float = k * PI * 0.5 + PI * 0.25
		VillageBuilder.box(n, Vector3(0.18, 0.5, 0.5), Vector3(cos(a) * 0.55, 0.4, sin(a) * 0.55), black, Vector3(0, -a, 0))
		VillageBuilder.box(n, Vector3(0.03, 0.3, 0.03), Vector3(cos(a) * 0.65, 0.45, sin(a) * 0.65), cyan)
	VillageBuilder.cyl(n, 0.24, 0.3, 1.9, Vector3(0, 1.25, 0), black, 10)
	for k in 12:   # 감은 구리
		VillageBuilder.cyl(n, 0.3, 0.3, 0.07, Vector3(0, 0.65 + k * 0.12, 0), copper, 12)
	_torus(n, 0.32, 0.7, Vector3(0, 2.35, 0), black, 24).scale = Vector3(1, 0.7, 1)
	_torus(n, 0.62, 0.68, Vector3(0, 2.35, 0), pink, 24)
	VillageBuilder.ball(n, 0.22, Vector3(0, 2.6, 0), cyan)
	_light(n, Vector3(0, 2.5, 0), NEON_PINK, 1.6, 5.0)


## 압력 지뢰: 땅에 묻힌 낮은 검은 원판, 가운데 자홍 빛("Armed"). 숨으면 흙 자국("Cover")만.
static func _mine(n: Node3D) -> void:
	var armed := _sub(n, "Armed")
	VillageBuilder.cyl(armed, 0.55, 0.65, 0.16, Vector3(0, 0.08, 0), _black(), 16)
	VillageBuilder.cyl(armed, 0.34, 0.4, 0.06, Vector3(0, 0.19, 0), _dark(), 16)
	_torus(armed, 0.44, 0.49, Vector3(0, 0.165, 0), VillageBuilder.glow(NEON_PINK, 4.0), 24).scale = Vector3(1, 0.4, 1)
	VillageBuilder.cyl(armed, 0.1, 0.12, 0.06, Vector3(0, 0.23, 0), VillageBuilder.glow(NEON_PINK, 6.0), 10)
	for k in 6:   # 둘레 핀
		var a: float = k * TAU / 6.0
		VillageBuilder.box(armed, Vector3(0.08, 0.05, 0.16), Vector3(sin(a) * 0.62, 0.08, cos(a) * 0.62), VillageBuilder.glow(NEON_CYAN, 2.0), Vector3(0, a, 0))
	_light(armed, Vector3(0, 0.4, 0), NEON_PINK, 0.8, 2.0)
	var cover := _sub(n, "Cover")
	VillageBuilder.cyl(cover, 0.6, 0.66, 0.03, Vector3(0, 0.015, 0), VillageBuilder.dirt(), 14)
	set_shown(n, true)


## 레이저 장벽: 4m 사이 검은 기둥 둘과 그 사이 자홍 빛살 넷("Beams").
static func _laser_wall(n: Node3D) -> void:
	var black := _black()
	var cyan := VillageBuilder.glow(NEON_CYAN, 3.5)
	for sx in [-1.0, 1.0]:
		var p := _sub(n, "Post", Vector3(sx * 2.0, 0, 0))
		VillageBuilder.box(p, Vector3(0.6, 0.2, 0.6), Vector3(0, 0.1, 0), _dark())
		VillageBuilder.box(p, Vector3(0.32, 2.2, 0.32), Vector3(0, 1.2, 0), black)
		VillageBuilder.box(p, Vector3(0.36, 0.08, 0.36), Vector3(0, 2.34, 0), cyan)
		VillageBuilder.box(p, Vector3(0.04, 1.9, 0.34), Vector3(-sx * 0.16, 1.2, 0), cyan)
		for k in 4:
			VillageBuilder.box(p, Vector3(0.12, 0.1, 0.12), Vector3(-sx * 0.2, 0.45 + k * 0.5, 0), VillageBuilder.glow(NEON_PINK, 5.0))
	var beams := _sub(n, "Beams")
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(1.0, 0.2, 0.7, 0.9)
	m.emission_enabled = true
	m.emission = NEON_PINK
	m.emission_energy_multiplier = 3.0
	for k in 4:
		var b := VillageBuilder.box(beams, Vector3(3.6, 0.035, 0.035), Vector3(0, 0.45 + k * 0.5, 0), m)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var g := VillageBuilder.box(beams, Vector3(3.6, 0.14, 0.01), Vector3(0, 0.45 + k * 0.5, 0), _haze(NEON_PINK, 0.18))
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light(n, Vector3(0, 1.2, -0.3), NEON_PINK, 1.0, 4.0)


## 사이버 칼 터렛: 육각 받침에 네온 줄, 가운데 기둥, 위에 검은 날에 청록 날빛이 선 두 날 칼("Blade").
static func _cyber_blade(n: Node3D) -> void:
	var black := _black()
	var dark := _dark()
	var cyan := VillageBuilder.glow(NEON_CYAN, 4.5)
	VillageBuilder.cyl(n, 0.75, 0.9, 0.3, Vector3(0, 0.15, 0), dark, 6)
	for k in 6:
		var a: float = k * TAU / 6.0 + TAU / 12.0
		VillageBuilder.box(n, Vector3(0.5, 0.03, 0.03), Vector3(sin(a) * 0.78, 0.31, cos(a) * 0.78), cyan, Vector3(0, a + PI * 0.5, 0))
	VillageBuilder.cyl(n, 0.2, 0.3, 0.9, Vector3(0, 0.75, 0), black, 6)
	VillageBuilder.box(n, Vector3(0.06, 0.7, 0.03), Vector3(0, 0.75, -0.25), VillageBuilder.glow(NEON_PINK, 3.5))
	var blade := _sub(n, "Blade", Vector3(0, 1.3, 0))
	VillageBuilder.cyl(blade, 0.3, 0.3, 0.16, Vector3.ZERO, black, 16)
	_torus(blade, 0.22, 0.27, Vector3(0, 0.09, 0), cyan, 20).scale = Vector3(1, 0.4, 1)
	var steel := VillageBuilder.plain(Color(0.08, 0.085, 0.1), 0.15, 0.95)
	for k in 2:   # 카타나처럼 휜 두 날(검은 날, 앞 날에 청록 빛)
		var arm := _sub(blade, "Edge%d" % k)
		arm.rotation.y = k * PI
		VillageBuilder.box(arm, Vector3(0.14, 0.1, 0.34), Vector3(0.36, 0, 0), dark)   # 날밑
		VillageBuilder.box(arm, Vector3(0.12, 0.13, 0.36), Vector3(0.36, 0, 0), VillageBuilder.glow(NEON_PINK, 2.5)).scale = Vector3(0.3, 1.0, 1.02)
		for j in 5:
			var x: float = 0.6 + j * 0.3
			var z: float = -j * j * 0.022
			var yaw: float = j * 0.07
			VillageBuilder.box(arm, Vector3(0.32, 0.04, 0.2 - j * 0.015), Vector3(x, 0, z), steel, Vector3(0, yaw, 0))
			VillageBuilder.box(arm, Vector3(0.32, 0.05, 0.035), Vector3(x, 0, z - 0.11 + j * 0.008), cyan, Vector3(0, yaw, 0))
		_cone(arm, 0.08, 0.3, Vector3(2.15, 0, -0.62), steel, 4).rotation = Vector3(0, 0.4, -PI * 0.5)
	_light(n, Vector3(0, 1.5, 0), NEON_CYAN, 1.0, 4.0)


static func _haze(c: Color, a: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(c.r, c.g, c.b, a)
	return m
