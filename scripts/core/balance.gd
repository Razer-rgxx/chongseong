class_name Balance
extends RefCounted
## 무게 맞추기. 효과 점수를 재고, 대가 후보 3개가 저마다 그 점수에 맞도록 숫자를 늘리거나 줄이고,
## 그래도 모자라면 대가 낱말을 더 붙인다. 랜덤을 쓰지 않는다(같은 입력이면 같은 결과).

const CANDIDATES: int = 3
const MAX_EFFECT_WORDS: int = 3


static func effect_score(effects: Array, t: WeightTable) -> float:
	var s: float = 0.0
	for x: Variant in effects:
		var e: Dictionary = x
		s += t.effect_points(String(e["w"]), int(e["n"]))
	return s


static func cost_score(words: Array, t: WeightTable) -> float:
	var s: float = 0.0
	for x: Variant in words:
		var c: Dictionary = x
		s += t.cost_points(String(c["w"]), int(c["n"]))
	return s


## 효과 목록을 거르고, 같은 낱말은 합치고, 점수가 너무 크면 숫자를 줄인다.
static func clean_effects(raw_effects: Array, t: WeightTable) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var by_word: Dictionary = {}
	for raw: Variant in raw_effects:
		var e: Dictionary = RuleWords.clamp_effect(raw, t)
		if e.is_empty():
			continue
		if e["w"] == "win_now":
			# 판을 끝내는 효과는 혼자 둔다.
			return [{"w": "win_now", "n": 1}]
		if by_word.has(e["w"]):
			var prev: Dictionary = by_word[e["w"]]
			var r: Vector2i = t.effect_range(String(e["w"]))
			prev["n"] = clampi(int(prev["n"]) + int(e["n"]), r.x, r.y)
		elif out.size() < MAX_EFFECT_WORDS:
			by_word[e["w"]] = e
			out.append(e)
	out = out.filter(func(e: Dictionary) -> bool: return int(e["n"]) != 0)
	if out.is_empty():
		out.append({"w": "enemy_hp", "n": 2})
	# 일반 효과는 점수 위를 넘지 않게: 가장 무거운 낱말부터 한 칸씩 줄인다.
	var guard: int = 0
	while effect_score(out, t) > t.max_effect_score and guard < 100:
		guard += 1
		var best: int = -1
		var best_pts: float = -INF
		for i: int in out.size():
			var pts: float = t.effect_points(String(out[i]["w"]), int(out[i]["n"]))
			if pts > best_pts:
				best_pts = pts
				best = i
		var n: int = int(out[best]["n"]) - 1
		if n <= 0:
			out.remove_at(best)
		else:
			out[best]["n"] = n
	return out


## 판을 끝내는 효과에 판 안 대가가 오면 판 밖 대가로 바꾼다.
static func _to_out_of_fight(c: Dictionary, t: WeightTable) -> Dictionary:
	match String(c["w"]):
		"no_attack", "no_move", "stun":
			var r: Vector2i = t.cost_range("next_fight_stun")
			return {"w": "next_fight_stun", "n": clampi(int(c["n"]), r.x, r.y)}
		"self_hp":
			return {"w": "sword_crack", "n": 1}
	return c


static func _n_options(word: String, t: WeightTable) -> Array[int]:
	var r: Vector2i = t.cost_range(word)
	var a: Array[int] = []
	for n: int in range(r.x, r.y + 1):
		a.append(n)
	return a


## 후보 하나: 첫 낱말(AI가 고른 것)은 꼭 두고, 숫자와 덧붙일 낱말을 골라 target에 가장 가깝게.
static func fit_candidate(primary: Dictionary, pool: PackedStringArray, target: float, t: WeightTable) -> Array[Dictionary]:
	var others: PackedStringArray = []
	for w: String in pool:
		if w != primary["w"]:
			others.append(w)
	var subsets: Array = [[]]
	for i: int in others.size():
		subsets.append([others[i]])
	if t.max_extra_costs >= 2:
		for i: int in others.size():
			for j: int in range(i + 1, others.size()):
				subsets.append([others[i], others[j]])
	var best: Array[Dictionary] = [primary.duplicate()]
	var best_pen: float = INF
	var ai_n: int = int(primary["n"])
	for sub: Variant in subsets:
		var words: Array = [String(primary["w"])]
		words.append_array(sub)
		var opts: Array = []
		for w: Variant in words:
			opts.append(_n_options(String(w), t))
		var idx: Array[int] = []
		idx.resize(words.size())
		idx.fill(0)
		while true:
			var cand: Array[Dictionary] = []
			for k: int in words.size():
				cand.append({"w": words[k], "n": opts[k][idx[k]]})
			var diff: float = absf(cost_score(cand, t) - target)
			var pen: float = diff * 10.0 + float(words.size() - 1) * 3.0 + absf(float(int(cand[0]["n"]) - ai_n)) * 0.5
			if pen < best_pen - 0.0001:
				best_pen = pen
				best = cand
			# 다음 숫자 조합
			var k2: int = words.size() - 1
			while k2 >= 0:
				idx[k2] += 1
				if idx[k2] < opts[k2].size():
					break
				idx[k2] = 0
				k2 -= 1
			if k2 < 0:
				break
	return best


## 기술 하나의 효과와 대가 후보를 맞춘다.
## 돌려주는 것: {"effects": [...], "costs": [[...], [...], [...]], "src": [후보마다 AI 대가 번호, 코드가 채운 것은 -1], "effect_score": f}
static func balance_skill(raw_effects: Array, raw_costs: Array, t: WeightTable) -> Dictionary:
	var effects: Array[Dictionary] = clean_effects(raw_effects, t)
	var wins: bool = effects.size() == 1 and effects[0]["w"] == "win_now"
	var fit: PackedStringArray = CostFit.for_steps(SkillScript.from_effects(effects), wins)
	var out: Dictionary = balance_costs(maxf(effect_score(effects, t), t.min_cost_score), wins, raw_costs, t, fit)
	out["effects"] = effects
	out["effect_score"] = effect_score(effects, t)
	return out


## 대가 후보(최대 3개)를 target 점수에 맞춘다(효과 낱말 기술·대본 기술 같이 쓴다). wins면 판 밖 대가만.
## fit: 기술 능력에 어울리는 대가 낱말(CostFit). 주면 AI 대가도 그 안의 것만 받고, 모자라면 그 안에서 채운다.
## 돌려주는 것: {"costs": [[...], ...], "src": [후보마다 AI 대가 번호, 코드가 채운 것은 -1]}
static func balance_costs(target: float, wins: bool, raw_costs: Array, t: WeightTable, fit: PackedStringArray = []) -> Dictionary:
	var pool: PackedStringArray = RuleWords.OUT_OF_FIGHT if wins else RuleWords.COSTS
	if not fit.is_empty():
		pool = fit
	var primaries: Array[Dictionary] = []
	var src: Array[int] = []
	for ri: int in raw_costs.size():
		if primaries.size() >= CANDIDATES:
			break
		var c: Dictionary = RuleWords.clamp_cost(raw_costs[ri], t)
		if c.is_empty():
			continue
		if wins:
			c = _to_out_of_fight(c, t)
		if not pool.has(String(c["w"])):
			continue
		var dup: bool = false
		for p: Dictionary in primaries:
			if p["w"] == c["w"]:
				dup = true
		if dup:
			continue
		primaries.append(c)
		src.append(ri)
	# 모자라면 아직 안 쓴 낱말로 채운다(정해진 순서).
	for w: String in pool:
		if primaries.size() >= CANDIDATES:
			break
		var used: bool = false
		for p: Dictionary in primaries:
			if p["w"] == w:
				used = true
		if not used:
			primaries.append({"w": w, "n": t.cost_range(w).x})
			src.append(-1)
	var costs: Array = []
	for p: Dictionary in primaries:
		var cand: Array[Dictionary] = fit_candidate(p, pool, target, t)
		if absf(cost_score(cand, t) - target) > t.tolerance:
			# 줄일 수 없을 만큼 무거운 낱말(예: 약한 기술에 검의 금)이면 더 가벼운 낱말로 바꾼다.
			for w: String in pool:
				if w == p["w"]:
					continue
				var alt: Array[Dictionary] = fit_candidate({"w": w, "n": t.cost_range(w).x}, pool, target, t)
				if absf(cost_score(alt, t) - target) < absf(cost_score(cand, t) - target) - 0.0001:
					cand = alt
		costs.append(cand)
	return {"costs": costs, "src": src}
