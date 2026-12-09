class_name FxProc
extends Node2D
## 게임이 그리는 이펙트(목록 2000개 중 그린 시트가 아닌 것): 원소(색 5개·알갱이 꼴) × 모양(꼴·숫자, tools/art/fx_pack.py FORMS).
## (0,0)이 기준점: 땅에 놓는 모양("ground")은 발밑, 아니면 가운데. 오른쪽을 본다(FxSheet가 뒤집고 키우고 지운다).
## 보이기만 한다: 알갱이 자리는 이 노드만의 rng(이펙트 번호로 씨앗)로 처음에 정해 둔다.

const DUR: Dictionary = {"rain": 1.15, "pillar": 1.05, "aura": 1.2, "bind": 1.2, "dome": 1.2, "heal": 1.2, "spiral": 1.15,
	"orb": 0.6, "flash": 0.7, "arc": 0.6, "move": 0.8}
const ADD_STYLES: PackedStringArray = ["flame", "glow", "spark", "bolt", "star", "wisp"]

var t: float = 0.0
var dur: float = 0.9
var shape: String = ""
var p: Dictionary = {}
var style: String = "glow"
var pal: PackedColorArray = []
var _parts: Array = []   # 알갱이: [각, 빠르기, 늦음, 크기, 자리 x, 자리 y]
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func setup(spec: Dictionary, elem: Dictionary, seed: int) -> FxProc:
	p = spec
	shape = String(spec.get("shape", "burst"))
	style = String(elem.get("style", "glow"))
	for h: Variant in elem.get("pal", ["#404040", "#808080", "#c0c0c0", "#e0e0e0", "#ffffff"]):
		pal.append(Color(String(h)))
	dur = float(DUR.get(shape, 0.9)) * (0.6 if num("quick") > 0.0 else 1.0)
	_rng.seed = seed * 7919 + 17
	for i: int in maxi(int(num("n", 1.0)), 1) * 4 + 24:
		_parts.append([_rng.randf() * TAU, _rng.randf_range(0.5, 1.0), _rng.randf(), _rng.randf_range(0.7, 1.3),
			_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0)])
	if ADD_STYLES.has(style):
		var m: CanvasItemMaterial = CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = m
	return self


func num(k: String, d: float = 0.0) -> float:
	var v: Variant = p.get(k, d)
	return float(v) if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT else d


## 0(어둠)~1(밝음) → 원소 색, 알파.
func col(h: float, a: float = 1.0) -> Color:
	var x: float = clampf(h, 0.0, 1.0) * (pal.size() - 1)
	var i: int = mini(int(x), pal.size() - 2)
	var c: Color = pal[i].lerp(pal[i + 1], x - i)
	c.a = clampf(a, 0.0, 1.0)
	return c


func _snap(v: Vector2) -> Vector2:
	return (v / 2.0).round() * 2.0


func px(at: Vector2, s: float, c: Color) -> void:
	var q: float = maxf(2.0, roundf(s / 2.0) * 2.0)
	draw_rect(Rect2(_snap(at) - Vector2(q, q) * 0.5, Vector2(q, q)), c)


## 원소 알갱이 하나: at 자리, v 가는 쪽, f 지난 정도(0 새것 → 1 사라짐), s 크기.
func part(at: Vector2, v: Vector2, f: float, s: float) -> void:
	if f < 0.0 or f > 1.0:
		return
	var a: float = 1.0 - f * f
	var d: Vector2 = v.normalized() if v.length_squared() > 0.001 else Vector2.UP
	match style:
		"flame":
			px(at, s * (1.2 - 0.7 * f), col(1.0 - f * 0.9, a))
		"shard":
			var n: Vector2 = d.orthogonal() * s * 0.45
			draw_colored_polygon(PackedVector2Array([at + d * s * 1.4, at + n, at - d * s * 0.8, at - n]), col(0.85 - 0.4 * f, a))
		"bolt":
			var b: Vector2 = at - d * s * 3.0
			var m1: Vector2 = b.lerp(at, 0.5) + d.orthogonal() * _rng.randf_range(-s, s)
			draw_polyline(PackedVector2Array([b, m1, at]), col(0.95, a), 2.0)
		"glow":
			draw_circle(at, s * 1.6, col(0.7, a * 0.25))
			px(at, s * 0.8, col(1.0, a))
		"smoke":
			draw_circle(at, s * (1.0 + f), col(0.35 + 0.3 * (1.0 - f), a * 0.55))
		"bubble":
			draw_arc(at, s * (0.8 + 0.4 * f), 0.0, TAU, 10, col(0.8, a), 1.5)
		"streak":
			draw_line(at - d * s * 3.0, at, col(0.85, a * 0.9), 2.0)
		"drop":
			draw_rect(Rect2(_snap(at) - Vector2(s * 0.4, s), Vector2(maxf(2.0, s * 0.8), s * 2.0)), col(0.75 - 0.3 * f, a))
		"rock":
			px(at, s * 1.2, col(0.15, a))
			px(at - Vector2(1, 1), s * 0.7, col(0.6, a))
		"spark":
			px(at, s * 0.7, col(1.0, a))
			draw_line(at - Vector2(s * 1.4, 0), at + Vector2(s * 1.4, 0), col(0.8, a * 0.7), 1.0)
			draw_line(at - Vector2(0, s * 1.4), at + Vector2(0, s * 1.4), col(0.8, a * 0.7), 1.0)
		"petal":
			var r: float = at.x * 0.05 + t * 6.0
			var u: Vector2 = Vector2(cos(r), sin(r)) * s
			var w: Vector2 = u.orthogonal() * 0.45
			draw_colored_polygon(PackedVector2Array([at + u, at + w, at - u, at - w]), col(0.8 - 0.3 * f, a))
		"wisp":
			for k: int in 3:
				px(at - d * s * k * 1.2, s * (1.0 - k * 0.25), col(0.95 - k * 0.2, a * (1.0 - k * 0.3)))
		"dust":
			px(at, s * 0.8, col(0.7, a * 0.7))
		"star":
			var l: float = s * 1.8 * (1.0 - 0.5 * f)
			draw_line(at - Vector2(l, 0), at + Vector2(l, 0), col(0.9, a), 1.5)
			draw_line(at - Vector2(0, l), at + Vector2(0, l), col(0.9, a), 1.5)
			px(at, s * 0.6, col(1.0, a))
		_:
			px(at, s, col(1.0 - f, a))


## 굵은 띠(테두리·안쪽·속): 광선·기둥·고리에 쓴다.
func band(pts: PackedVector2Array, w: float, a: float, closed: bool = false) -> void:
	if pts.size() < 2:
		return
	if closed:
		pts.append(pts[0])
	draw_polyline(pts, col(0.55, a * 0.6), w)
	draw_polyline(pts, col(0.8, a * 0.85), maxf(1.0, w * 0.55))
	draw_polyline(pts, col(1.0, a), maxf(1.0, w * 0.2))


func ellipse(c: Vector2, rx: float, ry: float, a0: float = 0.0, a1: float = TAU, n: int = 36) -> PackedVector2Array:
	var out: PackedVector2Array = []
	for i: int in n + 1:
		var a: float = lerpf(a0, a1, float(i) / n)
		out.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return out


func _process(_d: float) -> void:
	queue_redraw()


func _draw() -> void:
	var u: float = fposmod(t, dur) / dur
	match shape:
		"ring": _ring(u)
		"pillar": _pillar(u)
		"burst": _burst(u)
		"beam": _beam(u)
		"rain": _rain(u)
		"arc": _arc(u)
		"orb": _orb(u)
		"spiral": _spiral(u)
		"spike": _spike(u)
		"wave": _wave(u)
		"aura": _aura(u)
		"dome": _dome(u)
		"bind": _bind(u)
		"flash": _flash(u)
		"heal": _heal(u)
		"move": _move(u)


func _out(x: float) -> float:
	return 1.0 - (1.0 - clampf(x, 0.0, 1.0)) * (1.0 - clampf(x, 0.0, 1.0))


func _ring(u: float) -> void:
	var n: int = int(num("n", 1.0))
	var flat: bool = num("flat") > 0.0
	var c: Vector2 = Vector2.ZERO if flat or num("ground") <= 0.0 else Vector2(0, -36)
	for i: int in n:
		var ui: float = clampf((u - i * 0.14) / 0.72, 0.0, 1.0)
		if ui <= 0.0:
			continue
		var r: float = 64.0 * num("r", 1.0) * ((1.0 - 0.8 * _out(ui)) if num("shrink") > 0.0 else (0.2 + 0.8 * _out(ui)))
		var ry: float = r * (0.28 if flat else 1.0)
		var a: float = 1.0 - ui * ui
		var w: float = 1.5 if num("thin") > 0.0 else 4.0
		var rot: float = t * 4.0 if num("spin") > 0.0 else 0.0
		var dash: int = int(num("dash"))
		if dash > 0:
			for k: int in dash:
				var a0: float = rot + TAU * k / dash
				band(ellipse(c, r, ry, a0, a0 + TAU / dash * 0.55, 8), w, a)
		else:
			band(ellipse(c, r, ry), w, a, false)
		var teeth: int = int(num("teeth"))
		for k: int in teeth:
			var an: float = TAU * k / teeth + rot
			var o: Vector2 = Vector2(cos(an), sin(an) * (ry / r))
			draw_colored_polygon(PackedVector2Array([c + o * r + o.orthogonal() * 5.0, c + o * (r + 14.0), c + o * r - o.orthogonal() * 5.0]), col(0.85, a))
		for k: int in 10:
			var an2: float = TAU * k / 10.0 + i
			var o2: Vector2 = Vector2(cos(an2), sin(an2) * (ry / r))
			part(c + o2 * (r + 4.0), o2, ui, 4.0)


func _pillar(u: float) -> void:
	var n: int = int(num("n", 1.0))
	var w: float = 26.0 * num("w", 1.0)
	var h: float = 190.0 * num("h", 1.0)
	var grow: float = _out(u / 0.25)
	var thin: float = 1.0 - clampf((u - 0.6) / 0.4, 0.0, 1.0)
	for j: int in n:
		var x: float = (j - (n - 1) * 0.5) * maxf(26.0, w * 1.4)
		if n >= 5:
			x += (_parts[j][4] as float) * 8.0
		var hj: float = h * grow * (1.0 if n < 5 else 0.6 + 0.4 * (_parts[j][1] as float))
		var slices: int = 12
		for s: int in slices:
			var y0: float = -hj * s / slices
			var fa: float = 1.0 - smoothstep(0.55, 1.0, float(s) / slices)
			var ww: float = w * thin
			draw_rect(Rect2(x - ww * 0.5, y0 - hj / slices, ww, hj / slices + 1.0), col(0.55, 0.55 * fa))
			draw_rect(Rect2(x - ww * 0.3, y0 - hj / slices, ww * 0.6, hj / slices + 1.0), col(0.8, 0.8 * fa))
			draw_rect(Rect2(x - ww * 0.12, y0 - hj / slices, ww * 0.24, hj / slices + 1.0), col(1.0, fa))
		draw_set_transform(Vector2(x, 0), 0.0, Vector2(1.0, 0.3))
		draw_arc(Vector2.ZERO, w * 1.2 * grow, 0.0, TAU, 24, col(0.8, thin), 3.0)
		draw_set_transform(Vector2.ZERO)
		for k: int in 10:
			var q: Array = _parts[(j * 10 + k) % _parts.size()]
			var f: float = fposmod(u * 1.6 + float(q[2]), 1.0)
			var sx: float = float(q[4]) * w * 0.5
			if num("spiral") > 0.0:
				sx = sin(f * 9.0 + float(q[0])) * w * 0.9
			part(Vector2(x + sx, -f * hj), Vector2(0, -1), f, 4.0 * float(q[3]))
		if num("top") > 0.0 and u > 0.25:
			var ub: float = (u - 0.25) / 0.75
			for k: int in 14:
				var q2: Array = _parts[k]
				var dv: Vector2 = Vector2(cos(float(q2[0])), sin(float(q2[0])))
				part(Vector2(x, -hj) + dv * 60.0 * _out(ub) * float(q2[1]), dv, ub, 5.0)


func _burst(u: float) -> void:
	var chain: int = maxi(1, int(num("chain", 1.0)))
	var n: int = int(num("n", 16.0))
	var rr: float = 70.0 * num("r", 1.0)
	for c: int in chain:
		var off: Vector2 = Vector2((c - (chain - 1) * 0.5) * 46.0, (c % 2) * -18.0)
		var uc: float = clampf((u - c * 0.18) / (1.0 - (chain - 1) * 0.18), 0.0, 1.0)
		_burst_one(off, uc, n, rr)
		if num("twice") > 0.0:
			_burst_one(off, clampf((u - 0.42) / 0.58, 0.0, 1.0), n, rr * 0.7)


func _burst_one(c: Vector2, u: float, n: int, rr: float) -> void:
	if u <= 0.0 or u >= 1.0:
		return
	var imp: bool = num("implode") > 0.0
	if u < 0.25 and not imp:
		draw_circle(c, 26.0 * (1.0 - u / 0.25) + 6.0, col(1.0, 0.8 * (1.0 - u / 0.25)))
	var rays: int = int(num("rays"))
	for k: int in rays:
		var an: float = TAU * k / rays
		draw_line(c, c + Vector2(cos(an), sin(an)) * rr * 1.2 * _out(u / 0.4), col(0.95, 1.0 - u), 3.0)
	var lobes: int = int(num("lobes"))
	for i: int in n:
		var q: Array = _parts[i % _parts.size()]
		var an2: float = float(q[0])
		var sp: float = float(q[1])
		if lobes > 0:
			an2 = TAU * i / n
			sp = 0.4 + 0.6 * absf(cos(an2 * lobes * 0.5))
		var dv: Vector2 = Vector2(cos(an2), sin(an2))
		var at: Vector2
		if num("fountain") > 0.0:
			var vx: float = float(q[4]) * 50.0
			var vy: float = -150.0 * sp
			at = c + Vector2(vx * u * 1.2, vy * u + 260.0 * u * u)
			dv = Vector2(vx, vy + 520.0 * u)
		elif imp:
			at = c + dv * rr * 1.3 * (1.0 - _out(u / 0.8))
			dv = -dv
		else:
			at = c + dv * rr * sp * _out(u)
		part(at, dv, u, 5.0 * float(q[3]))
	if imp and u > 0.75:
		draw_circle(c, 30.0 * (u - 0.75) / 0.25, col(1.0, (1.0 - u) * 4.0))


func _beam(u: float) -> void:
	var n: int = int(num("n", 1.0))
	var L: float = 240.0 * _out(u / 0.2)
	var w: float = 10.0 * num("w", 1.0) * (1.0 - clampf((u - 0.65) / 0.35, 0.0, 1.0))
	if w <= 0.2:
		return
	for i: int in n:
		var ang: float = ((i - (n - 1) * 0.5) * 0.18) if num("fan") > 0.0 else 0.0
		var dy: float = 0.0 if num("fan") > 0.0 else (i - (n - 1) * 0.5) * 16.0
		var d: Vector2 = Vector2(cos(ang), sin(ang))
		var pts: PackedVector2Array = []
		for k: int in 25:
			var x: float = L * k / 24.0
			var y: float = dy
			if num("wavy") > 0.0:
				y += sin(x * 0.05 - t * 14.0) * 12.0
			if num("helix") > 0.0:
				y += sin(x * 0.07 - t * 16.0 + i * PI) * 12.0
			pts.append(Vector2(x * d.x - y * d.y, x * d.y + y * d.x))
		if num("dash") > 0.0:
			for k: int in 6:
				var s0: int = int(fposmod(k * 4.0 + t * 40.0, 24.0))
				if s0 + 2 < pts.size():
					band(pts.slice(s0, s0 + 3), w, 1.0)
		else:
			band(pts, w, 1.0)
		for k: int in 6:
			var q: Array = _parts[(i * 6 + k) % _parts.size()]
			var f: float = fposmod(u * 2.0 + float(q[2]), 1.0)
			var at: Vector2 = pts[mini(int(f * 24.0), pts.size() - 1)] + Vector2(0, float(q[5]) * w)
			part(at, d, f, 4.0)
	draw_circle(Vector2.ZERO, w * 1.4, col(1.0, 0.8))


func _rain(u: float) -> void:
	var n: int = int(num("n", 20.0))
	var span: float = 110.0 if num("wide") > 0.0 else 64.0
	var big: float = num("big")
	for i: int in n:
		var q: Array = _parts[i % _parts.size()]
		var d0: float = float(q[2]) * (0.0 if big >= 2.0 else 0.55)
		var f: float = (u - d0) / 0.38
		if f < 0.0:
			continue
		var x: float = float(q[4]) * span
		if big >= 2.0:
			x = 0.0
		var y: float = -230.0 + 230.0 * minf(f, 1.0)
		if num("slant") > 0.0:
			x += -70.0 + 70.0 * minf(f, 1.0)
		if num("drift") > 0.0:
			x += sin(f * 6.0 + float(q[0])) * 14.0
			y = -230.0 + 230.0 * minf(f * 0.8, 1.0)
		var fade: float = smoothstep(-225.0, -150.0, y)
		var s: float = (12.0 if big >= 2.0 else 9.0) if big > 0.0 else 3.0
		if f < 1.0:
			var v: Vector2 = Vector2(70.0 if num("slant") > 0.0 else 0.0, 230.0)
			if big > 0.0:
				draw_circle(Vector2(x, y), s * 1.8, col(0.7, 0.3 * fade))
			part(Vector2(x, y), v, 0.15 * f, s * float(q[3]) * fade)
		else:
			var g: float = (f - 1.0) * 2.5
			if g < 1.0:
				var rr: float = (8.0 + s * 3.0) * _out(g)
				draw_set_transform(Vector2(x, 0), 0.0, Vector2(1.0, 0.3))
				draw_arc(Vector2.ZERO, rr, 0.0, TAU, 16, col(0.9, 1.0 - g), 2.0)
				draw_set_transform(Vector2.ZERO)
				if big > 0.0:
					for k: int in 6:
						var an: float = PI + PI * k / 5.0
						part(Vector2(x, 0) + Vector2(cos(an), sin(an)) * rr * 1.4, Vector2(cos(an), sin(an)), g, 5.0)


func _crescent(c: Vector2, r: float, a0: float, a1: float, w: float, a: float) -> void:
	var outer: PackedVector2Array = []
	var inner: PackedVector2Array = []
	for k: int in 17:
		var s: float = float(k) / 16.0
		var an: float = lerpf(a0, a1, s)
		var th: float = w * sin(s * PI)
		outer.append(c + Vector2(cos(an), sin(an)) * (r + th * 0.5))
		inner.append(c + Vector2(cos(an), sin(an)) * (r - th * 0.5))
	inner.reverse()
	var poly: PackedVector2Array = outer + inner
	draw_colored_polygon(poly, col(0.7, a * 0.8))
	draw_polyline(outer, col(1.0, a), 2.0)


func _arc(u: float) -> void:
	var n: int = int(num("n", 1.0))
	var sweep: float = _out(u / 0.4)
	var a: float = 1.0 - clampf((u - 0.4) / 0.6, 0.0, 1.0)
	for i: int in n:
		var c: Vector2 = Vector2(36.0, 0.0)
		var r: float = 58.0
		var a0: float = -1.3
		var span: float = 2.6
		if num("rand") > 0.0:
			var q: Array = _parts[i]
			c = Vector2(float(q[4]) * 40.0, float(q[5]) * 40.0)
			r = 30.0
			a0 = float(q[0])
			span = 2.0
			var ui: float = clampf((u - float(q[2]) * 0.4) / 0.4, 0.0, 1.0)
			if ui > 0.0 and ui < 1.0:
				_crescent(c, r, a0, a0 + span * _out(ui * 2.0), 8.0, 1.0 - ui)
			continue
		if num("up") > 0.0:
			a0 = 1.6
			span = -2.4
		elif num("down") > 0.0:
			a0 = -1.9
			span = 2.4
		elif num("full") > 0.0:
			c = Vector2.ZERO
			a0 = 0.0
			span = TAU
		if num("cross") > 0.0 and i == 1:
			a0 = -a0
			span = -span
		elif n > 1:
			c += Vector2(i * 12.0, (i - (n - 1) * 0.5) * 18.0)
			sweep = _out((u - i * 0.08) / 0.4)
		if num("fly") > 0.0:
			c.x += 200.0 * _out(u)
			sweep = 1.0
		_crescent(c, r, a0, a0 + span * clampf(sweep, 0.0, 1.0), 16.0, a)
		var tip: float = a0 + span * clampf(sweep, 0.0, 1.0)
		for k: int in 4:
			var tq: Array = _parts[k]
			part(c + Vector2(cos(tip), sin(tip)) * r + Vector2(float(tq[4]), float(tq[5])) * 10.0 * u, Vector2(cos(tip), sin(tip)), u, 4.0)


func _orb(u: float) -> void:
	var n: int = int(num("n", 1.0))
	for i: int in n:
		var y: float = (i - (n - 1) * 0.5) * 14.0
		if num("helix") > 0.0:
			y = sin(t * 18.0 + i * PI) * 12.0
		var c: Vector2 = Vector2(0, y)
		var tail: float = 30.0 * num("tail", 1.0)
		for k: int in 8:
			var q: Array = _parts[(i * 8 + k) % _parts.size()]
			var f: float = fposmod(t * 3.0 + float(q[2]), 1.0)
			part(c + Vector2(-f * tail * 1.4, float(q[5]) * 6.0 * f), Vector2(-1, 0), f, 4.0 * float(q[3]))
		if num("lance") > 0.0:
			draw_colored_polygon(PackedVector2Array([c + Vector2(22, 0), c + Vector2(-26, -5), c + Vector2(-34, 0), c + Vector2(-26, 5)]), col(0.75))
			draw_line(c + Vector2(-30, 0), c + Vector2(20, 0), col(1.0), 2.0)
		elif num("dart") > 0.0:
			draw_line(c + Vector2(-26, 0), c + Vector2(10, 0), col(0.9), 2.0)
			draw_colored_polygon(PackedVector2Array([c + Vector2(16, 0), c + Vector2(6, -5), c + Vector2(6, 5)]), col(1.0))
		elif num("disc") > 0.0:
			var sq: float = 0.35 + 0.25 * absf(sin(t * 20.0))
			draw_set_transform(c, 0.0, Vector2(sq, 1.0))
			draw_circle(Vector2.ZERO, 12.0, col(0.7))
			draw_arc(Vector2.ZERO, 12.0, 0.0, TAU, 16, col(1.0), 2.0)
			draw_set_transform(Vector2.ZERO)
		else:
			draw_circle(c, 14.0, col(0.6, 0.35))
			draw_circle(c, 9.0, col(0.8))
			draw_circle(c + Vector2(2, -2), 4.0, col(1.0))


func _spiral(u: float) -> void:
	var n: int = int(num("n", 20.0))
	var a: float = 1.0 - clampf((u - 0.7) / 0.3, 0.0, 1.0)
	if num("orbit") > 0.0:
		for i: int in n:
			var an: float = t * 5.0 + TAU * i / n
			var at: Vector2 = Vector2(cos(an) * 34.0, sin(an) * 12.0 - 4.0 * sin(an * 2.0))
			draw_circle(at, 7.0, col(0.6, 0.35 * a))
			part(at, Vector2(-sin(an), cos(an)), 0.2, 6.0)
		return
	if num("wrap") > 0.0:
		for i: int in n:
			var y: float = -18.0 - i * 26.0
			var r: float = 34.0 - 14.0 * _out(u / 0.5)
			var rot: float = t * 6.0 + i
			band(ellipse(Vector2(0, y), r, r * 0.3, rot, rot + PI * 1.4, 14), 3.0, a)
		return
	for i: int in n:
		var q: Array = _parts[i % _parts.size()]
		var f: float = fposmod(u * 1.4 + float(q[2]), 1.0)
		var an2: float = float(q[0]) + t * 8.0 * float(q[1])
		var at2: Vector2
		if num("cone") > 0.0:
			var hh: float = f * 160.0
			at2 = Vector2(cos(an2) * (10.0 + hh * 0.35), -hh + sin(an2) * 4.0)
		elif num("rise") > 0.0:
			at2 = Vector2(cos(an2) * 26.0, -f * 140.0 + sin(an2) * 8.0)
		else:
			var rr: float = 70.0 * (1.0 - f)
			at2 = Vector2(cos(an2) * rr, sin(an2) * rr * 0.45)
		part(at2, Vector2(-sin(an2), cos(an2)), f * (1.0 - a * 0.5), 4.5 * float(q[3]) * a)


func _spike(u: float) -> void:
	var n: int = int(num("n", 3.0))
	for i: int in n:
		var q: Array = _parts[i % _parts.size()]
		var x: float = (i - (n - 1) * 0.5) * 22.0
		var tilt: float = 0.0
		var y: float = 0.0
		var w: float = 14.0
		var h: float = 62.0 * float(q[3])
		var d0: float = 0.0
		if num("row") > 0.0:
			x = 30.0 + i * 28.0
			d0 = i * 0.06
		elif num("crown") > 0.0:
			var an: float = TAU * i / n
			x = cos(an) * 46.0
			y = sin(an) * 12.0
			tilt = cos(an) * 0.5
		elif num("big") > 0.0:
			w = 30.0
			h = 140.0
		elif num("small") > 0.0:
			x = float(q[4]) * 70.0
			w = 8.0
			h = 26.0 * float(q[3])
			d0 = float(q[2]) * 0.3
		var ui: float = clampf((u - d0) / 0.75, 0.0, 1.0)
		var grow: float = _out(ui / 0.25) * (1.0 - clampf((ui - 0.65) / 0.35, 0.0, 1.0))
		if grow <= 0.0:
			continue
		var base: Vector2 = Vector2(x, y)
		var tipv: Vector2 = Vector2(sin(tilt), -cos(tilt)) * h * grow
		var side: Vector2 = Vector2(cos(tilt), sin(tilt)) * w * 0.5
		draw_colored_polygon(PackedVector2Array([base - side, base + tipv, base + side]), col(0.45))
		draw_line(base - side * 0.3, base + tipv, col(0.95), 2.0)
		if ui < 0.3:
			for k: int in 3:
				var kq: Array = _parts[(i + k) % _parts.size()]
				part(base + Vector2(float(kq[4]) * 14.0, -ui * 40.0), Vector2(float(kq[4]), -1), ui / 0.3, 4.0)


func _wave(u: float) -> void:
	var n: int = int(num("n", 1.0))
	var hh: float = 44.0
	if num("tall") > 0.0:
		hh = 90.0
	if num("low") > 0.0:
		hh = 14.0
	for i: int in n:
		var ui: float = clampf((u - i * 0.16) / 0.84, 0.0, 1.0)
		if ui <= 0.0 or ui >= 1.0:
			continue
		var x0: float = 20.0 + 220.0 * _out(ui)
		var a: float = 1.0 - ui
		if num("shock") > 0.0:
			band(ellipse(Vector2(x0 - 40.0, 0), 40.0, 60.0 * (1.0 - ui * 0.5), -1.2, 0.0, 12), 4.0, a)
			continue
		var pts: PackedVector2Array = []
		for k: int in 13:
			var s: float = float(k) / 12.0
			pts.append(Vector2(x0 - 70.0 + s * 80.0, -hh * pow(sin(s * PI * 0.9), 2.0) * (1.0 - ui * 0.5)))
		pts.append(Vector2(x0 + 10.0, 0))
		pts.append(Vector2(x0 - 70.0, 0))
		draw_colored_polygon(pts, col(0.5, 0.7 * a))
		band(pts.slice(0, 13), 3.0, a)
		for k: int in 4:
			var q: Array = _parts[(i * 4 + k) % _parts.size()]
			part(Vector2(x0 - 8.0 + float(q[4]) * 10.0, -hh * 0.7 - float(q[1]) * 20.0 * ui), Vector2(1, -1), fposmod(ui * 3.0 + float(q[2]), 1.0), 4.0)


func _aura(u: float) -> void:
	var n: int = int(num("n", 20.0))
	var a: float = minf(u / 0.15, 1.0) * (1.0 - clampf((u - 0.75) / 0.25, 0.0, 1.0))
	if num("wings") > 0.0:
		var open: float = _out(u / 0.4)
		for side: int in [-1, 1]:
			for k: int in 6:
				var an: float = -PI * 0.5 + side * (0.55 + 0.2 * k) * open
				var root: Vector2 = Vector2(side * 4.0, -66.0)
				band(PackedVector2Array([root, root + Vector2(cos(an), sin(an)) * (64.0 - k * 7.0)]), 3.0, a * (1.0 - k * 0.1))
		return
	if num("halo") > 0.0:
		band(ellipse(Vector2(0, -104), 18.0, 6.0), 3.0, a)
		draw_circle(Vector2(0, -104), 24.0, col(0.7, 0.2 * a))
		for k: int in 5:
			var q: Array = _parts[k]
			var f: float = fposmod(u * 2.0 + float(q[2]), 1.0)
			part(Vector2(float(q[4]) * 18.0, -104.0 + f * 30.0), Vector2(0, 1), f, 3.0)
		return
	if num("wrap") > 0.0:
		for i: int in n:
			var rot: float = t * 5.0 + i * 2.0
			band(ellipse(Vector2(0, -24.0 - i * 28.0), 26.0, 8.0, rot, rot + PI, 12), 2.5, a)
		return
	var hgt: float = 36.0 if num("feet") > 0.0 else 120.0
	for i: int in n:
		var q2: Array = _parts[i % _parts.size()]
		var f2: float = fposmod(u * 1.5 + float(q2[2]), 1.0)
		var x: float = float(q2[4]) * (40.0 if num("feet") > 0.0 else 24.0) + sin(f2 * 5.0 + float(q2[0])) * 5.0
		part(Vector2(x, -f2 * hgt), Vector2(0, -1), f2, 4.0 * float(q2[3]) * a)


func _dome(u: float) -> void:
	var n: int = int(num("n", 1.0))
	var a: float = minf(u / 0.2, 1.0) * (1.0 - clampf((u - 0.8) / 0.2, 0.0, 1.0))
	var g: float = _out(u / 0.25)
	for i: int in n:
		var r: float = (56.0 + i * 12.0) * g
		var pts: PackedVector2Array
		if num("sphere") > 0.0:
			pts = ellipse(Vector2.ZERO, r, r)
		elif num("front") > 0.0:
			pts = ellipse(Vector2(10, -50), 34.0, 56.0 * g, -1.2, 1.2, 14)
		else:
			pts = ellipse(Vector2.ZERO, r, r * 1.1, PI, TAU, 24)
		if pts.size() >= 3 and num("front") <= 0.0:
			draw_colored_polygon(pts, col(0.6, 0.14 * a))
		band(pts, 2.5, a * (1.0 - i * 0.2))
		for k: int in 8:
			var q: Array = _parts[k]
			var at: Vector2 = pts[int(fposmod(float(q[2]) * pts.size() + t * 20.0, float(pts.size())))]
			part(at, Vector2.UP, fposmod(u * 2.0 + float(q[2]), 1.0), 3.0)
	if num("crack") > 0.0 and u > 0.55:
		var c: float = (u - 0.55) / 0.45
		for k: int in 10:
			var q2: Array = _parts[k]
			var an: float = PI + PI * float(q2[2])
			var at2: Vector2 = Vector2(cos(an), sin(an) * 1.1) * 44.0 + Vector2(float(q2[4]) * 10.0, 120.0 * c * c)
			part(at2, Vector2(0, 1), c, 5.0)


func _bind(u: float) -> void:
	var n: int = int(num("n", 2.0))
	var a: float = minf(u / 0.15, 1.0) * (1.0 - clampf((u - 0.8) / 0.2, 0.0, 1.0))
	var tight: float = _out(u / 0.45)
	if num("cage") > 0.0:
		var drop: float = -140.0 * (1.0 - _out(u / 0.3))
		for i: int in n:
			var x: float = (i - (n - 1) * 0.5) * 15.0
			band(PackedVector2Array([Vector2(x, drop - 100.0), Vector2(x, drop)]), 3.0, a)
		band(PackedVector2Array([Vector2(-44, drop - 100.0), Vector2(44, drop - 100.0)]), 3.0, a)
		return
	if num("sigil") > 0.0:
		var r: float = 50.0 * _out(u / 0.3)
		band(ellipse(Vector2.ZERO, r, r * 0.3), 2.5, a)
		var star: PackedVector2Array = []
		for k: int in 6:
			var an: float = t * 2.0 + TAU * (k * 2 % 5) / 5.0
			star.append(Vector2(cos(an) * r * 0.85, sin(an) * r * 0.26))
		band(star, 1.5, a)
		for k2: int in 8:
			var q: Array = _parts[k2]
			var f: float = fposmod(u * 1.5 + float(q[2]), 1.0)
			part(Vector2(float(q[4]) * r, -f * 80.0), Vector2.UP, f, 3.0)
		return
	if num("jaws") > 0.0:
		var gap: float = 60.0 * (1.0 - tight)
		for side: int in [-1, 1]:
			var pts: PackedVector2Array = []
			for k: int in 7:
				pts.append(Vector2(side * (gap + 6.0 + (k % 2) * 12.0), -k * 16.0))
			band(pts, 4.0, a)
		return
	for i: int in n:
		var y: float = -22.0 - i * 26.0
		var r2: float = lerpf(48.0, 24.0, tight) if num("noose") <= 0.0 else lerpf(40.0, 22.0, tight)
		if num("noose") > 0.0:
			y = lerpf(-150.0, -30.0 - i * 34.0, _out(u / 0.35))
		var rot: float = t * 3.0 * (1.0 if i % 2 == 0 else -1.0)
		if num("chain") > 0.0:
			for k3: int in 16:
				var an2: float = rot + TAU * k3 / 16.0
				var at: Vector2 = Vector2(cos(an2) * r2, y + sin(an2) * r2 * 0.28)
				var front: bool = sin(an2) > 0.0
				draw_rect(Rect2(_snap(at) - Vector2(3, 2), Vector2(6, 4) if k3 % 2 == 0 else Vector2(3, 5)), col(0.85 if front else 0.45, a))
		else:
			band(ellipse(Vector2(0, y), r2, r2 * 0.28), 3.0, a)


func _flash(u: float) -> void:
	var n: int = int(num("n", 1.0))
	if num("twinkle") > 0.0:
		for i: int in n:
			var q: Array = _parts[i]
			var f: float = clampf((u - float(q[2]) * 0.5) / 0.5, 0.0, 1.0)
			if f > 0.0 and f < 1.0:
				var s: float = 14.0 * sin(f * PI) * float(q[3])
				var at: Vector2 = Vector2(float(q[4]), float(q[5])) * 50.0
				draw_line(at - Vector2(s, 0), at + Vector2(s, 0), col(0.95), 2.0)
				draw_line(at - Vector2(0, s), at + Vector2(0, s), col(0.95), 2.0)
				px(at, 4.0, col(1.0))
		return
	var big: float = 1.8 if num("big") > 0.0 else 1.0
	var a: float = 1.0 - u
	var l: float = 80.0 * big * _out(u / 0.3)
	draw_circle(Vector2.ZERO, 30.0 * big * (1.0 - u * 0.5), col(0.7, 0.3 * a))
	draw_line(Vector2(-l, 0), Vector2(l, 0), col(1.0, a), 3.0)
	draw_line(Vector2(0, -l * 0.8), Vector2(0, l * 0.8), col(1.0, a), 3.0)
	draw_line(Vector2(-l, 0) * 0.5, Vector2(l, 0) * 0.5, col(0.8, a), 7.0)
	draw_circle(Vector2.ZERO, 8.0 * big, col(1.0, a))


func _heal(u: float) -> void:
	var n: int = int(num("n", 8.0))
	var a: float = minf(u / 0.15, 1.0) * (1.0 - clampf((u - 0.8) / 0.2, 0.0, 1.0))
	if num("ring") > 0.0:
		for i: int in n:
			var f: float = fposmod(u * 1.2 + i * 0.5, 1.0)
			band(ellipse(Vector2(0, -f * 110.0), 30.0 - f * 8.0, 8.0), 2.5, a * (1.0 - f))
	elif num("bloom") > 0.0:
		var open: float = _out(u / 0.4)
		for i: int in n:
			var an: float = TAU * i / n + t
			var tip: Vector2 = Vector2(cos(an) * 34.0 * open, sin(an) * 10.0 * open - 4.0)
			draw_colored_polygon(PackedVector2Array([Vector2(0, -4), tip + tip.orthogonal().normalized() * 6.0, tip * 1.2, tip - tip.orthogonal().normalized() * 6.0]), col(0.8, a))
	for i2: int in (n if num("plus") > 0.0 else 8):
		var q: Array = _parts[i2 % _parts.size()]
		var f2: float = fposmod(u * 1.3 + float(q[2]), 1.0)
		var at: Vector2 = Vector2(float(q[4]) * 26.0, -10.0 - f2 * 110.0)
		var s: float = 5.0 * (1.0 - f2 * 0.5)
		draw_rect(Rect2(_snap(at) - Vector2(s, 1.5), Vector2(s * 2.0, 3.0)), col(0.95, a * (1.0 - f2)))
		draw_rect(Rect2(_snap(at) - Vector2(1.5, s), Vector2(3.0, s * 2.0)), col(0.95, a * (1.0 - f2)))


func _move(u: float) -> void:
	var n: int = int(num("n", 10.0))
	if num("trail") > 0.0:
		for i: int in n:
			var x: float = -i * 18.0 - 40.0 * u
			var a: float = (1.0 - u) * (1.0 - float(i) / n)
			draw_rect(Rect2(x - 7.0, -90.0, 14.0, 90.0), col(0.7, 0.35 * a))
			draw_line(Vector2(x - 30.0, -30.0 - i * 10.0), Vector2(x + 10.0, -30.0 - i * 10.0), col(0.95, a), 2.0)
		return
	var c: Vector2 = Vector2(0, -45)
	var vanish: bool = num("vanish") > 0.0
	for i2: int in n:
		var q: Array = _parts[i2 % _parts.size()]
		var dv: Vector2 = Vector2(cos(float(q[0])), sin(float(q[0])) * 1.4)
		var f: float = _out(u)
		var at: Vector2 = c + dv * 50.0 * float(q[1]) * ((1.0 - f) if vanish else f)
		part(at, -dv if vanish else dv, u, 4.0)
	var core: float = (u if vanish else 1.0 - u)
	draw_rect(Rect2(-2.0, -100.0 * core, 4.0, 100.0 * core), col(1.0, 0.5 * core))
