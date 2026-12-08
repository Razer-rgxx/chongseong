class_name EnemyAi
extends RefCounted
## 적 검객의 움직임(지어낸 패턴 없음): 거리를 재서 다가가기·물러서기·베기, 기술이 준비되면 쓴다.
## 기술은 쥔 검(다른 플레이어의 검 JSON)의 기술 3개뿐이고, 쓰기 전에 Battle이 예고(TELEGRAPH)를 건다.
## 랜덤은 Battle의 시드 rng만 쓴다.

const THINK_TICKS: int = 10
const SLASH_WAIT: int = 30
const SKILL_CHANCE: float = 0.3
const SLASH_CHANCE: float = 0.25

var intent: String = "approach"
var think_t: int = 0
var slash_wait: int = 0


func think(b: Battle, rng: RandomNumberGenerator) -> Dictionary:
	var f: Fighter = b.foe
	var p: Fighter = b.me
	if b.over or not f.alive():
		return {}
	var d: float = p.x - f.x
	var dist: float = absf(d)
	var dir: int = 1 if d >= 0.0 else -1
	slash_wait = maxi(0, slash_wait - 1)
	think_t -= 1
	if think_t <= 0:
		think_t = THINK_TICKS + rng.randi_range(0, 8)
		if dist > f.reach() + 40.0:
			intent = "approach"
		elif dist < f.reach() * 0.5:
			intent = "retreat" if rng.randf() < 0.6 else "hold"
		else:
			intent = ["hold", "approach", "retreat", "hold"][rng.randi_range(0, 3)]
		if f.can_attack() and dist < Battle.SKILL_RANGE * 0.85:
			var ready: Array[int] = []
			for i: int in f.cd.size():
				if f.cd[i] == 0:
					ready.append(i)
			if not ready.is_empty() and rng.randf() < SKILL_CHANCE:
				return {"face": dir, "skill": ready[rng.randi_range(0, ready.size() - 1)]}
	if f.busy() or f.locked():
		return {}
	var inp: Dictionary = {"face": dir, "move": 0.0}
	if dist <= f.reach() + 4.0 and slash_wait == 0 and f.can_attack() and rng.randf() < SLASH_CHANCE:
		slash_wait = SLASH_WAIT
		inp["slash"] = true
		return inp
	match intent:
		"approach":
			inp["move"] = float(dir) if dist > f.reach() * 0.8 else 0.0
		"retreat":
			inp["move"] = -float(dir)
	return inp
