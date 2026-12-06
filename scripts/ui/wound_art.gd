class_name WoundArt
extends RefCounted
## 칼 위의 상처(이 빠짐, 휨, 금, 새김)를 코드로 그린다. 좌표는 SwordArt 텍스처 픽셀.
## off: 텍스처 가운데(256,256)를 어디에 둘지(스프라이트 offset과 같게).


static func _tex(p: Vector2) -> Vector2:
	return p - Vector2(256, 256)


static func notch(ci: CanvasItem, p: Vector2, side: float, s: float, off: Vector2 = Vector2.ZERO) -> void:
	notch_at(ci, p, side, s, off)


## 상처 자리(텍스처 좌표)와 어느 날인지(-1 왼쪽, 1 오른쪽).
static func spot_pos(art: SwordArt, spot: String, k: int) -> Array:
	var t := 0.5
	var side := 1.0
	match spot:
		"tip":
			t = 0.1 + 0.07 * k
		"left":
			t = 0.42 + 0.07 * k
			side = -1.0
		"right":
			t = 0.5 + 0.07 * k
		"base":
			t = 0.86 - 0.07 * k
			side = -1.0
	var y := art.blade_y(t)
	var e := art.edge(y)
	return [Vector2(e.x if side < 0.0 else e.y, y), side]


static func draw_wounds(ci: CanvasItem, art: SwordArt, wounds: Array[Dictionary], s: float, off: Vector2 = Vector2.ZERO) -> void:
	var seen := {}
	for w in wounds:
		var k: int = seen.get(w.spot, 0)
		seen[w.spot] = k + 1
		var sp := spot_pos(art, w.spot, k)
		var p: Vector2 = sp[0]
		var side: float = sp[1]
		var e := art.edge(p.y)
		var width := e.y - e.x
		match w.kind:
			"chip":
				notch_at(ci, p, side, 12.0 * s, off)
			"bend":
				var a := p + Vector2(0, -10 * s)
				var m := p + Vector2(-side * width * 0.45, 4 * s)
				var b := p + Vector2(-side * width * 0.9, -6 * s)
				ci.draw_polyline(PackedVector2Array([_tex(a) + off, _tex(m) + off, _tex(b) + off]), Pal.INK, 5.0 * s)
				ci.draw_polyline(PackedVector2Array([_tex(a) + off + Vector2(0, 3 * s), _tex(m) + off + Vector2(0, 3 * s), _tex(b) + off + Vector2(0, 3 * s)]), Pal.STONE2, 2.0 * s)
			"crack":
				var pts := PackedVector2Array()
				for j in 6:
					var f := float(j) / 5.0
					var zig := (3.5 if j % 2 == 0 else -3.5) * s
					pts.append(_tex(p + Vector2(-side * width * 0.85 * f, zig + f * 6.0 * s)) + off)
				ci.draw_polyline(pts, Pal.INK, 3.5 * s)
				ci.draw_polyline(pts, Color(Pal.SKIN, 0.45), 1.2 * s)
		if w.power != "":
			var c := _tex(p + Vector2(-side * width * 0.4, 0)) + off
			ci.draw_circle(c, 13.0 * s, Color(Pal.CYAN, 0.25))
			var r := 7.0 * s
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), Pal.CYAN)


static func notch_at(ci: CanvasItem, p: Vector2, side: float, s: float, off: Vector2) -> void:
	var a := _tex(p + Vector2(side * 2.0, -s)) + off
	var b := _tex(p + Vector2(-side * s * 1.2, 0)) + off
	var c := _tex(p + Vector2(side * 2.0, s)) + off
	ci.draw_colored_polygon(PackedVector2Array([a, b, c]), Pal.BG)
	ci.draw_line(a, b, Pal.SKIN2, 2.0)
	ci.draw_line(b, c, Pal.INK, 2.5)


