class_name EnemyAi
extends RefCounted
## 적 검객의 움직임(지어낸 패턴 없음): 거리를 재서 다가가기·물러서기·베기, 기술이 준비되면 쓴다.
## 기술은 쥔 검(다른 플레이어의 검 JSON)의 기술 3개뿐이고, 쓰기 전에 Battle이 예고(TELEGRAPH)를 건다.
## 랜덤은 Battle의 시드 rng만 쓴다.

const THINK_TICKS: int = 10
const SLASH_WAIT: int = 30
const SKILL_CHANCE: float = 0.3
const SLASH_CHANCE: float = 0.25
## 층마다 조금씩: 기술·베기를 더 자주, 더 빨리 판단(MAX_LEVEL에서 멈춤).
const LEVEL_SKILL: float = 0.02
const LEVEL_SLASH: float = 0.02
const MAX_LEVEL: int = 10
## 베기가 맞았을 때 다음 타로 잇는 확률(층마다 조금씩 더).
const COMBO_CHANCE: float = 0.35
const LEVEL_COMBO: float = 0.05
## 상대 시전이 이만큼(틱) 넘게 남았으면 끊으러 달려든다.
const CUT_IN: int = 20

## 층(1부터). Battle이 정한다.
var level: int = 1

var intent: String = "approach"
var think_t: int = 0
var slash_wait: int = 0


func think(b: Battle, rng: RandomNumberGenerator) -> Dictionary:
	var f: Fighter = b.foe
	var p: Fighter = b.me
	if b.over or not f.alive():
		return {}
	# 투명·어둠(대본): 나를 못 보면 제자리에서 두리번거린다
	if not b.foe_sees_me():
		return {} if f.busy() or f.locked() else {"face": f.face, "move": 0.0}
	var d: float = p.x - f.x
	var dist: float = absf(d)
	var dir: int = 1 if d >= 0.0 else -1
	# 내가 긴 시전으로 모으는 중이면 달려들어 끊는다
	if p.state == "windup" and p.windup_ticks - p.state_t > CUT_IN and not f.busy() and not f.locked():
		if dist <= f.reach() + 4.0 and f.can_attack():
			return {"face": dir, "slash": true}
		return {"face": dir, "move": float(dir)}
	slash_wait = maxi(0, slash_wait - 1)
	think_t -= 1
	if think_t <= 0:
		think_t = THINK_TICKS + rng.randi_range(0, maxi(2, 8 - _lv() / 2))
		if dist > f.reach() + 40.0:
			intent = "approach"
		elif dist < f.reach() * 0.5:
			intent = "retreat" if rng.randf() < 0.6 else "hold"
		else:
			intent = ["hold", "approach", "retreat", "hold"][rng.randi_range(0, 3)]
		if f.can_attack():
			# 대본 기술은 세기 시험에서 가장 잘 먹힌 거리 근처에서, 예전 기술은 가까이서
			var ready: Array[int] = []
			for i: int in f.cd.size():
				if f.cd[i] == 0 and _good_range(f.sword.skills[i], dist):
					ready.append(i)
			if not ready.is_empty() and rng.randf() < SKILL_CHANCE + LEVEL_SKILL * _lv():
				return {"face": dir, "skill": ready[rng.randi_range(0, ready.size() - 1)]}
	# 콤보: 베기가 맞았으면 이어지는 틱 바로 전에 한 번 정한다
	if f.state == "slash" and f.slash_hit and f.next_slash() != "" and f.state_t == int(f.slash_spec()["chain"]) - 2:
		if rng.randf() < COMBO_CHANCE + LEVEL_COMBO * _lv():
			return {"face": f.face, "slash": true}
	if f.busy() or f.locked():
		return {}
	var inp: Dictionary = {"face": dir, "move": 0.0}
	if dist <= f.reach() + 4.0 and slash_wait == 0 and f.can_attack() and rng.randf() < SLASH_CHANCE + LEVEL_SLASH * _lv():
		slash_wait = SLASH_WAIT
		inp["slash"] = true
		return inp
	match intent:
		"approach":
			inp["move"] = float(dir) if dist > f.reach() * 0.8 else 0.0
		"retreat":
			inp["move"] = -float(dir)
	return inp


## 1층 = 0, 그 위로 한 층마다 1(최대 MAX_LEVEL - 1).
func _lv() -> int:
	return clampi(level, 1, MAX_LEVEL) - 1


const PROBE_SLACK: float = 50.0


static func _good_range(sk: SwordData.Skill, dist: float) -> bool:
	if sk.legacy() or not sk.probe.has("dist"):
		return dist < Battle.SKILL_RANGE * 0.85
	return absf(dist - float(sk.probe["dist"])) < PROBE_SLACK
