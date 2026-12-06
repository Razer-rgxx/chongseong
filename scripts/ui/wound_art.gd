class_name WoundArt
extends RefCounted
## 칼 위 상처의 덧그림(휨, 금, 새김). 떨어져 나간 날 자체는 BladeSkin이 그림을 깎아 낸다.
## 좌표는 SwordArt 텍스처 픽셀. off: 텍스처 가운데(256,256)를 어디에 둘지(스프라이트 offset과 같게).


static func _tex(p: Vector2) -> Vector2:
	return p - Vector2(256, 256)


## 상처 자리(텍스처 좌표)와 어느 날인지(-1 왼쪽, 1 오른쪽, 0 칼끝).
static func wound_pos(art: SwordArt, w: Dictionary) -> Array:
	var side: float = w.get("side", 1.0)
	var p := art.edge_point(float(w.get("t", 0.5)), side)
	return [p, side]


static func draw_wounds(ci: CanvasItem, art: SwordArt, wounds: Array[Dictionary], s: float, off: Vector2 = Vector2.ZERO) -> void:
	for w in wounds:
		var sp := wound_pos(art, w)
		var p: Vector2 = sp[0]
		var side: float = sp[1]
		var inward := -side if side != 0.0 else 1.0
		var e := art.edge(p.y)
		var width := e.y - e.x
		var r := BladeSkin.notch_radius(float(w.get("size", 0.5)))
		# 깎인 자리 안쪽 끝에서 시작
		var q := p + Vector2(inward * r * 0.55, 0) if side != 0.0 else p + Vector2(0, r * 0.7)
		match w.kind:
			"bend":
				var a := q + Vector2(0, -12 * s)
				var m := q + Vector2(inward * width * 0.35, 5 * s)
				var b := q + Vector2(inward * width * 0.7, -7 * s)
				var pts := PackedVector2Array([_tex(a) + off, _tex(m) + off, _tex(b) + off])
				ci.draw_polyline(pts, Pal.INK, 5.0 * s)
				for i in pts.size():
					pts[i] += Vector2(0, 3 * s)
				ci.draw_polyline(pts, Pal.STONE2, 2.0 * s)
			"crack":
				var pts := PackedVector2Array()
				for j in 7:
					var f := float(j) / 6.0
					var zig := (4.0 if j % 2 == 0 else -4.0) * s
					var dirv := Vector2(inward * width * 0.95 * f, zig + f * 10.0 * s) if side != 0.0 else Vector2(zig, f * 60.0 * s)
					pts.append(_tex(q + dirv) + off)
				ci.draw_polyline(pts, Pal.INK, 3.5 * s)
				ci.draw_polyline(pts, Color(Pal.WINE2, 0.6), 1.3 * s)
		if w.power != "":
			var c := _tex(q + Vector2(inward * width * 0.25, 0)) + off
			ci.draw_circle(c, 13.0 * s, Color(Pal.CYAN, 0.25))
			var rr := 7.0 * s
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -rr), c + Vector2(rr, 0), c + Vector2(0, rr), c + Vector2(-rr, 0)]), Pal.CYAN)
