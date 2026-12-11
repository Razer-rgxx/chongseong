class_name SwordAura
extends Node2D
## 검 둘레에 떠도는 오라: 1 불티, 2 번개, 3 서리, 4 검은 연기, 5 빛줄기, 6 꽃잎, 7 별가루, 8 물방울, 9 독 거품, 10 바람결.
## 칸 단위로 그리고(검 그림과 같은 칸), 초당 12번만 바뀐다. 난수 대신 번호 해시라 같은 시간이면 같은 그림.

const FPS: float = 12.0

var kind: int = 0
var color: Color = Color.WHITE
var spine: PackedVector2Array = []
var half: int = 4
## 0~1: 기술 예고 때 더 짙게.
var boost: float = 0.0
var t: float = 0.0


static func h01(i: int, k: int) -> float:
	var x: int = (i * 73856093) ^ (k * 19349663) ^ 0x5bd1e995
	x = ((x ^ (x >> 15)) * 0x2c1b3c6d) & 0x7fffffff
	x = ((x ^ (x >> 12)) * 0x297a2d39) & 0x7fffffff
	return float(x & 0xffff) / 65535.0


func _process(delta: float) -> void:
	if kind <= 0 or spine.size() < 2:
		return
	var before: int = int(t * FPS)
	t += delta
	if int(t * FPS) != before:
		queue_redraw()


func spine_at(u: float) -> Vector2:
	var f: float = clampf(u, 0.0, 1.0) * (spine.size() - 1)
	var i: int = mini(int(f), spine.size() - 2)
	return spine[i].lerp(spine[i + 1], f - i)


func _dot(p: Vector2, c: Color, s: int = 1) -> void:
	draw_rect(Rect2(p.floor(), Vector2(s, s)), c)


func _draw() -> void:
	if kind <= 0 or spine.size() < 2:
		return
	var st: float = floorf(t * FPS) / FPS
	var frame: int = int(t * FPS)
	var more: int = int(boost * 8.0)
	match kind:
		1:  # 불티: 날에서 올라가며 식는다
			for i: int in 14 + more:
				var period: float = 0.9 + h01(i, 1) * 0.9
				var ph: float = fposmod(st / period + h01(i, 2), 1.0)
				var base: Vector2 = spine_at(0.1 + h01(i, 3) * 0.9) + Vector2((h01(i, 4) - 0.5) * half * 2.4, 0)
				var p: Vector2 = base + Vector2(roundf(sin(ph * 6.0 + i) * 2.0), -roundf(ph * 18.0))
				_dot(p, Color(1.0, 0.9 - 0.6 * ph, 0.35 - 0.3 * ph, 1.0 - ph * 0.8))
		2:  # 번개: 날 옆을 따라 꺾인 줄이 번쩍
			var k: int = int(t * 14.0)
			for b: int in 2 + int(boost * 2.0):
				if h01(k, b * 7) > 0.7:
					continue
				var u0: float = 0.08 + h01(k, b * 7 + 1) * 0.7
				var side: float = -1.0 if h01(k, b * 7 + 2) < 0.5 else 1.0
				var pts: PackedVector2Array = []
				for s: int in 6:
					var p: Vector2 = spine_at(u0 + s * 0.04)
					pts.append((p + Vector2(side * (half + 1 + h01(k * 11 + s, b) * 4.0), 0)).floor())
				draw_polyline(pts, color.lerp(Color.WHITE, 0.55), 1.0)
				_dot(pts[0], Color.WHITE)
		3:  # 서리: 차가운 알갱이가 천천히 내려앉고 가끔 반짝
			for i: int in 12 + more:
				var period: float = 1.6 + h01(i, 1)
				var ph: float = fposmod(st / period + h01(i, 2), 1.0)
				var side: float = -1.0 if i % 2 == 0 else 1.0
				var p: Vector2 = spine_at(0.15 + h01(i, 3) * 0.85) + Vector2(side * (half + 1 + h01(i, 4) * 5.0), roundf(ph * 10.0))
				var c: Color = Color(0.78, 0.92, 1.0, 1.0 - ph)
				_dot(p, c)
				if h01(i, frame) > 0.85:
					_dot(p + Vector2(-1, 0), c)
					_dot(p + Vector2(1, 0), c)
					_dot(p + Vector2(0, -1), c)
					_dot(p + Vector2(0, 1), c)
		4:  # 검은 연기: 덩이가 부풀며 오른다
			for i: int in 10 + more:
				var period: float = 1.4 + h01(i, 1) * 1.2
				var ph: float = fposmod(st / period + h01(i, 2), 1.0)
				var p: Vector2 = spine_at(h01(i, 3)) + Vector2((h01(i, 4) - 0.5) * half * 2.6 + roundf(sin(ph * 4.0 + i) * 2.0), -roundf(ph * 14.0))
				var s: int = 1 + int(ph * 3.0)
				_dot(p - Vector2(s / 2, s / 2), Color(0.13, 0.06, 0.18, 0.85 * (1.0 - ph)), s)
		5:  # 빛줄기: 날에서 비스듬히 위로 뻗는 가는 빛
			for i: int in 6 + more:
				var side: float = -1.0 if i % 2 == 0 else 1.0
				var p: Vector2 = spine_at(0.15 + h01(i, 1) * 0.8) + Vector2(side * (half + 1), 0)
				var len: float = 3.0 + floorf(9.0 * h01(i, frame / 3))
				var c: Color = color
				c.a = 0.35 + 0.55 * h01(i, frame / 2 + 9)
				draw_line(p.floor(), (p + Vector2(side * len * 0.5, -len)).floor(), c, 1.0)
		6:  # 꽃잎: 날에서 떨어져 흔들리며 흩날린다
			for i: int in 10 + more:
				var period: float = 1.8 + h01(i, 1) * 1.2
				var ph: float = fposmod(st / period + h01(i, 2), 1.0)
				var side: float = -1.0 if i % 2 == 0 else 1.0
				var p: Vector2 = spine_at(0.2 + h01(i, 3) * 0.8) + Vector2(side * (half + 1) + roundf(sin(ph * 7.0 + i) * 3.0) + side * ph * 6.0, roundf(ph * 16.0))
				var c: Color = Color(1.0, 0.62, 0.8, 1.0 - ph * 0.9)
				_dot(p, c)
				if int(ph * 8.0) % 2 == 0:
					_dot(p + Vector2(side, 0), Color(1.0, 0.82, 0.9, c.a))
		7:  # 별가루: 날 둘레를 천천히 돌며 반짝
			for i: int in 9 + more:
				var u: float = fposmod(h01(i, 1) + st * (0.08 + 0.05 * h01(i, 2)), 1.0)
				var side: float = sin(st * 2.0 + i * 1.7)
				var p: Vector2 = spine_at(u) + Vector2(roundf(side * (half + 3.0)), 0)
				var tw: float = h01(i, frame / 2 + 3)
				var c: Color = color.lerp(Color.WHITE, 0.6)
				c.a = 0.4 + 0.6 * tw
				_dot(p, c)
				if tw > 0.75:
					_dot(p + Vector2(-1, 0), c)
					_dot(p + Vector2(1, 0), c)
					_dot(p + Vector2(0, -1), c)
					_dot(p + Vector2(0, 1), c)
		8:  # 물방울: 날 끝에서 맺혀 떨어진다
			for i: int in 7 + more:
				var period: float = 1.1 + h01(i, 1) * 0.8
				var ph: float = fposmod(st / period + h01(i, 2), 1.0)
				var p: Vector2 = spine_at(0.1 + h01(i, 3) * 0.85) + Vector2((h01(i, 4) - 0.5) * half * 2.0, roundf(ph * ph * 22.0))
				var c: Color = Color(0.55, 0.8, 1.0, 1.0 - ph * 0.7)
				_dot(p, c)
				_dot(p + Vector2(0, -1), Color(0.85, 0.95, 1.0, c.a * 0.8))
		9:  # 독 거품: 부풀어 오르다 터진다
			for i: int in 9 + more:
				var period: float = 1.3 + h01(i, 1) * 1.0
				var ph: float = fposmod(st / period + h01(i, 2), 1.0)
				var p: Vector2 = spine_at(h01(i, 3)) + Vector2((h01(i, 4) - 0.5) * half * 2.6, -roundf(ph * 12.0))
				var r: float = 1.0 + ph * 2.0
				var c: Color = Color(0.55, 0.95, 0.3, 0.9 * (1.0 - ph))
				if ph < 0.85:
					draw_arc(p.floor() + Vector2(0.5, 0.5), r, 0.0, TAU, 8, c, 1.0)
				else:
					_dot(p + Vector2(-2, 0), c)
					_dot(p + Vector2(2, 0), c)
					_dot(p + Vector2(0, -2), c)
		10:  # 바람결: 날을 따라 휙휙 스치는 가는 줄
			for i: int in 5 + more:
				var period: float = 0.7 + h01(i, 1) * 0.5
				var ph: float = fposmod(st / period + h01(i, 2), 1.0)
				var side: float = -1.0 if i % 2 == 0 else 1.0
				var u0: float = clampf(ph * 1.2 - 0.1, 0.0, 1.0)
				var a: Vector2 = spine_at(u0) + Vector2(side * (half + 2 + h01(i, 3) * 3.0), 0)
				var b: Vector2 = spine_at(clampf(u0 - 0.15, 0.0, 1.0)) + Vector2(side * (half + 2 + h01(i, 3) * 3.0), 0)
				draw_line(a.floor(), b.floor(), Color(0.85, 1.0, 0.95, 0.75 * sin(ph * PI)), 1.0)
