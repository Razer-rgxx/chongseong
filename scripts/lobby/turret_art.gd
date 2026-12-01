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
# 네온 시가 느낌: 무광 검은 장갑판(모서리를 깎은 판, 이음선, 볼트·환기구·케이블), 가늘고 선명한 청록(주)·자홍(보조) 네온 줄,
# 반투명 홀로그램 고리(코드 셰이더 _holo), 육각·팔각 받침에 경고 줄무늬. 점광원은 터렛마다 하나(웹판은 없음).

static var _fut_cache: Dictionary = {}


## 무광 검은 장갑(살짝 금속).
static func _armor() -> StandardMaterial3D:
	return VillageBuilder.plain(Color(0.075, 0.08, 0.092), 0.52, 0.6)


## 짙은 총쇠빛(움직이는 부품·덧판).
static func _gun() -> StandardMaterial3D:
	return VillageBuilder.plain(Color(0.15, 0.16, 0.18), 0.38, 0.85)


## 패널 이음선·환기구 틈.
static func _seam() -> StandardMaterial3D:
	return VillageBuilder.plain(Color(0.012, 0.012, 0.016), 0.95)


## 칼날 쇠(앞뒤 다 그린다).
static func _steel() -> StandardMaterial3D:
	if not _fut_cache.has("steel"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.2, 0.21, 0.24)
		m.roughness = 0.16
		m.metallic = 0.95
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_fut_cache["steel"] = m
	return _fut_cache["steel"]


static func _neon(c: Color, e: float = 6.0) -> StandardMaterial3D:
	var key: String = "neon|%s|%s" % [c, e]
	if not _fut_cache.has(key):
		var m := VillageBuilder.glow(c, e).duplicate() as StandardMaterial3D
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_fut_cache[key] = m
	return _fut_cache[key]


## 경고 줄무늬(노랑·검정 빗금, 코드로 만든 그림).
static func _hazard() -> StandardMaterial3D:
	if not _fut_cache.has("hazard"):
		var img := Image.create(64, 16, false, Image.FORMAT_RGB8)
		for x in 64:
			for y in 16:
				var on: bool = int((x + y) / 8.0) % 2 == 0
				img.set_pixel(x, y, Color(0.62, 0.45, 0.06) if on else Color(0.035, 0.035, 0.04))
		img.generate_mipmaps()
		var m := StandardMaterial3D.new()
		m.albedo_texture = ImageTexture.create_from_image(img)
		m.roughness = 0.7
		m.uv1_scale = Vector3(9.0, 3.0, 1.0)
		_fut_cache["hazard"] = m
	return _fut_cache["hazard"]


const _HOLO_CODE := """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 tint : source_color = vec3(0.15, 0.95, 1.0);
uniform float alpha = 0.5;
uniform float spin = 0.0;
uniform float lines = 12.0;
uniform float dashes = 0.0;
uniform float wobble = 0.0;
varying vec3 lp;
void vertex() {
	float a = TIME * spin;
	mat2 r = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a)));
	VERTEX.xz = r * VERTEX.xz;
	VERTEX.y += sin(VERTEX.x * 3.0 + TIME * 6.0) * wobble;
	lp = VERTEX;
}
void fragment() {
	float scan = 0.6 + 0.4 * sin((lp.y + lp.x * 0.15) * lines * 6.2832 - TIME * 4.0);
	float flick = 0.86 + 0.14 * sin(TIME * 23.0 + lp.x * 5.0);
	float dash = 1.0;
	if (dashes > 0.0) {
		dash = step(0.3, fract(atan(lp.z, lp.x) * dashes / 6.2832));
	}
	float rim = 0.6 + 0.8 * pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
	ALBEDO = tint * alpha * scan * flick * dash * rim;
}
"""

const _BLINK_CODE := """shader_type spatial;
render_mode unshaded;
uniform vec3 tint : source_color = vec3(1.0, 0.18, 0.72);
uniform float rate = 1.3;
uniform float energy = 4.0;
void fragment() {
	float t = fract(TIME * rate);
	float b = 0.18 + 0.82 * (step(t, 0.12) + step(0.3, t) * step(t, 0.42));
	ALBEDO = tint * energy * b;
}
"""


static func _shader(key: String, code: String) -> Shader:
	if not _fut_cache.has(key):
		var s := Shader.new()
		s.code = code
		_fut_cache[key] = s
	return _fut_cache[key]


## 홀로그램 재질: 더하는 빛, 흐르는 주사선, spin(라디안/초)으로 제자리 회전, dashes > 0이면 고리를 끊어 그린다, wobble은 일렁임(m).
static func _holo(c: Color, alpha: float, spin: float = 0.0, dashes: float = 0.0, lines: float = 12.0, wobble: float = 0.0) -> ShaderMaterial:
	var key: String = "holo|%s|%s|%s|%s|%s|%s" % [c, alpha, spin, dashes, lines, wobble]
	if not _fut_cache.has(key):
		var m := ShaderMaterial.new()
		m.shader = _shader("holo_code", _HOLO_CODE)
		m.set_shader_parameter("tint", c)
		m.set_shader_parameter("alpha", alpha)
		m.set_shader_parameter("spin", spin)
		m.set_shader_parameter("dashes", dashes)
		m.set_shader_parameter("lines", lines)
		m.set_shader_parameter("wobble", wobble)
		_fut_cache[key] = m
	return _fut_cache[key]


## 깜빡이는 눈(두 번 깜빡이고 쉰다).
static func _blink(c: Color, rate: float = 1.3) -> ShaderMaterial:
	var key: String = "blink|%s|%s" % [c, rate]
	if not _fut_cache.has(key):
		var m := ShaderMaterial.new()
		m.shader = _shader("blink_code", _BLINK_CODE)
		m.set_shader_parameter("tint", c)
		m.set_shader_parameter("rate", rate)
		_fut_cache[key] = m
	return _fut_cache[key]


## 삼각형 하나: 바깥(out) 쪽을 앞면으로 둔다(Godot 앞면은 시계 방향).
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, out: Vector3) -> void:
	var cr: Vector3 = (b - a).cross(c - a)
	if cr.length_squared() < 1e-12:
		return
	var nrm: Vector3 = cr.normalized()
	if nrm.dot(out) < 0.0:
		nrm = -nrm
	if cr.dot(nrm) > 0.0:
		var t: Vector3 = b
		b = c
		c = t
	for v in [a, b, c]:
		st.set_normal(nrm)
		st.add_vertex(v)


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3) -> void:
	_tri(st, a, b, c, out)
	_tri(st, a, c, d, out)


## 모서리 열둘을 bv만큼 깎은 상자(면 6 + 깎은 모 12 + 귀 8), 납작 음영.
static func _chamfer_mesh(size: Vector3, bv: float) -> ArrayMesh:
	var key: String = "ch|%s|%s" % [size, bv]
	if _fut_cache.has(key):
		return _fut_cache[key]
	var h: Vector3 = size * 0.5
	var b: float = minf(bv, minf(h.x, minf(h.y, h.z)) * 0.8)
	var i_: Vector3 = h - Vector3.ONE * b
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ax in 3:   # 면
		var u: int = (ax + 1) % 3
		var w: int = (ax + 2) % 3
		for s in [-1.0, 1.0]:
			var pts: Array[Vector3] = []
			for corner in [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]]:
				var p := Vector3.ZERO
				p[ax] = s * h[ax]
				p[u] = corner[0] * i_[u]
				p[w] = corner[1] * i_[w]
				pts.append(p)
			var o := Vector3.ZERO
			o[ax] = s
			_quad(st, pts[0], pts[1], pts[2], pts[3], o)
	for k in 3:   # 깎은 모: 축 k를 따라 가는 모서리
		var a1: int = (k + 1) % 3
		var a2: int = (k + 2) % 3
		for s1 in [-1.0, 1.0]:
			for s2 in [-1.0, 1.0]:
				var pts: Array[Vector3] = []
				for e in [-1.0, 1.0]:
					var p := Vector3.ZERO
					p[k] = e * i_[k]
					p[a1] = s1 * h[a1]
					p[a2] = s2 * i_[a2]
					var q := p
					q[a1] = s1 * i_[a1]
					q[a2] = s2 * h[a2]
					pts.append(p)
					pts.append(q)
				var o := Vector3.ZERO
				o[a1] = s1
				o[a2] = s2
				_quad(st, pts[0], pts[2], pts[3], pts[1], o)
	for sx in [-1.0, 1.0]:   # 귀
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var a := Vector3(sx * h.x, sy * i_.y, sz * i_.z)
				var bb := Vector3(sx * i_.x, sy * h.y, sz * i_.z)
				var c := Vector3(sx * i_.x, sy * i_.y, sz * h.z)
				_tri(st, a, bb, c, Vector3(sx, sy, sz))
	var mesh: ArrayMesh = st.commit()
	_fut_cache[key] = mesh
	return mesh


## 모서리를 깎은 장갑판.
static func _cbox(p: Node3D, size: Vector3, at: Vector3, m: Material, rot: Vector3 = Vector3.ZERO, bv: float = 0.04) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _chamfer_mesh(size, bv)
	mi.material_override = m
	mi.position = at
	mi.rotation = rot
	p.add_child(mi)
	return mi


## 가는 빛 고리(반지름 r, 굵기 th): 원통 겉에 감긴 네온 줄.
static func _line_ring(p: Node3D, r: float, y: float, m: Material, th: float = 0.007, segs: int = 32) -> MeshInstance3D:
	var mi := _torus(p, r - th, r + th, Vector3(0, y, 0), m, segs)
	mi.scale = Vector3(1, 0.6, 1)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## 빛 재질 상자(그림자 없음).
static func _glow_box(p: Node3D, size: Vector3, at: Vector3, m: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := VillageBuilder.box(p, size, at, m, rot)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## 홀로그램 고리(납작 원환): 기본은 땅과 나란하다.
static func _holo_ring(p: Node3D, r: float, th: float, at: Vector3, m: Material) -> MeshInstance3D:
	var mi := _torus(p, r - th, r + th, at, m, 48)
	mi.scale = Vector3(1, 0.25, 1)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## 미래 받침: sides각 판(경고 줄무늬 테, 깎은 윗모, 볼트, 이음선) 위에 한 층 더, 층 둘레에 가는 청록 줄. 윗면 높이를 돌려준다.
static func _fut_base(n: Node3D, r: float, sides: int) -> float:
	var armor := _armor()
	var gun := _gun()
	var seam := _seam()
	VillageBuilder.cyl(n, r, r, 0.1, Vector3(0, 0.05, 0), armor, sides)
	VillageBuilder.cyl(n, r + 0.005, r + 0.005, 0.045, Vector3(0, 0.045, 0), _hazard(), sides)
	VillageBuilder.cyl(n, r - 0.08, r, 0.07, Vector3(0, 0.135, 0), armor, sides)   # 깎은 윗모
	var r2: float = r * 0.72
	VillageBuilder.cyl(n, r2 - 0.03, r2, 0.12, Vector3(0, 0.23, 0), gun, sides)
	VillageBuilder.cyl(n, r2 + 0.006, r2 + 0.006, 0.014, Vector3(0, 0.2, 0), _neon(NEON_CYAN, 7.0), sides).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in sides:
		var a: float = k * TAU / sides
		var rb: float = r - 0.13
		VillageBuilder.cyl(n, 0.028, 0.032, 0.03, Vector3(sin(a) * rb, 0.182, cos(a) * rb), gun, 6)   # 볼트
		var am: float = a + PI / sides
		var rm: float = (r2 + r - 0.08) * 0.5
		VillageBuilder.box(n, Vector3(0.012, 0.012, r - 0.08 - r2), Vector3(sin(am) * rm, 0.171, cos(am) * rm), seam, Vector3(0, am, 0))   # 이음선
	return 0.29


## 환기구: 깎은 판에 검은 틈 여럿. 판은 +Z를 본다(rot로 돌린다).
static func _vent(p: Node3D, at: Vector3, w: float, h: float, rot: Vector3 = Vector3.ZERO) -> void:
	var v := _sub(p, "Vent", at)
	v.rotation = rot
	_cbox(v, Vector3(w, h, 0.04), Vector3.ZERO, _gun(), Vector3.ZERO, 0.012)
	var slits: int = maxi(2, int(h / 0.045))
	for k in slits:
		VillageBuilder.box(v, Vector3(w * 0.8, 0.014, 0.01), Vector3(0, -h * 0.5 + h * (k + 0.5) / slits, 0.02), _seam())


## 휘는 케이블(점 셋을 지나는 검은 줄).
static func _cable(p: Node3D, pts: Array, r: float = 0.018) -> void:
	for k in pts.size() - 1:
		_rod(p, pts[k], pts[k + 1], r, _seam(), 6)
		if k > 0:
			VillageBuilder.ball(p, r, pts[k], _seam())


## 레일 포탑: 육각 받침, 톱니 회전대와 유압 기둥, 모서리 깎은 장갑 머리("Head"), 앞으로 길게 뻗은 두 갈래 레일(안쪽 면 청록 줄,
## 사이에 일렁이는 전류선), 레일 묶음 고리, 뒤 축전기와 환기구, 자홍 겨눔 눈, 총구 앞 조준 홀로 고리.
static func _rail_turret(n: Node3D) -> void:
	var armor := _armor()
	var gun := _gun()
	var seam := _seam()
	var cyan := _neon(NEON_CYAN, 7.0)
	var top: float = _fut_base(n, 0.9, 6)
	# 톱니 회전대
	VillageBuilder.cyl(n, 0.48, 0.54, 0.14, Vector3(0, top + 0.07, 0), gun, 20)
	for k in 14:
		var a: float = k * TAU / 14.0
		VillageBuilder.box(n, Vector3(0.07, 0.1, 0.06), Vector3(sin(a) * 0.55, top + 0.06, cos(a) * 0.55), gun, Vector3(0, a, 0))
	_line_ring(n, 0.49, top + 0.13, cyan, 0.006)
	# 목: 깎은 기둥 + 유압 둘 + 케이블
	_cbox(n, Vector3(0.4, 0.5, 0.44), Vector3(0, top + 0.39, 0.05), armor, Vector3.ZERO, 0.06)
	_glow_box(n, Vector3(0.012, 0.34, 0.012), Vector3(0, top + 0.39, -0.175), _neon(NEON_PINK, 6.0))
	for sx in [-1.0, 1.0]:
		_rod(n, Vector3(sx * 0.3, top + 0.12, 0.22), Vector3(sx * 0.27, top + 0.45, 0.12), 0.04, gun, 8)
		_rod(n, Vector3(sx * 0.27, top + 0.45, 0.12), Vector3(sx * 0.25, top + 0.72, 0.04), 0.022, VillageBuilder.plain(Color(0.6, 0.62, 0.66), 0.15, 1.0), 8)
	_cable(n, [Vector3(0.18, top + 0.1, 0.42), Vector3(0.24, top + 0.4, 0.5), Vector3(0.16, top + 0.75, 0.45)])
	var head := _sub(n, "Head", Vector3(0, top + 0.78, 0))
	# 몸통 장갑과 앞으로 기운 윗판, 바깥으로 기운 볼 장갑
	_cbox(head, Vector3(0.72, 0.38, 0.8), Vector3(0, 0.17, 0.2), armor, Vector3.ZERO, 0.07)
	_cbox(head, Vector3(0.6, 0.36, 0.14), Vector3(0, 0.16, -0.24), gun, Vector3(0.32, 0, 0), 0.04)   # 앞으로 기운 방패판
	_cbox(head, Vector3(0.34, 0.26, 0.12), Vector3(0, 0.17, -0.3), armor, Vector3.ZERO, 0.03)   # 레일 뿌리
	_cbox(head, Vector3(0.62, 0.09, 0.66), Vector3(0, 0.39, 0.02), gun, Vector3(-0.2, 0, 0), 0.03)
	VillageBuilder.box(head, Vector3(0.008, 0.006, 0.6), Vector3(0, 0.44, 0.02), seam, Vector3(-0.2, 0, 0))
	for sx in [-1.0, 1.0]:
		_cbox(head, Vector3(0.09, 0.32, 0.82), Vector3(sx * 0.405, 0.18, 0.08), armor, Vector3(0, 0, sx * 0.16), 0.03)
		_glow_box(head, Vector3(0.01, 0.012, 0.52), Vector3(sx * 0.457, 0.25, 0.04), cyan, Vector3(0, 0, sx * 0.16))   # 볼의 가는 네온
		VillageBuilder.box(head, Vector3(0.006, 0.26, 0.008), Vector3(sx * 0.452, 0.17, -0.12), seam, Vector3(0, 0, sx * 0.16))   # 이음선
		VillageBuilder.box(head, Vector3(0.006, 0.26, 0.008), Vector3(sx * 0.452, 0.17, 0.3), seam, Vector3(0, 0, sx * 0.16))
		for bz in [-0.25, 0.42]:
			VillageBuilder.cyl(head, 0.018, 0.018, 0.02, Vector3(sx * 0.46, 0.06, bz), gun, 6).rotation.z = PI * 0.5   # 볼트
	# 뒤: 축전기 둘(가로 원통, 청록 띠) + 환기구
	for k in 2:
		var cy: float = 0.08 + k * 0.17
		VillageBuilder.cyl(head, 0.075, 0.075, 0.62, Vector3(0, cy, 0.68), gun, 12).rotation.z = PI * 0.5
		for bx in [-0.2, 0.0, 0.2]:
			var ring := _torus(head, 0.074, 0.084, Vector3(bx, cy, 0.68), cyan if bx == 0.0 else armor, 16)
			ring.rotation.z = PI * 0.5
			ring.scale = Vector3(1, 0.5, 1)
	_vent(head, Vector3(0, 0.22, 0.6), 0.4, 0.16, Vector3(-0.5, 0, 0))
	# 겨눔 눈(자홍, 깜빡임)
	var eye := VillageBuilder.cyl(head, 0.055, 0.065, 0.06, Vector3(-0.2, 0.31, -0.3), gun, 12)
	eye.rotation.x = PI * 0.5
	VillageBuilder.cyl(head, 0.04, 0.04, 0.02, Vector3(-0.2, 0.31, -0.335), _blink(NEON_PINK, 0.9), 12).rotation.x = PI * 0.5
	# 두 갈래 레일
	var z0: float = -0.32
	var length: float = 2.1
	var zc: float = z0 - length * 0.5
	for sx in [-1.0, 1.0]:
		_cbox(head, Vector3(0.08, 0.17, length), Vector3(sx * 0.16, 0.17, zc), armor, Vector3.ZERO, 0.025)
		_glow_box(head, Vector3(0.006, 0.035, length * 0.96), Vector3(sx * 0.1175, 0.17, zc), cyan)   # 안쪽 면 네온
		VillageBuilder.box(head, Vector3(0.012, 0.006, length * 0.9), Vector3(sx * 0.16, 0.258, zc), seam)   # 윗면 홈
		_cbox(head, Vector3(0.06, 0.13, 0.34), Vector3(sx * 0.18, 0.17, z0 - length - 0.12), gun, Vector3(0, sx * 0.12, 0), 0.02)   # 벌어진 끝
		_glow_box(head, Vector3(0.008, 0.02, 0.2), Vector3(sx * 0.148, 0.17, z0 - length - 0.14), cyan, Vector3(0, sx * 0.12, 0))
	for k in 2:   # 레일 묶음 고리(아래만 이어 위에서 두 갈래가 보인다)
		var z: float = z0 - 0.45 - k * 0.85
		_cbox(head, Vector3(0.46, 0.05, 0.1), Vector3(0, 0.06, z), gun, Vector3.ZERO, 0.015)
		for sx in [-1.0, 1.0]:
			_cbox(head, Vector3(0.04, 0.24, 0.12), Vector3(sx * 0.215, 0.16, z), armor, Vector3.ZERO, 0.012)
			_glow_box(head, Vector3(0.006, 0.12, 0.004), Vector3(sx * 0.236, 0.17, z - 0.061), _neon(NEON_PINK, 6.0))
	# 사이 전류선(가는 심 + 일렁이는 번짐)
	_glow_box(head, Vector3(0.012, 0.012, length), Vector3(0, 0.17, zc), _holo(Color(0.75, 1.0, 1.0), 1.0, 0.0, 0.0, 6.0, 0.004))
	_glow_box(head, Vector3(0.004, 0.05, length), Vector3(0, 0.17, zc), _holo(NEON_CYAN, 0.22, 0.0, 0.0, 30.0, 0.01))
	# 조준 홀로 고리(총구 앞, 세워서 돈다)
	var sight := _holo_ring(head, 0.17, 0.008, Vector3(0, 0.17, z0 - length - 0.45), _holo(NEON_CYAN, 0.7, 1.2, 6.0))
	sight.rotation.x = PI * 0.5
	sight.scale = Vector3(1, 0.25, 1)
	_light(n, Vector3(0, top + 1.0, -1.4), NEON_CYAN, 0.9, 3.5)


## 전류 코일: 팔각 받침, 가는 기둥에 층층이 감긴 검은 코일(바깥 테마다 가는 네온), 세 줄 버팀 기둥,
## 꼭대기 원환관 위 빛나는 코어 구와 홀로 껍질·기운 고리, 둘레에 절연 원판을 단 피뢰침 셋.
static func _tesla_coil(n: Node3D) -> void:
	var armor := _armor()
	var gun := _gun()
	var cyan := _neon(NEON_CYAN, 7.0)
	var pink := _neon(NEON_PINK, 6.0)
	var top: float = _fut_base(n, 0.85, 8)
	VillageBuilder.cyl(n, 0.26, 0.3, 0.32, Vector3(0, top + 0.16, 0), armor, 8)   # 아래 함
	_line_ring(n, 0.27, top + 0.27, pink, 0.006, 8)
	for k in 4:
		_vent(n, Vector3(sin(k * PI * 0.5 + PI / 8) * 0.29, top + 0.13, cos(k * PI * 0.5 + PI / 8) * 0.29), 0.14, 0.16, Vector3(0, k * PI * 0.5 + PI / 8, 0))
	VillageBuilder.cyl(n, 0.09, 0.12, 1.95, Vector3(0, top + 1.3, 0), gun, 10)   # 기둥
	VillageBuilder.cyl(n, 0.17, 0.2, 0.06, Vector3(0, top + 0.36, 0), gun, 12)
	var coils: int = 6
	for k in coils:
		var y: float = top + 0.55 + k * 0.24
		var r: float = lerpf(0.4, 0.27, float(k) / (coils - 1))
		var c := _torus(n, r - 0.06, r, Vector3(0, y, 0), armor, 28)
		c.scale = Vector3(1, 0.75, 1)
		_line_ring(n, r + 0.002, y, cyan if k % 2 == 0 else pink, 0.005)
		VillageBuilder.cyl(n, 0.13, 0.13, 0.05, Vector3(0, y, 0), gun, 10)   # 바퀴통
		for j in 3:   # 바퀴살
			var a: float = j * TAU / 3.0 + k * 0.3
			VillageBuilder.box(n, Vector3(0.012, 0.03, r - 0.15), Vector3(sin(a) * (r * 0.5 + 0.03), y, cos(a) * (r * 0.5 + 0.03)), gun, Vector3(0, a, 0))
	for j in 3:   # 버팀 기둥 셋
		var a: float = j * TAU / 3.0 + PI / 3.0
		_rod(n, Vector3(sin(a) * 0.44, top + 0.32, cos(a) * 0.44), Vector3(sin(a) * 0.3, top + 1.85, cos(a) * 0.3), 0.022, gun, 6)
	# 꼭대기: 원환관, 받침 바늘, 코어 구, 홀로 껍질과 기운 고리
	var crown := _torus(n, 0.2, 0.46, Vector3(0, top + 2.08, 0), armor, 28)
	crown.scale = Vector3(1, 0.55, 1)
	_line_ring(n, 0.462, top + 2.08, pink, 0.006)
	VillageBuilder.cyl(n, 0.05, 0.1, 0.18, Vector3(0, top + 2.2, 0), gun, 8)
	var cy: float = top + 2.42
	VillageBuilder.ball(n, 0.15, Vector3(0, cy, 0), VillageBuilder.glow(Color(0.7, 1.0, 1.0), 8.0))
	VillageBuilder.ball(n, 0.24, Vector3(0, cy, 0), _holo(NEON_CYAN, 0.35, 0.8, 0.0, 14.0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var halo := _holo_ring(n, 0.36, 0.01, Vector3(0, cy, 0), _holo(NEON_CYAN, 0.8, 1.5, 10.0))
	halo.rotation = Vector3(0.45, 0, 0.2)
	halo.scale = Vector3(1, 0.25, 1)
	var halo2 := _holo_ring(n, 0.3, 0.008, Vector3(0, cy, 0), _holo(NEON_PINK, 0.7, -2.0, 6.0))
	halo2.rotation = Vector3(-0.5, 0, -0.35)
	# 피뢰침 셋: 절연 원판 셋 + 가는 바늘 + 빛 끝, 기둥으로 가는 케이블
	for k in 3:
		var a: float = k * TAU / 3.0
		var p := Vector3(sin(a) * 0.68, 0.17, cos(a) * 0.68)
		for j in 3:
			VillageBuilder.cyl(n, 0.055 - j * 0.008, 0.065 - j * 0.008, 0.035, p + Vector3(0, 0.03 + j * 0.05, 0), gun if j % 2 == 0 else armor, 10)
		VillageBuilder.cyl(n, 0.008, 0.018, 0.95, p + Vector3(0, 0.62, 0), gun, 6)
		VillageBuilder.ball(n, 0.03, p + Vector3(0, 1.11, 0), cyan)
		_line_ring(n, 0.03, 0.9, cyan, 0.004, 10).position = p + Vector3(0, 0.85, 0)
		_cable(n, [p + Vector3(0, 0.03, 0), p * 0.75 + Vector3(0, 0.02, 0), Vector3(sin(a) * 0.3, top + 0.05, cos(a) * 0.3)], 0.014)
	_light(n, Vector3(0, cy, 0), NEON_CYAN, 1.4, 5.0)


## 압력 지뢰: 납작한 원반(경고 줄무늬 테, 홈 무늬, 볼트), 가운데 둥근 덮개에 깜빡이는 자홍 눈, 둘레 청록 점, 위에 도는 홀로 경고 고리("Armed").
## 숨으면 흙 자국("Cover")만.
static func _mine(n: Node3D) -> void:
	var armor := _armor()
	var gun := _gun()
	var seam := _seam()
	var armed := _sub(n, "Armed")
	VillageBuilder.cyl(armed, 0.53, 0.62, 0.09, Vector3(0, 0.045, 0), armor, 24)
	VillageBuilder.cyl(armed, 0.5715, 0.6105, 0.04, Vector3(0, 0.035, 0), _hazard(), 24)
	VillageBuilder.cyl(armed, 0.44, 0.53, 0.05, Vector3(0, 0.115, 0), gun, 24)   # 깎은 윗모
	for k in 12:   # 홈 무늬
		var a: float = k * TAU / 12.0
		VillageBuilder.box(armed, Vector3(0.014, 0.012, 0.18), Vector3(sin(a) * 0.32, 0.141, cos(a) * 0.32), seam, Vector3(0, a, 0))
	_torus(armed, 0.205, 0.22, Vector3(0, 0.142, 0), seam, 32).scale = Vector3(1, 0.3, 1)
	_torus(armed, 0.42, 0.435, Vector3(0, 0.142, 0), seam, 32).scale = Vector3(1, 0.3, 1)
	for k in 4:   # 둘레 청록 점과 볼트
		var a: float = k * TAU / 4.0 + PI / 4.0
		_glow_box(armed, Vector3(0.05, 0.014, 0.02), Vector3(sin(a) * 0.475, 0.142, cos(a) * 0.475), _neon(NEON_CYAN, 7.0), Vector3(0, a + PI * 0.5, 0))
		var b: float = a + PI / 4.0
		VillageBuilder.cyl(armed, 0.022, 0.026, 0.02, Vector3(sin(b) * 0.48, 0.145, cos(b) * 0.48), gun, 6)
		_cbox(armed, Vector3(0.1, 0.06, 0.05), Vector3(sin(b) * 0.6, 0.04, cos(b) * 0.6), gun, Vector3(0, b, 0), 0.012)   # 땅에 박는 걸쇠
	VillageBuilder.ball(armed, 0.17, Vector3(0, 0.14, 0), armor, Vector3(1, 0.42, 1))   # 둥근 덮개
	_torus(armed, 0.068, 0.085, Vector3(0, 0.205, 0), gun, 20).scale = Vector3(1, 0.5, 1)
	VillageBuilder.ball(armed, 0.055, Vector3(0, 0.205, 0), _blink(NEON_PINK, 1.1))   # 눈
	_line_ring(armed, 0.17, 0.165, _neon(NEON_PINK, 6.0), 0.005)
	_holo_ring(armed, 0.7, 0.01, Vector3(0, 0.3, 0), _holo(NEON_PINK, 0.55, 0.7, 12.0))
	_light(armed, Vector3(0, 0.4, 0), NEON_PINK, 0.5, 1.8)
	var cover := _sub(n, "Cover")
	VillageBuilder.cyl(cover, 0.6, 0.66, 0.03, Vector3(0, 0.015, 0), VillageBuilder.dirt(), 14)
	set_shown(n, true)


## 레이저 장벽: 길이 4m. 양끝 날씬한 방출기 기둥(깎은 장갑, 바깥 지느러미, 앞뒤 청록 줄, 위아래 큰 렌즈와 사이 작은 렌즈, 깜빡이는 안테나),
## 사이에 가는 자홍 레이저 다섯 줄("Beams", 일렁이는 셰이더)과 희미한 홀로 막.
static func _laser_wall(n: Node3D) -> void:
	var armor := _armor()
	var gun := _gun()
	var seam := _seam()
	var cyan := _neon(NEON_CYAN, 7.0)
	var ys: Array[float] = [0.42, 0.82, 1.22, 1.62, 2.02]
	for sx in [-1.0, 1.0]:
		var p := _sub(n, "Post", Vector3(sx * 2.0, 0, 0))
		VillageBuilder.cyl(p, 0.34, 0.38, 0.1, Vector3(0, 0.05, 0), armor, 6)
		VillageBuilder.cyl(p, 0.385, 0.385, 0.04, Vector3(0, 0.04, 0), _hazard(), 6)
		VillageBuilder.cyl(p, 0.24, 0.3, 0.08, Vector3(0, 0.14, 0), gun, 6)
		_cbox(p, Vector3(0.2, 2.3, 0.26), Vector3(0, 1.3, 0), armor, Vector3.ZERO, 0.05)
		_cbox(p, Vector3(0.06, 1.9, 0.12), Vector3(sx * 0.12, 1.2, 0), gun, Vector3.ZERO, 0.02)   # 바깥 지느러미
		_cbox(p, Vector3(0.05, 0.6, 0.08), Vector3(sx * 0.16, 0.55, 0), gun, Vector3(0, 0, -sx * 0.12), 0.015)
		for fz in [-1.0, 1.0]:
			_glow_box(p, Vector3(0.012, 1.8, 0.006), Vector3(sx * 0.035, 1.25, fz * 0.131), cyan)   # 앞뒤 가는 줄
			for sy in [0.75, 1.75]:
				VillageBuilder.box(p, Vector3(0.18, 0.008, 0.006), Vector3(0, sy, fz * 0.131), seam)   # 이음선
		_cbox(p, Vector3(0.28, 0.12, 0.32), Vector3(0, 2.5, 0), gun, Vector3.ZERO, 0.04)   # 머리 덮개
		_rod(p, Vector3(sx * 0.06, 2.56, 0.08), Vector3(sx * 0.06, 2.85, 0.08), 0.008, gun, 5)
		VillageBuilder.ball(p, 0.022, Vector3(sx * 0.06, 2.86, 0.08), _blink(NEON_PINK, 0.8 + 0.2 * sx))
		_cable(p, [Vector3(sx * 0.05, 0.18, -0.16), Vector3(sx * 0.1, 0.5, -0.17), Vector3(sx * 0.02, 0.95, -0.135)], 0.014)
		for k in ys.size():
			var big: bool = k == 0 or k == ys.size() - 1
			var lr: float = 0.07 if big else 0.045
			var h := VillageBuilder.cyl(p, lr, lr + 0.015, 0.07, Vector3(-sx * 0.125, ys[k], 0), gun, 12)
			h.rotation.z = sx * PI * 0.5
			VillageBuilder.cyl(p, lr * 0.6, lr * 0.6, 0.012, Vector3(-sx * 0.162, ys[k], 0), _neon(NEON_PINK, 8.0), 12).rotation.z = PI * 0.5   # 렌즈
			if big:
				var rg := _torus(p, lr * 0.8, lr * 0.95, Vector3(-sx * 0.163, ys[k], 0), cyan, 20)
				rg.rotation.z = PI * 0.5
				rg.scale = Vector3(1, 0.4, 1)
	var beams := _sub(n, "Beams")
	for k in ys.size():
		var y: float = ys[k]
		_glow_box(beams, Vector3(3.68, 0.018, 0.018), Vector3(0, y, 0), _holo(Color(1.0, 0.55, 0.85), 1.4, 0.0, 0.0, 3.0, 0.003))
		_glow_box(beams, Vector3(3.68, 0.07, 0.003), Vector3(0, y, 0), _holo(NEON_PINK, 0.3, 0.0, 0.0, 20.0, 0.008))
	_glow_box(beams, Vector3(3.68, 1.6, 0.002), Vector3(0, 1.22, 0), _holo(NEON_PINK, 0.05, 0.0, 0.0, 9.0))   # 홀로 막
	_light(n, Vector3(0, 1.2, -0.3), NEON_PINK, 1.0, 4.0)


## 사이버 칼 터렛: 육각 받침, 피스톤과 톱니를 두른 기계 함, 위에 도는 "Blade"(볼트 박힌 허브, 세 팔 끝 날밑,
## 얇게 휜 외날 칼 셋, 날 끝 가는 청록 빛), 받침 위를 도는 홀로 고리.
static func _cyber_blade(n: Node3D) -> void:
	var armor := _armor()
	var gun := _gun()
	var seam := _seam()
	var cyan := _neon(NEON_CYAN, 7.0)
	var pink := _neon(NEON_PINK, 6.0)
	var top: float = _fut_base(n, 0.85, 6)
	VillageBuilder.cyl(n, 0.28, 0.34, 0.36, Vector3(0, top + 0.18, 0), armor, 8)   # 기계 함
	_line_ring(n, 0.322, top + 0.08, cyan, 0.006, 8)
	for k in 4:
		var a: float = k * PI * 0.5 + PI / 8.0
		VillageBuilder.box(n, Vector3(0.01, 0.3, 0.01), Vector3(sin(a + PI / 8.0) * 0.31, top + 0.19, cos(a + PI / 8.0) * 0.31), seam)
	for k in 16:   # 톱니
		var a: float = k * TAU / 16.0
		VillageBuilder.box(n, Vector3(0.06, 0.06, 0.05), Vector3(sin(a) * 0.31, top + 0.39, cos(a) * 0.31), gun, Vector3(0, a, 0))
	VillageBuilder.cyl(n, 0.3, 0.3, 0.05, Vector3(0, top + 0.39, 0), gun, 16)
	for k in 3:   # 피스톤
		var a: float = k * TAU / 3.0 + PI / 6.0
		var lo := Vector3(sin(a) * 0.52, top + 0.02, cos(a) * 0.52)
		var mid := Vector3(sin(a) * 0.36, top + 0.32, cos(a) * 0.36)
		var hi := Vector3(sin(a) * 0.22, top + 0.6, cos(a) * 0.22)
		_rod(n, lo, mid, 0.035, gun, 8)
		_rod(n, mid, hi, 0.018, VillageBuilder.plain(Color(0.6, 0.62, 0.66), 0.15, 1.0), 8)
		VillageBuilder.ball(n, 0.04, lo, gun)
	VillageBuilder.cyl(n, 0.11, 0.14, 0.4, Vector3(0, top + 0.62, 0), gun, 10)   # 굴대
	VillageBuilder.cyl(n, 0.19, 0.19, 0.06, Vector3(0, top + 0.78, 0), armor, 12)
	_line_ring(n, 0.19, top + 0.78, pink, 0.005)
	_holo_ring(n, 0.98, 0.012, Vector3(0, top + 0.03, 0), _holo(NEON_CYAN, 0.55, -0.5, 18.0))
	var blade := _sub(n, "Blade", Vector3(0, top + 0.9, 0))
	VillageBuilder.cyl(blade, 0.24, 0.24, 0.1, Vector3.ZERO, armor, 12)   # 허브
	VillageBuilder.cyl(blade, 0.1, 0.15, 0.08, Vector3(0, 0.09, 0), gun, 12)
	_line_ring(blade, 0.15, 0.055, cyan, 0.006)
	VillageBuilder.ball(blade, 0.045, Vector3(0, 0.14, 0), _blink(NEON_CYAN, 0.7))
	for k in 6:
		var a: float = k * TAU / 6.0
		VillageBuilder.cyl(blade, 0.018, 0.022, 0.02, Vector3(sin(a) * 0.2, 0.055, cos(a) * 0.2), gun, 6)
	var steel := _steel()
	var bm := _blade_mesh(1.45, 0.13, 0.07, 0.22, 0.032)
	var em := _edge_mesh(1.45, 0.13, 0.07, 0.22, 0.032)
	for k in 3:
		var arm := _sub(blade, "Edge%d" % k)
		arm.rotation.y = k * TAU / 3.0
		_cbox(arm, Vector3(0.28, 0.06, 0.1), Vector3(0.33, 0, 0), gun, Vector3.ZERO, 0.02)   # 팔
		VillageBuilder.box(arm, Vector3(0.2, 0.006, 0.012), Vector3(0.33, 0.032, 0), seam)
		_cbox(arm, Vector3(0.05, 0.1, 0.22), Vector3(0.49, 0, 0.0), armor, Vector3.ZERO, 0.02)   # 날밑
		_glow_box(arm, Vector3(0.052, 0.01, 0.2), Vector3(0.49, 0.0, 0.0), pink)
		var b := MeshInstance3D.new()
		b.mesh = bm
		b.material_override = steel
		b.position = Vector3(0.51, 0, 0)
		arm.add_child(b)
		var e := MeshInstance3D.new()
		e.mesh = em
		e.material_override = cyan
		e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		e.position = b.position
		arm.add_child(e)
	_light(n, Vector3(0, top + 1.1, 0), NEON_CYAN, 1.0, 4.0)


## 휜 외날 칼 단면 점: s(0~1)에서 [등 위, 등 아래, 날].
## 칼은 +X로 뻗고, 날(벨 쪽)은 +Z(TurretFx.blade가 rotation.y를 줄이며 돌리니 +Z가 앞), 끝으로 갈수록 -Z로 휜다.
static func _blade_pts(s: float, length: float, w0: float, w1: float, curve: float, thick: float) -> Array[Vector3]:
	var x: float = s * length
	var zc: float = -curve * s * s
	var w: float = lerpf(w0, w1, s)
	var t: float = lerpf(thick, thick * 0.45, s)
	return [Vector3(x, t * 0.5, zc - w * 0.5), Vector3(x, -t * 0.5, zc - w * 0.5), Vector3(x, 0.0, zc + w * 0.5)]


static func _blade_tip(length: float, w1: float, curve: float) -> Vector3:
	return Vector3(length + w1 * 1.6, 0.0, -curve * 1.08 - w1 * 0.45)


## 외날 칼 메시(등은 두께, 날은 0으로 모인다, 끝은 비스듬한 칼끝).
static func _blade_mesh(length: float, w0: float, w1: float, curve: float, thick: float) -> ArrayMesh:
	var key: String = "blade|%s|%s|%s|%s|%s" % [length, w0, w1, curve, thick]
	if _fut_cache.has(key):
		return _fut_cache[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps: int = 10
	var prev: Array[Vector3] = _blade_pts(0.0, length, w0, w1, curve, thick)
	_tri(st, prev[0], prev[1], prev[2], Vector3(-1, 0, 0))
	for i in range(1, steps + 1):
		var cur: Array[Vector3] = _blade_pts(float(i) / steps, length, w0, w1, curve, thick)
		_quad(st, prev[0], cur[0], cur[2], prev[2], Vector3(0, 1, 0.2))
		_quad(st, prev[1], prev[2], cur[2], cur[1], Vector3(0, -1, 0.2))
		_quad(st, prev[0], prev[1], cur[1], cur[0], Vector3(0, 0, -1))
		prev = cur
	var tip: Vector3 = _blade_tip(length, w1, curve)
	_tri(st, prev[0], prev[2], tip, Vector3(0.3, 1, 0.3))
	_tri(st, prev[1], prev[2], tip, Vector3(0.3, -1, 0.3))
	_tri(st, prev[0], prev[1], tip, Vector3(0.3, 0, -1))
	var mesh: ArrayMesh = st.commit()
	_fut_cache[key] = mesh
	return mesh


## 날 끝 빛 줄: 칼의 윗면·아랫면에서 날 쪽 가는 띠(위에서도 옆에서도 보인다).
static func _edge_mesh(length: float, w0: float, w1: float, curve: float, thick: float) -> ArrayMesh:
	var key: String = "edge|%s|%s|%s|%s|%s" % [length, w0, w1, curve, thick]
	if _fut_cache.has(key):
		return _fut_cache[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps: int = 10
	var band: float = 0.3   # 날에서 등 쪽으로 이만큼(비율)
	var lift: float = 0.0015
	var prev: Array[Vector3] = []
	for i in range(0, steps + 1):
		var p: Array[Vector3] = _blade_pts(float(i) / steps, length, w0, w1, curve, thick)
		var e: Vector3 = p[2]
		var up_in: Vector3 = e.lerp(p[0], band) + Vector3(0, lift, 0)
		var dn_in: Vector3 = e.lerp(p[1], band) - Vector3(0, lift, 0)
		var cur: Array[Vector3] = [up_in, e + Vector3(0, lift, 0.002), dn_in]
		if i > 0:
			_quad(st, prev[0], cur[0], cur[1], prev[1], Vector3(0, 1, 0))
			_quad(st, prev[2], prev[1], cur[1], cur[2], Vector3(0, -1, 0))
		prev = cur
	var tip: Vector3 = _blade_tip(length, w1, curve)
	_tri(st, prev[0], prev[1], tip, Vector3(0, 1, 0))
	_tri(st, prev[2], prev[1], tip, Vector3(0, -1, 0))
	var mesh: ArrayMesh = st.commit()
	_fut_cache[key] = mesh
	return mesh


static func _haze(c: Color, a: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(c.r, c.g, c.b, a)
	return m
