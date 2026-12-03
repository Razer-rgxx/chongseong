extends SceneTree
## Mixamo가 없을 때의 Quaternius CC0 사람 모델 갤러리(2026-12-03): 영주(서 있기·베기·달리기)와 사람형 적을 늘어놓고,
## 언덕 장면에서 영주 등 뒤 3인칭 한 장.
## 돌리기: godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility -s scripts/debug/shots/shot_cc0_models.gd -- <폴더> [hill]
## 그림: <폴더>/cc0_lineup.png, cc0_lord_*.png, (hill이면) cc0_hill.png

var out: String = "/home/claude/shots/"


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(out + "cc0_" + name + ".png")
	print("shot ", name)


func _init() -> void:
	var args: Array = Array(OS.get_cmdline_user_args())
	if not args.is_empty():
		out = str(args[0]).trim_suffix("/") + "/"
	if args.has("hill"):
		await _hill()
	else:
		await _gallery()
	quit()


func _gallery() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.3, 0.32, 0.34)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.52, 0.48)
	e.ambient_light_energy = 0.8
	env.environment = e
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.5, 0)
	sun.light_energy = 1.4
	sun.shadow_enabled = true
	world.add_child(sun)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 40)
	floor_mi.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.28, 0.26, 0.22)
	floor_mi.material_override = fm
	world.add_child(floor_mi)
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.fov = 40.0
	cam.make_current()
	var game: GameData = GameData.load_default()
	# 영주 셋: 서 있기, 베기(칼이 맞는 때), 달리기
	var lords: Array[LordCharacter] = []
	for i in 3:
		var c := LordCharacter.new()
		world.add_child(c)
		c.position = Vector3(-3.0 + i * 1.6, 0, 0)
		c.rotation.y = PI * 0.15
		c.set_sword(Sword.new(game.swords[120], game), game.grades)
		lords.append(c)
	await _frames(3)
	print("folk=", lords[0].folk, " anims=", lords[0].anims.keys())
	CosmeticRig.apply(lords[0], lords[0], {"cape": _first_cape()}, false)
	await _frames(3)
	lords[1].play("slash", 1.0)
	lords[2].play("run", 1.0)
	await _frames(2)
	# 베기: 칼이 맞는 때에 멈춘다
	var name: String = "slash1"
	var p := lords[1].find_child("AnimationPlayer", true, false) as AnimationPlayer
	p.seek(lords[1].contact(name), true)
	lords[1].set_frozen(true)
	# 적 사람형
	var ids: Array[String] = ["4_archer", "5_shield", "6_charger", "7_bomber", "8_caller", "2_giant", "3_boss", "10_grave_knight"]
	var x: float = 2.0
	for id in ids:
		var d := load("res://data/enemies/" + id + ".tres") as EnemyData
		var en := Enemy.new()
		en.data = d
		en.radius = d.radius
		en.pos = Vector2(10, 10)
		var v := EnemyView.new()
		v.setup(en)
		world.add_child(v)
		var big: float = 1.0 if not (id.contains("giant") or id.contains("boss") or id.contains("knight")) else 2.2
		x += 0.8 * big
		v.position = Vector3(x, 0, 0)
		v.rotation.y = PI * 0.12
		x += 0.8 * big + 0.3
	await _frames(10)
	var mid: float = (x - 3.0) / 2.0 - 1.0
	cam.look_at_from_position(Vector3(mid, 3.6, -17.0), Vector3(mid, 1.6, 0))
	await _frames(5)
	_shot("lineup")
	cam.look_at_from_position(Vector3(-1.4, 1.5, -5.0), Vector3(-1.4, 1.0, 0))
	await _frames(5)
	_shot("lord_front")
	cam.look_at_from_position(Vector3(-1.4, 1.8, 4.5), Vector3(-1.4, 1.0, 0))
	await _frames(5)
	_shot("lord_back")
	cam.look_at_from_position(Vector3(4.5, 1.6, -6.5), Vector3(4.5, 1.0, 0))
	await _frames(5)
	_shot("enemies_small")
	cam.look_at_from_position(Vector3(x - 5.5, 3.0, -11.0), Vector3(x - 5.5, 2.2, 0))
	await _frames(5)
	_shot("enemies_big")


func _first_cape() -> String:
	var t: CosmeticTable = Cosmetics.table()
	for it in t.items:
		var ci := it as CosmeticItem
		if ci.slot == &"cape" and ci.id != t.default_of(&"cape"):
			return String(ci.id)
	return ""


func _hill() -> void:
	change_scene_to_file("res://scenes/world/main.tscn")
	await _frames(40)
	var m: Node = current_scene
	var rules: Rules = m.get("rules")
	rules.debug_god = true
	rules.give(rules.data.swords[40], 0)
	var cam: Node = m.get("_camera")
	cam.set("yaw", deg_to_rad(20.0))
	cam.set("third_distance", 5.0)
	cam.set("pitch", deg_to_rad(16.0))
	await _frames(40)
	_shot("hill")
