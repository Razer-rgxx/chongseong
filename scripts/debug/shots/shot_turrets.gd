extends SceneTree
## 터렛 갤러리(docs/village_raid.md 3단계 모양): 시대별 터렛 14종을 세 줄(당대·과거·미래)로 세우고, 빈 자리 표시와 무기 든 주민,
## 효과 몇 개(화살·번개·레일·화로·전류·가시·지뢰·칼바퀴·부서짐)를 터뜨린 그림을 찍는다.
## 돌리기: xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility -s scripts/debug/shots/shot_turrets.gd [-- 폴더/]
## 그림은 <폴더>turrets_clean.png(효과 없음), turrets.png(효과), turrets_near_<시대>.png(줄마다 가까이). 폴더 기본은 /home/claude/shots/.

const ROWS: Array = [
	[&"crossbow", &"brazier", &"spikes", &"palisade", &"manual_blade"],
	[&"rune_pillar", &"dragon_maw", &"bone_fence", &"bronze_wheel"],
	[&"rail_turret", &"tesla_coil", &"mine", &"laser_wall", &"cyber_blade"],
]
const GAP: float = 5.2
const ROW_GAP: float = 6.5

var _out: String = "/home/claude/shots/"


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	await _frames(3)
	root.get_texture().get_image().save_png(_out + name + ".png")
	print("shot ", name)


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty():
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.13, 0.14, 0.16)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5, 0.48, 0.46)
	e.ambient_light_energy = 0.55
	e.glow_enabled = true
	e.glow_intensity = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.85, 0.5, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	world.add_child(sun)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 40)
	floor_mi.mesh = pm
	floor_mi.material_override = VillageBuilder.dirt()
	floor_mi.position = Vector3(0, 0, -6)
	world.add_child(floor_mi)

	var turrets: Dictionary = {}   # id → [노드, 자리]
	var row_nodes: Array = [[], [], []]
	for r in ROWS.size():
		var row: Array = ROWS[r]
		for i in row.size():
			var id: StringName = row[i]
			var n := TurretArt.build(id)
			var at := Vector3((i - (row.size() - 1) * 0.5) * GAP, 0, -r * ROW_GAP)
			n.position = at
			n.rotation.y = PI * 0.8   # 앞(-Z)이 카메라 쪽(+Z)을 비스듬히 보게
			world.add_child(n)
			turrets[id] = [n, at]
			(row_nodes[r] as Array).append(n)
	# 첫 줄 오른쪽 끝: 빈 자리 표시와 무기 든 주민
	var slot := TurretArt.slot_marker()
	slot.position = Vector3(3.5 * GAP, 0, 0)
	world.add_child(slot)
	var npc_at := Vector3(3.5 * GAP, 0, -ROW_GAP)
	if NpcModel.available():
		var npc := NpcModel.new()
		npc.model = "man"
		npc.tint = Color(0.36, 0.3, 0.22)
		npc.rotation.y = PI * 0.85   # 카메라 쪽(+Z)을 비스듬히 본다
		npc.position = npc_at
		world.add_child(npc)
		npc.arm(true)
		var npc2 := NpcModel.new()
		npc2.model = "girl"
		npc2.tint = Color(0.4, 0.34, 0.2)
		npc2.rotation.y = PI * 1.15
		npc2.position = npc_at + Vector3(1.4, 0, 0.6)
		npc2.arm(true)   # 트리에 들기 전에 불러도 _ready 뒤에 붙는다
		world.add_child(npc2)
	var hidden := TurretArt.build(&"spikes")   # 숨은 함정(덮개만)
	hidden.position = Vector3(3.5 * GAP, 0, -2 * ROW_GAP)
	world.add_child(hidden)
	TurretArt.set_shown(hidden, false)
	var hidden_mine := TurretArt.build(&"mine")
	hidden_mine.position = Vector3(3.5 * GAP + 1.8, 0, -2 * ROW_GAP)
	world.add_child(hidden_mine)
	TurretArt.set_shown(hidden_mine, false)

	var cam := Camera3D.new()
	world.add_child(cam)
	cam.fov = 42.0
	cam.make_current()
	cam.look_at_from_position(Vector3(4.0, 15.0, 19.0), Vector3(4.0, 0.6, -6.0))
	await _frames(20)
	await _shot("turrets_clean")

	var fx := TurretFx.new()
	world.add_child(fx)
	Engine.time_scale = 0.08   # 효과가 짧아 그림을 찍는 몇 프레임 사이에 사라지지 않게 늦춘다
	for r in ROWS.size():
		_fire_row(fx, turrets, r)
	await _frames(1)
	await _shot("turrets")
	Engine.time_scale = 1.0

	# 줄마다 가까이: 모양(효과 없음)과 효과
	var names: Array[String] = ["now", "past", "future"]
	for r in ROWS.size():
		var z: float = -r * ROW_GAP
		var w: float = (ROWS[r] as Array).size() * GAP
		for rr in ROWS.size():
			for n in row_nodes[rr]:
				(n as Node3D).visible = rr == r
		cam.look_at_from_position(Vector3(0.0, 5.0, z + w * 0.68 + 2.0), Vector3(0.0, 1.0, z))
		await _frames(60)   # 앞 효과가 다 사라진 뒤
		await _shot("turrets_near_" + names[r])
		Engine.time_scale = 0.08
		_fire_row(fx, turrets, r)
		await _frames(1)
		await _shot("turrets_fx_" + names[r])
		Engine.time_scale = 1.0
	cam.look_at_from_position(npc_at + Vector3(0.7, 1.7, 3.2), npc_at + Vector3(0.7, 1.0, 0))
	await _shot("turrets_npc")
	quit()


## 한 줄의 터렛마다 효과 하나씩(자리는 터렛 앞 +Z 쪽 영주가 있을 만한 곳).
func _fire_row(fx: TurretFx, turrets: Dictionary, r: int) -> void:
	for id in ROWS[r]:
		var at: Vector3 = turrets[id][1]
		var node: Node3D = turrets[id][0]
		var foe: Vector3 = at + Vector3(1.8, 1.0, 3.0)
		match id:
			&"crossbow": fx.shot(at + Vector3(0, 2.7, 0), foe, id)
			&"rune_pillar": fx.shot(at + Vector3(0, 3.45, 0), foe, id)
			&"rail_turret": fx.shot(at + Vector3(0.6, 1.25, 1.6), foe + Vector3(-1.0, 0, 2.0), id)
			&"brazier", &"dragon_maw", &"tesla_coil": fx.aura(at, 2.8, id)
			&"spikes", &"mine": fx.stab(at, id)
			&"manual_blade", &"bronze_wheel", &"cyber_blade": fx.blade(node, at, 2.6, id)
			&"palisade", &"laser_wall": fx.wall_hit(at + Vector3(0.4, 1.2, 0.3), id)
			&"bone_fence": fx.broken(at + Vector3(0.5, 0, 1.2), id)
