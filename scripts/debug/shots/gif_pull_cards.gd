extends SceneTree
## 뽑기 → 등급 연출 → 고르기 창(카드 기울기) 프레임을 찍는다. 프레임은 첫 인자 폴더에 f0000.png …
## 돌리기: xvfb-run -a godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 960x540 --fixed-fps 30 -s scripts/debug/shots/gif_pull_cards.gd -- <폴더> <등급>

var out: String = ""
var n: int = 0


func _shot() -> void:
	root.get_texture().get_image().save_png(out + "/f%04d.png" % n)
	n += 1


func _frames(k: int, every: int = 1) -> void:
	for i in k:
		await process_frame
		if i % every == 0:
			_shot()


func _mouse(p: Vector2) -> void:
	Input.warp_mouse(p)
	var ev := InputEventMouseMotion.new()
	ev.position = p
	ev.global_position = p
	root.push_input(ev)


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	var grade: int = int(args[1]) if args.size() > 1 else 3
	change_scene_to_file("res://scenes/world/main.tscn")
	for i in 40:
		await process_frame
	var m: Node = current_scene
	var rules: Rules = m.get("rules")
	rules.debug_god = true
	rules.debug_grade = grade
	for h in rules.hilts:
		h.zi = -1   # 언덕 재설계 사건 대신 예전 뽑기(고르기 창)로
	rules.give(rules.data.swords[10], 0)
	rules.give(rules.data.swords[100], 1)
	var h := rules.nearest_hilt(100.0)
	rules.lord.pos = h.pos + Vector2(0.0, 0.9)
	rules.lord.prev_pos = rules.lord.pos
	var cam: Node = m.get("_camera")
	cam.set("yaw", deg_to_rad(160.0))
	cam.set("third_distance", 6.0)
	cam.set("pitch", deg_to_rad(18.0))
	_mouse(Vector2(480, 520))
	for i in 20:
		await process_frame
	_shot()
	m.set("_want_pull", true)
	# 뽑는 동안 버팀 창마다 E를 눌러 준다
	var hud: Node = m.get("_hud")
	var t: int = 0
	while not hud.call("choice_open") and t < 600:
		if rules.pull_hilt != null and rules.pull_win_open > 0.0 and rules.pull_t >= rules.pull_win_open and rules.pull_t <= rules.pull_win_close:
			m.set("_want_pull", true)
		await process_frame
		_shot()
		t += 1
	print("choice open after ", t)
	await _frames(20)
	# 카드 위로 커서를 천천히 옮긴다(왼쪽 → 오른쪽 → 가운데)
	var path: Array = [Vector2(150, 300), Vector2(820, 300), Vector2(480, 300)]
	var from := Vector2(480, 520)
	for p in path:
		for k in 30:
			_mouse(from.lerp(p, (k + 1) / 30.0))
			await process_frame
			_shot()
		from = p
		await _frames(10)
	print("frames ", n)
	quit()
