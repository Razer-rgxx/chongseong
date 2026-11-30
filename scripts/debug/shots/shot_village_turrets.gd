extends SceneTree
## 내 마을 터렛 확인(약탈 3단계, 2026-11-30): 자리 여덟에 터렛 일곱과 빈 자리 하나를 놓고 마을을 찍는다.
## 인자 `-- <저장 경로.png>`. 저장 파일을 건드리지 않는다(meta.raid_defs만 바꾸고 저장하지 않는다).

const PLACE: Dictionary = {"0": "crossbow", "1": "rune_pillar", "2": "palisade", "3": "dragon_maw",
	"4": "tesla_coil", "5": "laser_wall", "6": "manual_blade"}   # 7은 빈 자리


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _init() -> void:
	var out: String = "/tmp/village_turrets.png"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	change_scene_to_file("res://scenes/lobby/lobby.tscn")
	await _frames(40)
	var lobby: Node = current_scene
	(lobby.get("_camera") as Node).set("blur_allowed", false)
	var meta: Meta = lobby.get("meta")
	meta.raid_defs = PLACE.duplicate()
	lobby.call("_build_turrets")
	var cam := Camera3D.new()
	cam.attributes = CameraAttributesPractical.new()
	lobby.add_child(cam)
	cam.fov = 55.0
	cam.make_current()
	var views: Array = [
		["", Vector2(17, 13), Vector3(0, 30, 20)],
		["_north", Vector2(17, 7.5), Vector3(0, 6, 11)],
		["_south", Vector2(17, 17), Vector3(0, 5, 9)],
		["_east", Vector2(46, 11), Vector3(-9, 7, 6)],
		["_west", Vector2(6.5, 16), Vector3(10, 9, 8)],
	]
	for v in views:
		var target: Vector3 = Grid.cells_to_world(v[1], 1.0)
		cam.look_at_from_position(target + (v[2] as Vector3), target)
		await _frames(8)
		root.get_texture().get_image().save_png(out.replace(".png", String(v[0]) + ".png"))
		print("shot ", v[0])
	quit()
