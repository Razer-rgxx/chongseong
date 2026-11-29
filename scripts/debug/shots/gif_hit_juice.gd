extends SceneTree
## 손맛 꾸밈(docs/hit_juice.md)을 실제 싸움으로 프레임 찍기. 영주가 가장 가까운 적을 보고 계속 벤다.
## 돌리기: xvfb-run -a godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 960x540 --fixed-fps 60 -s scripts/debug/shots/gif_hit_juice.gd -- <폴더> <hill|crypt> <프레임 수>

var out: String = ""
var n: int = 0


func _shot() -> void:
	root.get_texture().get_image().save_png(out + "/f%04d.png" % n)
	n += 1


func _frames(k: int) -> void:
	for i in k:
		await process_frame


func _face(rules: Rules, cam: Node) -> void:
	var best: Enemy = null
	var bd: float = 1e9
	for e in rules.enemies:
		var d: float = e.pos.distance_squared_to(rules.lord.pos)
		if d < bd:
			bd = d
			best = e
	if best != null:
		var v: Vector2 = best.pos - rules.lord.pos
		var want: float = atan2(-v.x, -v.y)
		var cur: float = float(cam.get("yaw"))
		cam.set("yaw", lerp_angle(cur, want, 0.25))


func _fight(sc: Node, rules: Rules, cam: Node, frames: int) -> void:
	for f in frames:
		_face(rules, cam)
		if f % 4 == 0:
			Input.action_press("attack")
		elif f % 4 == 2:
			Input.action_release("attack")
		await process_frame
		_shot()


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	var which: String = args[1] if args.size() > 1 else "hill"
	var frames: int = int(args[2]) if args.size() > 2 else 300
	if which == "hill":
		change_scene_to_file("res://scenes/world/main.tscn")
		await _frames(40)
		var m: Node = current_scene
		var rules: Rules = m.get("rules")
		rules.debug_god = true
		for h in rules.hilts:
			h.zi = -1
		rules.hz = null   # 첫 구역 정산 대신 보통 밤
		rules.use_hill_events = false
		var big: SwordData = null
		for s in rules.data.swords:
			if s.form == 2 and s.grade == 3:
				big = s
				break
		rules.give(big if big else rules.data.swords[60], 0)
		var cam: Node = m.get("_camera")
		cam.set("pitch", deg_to_rad(22.0))
		cam.set("third_distance", 7.5)
		rules.start_night()
		await _frames(30)
		var L: Vector2 = rules.lord.pos
		for k in 4:
			var a: float = k * TAU / 4.0
			rules.spawn_at(&"wraith", L + Vector2(cos(a), sin(a)) * 3.0)
		rules.spawn_at(&"shield", L + Vector2(0, -3.5))
		rules.spawn_at(&"giant", L + Vector2(2.5, -2.5))
		await _fight(m, rules, cam, frames)
	else:
		change_scene_to_file("res://scenes/crypt/crypt.tscn")
		await _frames(20)
		var c: Node = current_scene
		var rules2: Rules = c.get("rules")
		rules2.debug_god = true
		var cam2: Node = c.get("_camera")
		rules2.lord.pos = Vector2(35.0, 51.6)
		rules2.lord.prev_pos = rules2.lord.pos
		cam2.set("yaw", 0.0)
		cam2.set("pitch", deg_to_rad(26.0))
		cam2.set("third_distance", 8.0)
		await _frames(3)
		cam2.call("snap")
		await _fight(c, rules2, cam2, frames)
	print("frames ", n)
	quit()
