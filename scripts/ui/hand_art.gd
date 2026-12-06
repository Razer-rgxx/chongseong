class_name HandArt
extends RefCounted
## 칼을 쥔 주먹 실루엣(그림이 올 때까지 자리 표시). (0,0)이 쥔 자리, 손목은 +y 쪽.

static func draw(ci: CanvasItem, at: Vector2, s: float, col: Color, sleeve: Color = Color(0, 0, 0, 0)) -> void:
	var shade := col.darkened(0.28)
	if sleeve.a <= 0.0:
		sleeve = Pal.CLOAK2.lerp(col, 0.18)
	# 소매(어두운 망토 소매, 아래로 넓어진다)
	var cuff := PackedVector2Array([Vector2(-40, 26), Vector2(40, 26), Vector2(54, 150), Vector2(-54, 150)])
	var cuff_in := PackedVector2Array([Vector2(-35, 30), Vector2(35, 30), Vector2(49, 150), Vector2(-49, 150)])
	ci.draw_colored_polygon(_place(cuff, at, s), Pal.INK)
	ci.draw_colored_polygon(_place(cuff_in, at, s), sleeve)
	ci.draw_colored_polygon(_place(PackedVector2Array([Vector2(8, 30), Vector2(35, 30), Vector2(49, 150), Vector2(14, 150)]), at, s), sleeve.darkened(0.3))
	ci.draw_line(at + Vector2(-38, 40) * s, at + Vector2(38, 40) * s, Pal.INK, 3.0 * s)
	_blob(ci, at, s, 4.0, Pal.INK)        # 외곽선
	_blob(ci, at, s, 0.0, col)
	# 아래 반은 그늘 한 톤
	ci.draw_rect(Rect2(at + Vector2(-44, 12) * s, Vector2(84, 26) * s), shade)
	# 손가락 사이 금
	for k in 3:
		var y := (-14.0 + k * 15.0) * s
		ci.draw_line(at + Vector2(-8 * s, y), at + Vector2(42 * s, y), Pal.INK, maxf(1.5, 2.5 * s))
	# 엄지
	ci.draw_line(at + Vector2(-46, -30) * s, at + Vector2(8, -40) * s, Pal.INK, 22 * s)
	ci.draw_line(at + Vector2(-44, -30) * s, at + Vector2(6, -39) * s, col.lightened(0.08), 15 * s)


static func _blob(ci: CanvasItem, at: Vector2, s: float, o: float, col: Color) -> void:
	ci.draw_rect(Rect2(at + Vector2(-44 - o, -30 - o) * s, Vector2(88 + o * 2, 68 + o * 2) * s), col)
	for k in 4:
		var y := (-22.0 + k * 15.0) * s
		ci.draw_circle(at + Vector2(44, y + 1) * s, (9 + o) * s, col)
	ci.draw_circle(at + Vector2(-44, 26) * s, (12 + o) * s, col)


static func _place(pts: PackedVector2Array, at: Vector2, s: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(at + p * s)
	return out
