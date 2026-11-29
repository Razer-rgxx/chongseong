extends SceneTree
## 미래 구역 가장자리(2026-11-29 둘레 건물 줄) 확인: 동쪽·남쪽·북쪽 끝 길에서 바깥을 본 그림.
## 돌리기: xvfb-run -a godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 960x540 -s scripts/debug/shots/shot_future_edge.gd -- <폴더>

func _frames(k: int) -> void:
	for i in k:
		await process_frame


func _init() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	change_scene_to_file("res://scenes/future/future.tscn")
	await _frames(60)
	var c: Node = current_scene
	var rules: Rules = c.get("rules")
	rules.debug_god = true
	var cam: Node = c.get("_camera")
	var W: float = FutureLayout.SIZE.x
	var H: float = FutureLayout.SIZE.y
	# [이름, 자리, 보는 쪽(yaw: forward = (-sin, -cos))]
	var spots: Array = [["east", Vector2(W - 3.0, 63.0), -PI / 2.0], ["south", Vector2(150.0, H - 2.0), PI], ["north", Vector2(110.0, 2.0), 0.0], ["west", Vector2(2.0, 62.0), PI / 2.0]]
	for s in spots:
		rules.lord.pos = s[1]
		rules.lord.prev_pos = s[1]
		cam.set("yaw", float(s[2]) + 0.35)
		cam.set("pitch", deg_to_rad(12.0))
		cam.set("third_distance", 9.0)
		await _frames(3)
		cam.call("snap")
		await _frames(30)
		root.get_texture().get_image().save_png(out + "/edge_%s.png" % s[0])
		print("shot ", s[0])
	quit()
