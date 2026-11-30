extends SceneTree
## 변경 땅(마을 약탈 4단계) 모양 갤러리: FrontierBuilder로 땅을 짓고 RaidVillage 둘(하나는 부서짐)을 자리에 세워 찍는다.
## 돌리기: xvfb-run -a godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility -s scripts/debug/shots/shot_frontier.gd [-- 폴더/]
## 그림: frontier_far.png(입구 언덕에서 멀리 본 마을, 연기·깃발), frontier_near.png(마을 가까이), frontier_dusk.png(해 질 녘 화톳불).

const SIZE: Vector2 = Vector2(200.0, 160.0)
const ENTRY: Vector2 = Vector2(100.0, 0.0)
const SITES: Array[Vector2] = [Vector2(112.0, 38.0), Vector2(22.0, 104.0), Vector2(128.0, 118.0)]


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "/home/claude/shots/"
	DirAccess.make_dir_recursive_absolute(out)
	var world := Node3D.new()
	root.add_child(world)
	var t0: int = Time.get_ticks_msec()
	FrontierBuilder.build(world, SIZE, SITES, ENTRY)
	print("frontier built ms=", Time.get_ticks_msec() - t0, " blockers=", FrontierBuilder.circles.size())
	var d: GameData = GameData.load_default()
	var profiles: Array[Dictionary] = [
		{"name": "잿빛 언덕", "built": ["cottage", "woodcutter", "mason", "longhouse", "tower", "forge"], "defs": {"0": "crossbow", "1": "brazier", "6": "palisade", "7": "manual_blade"}, "residents": 4, "vault": 900},
		{"name": "북녘 개울", "built": ["cottage", "wall", "tower"], "defs": {"2": "crossbow"}, "residents": 2, "vault": 120},
	]
	var villages: Array[Node3D] = []
	for i in profiles.size():
		var v: Node3D = RaidVillage.build(profiles[i], d)
		v.position = Vector3(SITES[i].x * Grid.CELL, FrontierBuilder.site_y(i), SITES[i].y * Grid.CELL)
		world.add_child(v)
		villages.append(v)
	RaidVillage.set_broken(villages[0], &"house", "woodcutter")
	RaidVillage.set_broken(villages[0], &"turret", "1")
	var cam := Camera3D.new()
	cam.fov = 55.0
	cam.far = 2500.0
	world.add_child(cam)
	cam.make_current()
	var v0: Vector3 = villages[0].position + Grid.cells_to_world(RaidVillage.BEACON_AT)
	# 멀리: 입구 둔덕에서 남동쪽 마을을 본다
	var eye: Vector3 = Vector3(150.0, 0.0, 240.0)
	eye.y = FrontierBuilder.walk_height(Vector2(eye.x, eye.z) / Grid.CELL) + 16.0
	cam.look_at_from_position(eye, v0 + Vector3(0, 4.0, 0), Vector3.UP)
	await _frames(40)
	root.get_texture().get_image().save_png(out + "frontier_far.png")
	# 가까이: 남쪽 길 틈 밖에서 마을 안을 내려다본다
	var gate: Vector3 = villages[0].position + Grid.cells_to_world(RaidLayout.ENTRY)
	cam.look_at_from_position(gate + Vector3(-14.0, 13.0, 26.0), villages[0].position + Grid.cells_to_world(Vector2(22.0, 11.0)), Vector3.UP)
	await _frames(30)
	root.get_texture().get_image().save_png(out + "frontier_near.png")
	# 해 질 녘: 하늘과 빛을 밤 쪽으로
	var sun := world.get_node("Sun") as DirectionalLight3D
	var env: Environment = (world.get_node("Environment") as WorldEnvironment).environment
	sun.light_energy = 0.18
	env.ambient_light_energy = 0.3
	env.ambient_light_color = Color(0.4, 0.45, 0.6)
	env.fog_light_color = Color(0.08, 0.09, 0.12)
	if HillBuilder.sky_material:
		HillBuilder.sky_material.set_shader_parameter("night", 0.7)
	cam.look_at_from_position(eye, v0 + Vector3(0, 4.0, 0), Vector3.UP)
	await _frames(30)
	root.get_texture().get_image().save_png(out + "frontier_dusk.png")
	print("shots saved to ", out)
	quit()
