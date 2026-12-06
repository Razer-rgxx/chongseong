extends Control
## 시작 화면: 제목, 시작, 끝내기.


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(Pal.backdrop())
	var art := SwordArt.get_art("res://assets/swords/mine_plain.png")
	var sp := Sprite2D.new()
	sp.texture = art.texture
	sp.scale = Vector2.ONE * (560.0 / art.length())
	sp.position = Vector2(900, 380)
	sp.rotation = 0.42
	sp.modulate = Color(1, 1, 1, 0.9)
	add_child(sp)
	var t := Pal.label("드래그 칼싸움", 64, Pal.TEXT)
	t.position = Vector2(120, 190)
	add_child(t)
	var s := Pal.label("(가제)   나는 칼이다. 상대를 읽고, 그어서 막고, 그어서 벤다.", 18, Pal.STONE2)
	s.position = Vector2(124, 284)
	add_child(s)
	var start := Pal.button("시작", 26)
	start.position = Vector2(124, 380)
	start.size = Vector2(220, 58)
	start.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/game.tscn"))
	add_child(start)
	if not OS.has_feature("web"):
		var quit := Pal.button("끝내기", 26)
		quit.position = Vector2(124, 454)
		quit.size = Vector2(220, 58)
		quit.pressed.connect(func() -> void: get_tree().quit())
		add_child(quit)
