class_name RaidVillage
extends RefCounted
## 변경 땅에 서는 남의 마을 하나(마을 약탈 4단계, docs/village_raid.md "3·4단계 팀 약속"). 모양만 짓고 규칙은 모른다.
## 원점 = 마을 칸 (0,0)의 땅 높이, 월드 좌표는 칸 × 2m(Grid.cells_to_world). 장면은 Vector3(자리 × 2m, FrontierBuilder.site_y(i), …)에 놓는다.
## 표적을 찾는 이름: 창고 "Vault", 집 "House_<건물 id>", 터렛 "Turret_<자리 번호>", 멀리서 보이는 표식 "Beacon"(연기 기둥·화톳불·깃발).
## 주민 자리는 비워 둔다(기능팀이 NpcModel을 세운다). 꾸밈 랜덤은 마을 이름으로 시드를 정한 따로 된 rng(늘 같은 모양).
## 노드를 트리에 넣기 전에 짓는다(to_global·global_position을 쓰지 않는다).

## 약탈 마을 크기(칸). RaidLayout.SIZE가 생기면 그것을 쓴다(size()).
const DEFAULT_SIZE: Vector2 = Vector2(50.0, 24.0)
## 화톳불과 깃대(표식) 자리(마을 칸): 광장.
const BEACON_AT: Vector2 = Vector2(17.0, 12.0)
const FLAG_AT: Vector2 = Vector2(18.6, 10.6)
const FLAG_POLE: float = 18.0
## 연기 기둥(멀리서 보이는 것): 오르는 높이는 대략 속도 × 수명(m).
const SMOKE_LIFE: float = 18.0
const SMOKE_SPEED: float = 1.7
## 목책: 둘레 사각형(마을 칸)과 남쪽 길 틈의 반폭(칸, RaidLayout.ENTRY.x 둘레), 안쪽 목책(옛 동쪽 목책)의 문.
const FENCE: Rect2 = Rect2(0.3, 2.5, 49.4, 19.2)
const SOUTH_GAP_HALF: float = 2.0
const INNER_X: float = 33.7
const INNER_GATE: Vector2 = Vector2(33.7, 11.2)
## 늘 서 있는 마을 안쪽 집(건물 목록과 따로, 표적 아님): [마을 칸 가운데, 너비 × 깊이 m, 앞 방향, 2층]
const CORE_HOUSES: Array = [
	[Vector2(9.5, 6.4), Vector2(6.0, 4.5), Vector2(0, 1), true],
	[Vector2(27.6, 6.2), Vector2(5.0, 4.0), Vector2(0, 1), true],
	[Vector2(8.6, 14.6), Vector2(4.5, 4.0), Vector2(1, 0), false],
	[Vector2(28.6, 17.6), Vector2(5.0, 4.0), Vector2(0, -1), false],
	[Vector2(10.4, 18.6), Vector2(4.5, 3.6), Vector2(0, -1), false],
]
## 깃발 색(어둡고 채도 낮은 천). 이름 해시로 바탕과 띠를 고른다.
const FLAG_COLORS: Array[Color] = [
	Color(0.42, 0.07, 0.06), Color(0.11, 0.17, 0.34), Color(0.15, 0.26, 0.12), Color(0.5, 0.34, 0.07),
	Color(0.28, 0.1, 0.3), Color(0.07, 0.27, 0.27), Color(0.42, 0.39, 0.33), Color(0.07, 0.07, 0.08),
]

const FLAG_SHADER: String = """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 base : source_color = vec3(0.4, 0.1, 0.1);
uniform vec3 band : source_color = vec3(0.4, 0.35, 0.3);
uniform float phase = 0.0;
varying float u;
void vertex() {
	u = UV.x;
	float k = UV.x;
	VERTEX.z += sin(TIME * 2.3 + UV.x * 7.0 + phase) * 0.32 * k + sin(TIME * 3.7 + UV.y * 3.0) * 0.06 * k;
	VERTEX.y -= k * k * 0.25;
}
void fragment() {
	float stripe = step(abs(UV.y - 0.5), 0.12);
	vec3 c = mix(base, band, stripe);
	float wear = 0.82 + 0.18 * sin(UV.x * 31.0 + UV.y * 17.0);
	ALBEDO = c * wear;
	ROUGHNESS = 0.95;
	BACKLIGHT = c * 0.35;
	// 끝자락은 해져서 뜯겼다
	if (UV.x > 0.86 && fract(sin(floor(UV.y * 9.0) * 12.9898) * 43758.5453) > 0.5 + (1.0 - UV.x) * 3.0) { discard; }
}
"""

static var _flag_shader: Shader = null


## 약탈 마을 크기(칸).
static func size() -> Vector2:
	var consts: Dictionary = (RaidLayout as Script).get_script_constant_map()
	if consts.has("SIZE"):
		return consts["SIZE"]
	return DEFAULT_SIZE


## 마을 하나를 짓는다. profile: name, built(건물 id 배열), defs(자리 번호 문자열 → 터렛 id), residents, vault.
static func build(profile: Dictionary, d: GameData) -> Node3D:
	var nm: String = str(profile.get("name", ""))
	var built: Array = profile.get("built", [])
	var defs: Dictionary = profile.get("defs", {})
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(nm.hash()) + 77
	var v := Node3D.new()
	v.name = "RaidVillage"
	v.set_meta("profile", profile)
	_ground(v, built)
	_fence(v, built.has("wall") or built.has(&"wall"), rng)
	for i in CORE_HOUSES.size():
		var c: Array = CORE_HOUSES[i]
		var h := Node3D.new()
		h.name = "Core_%d" % i
		h.position = Grid.cells_to_world(c[0])
		h.rotation.y = VillageBuilder.facing_to(c[2])
		v.add_child(h)
		var top: Vector3 = _house(h, c[1], c[3], rng)
		VillageBuilder.smoke(v, h.transform * top, 0.7)
	for b in d.buildings:
		if b.kind == &"wall" or not (built.has(String(b.id)) or built.has(b.id)):
			continue
		_building(v, b, rng)
	_vault(v, int(profile.get("vault", 0)))
	for k in defs:
		var slot: int = int(k)
		if not RaidLayout.slot_ok(slot):
			continue
		_turret(v, slot, StringName(str(defs[k])))
	_beacon(v, nm)
	return v


# ---------------------------------------------------------------- 땅과 목책

static func _ground(v: Node3D, _built: Array) -> void:
	var dirt: Material = VillageBuilder.dirt()
	var g := Node3D.new()
	g.name = "Ground"
	v.add_child(g)
	var e: Vector2 = RaidLayout.ENTRY
	# 남쪽 길 틈에서 광장으로, 문 밖으로 조금 이어지는 흙길
	VillageBuilder.box(g, Vector3(4.2, 0.04, (FENCE.end.y - 12.0) * Grid.CELL + 20.0), Vector3(e.x * Grid.CELL, 0.02, (12.0 + FENCE.end.y) * Grid.CELL / 2.0 + 10.0), dirt)
	VillageBuilder.cyl(g, 10.0, 10.0, 0.05, Grid.cells_to_world(BEACON_AT, 0.025), dirt, 36)
	VillageBuilder.cyl(g, 4.2, 4.4, 0.05, Grid.cells_to_world(RaidLayout.VAULT, 0.03), dirt, 24)
	VillageBuilder.box(g, Vector3((RaidLayout.VAULT.x - BEACON_AT.x) * Grid.CELL, 0.04, 3.0), Grid.cells_to_world((RaidLayout.VAULT + BEACON_AT) / 2.0, 0.02), dirt)
	# 바깥 터로 가는 동서 흙길
	VillageBuilder.box(g, Vector3((size().x - INNER_X) * Grid.CELL + 6.0, 0.04, 3.2), Grid.cells_to_world(Vector2((INNER_X + size().x) / 2.0 - 1.5, INNER_GATE.y), 0.02), dirt)
	VillageBuilder.box(g, Vector3((INNER_X - RaidLayout.VAULT.x) * Grid.CELL, 0.04, 3.0), Grid.cells_to_world(Vector2((INNER_X + RaidLayout.VAULT.x) / 2.0, INNER_GATE.y), 0.02), dirt)


## 둘레 목책(남쪽 길만 비운다)과 안쪽 목책. 돌담(wall)을 지었으면 둘레는 돌담이다.
static func _fence(v: Node3D, stone: bool, rng: RandomNumberGenerator) -> void:
	var f := Node3D.new()
	f.name = "Fence"
	v.add_child(f)
	var a: Vector2 = FENCE.position
	var b: Vector2 = FENCE.end
	var gx: float = RaidLayout.ENTRY.x
	var outer: Array = [
		[a, Vector2(b.x, a.y)], [Vector2(b.x, a.y), b], [a, Vector2(a.x, b.y)],
		[Vector2(a.x, b.y), Vector2(gx - SOUTH_GAP_HALF, b.y)], [Vector2(gx + SOUTH_GAP_HALF, b.y), b],
	]
	for l in outer:
		var p: Vector3 = Grid.cells_to_world(l[0])
		var q: Vector3 = Grid.cells_to_world(l[1])
		if stone:
			VillageBuilder.stone_wall(f, p, q)
		else:
			VillageBuilder.palisade(f, p, q, rng)
	var inner: Array = [[Vector2(INNER_X, a.y), Vector2(INNER_X, INNER_GATE.y - 1.0)], [Vector2(INNER_X, INNER_GATE.y + 1.0), Vector2(INNER_X, b.y)]]
	for l in inner:
		VillageBuilder.palisade(f, Grid.cells_to_world(l[0]), Grid.cells_to_world(l[1]), rng)
	for sx in [-1.0, 1.0]:   # 남쪽 길 틈의 횃불
		VillageBuilder.torch(f, Grid.cells_to_world(Vector2(gx + sx * (SOUTH_GAP_HALF + 0.3), b.y)))


# ---------------------------------------------------------------- 집

## 집 하나(h 기준, 앞 +Z). 조립식 집(KitHouse)이 있으면 그것, 없으면 돌집과 박공지붕. 굴뚝 끝(h 기준)을 돌려준다.
static func _house(h: Node3D, size_m: Vector2, two_story: bool, rng: RandomNumberGenerator) -> Vector3:
	if KitHouse.available():
		return KitHouse.build(h, size_m, two_story, rng)
	var w: float = size_m.x
	var dd: float = size_m.y
	var wall_h: float = 2.6 + (2.4 if two_story else 0.0)
	VillageBuilder.box(h, Vector3(w, 2.6, dd), Vector3(0, 1.3, 0), VillageBuilder.stone())
	if two_story:
		VillageBuilder.box(h, Vector3(w + 0.3, 2.4, dd + 0.4), Vector3(0, 3.8, 0), VillageBuilder.plaster())
	var pitch: float = deg_to_rad(rng.randf_range(48.0, 56.0))
	var half: float = dd / 2.0 + 0.6
	var rise: float = tan(pitch) * (dd / 2.0)
	for side in [-1.0, 1.0]:
		var r := VillageBuilder.box(h, Vector3(w + 1.0, 0.18, half / cos(pitch)), Vector3(0, wall_h + rise - half * tan(pitch) / 2.0 + 0.1, side * half / 2.0), VillageBuilder.roof())
		r.rotation.x = side * pitch
	var gable := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(dd, rise, w - 0.05)
	gable.mesh = pm
	gable.material_override = VillageBuilder.stone()
	gable.position = Vector3(0, wall_h + rise / 2.0, 0)
	gable.rotation.y = PI / 2.0
	h.add_child(gable)
	VillageBuilder.box(h, Vector3(1.1, 2.0, 0.12), Vector3(-w * 0.18, 1.0, dd / 2.0 + 0.05), VillageBuilder.plain(Color(0.14, 0.09, 0.06)))
	VillageBuilder.box(h, Vector3(0.7, 0.6, 0.06), Vector3(w * 0.22, 1.5, dd / 2.0 + 0.04), VillageBuilder.glow(Color(1.0, 0.62, 0.3), 1.2))
	var cx: float = w * 0.28
	var ch: float = wall_h + rise + 1.2
	VillageBuilder.box(h, Vector3(0.8, ch, 0.8), Vector3(cx, ch / 2.0, -dd * 0.15), VillageBuilder.stone())
	return Vector3(cx, ch + 0.2, -dd * 0.15)


## 건물 목록의 건물 하나를 제 자리(BuildingData.plot)에. 생김새(kind)마다 집·헛간·망루.
static func _building(v: Node3D, b: BuildingData, rng: RandomNumberGenerator) -> void:
	var h := Node3D.new()
	h.name = "House_" + String(b.id)
	h.position = Grid.cells_to_world(b.plot)
	h.rotation.y = VillageBuilder.facing_to(b.facing)
	h.set_meta("foot", b.size)
	v.add_child(h)
	var w: float = b.size.x
	var dd: float = b.size.y
	var top := Vector3.INF
	match b.kind:
		&"woodcutter", &"mason":
			_shed(h, w, dd, b.kind == &"mason")
		&"tower":
			_tower(h, w)
		&"forge":
			top = _house(h, b.size, false, rng)
			VillageBuilder.box(h, Vector3(1.3, 1.5, 0.1), Vector3(-w * 0.15, 0.75, dd / 2.0 + 0.06), VillageBuilder.glow(Color(1.0, 0.42, 0.14), 2.4))
			var o := OmniLight3D.new()
			o.light_color = Color(1.0, 0.5, 0.2)
			o.omni_range = 6.0
			o.light_energy = 1.4
			o.position = Vector3(-w * 0.15, 1.0, dd / 2.0 + 0.6)
			h.add_child(o)
		&"longhouse":
			top = _house(h, b.size, false, rng)
			VillageBuilder.firewood(h, Vector3(-w / 2.0 - 0.5, 0.0, 0.2), PI / 2.0)
		_:
			top = _house(h, b.size, false, rng)
			VillageBuilder.firewood(h, Vector3(w / 2.0 + 0.5, 0.0, 0.4), PI / 2.0)
	if top != Vector3.INF:
		VillageBuilder.smoke(v, h.transform * top, 0.7)


static func _shed(root: Node3D, w: float, dd: float, stone_walls: bool) -> void:
	var wood := VillageBuilder.timber()
	for sx in [-1.0, 1.0]:
		VillageBuilder.box(root, Vector3(0.2, 2.6, 0.2), Vector3(sx * (w / 2.0 - 0.1), 1.3, dd / 2.0 - 0.1), wood)
		VillageBuilder.box(root, Vector3(0.2, 2.0, 0.2), Vector3(sx * (w / 2.0 - 0.1), 1.0, -dd / 2.0 + 0.1), wood)
	var slope: float = atan2(0.6, dd)
	VillageBuilder.box(root, Vector3(w + 0.6, 0.08, dd + 0.8), Vector3(0, 2.36, 0), VillageBuilder.planks(), Vector3(slope, 0, 0))
	if stone_walls:
		VillageBuilder.box(root, Vector3(w, 1.4, 0.35), Vector3(0, 0.7, -dd / 2.0 + 0.18), VillageBuilder.stone())
		var cut := VillageBuilder.plain(Color(0.6, 0.58, 0.54), 0.9)
		for k in 6:
			VillageBuilder.box(root, Vector3(0.6, 0.3, 0.4), Vector3(-1.2 + (k % 3) * 0.62, 0.15 + (k / 3) * 0.3, -dd / 2.0 + 0.7), cut)
	else:
		VillageBuilder.box(root, Vector3(w - 0.2, 1.6, 0.08), Vector3(0, 0.8, -dd / 2.0 + 0.12), VillageBuilder.planks())
		var bark := VillageBuilder.bark()
		for row in 3:
			for k in 4 - row:
				var l := VillageBuilder.cyl(root, 0.17, 0.18, 2.6, Vector3(-0.6, 0.2 + row * 0.32, -dd / 2.0 + 0.6 + k * 0.36 + row * 0.18), bark, 10)
				l.rotation.z = PI / 2.0


static func _tower(root: Node3D, w: float) -> void:
	var wood := VillageBuilder.timber()
	var h: float = 7.0
	var lo: float = w / 2.0
	var hi: float = lo * 0.7
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var a := Vector3(sx * lo, 0.0, sz * lo)
			var b := Vector3(sx * hi, h, sz * hi)
			var dv: Vector3 = b - a
			VillageBuilder.box(root, Vector3(0.24, dv.length(), 0.24), (a + b) / 2.0, wood, Vector3(atan2(dv.z, dv.y), 0.0, -atan2(dv.x, dv.y)))
	VillageBuilder.box(root, Vector3(hi * 2.0 + 0.8, 0.16, hi * 2.0 + 0.8), Vector3(0, h, 0), VillageBuilder.planks())
	for sx in [-1.0, 1.0]:
		VillageBuilder.box(root, Vector3(0.1, 0.9, hi * 2.0 + 0.8), Vector3(sx * (hi + 0.4), h + 0.45, 0), wood)
		VillageBuilder.box(root, Vector3(hi * 2.0 + 0.8, 0.9, 0.1), Vector3(0, h + 0.45, sx * (hi + 0.4)), wood)
	var cone := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = (hi + 0.8) * 1.414
	cm.height = 1.6
	cm.radial_segments = 4
	cone.mesh = cm
	cone.material_override = VillageBuilder.roof()
	cone.position = Vector3(0, h + 2.4, 0)
	cone.rotation.y = PI / 4.0
	root.add_child(cone)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			VillageBuilder.box(root, Vector3(0.12, 1.6, 0.12), Vector3(sx * (hi + 0.35), h + 0.8, sz * (hi + 0.35)), wood)


# ---------------------------------------------------------------- 창고와 터렛

## 창고: 돌 받침 위 쇠 띠 두른 큰 궤짝, 네 기둥에 얹은 판자 지붕, 자물쇠, 둘레의 자루(창고가 클수록 많다).
static func _vault(v: Node3D, amount: int) -> void:
	var t := Node3D.new()
	t.name = "Vault"
	t.position = Grid.cells_to_world(RaidLayout.VAULT)
	t.set_meta("foot", Vector2(4.4, 3.6))
	v.add_child(t)
	var st: Material = VillageBuilder.stone()
	var wood: Material = VillageBuilder.planks()
	var timber: Material = VillageBuilder.timber()
	var iron := VillageBuilder.plain(Color(0.16, 0.16, 0.17), 0.45, 0.85)
	VillageBuilder.box(t, Vector3(3.6, 0.3, 2.8), Vector3(0, 0.15, 0), st)
	var chest := Node3D.new()
	chest.name = "Chest"
	t.add_child(chest)
	VillageBuilder.box(chest, Vector3(2.4, 1.15, 1.5), Vector3(0, 0.88, 0), wood)
	for x in [-0.9, 0.0, 0.9]:   # 쇠 띠(앞·위·뒤를 두른다)
		VillageBuilder.box(chest, Vector3(0.14, 1.19, 1.54), Vector3(x, 0.88, 0), iron)
	for sx in [-1.0, 1.0]:   # 모서리 쇠
		for sz in [-1.0, 1.0]:
			VillageBuilder.box(chest, Vector3(0.16, 1.2, 0.16), Vector3(sx * 1.16, 0.88, sz * 0.7), iron)
	var lid := Node3D.new()
	lid.name = "Lid"
	lid.position = Vector3(0, 1.46, -0.76)
	chest.add_child(lid)
	VillageBuilder.box(lid, Vector3(2.5, 0.34, 1.6), Vector3(0, 0.17, 0.76), wood)
	for x in [-0.9, 0.0, 0.9]:
		VillageBuilder.box(lid, Vector3(0.14, 0.38, 1.64), Vector3(x, 0.17, 0.76), iron)
	VillageBuilder.box(chest, Vector3(0.3, 0.36, 0.1), Vector3(0, 1.3, 0.8), iron)   # 자물쇠
	VillageBuilder.cyl(chest, 0.1, 0.1, 0.06, Vector3(0, 1.52, 0.82), iron, 8).rotation.x = PI / 2.0
	# 지붕
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			VillageBuilder.box(t, Vector3(0.2, 2.9, 0.2), Vector3(sx * 1.9, 1.45, sz * 1.5), timber)
	VillageBuilder.box(t, Vector3(4.4, 0.12, 3.8), Vector3(0, 3.0, 0), VillageBuilder.roof(), Vector3(0.18, 0, 0))
	# 자루
	var sack := VillageBuilder.plain(Color(0.34, 0.28, 0.19), 1.0)
	var n: int = clampi(int(log(float(maxi(amount, 0)) + 1.0) / log(4.0)), 1, 7)
	var sacks := Node3D.new()
	sacks.name = "Sacks"
	t.add_child(sacks)
	for i in n:
		var a: float = -0.9 + float(i) * 0.55
		VillageBuilder.ball(sacks, 0.32, Vector3(1.55 * (1.0 if i % 2 == 0 else -1.0), 0.6, a * 0.8), sack, Vector3(1.0, 1.2, 0.9))
	VillageBuilder.lantern(t, Vector3(-2.3, 0.0, 1.6), 0.0, true)


## 터렛 하나. TurretArt(scripts/lobby/turret_art.gd)가 있으면 그 모양, 없으면 나무 받침 위 상자.
static func _turret(v: Node3D, slot: int, id: StringName) -> void:
	var t := Node3D.new()
	t.name = "Turret_%d" % slot
	t.position = Grid.cells_to_world(RaidLayout.SLOTS[slot])
	t.set_meta("foot", Vector2(1.8, 1.8))
	t.set_meta("turret", id)
	v.add_child(t)
	var art: Node3D = null
	var path: String = "res://scripts/lobby/turret_art.gd"
	if ResourceLoader.exists(path):
		var s: Script = load(path)
		if s != null and s.get_script_method_list().any(func(m: Dictionary) -> bool: return m.name == "build"):
			art = s.call("build", id) as Node3D
	if art == null:
		art = Node3D.new()
		VillageBuilder.box(art, Vector3(1.4, 0.3, 1.4), Vector3(0, 0.15, 0), VillageBuilder.stone())
		VillageBuilder.box(art, Vector3(1.0, 1.4, 1.0), Vector3(0, 1.0, 0), VillageBuilder.timber())
		VillageBuilder.box(art, Vector3(0.2, 0.2, 1.3), Vector3(0, 1.8, 0.3), VillageBuilder.plain(Color(0.2, 0.2, 0.21), 0.5, 0.8))
	art.name = "Art"
	t.add_child(art)


# ---------------------------------------------------------------- 멀리서 보이는 표식

## 광장의 화톳불(밤에 보이는 빛)과 그 위로 높이 오르는 연기 기둥, 높은 깃대와 천 깃발(이름 해시로 색).
static func _beacon(v: Node3D, nm: String) -> void:
	var b := Node3D.new()
	b.name = "Beacon"
	b.position = Grid.cells_to_world(BEACON_AT)
	v.add_child(b)
	var st: Material = VillageBuilder.stone()
	for i in 9:   # 돌 둘레
		var a: float = TAU * float(i) / 9.0
		VillageBuilder.box(b, Vector3(0.5, 0.32, 0.4), Vector3(cos(a) * 1.1, 0.16, sin(a) * 1.1), st, Vector3(0, -a, 0))
	var bark := VillageBuilder.bark()
	for i in 6:   # 원뿔로 기댄 장작
		var a: float = TAU * float(i) / 6.0
		var l := VillageBuilder.cyl(b, 0.08, 0.11, 1.6, Vector3(cos(a) * 0.35, 0.65, sin(a) * 0.35), bark, 6)
		l.rotation = Vector3(sin(a) * 0.5, 0.0, -cos(a) * 0.5)
	var flame := VillageBuilder.glow(Color(1.0, 0.45, 0.12), 5.0)
	var fl := Node3D.new()
	fl.name = "Flame"
	b.add_child(fl)
	VillageBuilder.ball(fl, 0.42, Vector3(0, 0.55, 0), flame, Vector3(1.0, 1.7, 1.0))
	VillageBuilder.ball(fl, 0.26, Vector3(0.15, 1.05, 0.05), VillageBuilder.glow(Color(1.0, 0.7, 0.3), 6.0), Vector3(1.0, 1.8, 1.0))
	_embers(fl)
	# 멀리서도 보이는 불빛 번짐(빛을 더하는 판, 밤에 눈에 띈다)
	var halo := MeshInstance3D.new()
	halo.name = "Glow"
	var hq := QuadMesh.new()
	hq.size = Vector2(8.0, 8.0)
	halo.mesh = hq
	var hm := StandardMaterial3D.new()
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	hm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	hm.albedo_color = Color(1.0, 0.5, 0.18, 0.55)
	hm.albedo_texture = HitFx._soft_dot()
	hm.disable_fog = true
	halo.material_override = hm
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo.position = Vector3(0, 1.1, 0)
	b.add_child(halo)
	var o := OmniLight3D.new()
	o.name = "FireLight"
	o.light_color = Color(1.0, 0.55, 0.24)
	o.omni_range = 20.0
	o.omni_attenuation = 1.4
	o.light_energy = 2.6
	o.position = Vector3(0, 1.4, 0)
	b.add_child(o)
	var col := _column(b, Vector3(0, 1.6, 0), false)
	col.name = "Smoke"
	# 깃대와 깃발
	var pole_at: Vector3 = Grid.cells_to_world(FLAG_AT) - b.position
	var timber := VillageBuilder.timber()
	VillageBuilder.cyl(b, 0.09, 0.14, FLAG_POLE, pole_at + Vector3(0, FLAG_POLE / 2.0, 0), timber, 8)
	VillageBuilder.box(b, Vector3(1.1, 0.5, 1.1), pole_at + Vector3(0, 0.25, 0), st)
	VillageBuilder.ball(b, 0.16, pole_at + Vector3(0, FLAG_POLE + 0.12, 0), VillageBuilder.plain(Color(0.3, 0.26, 0.18), 0.5, 0.7))
	var hsh: int = absi(nm.hash())
	var c0: Color = FLAG_COLORS[hsh % FLAG_COLORS.size()]
	var c1: Color = FLAG_COLORS[(hsh / FLAG_COLORS.size() + 3) % FLAG_COLORS.size()]
	if c1 == c0:
		c1 = FLAG_COLORS[(hsh + 4) % FLAG_COLORS.size()]
	if _flag_shader == null:
		_flag_shader = Shader.new()
		_flag_shader.code = FLAG_SHADER
	var m := ShaderMaterial.new()
	m.shader = _flag_shader
	m.set_shader_parameter("base", c0)
	m.set_shader_parameter("band", c1)
	m.set_shader_parameter("phase", float(hsh % 100) * 0.1)
	var pm := PlaneMesh.new()
	pm.orientation = PlaneMesh.FACE_Z
	pm.size = Vector2(4.4, 2.6)
	pm.subdivide_width = 14
	pm.subdivide_depth = 5
	var flag := MeshInstance3D.new()
	flag.name = "Flag"
	flag.mesh = pm
	flag.material_override = m
	flag.position = pole_at + Vector3(2.25, FLAG_POLE - 1.5, 0)
	flag.extra_cull_margin = 1.0
	b.add_child(flag)


## 위로 높이 오르는 연기 기둥(멀리서 보이게 크게). dark면 검은 연기(불탄 것).
static func _column(parent: Node3D, at: Vector3, dark: bool, strength: float = 1.0) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = int(48 * strength)
	p.lifetime = SMOKE_LIFE * (0.6 if dark else 1.0)
	p.preprocess = p.lifetime
	p.local_coords = false
	p.direction = Vector3(0.08, 1, 0.03)
	p.spread = 6.0
	p.gravity = Vector3(0.16, 0.04, 0.05)
	p.initial_velocity_min = SMOKE_SPEED * 0.85
	p.initial_velocity_max = SMOKE_SPEED * 1.15
	p.scale_amount_min = 0.8
	p.scale_amount_max = 1.3
	var curve := Curve.new()
	curve.max_value = 6.0
	curve.add_point(Vector2(0, 0.6))
	curve.add_point(Vector2(1, 5.5 if not dark else 3.5))
	p.scale_amount_curve = curve
	var g := Gradient.new()
	var c: Color = Color(0.08, 0.07, 0.07) if dark else Color(0.24, 0.23, 0.22)
	g.colors = PackedColorArray([Color(c, 0.0), Color(c, 0.8), Color(c, 0.5), Color(c, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.08, 0.6, 1.0])
	p.color_ramp = g
	var q := QuadMesh.new()
	q.size = Vector2(3.4, 3.4)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = HitFx._soft_dot()
	m.roughness = 1.0
	m.disable_receive_shadows = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	q.material = m
	p.mesh = q
	p.position = at
	parent.add_child(p)
	return p


## 불꽃 위로 튀는 작은 불똥.
static func _embers(parent: Node3D) -> void:
	var p := CPUParticles3D.new()
	p.amount = 18
	p.lifetime = 2.2
	p.preprocess = 2.2
	p.local_coords = false
	p.direction = Vector3(0, 1, 0)
	p.spread = 22.0
	p.gravity = Vector3(0.2, 0.6, 0)
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 2.6
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.0
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1.0, 0.7, 0.3, 1.0), Color(1.0, 0.35, 0.1, 0.0)])
	p.color_ramp = g
	var q := QuadMesh.new()
	q.size = Vector2(0.07, 0.07)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	q.material = m
	p.mesh = q
	p.position = Vector3(0, 1.0, 0)
	parent.add_child(p)


# ---------------------------------------------------------------- 부서짐

## 부서진 모습: kind는 &"vault"(id 무시)·&"house"(건물 id)·&"turret"(자리 번호). 그을리고 무너지고 검은 연기. 한 번만.
static func set_broken(village: Node3D, kind: StringName, id: String) -> void:
	var nm: String = "Vault"
	match kind:
		&"house":
			nm = "House_" + id
		&"turret":
			nm = "Turret_" + id
	var t := village.get_node_or_null(nm) as Node3D
	if t == null or t.has_meta("broken"):
		return
	t.set_meta("broken", true)
	var r := RandomNumberGenerator.new()
	r.seed = absi((nm + str(village.get_meta("profile", {}).get("name", ""))).hash()) + 9001
	var foot: Vector2 = t.get_meta("foot", Vector2(3.0, 3.0))
	var meshes: Array[MeshInstance3D] = []
	_meshes(t, meshes)
	var charred: Dictionary = {}
	for mi in meshes:
		_char(mi, charred)
	match kind:
		&"house":   # 지붕 높이의 조각 일부가 떨어져 나갔다
			for mi in meshes:
				var y: float = _local_of(mi, t).origin.y
				if y > 2.6 and r.randf() < 0.5:
					mi.visible = false
		&"turret":   # 받침에서 꺾여 기울었다
			var art := t.get_node_or_null("Art") as Node3D
			if art != null:
				art.rotation = Vector3(r.randf_range(-0.2, 0.2), r.randf() * TAU, 0.55 * (1.0 if r.randf() < 0.5 else -1.0))
				art.position.y = -0.25
		_:   # 창고: 뚜껑이 떨어져 옆에 뒹굴고 자루가 비었다
			var lid := t.get_node_or_null("Chest/Lid") as Node3D
			if lid != null:
				lid.position = Vector3(1.4, 0.35, 1.0)
				lid.rotation = Vector3(0.3, 0.9, 1.25)
			var sacks := t.get_node_or_null("Sacks") as Node3D
			if sacks != null:
				sacks.visible = false
	var ruin := Node3D.new()
	ruin.name = "Ruin"
	t.add_child(ruin)
	var dark := VillageBuilder.plain(Color(0.1, 0.085, 0.075), 0.95)
	var ember := VillageBuilder.glow(Color(1.0, 0.36, 0.1), 1.6)
	var n: int = 6 if kind == &"turret" else 14
	for i in n:
		var sz := Vector3(r.randf_range(0.25, 0.9), r.randf_range(0.08, 0.22), r.randf_range(0.12, 0.3))
		var at := Vector3(r.randf_range(-foot.x * 0.7, foot.x * 0.7), sz.y / 2.0, r.randf_range(-foot.y * 0.7, foot.y * 0.7))
		VillageBuilder.box(ruin, sz, at, dark, Vector3(0.0, r.randf() * TAU, r.randf_range(-0.25, 0.25)))
	for i in 3:
		VillageBuilder.box(ruin, Vector3(0.18, 0.1, 0.18), Vector3(r.randf_range(-foot.x * 0.4, foot.x * 0.4), 0.12, r.randf_range(-foot.y * 0.4, foot.y * 0.4)), ember)
	var o := OmniLight3D.new()
	o.light_color = Color(1.0, 0.4, 0.15)
	o.omni_range = 4.0
	o.light_energy = 0.6
	o.position = Vector3(0, 0.6, 0)
	ruin.add_child(o)
	_column(ruin, Vector3(r.randf_range(-0.5, 0.5), 1.2, 0.0), true, 0.6 if kind == &"turret" else 1.0)


static func _meshes(n: Node, out: Array[MeshInstance3D]) -> void:
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		if c.name != "Ruin":
			_meshes(c, out)


## top 기준 변환(트리 밖에서도).
static func _local_of(n: Node3D, top: Node3D) -> Transform3D:
	var xf: Transform3D = n.transform
	var p: Node = n.get_parent()
	while p != null and p != top and p is Node3D:
		xf = (p as Node3D).transform * xf
		p = p.get_parent()
	return xf


## 재질을 검게 그을린다(같은 재질은 같은 복사본). 셰이더 재질은 검은 덧칠(overlay)로.
static func _char(mi: MeshInstance3D, charred: Dictionary) -> void:
	if mi.material_override != null:
		var m2: Material = _charred(mi.material_override, charred)
		if m2 != null:
			mi.material_override = m2
		else:
			mi.material_overlay = _soot()
		return
	if mi.mesh == null:
		return
	for s in mi.mesh.get_surface_count():
		var base: Material = mi.get_active_material(s)
		var m2: Material = _charred(base, charred)
		if m2 != null:
			mi.set_surface_override_material(s, m2)
		else:
			mi.material_overlay = _soot()


static func _charred(base: Material, charred: Dictionary) -> Material:
	if not (base is BaseMaterial3D):
		return null
	if not charred.has(base):
		var c: BaseMaterial3D = (base as BaseMaterial3D).duplicate()
		c.albedo_color = c.albedo_color.darkened(0.72)
		c.emission_enabled = false
		charred[base] = c
	return charred[base]


static var _soot_mat: StandardMaterial3D = null


static func _soot() -> StandardMaterial3D:
	if _soot_mat == null:
		_soot_mat = StandardMaterial3D.new()
		_soot_mat.albedo_color = Color(0.03, 0.025, 0.02, 0.7)
		_soot_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_soot_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _soot_mat
