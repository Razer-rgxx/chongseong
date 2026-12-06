extends SceneTree
## 화면 찍기. Xvfb에서:
## godot --path . --rendering-driver opengl3 -s scripts/debug/shots.gd -- <저장 폴더>

var out: String = "user://shots"
var game: Node
var pick_f: float = 0.5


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


func _tick(down: bool, pos: Vector2, charge: bool = false, swap: int = -1) -> void:
	game.feed(DragInput.make(down, pos, charge, swap))
	await process_frame


func _idle_until(phase: int, limit: int = 600) -> void:
	for i in limit:
		if game.run.duel.phase == phase:
			return
		await _tick(false, Vector2(640, 600))


func _to_foe() -> void:
	await _tick(false, Vector2(640, 600), true)
	await _tick(false, Vector2(640, 600), false)
	await _idle_until(Duel.Phase.FOE)


## 상대 턴의 길을 가로질러 막는다(release: 맞기 몇 틱 전에 놓을지).
func _block(release: int) -> void:
	var d: Duel = game.run.duel
	var l := d.lane(d.atk_dir)
	var mid := l[0].lerp(l[1], pick_f)
	var along := (l[1] - l[0]).normalized()
	var perp := Vector2(-along.y, along.x)
	while d.hit_tick - d.tick > release + 7 and d.phase == Duel.Phase.FOE:
		await _tick(false, Vector2(640, 600))
	for i in 7:
		await _tick(true, (mid - perp * 90).lerp(mid + perp * 90, i / 6.0))
	await _tick(false, mid + perp * 90)
	await _idle_until(Duel.Phase.MY_TURN)


func _slash(a: Vector2, b: Vector2, n: int, release: bool = true) -> void:
	for i in n:
		await _tick(true, a.lerp(b, i / float(n - 1)))
	if release:
		await _tick(false, b)


func _go() -> void:
	root.size = Vector2i(1280, 720)
	game = load("res://scenes/game.tscn").instantiate()
	root.add_child(game)
	game.manual = true
	await _frames(2)
	game.start_run(3)
	var run: Run = game.run
	await _frames(2)
	run.duel.owner_hp = 5
	# 상대 턴: 빛이 차오름
	await _to_foe()
	var d: Duel = run.duel
	while d.omen_progress() < 0.55:
		await _tick(false, Vector2(640, 600))
	await _frames(1)
	await _shot("foe_turn")
	# 맞기 직전 번쩍
	while d.tick < d.tell_tick:
		await _tick(false, Vector2(640, 600))
	await _tick(false, Vector2(640, 600))
	await _frames(1)
	await _shot("foe_tell")
	await _idle_until(Duel.Phase.MY_TURN)
	# 몇 번 막아 내 칼에 상처를 낸다(바깥, 안쪽 섞어)
	for k in 4:
		pick_f = [0.2, 0.8, 0.5, 0.35][k]
		await _to_foe()
		await _block(10 if k != 2 else 1)
		d.owner_hp = 5
	# 내 턴 베기: 맞는 순간
	var c := d.tuning.foe_center
	d.guard = Geo.UP
	d.stored = 1.0
	var a1 := c + Vector2(-260, 70)
	var b1 := c + Vector2(260, -60)
	await _tick(true, a1)
	for i in 3:
		await _tick(true, a1.lerp(b1, (i + 1) / 3.0))
	await _tick(false, b1)
	await _frames(1)
	await _shot("slash_hit")
	await _frames(3)
	await _shot("slash_hit_after")
	await _frames(20)
	# 같은 베기 시간에 몇 번 더 그어 상대 칼을 너덜너덜하게
	var cuts := [[c + Vector2(240, 80), c + Vector2(-240, -40)], [c + Vector2(-60, -230), c + Vector2(40, 230)],
		[c + Vector2(-250, -20), c + Vector2(250, 60)]]
	for cut in cuts:
		if d.phase != Duel.Phase.SLASH:
			break
		d.foe_hp = d.foe.hp
		d.guard = Geo.UP if d.guard != Geo.UP else Geo.DOWN
		await _slash(cut[0], cut[1], 4)
	await _idle_until(Duel.Phase.MY_TURN)
	# 튕겨 막힘
	d.guard = Geo.RIGHT
	d.streak = 0
	await _tick(true, c + Vector2(-240, 20))
	for i in 3:
		await _tick(true, (c + Vector2(-240, 20)).lerp(c + Vector2(240, 0), (i + 1) / 3.0))
	await _tick(false, c + Vector2(240, 0))
	await _frames(2)
	await _shot("deflect")
	await _idle_until(Duel.Phase.MY_TURN)
	# 너덜너덜한 두 칼 보기(상처를 더 얹는다)
	for spot in ["left", "right"]:
		run.blade.take(spot, "chip", Blade.t_in(spot, 0.75), Blade.side_of(spot), 0.55)
	for i in 6:
		d.foe_blade.nick(0.15 + i * 0.12, -1.0 if i % 2 == 0 else 1.0, 0.35 + 0.08 * i)
	d.guard = Geo.LEFT
	await _frames(30)
	await _shot("ragged")
	# 무리: 첫 주인을 쓰러뜨려 다음 주인이 잇는다
	d.owner_hp = 1
	await _to_foe()
	await _idle_until(Duel.Phase.GAP)
	await _frames(10)
	await _shot("fallen_swap")
	await _idle_until(Duel.Phase.MY_TURN)
	await _frames(30)
	await _shot("party_row")

	# 상대 무리(셋) 싸움: 교대와 다음 상대
	game.start_run(11)
	run = game.run
	for id in ["smith", "duelist"]:
		run.party.add(game.data.wielder(id))
	run.party.hp[1] = 2
	run.fight_index = 3
	run._new_duel()
	game._show()
	d = run.duel
	await _frames(3)
	await _tick(false, Vector2(640, 600), false, 2)
	await _frames(8)
	await _shot("swap")
	await _idle_until(Duel.Phase.MY_TURN)
	d.owner_hp = 5
	d.foe_hp = 1
	d.guard = Geo.UP
	await _slash(c + Vector2(-220, 10), c + Vector2(220, 10), 4)
	await _frames(25)
	await _shot("foe_next")
	await _idle_until(Duel.Phase.MY_TURN)
	await _frames(20)
	await _shot("squad_queue")

	# 상대마다 상대 턴(빛줄)
	for i in range(1, 5):
		game.start_run(20 + i)
		run = game.run
		run.fight_index = i
		run._new_duel()
		game._show()
		d = run.duel
		d.foe_i = d.foes.size() - 1
		d._set_foe(d.foe_i)
		game.duel_view._bind_foe()
		d.foe_hp = d.foe.hp / 2
		if d.foe.habit == "feint":
			d.foe.feint_chance = 1.0
		await _to_foe()
		var target := 0.7 if d.foe.habit != "feint" else 0.85
		while d.omen_progress() < target:
			await _tick(false, Vector2(640, 600))
		await _frames(1)
		await _shot("foe_" + d.foe.id)

	# 고르기, 대장간, 판 끝
	game.start_run(5)
	run = game.run
	run.blade.take("tip", "chip", 0.05, 0.0, 0.5)
	run.blade.take("left", "bend", 0.4, -1.0, 0.65)
	run.blade.take("right", "chip", 0.55, 1.0, 0.5)
	run.blade.nick(0.3, -1.0, 0.25)
	run.duel.foe_hp = 1
	await _slash(c + Vector2(-220, 10), c + Vector2(220, 10), 5)
	await _frames(70)
	await _shot("pick")
	game.pick.picked.emit(0)
	await _frames(3)
	run.forge_carve(1)
	game.forge.set_pull(0, 0.55)
	game.forge.pointer = game.forge.wound_screen(0) + Vector2(120, 120)
	await _frames(3)
	await _shot("forge")
	run.forge_leave()
	await _frames(2)
	for k in run.party.size():
		run.party.hp[k] = 1
	for i in 1500:
		if run.phase == Run.Phase.OVER:
			break
		await _tick(false, Vector2(640, 600), run.duel.phase == Duel.Phase.MY_TURN and i % 2 == 0)
	await _frames(70)
	await _shot("over")
	quit()
