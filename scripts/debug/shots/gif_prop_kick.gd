extends SceneTree
## 물건 튀기(PropKick, docs/hit_juice.md 3번)만 찍는다: 낮 들판(불탄 마을 등)에서 통·상자·항아리가 가장 많이 모인 곳 곁에 서서 몇 번 벤다.
## 돌리기: xvfb-run -a godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 960x540 --fixed-fps 60 -s scripts/debug/shots/gif_prop_kick.gd -- <폴더> <프레임 수>

var out: String = ""
var n: int = 0


func _frames(k: int) -> void:
	for i in k:
		await process_frame


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	var frames: int = int(args[1]) if args.size() > 1 else 240
	change_scene_to_file("res://scenes/field/field.tscn")
	await _frames(40)
	var c: Node = current_scene
	var rules: Rules = c.get("rules")
	rules.debug_god = true
	rules.field_clock = 60.0   # 한낮
	rules.give(rules.data.swords[60], 0)
	var props: Array = []
	for p in get_nodes_in_group(PropKick.GROUP):   # 통·상자·항아리(PropKick.make)만
		if float((p as Node3D).get_meta("kick_mass", 0.0)) in [1.3, 1.1, 0.7]:
			props.append(p)
	print("kickable ", props.size())
	# 3m 안에 물건이 가장 많은 것
	var best: Node3D = null
	var most: int = -1
	for p in props:
		var k: int = 0
		for q in props:
			if (p as Node3D).global_position.distance_to((q as Node3D).global_position) < 3.0:
				k += 1
		if k > most:
			most = k
			best = p
	var at: Vector2 = Grid.world_to_cells(best.global_position)
	rules.lord.pos = at + Vector2(1.1, 0.0)
	rules.lord.prev_pos = rules.lord.pos
	var cam: Node = c.get("_camera")
	cam.set("yaw", PI / 2.0 + 0.9)   # 영주 뒤 비스듬히, 물건 쪽(서쪽)을 본다
	cam.set("pitch", deg_to_rad(24.0))
	cam.set("third_distance", 5.5)
	await _frames(3)
	cam.call("snap")
	await _frames(10)
	for f in frames:
		if f % 40 == 10:
			Input.action_press("attack")
		elif f % 40 == 14:
			Input.action_release("attack")
		await process_frame
		root.get_texture().get_image().save_png(out + "/f%04d.png" % n)
		n += 1
	print("frames ", n, " near ", most)
	quit()
