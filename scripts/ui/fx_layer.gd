class_name FxLayer
extends Node2D
## 이펙트 다섯 가지(베기·폭발·빛줄기·비·소용돌이)를 코드로 그린다. 픽셀 칸(P)에 맞춰 네모로만 그린다.
## 랜덤을 쓰지 않는다: 흩어짐은 번호로 만든 해시로 낸다(같은 판이면 같은 그림).

const P: float = 6.0
const DUR: Dictionary = {"slash": 0.45, "burst": 0.6, "beam": 0.7, "rain": 0.9, "swirl": 0.8, "hit": 0.3}
## 맞는 순간 불똥은 더 잘게(화면 4칸 = 월드 2칸).
const Q: float = 4.0

var _fx: Array[Dictionary] = []


func play(kind: String, color: Color, from: Vector2, to: Vector2, strength: float = 1.0) -> void:
	_fx.append({"kind": kind, "t": 0.0, "dur": float(DUR.get(kind, 0.6)), "c": color,
		"from": to_local(from), "to": to_local(to), "k": clampf(strength, 0.5, 2.0), "id": _fx.size() + 1})
	set_process(true)


func busy() -> bool:
	return not _fx.is_empty()


func _process(delta: float) -> void:
	for f: Dictionary in _fx:
		f["t"] = float(f["t"]) + delta
	_fx = _fx.filter(func(f: Dictionary) -> bool: return float(f["t"]) < float(f["dur"]))
	queue_redraw()
	if _fx.is_empty():
		set_process(false)


static func _h(a: int, b: int) -> float:
	var x: float = sin(float(a) * 12.9898 + float(b) * 78.233) * 43758.5453
	return x - floorf(x)


func _px(p: Vector2, c: Color, s: float = 1.0) -> void:
	var q: Vector2 = (p / P).floor() * P
	draw_rect(Rect2(q, Vector2(P, P) * s), c)


func _dot(p: Vector2, c: Color) -> void:
	draw_rect(Rect2((p / Q).floor() * Q, Vector2(Q, Q)), c)


## 맞는 순간: 하얀 십자 번쩍, 칼이 지나간 금, 맞은 쪽으로 튀는 불똥(from = 닿은 곳, to = 튀는 쪽).
func hit(at: Vector2, dir: Vector2, color: Color, big: float = 1.0) -> void:
	play("hit", color, at, at + dir.normalized(), big)


func _line(a: Vector2, b: Vector2, c: Color, thick: int = 1) -> void:
	var n: int = int(a.distance_to(b) / P) + 1
	var side: Vector2 = (b - a).normalized().orthogonal()
	for i: int in n + 1:
		var p: Vector2 = a.lerp(b, float(i) / float(maxi(n, 1)))
		for k: int in thick:
			_px(p + side * P * (float(k) - float(thick - 1) / 2.0), c)


func _draw() -> void:
	for f: Dictionary in _fx:
		var u: float = float(f["t"]) / float(f["dur"])
		var c: Color = f["c"]
		var core: Color = c.lerp(Color.WHITE, 0.7)
		var to: Vector2 = f["to"]
		var from: Vector2 = f["from"]
		var k: float = f["k"]
		var id: int = f["id"]
		match String(f["kind"]):
			"hit":
				var d: Vector2 = (to - from).normalized()
				var tt: float = float(f["t"])
				if u < 0.35:
					var fl: float = 1.0 - u / 0.35
					# 하얗게 터지는 알맹이(처음 몇 틀)
					var rad: float = (5.0 + 7.0 * k) * fl
					for yy: int in range(-int(rad / Q), int(rad / Q) + 1):
						for xx: int in range(-int(rad / Q), int(rad / Q) + 1):
							if absf(xx) + absf(yy) * 1.3 <= rad / Q:
								_dot(from + Vector2(xx, yy) * Q, Color(1, 1, 1, fl))
					# 십자 빛살(두 칸 굵기)
					var arm: float = (16.0 + 24.0 * k) * (0.5 + 0.5 * fl)
					for j: int in int(arm / Q) + 1:
						var o: float = j * Q
						var col0: Color = Color(1, 1, 1, fl) if o < arm * 0.5 else Color(core, fl)
						for sgn: float in [-1.0, 1.0]:
							_dot(from + Vector2(o * sgn, 0), col0)
							_dot(from + Vector2(o * sgn, Q if o < arm * 0.4 else 0.0), col0)
							_dot(from + Vector2(0, o * sgn * 0.55), col0)
					for j: int in 16:
						var a: float = TAU * j / 16.0
						_dot(from + Vector2(cos(a), sin(a) * 0.8) * (10.0 + 46.0 * u) * k, Color(c, fl * 0.9))
				# 칼이 지나간 금: 튀는 쪽에 비스듬히
				if u < 0.5:
					var side: Vector2 = d.rotated(-1.15)
					var L: float = (22.0 + 14.0 * k) * (1.0 + u)
					var n: int = int(L * 2.0 / Q)
					for j: int in n + 1:
						var p: Vector2 = from + side * lerpf(-L, L, float(j) / n)
						_dot(p, Color(core if absf(j - n * 0.5) < n * 0.3 else c, 1.0 - u * 2.0))
				# 불똥: 튀는 쪽으로 퍼지며 떨어진다
				for j: int in int(10 + 8 * k):
					var ang: float = d.angle() + (_h(id, j) - 0.5) * 2.4
					var sp: float = (180.0 + 260.0 * _h(j, id)) * (0.7 + 0.3 * k)
					var v: Vector2 = Vector2(cos(ang), sin(ang)) * sp
					var p2: Vector2 = from + v * tt + Vector2(0, 700.0 * tt * tt)
					var col: Color = Color.WHITE.lerp(c, clampf(u * 2.2, 0.0, 1.0))
					col.a = 1.0 - u
					_dot(p2, col)
					_dot(p2 + Vector2(Q, 0), col)
					_dot(p2 - v.normalized() * Q * 1.5, Color(col, col.a * 0.6))
					_dot(p2 - v.normalized() * Q * 3.0, Color(col, col.a * 0.3))
			"slash":
				# 비스듬한 호가 휙 지나가고 꼬리가 사라진다.
				var r: float = 120.0 * k
				var a0: float = -2.4 + u * 2.6
				for i: int in 28:
					var a: float = a0 + float(i) * 0.06
					var fade: float = 1.0 - float(i) / 28.0
					var p: Vector2 = to + Vector2(cos(a), sin(a) * 0.55) * r
					_px(p, Color(core, fade * (1.0 - u * 0.6)))
					_px(p + Vector2(0, P), Color(c, fade * (1.0 - u)))
			"burst":
				var rad: float = (30.0 + u * 140.0) * k
				if u < 0.25:
					for i: int in 12:
						_px(to + Vector2(_h(id, i) - 0.5, _h(i, id) - 0.5) * 60.0 * k, core)
				for i: int in 24:
					var a2: float = TAU * float(i) / 24.0 + _h(id, i) * 0.2
					var rr: float = rad * (0.85 + 0.3 * _h(i, id))
					_px(to + Vector2(cos(a2), sin(a2)) * rr, Color(c if i % 3 else core, 1.0 - u))
			"beam":
				var w: int = 5 if u < 0.6 else 3 if u < 0.85 else 1
				_line(from, to, Color(c, 1.0 - u * 0.5), w + 2)
				_line(from, to, Color(core, 1.0 - u * 0.3), w)
				for i: int in 8:
					var tt: float = fmod(_h(id, i) + u * 2.0, 1.0)
					_px(from.lerp(to, tt) + Vector2((_h(i, 3) - 0.5) * 50.0, 0), core)
			"rain":
				for i: int in 22:
					var x: float = to.x + (_h(id, i) - 0.5) * 300.0 * k
					var sp: float = 0.7 + _h(i, id) * 0.6
					var y: float = to.y - 260.0 + fmod(u * 600.0 * sp + _h(i, 9) * 300.0, 340.0)
					var col: Color = Color(core if i % 4 == 0 else c, 1.0 - u * 0.5)
					_px(Vector2(x, y), col)
					_px(Vector2(x, y - P), Color(c, 0.6 * (1.0 - u)))
					_px(Vector2(x, y - 2.0 * P), Color(c, 0.3 * (1.0 - u)))
			"swirl":
				for i: int in 36:
					var t2: float = float(i) / 36.0
					var ang: float = t2 * TAU * 2.0 + u * 9.0
					var rr2: float = (20.0 + t2 * 120.0) * k * (1.0 - u * 0.6)
					_px(to + Vector2(cos(ang), sin(ang) * 0.7) * rr2, Color(core if i % 5 == 0 else c, (1.0 - u) * (0.4 + 0.6 * t2)))
