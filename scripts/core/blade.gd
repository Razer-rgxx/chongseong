class_name Blade
extends RefCounted
## 칼 하나의 상처와 이 나감. 내 칼은 주인이 바뀌어도 그대로 남는다. 상대 칼은 상대마다 새것.
## 상처 하나 = {"spot", "kind", "t", "side", "size", "power", "power_name", "key", "value"}
## spot: tip 칼끝, base 밑동, left 왼날, right 오른날 / kind: chip 이 빠짐, bend 휨, crack 금
## t: 칼날 위 자리(0 칼끝 ~ 1 코등이), side: -1 왼날, 1 오른날, 0 칼끝 / size: 떨어져 나간 크기(0~1)
## 이 나감(nick) = {"t", "side", "size"}: 튕김, 튕겨남, 베임으로 날이 조금 떨어져 나간 자리. 벌은 없고 보이기만 한다.

const SPOTS: Array[String] = ["tip", "base", "left", "right"]   # Geo 방향 순서(위 아래 왼쪽 오른쪽)
const SPOT_NAMES := {"tip": "칼끝", "base": "밑동", "left": "왼날", "right": "오른날"}
const KIND_NAMES := {"chip": "이 빠짐", "bend": "휨", "crack": "금"}
## 자리마다 칼날 위 t 범위(부딪힌 곳이 바깥일수록 앞쪽)
const SPOT_T := {"tip": Vector2(0.0, 0.16), "left": Vector2(0.2, 0.74), "right": Vector2(0.2, 0.74), "base": Vector2(0.78, 0.95)}

var wounds: Array[Dictionary] = []
var nicks: Array[Dictionary] = []
var nick_cap: int = 24


static func spot_of(dir: int) -> String:
	return SPOTS[dir]


static func side_of(spot: String) -> float:
	match spot:
		"left":
			return -1.0
		"right":
			return 1.0
	return 0.0


## 자리 spot 안에서 f(0 바깥 ~ 1 안쪽)만큼 들어간 t.
static func t_in(spot: String, f: float) -> float:
	var r: Vector2 = SPOT_T[spot]
	return snappedf(lerpf(r.x, r.y, clampf(f, 0.0, 1.0)), 0.001)


func has_spot(spot: String) -> bool:
	for w in wounds:
		if w.spot == spot:
			return true
	return false


## 막은 자리에 상처. 이미 상처가 있는 자리면 금.
func take(spot: String, kind: String, t: float = -1.0, side: float = 2.0, size: float = 0.5) -> Dictionary:
	if has_spot(spot):
		kind = "crack"
	if t < 0.0:
		t = t_in(spot, 0.5)
	if side > 1.5:
		side = side_of(spot)
	var w := {"spot": spot, "kind": kind, "t": t, "side": side, "size": snappedf(clampf(size, 0.05, 1.0), 0.001),
		"power": "", "power_name": "", "key": "", "value": 0.0}
	wounds.append(w)
	return w


## 날이 조금 떨어져 나간다(보이기만). 너무 많으면 가장 오래된 것부터 지운다.
func nick(t: float, side: float, size: float) -> Dictionary:
	var n := {"t": snappedf(clampf(t, 0.0, 1.0), 0.001), "side": side, "size": snappedf(clampf(size, 0.05, 1.0), 0.001)}
	nicks.append(n)
	while nicks.size() > nick_cap:
		nicks.remove_at(0)
	return n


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


## 떨어져 나간 크기 합(얼마나 너덜너덜한지).
func ragged() -> float:
	var s := 0.0
	for w in wounds:
		s += float(w.size)
	for n in nicks:
		s += float(n.size)
	return s


static func describe(w: Dictionary) -> String:
	var s: String = "%s %s" % [SPOT_NAMES[w.spot], KIND_NAMES[w.kind]]
	if w.power != "":
		s += " (새김: %s)" % w.power_name
	return s


func snapshot() -> Array:
	var out: Array = []
	for w in wounds:
		out.append([w.spot, w.kind, w.power, w.t, w.side, w.size])
	for n in nicks:
		out.append([n.t, n.side, n.size])
	return out
