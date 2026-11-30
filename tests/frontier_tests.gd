extends RefCounted
## 변경 땅(마을 약탈 4단계, docs/village_raid.md) 테스트: 자리 고르기, 자리 배치, 마을 칸 변환, 약탈 시작·취소·끝 흐름. run_all.gd가 부른다.

var d: GameData
var check: Callable


static func run(game: GameData, chk: Callable) -> void:
	var t: Object = (load("res://tests/frontier_tests.gd") as GDScript).new()
	t.set("d", game)
	t.set("check", chk)
	t.call("_all")


func _all() -> void:
	_site_for()
	_sites()
	_packs()
	_offset()
	_blockers()
	_place()
	_flow()
	_robbed()
	_defended()
	Grid.size = Vector2i(34, 22)


func _site_for() -> void:
	var a: int = FrontierLayout.site_for("잿빛 언덕", {})
	check.call(a == FrontierLayout.site_for("잿빛 언덕", {}) and a >= 0 and a < FrontierLayout.SITES.size(), "변경 땅: 이름의 자리는 늘 같다")
	var b: int = FrontierLayout.site_for("잿빛 언덕", {a: true})
	check.call(b == (a + 1) % FrontierLayout.SITES.size(), "변경 땅: 찬 자리면 다음 자리")
	var all: Dictionary = {}
	for i in FrontierLayout.SITES.size():
		all[i] = true
	check.call(FrontierLayout.site_for("누구", all) == -1, "변경 땅: 자리가 다 차면 -1")
	check.call(FrontierLayout._hash("abc") == FrontierLayout._hash("abc") and FrontierLayout._hash("abc") != FrontierLayout._hash("abd"), "변경 땅: 이름 해시는 고정(djb2)")


func _sites() -> void:
	var land := Rect2(Vector2.ZERO, Vector2(FrontierLayout.SIZE))
	var n: int = FrontierLayout.SITES.size()
	check.call(n >= 8 and n <= 10, "변경 땅: 마을 자리 8~10곳")
	var inside: bool = true
	var apart: bool = true
	var dist: Array[float] = []
	for i in n:
		var r: Rect2 = FrontierLayout.site_rect(i)
		inside = inside and land.grow(-4.0).encloses(r)
		dist.append(r.get_center().distance_to(FrontierLayout.START))
		for j in range(i + 1, n):
			apart = apart and not r.grow(6.0).intersects(FrontierLayout.site_rect(j))
		check.call(not r.grow(4.0).has_point(FrontierLayout.START) and not r.grow(4.0).has_point(FrontierLayout.EXIT_AT), "변경 땅: 자리 %d은 입구를 막지 않는다" % i)
	check.call(inside, "변경 땅: 마을 사각형이 모두 땅 안")
	check.call(apart, "변경 땅: 마을 자리끼리 안 겹친다(12칸 넘게 떨어짐)")
	dist.sort()
	check.call(dist[0] < 60.0 and dist[n - 1] > 130.0, "변경 땅: 입구에서 가까운 자리와 먼 자리가 섞였다")
	# 개울(FrontierBuilder.brook_z)이 마을 사각형을 지나지 않는다
	FrontierBuilder.setup(Vector2(FrontierLayout.SIZE), FrontierLayout.SITES, FrontierLayout.ENTRY)
	var dry: bool = true
	for i in n:
		var r: Rect2 = FrontierLayout.site_rect(i)
		for k in 11:
			var x: float = lerpf(r.position.x, r.end.x, k / 10.0)
			var bz: float = FrontierBuilder.brook_z(x * Grid.CELL) / Grid.CELL
			dry = dry and not (bz > r.position.y - 2.0 and bz < r.end.y + 2.0)
	check.call(dry, "변경 땅: 개울이 마을 자리를 지나지 않는다")


func _packs() -> void:
	var ok: bool = true
	for id in FrontierLayout.PACKS:
		var P: Dictionary = FrontierLayout.PACKS[id]
		ok = ok and String(id).begins_with("fr_") and not FieldLayout.PACKS.has(id)
		for i in FrontierLayout.SITES.size():
			ok = ok and not FrontierLayout.site_rect(i).grow(8.0).has_point(P.at)
		for f in P.foes:
			ok = ok and d.enemies.has(StringName(f[0]))
	check.call(ok, "변경 땅: 무리는 마을 자리 밖, 들판과 다른 id, 있는 적")
	Grid.size = FrontierLayout.SIZE
	var r := Rules.new(d, 3)
	Grid.size = FrontierLayout.SIZE
	r.start_field()
	var n: int = 0
	for id in FrontierLayout.PACKS:
		n += r.spawn_pack(StringName(id), FrontierLayout.PACKS[id]).size()
	check.call(n > 0 and r.packs.size() == FrontierLayout.PACKS.size(), "변경 땅: 무리가 선다(spawn_pack)")


func _offset() -> void:
	var site: Vector2 = FrontierLayout.SITES[3]
	var p := Vector2(12.5, 7.25)
	check.call(FrontierLayout.to_village(FrontierLayout.to_frontier(p, site), site) == p, "변경 땅: 마을 칸 ↔ 변경 땅 칸")
	check.call(FrontierLayout.in_village(RaidLayout.VAULT) and not FrontierLayout.in_village(RaidLayout.ENTRY + FrontierLayout.WAKE_OUT), "변경 땅: 창고는 마을 안, 깨는 자리는 밖")


func _profile(name: String) -> Dictionary:
	return {"name": name, "tier": 1, "built": ["cottage", "tower"], "defs": {"0": "crossbow", "6": "palisade"}, "residents": 2, "vault": 200, "shield_until": 0}


func _blockers() -> void:
	var blk: Dictionary = FrontierLayout.village_blockers(_profile("가"), d)
	var gap := Vector2(RaidLayout.ENTRY.x, RaidVillage.FENCE.end.y)
	check.call(Blockers.push_out(gap, blk.rects, blk.circles) == gap, "변경 땅: 남쪽 길 틈은 안 막힌다")
	var wall := Vector2(5.0, RaidVillage.FENCE.end.y)
	check.call(Blockers.push_out(wall, blk.rects, blk.circles) != wall, "변경 땅: 목책은 막는다")
	var cottage: BuildingData = d.building(&"cottage")
	check.call(Blockers.push_out(cottage.plot, blk.rects, blk.circles) != cottage.plot, "변경 땅: 지은 집은 막는다")
	check.call(Blockers.push_out(RaidLayout.VAULT + Vector2(0, 3.0), blk.rects, blk.circles) == RaidLayout.VAULT + Vector2(0, 3.0), "변경 땅: 광장은 열려 있다")


func _raid(seed_value: int = 1) -> FrontierRaid:
	var fr := FrontierRaid.new(d)
	fr.place([_profile("가"), _profile("나"), _profile("나야"), _profile("방패"), _profile("다")], "나야", 1000)
	return fr


func _place() -> void:
	var b := LocalRaidBoard.new()
	b.fill_test(d)
	check.call(b.villages.size() == 3, "변경 땅: 시험 마을 셋")
	var ok: bool = true
	for p in b.villages.values():
		for bid in p.built:
			ok = ok and d.building(StringName(bid)) != null
		for k in p.defs:
			ok = ok and d.turrets.has(StringName(p.defs[k]))
	check.call(ok, "변경 땅: 시험 마을의 건물·터렛이 표에 있다")
	var shielded: Dictionary = _profile("방패")
	shielded.shield_until = 5000
	var fr := FrontierRaid.new(d)
	fr.place([_profile("가"), _profile("나야"), shielded, _profile("다")], "나야", 1000)
	check.call(fr.villages.size() == 2, "변경 땅: 내 마을과 방패 중인 마을은 안 선다")
	var slots: Dictionary = {}
	for v in fr.villages:
		slots[v.slot] = true
	check.call(slots.size() == 2 and fr.villages[0].site == FrontierLayout.SITES[fr.villages[0].slot], "변경 땅: 마을마다 다른 자리")
	var again := FrontierRaid.new(d)
	again.place([_profile("다"), _profile("가")], "나야", 1000)
	check.call(again.villages[0].slot == fr.villages[0].slot and again.villages[1].slot == fr.villages[1].slot, "변경 땅: 받은 순서가 달라도 자리는 같다")
	check.call(fr.blockers().rects.size() == 2 * (fr.villages[0].blk.rects as Array).size(), "변경 땅: 마을 막힘을 변경 땅 칸으로")


func _inside_of(fr: FrontierRaid, i: int) -> Vector2:
	return FrontierLayout.to_frontier(RaidLayout.ENTRY + Vector2(0, -1.0), fr.villages[i].site)


func _flow() -> void:
	var fr := _raid()
	var ev: Array = []
	fr.entered.connect(func(i: int) -> void: ev.append("in%d" % i))
	fr.left.connect(func(i: int) -> void: ev.append("out%d" % i))
	var outside: Vector2 = FrontierLayout.to_frontier(RaidLayout.ENTRY + FrontierLayout.WAKE_OUT, fr.villages[0].site)
	check.call(not fr.watch(outside, 1.0 / 30.0) and fr.inside == -1, "변경 땅 약탈: 마을 밖에서는 아무 일 없음")
	var p: Vector2 = _inside_of(fr, 0)
	var dt: float = 1.0 / 30.0
	check.call(not fr.watch(p, dt) and ev == ["in0"], "변경 땅 약탈: 목책 안에 들어서면 알린다")
	fr.watch(outside, dt)
	check.call(ev == ["in0", "out0"] and fr.inside == -1, "변경 땅 약탈: 기다리는 동안 나가면 취소")
	var ticks: int = 0
	var go: bool = false
	while not go and ticks < 1000:
		go = fr.watch(p, dt)
		ticks += 1
	check.call(go and absf(ticks * dt - d.raid.call_time) < dt * 1.5, "변경 땅 약탈: call_time초 뒤 시작")
	var sw := Sword.new(d.sword_by_name("녹슨 장검"), d)
	fr.begin(sw, p, 77)
	check.call(fr.rules != null and fr.rules.raid == fr.fight and Grid.size == Vector2i(RaidLayout.SIZE), "변경 땅 약탈: 새 Rules 위 RaidFight, Grid는 마을 크기")
	check.call(fr.rules.lords[RaidFight.ATT].pos == p - fr.villages[0].site, "변경 땅 약탈: 공격자는 들어온 자리(마을 칸)에서")
	check.call(not fr.watch(p, dt), "변경 땅 약탈: 싸우는 동안 watch는 쉰다")
	fr.step(LordInput.new())
	check.call(fr.rules.duel_phase == Rules.DUEL_FIGHT, "변경 땅 약탈: 기다린 뒤라 바로 싸운다")
	# 공격자가 집으로 걸어 들어가도 막힌다
	var cottage: BuildingData = d.building(&"cottage")
	fr.rules.lords[RaidFight.ATT].pos = cottage.plot
	fr.step(LordInput.new())
	check.call(fr.rules.lords[RaidFight.ATT].pos != cottage.plot, "변경 땅 약탈: 공격자는 집에 막힌다")
	# 밀려서는 목책 밖으로 안 나간다(틈으로 제 발로 걸어 나갈 때만)
	var inn := Vector2(8.0, RaidVillage.FENCE.end.y - 0.8)
	check.call(FrontierLayout.in_village(fr.keep_in(Vector2(8.0, RaidVillage.FENCE.end.y + 0.8), true, LordInput.new())), "변경 땅 약탈: 밀려 목책을 넘으면 안으로 되돌린다")
	var gap_out := Vector2(RaidLayout.ENTRY.x, RaidVillage.FENCE.end.y + 0.5)
	var walk := LordInput.new()
	walk.move = Vector2(0, 1)
	check.call(FrontierLayout.in_village(fr.keep_in(gap_out, true, LordInput.new())) and fr.keep_in(gap_out, true, walk) == gap_out, "변경 땅 약탈: 틈으로 밀리면 안으로, 걸어 나가면 그대로(빠져나감)")
	check.call(fr.keep_in(inn, true, LordInput.new()) == inn, "변경 땅 약탈: 안에서는 그대로")
	# 결정성: 같은 시드·같은 입력이면 같은 상태
	var h: Array = []
	for k in 2:
		var f2 := _raid()
		var q: Vector2 = _inside_of(f2, 0)
		while not f2.watch(q, dt):
			pass
		f2.begin(Sword.new(d.sword_by_name("녹슨 장검"), d), q, 77)
		for t in 90:
			var inp := LordInput.new()
			inp.move = Vector2(0, -1)
			inp.attack = t % 10 == 0
			f2.step(inp)
		h.append(f2.rules.state_hash())
	check.call(h[0] == h[1], "변경 땅 약탈: 같은 시드·입력이면 같은 해시")
	Grid.size = FrontierLayout.SIZE


func _robbed() -> void:
	var fr := _raid()
	var p: Vector2 = _inside_of(fr, 1)
	while not fr.watch(p, 1.0 / 30.0):
		pass
	fr.begin(Sword.new(d.sword_by_name("녹슨 장검"), d), p, 5)
	var res: Array = []
	var broke: Array = []
	fr.ended.connect(func(i: int, r: Dictionary) -> void: res.append([i, r]))
	fr.fight.target_broken.connect(func(k: StringName, id: StringName) -> void: broke.append([k, id]))
	fr.step(LordInput.new())
	fr.rules.hurt(fr.fight.turrets[0].e, 99999.0, Vector2.ZERO, false)
	fr.rules.hurt(fr.fight.vault, 99999.0, Vector2.ZERO, false)
	fr.step(LordInput.new())
	check.call(broke.size() == 2 and broke[0] == [&"turret", &"0"] and broke[1][0] == &"vault", "변경 땅 약탈: 부서진 표적을 알린다(target_broken)")
	check.call(res.size() == 1 and res[0][0] == 1 and not res[0][1].defended and res[0][1].taken > 0, "변경 땅 약탈: 창고를 부수면 털고 끝")
	check.call(fr.villages[1].raided and fr.back_to() == FrontierLayout.to_frontier(fr.rules.lords[RaidFight.ATT].pos, fr.villages[1].site), "변경 땅 약탈: 털린 마을, 공격자는 선 자리로")
	fr.close()
	check.call(fr.rules == null and not fr.watch(p, 1.0 / 30.0) and fr.inside == -1, "변경 땅 약탈: 털린 마을에는 다시 안 든다")
	Grid.size = FrontierLayout.SIZE


func _defended() -> void:
	var fr := _raid()
	var p: Vector2 = _inside_of(fr, 2)
	while not fr.watch(p, 1.0 / 30.0):
		pass
	fr.begin(Sword.new(d.sword_by_name("녹슨 장검"), d), p, 9)
	fr.step(LordInput.new())
	fr.rules.lords[RaidFight.ATT].hp = 0.0
	fr.step(LordInput.new())
	check.call(fr.fight.done and fr.result.defended and not fr.villages[2].raided, "변경 땅 약탈: 공격자가 쓰러지면 막힘(마을은 남는다)")
	var back: Vector2 = fr.back_to()
	check.call(not FrontierLayout.in_village(FrontierLayout.to_village(back, fr.villages[2].site)), "변경 땅 약탈: 쓰러지면 마을 밖 들어온 자리 근처에서 깬다")
	Grid.size = FrontierLayout.SIZE
