extends SceneTree

const OUT: String = "/tmp/claude-0/-home-user/ea9f9447-8ad2-5dcf-b2ec-41d2c31bfd4e/scratchpad/build2/"


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(OUT + name + ".png")
	print("shot ", name)


func _sw(rules: Rules, k: int, keys: Array) -> void:
	rules.give(rules.data.swords[40 + k], k)
	var s: Sword = rules.slots[k]
	s.ins = {}
	for x in keys:
		s.ins[x] = 10.0
	rules.slots_changed.emit()


func _init() -> void:
	change_scene_to_file("res://scenes/world/main.tscn")
	await _wait(60)
	var m: Node = current_scene
	var rules: Rules = m.get("rules")
	rules.debug_god = true
	var cam: Node = m.get("_camera")
	cam.set("yaw", deg_to_rad(30.0))
	_sw(rules, 0, ["날", "긴 날", "불씨", "서리"])
	_sw(rules, 1, ["넓은 날", "꿰뚫기", "번개", "출혈"])
	await _wait(60)
	_shot("day_bar")
	rules.hz = null
	rules.zone = 1
	rules.start_night()
	rules.enemies.clear()
	await _wait(10)
	rules.lord.face = 0.0
	var foes: Array = []
	for k in 4:
		var e := rules.spawn_at(&"wraith", rules.lord.pos + Vector2(3.0 + k * 0.9, -1.2 + k * 0.8))
		e.stun = 99.0
		e.max_hp = 9999.0
		e.hp = 9999.0
		foes.append(e)
	for e in foes:
		rules.powers.after_strike(e, 1.0, 10.0)
	cam.set("yaw", deg_to_rad(-60.0))
	cam.set("third_distance", 11.0)
	await _wait(20)
	for k in 3:
		rules.build.on_swing()
	await _wait(5)
	_shot("night_wave_burn")
	await _wait(30)
	rules.enemies.clear()
	rules.skip_night()
	await _wait(40)
	_shot("marks")
	quit()
