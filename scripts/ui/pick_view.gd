class_name PickView
extends Control
## 이긴 뒤 고르기: 새 주인이 무리에 합류하거나, 무리 모두 회복. 칼이 사람을 고른다.

signal picked(index: int)

var box: Control


func _ready() -> void:
	size = Vector2(1280, 720)
	add_child(Pal.backdrop())
	var t := Pal.label("무리를 고른다", 34, Pal.HAIR, HORIZONTAL_ALIGNMENT_CENTER)
	t.position = Vector2(0, 46)
	t.size = Vector2(1280, 50)
	add_child(t)
	var s := Pal.label("나는 칼이다. 주인들이 한 명씩 나를 쥐고 나간다. 상처는 그대로 간다.", 17, Pal.STONE2, HORIZONTAL_ALIGNMENT_CENTER)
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
		var ch: Dictionary = run.choices[i]
		var card := Pal.button("")
		card.position = Vector2(640 + (i - (n - 1) * 0.5) * 370 - 165, 160)
		card.size = Vector2(330, 440)
		card.pressed.connect(func() -> void: picked.emit(i))
		box.add_child(card)
		var art := Control.new()
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.size = card.size
		art.clip_contents = true
		card.add_child(art)
		if ch.kind == "join":
			var w: WielderData = ch.wielder
			art.draw.connect(func() -> void: HandArt.draw(art, Vector2(165, 104), 0.9, w.color))
			if w.id == run.boss().wielder_id:
				_text(card, "쓰러진 상대의 손", 15, Pal.WINE2, 14)
			_text(card, "합류: " + w.name, 28, w.color.lightened(0.25), 262)
			_text(card, w.desc, 17, Pal.TEXT, 310, 70)
			_text(card, "체력 %d   무리 %d명이 된다" % [w.hp, run.party.size() + 1], 16, Pal.STONE2, 392)
		else:
			art.draw.connect(func() -> void: _draw_heal(art, run))
			_text(card, "모두 회복", 28, Pal.CYAN, 262)
			_text(card, "쓰러진 주인도 다시 일어나\n무리 모두 체력이 다 찬다", 17, Pal.TEXT, 310, 70)
			var lines: Array[String] = []
			for k in run.party.size():
				lines.append("%s %d/%d" % [run.party.members[k].name, run.party.hp[k], run.party.members[k].hp])
			_text(card, "  ".join(lines), 15, Pal.STONE2, 392)


func _text(card: Control, t: String, size: int, col: Color, y: float, h: float = 30.0) -> void:
	var l := Pal.label(t, size, col, HORIZONTAL_ALIGNMENT_CENTER)
	l.position = Vector2(10, y)
	l.size = Vector2(310, h)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.add_child(l)


## 회복 카드: 무리의 손을 작게 나란히.
func _draw_heal(ci: Control, run: Run) -> void:
	var n := run.party.size()
	for k in n:
		var x := 165.0 + (k - (n - 1) * 0.5) * 70.0
		HandArt.draw(ci, Vector2(x, 120), 0.36, run.party.members[k].color)
	ci.draw_arc(Vector2(165, 140), 120.0, 0.0, TAU, 48, Color(Pal.CYAN, 0.35), 3.0)
