extends SceneTree
## 변경 땅 장면(약탈 4단계) 그림: 실제 frontier.tscn을 열어 마을 하나를 바라보는 그림과, 그 마을에서 약탈을 연 그림을 찍는다.
## 돌리기: xvfb-run -a godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility -s scripts/debug/shots/shot_frontier_play.gd [-- 폴더/]
## 그림: frontier_play.png(변경 땅에서 마을을 봄), frontier_raid.png(약탈 중: 터렛 하나·집 하나 부숨).


func _frames(n: int) -> void:
	for i in n:
		var t: int = Time.get_ticks_msec()
		await process_frame
		if Time.get_ticks_msec() - t > 2000:
			print("slow frame ms=", Time.get_ticks_msec() - t)


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "/tmp/"
	DirAccess.make_dir_recursive_absolute(out)
	change_scene_to_file(FrontierLayout.SCENE)
	await _frames(20)
	var s: Node = current_scene
	var raid: FrontierRaid = s.get("raid")
	var rules: Rules = s.get("rules")
	print("villages=", raid.villages.size())
	# 마을 0의 남쪽 길 틈 밖, 조금 떨어져 북쪽(마을)을 본다
	var v: Dictionary = raid.villages[0]
	var p: Vector2 = FrontierLayout.to_frontier(RaidLayout.ENTRY + Vector2(0, 12.0), v.site)
	rules.lord.pos = p
	rules.lord.prev_pos = p
	var cam: Camera3D = s.get_node("Camera")
	cam.set(&"yaw", 0.0)
	cam.call(&"snap")
	await _frames(40)
	root.get_texture().get_image().save_png(out + "frontier_play.png")
	# 약탈: 틈 안으로 들어서 바로 연다
	var q: Vector2 = FrontierLayout.to_frontier(RaidLayout.ENTRY + Vector2(0, -1.5), v.site)
	rules.lord.pos = q
	rules.lord.prev_pos = q
	raid.watch(q, rules.dt)
	print("begin raid")
	s.call(&"_begin_raid")
	print("raid begun")
	await _frames(20)
	print("frames ok")
	var f: RaidFight = raid.fight
	f.rules.hurt(f.turrets[0].e, 99999.0, Vector2.ZERO, false)
	if not f.houses.is_empty():
		f.rules.hurt(f.houses[0].e, 99999.0, Vector2.ZERO, false)
	var A: LordState = f.rules.lords[RaidFight.ATT]
	A.pos = RaidLayout.VAULT + Vector2(-3.0, 5.0)
	A.prev_pos = A.pos
	cam.set(&"yaw", 0.0)
	cam.call(&"snap")
	await _frames(45)
	root.get_texture().get_image().save_png(out + "frontier_raid.png")
	# 목책 바로 안쪽: 카메라가 목책 앞으로 당겨지는지(가림)
	A.pos = Vector2(12.0, RaidLayout.SIZE.y - 3.2)
	A.prev_pos = A.pos
	cam.call(&"snap")
	await _frames(45)
	root.get_texture().get_image().save_png(out + "frontier_raid_wall.png")
	print("raid done=", f.done, " guards=", f.guards.size(), " att_hp=", A.hp)
	print("shots saved to ", out)
	quit()
