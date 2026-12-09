class_name ArrowLayer
extends Node2D
## 날아가는 화살(Battle.arrows)을 그린다: 나무 살, 쇠 촉, 깃. 규칙은 읽기만 한다. (0,0)이 월드 원점, ground_y가 땅.

var battle: Battle
var ground_y: float = 0.0


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if battle == null:
		return
	for a: Dictionary in battle.arrows:
		var dir: float = signf(float(a["vx"]))
		var head: Vector2 = Vector2(roundf(float(a["x"])), roundf(ground_y + float(a["y"])))
		var tail: Vector2 = head - Vector2(dir * 18.0, 0)
		# 빠르게 나는 느낌: 뒤로 흐린 꼬리
		draw_line(tail - Vector2(dir * 10.0, 0), tail, Color(1, 1, 1, 0.18), 1.0)
		draw_line(tail, head, Color("b08050"), 1.0)
		draw_colored_polygon(PackedVector2Array([head + Vector2(dir * 4.0, 0), head + Vector2(0, -2), head + Vector2(0, 2)]), Color("dfe6ea"))
		draw_line(tail, tail + Vector2(-dir * 3.0, -2), Color("e8e2d4"), 1.0)
		draw_line(tail, tail + Vector2(-dir * 3.0, 2), Color("e8e2d4"), 1.0)
