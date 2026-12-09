class_name SwordSpec
extends RefCounted
## AI가 준 JSON(이미 사전으로 읽은 것)을 검사해 SwordData로 바꾼다.
## 형식이 틀리면 {"ok": false, "error": 까닭}. 숫자는 범위로 자르고, 효과·대가는 Balance로 맞춘다.
## cells(플레이어가 쓴 표 글)가 있으면 그 글로 씨앗을 만들어 디자인을 조금 비틀고, 설정·기술 글을 날에 새긴다.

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


## 플레이어가 쓴 글 전부 → 씨앗. 아무것도 안 썼으면 0(비틀지 않음).
static func text_seed(cells: Dictionary) -> int:
	if cells.is_empty():
		return 0
	return SwordDesign.seed_from_text(ForgePrompt.user_text(cells))


## 날에 새길 글: 설정 칸, 비었으면 기술 줄들.
static func engrave_text(cells: Dictionary) -> String:
	var lore: String = ForgePrompt.clean_cell(String(cells.get("lore", "")))
	if not lore.is_empty():
		return lore
	var parts: PackedStringArray = []
	for x: Variant in cells.get("skills", []):
		var c: String = ForgePrompt.clean_cell(String(x))
		if not c.is_empty():
			parts.append(c)
	return " ".join(parts)


static func fail(why: String) -> Dictionary:
	return {"ok": false, "error": why}


static func from_ai(data: Variant, t: WeightTable, cells: Dictionary = {}) -> Dictionary:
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
	if typeof(sw.get("design")) != TYPE_DICTIONARY:
		return fail("design 없음")
	var dz: Dictionary = sw["design"]
	var design: Dictionary = {}
	for k: String in SwordDesign.KEYS:
		var v: Variant = _num(dz, k)
		if v == null:
			return fail("design.%s 숫자 아님" % k)
		design[k] = SwordDesign.clamp_value(k, int(v))
	out.engrave = engrave_text(cells)
	out.design = SwordDesign.twist(design, text_seed(cells))
	if typeof(sw.get("fx")) != TYPE_DICTIONARY:
		return fail("fx 없음")
	var fx: Dictionary = sw["fx"]
	if typeof(fx.get("name")) == TYPE_STRING:
		# 이펙트 500개 중 이름으로(조금 틀려도 기본 효과 이름이 들어 있으면 찾는다)
		out.fx = FxCatalog.find(String(fx["name"]))
		if out.fx < 0:
			return fail("fx.name 모름")
	else:
		# 예전 모양(kind·hue)
		var kind: Variant = fx.get("kind", null)
		if typeof(kind) != TYPE_STRING or not RuleWords.FX_KINDS.has(String(kind)):
			return fail("fx.kind 모름")
		out.fx_kind = String(kind)
		var fh: Variant = _num(fx, "hue")
		if fh == null:
			return fail("fx.hue 숫자 아님")
		out.fx_hue = posmod(int(fh), 360)
		out.fx = FxCatalog.from_legacy(out.fx_kind, out.fx_hue)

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
		if typeof(sd.get("costs")) != TYPE_ARRAY:
			return fail("대가 목록 없음")
		var raw_c: Array = sd["costs"]
		var sk: SwordData.Skill = SwordData.Skill.new()
		sk.name = sn
		sk.text = tx
		# 기술 이펙트(모르는 이름이면 검 이펙트에서 고른다)
		if typeof(sd.get("fx")) == TYPE_STRING:
			sk.fx = FxCatalog.find(String(sd["fx"]))
		var bal: Dictionary
		if sd.has("script"):
			# 대본 기술: 검사 → 세기 시험 → 대가 맞추기
			var steps: Array = SkillScript.parse(sd["script"])
			if steps.is_empty():
				return fail("대본에 쓸 동작 없음")
			bal = SkillProbe.balance(steps, raw_c, t)
			sk.steps = steps
			sk.probe = bal["probe"]
			var ch: Variant = _str(sd, "changed", LINE_MAX)
			sk.changed = ch if ch != null else ""
		else:
			# 예전 모양(효과 낱말)
			if typeof(sd.get("effects")) != TYPE_ARRAY:
				return fail("효과·대본 없음")
			var raw_e: Array = sd["effects"]
			var any_e: bool = false
			for e: Variant in raw_e:
				if not RuleWords.clamp_effect(e, t).is_empty():
					any_e = true
			if not any_e:
				return fail("쓸 수 있는 효과 낱말 없음")
			bal = Balance.balance_skill(raw_e, raw_c, t)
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
