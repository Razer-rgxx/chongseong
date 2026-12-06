class_name Blade
extends RefCounted
## 나(칼)의 상처. 주인이 바뀌어도 그대로 남는다.
## 상처 하나 = {"spot", "kind", "power", "power_name", "key", "value"}
## spot: tip 칼끝, base 밑동, left 왼날, right 오른날 / kind: chip 이 빠짐, bend 휨, crack 금

const SPOTS: Array[String] = ["tip", "base", "left", "right"]   # Geo 방향 순서(위 아래 왼쪽 오른쪽)
const SPOT_NAMES := {"tip": "칼끝", "base": "밑동", "left": "왼날", "right": "오른날"}
const KIND_NAMES := {"chip": "이 빠짐", "bend": "휨", "crack": "금"}

var wounds: Array[Dictionary] = []


static func spot_of(dir: int) -> String:
	return SPOTS[dir]


func has_spot(spot: String) -> bool:
	for w in wounds:
		if w.spot == spot:
			return true
	return false


## 막은 자리에 상처. 이미 상처가 있는 자리면 금.
func take(spot: String, kind: String) -> Dictionary:
	if has_spot(spot):
		kind = "crack"
	var w := {"spot": spot, "kind": kind, "power": "", "power_name": "", "key": "", "value": 0.0}
	wounds.append(w)
	return w


func cracks() -> int:
	var n := 0
	for w in wounds:
		if w.kind == "crack":
			n += 1
	return n


## 새기지 않은 상처 중 kind인 것의 수(새긴 상처는 벌이 없다).
func count_plain(kind: String) -> int:
	var n := 0
	for w in wounds:
		if w.kind == kind and w.power == "":
			n += 1
	return n


func power_sum(key: String) -> float:
	var s := 0.0
	for w in wounds:
		if w.power != "" and w.key == key:
			s += float(w.value)
	return s


func broken(limit: int) -> bool:
	return cracks() > limit


static func describe(w: Dictionary) -> String:
	var s: String = "%s %s" % [SPOT_NAMES[w.spot], KIND_NAMES[w.kind]]
	if w.power != "":
		s += " (새김: %s)" % w.power_name
	return s


func snapshot() -> Array:
	var out: Array = []
	for w in wounds:
		out.append([w.spot, w.kind, w.power])
	return out
