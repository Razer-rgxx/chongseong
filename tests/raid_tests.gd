extends RefCounted
## 마을 약탈과 터렛 1단계 테스트(docs/village_raid.md). run_all.gd가 부른다: run(데이터, check).

var d: GameData
var check: Callable


static func run(game: GameData, chk: Callable) -> void:
	var t: Object = (load("res://tests/raid_tests.gd") as GDScript).new()
	t.set("d", game)
	t.set("check", chk)
	t.call("_all")


func _all() -> void:
	_data()
	_place()
	_defend()
	_raid_spikes()
	_loot()
	_board()
	_save()
	_fight_setup()
	_fight_turret_guard()
	_fight_robbed()
	_fight_defended()
	_fight_respawn()
	_fight_lockstep()
	_fight_swing()
	_lose_meta()
	_eras()
	_blade()
	_fight_blade_wall()
	_size_edge()


func _rules(seed_value: int = 1) -> Rules:
	var r := Rules.new(d, seed_value)
	r.start_field()
	r.lord.pos = Vector2(30, 18)
	r.lord.prev_pos = r.lord.pos
	return r


func _data() -> void:
	check.call(d.raid != null and d.turrets.size() == 14, "약탈: 수치 표와 터렛 14종(3단계 시대별)")
	for id in [&"crossbow", &"brazier", &"spikes", &"palisade"]:
		check.call(d.turrets.has(id), "약탈: 터렛 " + String(id))
	check.call(RaidLayout.SLOTS.size() == d.raid.max_turrets, "약탈: 터렛 자리 수 = 최대 수")


func _place() -> void:
	var m := Meta.new()
	m.shards = 100
	var cb: TurretData = d.turrets[&"crossbow"]
	check.call(not m.place_turret(0, cb, d.raid), "약탈: 재료가 모자라면 못 놓는다")
	for k in cb.cost_mats:
		m.add_mat(StringName(k), int(cb.cost_mats[k]))
	check.call(m.place_turret(0, cb, d.raid) and m.shards == 100 - cb.cost_shards and m.raid_defs.get("0") == "crossbow", "약탈: 조각·재료를 내고 놓는다")
	check.call(not m.place_turret(0, cb, d.raid), "약탈: 찬 자리에는 못 놓는다")
	check.call(not m.place_turret(99, cb, d.raid), "약탈: 없는 자리에는 못 놓는다")
	var s0: int = m.shards
	check.call(m.remove_turret(0, d) and m.shards == s0 + int(cb.cost_shards * d.raid.remove_refund) and m.raid_defs.is_empty(), "약탈: 빼면 조각 일부를 돌려받는다")


func _defend() -> void:
	var r := _rules(3)
	var at: Vector2 = RaidLayout.SLOTS[0]
	var e: Enemy = r._spawn(&"wolf")
	e.pos = at + Vector2(3, 0)
	e.prev_pos = e.pos
	var far: Enemy = r._spawn(&"wolf")
	far.pos = at + Vector2(30, 0)
	far.prev_pos = far.pos
	var tu := Turrets.new(r, d.turrets, {0: "crossbow"})
	var shots: Array = []
	tu.fired.connect(func(_t: Dictionary, tg: Enemy) -> void: shots.append(tg))
	var h0: float = e.hp
	var hf: float = far.hp
	tu.step(r.dt)
	check.call(shots.size() == 1 and shots[0] == e and e.hp < h0 and far.hp == hf, "약탈: 쇠뇌탑은 사거리 안 가장 가까운 적만 쏜다")
	tu.step(r.dt)
	check.call(shots.size() == 1, "약탈: 쏜 뒤에는 간격만큼 쉰다")
	# 화로: 둘레 모두, 지속 피해
	var r2 := _rules(4)
	var a: Enemy = r2._spawn(&"wolf")
	var b: Enemy = r2._spawn(&"wolf")
	a.pos = RaidLayout.SLOTS[1] + Vector2(1, 0)
	b.pos = RaidLayout.SLOTS[1] + Vector2(-1, 0.5)
	var br := Turrets.new(r2, d.turrets, {1: "brazier"})
	var burns: Array = [0]
	br.burned.connect(func(_t: Dictionary) -> void: burns[0] += 1)
	var ha: float = a.hp
	var hb: float = b.hp
	br.step(r2.dt)
	check.call(burns[0] == 1 and a.hp < ha and b.hp < hb, "약탈: 화로는 둘레의 적을 모두 태운다")
	# 목책: 막힘
	var pal := Turrets.new(_rules(5), d.turrets, {2: "palisade", 3: "spikes"})
	var bl: Array = pal.blockers()
	check.call(bl.size() == 1 and bl[0][0] == RaidLayout.SLOTS[2], "약탈: 목책만 막힘이 된다")
	# 같은 시드·같은 입력이면 같다
	var h1 := _defend_hash(7)
	var h2 := _defend_hash(7)
	check.call(h1 == h2, "약탈: 터렛 방어는 결정적이다")


func _defend_hash(seed_value: int) -> int:
	var r := _rules(seed_value)
	for i in 4:
		var e: Enemy = r._spawn(&"wolf")
		e.pos = RaidLayout.SLOTS[i] + Vector2(2, 1)
		e.prev_pos = e.pos
	var tu := Turrets.new(r, d.turrets, {0: "crossbow", 1: "brazier", 2: "spikes", 3: "crossbow"})
	for i in 90:
		r.step(LordInput.new())
		tu.step(r.dt)
	return r.state_hash()


func _raid_spikes() -> void:
	var r := _rules(6)
	var tu := Turrets.new(r, d.turrets, {4: "spikes"}, Turrets.RAID)
	check.call(not bool(tu.list[0].shown), "약탈: 남의 마을 함정은 처음에 안 보인다")
	var hp0: float = r.lord.hp
	tu.step(r.dt)
	check.call(r.lord.hp == hp0, "약탈: 멀리 있으면 안 찔린다")
	r.lord.pos = RaidLayout.SLOTS[4]
	tu.step(r.dt)
	check.call(r.lord.hp < hp0 and bool(tu.list[0].shown), "약탈: 밟으면 찔리고 드러난다")


func _loot() -> void:
	var rd: RaidData = d.raid
	check.call(RaidLoot.vault(100, rd) == int(100 * rd.vault_share), "약탈: 창고 몫 = 조각 × 몫")
	check.call(RaidLoot.vault(100000, rd) == rd.vault_cap, "약탈: 창고 몫은 최대가 있다")
	check.call(is_equal_approx(RaidLoot.rate(4, 4, true, rd), 1.0) and is_equal_approx(RaidLoot.rate(4, 0, false, rd), 0.0), "약탈: 다 부수면 100%, 아무것도 못 부수면 0%")
	check.call(is_equal_approx(RaidLoot.rate(4, 2, false, rd), 0.5 * (1.0 - rd.vault_weight)), "약탈: 터렛 절반만 부수면 그만큼")
	check.call(is_equal_approx(RaidLoot.rate(0, 0, true, rd), 1.0), "약탈: 터렛이 없으면 창고가 전부")
	check.call(RaidLoot.taken(100, 1.0, rd) == int(100 * rd.loot_take), "약탈: 받는 조각 = 창고 × 약탈률 × 몫")
	var m := Meta.new()
	m.shards = 500
	m.raid_defs = {"0": "crossbow", "1": "palisade"}
	var p: Dictionary = m.raid_profile(d, "나")
	check.call(p.name == "나" and int(p.vault) == m.raid_vault(rd) and int(p.power) >= d.turrets[&"crossbow"].power + d.turrets[&"palisade"].power, "약탈: 내 마을 기록(창고·세기)")


func _board() -> void:
	var b := LocalRaidBoard.new()
	var now: int = 1000000
	for i in 6:
		b.publish({"name": "마을%d" % i, "power": 100 + i * 50, "vault": 50, "defs": {}, "tier": 1, "shield_until": (now + 10) if i == 2 else 0})
	b.publish({"name": "나", "power": 200, "vault": 10, "defs": {}, "tier": 1})
	var found: Array = b.find(200, 3, "나", now)
	var names: Array = found.map(func(p: Dictionary) -> String: return str(p.name))
	check.call(found.size() == 3 and not names.has("나") and not names.has("마을2") and names[0] == "마을1" and names.has("마을3"), "약탈: 세기가 가까운 마을부터(나·방패 중인 마을 빼고, 같으면 이름 순)")
	check.call(str(b.fetch("마을4").name) == "마을4", "약탈: 마을 기록을 받는다")
	# 털림 받기: 한 번만, 창고 몫까지만, 방패
	var m := Meta.new()
	m.shards = 1000
	b.report({"attacker": "도둑", "target": "나", "taken": 30, "at": now})
	b.report({"attacker": "남", "target": "다른이", "taken": 30, "at": now})
	var lost: int = m.apply_raids(b.inbox("나"), "나", d.raid)
	check.call(lost == 30 and m.shards == 970 and m.raid_news != "", "약탈: 털린 기록만큼 조각을 잃고 소식이 남는다")
	check.call(m.apply_raids(b.inbox("나"), "나", d.raid) == 0, "약탈: 같은 기록은 한 번만")
	check.call(m.raid_shield_until == now + roundi(d.raid.shield_hours * 3600.0), "약탈: 털리면 방패가 선다")
	b.report({"attacker": "큰손", "target": "나", "taken": 999999, "at": now + 5})
	var before: int = m.shards
	var v: int = m.raid_vault(d.raid)
	m.apply_raids(b.inbox("나"), "나", d.raid)
	check.call(before - m.shards == v, "약탈: 한 번에 창고 몫보다 많이 잃지 않는다")
	m.raid_win(40)
	check.call(m.raid_wins == 1 and m.raid_taken == 40, "약탈: 약탈 기록")


func _save() -> void:
	var m := Meta.new()
	m.raid_defs = {"0": "crossbow", "5": "spikes"}
	m.raid_seen = ["a@1"]
	m.raid_shield_until = 1234
	m.raid_wins = 2
	var m2 := Meta.new()
	m2.from_dict(JSON.parse_string(JSON.stringify(m.to_dict())))
	check.call(m2.raid_defs == m.raid_defs and m2.raid_seen == ["a@1"] and m2.raid_shield_until == 1234 and m2.raid_wins == 2, "약탈: 터렛·기록은 저장된다")
	var old := Meta.new()
	old.from_dict({"shards": 10})
	check.call(old.raid_defs.is_empty() and old.raid_shield_until == 0, "약탈: 옛 저장은 빈 값")


# ---------------------------------------------------------------- 2단계: 실시간 약탈 싸움(RaidFight)

func _sword() -> Sword:
	var sw := Sword.new(d.sword_by_name("녹슨 장검"), d)
	var p := PatternData.new()
	p.moves = PackedStringArray(["sweep"])
	sw.pattern = p
	return sw


func _profile(defs: Dictionary = {0: "crossbow", 6: "spikes"}, residents: int = 3) -> Dictionary:
	return {"name": "방어자", "defs": defs, "built": [String(d.buildings[0].id), String(d.buildings[1].id)], "residents": residents, "vault": 200}


## 싸움 단계까지 넘긴 약탈.
func _fight(seed_value: int = 1, prof: Dictionary = {}) -> RaidFight:
	Grid.size = Vector2i(RaidLayout.SIZE)
	var r := Rules.new(d, seed_value)
	Grid.size = Vector2i(RaidLayout.SIZE)   # Rules.new가 언덕 크기로 되돌린다
	var f := RaidFight.new(r, d, prof if not prof.is_empty() else _profile())
	f.start(_sword(), _sword())
	for t in 400:
		if r.duel_phase == Rules.DUEL_FIGHT:
			break
		r.step_duel(null, null)
		f.step(r.dt)
	return f


func _fight_setup() -> void:
	var f := _fight()
	var foes: Array[Enemy] = f.rules._seats[RaidFight.ATT].foes
	check.call(f.vault != null and f.houses.size() == 2 and f.turrets.size() == 2 and f.guards.size() == 3, "약탈 싸움: 창고·건물 둘·터렛 둘·주민 방어병 셋")
	check.call(foes.has(f.vault) and foes.has(f.houses[0].e) and foes.has(f.turrets[0].e) and foes.has(f.guards[0].e), "약탈 싸움: 공격자는 창고·건물·터렛·방어병을 때릴 수 있다")
	check.call(not f.rules._seats[RaidFight.DEF].foes.has(f.vault), "약탈 싸움: 방어자는 제 마을을 못 때린다")
	check.call(f.rules.duel_phase == Rules.DUEL_FIGHT and f.rules.lords[RaidFight.ATT].pos == RaidLayout.ENTRY, "약탈 싸움: 공격자는 걸어 들어온 자리에서 시작(기본은 남쪽)")
	var many := _fight(2, _profile({}, 20))
	check.call(many.guards.size() == d.raid.guard_max, "약탈 싸움: 방어병은 최대 수까지")
	Grid.size = Vector2i(34, 22)


func _fight_turret_guard() -> void:
	var f := _fight(3)
	var r: Rules = f.rules
	var A: LordState = r.lords[RaidFight.ATT]
	var shots: Array = [0]
	f.turret_fired.connect(func(_t: Dictionary) -> void: shots[0] += 1)
	A.pos = RaidLayout.SLOTS[0] + Vector2(2, 0)
	A.invuln = 0.0
	var hp0: float = A.hp
	r.step_duel(null, null)
	f.step(r.dt)
	check.call(shots[0] == 1 and A.hp < hp0, "약탈 싸움: 쇠뇌탑이 공격자를 쏜다")
	# 방어병이 다가온다
	var g: Enemy = f.guards[0].e
	var d0: float = g.pos.distance_to(A.pos)
	for i in 10:
		r.step_duel(null, null)
		f.step(r.dt)
	check.call(g.pos.distance_to(A.pos) < d0, "약탈 싸움: 주민 방어병이 공격자에게 다가간다")
	# 부서진 터렛은 안 쏜다
	(f.turrets[0].e as Enemy).dead = true
	shots[0] = 0
	A.invuln = 0.0
	for i in 60:
		A.pos = RaidLayout.SLOTS[0] + Vector2(2, 0)
		r.step_duel(null, null)
		f.step(r.dt)
	check.call(shots[0] == 0, "약탈 싸움: 부서진 터렛은 멈춘다")
	Grid.size = Vector2i(34, 22)


func _fight_robbed() -> void:
	var f := _fight(4)
	var r: Rules = f.rules
	var res: Array = []
	f.over.connect(func(x: Dictionary) -> void: res.append(x))
	r.hurt(f.turrets[0].e, 99999.0, Vector2.ZERO, false)
	r.hurt(f.houses[0].e, 99999.0, Vector2.ZERO, false)
	r.hurt(f.vault, 99999.0, Vector2.ZERO, false)
	r.step_duel(null, null)
	f.step(r.dt)
	check.call(res.size() == 1 and not res[0].defended and res[0].vault and res[0].houses == [f.houses[0].id], "약탈 싸움: 창고가 부서지면 털린 채 끝난다")
	var want: float = RaidLoot.rate(4, 2, true, d.raid)
	check.call(is_equal_approx(res[0].rate, want) and res[0].taken == RaidLoot.taken(200, want, d.raid) and res[0].taken > 0, "약탈 싸움: 부순 만큼 약탈률·받는 조각")
	check.call(r.phase == Rules.Phase.OVER and f.done, "약탈 싸움: 끝나면 판이 멈춘다")
	# 빠져나가면 부순 만큼(오픈월드: 판 시간이 없다)
	var e := _fight(8)
	var er: Array = []
	e.over.connect(func(x: Dictionary) -> void: er.append(x))
	e.rules.hurt(e.houses[0].e, 99999.0, Vector2.ZERO, false)
	e.rules.lords[RaidFight.ATT].pos = RaidLayout.VAULT + Vector2(0, 4)
	e.rules.step_duel(null, null)
	e.step(e.rules.dt)
	check.call(er.is_empty(), "약탈 싸움: 마을 안에 있으면 안 끝난다")
	e.rules.lords[RaidFight.ATT].pos = Vector2(10, RaidLayout.SIZE.y - 0.4)
	e.rules.step_duel(null, null)
	e.step(e.rules.dt)
	check.call(er.size() == 1 and er[0].fled and not er[0].defended and is_equal_approx(er[0].rate, RaidLoot.rate(4, 1, false, d.raid)), "약탈 싸움: 가장자리로 빠져나가면 그때까지 부순 만큼")
	Grid.size = Vector2i(RaidLayout.SIZE)
	var gr0 := Rules.new(d, 11)
	Grid.size = Vector2i(RaidLayout.SIZE)
	var g := RaidFight.new(gr0, d, _profile())
	g.start(_sword(), _sword(), Vector2(10, RaidLayout.SIZE.y - 0.4))
	for i in 400:
		if gr0.duel_phase == Rules.DUEL_FIGHT:
			break
		gr0.step_duel(null, null)
		g.step(gr0.dt)
	check.call(g._at_edge(gr0.lords[RaidFight.ATT].pos), "약탈 싸움: (시험) 가장자리에서 들어온다")
	var gr: Array = []
	g.over.connect(func(x: Dictionary) -> void: gr.append(x))
	for i in 30:
		g.rules.step_duel(null, null)
		g.step(g.rules.dt)
	check.call(gr.is_empty(), "약탈 싸움: 가장자리에서 들어오자마자는 빠져나간 걸로 안 친다")
	check.call(d.raid.raid_time >= 300.0, "약탈 싸움: 판 시간은 없고 안전 상한만 길다")
	# 안전 상한이 다 되면 부순 만큼
	var t := _fight(5)
	var tr: Array = []
	t.over.connect(func(x: Dictionary) -> void: tr.append(x))
	t.rules.hurt(t.houses[1].e, 99999.0, Vector2.ZERO, false)
	t.left = t.rules.dt * 0.5
	t.rules.step_duel(null, null)
	t.step(t.rules.dt)
	check.call(tr.size() == 1 and not tr[0].defended and not tr[0].vault and is_equal_approx(tr[0].rate, RaidLoot.rate(4, 1, false, d.raid)), "약탈 싸움: 안전 상한이 다 되면 그때까지 부순 만큼")
	Grid.size = Vector2i(34, 22)


func _fight_defended() -> void:
	var f := _fight(6)
	var res: Array = []
	f.over.connect(func(x: Dictionary) -> void: res.append(x))
	f.rules.hurt(f.houses[0].e, 99999.0, Vector2.ZERO, false)
	f.rules.lords[RaidFight.ATT].hp = 0.0
	f.rules.step_duel(null, null)
	f.step(f.rules.dt)
	check.call(res.size() == 1 and res[0].defended and res[0].taken == 0 and (res[0].houses as Array).is_empty(), "약탈 싸움: 공격자가 쓰러지면 막은 것(건물도 안 부서짐)")
	Grid.size = Vector2i(34, 22)


func _fight_respawn() -> void:
	var f := _fight(7)
	var r: Rules = f.rules
	var ups: Array = [0, 0]
	f.defender_down.connect(func() -> void: ups[0] += 1)
	f.defender_up.connect(func() -> void: ups[1] += 1)
	r.lords[RaidFight.DEF].hp = 0.0
	r.step_duel(null, null)
	f.step(r.dt)
	check.call(ups[0] == 1 and not f.done and r.duel_phase == Rules.DUEL_FIGHT, "약탈 싸움: 방어자가 쓰러져도 판은 계속(결투식 판 끝내기 없음)")
	for i in int(d.raid.respawn_time / r.dt) + 3:
		r.step_duel(null, null)
		f.step(r.dt)
	check.call(ups[1] == 1 and r.lords[RaidFight.DEF].hp == d.duel.hp, "약탈 싸움: 방어자는 잠시 뒤 창고 옆에서 다시 일어선다")
	Grid.size = Vector2i(34, 22)


## 두 컴퓨터(같은 시드, 같은 입력)가 같은 판을 본다.
func _fight_lockstep() -> void:
	var a := _fight(9)
	var b := _fight(9)
	for i in 240:
		var ia := LordInput.new()
		var ib := LordInput.new()
		ia.move = Vector2(0, -1) if i < 60 else Vector2.ZERO
		ia.attack = i % 15 == 0
		ib.move = Vector2(0.3, -1).normalized()
		ib.attack = i % 9 == 0
		ib.aim_valid = true
		ib.aim = RaidLayout.VAULT
		a.rules.step_duel(ia, ib)
		a.step(a.rules.dt)
		b.rules.step_duel(ia, ib)
		b.step(b.rules.dt)
	check.call(a.rules.state_hash() == b.rules.state_hash(), "약탈 싸움: 같은 입력이면 두 쪽이 같다(락스텝)")
	var c := _fight(9)
	for i in 240:
		var ib := LordInput.new()
		ib.move = Vector2(1, 0)
		c.rules.step_duel(null, ib)
		c.step(c.rules.dt)
	check.call(c.rules.state_hash() != a.rules.state_hash(), "약탈 싸움: 입력이 다르면 다르다(약탈 상태가 해시에 든다)")
	Grid.size = Vector2i(34, 22)


func _lose_meta() -> void:
	var m := Meta.new()
	m.shards = 1000
	var bid: StringName = d.buildings[0].id
	m.built[bid] = true
	var lost: int = m.raid_lose({"defended": false, "taken": 50, "houses": [String(bid), "없는건물"]}, d.raid, "도둑", 5000)
	check.call(lost == 50 and m.shards == 950 and m.rr_ruined.has(bid) and m.rr_ruined.size() == 1, "약탈 결과: 방어자는 조각을 잃고 부서진 건물이 망가진다")
	check.call(m.raid_shield_until == 5000 + roundi(d.raid.shield_hours * 3600.0) and m.raid_news != "", "약탈 결과: 방패와 소식")
	var m2 := Meta.new()
	m2.shards = 1000
	check.call(m2.raid_lose({"defended": true}, d.raid, "도둑", 5000) == 0 and m2.shards == 1000, "약탈 결과: 막으면 잃지 않는다")
	var p: Dictionary = m.raid_profile(d, "나")
	check.call((p.built as Array).has(String(bid)) and int(p.residents) == 0, "약탈 결과: 마을 기록에 건물·주민 수")


## 공격자가 진짜로 휘둘러 창고를 때린다(Moves가 공격자 자리의 맞힐 것에서 찾는다).
func _fight_swing() -> void:
	var f := _fight(10, _profile({}, 0))
	var r: Rules = f.rules
	var A: LordState = r.lords[RaidFight.ATT]
	A.pos = RaidLayout.VAULT + Vector2(0, 1.6)
	A.prev_pos = A.pos
	r.lords[RaidFight.DEF].pos = RaidLayout.VAULT + Vector2(-12, 0)
	var hp0: float = f.vault.hp
	for i in 60:
		var ib := LordInput.new()
		ib.attack = true
		ib.aim_valid = true
		ib.aim = RaidLayout.VAULT
		r.step_duel(null, ib)
		f.step(r.dt)
	check.call(f.vault.hp < hp0, "약탈 싸움: 공격자가 휘두르면 창고가 깎인다(%.0f → %.0f)" % [hp0, f.vault.hp])
	Grid.size = Vector2i(34, 22)


# ---------------------------------------------------------------- 3단계: 시대별 터렛 14종, blade, 시대 잠금, 마을 크기

func _eras() -> void:
	var acts: Array[StringName] = [&"shoot", &"aura", &"trap", &"wall", &"blade"]
	var bad: Array[String] = []
	var orders: Dictionary = {}
	for id in d.turrets:
		var td: TurretData = d.turrets[id]
		if not [&"past", &"now", &"future"].has(td.era) or not acts.has(td.act):
			bad.append(String(id))
		if (td.act == &"wall") != td.blocks or (td.act == &"aura") != td.burn or (td.act == &"trap") != td.hidden:
			bad.append(String(id) + " 깃발")
		orders[td.order] = true
	check.call(bad.is_empty() and orders.size() == 14, "약탈 3단계: 14종 모두 시대·act·깃발이 맞고 번호가 겹치지 않는다 " + str(bad))
	for id in TurretArt.IDS:
		check.call(d.turrets.has(id), "약탈 3단계: 모양팀 터렛 " + String(id) + "의 표가 있다")
	check.call(d.turrets[&"crossbow"].full_name() == "[당대] 쇠뇌탑" and d.turrets[&"rune_pillar"].full_name().begins_with("[과거] ") and d.turrets[&"cyber_blade"].full_name().begins_with("[미래] "), "약탈 3단계: 이름 앞 시대 꼬리")
	check.call(d.turrets[&"manual_blade"].desc.contains("저절로"), "약탈 3단계: 수동 칼 터렛은 이름만 수동")
	# 시대가 높을수록 값이 비싸다(같은 act끼리)
	check.call(d.turrets[&"rune_pillar"].cost_shards > d.turrets[&"crossbow"].cost_shards and d.turrets[&"rail_turret"].cost_shards > d.turrets[&"rune_pillar"].cost_shards, "약탈 3단계: 과거·미래 터렛이 더 비싸다")
	# 시대 잠금
	var m := Meta.new()
	m.shards = 5000
	for k in [&"wood", &"stone", &"iron"]:
		m.add_mat(k, 200)
	var past: TurretData = d.turrets[&"rune_pillar"]
	var fut: TurretData = d.turrets[&"cyber_blade"]
	check.call(m.turret_unlocked(d.turrets[&"crossbow"]) and not m.turret_unlocked(past) and not m.turret_unlocked(fut), "약탈 3단계: 처음에는 당대만 열려 있다")
	check.call(not m.place_turret(0, past, d.raid) and not m.place_turret(1, fut, d.raid) and m.raid_defs.is_empty(), "약탈 3단계: 잠긴 시대는 못 놓는다")
	m.time_traveller = true
	check.call(m.turret_unlocked(past) and m.place_turret(0, past, d.raid), "약탈 3단계: 과거는 past_open() 뒤")
	m.stranger_done = true
	check.call(m.turret_unlocked(fut) and m.place_turret(1, fut, d.raid) and m.raid_defs.get("1") == "cyber_blade", "약탈 3단계: 미래는 rift_open() 뒤")
	var m2 := Meta.new()
	Meta.turret_free = true
	var ok: bool = m2.place_turret(2, fut, d.raid) and m2.shards == 0
	var s1: int = m2.shards
	m2.remove_turret(2, d)
	Meta.turret_free = false
	check.call(ok and m2.shards == s1, "약탈 3단계: 관리 시험 놓기는 잠금·값을 안 보고 돌려받지도 않는다")


func _blade() -> void:
	var r := _rules(12)
	var at: Vector2 = RaidLayout.SLOTS[0]
	var a: Enemy = r._spawn(&"wolf")
	var b: Enemy = r._spawn(&"wolf")
	var far: Enemy = r._spawn(&"wolf")
	a.pos = at + Vector2(1.0, 0.0)
	b.pos = at + Vector2(-0.5, 1.0)
	far.pos = at + Vector2(9.0, 0.0)
	for e in [a, b, far]:
		e.prev_pos = e.pos
		e.push = Vector2.ZERO
	var tu := Turrets.new(r, d.turrets, {0: "manual_blade"})
	var n: Array = [0]
	tu.bladed.connect(func(_t: Dictionary) -> void: n[0] += 1)
	var ha: float = a.hp
	var hb: float = b.hp
	var hf: float = far.hp
	tu.step(r.dt)
	check.call(n[0] == 1 and a.hp < ha and b.hp < hb and far.hp == hf, "약탈 3단계: 칼 터렛은 둘레 모두를 한 번에 벤다")
	check.call(a.push.dot(a.pos - at) > 0.0 and b.push.dot(b.pos - at) > 0.0, "약탈 3단계: 칼 터렛은 바깥으로 민다")
	tu.step(r.dt)
	check.call(n[0] == 1, "약탈 3단계: 칼 터렛도 간격만큼 쉰다")
	var walls := Turrets.new(_rules(13), d.turrets, {0: "laser_wall", 1: "bone_fence", 2: "mine", 3: "manual_blade"})
	var bl: Array = walls.blockers()
	check.call(bl.size() == 2 and is_equal_approx(float(bl[0][1]), d.turrets[&"laser_wall"].reach), "약탈 3단계: 벽(wall)만 막힘이 된다")
	# 결정성: 칼·지뢰·코일을 섞어도 같다
	var h: Array = []
	for k in 2:
		var rr := _rules(21)
		for i in 4:
			var e: Enemy = rr._spawn(&"wolf")
			e.pos = RaidLayout.SLOTS[i] + Vector2(1, 0.5)
			e.prev_pos = e.pos
		var t2 := Turrets.new(rr, d.turrets, {0: "cyber_blade", 1: "tesla_coil", 2: "mine", 3: "bronze_wheel"})
		for i in 90:
			rr.step(LordInput.new())
			t2.step(rr.dt)
		h.append(rr.state_hash())
	check.call(h[0] == h[1], "약탈 3단계: 새 터렛 방어도 결정적이다")


func _fight_blade_wall() -> void:
	var f := _fight(14, _profile({0: "cyber_blade", 1: "laser_wall", 2: "mine"}))
	var r: Rules = f.rules
	var A: LordState = r.lords[RaidFight.ATT]
	var shots: Array = [0]
	f.turret_fired.connect(func(_t: Dictionary) -> void: shots[0] += 1)
	A.pos = RaidLayout.SLOTS[0] + Vector2(1.0, 0.0)
	A.invuln = 0.0
	A.push = Vector2.ZERO
	var hp0: float = A.hp
	f._step_turrets(r.dt)
	check.call(shots[0] == 1 and A.hp < hp0 and A.push.x > 0.0, "약탈 3단계 싸움: 칼 터렛이 공격자를 베고 바깥으로 민다")
	var wb: Array = f.wall_blockers()
	check.call(wb.size() == 1 and wb[0][0] == RaidLayout.SLOTS[1], "약탈 3단계 싸움: 살아 있는 벽만 막힘")
	(f.turrets[1].e as Enemy).dead = true
	check.call(f.wall_blockers().is_empty(), "약탈 3단계 싸움: 부서진 벽은 안 막는다")
	Grid.size = Vector2i(34, 22)


func _size_edge() -> void:
	check.call(RaidLayout.SIZE == RaidVillage.DEFAULT_SIZE, "약탈 3단계: 마을 크기 = 남의 마을 모양 크기")
	var inside: bool = true
	for i in RaidLayout.SLOTS.size():
		var p: Vector2 = RaidLayout.SLOTS[i]
		inside = inside and p.x > 1.0 and p.y > 1.0 and p.x < RaidLayout.SIZE.x - 1.0 and p.y < RaidLayout.SIZE.y - 1.0
		for j in i:
			inside = inside and p.distance_to(RaidLayout.SLOTS[j]) > 2.5
	check.call(inside, "약탈 3단계: 터렛 자리는 마을 안에 서로 떨어져 있다")
	var f := _fight(15)
	Grid.size = Vector2i(34, 22)   # 변경 땅 안에서 싸워도 가장자리는 마을 크기로 본다
	check.call(not f._at_edge(Vector2(40.0, 10.0)) and f._at_edge(Vector2(RaidLayout.SIZE.x - 0.3, 10.0)) and f._at_edge(Vector2(10.0, RaidLayout.SIZE.y - 0.3)), "약탈 3단계: 가장자리는 RaidLayout.SIZE로 본다")
