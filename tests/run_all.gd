extends SceneTree
## 규칙 테스트. godot --headless --path . -s tests/run_all.gd

var data: GameData
var fails: int = 0
var checks: int = 0
var current: String = ""


func _init() -> void:
	data = GameData.load_all()
	for t in ["test_turn_flow", "test_slash", "test_guard_adapt", "test_charge", "test_block_parry",
			"test_wounds_break", "test_wound_place", "test_foe_nicks", "test_fast_windows", "test_feint",
			"test_habits", "test_wielders", "test_party_swap", "test_fallen_next", "test_foe_squad",
			"test_run_flow", "test_pick_heal", "test_run_lose", "test_forge", "test_victory", "test_hash"]:
		current = t
		call(t)
	print("%d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func ok(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL [%s] %s" % [current, msg])


# ---------- 도우미 ----------

func foe(id: String) -> FoeData:
	return data.foe(id).duplicate()


func duel(foe_id: String = "novice", wielder_id: String = "wanderer", seed: int = 1) -> Duel:
	return squad([foe_id], [wielder_id], seed)


## 상대 무리와 내 주인 무리로 싸움 하나.
func squad(foe_ids: Array, wielder_ids: Array, seed: int = 1) -> Duel:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var fs: Array[FoeData] = []
	for id in foe_ids:
		fs.append(foe(id))
	var ws: Array[WielderData] = []
	for id in wielder_ids:
		ws.append(data.wielder(id))
	return Duel.new(data.tuning, fs, Party.of(ws), Blade.new(), rng)


func idle(d: Object, n: int) -> void:
	for i in n:
		d.step(DragInput.make(false, Vector2.ZERO))


func stroke(d: Object, a: Vector2, b: Vector2, n: int = 6) -> void:
	d.step(DragInput.make(true, a))
	for i in n:
		d.step(DragInput.make(true, a.lerp(b, float(i + 1) / n)))
	d.step(DragInput.make(false, b))


func charge(d: Object) -> void:
	d.step(DragInput.make(false, Vector2.ZERO, true))
	d.step(DragInput.make(false, Vector2.ZERO, false))


func until(d: Duel, phase: int, limit: int = 2000) -> void:
	for i in limit:
		if d.phase == phase:
			return
		idle(d, 1)


func to_foe(d: Duel) -> void:
	charge(d)
	until(d, Duel.Phase.FOE)


## 길 d를 직각으로 가로지르는 긋기(off만큼 길에서 비켜서).
func across(d: Duel, dir: int, off: float = 0.0) -> Array[Vector2]:
	var l := d.lane(dir)
	var mid := (l[0] + l[1]) * 0.5
	var along := (l[1] - l[0]).normalized()
	var perp := Vector2(-along.y, along.x)
	if off > 0.0:
		# 길 끝(가운데 쪽) 너머로 off만큼 비켜 지나간다
		mid = l[1] + along * off
	return [mid - perp * 80.0, mid + perp * 80.0]


## 맞기 left틱 전에 긋기를 끝낸다.
func block_at(d: Duel, release_before: int, dir: int = -1, off: float = 0.0) -> void:
	if dir < 0:
		dir = d.atk_dir
	var s := across(d, dir, off)
	idle(d, maxi(0, d.hit_tick - d.tick - release_before - 7))
	stroke(d, s[0], s[1], 6)


func events(d: Object) -> Array:
	var got: Array = []
	d.event.connect(func(k: String, info: Dictionary) -> void: got.append([k, info]))
	return got


func kinds(got: Array) -> Array:
	return got.map(func(e: Array) -> String: return e[0])


# ---------- 테스트 ----------

func test_turn_flow() -> void:
	var d := duel()
	var got := events(d)
	ok(d.phase == Duel.Phase.MY_TURN, "내 턴으로 시작")
	charge(d)
	ok(d.phase == Duel.Phase.GAP, "모으면 턴 끝")
	until(d, Duel.Phase.FOE)
	ok(kinds(got).has("omen"), "상대 조짐")
	ok(d.atk_dir >= 0 and d.atk_dir < 4, "방향 넷 중 하나")
	var hp := d.owner_hp
	until(d, Duel.Phase.MY_TURN)
	ok(kinds(got).has("hit"), "못 막으면 맞음")
	ok(d.owner_hp < hp, "주인 체력 -")
	ok(kinds(got).has("my_turn"), "다시 내 턴")


func test_slash() -> void:
	var d := duel()
	var got := events(d)
	var c := data.tuning.foe_center
	stroke(d, c + Vector2(-160, 0), c + Vector2(160, 0))
	ok(d.phase == Duel.Phase.SLASH, "베는 중")
	ok(d.foe_hp < d.foe.hp, "가로지른 긋기는 피해")
	var after := d.foe_hp
	until(d, Duel.Phase.GAP)
	ok(kinds(got).has("slash_end"), "베기 시간이 끝나면 턴 끝")
	ok(d.slash_end - d.slash_start == d.ticks(0.3), "기본 베기 시간 0.3초")
	until(d, Duel.Phase.MY_TURN)
	# 빗나감
	stroke(d, Vector2(100, 650), Vector2(300, 650))
	ok(d.foe_hp == after, "상대를 안 지난 긋기는 피해 없음")
	ok(kinds(got).has("whiff"), "빗나감")
	# 길이와 속도
	var d1 := duel()
	stroke(d1, c + Vector2(-60, 0), c + Vector2(60, 0), 8)
	var d2 := duel()
	stroke(d2, c + Vector2(-200, 0), c + Vector2(200, 0), 4)
	ok(d2.foe.hp - d2.foe_hp > d1.foe.hp - d1.foe_hp, "길고 빠르면 세게")
	# 막는 방향
	var d3 := duel()
	var g3 := events(d3)
	d3.guard = Geo.RIGHT
	stroke(d3, c + Vector2(-160, 0), c + Vector2(160, 0))
	ok(d3.foe_hp == d3.foe.hp, "막는 방향 긋기는 피해 없음")
	ok(kinds(g3).has("deflect"), "튕겨남")


func test_guard_adapt() -> void:
	var d := duel()
	d.stored = 1.0
	var c := data.tuning.foe_center
	d.guard = Geo.UP
	stroke(d, c + Vector2(-160, 0), c + Vector2(160, 0))
	ok(d.guard == Geo.UP, "한 번으로는 안 옮김")
	stroke(d, c + Vector2(-160, 10), c + Vector2(160, 10))
	ok(d.guard == Geo.RIGHT, "같은 방향 두 번이면 그쪽을 막음")
	var hp := d.foe_hp
	stroke(d, c + Vector2(-160, 0), c + Vector2(160, 0))
	ok(d.foe_hp == hp, "옮긴 막기에 튕김")
	stroke(d, c + Vector2(0, 160), c + Vector2(0, -160))
	ok(d.foe_hp < hp, "다른 방향은 들어감")


func test_charge() -> void:
	var d := duel()
	var t := data.tuning
	for i in 12:
		charge(d)
		until(d, Duel.Phase.MY_TURN)
		d.owner_hp = 99
		ok(d.next_slash() <= t.max_slash + 0.0001, "최대 4초를 넘지 않음")
	ok(is_equal_approx(d.next_slash(), t.max_slash), "모으면 4초까지")
	stroke(d, Vector2(400, 250), Vector2(880, 250))
	ok(d.slash_end - d.slash_start == d.ticks(4.0), "베기 시간 4초")
	ok(d.stored == 0.0, "한 번 베면 다 씀")
	var d2 := duel()
	charge(d2)
	ok(is_equal_approx(d2.next_slash(), t.base_slash + t.charge_step), "한 번 모으면 한 칸")


func test_block_parry() -> void:
	# 막음
	var d := duel("novice", "wanderer", 5)
	var got := events(d)
	to_foe(d)
	block_at(d, 15)
	until(d, Duel.Phase.GAP)
	ok(kinds(got).has("block"), "가로막으면 막음")
	ok(d.blade.wounds.size() == 1, "막으면 상처")
	ok(d.owner_hp == d.wielder.hp, "막으면 주인은 안 맞음")
	var w: Dictionary = d.blade.wounds[0]
	ok(w.spot == Blade.spot_of(d.atk_dir), "받은 방향 자리에 상처")
	ok(w.kind == ("bend" if d.atk_heavy else "chip"), "빠른 공격 이 빠짐, 무거운 공격 휨")
	# 튕김
	var p := duel("novice", "wanderer", 6)
	var gp := events(p)
	to_foe(p)
	var before := p.stored
	block_at(p, 1)
	until(p, Duel.Phase.GAP)
	ok(kinds(gp).has("parry"), "맞기 직전이면 튕김")
	ok(p.blade.wounds.is_empty(), "튕기면 상처 없음")
	ok(is_equal_approx(p.stored, before + data.tuning.parry_charge), "튕기면 모은 시간 +")
	# 붙잡고 있기 = 막음
	var h := duel("novice", "wanderer", 7)
	var gh := events(h)
	to_foe(h)
	var s := across(h, h.atk_dir)
	h.step(DragInput.make(true, s[0]))
	for i in 6:
		h.step(DragInput.make(true, s[0].lerp(s[1], (i + 1) / 6.0)))
	while h.phase == Duel.Phase.FOE:
		h.step(DragInput.make(true, s[1]))
	ok(kinds(gh).has("block"), "그은 채 붙잡고 있어도 막음")
	# 엉뚱한 방향
	var m := duel("novice", "wanderer", 8)
	var gm := events(m)
	to_foe(m)
	block_at(m, 3, (m.atk_dir + 2) % 4)
	until(m, Duel.Phase.GAP)
	ok(kinds(gm).has("hit"), "다른 길을 막으면 맞음")
	# 나란히 그으면 못 막음
	var q := duel("novice", "wanderer", 9)
	var gq := events(q)
	to_foe(q)
	var l := q.lane(q.atk_dir)
	idle(q, q.hit_tick - q.tick - 12)
	stroke(q, l[0], l[1])
	until(q, Duel.Phase.GAP)
	ok(kinds(gq).has("hit"), "길을 따라 그으면 못 막음")


func test_wounds_break() -> void:
	var b := Blade.new()
	b.take("tip", "chip")
	var w := b.take("tip", "chip")
	ok(w.kind == "crack", "같은 자리 또 받으면 금")
	var d := duel("novice", "wanderer", 11)
	for spot in Blade.SPOTS:
		d.blade.take(spot, "chip")
	d.blade.take("tip", "chip")
	d.blade.take("base", "chip")
	ok(d.blade.cracks() == 2, "금 둘")
	var got := events(d)
	to_foe(d)
	block_at(d, 15)
	until(d, Duel.Phase.LOST, 400)
	ok(d.phase == Duel.Phase.LOST and d.lost_reason == "broken", "금이 한도를 넘으면 부러짐")
	ok(kinds(got).has("lost"), "짐")


## 길 dir의 f(0 바깥 ~ 1 안쪽) 자리를 직각으로 가로지르는 긋기를 release 틱에 끝낸다.
func cross_at(d: Duel, dir: int, f: float, release: int) -> void:
	var l := d.lane(dir)
	var p := l[0].lerp(l[1], f)
	var along := (l[1] - l[0]).normalized()
	var perp := Vector2(-along.y, along.x)
	idle(d, maxi(0, release - 7 - d.tick))
	stroke(d, p - perp * 80.0, p + perp * 80.0)


func long_foe(d: Duel) -> void:
	d.foe.omen_time = 1.2
	d.foe.omen_jitter = 0.0


func test_wound_place() -> void:
	var ts: Array = []
	for f in [0.1, 0.9]:
		var d := duel("novice", "wanderer", 5)
		long_foe(d)
		d.foe.heavy_chance = 0.0
		to_foe(d)
		var dir := d.atk_dir
		cross_at(d, dir, f, d.hit_tick - 10)
		until(d, Duel.Phase.GAP)
		ok(d.blade.wounds.size() == 1, "막으면 상처 하나")
		var w: Dictionary = d.blade.wounds[0]
		var r: Vector2 = Blade.SPOT_T[w.spot]
		ok(w.t >= r.x and w.t <= r.y, "상처 t는 그 자리 범위 안")
		ok(is_equal_approx(w.size, data.tuning.wound_size_chip), "빠른 공격 크기")
		if w.spot == "left" or w.spot == "right":
			ok(w.side == Blade.side_of(w.spot), "왼날 오른날")
		ts.append(w.t)
	ok(ts[0] < ts[1], "바깥에서 막으면 칼끝 쪽, 안쪽은 코등이 쪽")
	# 무거운 공격, 같은 자리 금
	var h := duel("warden", "wanderer", 5)
	long_foe(h)
	h.foe.heavy_chance = 1.0
	h.foe.late_chance = 0.0
	to_foe(h)
	block_at(h, 10)
	until(h, Duel.Phase.GAP)
	ok(h.blade.wounds[0].kind == "bend" and is_equal_approx(h.blade.wounds[0].size, data.tuning.wound_size_bend), "무거운 공격은 휨, 더 크게")
	var b := Blade.new()
	b.take("tip", "chip", 0.05, 0.0, 0.5)
	var c := b.take("tip", "chip", 0.1, 0.0, 0.85)
	ok(c.kind == "crack" and c.size > 0.8, "같은 자리 또 받으면 금, 크게")
	# 이 나감 한도
	var n := Blade.new()
	n.nick_cap = 5
	for i in 9:
		n.nick(0.1 * i, 1.0, 0.2)
	ok(n.nicks.size() == 5 and is_equal_approx(n.nicks[0].t, 0.4), "이 나감은 한도까지, 오래된 것부터 지움")
	ok(n.ragged() > 0.9, "너덜너덜한 정도")


func test_foe_nicks() -> void:
	var c := data.tuning.foe_center
	var d := duel()
	var got := events(d)
	d.guard = Geo.UP
	stroke(d, c + Vector2(-160, 0), c + Vector2(160, 0))
	ok(d.foe_blade.nicks.size() == 1, "벤 자리에 상대 칼 이 나감")
	var fn: Dictionary = d.foe_blade.nicks[0]
	ok(fn.side == -1.0, "오른쪽으로 그으면 상대 왼날")
	var e: Dictionary = got.filter(func(x: Array) -> bool: return x[0] == "slash")[0][1]
	ok(e.has("force") and e.force >= 0.0 and e.force <= 1.0, "베기 세기 0~1")
	ok(e.foe_nick == fn, "사건에 이 나감")
	var d2 := duel()
	d2.guard = Geo.UP
	stroke(d2, c + Vector2(30, -160), c + Vector2(30, 160))
	ok(d2.foe_blade.nicks[0].side == 0.0, "아래로 그으면 칼끝")
	# 세게 벨수록 크게
	var weak := duel()
	stroke(weak, c + Vector2(-70, 0), c + Vector2(70, 0), 10)
	var strong := duel()
	stroke(strong, c + Vector2(-220, 0), c + Vector2(220, 0), 3)
	ok(strong.foe_blade.nicks[0].size > weak.foe_blade.nicks[0].size, "세게 벨수록 크게 나감")
	# 튕겨 막힘: 둘 다 나감
	var dd := duel()
	var gd := events(dd)
	dd.guard = Geo.RIGHT
	stroke(dd, c + Vector2(-160, 0), c + Vector2(160, 0))
	ok(kinds(gd).has("deflect"), "튕겨 막힘")
	ok(dd.blade.nicks.size() == 1 and dd.foe_blade.nicks.size() == 1, "튕겨 막히면 두 칼 다 조금 나감")
	ok(dd.blade.wounds.is_empty(), "튕겨 막힘은 상처는 아님")
	# 튕김
	var p := duel("novice", "wanderer", 6)
	to_foe(p)
	block_at(p, 1)
	until(p, Duel.Phase.GAP)
	ok(p.blade.nicks.size() == 1 and p.foe_blade.nicks.size() == 1 and p.blade.wounds.is_empty(), "튕기면 두 칼이 조금 나감")


func test_fast_windows() -> void:
	var t := data.tuning
	ok(t.parry_window >= 0.06 and t.parry_window <= 0.08, "튕김 창 0.06~0.08초")
	for id in GameData.FOE_IDS:
		var f := data.foe(id)
		ok(f.omen_time >= 0.35 and f.omen_time <= 0.5, "조짐 0.35~0.5초: " + id)
	var fr := data.foe("frost")
	var nv := data.foe("novice")
	ok(fr.omen_time * (1.0 - fr.feint_point) < nv.omen_time, "속임수는 꺾인 뒤 남은 시간이 짧다")
	var pw := roundi(t.parry_window * t.tick_rate)
	# 창 판정
	var cases := [[0, "parry"], [pw, "parry"], [pw + 2, "block"], [roundi(t.block_hold * t.tick_rate) - 1, "block"],
		[roundi(t.block_hold * t.tick_rate) + 3, "hit"]]
	for cs in cases:
		var d := duel("novice", "wanderer", 31)
		long_foe(d)
		var got := events(d)
		to_foe(d)
		cross_at(d, d.atk_dir, 0.5, d.hit_tick - int(cs[0]))
		until(d, Duel.Phase.GAP)
		ok(kinds(got).has(cs[1]), "맞기 %d틱 전에 그으면 %s" % [cs[0], cs[1]])
	# 마지막 번쩍
	var d2 := duel("novice", "wanderer", 32)
	var tells: Array = []
	d2.event.connect(func(k: String, info: Dictionary) -> void:
		if k == "tell":
			tells.append(d2.tick))
	to_foe(d2)
	var hit := d2.hit_tick
	until(d2, Duel.Phase.GAP)
	ok(tells.size() == 1 and tells[0] == hit - roundi(t.tell_lead * t.tick_rate), "맞기 직전 번쩍 한 번")
	var span := hit - d2.omen_start
	ok(span <= roundi(0.55 * t.tick_rate), "빛이 차서 맞기까지 짧다")


func test_party_swap() -> void:
	var d := squad(["novice"], ["wanderer", "smith", "old"], 3)
	var got := events(d)
	d.blade.take("tip", "chip")
	ok(not d.swap(0), "지금 주인으로는 못 바꿈")
	d.party.hp[2] = 0
	ok(not d.swap(2), "쓰러진 주인으로는 못 바꿈")
	d.step(DragInput.make(false, Vector2.ZERO, false, 1))
	ok(d.party.active == 1 and d.wielder.id == "smith", "교대")
	ok(kinds(got).has("swap"), "교대 알림")
	ok(d.phase == Duel.Phase.GAP and d.gap_next == Duel.Phase.FOE, "교대는 턴을 쓴다")
	ok(d.blade.wounds.size() == 1, "칼의 상처는 그대로")
	ok(d.slash_base() < data.tuning.base_slash, "새 주인 버릇(대장장이)")
	until(d, Duel.Phase.FOE)
	d.step(DragInput.make(false, Vector2.ZERO, false, 0))
	ok(d.party.active == 1, "상대 턴에는 교대 못 함")


func test_fallen_next() -> void:
	var d := squad(["novice"], ["wanderer", "apprentice"], 4)
	var got := events(d)
	d.blade.take("left", "chip")
	d.owner_hp = 1
	to_foe(d)
	until(d, Duel.Phase.GAP)
	ok(d.party.hp[0] == 0, "첫 주인이 쓰러짐")
	ok(d.party.active == 1 and d.wielder.id == "apprentice", "다음 주인이 이어 쥔다")
	var sw: Array = got.filter(func(x: Array) -> bool: return x[0] == "swap")
	ok(sw.size() == 1 and sw[0][1].fallen, "쓰러져서 교대 알림")
	ok(d.phase != Duel.Phase.LOST, "아직 안 짐")
	ok(d.blade.wounds.size() == 1, "상처는 이어짐")
	until(d, Duel.Phase.MY_TURN)
	ok(d.phase == Duel.Phase.MY_TURN, "새 주인의 내 턴")
	d.owner_hp = 1
	to_foe(d)
	until(d, Duel.Phase.LOST, 400)
	ok(d.phase == Duel.Phase.LOST and d.lost_reason == "owner", "모두 쓰러지면 짐")


func test_foe_squad() -> void:
	var d := squad(["novice", "warden", "frost"], ["wanderer"], 5)
	var got := events(d)
	var c := data.tuning.foe_center
	ok(d.foe.id == "novice" and d.foes_left() == 2, "첫 상대, 대기 둘")
	d.guard = Geo.UP
	stroke(d, c + Vector2(-160, 0), c + Vector2(160, 0))
	var nick_before := d.foe_blade.nicks.size()
	ok(nick_before == 1, "첫 상대 칼이 나감")
	d.foe_hp = 1
	until(d, Duel.Phase.MY_TURN)
	d.owner_hp = 99
	stroke(d, c + Vector2(-160, 30), c + Vector2(160, 30))
	ok(kinds(got).has("foe_next"), "다음 상대가 나옴")
	ok(d.foe.id == "warden" and d.foe_hp == d.foe.hp, "새 상대 체력")
	ok(d.foe_blade.nicks.is_empty(), "새 상대 칼은 새것")
	ok(d.guard == d.foe.guard_start and d.streak == 0, "새 상대 막기 자세")
	ok(d.phase == Duel.Phase.GAP and d.gap_next == Duel.Phase.FOE, "다음 상대가 바로 친다")
	for i in 2:
		until(d, Duel.Phase.MY_TURN)
		d.owner_hp = 99
		d.foe_hp = 1
		var dir := Vector2(1, 0) if d.guard != Geo.RIGHT else Vector2(-1, 0)
		stroke(d, c - dir * 160.0, c + dir * 160.0)
	ok(d.phase == Duel.Phase.WON, "무리를 다 쓰러뜨리면 이김")


func test_feint() -> void:
	var d := duel("frost", "wanderer", 3)
	d.foe.feint_chance = 1.0
	var got := events(d)
	to_foe(d)
	ok(d.atk_first != d.atk_dir, "처음 빛은 다른 방향")
	ok(d.shown_dir() == d.atk_first and not d.feint_switched(), "꺾기 전에는 가짜 방향")
	var first := d.atk_first
	block_at(d, 3, first)
	until(d, Duel.Phase.GAP)
	ok(kinds(got).has("feint"), "꺾임 알림")
	ok(kinds(got).has("hit"), "속은 방향을 막으면 맞음")


func test_habits() -> void:
	# 같은 시드 = 같은 버릇
	var seq := func(seed: int) -> Array:
		var d := duel("keeper", "wanderer", seed)
		d.owner_hp = 99
		var out: Array = []
		for i in 25:
			to_foe(d)
			out.append([d.atk_habit, d.atk_dir, d.atk_first, d.atk_fake, d.hit_tick - d.omen_start, d.atk_heavy])
			until(d, Duel.Phase.MY_TURN)
			d.owner_hp = 99
		return out
	var a: Array = seq.call(42)
	ok(a == seq.call(42), "같은 시드면 같은 버릇")
	ok(a != seq.call(43), "다른 시드면 다름")
	var habits := {}
	for e in a:
		habits[e[0]] = true
	ok(habits.size() >= 3, "언덕지기는 버릇을 섞음")
	# 고집
	var s := duel("novice", "wanderer", 2)
	s.foe.same_chance = 1.0
	var dirs := {}
	for i in 6:
		to_foe(s)
		dirs[s.atk_dir] = true
		until(s, Duel.Phase.MY_TURN)
		s.owner_hp = 99
	ok(dirs.size() == 1, "고집: 같은 방향만")
	# 리듬
	var r := duel("warden", "wanderer", 2)
	r.foe.late_chance = 0.0
	var spans := {}
	for i in 5:
		to_foe(r)
		spans[r.hit_tick - r.omen_start] = true
		until(r, Duel.Phase.MY_TURN)
		r.owner_hp = 99
	ok(spans.size() == 1, "리듬: 일정 박자")
	var r2 := duel("warden", "wanderer", 2)
	r2.foe.late_chance = 1.0
	to_foe(r2)
	ok(r2.atk_late and r2.hit_tick - r2.fill_end == r2.ticks(r2.foe.beat), "리듬: 한 박자 늦게")
	# 쌍검
	var t := duel("hollow", "wanderer", 2)
	for i in 5:
		to_foe(t)
		ok(t.atk_fake >= 0 and t.atk_fake != t.atk_dir, "쌍검: 가짜 빛은 다른 방향")
		until(t, Duel.Phase.MY_TURN)
		t.owner_hp = 99
	var tb := duel("hollow", "wanderer", 4)
	var gt := events(tb)
	to_foe(tb)
	block_at(tb, 15, tb.atk_fake)
	until(tb, Duel.Phase.GAP)
	ok(kinds(gt).has("hit"), "쌍검: 가짜를 막으면 맞음")


func test_wielders() -> void:
	var base := duel("novice", "wanderer")
	var smith := duel("novice", "smith")
	ok(smith.next_slash() < base.next_slash(), "대장장이: 기본 베기 시간 짧음")
	var c := data.tuning.foe_center
	stroke(base, c + Vector2(-150, 0), c + Vector2(150, 0))
	stroke(smith, c + Vector2(-150, 0), c + Vector2(150, 0))
	ok(smith.foe.hp - smith.foe_hp > base.foe.hp - base.foe_hp, "대장장이: 베기 피해 큼")
	var old := duel("novice", "old")
	ok(old.parry_window() > base.parry_window(), "노인: 튕김 창 넓음")
	var s := old._drag_end(Vector2(500, 500))
	ok(s.b != Vector2(500, 500), "노인: 긋기가 흔들림")
	var duelist := duel("novice", "duelist")
	ok(duelist.charge_step() > base.charge_step(), "결투사: 모으기 한 칸 김")
	# 견습: 길에서 조금 비켜도 막음
	for wid in ["wanderer", "apprentice"]:
		var d := duel("novice", wid, 21)
		var got := events(d)
		to_foe(d)
		block_at(d, 15, -1, 32.0)
		until(d, Duel.Phase.GAP)
		if wid == "apprentice":
			ok(kinds(got).has("block"), "견습: 막기 판정 넓음")
		else:
			ok(kinds(got).has("hit"), "떠돌이: 비켜 그으면 못 막음")
	var app := duel("novice", "apprentice")
	stroke(app, c + Vector2(-150, 0), c + Vector2(150, 0))
	ok(app.foe.hp - app.foe_hp < base.foe.hp - base.foe_hp, "견습: 베기 피해 작음")


## 싸움 하나를 이긴다(상대 무리가 다 쓰러질 때까지 내 턴마다 한 번에 벤다).
func win_duel(r: Run) -> void:
	var c := data.tuning.foe_center
	for i in 4000:
		if r.phase != Run.Phase.DUEL:
			return
		for k in r.party.size():
			r.party.hp[k] = maxi(r.party.hp[k], 1)
		r.duel.owner_hp = 99
		if r.duel.phase == Duel.Phase.MY_TURN:
			r.duel.foe_hp = 1
			var dir := Vector2(1, 0) if r.duel.guard != Geo.RIGHT else Vector2(-1, 0)
			stroke(r, c - dir * 160.0, c + dir * 160.0)
		else:
			r.step(DragInput.make(false, Vector2.ZERO))


func test_run_flow() -> void:
	var r := Run.new(data, 7)
	ok(r.phase == Run.Phase.DUEL and r.duel.foe.id == "novice", "첫 상대는 견습생")
	ok(r.party.size() == 2 and r.wielder.id == "wanderer", "주인 둘로 시작, 떠돌이가 먼저")
	win_duel(r)
	ok(r.phase == Run.Phase.PICK, "이기면 고르기")
	ok(r.choices.size() == 3, "카드 셋")
	ok(r.choices.back().kind == "heal", "마지막은 회복")
	var joins := r.choices.filter(func(c: Dictionary) -> bool: return c.kind == "join")
	ok(joins.size() == 2, "합류 둘")
	ok(joins.all(func(c: Dictionary) -> bool: return not r.party.has(c.wielder)), "무리에 없는 주인만")
	var pick: WielderData = r.choices[0].wielder
	r.choose(0)
	ok(r.phase == Run.Phase.FORGE and r.party.size() == 3 and r.party.has(pick), "고르면 합류하고 대장간")
	r.forge_leave()
	ok(r.phase == Run.Phase.DUEL and r.fight_index == 1, "다음 싸움")
	ok(r.duel.foes.size() == 2 and r.duel.foe.id == "novice", "상대 무리 둘, 한 명씩")
	ok(r.duel.party == r.party and r.duel.blade == r.blade, "무리와 칼은 이어짐")
	ok(r.past_wielders.size() == 3, "거쳐 간 주인 기록")
	# 우두머리 쪽 주인이 무리에 없으면 첫 카드
	var r2 := Run.new(data, 7)
	r2.fight_index = 1
	r2._new_duel()
	win_duel(r2)
	ok(r2.choices[0].kind == "join" and r2.choices[0].wielder.id == "smith", "쓰러진 우두머리 쪽 주인 포함")


func test_pick_heal() -> void:
	var r := Run.new(data, 12)
	win_duel(r)
	r.party.hp[0] = 1
	r.party.hp[1] = 0
	r.choose(r.choices.size() - 1)
	ok(r.party.hp[0] == r.party.members[0].hp and r.party.hp[1] == r.party.members[1].hp, "회복: 쓰러진 주인도 다시")
	ok(r.party.size() == 2, "회복은 합류 없음")
	# 꽉 차면 회복만
	var full := Run.new(data, 13)
	for id in ["smith", "old"]:
		full.party.add(data.wielder(id))
	win_duel(full)
	ok(full.party.size() == data.tuning.party_max, "무리 최대")
	ok(full.choices.size() == 1 and full.choices[0].kind == "heal", "꽉 차면 회복만")


func test_run_lose() -> void:
	var r := Run.new(data, 8)
	for k in r.party.size():
		r.party.hp[k] = 1
	for i in 2000:
		if r.phase == Run.Phase.OVER:
			break
		r.step(DragInput.make(false, Vector2.ZERO, r.duel.phase == Duel.Phase.MY_TURN and i % 2 == 0))
	ok(r.phase == Run.Phase.OVER and r.end_reason == "owner", "주인이 모두 쓰러지면 판 끝")
	ok(r.party.living() == 0, "모두 쓰러짐")


func test_forge() -> void:
	var r := Run.new(data, 9)
	r.blade.take("tip", "chip")
	r.blade.take("left", "bend")
	r.blade.take("right", "chip")
	win_duel(r)
	r.choose(0)
	ok(r.forge_strikes_left == data.tuning.forge_strikes, "망치 수")
	var b := r.band(0)
	ok(b.x > 0.0 and b.y < 1.0 and b.y > b.x, "힘 칸")
	ok(r.forge_strike(0, b.x * 0.5 if b.x * 0.5 >= data.tuning.band_weak else data.tuning.band_weak) == "weak", "약하면 그대로")
	ok(r.forge_strike(0, (b.x + b.y) * 0.5) == "fixed", "힘 칸 안이면 펴짐")
	ok(r.blade.wounds.size() == 2 and r.blade.wounds[0].spot == "left", "상처가 지워짐")
	ok(r.forge_strike(0, 1.0) == "worse", "세면 나빠짐")
	ok(r.blade.wounds[0].kind == "crack", "휨이 금으로")
	ok(r.forge_strike(0, 0.5) == "none", "망치를 다 쓰면 못 침")
	ok(r.forge_carve(1), "새김")
	ok(r.blade.wounds[1].power == "novice", "이긴 상대의 힘")
	ok(not r.forge_carve(0), "새김은 한 번")
	ok(r.carve_log.size() == 1, "새김 기록")
	r.forge_leave()
	ok(is_equal_approx(r.duel.damage_mul(), r.wielder.damage_mul * 1.15), "새긴 상처는 벌 대신 힘")
	ok(r.blade.wounds.all(func(w: Dictionary) -> bool: return w.has("t") and w.has("size")), "상처마다 자리와 크기")
	var before := r.blade.wounds.size()
	r.forge_strikes_left = 1
	r.phase = Run.Phase.FORGE
	ok(r.forge_strike(0, 1.0) == "worse" and r.blade.wounds.size() == before + 1, "금을 또 세게 치면 금이 하나 더")
	ok(r.blade.wounds.back().kind == "crack" and r.blade.wounds.back().t == r.blade.wounds[0].t, "같은 자리에 금")


func test_victory() -> void:
	var r := Run.new(data, 10)
	for i in GameData.FIGHT_IDS.size():
		win_duel(r)
		if r.phase == Run.Phase.PICK:
			r.choose(0)
			r.forge_leave()
	ok(r.phase == Run.Phase.OVER and r.won and r.end_reason == "victory", "싸움 다섯을 넘으면 이김")
	ok(r.past_wielders.size() == data.tuning.party_max, "합류는 무리 최대까지")


func test_hash() -> void:
	var play := func(seed: int) -> Array:
		var r := Run.new(data, seed)
		var inp := RandomNumberGenerator.new()
		inp.seed = 99
		var hashes: Array = []
		var down := false
		for i in 3000:
			if r.phase == Run.Phase.PICK:
				r.choose(0)
			elif r.phase == Run.Phase.FORGE:
				r.forge_strike(0, 0.5)
				r.forge_leave()
			elif r.phase == Run.Phase.OVER:
				break
			if inp.randf() < 0.08:
				down = not down
			var p := Vector2(inp.randf_range(300, 980), inp.randf_range(100, 700))
			var sw := inp.randi_range(0, 3) if inp.randf() < 0.01 else -1
			r.step(DragInput.make(down, p, inp.randf() < 0.02, sw))
			if i % 50 == 0:
				hashes.append(r.state_hash())
		hashes.append(r.state_hash())
		return hashes
	var a: Array = play.call(1)
	ok(a == play.call(1), "같은 시드 같은 입력이면 같은 해시")
	ok(a.back() != play.call(2).back(), "다른 시드면 다른 해시")
