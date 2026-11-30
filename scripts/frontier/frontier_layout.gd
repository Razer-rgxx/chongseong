class_name FrontierLayout
extends RefCounted
## 변경 땅(마을 약탈 4단계, docs/village_raid.md)의 자리와 수치 한 곳(static const). 땅·꾸밈은 FrontierBuilder(모양팀), 흐름은 FrontierRaid, 장면은 frontier.gd.
## 칸 좌표, 원점 = 변경 땅 칸 (0,0), +x 동쪽, +y 남쪽. 북쪽 가운데(ENTRY)가 마을 남쪽 길로 이어진다.
## 마을 자리(SITES)는 남의 마을의 원점(마을 칸 (0,0))이다: 변경 땅 칸 = 자리 + 마을 칸.

const SCENE: String = "res://scenes/frontier/frontier.tscn"
const VILLAGE_PATH: String = "res://scenes/lobby/lobby.tscn"

## 땅 크기(칸).
const SIZE: Vector2i = Vector2i(200, 160)
## 마을 쪽 입구(FrontierBuilder에 주는 길 끝, 칸). 기울어진 문기둥이 y 3칸쯤에 선다.
const ENTRY: Vector2 = Vector2(100.0, 0.0)
## 마을에서 내려오면 서는 자리, 마을로 돌아가는 E 자리.
const START: Vector2 = Vector2(100.0, 6.0)
const EXIT_AT: Vector2 = Vector2(100.0, 3.0)

## 마을 자리 8곳(마을 원점, 칸). 마을 사각형(RaidLayout.SIZE 50×24)이 땅 안에 들고, 서로 14칸 넘게 떨어지고,
## 개울(땅 한가운데보다 조금 남쪽, 대략 y 78~108칸)을 비킨다. 입구에서 가까운 곳(7)부터 먼 남쪽 구석(4·5)까지.
const SITES: Array[Vector2] = [
	Vector2(8.0, 12.0), Vector2(142.0, 12.0),
	Vector2(8.0, 50.0), Vector2(142.0, 50.0),
	Vector2(8.0, 116.0), Vector2(142.0, 116.0),
	Vector2(75.0, 126.0), Vector2(75.0, 40.0),
]

## 짐승 무리(Rules.spawn_pack(id, def), 들판 PACKS와 같은 모양). id는 들판과 안 겹치게 fr_로 시작한다.
## 쓰러뜨리면 들판처럼 Meta.field_clear(같은 packs_cleared, 언덕 판이 끝나면 다시 선다).
const PACKS: Dictionary = {
	"fr_west": {"at": Vector2(24, 94), "wander": 3.5, "zone": 3, "foes": [[&"wolf", 2], [&"wraith", 2]]},
	"fr_wolves": {"at": Vector2(64, 104), "wander": 3.5, "zone": 3, "foes": [[&"wolf", 3], [&"archer", 1]]},
	"fr_ford": {"at": Vector2(106, 98), "wander": 4.0, "zone": 4, "foes": [[&"wraith", 2], [&"shield", 1], [&"charger", 1]]},
	"fr_east": {"at": Vector2(170, 94), "wander": 3.5, "zone": 4, "foes": [[&"archer", 2], [&"wraith", 2], [&"bomber", 1]]},
}

## 약탈에서 쓰러진 공격자가 깨는 자리: 털려던 마을의 남쪽 길 틈 밖(마을 칸, RaidLayout.ENTRY 아래).
const WAKE_OUT: Vector2 = Vector2(0.0, 5.0)
## 약탈에서 쓰러져 깨면 변경 땅 체력의 이 몫.
const WAKE_HP: float = 0.35
## 방어자 영주가 쥐는 검의 등급: 마을 단계(profile.tier)를 이 등급 안으로 자른다(그 등급의 첫 검).
const DEF_GRADE_MAX: int = 3
## 마을 안 서 있는 터렛의 몸(칸, lobby TURRET_BODY와 같다). 벽(wall)은 reach, 함정(trap)은 안 막는다.
const TURRET_BODY: float = 0.55
## 목책 줄을 막힘 사각형으로 넓히는 폭(칸, 마을과 같다).
const FENCE_GROW: float = 0.35
## 약탈 중 남쪽 길 틈으로 "걸어 나간다"고 보는 남쪽 입력(LordInput.move.y). 그보다 약하면 밀려 나가도 안으로 되돌린다.
const WALK_OUT: float = 0.3


## 이름 → 자리 번호(이름 해시, 찬 자리면 다음). taken: 자리 번호 → 아무 값. 다 찼으면 -1.
static func site_for(name: String, taken: Dictionary) -> int:
	var n: int = SITES.size()
	var h: int = posmod(_hash(name), n)
	for k in n:
		var i: int = (h + k) % n
		if not taken.has(i):
			return i
	return -1


## 기기·실행마다 같은 해시(djb2). String.hash()는 엔진 판마다 달라질 수 있어 쓰지 않는다.
static func _hash(s: String) -> int:
	var h: int = 5381
	for b in s.to_utf8_buffer():
		h = (h * 33 + b) & 0x7fffffff
	return h


static func site_rect(i: int) -> Rect2:
	return Rect2(SITES[i], RaidLayout.SIZE)


## 마을 칸 ↔ 변경 땅 칸.
static func to_village(p: Vector2, site: Vector2) -> Vector2:
	return p - site


static func to_frontier(p: Vector2, site: Vector2) -> Vector2:
	return p + site


## 마을에 "들어섰다": 둘레 목책(RaidVillage.FENCE) 안. 목책이 막아서 남쪽 길 틈으로만 들어온다.
static func in_village(p_village: Vector2) -> bool:
	return RaidVillage.FENCE.has_point(p_village)


## 방어자 영주의 검(마을 단계에 맞춘 등급의 첫 검).
static func defender_sword(d: GameData, profile: Dictionary) -> Sword:
	var g: int = clampi(int(profile.get("tier", 0)), 0, mini(DEF_GRADE_MAX, d.swords_by_grade.size() - 1))
	while g > 0 and d.swords_by_grade[g].is_empty():
		g -= 1
	if d.swords_by_grade[g].is_empty():
		return null
	var s := Sword.new(d.sword_by_id(d.swords_by_grade[g][0]), d)
	s.max_durability = -1.0
	s.durability = -1.0
	return s


## 남의 마을 하나의 막힘(마을 칸): 둘레 목책(남쪽 길 틈만 비움)·안쪽 목책(문만 비움)·늘 있는 집·지은 건물·창고·터렛.
## {rects: Array[Rect2], circles: [[가운데, 반지름], …]}. 그림(RaidVillage)과 같은 자리.
static func village_blockers(profile: Dictionary, d: GameData) -> Dictionary:
	var rects: Array[Rect2] = []
	var circles: Array = []
	var a: Vector2 = RaidVillage.FENCE.position
	var b: Vector2 = RaidVillage.FENCE.end
	var gx: float = RaidLayout.ENTRY.x
	var gap: float = RaidVillage.SOUTH_GAP_HALF
	var ix: float = RaidVillage.INNER_X
	var gy: float = RaidVillage.INNER_GATE.y
	var lines: Array = [
		[a, Vector2(b.x, a.y)], [Vector2(b.x, a.y), b], [a, Vector2(a.x, b.y)],
		[Vector2(a.x, b.y), Vector2(gx - gap, b.y)], [Vector2(gx + gap, b.y), b],
		[Vector2(ix, a.y), Vector2(ix, gy - 1.0)], [Vector2(ix, gy + 1.0), Vector2(ix, b.y)],
	]
	for l in lines:
		rects.append(Rect2(l[0], Vector2.ZERO).expand(l[1]).grow(FENCE_GROW))
	for c in RaidVillage.CORE_HOUSES:
		rects.append(_foot(c[0], c[1], c[2]))
	var built: Array = profile.get("built", [])
	for bd in d.buildings:
		if bd.kind == &"wall" or not (built.has(String(bd.id)) or built.has(bd.id)):
			continue
		rects.append(_foot(bd.plot, bd.size, bd.facing))
	rects.append(Rect2(RaidLayout.VAULT - Vector2(0.9, 0.7), Vector2(1.8, 1.4)))
	var defs: Dictionary = profile.get("defs", {})
	for k in defs:
		var i: int = int(str(k))
		var td: TurretData = d.turrets.get(StringName(str(defs[k])))
		if td == null or not RaidLayout.slot_ok(i):
			continue
		var act: StringName = Turrets.act_of(td)
		if act == Turrets.TRAP:
			continue
		circles.append([RaidLayout.SLOTS[i], td.reach if act == Turrets.WALL else TURRET_BODY])
	return {"rects": rects, "circles": circles}


## 집 발자국(칸): 크기(m)는 앞(facing)이 남북이면 그대로, 동서면 돌린다.
static func _foot(center: Vector2, size_m: Vector2, facing: Vector2) -> Rect2:
	var s: Vector2 = size_m / Grid.CELL
	if absf(facing.x) > absf(facing.y):
		s = Vector2(s.y, s.x)
	return Rect2(center - s / 2.0, s)


## 마을 막힘을 변경 땅 칸으로 옮긴다.
static func shift_blockers(blk: Dictionary, site: Vector2) -> Dictionary:
	var rects: Array[Rect2] = []
	for r in blk.rects:
		rects.append(Rect2((r as Rect2).position + site, (r as Rect2).size))
	var circles: Array = []
	for c in blk.circles:
		circles.append([(c[0] as Vector2) + site, c[1]])
	return {"rects": rects, "circles": circles}
