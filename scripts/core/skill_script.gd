class_name SkillScript
extends RefCounted
## 기술 대본(README 2-2): AI가 쓴 JSON 동작 목록을 검사해 실행해도 되는 모양으로만 남긴다.
## 모르는 동작·값은 버리고, 숫자는 범위로 자르고, 한도(동작 40개, 겹침 4단, repeat 20번, every 0.1초 이상)를 지킨다.
## 실행은 Battle(ScriptRunner)이 한다. 여기는 글자와 숫자만 다룬다(코드를 실행하지 않는다).

const MAX_STEPS: int = 40
const MAX_DEPTH: int = 4
const MAX_REPEAT: int = 20
const MIN_EVERY: float = 0.1
## 한 기술이 도는 시간, 물체 수명(초).
const MAX_SEC: float = 10.0
const MAX_OBJECTS: int = 12
const MAX_LIFE: float = 10.0
const SAY_MAX: int = 20

const OPS: PackedStringArray = ["set", "add", "move", "damage", "heal", "wait", "repeat", "if", "spawn", "rule", "fx", "say"]
const WHO: PackedStringArray = ["me", "foe", "both", "it", "hit"]
## 검객 값: [최소, 최대]. set은 이 범위로, add는 ±(최대-최소)로 자른다.
const FIGHTER_FIELDS: Dictionary = {
	"x": [0.0, 1280.0], "y": [-240.0, 0.0], "vx": [-12.0, 12.0], "vy": [-12.0, 12.0], "face": [-1.0, 1.0],
	"speed": [0.0, 3.0], "gravity": [-2.0, 3.0], "time": [0.0, 2.0], "size": [0.4, 2.5], "visible": [0.0, 1.0],
	"stun": [0.0, 6.0], "shield": [0.0, 6.0], "invuln": [0.0, 3.0], "no_move": [0.0, 10.0], "no_attack": [0.0, 10.0],
}
## 시간(sec)을 주면 그 뒤 원래대로 돌아가는 값(배수·보임).
const TIMED_FIELDS: PackedStringArray = ["speed", "gravity", "time", "size", "visible"]
## 그 자체가 시간(초)인 값: set은 "더 긴 쪽", add는 더한다.
const TIMER_FIELDS: PackedStringArray = ["stun", "shield", "invuln", "no_move", "no_attack"]
const OBJECT_FIELDS: Dictionary = {"x": [0.0, 1280.0], "y": [-400.0, 40.0], "vx": [-12.0, 12.0], "vy": [-12.0, 12.0], "size": [0.3, 3.0]}
const HP_MAX: int = 10
const RULES: Dictionary = {
	"turns": [], "time": [0.0, 2.0], "gravity": [-2.0, 3.0], "walls": [120.0, 1200.0], "flip": [], "dark": [],
}
const CONDS: PackedStringArray = ["dist", "my_hp", "foe_hp", "rand", "hit", "foe_facing", "foe_near_wall"]
const NEAR_MAX: float = 400.0
const POS_DX: float = 400.0
const POS_DY: float = 240.0


## JSON 글(AI가 문자열로 준 대본)이나 이미 읽은 목록을 받아 검사한 대본을 돌려준다. 못 쓰면 빈 배열.
static func parse(raw: Variant) -> Array:
	var v: Variant = raw
	if typeof(v) == TYPE_STRING:
		v = ForgePrompt.parse_json(String(v))
	if typeof(v) == TYPE_DICTIONARY and typeof((v as Dictionary).get("steps")) == TYPE_ARRAY:
		v = (v as Dictionary)["steps"]
	if typeof(v) != TYPE_ARRAY:
		return []
	var budget: Array[int] = [MAX_STEPS]
	return _steps(v, 1, budget)


## 동작 수(겹친 것까지).
static func count(steps: Array) -> int:
	var n: int = 0
	for s: Variant in steps:
		var d: Dictionary = s
		n += 1
		for k: String in ["steps", "then", "else"]:
			if d.has(k):
				n += count(d[k])
		for k: String in ["every", "touch"]:
			if typeof(d.get(k)) == TYPE_DICTIONARY:
				n += count((d[k] as Dictionary)["steps"])
	return n


## 겹친 깊이(맨 위 = 1).
static func depth(steps: Array) -> int:
	var deepest: int = 0
	for s: Variant in steps:
		var d: Dictionary = s
		var inner: int = 0
		for k: String in ["steps", "then", "else"]:
			if d.has(k):
				inner = maxi(inner, depth(d[k]))
		for k: String in ["every", "touch"]:
			if typeof(d.get(k)) == TYPE_DICTIONARY:
				inner = maxi(inner, depth((d[k] as Dictionary)["steps"]))
		deepest = maxi(deepest, 1 + inner)
	return deepest


static func _steps(raw: Variant, level: int, budget: Array[int]) -> Array:
	var out: Array = []
	if typeof(raw) != TYPE_ARRAY or level > MAX_DEPTH:
		return out
	for x: Variant in raw:
		if budget[0] <= 0:
			break
		if typeof(x) != TYPE_DICTIONARY:
			continue
		var s: Dictionary = _step(x, level, budget)
		if not s.is_empty():
			out.append(s)
	return out


static func _num(d: Dictionary, key: String, lo: float, hi: float, fallback: float) -> float:
	var v: Variant = d.get(key, null)
	if typeof(v) == TYPE_STRING and String(v).is_valid_float():
		v = String(v).to_float()
	if typeof(v) != TYPE_INT and typeof(v) != TYPE_FLOAT:
		return fallback
	var f: float = float(v)
	if is_nan(f) or is_inf(f):
		return fallback
	return clampf(f, lo, hi)


static func _has_num(d: Dictionary, key: String) -> bool:
	var v: Variant = d.get(key, null)
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT or (typeof(v) == TYPE_STRING and String(v).is_valid_float())


static func _word(d: Dictionary, key: String) -> String:
	var v: Variant = d.get(key, null)
	return String(v).strip_edges().to_lower() if typeof(v) == TYPE_STRING else ""


static func _who(d: Dictionary, fallback: String) -> String:
	var w: String = _word(d, "who")
	return w if WHO.has(w) else fallback


## 자리: {"rel": 누구, "dx": 보는 쪽으로 몇 칸, "dy": 위(-)·아래, "side": "front"|"back"}
static func _pos(raw: Variant, fallback_rel: String) -> Dictionary:
	var d: Dictionary = raw if typeof(raw) == TYPE_DICTIONARY else {}
	var rel: String = _word(d, "rel")
	if not rel in ["me", "foe", "it", "hit"]:
		rel = fallback_rel
	var side: String = _word(d, "side")
	if side != "back":
		side = "front"
	return {"rel": rel, "dx": snappedf(_num(d, "dx", -POS_DX, POS_DX, 0.0), 0.01),
		"dy": snappedf(_num(d, "dy", -POS_DY, POS_DY, 0.0), 0.01), "side": side}


static func _sec(d: Dictionary, key: String, lo: float, fallback: float) -> float:
	return snappedf(_num(d, key, lo, MAX_SEC, fallback), 0.01)


static func _near(out: Dictionary, d: Dictionary) -> void:
	if _has_num(d, "near"):
		var n: float = _num(d, "near", 0.0, NEAR_MAX, 0.0)
		if n > 0.0:
			out["near"] = snappedf(n, 0.01)


static func _step(d: Dictionary, level: int, budget: Array[int]) -> Dictionary:
	var op: String = _word(d, "do")
	if op.is_empty():
		op = _word(d, "op")
	if not OPS.has(op):
		return {}
	budget[0] -= 1
	var out: Dictionary = {"do": op}
	match op:
		"set", "add":
			var who: String = _who(d, "me")
			var field: String = _word(d, "field")
			if field == "hp":
				# 체력은 피해·회복으로만(막기·회피 판정을 거치게)
				if op != "add" or not _has_num(d, "value"):
					return {}
				var v: int = roundi(_num(d, "value", -HP_MAX, HP_MAX, 0.0))
				if v == 0:
					return {}
				out = {"do": "damage" if v < 0 else "heal", "who": who, "n": absi(v)}
				_near(out, d)
				return out
			var ranges: Dictionary = OBJECT_FIELDS if who == "it" else FIGHTER_FIELDS
			if not ranges.has(field):
				return {}
			if not _has_num(d, "value") and typeof(d.get("value")) != TYPE_BOOL:
				return {}
			var r: Array = ranges[field]
			var value: float
			if typeof(d.get("value")) == TYPE_BOOL:
				value = 1.0 if bool(d["value"]) else 0.0
			elif op == "set":
				value = _num(d, "value", float(r[0]), float(r[1]), float(r[0]))
			else:
				var span: float = float(r[1]) - float(r[0])
				value = _num(d, "value", -span, span, 0.0)
			if field == "face":
				if op == "add":
					return {}
				value = -1.0 if value < 0.0 else 1.0
			if field == "visible":
				if op == "add":
					return {}
				value = 1.0 if value >= 0.5 else 0.0
			out["who"] = who
			out["field"] = field
			out["value"] = snappedf(value, 0.01)
			if TIMED_FIELDS.has(field) and _has_num(d, "sec"):
				out["sec"] = _sec(d, "sec", 0.05, 1.0)
			_near(out, d)
		"move":
			out["who"] = _who(d, "me")
			out["to"] = _pos(d.get("to", d.get("at")), "me")
			out["blink"] = bool(d.get("blink", false)) if typeof(d.get("blink")) == TYPE_BOOL else false
			out["speed"] = snappedf(_num(d, "speed", 1.0, 12.0, 6.0), 0.01)
			_near(out, d)
		"damage", "heal":
			out["who"] = _who(d, "foe" if op == "damage" else "me")
			if op == "damage" and typeof(d.get("n")) == TYPE_STRING and String(d["n"]).strip_edges().to_lower() == "all":
				out["n"] = "all"
			else:
				out["n"] = roundi(_num(d, "n", 1.0, HP_MAX, 1.0))
			_near(out, d)
		"wait":
			out["sec"] = _sec(d, "sec", 0.0, 0.5)
		"repeat":
			out["times"] = roundi(_num(d, "times", 1.0, MAX_REPEAT, 1.0))
			out["every"] = _sec(d, "every", MIN_EVERY, MIN_EVERY)
			out["steps"] = _steps(d.get("steps", []), level + 1, budget)
			if (out["steps"] as Array).is_empty():
				return {}
		"if":
			var c: Dictionary = d.get("cond", {}) if typeof(d.get("cond")) == TYPE_DICTIONARY else {}
			var what: String = _word(c, "what")
			if not CONDS.has(what):
				return {}
			var cond: Dictionary = {"what": what}
			if what in ["hit", "foe_facing", "foe_near_wall"]:
				cond["is"] = bool(c.get("is", true)) if typeof(c.get("is")) == TYPE_BOOL else true
			elif _has_num(c, "lt"):
				cond["lt"] = snappedf(_num(c, "lt", -2000.0, 2000.0, 0.0), 0.01)
			elif _has_num(c, "gt"):
				cond["gt"] = snappedf(_num(c, "gt", -2000.0, 2000.0, 0.0), 0.01)
			else:
				return {}
			out["cond"] = cond
			out["then"] = _steps(d.get("then", []), level + 1, budget)
			out["else"] = _steps(d.get("else", []), level + 1, budget)
			if (out["then"] as Array).is_empty() and (out["else"] as Array).is_empty():
				return {}
		"spawn":
			out["look"] = String(d.get("look", "")).strip_edges().substr(0, 24) if typeof(d.get("look")) == TYPE_STRING else ""
			out["at"] = _pos(d.get("at"), "me")
			out["size"] = snappedf(_num(d, "size", 0.3, 3.0, 1.0), 0.01)
			out["life"] = snappedf(_num(d, "life", 0.1, MAX_LIFE, 3.0), 0.01)
			out["vx"] = snappedf(_num(d, "vx", -12.0, 12.0, 0.0), 0.01)
			out["vy"] = snappedf(_num(d, "vy", -12.0, 12.0, 0.0), 0.01)
			var tw: String = _word(d, "toward")
			if tw in ["me", "foe"]:
				out["toward"] = tw
				out["speed"] = snappedf(_num(d, "speed", 0.5, 12.0, 4.0), 0.01)
			out["hp"] = roundi(_num(d, "hp", 0.0, HP_MAX, 0.0))
			if typeof(d.get("every")) == TYPE_DICTIONARY:
				var ev: Dictionary = d["every"]
				var st: Array = _steps(ev.get("steps", []), level + 1, budget)
				if not st.is_empty():
					out["every"] = {"sec": _sec(ev, "sec", MIN_EVERY, 1.0), "steps": st}
			if typeof(d.get("touch")) == TYPE_DICTIONARY:
				var tc: Dictionary = d["touch"]
				var st2: Array = _steps(tc.get("steps", []), level + 1, budget)
				if not st2.is_empty():
					var tw2: String = _word(tc, "who")
					out["touch"] = {"who": tw2 if tw2 in ["foe", "me", "both"] else "foe", "steps": st2,
						"once": bool(tc.get("once", true)) if typeof(tc.get("once")) == TYPE_BOOL else true}
		"rule":
			var name: String = _word(d, "name")
			if not RULES.has(name):
				return {}
			out["name"] = name
			out["sec"] = _sec(d, "sec", 0.1, 3.0)
			var rr: Array = RULES[name]
			if not rr.is_empty():
				var dflt: float = 0.5 if name == "time" else (-1.0 if name == "gravity" else 400.0)
				out["value"] = snappedf(_num(d, "value", float(rr[0]), float(rr[1]), dflt), 0.01)
		"fx":
			out["look"] = String(d.get("look", "")).strip_edges().substr(0, 24) if typeof(d.get("look")) == TYPE_STRING else ""
			out["at"] = _pos(d.get("at"), "me")
		"say":
			if typeof(d.get("text")) != TYPE_STRING:
				return {}
			var t: String = String(d["text"]).strip_edges().replace("\n", " ").substr(0, SAY_MAX)
			if t.is_empty():
				return {}
			out["text"] = t
	return out


## 예전 효과 낱말(enemy_hp·self_hp·shield·enemy_skip·win_now·teleport_behind) → 같은 일을 하는 대본.
## 예전처럼 적에게 가는 효과는 앞 150칸 안에서 한 번 판정하고, 순간이동은 먼저 한다.
const LEGACY_NEAR: float = 150.0
const BLINK_GAP: float = 30.0


static func from_effects(effects: Array) -> Array:
	var out: Array = []
	for x: Variant in effects:
		var e: Dictionary = x
		if String(e["w"]) == "teleport_behind":
			out.append({"do": "move", "who": "me", "to": {"rel": "foe", "dx": BLINK_GAP, "dy": 0.0, "side": "back"}, "blink": true, "speed": 6.0})
	for x: Variant in effects:
		var e: Dictionary = x
		var n: int = int(e["n"])
		match String(e["w"]):
			"enemy_hp":
				out.append({"do": "damage", "who": "foe", "n": n, "near": LEGACY_NEAR})
			"enemy_skip":
				out.append({"do": "add", "who": "foe", "field": "stun", "value": RuleWords.seconds("enemy_skip", n), "near": LEGACY_NEAR})
			"win_now":
				out.append({"do": "damage", "who": "foe", "n": "all", "near": LEGACY_NEAR})
			"self_hp":
				if n > 0:
					out.append({"do": "heal", "who": "me", "n": n})
				elif n < 0:
					out.append({"do": "damage", "who": "me", "n": -n})
			"shield":
				out.append({"do": "set", "who": "me", "field": "shield", "value": RuleWords.seconds("shield", n)})
	return out
