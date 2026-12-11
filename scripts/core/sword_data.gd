class_name SwordData
extends RefCounted
## 내 검 한 자루: 이름·설명·디자인 숫자(SwordDesign)·새긴 글·이펙트, 기술 3개. 저장할 때는 사전으로 바꾼다.


class Skill:
	extends RefCounted
	var name: String = ""
	var text: String = ""
	var effects: Array[Dictionary] = []
	## 대가 후보 3개. 후보마다 규칙 낱말 목록.
	var costs: Array = []
	## 후보마다 AI가 붙인 짧은 이름(없으면 "").
	var cost_names: PackedStringArray = []
	## 기술 대본(README 2-2, SkillScript가 검사한 것). 예전 검(effects가 있으면)은 effects로 만든 대본을 쓴다.
	var steps: Array = []
	## AI가 표현 못 한 부분을 어떻게 바꿨는지.
	var changed: String = ""
	## 세기 시험 결과(SkillProbe): score, dmg, guard, bind, win, dist.
	var probe: Dictionary = {}
	## AI가 고른 이 기술의 이펙트 번호(FxCatalog, 없으면 -1). 실제로 트는 것은 SwordData.skill_fx(기술 내용에 맞춘다).
	var fx: int = -1
	## 플레이어가 두루마리 이펙트로 골라 붙인 이펙트(-1이면 기술에 맞춘 자동). 고르면 이것을 튼다.
	var fx_pick: int = -1

	func to_dict() -> Dictionary:
		var d: Dictionary = {"name": name, "text": text, "effects": effects, "costs": costs, "cost_names": Array(cost_names)}
		if effects.is_empty():
			# 대본 기술(예전 효과 낱말 기술은 effects만 저장하고 돌 때 대본으로 바꾼다)
			d["steps"] = steps
			d["changed"] = changed
			d["probe"] = probe
		if fx >= 0:
			d["fx"] = FxCatalog.name_of(fx)
		if fx_pick >= 0:
			d["fx_pick"] = FxCatalog.name_of(fx_pick)
		return d

	## 저장된 시험 결과: 숫자만 범위 안으로.
	static func clean_probe(raw: Dictionary) -> Dictionary:
		var out: Dictionary = {}
		if raw.is_empty():
			return out
		for k: String in ["score", "dmg", "guard", "bind", "dist"]:
			var v: Variant = raw.get(k, null)
			if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT:
				out[k] = clampf(float(v), -100.0, 2000.0)
		out["win"] = bool(raw.get("win", false)) if typeof(raw.get("win")) == TYPE_BOOL else false
		return out

	## 예전 효과 낱말 기술인가(효과 낱말 → 같은 일을 하는 대본으로 돈다).
	func legacy() -> bool:
		return not effects.is_empty()

	## 실제로 도는 대본.
	func run_steps() -> Array:
		return SkillScript.from_effects(effects) if legacy() else steps

	static func from_dict(d: Dictionary) -> Skill:
		var s: Skill = Skill.new()
		s.name = String(d.get("name", ""))
		s.text = String(d.get("text", ""))
		for e: Variant in d.get("effects", []):
			if typeof(e) != TYPE_DICTIONARY or typeof((e as Dictionary).get("w")) != TYPE_STRING:
				continue
			var ed: Dictionary = e
			s.effects.append({"w": String(ed["w"]), "n": int(ed.get("n", 1))})
		if s.effects.is_empty():
			# 저장된 대본도 다시 검사한다(남이 만든 검 JSON일 수 있다)
			s.steps = SkillScript.parse(d.get("steps", d.get("script", [])))
			s.changed = String(d.get("changed", "")).substr(0, SkillScript.SAY_MAX * 3) if typeof(d.get("changed")) == TYPE_STRING else ""
			if typeof(d.get("probe")) == TYPE_DICTIONARY:
				s.probe = clean_probe(d["probe"])
		for cand: Variant in d.get("costs", []):
			var words: Array[Dictionary] = []
			for c: Variant in cand:
				var cd: Dictionary = c
				# 없어진 대가(하루 몇 번)는 검에 금으로 바꿔 읽는다.
				if String(cd["w"]) == "daily_limit":
					words.append({"w": "sword_crack", "n": 1})
				else:
					words.append({"w": String(cd["w"]), "n": int(cd["n"])})
			s.costs.append(words)
		if typeof(d.get("fx")) == TYPE_STRING:
			s.fx = FxCatalog.find(String(d["fx"]))
		if typeof(d.get("fx_pick")) == TYPE_STRING:
			s.fx_pick = FxCatalog.find(String(d["fx_pick"]))
		for nm: Variant in d.get("cost_names", []):
			s.cost_names.append(String(nm))
		while s.cost_names.size() < s.costs.size():
			s.cost_names.append("")
		return s


var name: String = ""
var desc: String = ""
## 부품 번호와 숫자(글 씨앗 비틀기까지 끝난 값).
var design: Dictionary = SwordDesign.base()
## 날 홈을 따라 빛나게 새길 글(플레이어가 쓴 설정·기술).
var engrave: String = ""
## 이펙트 2000개 중 번호(FxCatalog). -1이면 예전 저장의 fx_kind·fx_hue로 고른다.
var fx: int = -1
var fx_kind: String = "slash"
var fx_hue: int = 200
var skills: Array[Skill] = []
## AI가 만든 검이면 true, 기본 검이면 false.
var from_ai: bool = false
## 단련(Growth): 이름 → 단. 동전으로 올린다. 비었으면 저장에 안 넣는다.
var growth: Dictionary = {}
## 검 숙련도(Level): 이 검을 들고 싸워 모은 경험치. 0이면 저장에 안 넣는다.
var mastery_xp: int = 0


func to_dict() -> Dictionary:
	var sk: Array = []
	for s: Skill in skills:
		sk.append(s.to_dict())
	var d: Dictionary = {"name": name, "desc": desc, "design": design.duplicate(), "engrave": engrave, "fx": FxCatalog.name_of(fx_index()),
		"fx_kind": fx_kind, "fx_hue": fx_hue, "skills": sk, "from_ai": from_ai}
	if not growth.is_empty():
		d["growth"] = growth.duplicate()
	if mastery_xp > 0:
		d["mastery_xp"] = mastery_xp
	return d


## 이펙트 번호(FxCatalog).
func fx_index() -> int:
	return fx if fx >= 0 else FxCatalog.from_legacy(fx_kind, fx_hue)


## 기술 k번의 이펙트: 플레이어가 골라 붙인 것(두루마리)이 있으면 그것, 없으면 기술 내용(원소 낱말·대본이 하는 일)에 맞는 것(FxMatch).
func skill_fx(k: int) -> int:
	if k >= 0 and k < skills.size() and skills[k].fx_pick >= 0:
		return skills[k].fx_pick
	return FxMatch.pick(self, k)


static func from_dict(d: Dictionary) -> SwordData:
	var s: SwordData = SwordData.new()
	s.name = String(d.get("name", ""))
	s.desc = String(d.get("desc", ""))
	s.design = SwordDesign.cleaned(d.get("design", {}))
	s.engrave = String(d.get("engrave", ""))
	s.fx_kind = String(d.get("fx_kind", "slash"))
	if not RuleWords.FX_KINDS.has(s.fx_kind):
		s.fx_kind = "slash"
	s.fx_hue = posmod(int(d.get("fx_hue", 200)), 360)
	# 이펙트는 이름으로 저장한다(목록 번호가 바뀌어도 그대로)
	if typeof(d.get("fx")) == TYPE_STRING:
		s.fx = FxCatalog.find(String(d["fx"]))
	for x: Variant in d.get("skills", []):
		s.skills.append(Skill.from_dict(x))
	s.from_ai = bool(d.get("from_ai", false))
	s.growth = Growth.clean(d.get("growth"))
	s.mastery_xp = clampi(int(d.get("mastery_xp", 0)), 0, Level.mastery_total(Level.MAX_MASTERY)) if typeof(d.get("mastery_xp")) in [TYPE_INT, TYPE_FLOAT] else 0
	return s
