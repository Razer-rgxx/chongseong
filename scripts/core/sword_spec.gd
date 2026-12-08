class_name SwordSpec
extends RefCounted
## AI가 준 JSON(이미 사전으로 읽은 것)을 검사해 SwordData로 바꾼다.
## 형식이 틀리면 {"ok": false, "error": 까닭}. 숫자는 범위로 자르고, 효과·대가는 Balance로 맞춘다.

const SKILL_COUNT: int = 3
const NAME_MAX: int = 16
const LINE_MAX: int = 60


static func _str(d: Dictionary, key: String, max_len: int) -> Variant:
	var v: Variant = d.get(key, null)
	if typeof(v) != TYPE_STRING:
		return null
	var s: String = String(v).strip_edges().replace("\n", " ")
	if s.is_empty():
		return null
	return s.substr(0, max_len)


static func _num(d: Dictionary, key: String) -> Variant:
	var v: Variant = d.get(key, null)
	if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT:
		return int(round(float(v)))
	return null


static func fail(why: String) -> Dictionary:
	return {"ok": false, "error": why}


static func from_ai(data: Variant, t: WeightTable) -> Dictionary:
	if typeof(data) != TYPE_DICTIONARY:
		return fail("JSON이 사전이 아님")
	var root: Dictionary = data
	if typeof(root.get("sword")) != TYPE_DICTIONARY:
		return fail("sword 없음")
	var sw: Dictionary = root["sword"]
	var out: SwordData = SwordData.new()
	out.from_ai = true
	var nm: Variant = _str(sw, "name", NAME_MAX)
	var ds: Variant = _str(sw, "desc", LINE_MAX)
	if nm == null or ds == null:
		return fail("검 이름·설명 없음")
	out.name = nm
	out.desc = ds
	if typeof(sw.get("shape")) != TYPE_DICTIONARY:
		return fail("shape 없음")
	var sh: Dictionary = sw["shape"]
	for k: String in SwordData.SHAPE_KEYS:
		var v: Variant = _num(sh, k)
		if v == null:
			return fail("shape.%s 숫자 아님" % k)
		out.shape[k] = SwordData.clamp_shape_value(k, int(v))
	if typeof(sw.get("fx")) != TYPE_DICTIONARY:
		return fail("fx 없음")
	var fx: Dictionary = sw["fx"]
	var kind: Variant = fx.get("kind", null)
	if typeof(kind) != TYPE_STRING or not RuleWords.FX_KINDS.has(String(kind)):
		return fail("fx.kind 모름")
	out.fx_kind = String(kind)
	var fh: Variant = _num(fx, "hue")
	if fh == null:
		return fail("fx.hue 숫자 아님")
	out.fx_hue = posmod(int(fh), 360)

	if typeof(root.get("skills")) != TYPE_ARRAY:
		return fail("skills 없음")
	var skills: Array = root["skills"]
	if skills.size() != SKILL_COUNT:
		return fail("기술이 %d개" % skills.size())
	for x: Variant in skills:
		if typeof(x) != TYPE_DICTIONARY:
			return fail("기술 형식 틀림")
		var sd: Dictionary = x
		var sn: Variant = _str(sd, "name", NAME_MAX)
		var tx: Variant = _str(sd, "text", LINE_MAX)
		if sn == null or tx == null:
			return fail("기술 이름·연출 글 없음")
		if typeof(sd.get("effects")) != TYPE_ARRAY or typeof(sd.get("costs")) != TYPE_ARRAY:
			return fail("효과·대가 목록 없음")
		var raw_e: Array = sd["effects"]
		var raw_c: Array = sd["costs"]
		var any_e: bool = false
		for e: Variant in raw_e:
			if not RuleWords.clamp_effect(e, t).is_empty():
				any_e = true
		if not any_e:
			return fail("쓸 수 있는 효과 낱말 없음")
		var bal: Dictionary = Balance.balance_skill(raw_e, raw_c, t)
		var sk: SwordData.Skill = SwordData.Skill.new()
		sk.name = sn
		sk.text = tx
		sk.effects = bal["effects"]
		sk.costs = bal["costs"]
		for si: Variant in bal["src"]:
			var nm2: String = ""
			if int(si) >= 0 and typeof(raw_c[int(si)]) == TYPE_DICTIONARY:
				var cn: Variant = _str(raw_c[int(si)], "name", NAME_MAX)
				if cn != null:
					nm2 = cn
			sk.cost_names.append(nm2)
		out.skills.append(sk)
	return {"ok": true, "sword": out}
