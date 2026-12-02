extends SceneTree
## 바이옴 연출(BiomeFx, docs/biome_fx.md) 갤러리. 실제 장면을 열면 장면이 붙인 BiomeFx(`_biome`)를 그대로 쓰고,
## 영주를 그 땅으로 옮기면 장면이 스스로 set_biome을 부른다(들판·과거·미래). 섞기는 snap으로 끝내고 찍는다.
## 돌리기(장면 묶음 하나씩, 묶음을 안 주면 walk 빼고 전부):
##   xvfb-run -a godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility --fixed-fps 30 --resolution 1280x720 -s scripts/debug/shots/shot_biomes.gd -- field|past|future|crypt|frontier|intro|walk|<바이옴 id> [나갈 폴더]
## 그림은 <폴더>/<id>.png(기본 user://biomes/). "_off"가 붙은 것은 같은 자리의 BiomeFx 없는 그림.
## walk: 들판을 열어(처음 들어선 검은 띠 enter_*) 옛 싸움터에서 안개 늪으로 걸어 넘어가며 섞이는 중(walk_1)과 다 섞인 뒤(walk_2)를 찍는다.

## 묶음, 바이옴 id(그림 이름), 장면, 영주 자리(칸), 카메라 yaw(도), 들판 시계(초, -1 그대로), 비교 그림(off)도 찍나
const SHOTS: Array = [
	["field", &"old_field", "res://scenes/field/field.tscn", Vector2(84, 90), 30.0, 60.0, true],
	["field", &"brook", "res://scenes/field/field.tscn", Vector2(36, 58), 200.0, 300.0, false],
	["field", &"grove", "res://scenes/field/field.tscn", Vector2(24, 40), 300.0, 60.0, true],
	["field", &"marsh", "res://scenes/field/field.tscn", Vector2(139, 88), 120.0, 60.0, true],
	["field", &"hamlet", "res://scenes/field/field.tscn", Vector2(196, 64), 160.0, 60.0, false],
	["field", &"pass", "res://scenes/field/field.tscn", Vector2(190, 95), 270.0, 60.0, false],
	["past", &"past_lake", "res://scenes/past/past.tscn", Vector2(124, 61), 180.0, -1.0, false],
	["past", &"past_ember", "res://scenes/past/past.tscn", Vector2(38, 76), 0.0, -1.0, false],
	["future", &"future_neon", "res://scenes/future/future.tscn", Vector2(117, 51), 30.0, -1.0, true],
	["future", &"future_ruin", "res://scenes/future/future.tscn", Vector2(40, 54.5), 0.0, -1.0, false],
	["crypt", &"crypt", "res://scenes/crypt/crypt.tscn", Vector2(35, 66), 0.0, -1.0, true],
	["frontier", &"frontier", "res://scenes/frontier/frontier.tscn", Vector2(100, 14), 180.0, -1.0, true],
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
	if group == "walk":
		await _walk()
		quit()
		return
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


func _prep(scene: Node, clock: float) -> Rules:
	var rules: Rules = scene.get("rules")
	rules.debug_god = true
	rules.freeze = 1000000   # 적이 덤비지 않게(그림만)
	scene.get("_camera").set("motion_blur", 0.0)
	if clock >= 0.0:
		rules.field_clock = clock
	return rules


func _place(scene: Node, at: Vector2, yaw: float) -> void:
	var rules: Rules = scene.get("rules")
	var cam: Node = scene.get("_camera")
	rules.lord.pos = at
	rules.lord.prev_pos = at
	cam.set("yaw", deg_to_rad(yaw))
	cam.set("pitch", deg_to_rad(18.0))
	cam.set("third_distance", 9.0)
	await _wait(2)
	cam.call("snap")


## 장면의 BiomeFx를 잠깐 끄고(얹은 값을 걷고 입자를 숨긴다) 찍는다.
func _shot_off(scene: Node, fx: BiomeFx, path: String) -> void:
	fx.process_mode = Node.PROCESS_MODE_DISABLED
	scene.get_node("BiomeFxPre").process_mode = Node.PROCESS_MODE_DISABLED
	fx._restore()
	fx.visible = false
	await _wait(6)
	root.get_texture().get_image().save_png(path)
	fx.visible = true
	fx.process_mode = Node.PROCESS_MODE_INHERIT
	scene.get_node("BiomeFxPre").process_mode = Node.PROCESS_MODE_INHERIT
	await _wait(2)


func _shot(scene: Node, s: Array, intro: bool) -> void:
	var clock: float = float(s[5])
	var rules: Rules = _prep(scene, clock)
	var night: float = FieldLayout.night_amount(clock) if clock >= 0.0 else 0.0
	await _place(scene, s[3], float(s[4]))
	await _wait(6)
	var fx: BiomeFx = scene.get("_biome")
	if fx.biome() != s[1] or intro:
		fx.set_biome(s[1], intro)   # 장면이 같은 걸 이미 골랐으면 그대로(무덤·변경 땅은 늘 하나)
	fx.snap()
	await _wait(6)
	if s[6] and not intro:
		await _shot_off(scene, fx, out + str(s[1]) + "_off.png")
	fx.snap()
	await _wait(42 if intro else 150)   # 새로 켠 입자층이 차오르고 첫 진입 검은 띠가 빠질 때까지
	var name: String = ("intro_" + str(s[1])) if intro else str(s[1]) + ("_night" if night > 0.5 else "")
	root.get_texture().get_image().save_png(out + name + ".png")
	var env: Environment = (scene.get_node("Environment") as WorldEnvironment).environment
	print("shot ", name, " biome=", fx.biome(), " fog=", env.fog_light_color, " dens=", env.fog_density, " sat=", env.adjustment_saturation, " rules_area=", FieldLayout.area_at(rules.lord.pos))


## 실제 흐름: 들판을 열면 첫 지역에 검은 띠, 걸어서 옛 싸움터 → 안개 늪으로 넘어가면 장면이 set_biome(섞기).
func _walk() -> void:
	change_scene_to_file("res://scenes/field/field.tscn")
	while current_scene == null or current_scene.get("_biome") == null:
		await process_frame
	var scene: Node = current_scene
	_prep(scene, 60.0)
	await _wait(24)
	root.get_texture().get_image().save_png(out + "enter_" + str(scene.get("_area")) + ".png")
	print("enter area=", scene.get("_area"), " biome=", (scene.get("_biome") as BiomeFx).biome())
	await _place(scene, Vector2(98, 90), 90.0)
	await _wait(120)
	var fx: BiomeFx = scene.get("_biome")
	root.get_texture().get_image().save_png(out + "walk_0.png")
	print("walk_0 biome=", fx.biome())
	var rules: Rules = scene.get("rules")
	var at: Vector2 = Vector2(98, 90)
	var crossed: int = -1
	var i: int = 0
	while i < 400:
		var nxt: Vector2 = at.move_toward(Vector2(124, 90), 0.2)
		rules.lord.prev_pos = at
		rules.lord.pos = nxt
		at = nxt
		await process_frame
		if crossed < 0 and fx.biome() == &"marsh":
			crossed = i
		if crossed >= 0 and i == crossed + 30:
			root.get_texture().get_image().save_png(out + "walk_1.png")
			print("walk_1 (섞는 중) biome=", fx.biome())
		if crossed >= 0 and i >= crossed + 110:
			break
		i += 1
	root.get_texture().get_image().save_png(out + "walk_2.png")
	print("walk_2 biome=", fx.biome(), " crossed at frame ", crossed)
