extends SceneTree
## 바이옴 연출(BiomeFx, docs/biome_fx.md) 갤러리. 실제 장면을 열고 BiomeFx를 붙여 영주를 그 땅으로 옮겨 찍는다.
## 장면이 아직 BiomeFx를 부르지 않아도(기능팀 전) 여기서 attach·set_biome·update를 대신 부른다.
## 돌리기(장면 묶음 하나씩, 묶음을 안 주면 전부):
##   xvfb-run -a godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility --fixed-fps 30 --resolution 1280x720 -s scripts/debug/shots/shot_biomes.gd -- field|past|future|crypt|frontier|intro|<바이옴 id> [나갈 폴더]
## 그림은 <폴더>/<id>.png(기본 user://biomes/). "_off"가 붙은 것은 같은 자리의 BiomeFx 없는 그림.

## 묶음, 바이옴 id(그림 이름), 장면, 영주 자리(칸), 카메라 yaw(도), 들판 시계(초, -1 그대로), 비교 그림(off)도 찍나
const SHOTS: Array = [
	["field", &"old_field", "res://scenes/field/field.tscn", Vector2(84, 90), 30.0, 60.0, true],
	["field", &"brook", "res://scenes/field/field.tscn", Vector2(36, 58), 200.0, 300.0, false],
	["field", &"grove", "res://scenes/field/field.tscn", Vector2(24, 40), 300.0, 60.0, true],
	["field", &"marsh", "res://scenes/field/field.tscn", Vector2(139, 88), 120.0, 60.0, false],
	["field", &"hamlet", "res://scenes/field/field.tscn", Vector2(196, 64), 160.0, 60.0, false],
	["field", &"pass", "res://scenes/field/field.tscn", Vector2(190, 95), 270.0, 60.0, false],
	["past", &"past_lake", "res://scenes/past/past.tscn", Vector2(124, 61), 180.0, -1.0, false],
	["past", &"past_ember", "res://scenes/past/past.tscn", Vector2(38, 76), 0.0, -1.0, false],
	["future", &"future_neon", "res://scenes/future/future.tscn", Vector2(117, 51), 30.0, -1.0, true],
	["future", &"future_ruin", "res://scenes/future/future.tscn", Vector2(40, 54.5), 0.0, -1.0, false],
	["crypt", &"crypt", "res://scenes/crypt/crypt.tscn", Vector2(35, 66), 0.0, -1.0, false],
	["frontier", &"frontier", "res://scenes/frontier/frontier.tscn", Vector2(100, 14), 180.0, -1.0, false],
]

var out: String = "user://biomes/"


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var group: String = args[0] if args.size() > 0 else ""
	if args.size() > 1:
		out = args[1].trim_suffix("/") + "/"
	DirAccess.make_dir_recursive_absolute(out)
	var loaded: String = ""
	var scene: Node = null
	for s in SHOTS:
		if group != "" and group != "intro" and not (s[0] in group.split(",") or str(s[1]) in group.split(",")):
			continue
		if group == "intro" and s[1] != &"old_field":
			continue
		if s[2] != loaded:
			change_scene_to_file(s[2])
			await _wait(40)
			scene = current_scene
			loaded = s[2]
		await _shot(scene, s, group == "intro")
	quit()


func _shot(scene: Node, s: Array, intro: bool) -> void:
	var rules: Rules = scene.get("rules")
	rules.debug_god = true
	rules.freeze = 1000000   # 적이 덤비지 않게(그림만)
	var cam: Node = scene.get("_camera")
	cam.set("motion_blur", 0.0)
	var env: Environment = (scene.get_node("Environment") as WorldEnvironment).environment
	var clock: float = float(s[5])
	if clock >= 0.0:
		rules.field_clock = clock
	var night: float = FieldLayout.night_amount(clock) if clock >= 0.0 else 0.0
	rules.lord.pos = s[3]
	rules.lord.prev_pos = s[3]
	cam.set("yaw", deg_to_rad(float(s[4])))
	cam.set("pitch", deg_to_rad(18.0))
	cam.set("third_distance", 9.0)
	await _wait(2)
	cam.call("snap")
	await _wait(12)
	var lord: Node3D = scene.get("_lord")
	if s[6] and not intro:
		root.get_texture().get_image().save_png(out + str(s[1]) + "_off.png")
	var fx := BiomeFx.attach(scene as Node3D, scene.get("_camera") as Camera3D, env)
	fx.set_biome(s[1], intro)
	fx.update(0.0, lord.global_position, night)
	fx.snap()
	var frames: int = 42 if intro else 36
	for i in frames:
		fx.update(1.0 / 30.0, lord.global_position, night)
		await process_frame
	var name: String = ("intro_" + str(s[1])) if intro else str(s[1]) + ("_night" if night > 0.5 else "")
	root.get_texture().get_image().save_png(out + name + ".png")
	print("shot ", name, " fog=", env.fog_light_color, " dens=", env.fog_density, " sat=", env.adjustment_saturation)
	fx.process_mode = Node.PROCESS_MODE_DISABLED
	fx._restore()
	fx.queue_free()
	scene.get_node("BiomeFxPre").queue_free()
	await _wait(3)
