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


func _rules(seed_value: int = 1) -> Rules:
	var r := Rules.new(d, seed_value)
	r.start_field()
	r.lord.pos = Vector2(30, 18)
	r.lord.prev_pos = r.lord.pos
	return r


func _data() -> void:
	check.call(d.raid != null and d.turrets.size() == 4, "약탈: 수치 표와 터렛 넷(쇠뇌탑·화로·함정·목책)")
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
