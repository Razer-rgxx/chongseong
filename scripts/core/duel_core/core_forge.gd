class_name CoreForge
extends RefCounted
## 대장간 규칙(핵심 고리, docs/core_loop.md). 망치 forge_strikes번. 상처 하나를 골라 힘(0~1)으로 친다.
## 알맞은 힘 칸이면 상처가 없어지고 칼 +1(전리품이 있으면 그 자리에 새김). 너무 세면 나빠지고(이 빠짐→휨, 금→금이 번짐), 약하면 헛수고.
## 노드에 기대지 않는다. 랜덤은 없다.

var sword: CoreSword
var t: CoreTuning
var left: int = 0


func _init(p_sword: CoreSword, p_t: CoreTuning) -> void:
	sword = p_sword
	t = p_t
	left = p_t.forge_strikes


func done() -> bool:
	return left <= 0


## 상처 index를 힘 power로 친다. 돌려주는 값 {"kind": 결과, ...}.
## kind: none(안 쳤다) · fixed(폈다) · inlaid(폈고 새겼다, "inlay") · worse(날이 휘었다) · spread(금이 번졌다) · weak(약하다).
func strike(index: int, power: float) -> Dictionary:
	if left <= 0 or index < 0 or index >= sword.scars.size() or power < t.forge_min_power:
		return {"kind": "none"}
	left -= 1
	var sc: Dictionary = sword.scars[index]
	var kind := StringName(sc["k"])
	var r: Vector2 = t.scar_range(kind)
	var out: Dictionary = {"power": power, "scar_kind": String(kind), "p": float(sc["p"]), "left": left}
	if power >= r.x and power <= r.y:
		sword.scars.remove_at(index)
		sword.lv += 1
		out["lv"] = sword.lv
		if not sword.prizes.is_empty():
			var pr: Dictionary = sword.prizes.pop_front()
			var inlay := {"k": pr["k"], "n": pr["n"], "p": float(sc["p"]), "col": pr["col"]}
			sword.inlays.append(inlay)
			out["kind"] = "inlaid"
			out["inlay"] = inlay
		else:
			out["kind"] = "fixed"
	elif power > r.y:
		if kind == &"crack":
			sword.scars.append({"p": minf(t.crack_p_cap, float(sc["p"]) + t.crack_spread), "k": "crack"})
			out["kind"] = "spread"
		else:
			sc["k"] = "bend"
			out["kind"] = "worse"
	else:
		out["kind"] = "weak"
	return out
