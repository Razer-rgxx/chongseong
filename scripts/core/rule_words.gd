class_name RuleWords
extends RefCounted
## 코드가 실행할 수 있는 규칙 낱말. AI가 준 낱말은 여기서 거르고, 숫자는 표의 범위로 자른다.
## 낱말 하나 = {"w": 낱말, "n": 숫자}. 숫자 없는 낱말(win_now, sword_crack)은 n = 1.

const EFFECTS: PackedStringArray = ["enemy_hp", "self_hp", "shield", "enemy_skip", "win_now", "teleport_behind"]
const COSTS: PackedStringArray = ["no_attack", "no_move", "stun", "self_hp", "next_fight_stun", "sword_crack"]
## 판 밖에 걸리는 대가. 판을 끝내는 효과(win_now)는 이것만 받는다.
const OUT_OF_FIGHT: PackedStringArray = ["next_fight_stun", "sword_crack"]
const FX_KINDS: PackedStringArray = ["slash", "burst", "beam", "rain", "swirl"]
## 실시간 싸움: 숫자 n을 초로 바꾸는 배수(낱말 n × 배수 = 초).
const SECONDS: Dictionary = {"shield": 2.0, "enemy_skip": 1.5, "no_attack": 2.0, "no_move": 2.0, "stun": 1.0, "next_fight_stun": 1.0}


## 시간 낱말의 초. 시간 낱말이 아니면 0.
static func seconds(word: String, n: int) -> float:
	return float(SECONDS.get(word, 0.0)) * n


static func _sec(word: String, n: int) -> String:
	return "%s초" % String.num(seconds(word, n), 1).trim_suffix(".0")


static func _word_and_n(raw: Variant) -> Array:
	if typeof(raw) != TYPE_DICTIONARY:
		return []
	var d: Dictionary = raw
	var w: Variant = d.get("word", d.get("w", null))
	if typeof(w) != TYPE_STRING:
		return []
	var n_raw: Variant = d.get("n", 1)
	var n: int = 1
	if typeof(n_raw) == TYPE_INT or typeof(n_raw) == TYPE_FLOAT:
		n = int(round(float(n_raw)))
	elif typeof(n_raw) == TYPE_STRING and String(n_raw).is_valid_float():
		n = int(round(String(n_raw).to_float()))
	return [String(w).strip_edges().to_lower(), n]


## 효과 낱말 하나를 거르고 자른다. 못 쓰는 것이면 빈 사전.
static func clamp_effect(raw: Variant, t: WeightTable) -> Dictionary:
	var wn: Array = _word_and_n(raw)
	if wn.is_empty() or not EFFECTS.has(wn[0]) or not t.effects.has(wn[0]):
		return {}
	var w: String = wn[0]
	var r: Vector2i = t.effect_range(w)
	var n: int = clampi(int(wn[1]), r.x, r.y)
	if n == 0:
		return {}
	return {"w": w, "n": n}


## 대가 낱말 하나를 거르고 자른다. self_hp 대가는 -N이든 N이든 "N만큼 잃는다"로 읽는다.
static func clamp_cost(raw: Variant, t: WeightTable) -> Dictionary:
	var wn: Array = _word_and_n(raw)
	if wn.is_empty() or not COSTS.has(wn[0]) or not t.costs.has(wn[0]):
		return {}
	var w: String = wn[0]
	var r: Vector2i = t.cost_range(w)
	var n: int = clampi(absi(int(wn[1])), r.x, r.y)
	return {"w": w, "n": n}


static func is_out_of_fight(word: String) -> bool:
	return OUT_OF_FIGHT.has(word)


static func describe_effect(e: Dictionary) -> String:
	var n: int = int(e.get("n", 1))
	match String(e.get("w", "")):
		"enemy_hp":
			return "적 체력 -%d" % n
		"self_hp":
			return ("내 체력 +%d" % n) if n > 0 else ("내 체력 %d" % n)
		"shield":
			return "%s 막기" % _sec("shield", n)
		"enemy_skip":
			return "적 %s 멈춤" % _sec("enemy_skip", n)
		"win_now":
			return "즉시 승리"
		"teleport_behind":
			return "적 등 뒤로 순간이동"
	return "?"


static func describe_cost(c: Dictionary) -> String:
	var n: int = int(c.get("n", 1))
	match String(c.get("w", "")):
		"no_attack":
			return "%s 동안 베기·기술 금지" % _sec("no_attack", n)
		"no_move":
			return "%s 동안 못 걸음" % _sec("no_move", n)
		"stun":
			return "%s 기절" % _sec("stun", n)
		"self_hp":
			return "내 체력 -%d" % n
		"next_fight_stun":
			return "다음 판 시작 %s 기절" % _sec("next_fight_stun", n)
		"sword_crack":
			return "검에 금(다른 기술 -1)"
	return "?"


static func describe_list(words: Array, is_cost: bool) -> String:
	var parts: PackedStringArray = []
	for x: Variant in words:
		var d: Dictionary = x
		parts.append(describe_cost(d) if is_cost else describe_effect(d))
	return ", ".join(parts)
