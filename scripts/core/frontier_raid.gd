class_name FrontierRaid
extends RefCounted
## 변경 땅의 약탈 흐름(마을 약탈 4단계, docs/village_raid.md "한 바퀴" 3~6). 노드 없이 돌아 테스트한다.
## 1) place: 판(RaidBoard)에서 받은 마을 기록을 FrontierLayout.site_for로 자리에 앉힌다(내 마을·방패 중인 마을은 빼고, 이름 순서로).
## 2) watch: 변경 땅 Rules가 도는 동안 틱마다 영주 자리를 본다. 어떤 마을 목책 안에 들어서면 entered, call_time초 뒤 참(그 동안 나가면 left로 취소).
## 3) begin: 새 Rules 하나로 RaidFight(결투 위)를 연다. 공격자(자리 1)는 들어온 자리(마을 칸)에서 시작하고, 방어자(자리 0)는 5단계까지 가만히 선다.
##    싸움 동안 변경 땅 Rules는 멈추고 Grid.size는 마을 크기다(장면이 끝나면 되돌린다).
## 4) step: 틱마다 rules.step_duel(빈 입력, 내 입력) → fight.step(dt) → 공격자를 마을 막힘(목책·집·살아 있는 벽) 밖으로 민다.
## 5) RaidFight.over → ended(마을 번호, 결과). 막지 못했으면 그 마을은 털린 것(raided)이라 이번 방문에 다시 안 든다.
## 랜덤은 쓰지 않는다(새 Rules의 시드는 장면이 변경 땅 Rules.rng에서 받아 준다).

signal entered(i: int)
signal left(i: int)
signal started(i: int)
signal ended(i: int, result: Dictionary)

## 이 세션의 약탈 판. 처음 부르면 시험 마을 셋을 넣은 LocalRaidBoard(온라인은 5단계).
static var _board: RaidBoard = null

var d: GameData
## 선 마을: {profile, slot(자리 번호), site(원점 칸), raided, blk(마을 칸 막힘)}
var villages: Array[Dictionary] = []
var inside: int = -1
var wait: float = 0.0
## 싸움 중이면 그 Rules·RaidFight·마을 번호. 아니면 null·-1.
var rules: Rules = null
var fight: RaidFight = null
var at: int = -1
var result: Dictionary = {}


static func board(d: GameData) -> RaidBoard:
	if _board == null:
		var b := LocalRaidBoard.new()
		b.fill_test(d)
		_board = b
	return _board


func _init(p_d: GameData) -> void:
	d = p_d


## 마을 기록들을 자리에 앉힌다. 이름 순서로 앉혀 누가 보든 같은 자리다.
func place(profiles: Array, me: String, now: int) -> void:
	villages.clear()
	var list: Array = profiles.filter(func(p: Dictionary) -> bool: return str(p.get("name", "")) != me and not RaidLoot.shielded(p, now))
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.name) < str(b.name))
	var taken: Dictionary = {}
	for p in list:
		var i: int = FrontierLayout.site_for(str(p.name), taken)
		if i < 0:
			break
		taken[i] = true
		villages.append({"profile": p, "slot": i, "site": FrontierLayout.SITES[i], "raided": false, "blk": FrontierLayout.village_blockers(p, d)})


## 변경 땅 칸의 막힘(모든 마을). 장면이 땅의 막힘에 더해 Rules.set_blockers와 영주 밀어내기에 쓴다.
func blockers() -> Dictionary:
	var rects: Array[Rect2] = []
	var circles: Array = []
	for v in villages:
		var s: Dictionary = FrontierLayout.shift_blockers(v.blk, v.site)
		rects.append_array(s.rects)
		circles.append_array(s.circles)
	return {"rects": rects, "circles": circles}


## 영주가 선 마을 번호(털린 마을은 빼고). 없으면 -1.
func village_at(p: Vector2) -> int:
	for i in villages.size():
		var v: Dictionary = villages[i]
		if not v.raided and FrontierLayout.in_village(FrontierLayout.to_village(p, v.site)):
			return i
	return -1


## 틱마다(변경 땅 Rules가 도는 동안). call_time이 다 되면 참: 장면이 begin을 부른다.
func watch(p: Vector2, dt: float) -> bool:
	if fight != null:
		return false
	var i: int = village_at(p)
	if i != inside:
		if inside >= 0:
			left.emit(inside)
		inside = i
		wait = d.raid.call_time
		if i >= 0:
			entered.emit(i)
	if inside < 0:
		return false
	wait -= dt
	return wait <= 0.0


## 약탈을 연다. att: 공격자의 검, p: 공격자의 변경 땅 칸, seed_value: 새 Rules의 시드.
func begin(att: Sword, p: Vector2, seed_value: int) -> void:
	if inside < 0:
		return
	at = inside
	var v: Dictionary = villages[at]
	Grid.size = Vector2i(RaidLayout.SIZE)
	rules = Rules.new(d, seed_value)
	Grid.size = Vector2i(RaidLayout.SIZE)   # Rules.new가 언덕 크기로 되돌린다
	result = {}
	fight = RaidFight.new(rules, d, v.profile)
	fight.over.connect(_on_over)
	fight.start(FrontierLayout.defender_sword(d, v.profile), att, FrontierLayout.to_village(p, v.site))
	rules.duel_timer = 0.0   # 부르는 시간(call_time)을 이미 기다렸다: 다음 틱부터 싸운다
	started.emit(at)


## 싸움 한 틱. 방어자는 빈 입력(5단계에서 사람이 된다).
func step(att_input: LordInput) -> void:
	if fight == null or fight.done:
		return
	var A: LordState = rules.lords[RaidFight.ATT]
	var was_in: bool = FrontierLayout.in_village(A.pos)
	rules.step_duel(LordInput.new(), att_input)
	A.pos = keep_in(A.pos, was_in, att_input)
	A.pos = push(A.pos, A.airborne())
	fight.step(rules.dt)


## 목책을 넘어 밀려 나가지 않게(터렛·방어병의 밀기): 목책 안에 있다가 밖으로 나왔는데, 남쪽 길 틈으로 걸어 나가는 게 아니면 안으로 되돌린다.
## 빠져나감(RaidFight의 가장자리)은 틈으로 제 발로 걸어 나갈 때만 센다.
func keep_in(p: Vector2, was_in: bool, inp: LordInput) -> Vector2:
	if not was_in or FrontierLayout.in_village(p):
		return p
	var gap: bool = absf(p.x - RaidLayout.ENTRY.x) <= RaidVillage.SOUTH_GAP_HALF
	if gap and inp != null and inp.move.y > FrontierLayout.WALK_OUT:
		return p
	var m := Vector2(FrontierLayout.FENCE_GROW + Blockers.BODY, FrontierLayout.FENCE_GROW + Blockers.BODY)
	return p.clamp(RaidVillage.FENCE.position + m, RaidVillage.FENCE.end - m)


## 싸우는 마을의 막힘 밖으로 민다(마을 칸): 목책·집·창고·터렛 몸, 부서지지 않은 벽.
func push(p: Vector2, airborne: bool = false) -> Vector2:
	if at < 0:
		return p
	var blk: Dictionary = villages[at].blk
	var circles: Array = []
	for c in blk.circles:
		if not _broken_at(c[0]):
			circles.append(c)
	return Blockers.push_out(p, blk.rects, circles, [], [], airborne)


func _broken_at(pos: Vector2) -> bool:
	for t in fight.turrets:
		if (t.pos as Vector2) == pos:
			return (t.e as Enemy).dead
	return false


func _on_over(res: Dictionary) -> void:
	result = res
	if not bool(res.defended):
		villages[at].raided = true
	ended.emit(at, res)


## 싸움이 끝난 뒤 공격자가 설 변경 땅 칸: 쓰러졌으면 그 마을 남쪽 길 틈 밖, 아니면 선 자리.
func back_to() -> Vector2:
	var v: Dictionary = villages[at]
	if bool(result.get("defended", false)):
		return FrontierLayout.to_frontier(RaidLayout.ENTRY + FrontierLayout.WAKE_OUT, v.site)
	return FrontierLayout.to_frontier(rules.lords[RaidFight.ATT].pos, v.site)


## 싸움을 걷는다(장면이 결과를 다 쓴 뒤). Grid.size는 장면이 되돌린다.
func close() -> void:
	rules = null
	fight = null
	at = -1
	inside = -1
	wait = 0.0
