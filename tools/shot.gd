extends SceneTree
## 화면 확인용: xvfb-run godot --path . -s tools/shot.gd
var main: Node2D
var f := 0
func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
func _process(_dt: float) -> bool:
	f += 1
	if f == 5:
		main.rng.seed = 3
		for i in 7: main.spawn_slop()
	if f == 60:
		main.cast_bolt(main.slops[0].pos)
		main.cast_shield(Vector2(400, 420))
		main.cast_fire(Vector2(900, 380), 0.8)
		main.combo = 6; main.gauge = 1.0
	if f == 72:
		root.get_viewport().get_texture().get_image().save_png("/tmp/slop1.png")
	if f == 74:
		main.boss_hp = 0; main.hit_boss(1, Vector2(640,150))
	if f == 110:
		root.get_viewport().get_texture().get_image().save_png("/tmp/slop2.png")
		return true
	return false
