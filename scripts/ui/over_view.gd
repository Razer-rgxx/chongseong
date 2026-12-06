class_name OverView
extends Control
## 판 끝: 거쳐 간 주인, 남은 상처, 새김 기록.

signal again
signal to_title

var body: Control


func _ready() -> void:
	size = Vector2(1280, 720)
	add_child(Pal.backdrop())
	body = Control.new()
	body.size = Vector2(1280, 720)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(body)
	var b1 := Pal.button("다시", 24)
	b1.position = Vector2(470, 610)
	b1.size = Vector2(160, 54)
	b1.pressed.connect(func() -> void: again.emit())
	add_child(b1)
	var b2 := Pal.button("처음으로", 24)
	b2.position = Vector2(650, 610)
	b2.size = Vector2(160, 54)
	b2.pressed.connect(func() -> void: to_title.emit())
	add_child(b2)


func show_run(run: Run) -> void:
	for c in body.get_children():
		c.queue_free()
	var title := "언덕을 넘었다"
	var col := Pal.HAIR
	if run.end_reason == "broken":
		title = "칼이 부러졌다"
		col = Pal.WINE2
	elif run.end_reason == "owner":
		title = "주인이 모두 쓰러졌다"
		col = Pal.WINE2
	var t := Pal.label(title, 40, col, HORIZONTAL_ALIGNMENT_CENTER)
	t.position = Vector2(0, 60)
	t.size = Vector2(1280, 60)
	body.add_child(t)
	var reach := Pal.label("넘은 싸움 %d / %d" % [run.fight_index + (1 if run.won else 0), run.data.fights.size()], 18, Pal.STONE2, HORIZONTAL_ALIGNMENT_CENTER)
	reach.position = Vector2(0, 120)
	reach.size = Vector2(1280, 30)
	body.add_child(reach)
	var y := 180.0
	y = _section("거쳐 간 주인", ["  ".join(run.past_wielders)], y)
	var wounds: Array[String] = []
	for w in run.blade.wounds:
		wounds.append(Blade.describe(w))
	y = _section("남은 상처", wounds if not wounds.is_empty() else ["없음"], y)
	y = _section("새김", run.carve_log if not run.carve_log.is_empty() else ["없음"], y)
	_section("대장간", run.forge_log if not run.forge_log.is_empty() else ["없음"], y)


func _section(head: String, lines: Array, y: float) -> float:
	var h := Pal.label(head, 20, Pal.HAIR2)
	h.position = Vector2(300, y)
	body.add_child(h)
	y += 32
	for i in mini(lines.size(), 5):
		var l := Pal.label(str(lines[i]), 17, Pal.TEXT)
		l.position = Vector2(320, y)
		body.add_child(l)
		y += 26
	return y + 14
