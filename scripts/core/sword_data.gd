class_name SwordData
extends RefCounted
## 내 검 한 자루: 이름·설명·모양 숫자·이펙트, 기술 3개. 저장할 때는 사전으로 바꾼다.

## 모양 숫자의 범위(넘으면 자른다). hue는 0~359를 돈다.
const SHAPE_RANGE: Dictionary = {
	"length": Vector2i(1, 5), "width": Vector2i(1, 5), "curve": Vector2i(0, 5),
	"edge": Vector2i(0, 2), "guard": Vector2i(0, 2), "hue": Vector2i(0, 359),
}
const SHAPE_KEYS: PackedStringArray = ["length", "width", "curve", "edge", "guard", "hue"]


class Skill:
	extends RefCounted
	var name: String = ""
	var text: String = ""
	var effects: Array[Dictionary] = []
	## 대가 후보 3개. 후보마다 규칙 낱말 목록.
	var costs: Array = []
	## 후보마다 AI가 붙인 짧은 이름(없으면 "").
	var cost_names: PackedStringArray = []

	func to_dict() -> Dictionary:
		return {"name": name, "text": text, "effects": effects, "costs": costs, "cost_names": Array(cost_names)}

	static func from_dict(d: Dictionary) -> Skill:
		var s: Skill = Skill.new()
		s.name = String(d.get("name", ""))
		s.text = String(d.get("text", ""))
		for e: Variant in d.get("effects", []):
			var ed: Dictionary = e
			s.effects.append({"w": String(ed["w"]), "n": int(ed["n"])})
		for cand: Variant in d.get("costs", []):
			var words: Array[Dictionary] = []
			for c: Variant in cand:
				var cd: Dictionary = c
				words.append({"w": String(cd["w"]), "n": int(cd["n"])})
			s.costs.append(words)
		for nm: Variant in d.get("cost_names", []):
			s.cost_names.append(String(nm))
		while s.cost_names.size() < s.costs.size():
			s.cost_names.append("")
		return s


var name: String = ""
var desc: String = ""
var shape: Dictionary = {"length": 3, "width": 2, "curve": 0, "edge": 0, "guard": 0, "hue": 200}
var fx_kind: String = "slash"
var fx_hue: int = 200
var skills: Array[Skill] = []
## AI가 만든 검이면 true, 기본 검이면 false.
var from_ai: bool = false


static func clamp_shape_value(key: String, v: int) -> int:
	var r: Vector2i = SHAPE_RANGE[key]
	if key == "hue":
		return posmod(v, 360)
	return clampi(v, r.x, r.y)


func to_dict() -> Dictionary:
	var sk: Array = []
	for s: Skill in skills:
		sk.append(s.to_dict())
	return {"name": name, "desc": desc, "shape": shape.duplicate(), "fx_kind": fx_kind, "fx_hue": fx_hue, "skills": sk, "from_ai": from_ai}


static func from_dict(d: Dictionary) -> SwordData:
	var s: SwordData = SwordData.new()
	s.name = String(d.get("name", ""))
	s.desc = String(d.get("desc", ""))
	var sh: Dictionary = d.get("shape", {})
	for k: String in SHAPE_KEYS:
		s.shape[k] = clamp_shape_value(k, int(sh.get(k, s.shape[k])))
	s.fx_kind = String(d.get("fx_kind", "slash"))
	if not RuleWords.FX_KINDS.has(s.fx_kind):
		s.fx_kind = "slash"
	s.fx_hue = posmod(int(d.get("fx_hue", 200)), 360)
	for x: Variant in d.get("skills", []):
		s.skills.append(Skill.from_dict(x))
	s.from_ai = bool(d.get("from_ai", false))
	return s
