class_name SkillProbe
extends RefCounted
## 세기 시험(README 2-2): 검을 만들 때 기기에서 가짜 결투를 돌려 대본 기술이 실제로 얼마나 센지 잰다.
## 거리 3가지 × 시드 3개. 기술을 쓴 판과 빈 대본을 쓴 판(같은 시드)을 비교한다:
## 적 체력을 더 깎은 만큼(1 = 1점), 내 체력을 지킨 만큼(1 = 1.5점), 적을 묶은 초(1초 = 2.5/1.5점), 바로 이겼나.
## 가장 잘 먹힌 거리의 점수가 기술의 점수. 그 점수로 대가 무게와 재사용 대기를 정하고, 적 AI는 그 거리에서 쓴다.

const DISTS: Array[float] = [40.0, 110.0, 220.0]
const SEEDS: Array[int] = [11, 23, 37]
const TICKS: int = 540
const DATE: String = "2000-01-01"
const GUARD_PTS: float = 1.5
## 적 멈춤 1.5초 = 2.5점과 같게.
const BIND_PTS: float = 2.5 / 1.5

static var _base: Dictionary = {}


## 시험 결과: {score, dmg, guard, bind, win, dist}
static func measure(steps: Array, t: WeightTable) -> Dictionary:
	var best: Dictionary = {}
	for d: float in DISTS:
		var dmg: float = 0.0
		var guard: float = 0.0
		var bind: float = 0.0
		var wins: int = 0
		for sd: int in SEEDS:
			var w: Dictionary = _play(steps, d, sd)
			var key: String = "%d:%d" % [int(d), sd]
			if not _base.has(key):
				_base[key] = _play([], d, sd)
			var b: Dictionary = _base[key]
			dmg += float(w["foe_loss"]) - float(b["foe_loss"])
			guard += float(b["me_loss"]) - float(w["me_loss"])
			bind += (float(w["bound"]) - float(b["bound"])) / Battle.TICK_HZ
			if w["win"] and not b["win"]:
				wins += 1
		var n: float = SEEDS.size()
		var r: Dictionary = {"dmg": dmg / n, "guard": guard / n, "bind": bind / n, "win": wins * 2 > SEEDS.size(), "dist": d}
		r["score"] = r["dmg"] + r["guard"] * GUARD_PTS + r["bind"] * BIND_PTS
		if r["win"]:
			r["score"] = t.effect_points("win_now", 1)
		if best.is_empty() or float(r["score"]) > float(best["score"]) + 0.001:
			best = r
	for k: String in ["score", "dmg", "guard", "bind"]:
		best[k] = snappedf(maxf(0.0, float(best[k])) if k == "score" else float(best[k]), 0.1)
	return SwordData.Skill.clean_probe(best)


## 시험용 검: 기술 0 = 대본, 1·2 = 빈 대본, 대가 없음.
static func probe_sword(steps: Array) -> SwordData:
	var s: SwordData = SwordData.new()
	s.name = "시험 검"
	for i: int in 3:
		var sk: SwordData.Skill = SwordData.Skill.new()
		sk.name = "시험%d" % i
		sk.steps = steps if i == 0 else []
		sk.costs = [[]]
		sk.cost_names = [""]
		s.skills.append(sk)
	return s


## 한 판: 나는 처음에 기술을 한 번 쓰고 가만히, 적은 보통 AI(빈 기술).
static func _play(steps: Array, d: float, sd: int) -> Dictionary:
	var b: Battle = Battle.new(probe_sword(steps), SaveState.new(), sd, DATE, probe_sword([]))
	b.foe.x = b.me.x + d
	b.foe.face = -1
	# 기술이 나가는 것까지는 보장한다(끊기는지가 아니라 효과를 잰다). 두 판 다 같게.
	b.foe.stun_t = Battle.PLAYER_CAST + 2
	var bound: int = 0
	for k: int in TICKS:
		b.step({"skill": 0} if k == 0 else {})
		if b.over:
			break
		if b.foe.frozen or b.foe.stun_t > 0:
			bound += 1
	return {"foe_loss": b.foe.max_hp - b.foe.hp, "me_loss": b.me.max_hp - b.me.hp, "bound": bound, "win": b.over and b.won}


## 대본 기술의 대가를 시험 점수에 맞춘다. 판을 끝낼 만큼 세면 판 밖 대가만.
## 돌려주는 것: Balance.balance_costs와 같은 모양 + "probe".
static func balance(steps: Array, raw_costs: Array, t: WeightTable) -> Dictionary:
	var p: Dictionary = measure(steps, t)
	var wins: bool = bool(p["win"]) or float(p["score"]) >= t.max_effect_score
	if wins:
		p["score"] = t.effect_points("win_now", 1)
	var target: float = maxf(float(p["score"]), t.min_cost_score)
	var bal: Dictionary = Balance.balance_costs(target, wins, raw_costs, t, CostFit.for_steps(steps, wins))
	bal["probe"] = p
	return bal


## 화면용 한 줄: "시험: 적 체력 약 −6, 적 2초 묶음".
static func describe(p: Dictionary) -> String:
	if p.is_empty():
		return "시험 전"
	if bool(p.get("win", false)):
		return "시험: 즉시 승리"
	var parts: PackedStringArray = []
	var dmg: float = float(p.get("dmg", 0.0))
	var guard: float = float(p.get("guard", 0.0))
	var bind: float = float(p.get("bind", 0.0))
	if dmg >= 0.5:
		parts.append("적 체력 약 −%d" % roundi(dmg))
	if guard >= 0.5:
		parts.append("내 체력 약 %d 지킴" % roundi(guard))
	elif guard <= -0.5:
		parts.append("내 체력 약 −%d" % roundi(-guard))
	if bind >= 0.3:
		parts.append("적 %s초 묶음" % String.num(snappedf(bind, 0.5), 1).trim_suffix(".0"))
	if parts.is_empty():
		return "시험: 눈에 띄는 효과 없음"
	return "시험: " + ", ".join(parts)
