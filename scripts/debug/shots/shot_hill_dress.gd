extends SceneTree
## 언덕 꾸밈 갤러리(HillDress, HillBuilder.ZONE_DRESS): 1구역 낮(3인칭), 5구역, 9구역, 쿼터뷰, 넓게.
## 돌리기: DISPLAY=:99 godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 1280x720 -s scripts/debug/shots/shot_hill_dress.gd -- <폴더>
## 인자: 폴더 다음에 구역 번호들(예: -- /tmp/x 0 4 8)을 주면 그 구역만.

var out: String = "/tmp/"


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(out.path_join("hill_" + name + ".png"))
	print("shot ", name)


func _zone(m: Node, z: int) -> void:
	var rules: Rules = m.get("rules")
	rules.zone = z
	m.call("_dress_zone")
	m.call("_set_light", false, true)
	m.get("_hud").call("area_title", m.call("_zone_name"))


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	change_scene_to_file("res://scenes/world/main.tscn")
	await _wait(60)
	var m: Node = current_scene
	var rules: Rules = m.get("rules")
	rules.debug_god = true
	var cam: Node = m.get("_camera")
	cam.set("yaw", 0.0)
	await _wait(40)
	_shot("z1_day")
	cam.set("yaw", deg_to_rad(150.0))
	await _wait(30)
	_shot("z1_back")
	cam.set("yaw", deg_to_rad(20.0))
	cam.set("third_distance", 24.0)
	cam.set("pitch", deg_to_rad(20.0))
	await _wait(40)
	_shot("z1_wide")
	# 가장자리 가까이(둘레 잔해를 본다): 서쪽 변 가운데에서 바깥(-x)을 본다
	var home: Vector2 = rules.lord.pos
	rules.lord.pos = Vector2(2.0, rules.lord.pos.y)
	rules.lord.prev_pos = rules.lord.pos
	cam.set("yaw", deg_to_rad(90.0))
	cam.set("third_distance", 7.0)
	cam.set("pitch", deg_to_rad(14.0))
	await _wait(50)
	_shot("z1_edge")
	rules.lord.pos = home
	rules.lord.prev_pos = home
	cam.set("third_distance", 8.0)
	cam.set("pitch", deg_to_rad(22.0))
	cam.set("yaw", 0.0)
	_zone(m, 4)
	await _wait(40)
	_shot("z5_day")
	_zone(m, 5)
	await _wait(40)
	_shot("z6_day")
	_zone(m, 8)
	await _wait(40)
	_shot("z9_day")
	cam.set("yaw", deg_to_rad(-120.0))
	await _wait(30)
	_shot("z9_side")
	cam.call("toggle_mode")
	_zone(m, 0)
	await _wait(40)
	_shot("z1_quarter")
	quit()
