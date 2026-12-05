class_name CoreSword
extends RefCounted
## 내 검 한 자루(핵심 고리, docs/core_loop.md)의 기록. 노드에 기대지 않는다. Meta가 저장 칸 "core_loop"에 담는다.
## lv: 칼 +N. scars: 받은 자리의 상처 [{p: 0~1, k: nick|bend|crack}]. inlays: 새긴 전리품 [{k, n, p, col}].
## won: 이긴 상대 id. prizes: 아직 안 새긴 전리품 [{k, n, col}].

var lv: int = 0
var scars: Array[Dictionary] = []
var inlays: Array[Dictionary] = []
var won: Array[String] = []
var prizes: Array[Dictionary] = []


func has_inlay(k: StringName) -> bool:
	for i in inlays:
		if StringName(i["k"]) == k:
			return true
	return false


func has_won(id: StringName) -> bool:
	return won.has(String(id))


## "서리의 내 검 +2", 새김이 둘이면 "바람·서리의 내 검 +2".
func title() -> String:
	var names: PackedStringArray = PackedStringArray()
	for i in inlays:
		names.append(str(i["n"]))
	return ("%s의 " % "·".join(names) if not names.is_empty() else "") + "내 검 +%d" % lv


## 칼에 상처를 하나 더한다. 가까운 자리에 이미 있으면 그 자리가 금이 된다. 돌려주는 값: {"result": added|merged|full, "scar": 상처}
func add_scar(rng: RandomNumberGenerator, t: CoreTuning, kind: StringName) -> Dictionary:
	if scars.size() >= t.max_scars:
		return {"result": "full"}
	var p: float = t.scar_p_min + rng.randf() * (t.scar_p_max - t.scar_p_min)
	for s in scars:
		if absf(float(s["p"]) - p) < t.scar_merge:
			s["k"] = "crack"
			return {"result": "merged", "scar": s}
	var s := {"p": p, "k": String(kind)}
	scars.append(s)
	return {"result": "added", "scar": s}


## 이긴 상대의 기록과 전리품. 같은 전리품을 이미 갖고 있거나 새겼으면 다시 받지 않는다.
func win_against(foe: CoreFoeData) -> void:
	if not won.has(String(foe.id)):
		won.append(String(foe.id))
	if foe.prize_id == &"":
		return
	for p in prizes:
		if StringName(p["k"]) == foe.prize_id:
			return
	if has_inlay(foe.prize_id):
		return
	prizes.append({"k": String(foe.prize_id), "n": foe.prize_name, "col": foe.prize_color.to_html(false)})


func to_dict() -> Dictionary:
	return {"lv": lv, "scars": scars.duplicate(true), "inlays": inlays.duplicate(true), "won": won.duplicate(), "prizes": prizes.duplicate(true)}


## 옛 저장(칸이 없음)이나 깨진 값은 빈 칼로 읽는다.
static func from_dict(d: Variant) -> CoreSword:
	var s := CoreSword.new()
	if not d is Dictionary:
		return s
	s.lv = maxi(0, int(d.get("lv", 0)))
	for e in d.get("scars", []):
		if e is Dictionary and str(e.get("k", "")) in ["nick", "bend", "crack"]:
			s.scars.append({"p": clampf(float(e.get("p", 0.5)), 0.0, 1.0), "k": str(e["k"])})
	for e in d.get("inlays", []):
		if e is Dictionary and str(e.get("k", "")) != "":
			s.inlays.append({"k": str(e["k"]), "n": str(e.get("n", "")), "p": clampf(float(e.get("p", 0.5)), 0.0, 1.0), "col": str(e.get("col", "ffffff"))})
	for e in d.get("won", []):
		if not s.won.has(str(e)):
			s.won.append(str(e))
	for e in d.get("prizes", []):
		if e is Dictionary and str(e.get("k", "")) != "":
			s.prizes.append({"k": str(e["k"]), "n": str(e.get("n", "")), "col": str(e.get("col", "ffffff"))})
	return s
