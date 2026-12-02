extends Node3D
## 변경 땅(마을 약탈 4단계, docs/village_raid.md): 마을 남쪽 길 밖의 넓은 땅. 들판처럼 Rules(start_field, 낮 고정)로 걷고 무리와 싸운다.
## 접속한 사람의 마을(시험은 LocalRaidBoard의 셋)이 FrontierLayout.SITES의 정해진 자리에 선다(RaidVillage, 지도 표시 없음).
## 남의 마을 목책 안에 들어서면 call_time초 뒤 그 자리에서 약탈이 열린다(FrontierRaid: 새 Rules 위 RaidFight, 장면은 안 바뀐다).
## 싸우는 동안 변경 땅 Rules는 멈추고 Grid.size는 마을 크기, 약탈의 몸들은 마을 원점에 놓인 _raid_root 아래에 마을 칸으로 그린다.
## 쓰러지거나 북쪽 입구에서 E면 마을 남쪽 길 끝에서 깬다(Meta.wake_at_south).

const LORD_SCENE: PackedScene = preload("res://scenes/lord/lord.tscn")

static var _titled: bool = false
var _biome: BiomeFx   ## 바이옴 연출(docs/biome_fx.md): 약탈 중에도 frontier 그대로

@export var reach: float = 2.0
@export var max_ticks_per_frame: int = 8
## 약탈이 끝난 뒤 결과를 보여 주고 변경 땅으로 돌아가기까지(초, 화면).
@export var raid_end_delay: float = 1.6

var data: GameData
var meta: Meta
var rules: Rules
var raid: FrontierRaid
var board: RaidBoard
var _me: String = ""
var _held_id: int = 0
var _acc: float = 0.0
var _dash_buf := PressBuffer.new()
var _atk_buf := PressBuffer.new()
var _want_jump: bool = false
var _want_swap: int = -1
var _want_hook: bool = false
var _lord: Node3D
var _near: String = ""
var _over: bool = false
var _rects: Array[Rect2] = []
var _circles: Array = []
var _enemies: Dictionary = {}
var _dying: Array[EnemyView] = []
var _fx := HitFx.new()
var _pfx := PowerFx.new()
var _move_fx := MoveFx.new()
var _enemy_fx := EnemyFx.new()
var _vnodes: Array[Node3D] = []   ## raid.villages와 같은 순서의 마을 그림
## 약탈 중인 그림: 마을 원점의 뿌리, 두 영주, 판정 효과, 터렛 효과, 주민 방어병.
var _raid_root: Node3D = null
var _raid_lords: Array[Node3D] = []
var _raid_move_fx: MoveFx = null
var _turret_fx: TurretFx = null
var _guards: Dictionary = {}   ## 방어병 번호 → VillageProps 사람(P)
var _raid_ending: bool = false

@onready var _camera: Camera3D = $Camera
@onready var _sfx: Sfx = $Sfx
@onready var _hud: LobbyHud = $UI


func _ready() -> void:
	data = GameData.load_default()
	meta = Meta.load_or_new()
	ObjectHead.lord_info = Heads.info(meta.head) if meta.head != "" else {}   # 쓴 머리
	meta.fix_sheath(data)
	meta.save()
	Grid.size = FrontierLayout.SIZE
	rules = Rules.new(data, int(Time.get_unix_time_from_system()))
	Grid.size = FrontierLayout.SIZE   # Rules.new가 언덕 크기로 되돌린다
	rules.memory = meta.memory_table()
	rules.bonus_hp = meta.recruit_hp()
	rules.start_field()   # 낮 고정(시계 없음)
	rules.lord.pos = FrontierLayout.START
	rules.lord.prev_pos = rules.lord.pos
	_hud.setup(data, meta)
	FrontierBuilder.build(self, Vector2(FrontierLayout.SIZE), FrontierLayout.SITES, FrontierLayout.ENTRY)
	var env: Environment = (get_node("Environment") as WorldEnvironment).environment
	# 남의 마을(지금은 시험 판). 내 마을·방패 중인 마을은 안 선다
	var now: int = int(Time.get_unix_time_from_system())
	_me = Account.display_name("나")
	board = FrontierRaid.board(data)
	raid = FrontierRaid.new(data)
	raid.place(board.find(0, FrontierLayout.SITES.size(), _me, now), _me, now)
	for v in raid.villages:
		var n: Node3D = RaidVillage.build(v.profile, data)
		n.position = _site_pos(v)
		add_child(n)
		_hide_traps(n, v.profile)
		_vnodes.append(n)
	raid.entered.connect(func(_i: int) -> void: _hud.toast("누군가의 마을에 들어섰다…"))
	raid.left.connect(func(_i: int) -> void: _hud.toast("마을을 벗어났다"))
	raid.ended.connect(_on_raid_over)
	# 막힘: 나무·바위 + 마을의 목책·집·터렛
	var vb: Dictionary = raid.blockers()
	_rects.assign(vb.rects)
	_circles = FrontierBuilder.circles.duplicate()
	_circles.append_array(vb.circles)
	rules.set_blockers(_rects, _circles)
	_camera.occluders_rects = _rects.duplicate()   # 목책·집이 영주를 가리면 카메라를 당긴다(작은 터렛 원은 안 셈)
	HillBuilder.setup(Vector2(FrontierLayout.SIZE) * Grid.CELL)   # 적의 몸이 변경 땅을 싸움터 안으로 본다
	for id in FrontierLayout.PACKS:
		if not meta.packs_cleared.has(id):
			rules.spawn_pack(StringName(id), FrontierLayout.PACKS[id])
	_lord = LORD_SCENE.instantiate()
	_lord.setup(rules)
	add_child(_lord)
	QuarterRing.attach(_lord, _camera)
	add_child(_fx)
	_pfx.setup(rules)
	add_child(_pfx)
	add_child(_move_fx)
	_move_fx.setup(rules)
	_move_fx.height_of = FrontierBuilder.height
	var kick := PropKick.new()
	add_child(kick)
	kick.setup(rules)
	kick.height_of = FrontierBuilder.height
	add_child(_enemy_fx)
	_enemy_fx.setup(rules, _enemy_parts)
	_enemy_fx.height_of = FrontierBuilder.height
	_enemy_fx.quaked.connect(func(_at: Vector3, k: float) -> void: _camera.add_shake(0.4 * k))
	_hold_sword()
	rules.lord_swung.connect(func(big: bool) -> void: _sfx.play(&"swish_big" if big else &"swish", _lord.position, -2.0 if big else -6.0))
	rules.lord_dashed.connect(func() -> void:
		_sfx.play(&"dash", _lord.position, -6.0)
		_camera.kick(4.0))
	rules.lord_landed.connect(func(_at: Vector2) -> void: _sfx.play(&"land", _lord.position, -4.0))
	rules.lord_hurt.connect(_on_lord_hurt)
	rules.enemy_hit.connect(_on_enemy_hit)
	rules.enemy_died.connect(_on_enemy_died)
	rules.enemy_died.connect(func(e: Enemy) -> void: HitFx.kill_impact(_camera, rules, e))
	rules.pack_cleared.connect(_on_pack_cleared)
	rules.run_ended.connect(_on_down)
	_camera.target = _lord_world()
	_camera.yaw = 0.0
	_camera.snap()
	_capture(true)
	var first: bool = not _titled   # 검은 띠는 장면 첫 진입 한 번(판 사이에도)
	if not _titled:
		_titled = true
		_hud.area_title("변경 땅")
	GuideHud.attach(self, meta, rules, "frontier", _hud, Callable(), _hud.is_open)   # 길라잡이(docs/guide.md)
	WebQuality.apply(self, env, get_node_or_null("Sun") as DirectionalLight3D, _camera)   # 웹판에서만 가볍게
	_biome = BiomeFx.attach(self, _camera, env)   # 바이옴 연출(WebQuality 뒤)
	_biome.set_biome(&"frontier", first)


func _site_pos(v: Dictionary) -> Vector3:
	var s: Vector2 = v.site
	return Vector3(s.x * Grid.CELL, FrontierBuilder.site_y(int(v.slot)), s.y * Grid.CELL)


## 숨는 함정(TurretData.hidden)은 밟기 전까지 숨긴다.
func _hide_traps(n: Node3D, profile: Dictionary) -> void:
	var defs: Dictionary = profile.get("defs", {})
	for k in defs:
		var td: TurretData = data.turrets.get(StringName(str(defs[k])))
		if td != null and td.hidden:
			TurretArt.set_shown(n.get_node_or_null("Turret_%s/Art" % str(k)) as Node3D, false)


func _lord_world() -> Vector3:
	var p: Vector3 = Grid.cells_to_world(rules.lord.pos)
	p.y = FrontierBuilder.walk_height(rules.lord.pos)
	return p


func _capture(on: bool) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on and _camera.third() else Input.MOUSE_MODE_VISIBLE


func _unhandled_input(event: InputEvent) -> void:
	var mm := event as InputEventMouseMotion
	if mm and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_camera.look(mm.relative)
	var k := event as InputEventKey
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and _camera.third() and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		_capture(true)
	if event.is_action_pressed("dash"):
		_dash_buf.press(data.lord.buffer_time)
	if event.is_action_pressed("jump"):
		_want_jump = true
	if event.is_action_pressed("attack"):
		_atk_buf.press(data.lord.buffer_time)
	if event.is_action_pressed("hook"):
		_want_hook = true
	if event.is_action_pressed("pull"):
		_interact()
	if raid.fight == null and rules.slots.size() > 1:
		if event.is_action_pressed("swap"):
			_want_swap = Rules.SWAP_NEXT
		for sk in mini(4, rules.slots.size()):
			if event.is_action_pressed("slot_%d" % (sk + 1)):
				_want_swap = sk
	if k and k.pressed and not k.echo:
		if k.physical_keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif k.physical_keycode == KEY_V:
			_camera.toggle_mode()
			_capture(true)


## 이번 틱의 입력. at: 내 영주 자리(칸), origin: 그 칸 좌표의 월드 원점(약탈이면 마을 원점).
func _gather(at: Vector2, origin: Vector3) -> LordInput:
	var inp := LordInput.new()
	inp.move = _camera.relative_move(Input.get_vector("move_left", "move_right", "move_up", "move_down"))
	inp.dash = _dash_buf.on()
	inp.jump = _want_jump
	inp.swap_to = _want_swap
	inp.attack = Input.is_action_pressed("attack") or _atk_buf.on()
	inp.hook = _want_hook
	if _camera.third():
		if inp.attack or inp.hook:
			inp.aim_valid = true
			inp.aim = at + _camera.forward_cells() * 3.0
		elif inp.move.length() > 0.1:
			inp.aim_valid = true
			inp.aim = at + inp.move
	else:
		var g: Variant = _camera.ground_point(get_viewport().get_mouse_position())
		if g != null:
			inp.aim_valid = true
			inp.aim = Grid.world_to_cells((g as Vector3) - origin)
	return inp


func _physics_process(delta: float) -> void:
	_acc += delta
	var n: int = 0
	while _acc >= rules.dt and n < max_ticks_per_frame:
		if raid.fight != null:
			_raid_tick()
		else:
			_field_tick()
		_want_jump = false
		_want_swap = -1
		_want_hook = false
		_acc -= rules.dt
		n += 1
	if n == max_ticks_per_frame:
		_acc = 0.0


func _field_tick() -> void:
	if _over:
		return
	var inp := _gather(rules.lord.pos, Vector3.ZERO)
	var c0: int = rules.powers.dash_charges
	var cd0: float = rules.lord.cooldown
	rules.step(inp)
	_dash_buf.end_tick(rules.dt, rules.powers.dash_charges < c0)
	_atk_buf.end_tick(rules.dt, rules.lord.cooldown > cd0)
	rules.lord.pos = Blockers.push_out(rules.lord.pos, _rects, _circles, [], [], rules.lord.airborne())
	if raid.watch(rules.lord.pos, rules.dt):
		_begin_raid()


func _raid_tick() -> void:
	var R: Rules = raid.rules
	var A: LordState = R.lords[RaidFight.ATT]
	var inp := _gather(A.pos, _raid_root.position)
	var cd0: float = A.cooldown
	raid.step(inp)
	_dash_buf.end_tick(R.dt, inp.dash)
	_atk_buf.end_tick(R.dt, A.cooldown > cd0)


func _process(delta: float) -> void:
	var alpha: float = clampf(_acc / rules.dt, 0.0, 1.0)
	if raid.fight != null:
		_draw_raid(alpha, delta)
		_biome.update(delta, _camera.target, 0.0)   # 약탈 중엔 공격자 몸을 따라간다
		return
	_lord.draw(alpha, delta)
	_lord.position.y = FrontierBuilder.height(_lord.position.x, _lord.position.z)
	_camera.target = _lord.position
	_biome.update(delta, _lord.position, 0.0)
	_move_fx.draw(alpha)
	_enemy_fx.draw(alpha)
	_sync_enemies(alpha, delta)
	_hud.set_hp(rules.lord.hp, rules.max_hp())
	_near = ""
	if rules.lord.pos.distance_to(FrontierLayout.EXIT_AT) < reach:
		_near = "exit"
	_hud.set_prompt("E", "마을로 돌아간다" if _near == "exit" else "")


func _interact() -> void:
	if _over or raid.fight != null:
		return
	if _near == "exit":
		_leave("마을 남쪽 길로 돌아왔다.")


# ---------------------------------------------------------------- 약탈

func _begin_raid() -> void:
	var i: int = raid.inside
	raid.begin(rules.current(), rules.lord.pos, rules.rng.randi())
	var R: Rules = raid.rules
	_raid_root = Node3D.new()
	_raid_root.name = "Raid"
	_raid_root.position = _site_pos(raid.villages[i])
	add_child(_raid_root)
	_raid_lords.clear()
	for s in 2:
		var v: Node3D = LORD_SCENE.instantiate()
		v.set(&"seat", s)
		v.call(&"setup", R)
		_raid_root.add_child(v)
		v.call(&"set_sword", R.seat_sword(s), data.grades)
		if s == RaidFight.ATT:
			v.call(&"set_cosmetics", Meta.cos_look)
		_raid_lords.append(v)
	_raid_move_fx = MoveFx.new()
	_raid_root.add_child(_raid_move_fx)
	_raid_move_fx.top_level = false   # 마을 원점 기준으로 그린다(MoveFx는 처음에 top_level을 켠다)
	_raid_move_fx.transform = Transform3D.IDENTITY
	_raid_move_fx.height_of = func(_x: float, _z: float) -> float: return 0.0
	_raid_move_fx.setup(R)
	_turret_fx = TurretFx.new()
	_raid_root.add_child(_turret_fx)
	_guards.clear()
	for g in raid.fight.guards:
		var P: Dictionary = VillageProps.villager(&"hunter", _raid_root)
		var npc: Variant = P.get("npc")
		if npc is NpcModel:
			(npc as NpcModel).arm(true)
		_guards[int(g.i)] = P
	_lord.visible = false
	R.duelist_hurt.connect(_on_raid_hurt)
	R.enemy_hit.connect(_on_raid_hit)
	R.lord_swung.connect(func(big: bool) -> void: _sfx.play(&"swish_big" if big else &"swish", _raid_lords[R.cur_seat].global_position, -2.0 if big else -6.0))
	raid.fight.turret_fired.connect(_on_turret_fired)
	raid.fight.guard_struck.connect(func(_g: Dictionary) -> void: _sfx.play(&"swish", _raid_lords[RaidFight.ATT].global_position, -6.0))
	raid.fight.target_broken.connect(_on_broken)
	raid.fight.defender_down.connect(func() -> void: _hud.toast("마을 주인이 쓰러졌다. 곧 창고 옆에서 다시 일어선다"))
	_hud.toast("약탈이 시작됐다 · 창고를 부수거나 부순 만큼 들고 빠져나가라")
	_hud.flash(Color(0.6, 0.1, 0.05), 0.25, 0.8)
	_sfx.play(&"thump", _raid_lords[RaidFight.ATT].global_position, -2.0, 0.6)


func _vworld(p: Vector2, lift: float = 0.0) -> Vector3:
	return _raid_root.position + Grid.cells_to_world(p, lift)


func _draw_raid(alpha: float, delta: float) -> void:
	var R: Rules = raid.rules
	for v in _raid_lords:
		v.call(&"draw", alpha, delta)
	_camera.target = _raid_lords[RaidFight.ATT].global_position
	_raid_move_fx.draw(alpha)
	for g in raid.fight.guards:
		var P: Dictionary = _guards.get(int(g.i), {})
		if P.is_empty():
			continue
		var e: Enemy = g.e
		var root: Node3D = P.root
		root.visible = not e.dead
		root.position = Grid.cells_to_world(e.prev_pos.lerp(e.pos, alpha))
		var f: Vector2 = e.face
		if f.length() > 0.01:
			root.rotation.y = atan2(f.x, f.y)
		VillageProps.pose(P, "walk" if e.pos.distance_to(e.prev_pos) > 0.01 else "idle")
	var A: LordState = R.lords[RaidFight.ATT]
	_hud.set_hp(A.hp, data.duel.hp)
	if raid.fight.vault != null and not raid.fight.vault.dead:
		_hud.set_boss("창고", raid.fight.vault.hp, raid.fight.vault.max_hp)
	elif _hud.boss_bar_shown():
		_hud.set_boss("", 0.0, 1.0)
	_hud.set_prompt("E", "")
	_dying_draw(alpha, delta)


func _on_raid_hurt(seat: int, d: float, big: bool) -> void:
	var v: Node3D = _raid_lords[seat]
	if seat == RaidFight.ATT:
		_sfx.play(&"hurt", v.global_position, -4.0)
		_camera.add_shake(0.25)
		_hud.flash(Color(1, 0.2, 0.25), 0.18, 0.3)
		_float(v.global_position + Vector3(0, 2.4, 0), "-%d" % roundi(d), Color(1, 0.42, 0.42), 34)
	else:
		_fx.blood(v.global_position + Vector3(0, 1.2, 0), (v.global_position - _raid_lords[RaidFight.ATT].global_position).normalized(), big)
		_float(v.global_position + Vector3(0, 2.4, 0), str(roundi(d)), Color(1, 0.86, 0.45) if big else Color.WHITE, 52 if big else 34)
		_sfx.play(&"hit_big" if big else &"hit", v.global_position, 0.0)


## 창고·집·터렛·방어병을 맞혔다.
func _on_raid_hit(e: Enemy, damage: float, big: bool) -> void:
	if e.seat >= 0:
		return
	var at: Vector3 = _vworld(e.pos, 1.0)
	var dir: Vector3 = (at - _raid_lords[RaidFight.ATT].global_position).normalized()
	if e.data.id == &"raid_guard":
		_fx.blood(at, dir, big)
	else:
		_turret_fx.wall_hit(Grid.cells_to_world(e.pos, 0.8), &"palisade")
	_float(at + Vector3(0, 1.4, 0), str(roundi(damage)), Color(1, 0.86, 0.45) if big else Color.WHITE, 52 if big else 34)
	_camera.add_shake(data.lord.shake_big if big else data.lord.shake)
	_sfx.play(&"hit_big" if big else &"hit", at, 0.0)


func _turret_art(slot: int) -> Node3D:
	return _vnodes[raid.at].get_node_or_null("Turret_%d/Art" % slot) as Node3D


func _on_turret_fired(t: Dictionary) -> void:
	var td: TurretData = data.turrets.get(t.kind)
	if td == null:
		return
	var A: Vector2 = raid.rules.lords[RaidFight.ATT].pos
	var p: Vector2 = t.pos
	match Turrets.act_of(td):
		Turrets.SHOOT:
			_turret_fx.shot(Grid.cells_to_world(p, 2.2), Grid.cells_to_world(A, 1.0), t.kind)
			_sfx.play(&"swish", _vworld(p, 2.0), -8.0)
		Turrets.AURA:
			_turret_fx.aura(Grid.cells_to_world(p), td.reach * Grid.CELL, t.kind)
		Turrets.TRAP:
			TurretArt.set_shown(_turret_art(int(t.slot)), true)
			_turret_fx.stab(Grid.cells_to_world(p), t.kind)
		Turrets.BLADE:
			_turret_fx.blade(_turret_art(int(t.slot)), Grid.cells_to_world(p), td.reach * Grid.CELL, t.kind)
			_sfx.play(&"swish_big", _vworld(p, 1.2), -6.0)


func _on_broken(kind: StringName, id: StringName) -> void:
	var n: Node3D = _vnodes[raid.at]
	match kind:
		&"guard":
			return
		&"turret":
			var slot: int = int(String(id))
			for t in raid.fight.turrets:
				if int(t.slot) == slot:
					_turret_fx.broken(Grid.cells_to_world(t.pos), t.kind)
	RaidVillage.set_broken(n, kind, String(id))
	_camera.add_shake(0.35)
	_sfx.play(&"thump", _raid_lords[RaidFight.ATT].global_position, -2.0, 0.6)


## 약탈이 끝났다: 결과를 반영하고(Meta.raid_win, 판에 알림·방패) 잠시 뒤 변경 땅으로 돌아간다.
func _on_raid_over(i: int, res: Dictionary) -> void:
	var now: int = int(Time.get_unix_time_from_system())
	var v: Dictionary = raid.villages[i]
	var taken: int = int(res.get("taken", 0))
	meta.raid_win(taken)
	meta.save()
	_hud.refresh_top()
	board.report({"attacker": _me, "target": str(v.profile.get("name", "")), "taken": taken, "at": now})
	if not bool(res.defended):
		var p: Dictionary = v.profile
		p["shield_until"] = now + roundi(data.raid.shield_hours * 3600.0)
		board.publish(p)
	var text: String
	if bool(res.defended):
		text = "막혔다. 마을 밖에서 정신을 차렸다"
	else:
		var hs: int = (res.houses as Array).size()
		text = "%s · 조각 %d개 · 건물 %d · 터렛 %d%s" % ["창고를 털었다" if res.vault else ("빠져나왔다" if res.fled else "약탈을 마쳤다"), taken, hs, int(res.turrets), " 부숨" if hs + int(res.turrets) > 0 else ""]
		_hud.flash(Color(1, 0.84, 0.42), 0.2, 0.6)
	_hud.toast(text)
	_raid_ending = true
	get_tree().create_timer(raid_end_delay).timeout.connect(_end_raid)


func _end_raid() -> void:
	if raid.fight == null:
		return
	var R: Rules = raid.rules
	var defended: bool = bool(raid.result.get("defended", false))
	var frac: float = clampf(R.lords[RaidFight.ATT].hp / maxf(data.duel.hp, 1.0), 0.0, 1.0)
	var back: Vector2 = raid.back_to()
	raid.close()
	Grid.size = FrontierLayout.SIZE
	_raid_root.queue_free()
	_raid_root = null
	_raid_lords.clear()
	_guards.clear()
	_hud.set_boss("", 0.0, 1.0)
	rules.lord.pos = Blockers.push_out(back, _rects, _circles)
	rules.lord.prev_pos = rules.lord.pos
	rules.lord.hp = rules.max_hp() * (FrontierLayout.WAKE_HP if defended else maxf(frac, FrontierLayout.WAKE_HP))
	_lord.visible = true
	_acc = 0.0
	_raid_ending = false


# ---------------------------------------------------------------- 변경 땅 싸움

func _hold_sword() -> void:
	var id: int = Meta.carry_sword if Meta.carry_sword >= 0 else meta.sheath_id
	if not meta.usable(id):
		id = 0
	_held_id = id
	var s: Sword = meta.unbreakable_sword(data, id)
	rules.set_slot_count(meta.field_slots())
	rules.slots[0] = s
	var k: int = 1
	for more in Meta.carry_more:
		if k >= rules.slots.size():
			break
		if more > 0 and more != id and meta.usable(more):
			rules.slots[k] = meta.unbreakable_sword(data, more)
			k += 1
	rules.active = 0
	rules.lord.combo = 0
	rules.slots_changed.connect(_on_slots)
	_lord.set_sword(s, data.grades)
	_move_fx.tint = MoveArt.STEEL if s == null else (Color(0.9, 0.92, 1.0) if s.grade == 0 else (data.grades.colors[s.grade] as Color).lightened(0.25))


func _on_slots() -> void:
	var s: Sword = rules.current()
	_held_id = s.data.id if s and s.data else 0
	_lord.set_sword(s, data.grades)


func _sync_enemies(alpha: float, delta: float) -> void:
	var alive := {}
	for e in rules.enemies:
		alive[e.id] = true
		if not _enemies.has(e.id):
			var v := EnemyView.new()
			v.setup(e)
			add_child(v)
			_enemies[e.id] = v
	for id in _enemies.keys():
		var v: EnemyView = _enemies[id]
		if not alive.has(id) or v.enemy.dead:
			_enemies.erase(id)
			v.die()
			_dying.append(v)
		else:
			v.draw(alpha, delta)
			v.position.y = FrontierBuilder.height(v.position.x, v.position.z)
	_dying_draw(alpha, delta)


func _dying_draw(alpha: float, delta: float) -> void:
	for i in range(_dying.size() - 1, -1, -1):
		var done: bool = _dying[i].draw(alpha, delta)
		_dying[i].position.y = FrontierBuilder.height(_dying[i].position.x, _dying[i].position.z)
		if done:
			_dying[i].queue_free()
			_dying.remove_at(i)


func _enemy_parts(e: Enemy) -> Dictionary:
	var v: EnemyView = _enemies.get(e.id)
	return v.parts if v else {}


func _float(at: Vector3, text: String, c: Color, size: int) -> void:
	var t := FloatText.new()
	t.text = text
	t.font_size = size
	t.modulate = c
	add_child(t)
	t.global_position = at


func _on_lord_hurt(d: float) -> void:
	_sfx.play(&"hurt", _lord.position, -4.0)
	_camera.add_shake(0.25)
	_hud.flash(Color(1, 0.2, 0.25), 0.18, 0.3)
	_float(_lord.position + Vector3(0, 2.4, 0), "-%d" % roundi(d), Color(1, 0.42, 0.42), 34)


func _on_enemy_hit(e: Enemy, damage: float, big: bool) -> void:
	var at: Vector3 = Grid.cells_to_world(e.pos)
	at.y = FrontierBuilder.height(at.x, at.z)
	if _enemies.has(e.id):
		_enemies[e.id].hit(big)
	var chest: Vector3 = at + Vector3(0, 0.9 + Grid.cells_to_meters(e.radius) * 1.2, 0)
	var dir: Vector3 = (at - _lord.position).normalized()
	if e.data.wraith:
		_fx.wisp(chest, dir, big)
	else:
		_fx.blood(chest, dir, big)
	_fx.struck(e, chest, dir, big, _camera)
	_float(at + Vector3(0, 1.2 + Grid.cells_to_meters(e.radius) * 2.2, 0), str(roundi(damage)), Color(1, 0.86, 0.45) if big else Color.WHITE, 52 if big else 34)
	_camera.add_shake(data.lord.shake_big if big else data.lord.shake)
	_sfx.play(&"hit_big" if big else &"hit", at, 0.0)


func _on_enemy_died(e: Enemy) -> void:
	if _held_id > 0:
		meta.log_kill(_held_id)   # 검의 기록
	var at: Vector3 = Grid.cells_to_world(e.pos)
	at.y = FrontierBuilder.height(at.x, at.z)
	if e.act != &"explode":
		if e.data.wraith:
			_fx.wisp(at + Vector3(0, 1.0, 0), Vector3.UP, true)
		else:
			_fx.splat(at, true)
	if e.pack != &"":
		meta.field_kill()
		_hud.refresh_top()


func _on_pack_cleared(id: StringName) -> void:
	SlowMo.hit(get_tree(), data.lord.finish_slow, data.lord.finish_slow_time)
	var n: int = meta.field_clear(String(id))
	if n > 0:
		_hud.toast("무리를 쓰러뜨렸다. 조각 %d개" % n)
		_hud.flash(Color(1, 0.84, 0.42), 0.2, 0.6)
	meta.save()
	_hud.refresh_top()


## 변경 땅에서 쓰러졌다: 잃는 것 없이 마을 남쪽 길 끝에서 깬다.
func _on_down(_won: bool) -> void:
	_over = true
	_hud.flash(Color(0.05, 0.0, 0.0), 0.85, 1.6)
	await get_tree().create_timer(1.6).timeout
	_leave("변경 땅에서 쓰러졌다. 마을 남쪽 길에서 깨어났다.")


func _leave(note: String) -> void:
	Meta.carry_sword = -1
	Meta.wake_at_south = true
	Meta.wake_note = note
	meta.save()
	Grid.size = Vector2i(34, 22)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	SceneLoader.go(get_tree(), FrontierLayout.VILLAGE_PATH)
