extends SceneTree
## 화면 찍기. Xvfb에서:
## godot --path . --rendering-driver opengl3 -s scripts/debug/shots.gd -- <저장 폴더>

var out: String = "user://shots"
var game: Node


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	_go.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("shot ", name)


func _tick(down: bool, pos: Vector2, charge: bool = false) -> void:
	game.feed(DragInput.make(down, pos, charge))
	await process_frame


func _idle_until(phase: int, limit: int = 600) -> void:
	for i in limit:
		if game.run.duel.phase == phase:
			return
		await _tick(false, Vector2(640, 600))


func _go() -> void:
	root.size = Vector2i(1280, 720)
	var title: Node = load("res://scenes/title.tscn").instantiate()
	root.add_child(title)
	await _frames(4)
	await _shot("title")
	title.queue_free()

	game = load("res://scenes/game.tscn").instantiate()
	root.add_child(game)
	game.manual = true
	await _frames(2)
	game.start_run(3)
	var run: Run = game.run
	await _frames(2)
	# 모으고 상대 턴: 빛줄
	await _tick(false, Vector2(640, 600), true)
	await _tick(false, Vector2(640, 600), false)
	await _idle_until(Duel.Phase.FOE)
	var d: Duel = run.duel
	while d.omen_progress() < 0.6:
		await _tick(false, Vector2(640, 600))
	await _frames(2)
	await _shot("duel_foe")
	# 막기(그 길을 가로질러)
	var l := d.lane(d.atk_dir)
	var mid := (l[0] + l[1]) * 0.5
	var along := (l[1] - l[0]).normalized()
	var perp := Vector2(-along.y, along.x)
	while d.hit_tick - d.tick > 24:
		await _tick(false, Vector2(640, 600))
	for i in 8:
		await _tick(true, (mid - perp * 90).lerp(mid + perp * 90, i / 7.0))
	await _tick(false, mid + perp * 90)
	await _idle_until(Duel.Phase.MY_TURN)
	# 한 번 더 모았다 막고, 둘째 상처
	await _tick(false, Vector2(640, 600), true)
	await _tick(false, Vector2(640, 600), false)
	await _idle_until(Duel.Phase.FOE)
	await _idle_until(Duel.Phase.MY_TURN)
	d.owner_hp = maxi(d.owner_hp, 2)
	# 상처 보기용으로 몇 개 더
	run.blade.take("left", "bend")
	run.blade.take("tip", "chip")
	run.blade.take("tip", "chip")
	# 내 턴 베기: 긋기 둘
	var c := d.tuning.foe_center
	var a1 := c + Vector2(-210, 90)
	var b1 := c + Vector2(200, -110)
	for i in 7:
		await _tick(true, a1.lerp(b1, i / 6.0))
	await _tick(false, b1)
	var a2 := c + Vector2(150, 140)
	var b2 := c + Vector2(-60, -150)
	for i in 5:
		await _tick(true, a2.lerp(b2, i / 6.0))
	await _frames(1)
	await _shot("duel_slash")
	# 끝까지 이기기
	await _tick(false, b2)
	await _idle_until(Duel.Phase.MY_TURN)
	d.foe_hp = 1
	for i in 7:
		await _tick(true, a1.lerp(b1, i / 6.0))
	await _tick(false, b1)
	await _frames(70)
	await _shot("pick")
	game.pick.picked.emit(1)
	await _frames(3)
	if run.blade.wounds.size() > 1:
		run.forge_carve(1)
	if not run.blade.wounds.is_empty():
		game.forge.set_pull(0, 0.55)
		game.forge.pointer = game.forge.wound_screen(0) + Vector2(120, 120)
	await _frames(3)
	await _shot("forge")
	game.forge._strike()
	await _frames(4)
	await _shot("forge_hit")
	# 판 끝
	run.forge_leave()
	await _frames(2)
	run.duel.owner_hp = 1
	await _tick(false, Vector2(640, 600), true)
	await _tick(false, Vector2(640, 600), false)
	for i in 400:
		if run.phase == Run.Phase.OVER:
			break
		await _tick(false, Vector2(640, 600))
	await _frames(70)
	await _shot("over")
	# 상대마다 상대 턴(빛줄)
	for i in range(1, 5):
		game.start_run(20 + i)
		run = game.run
		run.foe_index = i
		run._new_duel()
		game._show()
		run.duel.foe_hp = run.duel.foe.hp / 2
		if i == 2:
			run.duel.foe.feint_chance = 1.0
		await _tick(false, Vector2(640, 600), true)
		await _tick(false, Vector2(640, 600), false)
		await _idle_until(Duel.Phase.FOE)
		var target := 0.75 if i != 2 else 0.8
		while run.duel.omen_progress() < target:
			await _tick(false, Vector2(640, 600))
		await _frames(2)
		await _shot("foe_" + run.duel.foe.id)
	quit()
