class_name PickView
extends Control
## 이긴 뒤 새 주인 셋 중 하나 고르기. 칼이 사람을 고른다.

signal picked(index: int)

var box: Control


func _ready() -> void:
	size = Vector2(1280, 720)
	add_child(Pal.backdrop())
	var t := Pal.label("새 주인을 고른다", 34, Pal.HAIR, HORIZONTAL_ALIGNMENT_CENTER)
	t.position = Vector2(0, 46)
	t.size = Vector2(1280, 50)
	add_child(t)
	var s := Pal.label("나는 칼이다. 다음 싸움은 이 손으로 한다. 상처는 그대로 간다.", 17, Pal.STONE2, HORIZONTAL_ALIGNMENT_CENTER)
	s.position = Vector2(0, 100)
	s.size = Vector2(1280, 30)
	add_child(s)
	box = Control.new()
	box.size = Vector2(1280, 720)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)


func show_choices(run: Run) -> void:
	for c in box.get_children():
		c.queue_free()
	var n := run.choices.size()
	for i in n:
		var w := run.choices[i]
		var card := Pal.button("")
		card.position = Vector2(640 + (i - (n - 1) * 0.5) * 370 - 165, 160)
		card.size = Vector2(330, 440)
		card.pressed.connect(func() -> void: picked.emit(i))
		box.add_child(card)
		var art := Control.new()
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.size = card.size
		art.clip_contents = true
		art.draw.connect(func() -> void: HandArt.draw(art, Vector2(165, 104), 0.9, w.color))
		card.add_child(art)
		if w.id == run.foe().wielder_id:
			var tag := Pal.label("쓰러진 상대의 손", 15, Pal.WINE2, HORIZONTAL_ALIGNMENT_CENTER)
			tag.position = Vector2(0, 14)
			tag.size = Vector2(330, 24)
			card.add_child(tag)
		var nm := Pal.label(w.name, 28, w.color.lightened(0.25), HORIZONTAL_ALIGNMENT_CENTER)
		nm.position = Vector2(0, 262)
		nm.size = Vector2(330, 40)
		card.add_child(nm)
		var d := Pal.label(w.desc, 17, Pal.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
		d.position = Vector2(10, 310)
		d.size = Vector2(310, 70)
		card.add_child(d)
		var hp := Pal.label("체력 %d" % w.hp, 16, Pal.STONE2, HORIZONTAL_ALIGNMENT_CENTER)
		hp.position = Vector2(0, 392)
		hp.size = Vector2(330, 30)
		card.add_child(hp)
