extends RefCounted
## 언덕 빌드 쌓기 테스트(docs/hill_build.md): 갈래 셈, 단계와 신호, 갈래마다 효과, 새김 고르기 흐름, 결정성, 6구역.
## run_all.gd가 부른다: run(데이터, check).

var d: GameData
var check: Callable


static func run(game: GameData, chk: Callable) -> void:
	var t: Object = (load("res://tests/build_tests.gd") as GDScript).new()
	t.set("d", game)
	t.set("check", chk)
	t.call("_all")


func _all() -> void:
	_data()
	_counts()
	_tier_signal()
	_edge()
	_blood()
	_element()
	_wind()
	_iron()
	_hunt()
	_marks()
	_same()
	_six_zones()


## 빌드를 켠 판. keys: 칸 0 검의 각인, keys2: 칸 1.
func _rules(seed: int, keys: Array = [], keys2: Array = []) -> Rules:
	Rules.build_default = true
	var r := Rules.new(d, seed)
	Rules.build_default = false
	r.debug_god = true
	r.slots[0] = _sword(keys)
	r.slots[1] = _sword(keys2) if not keys2.is_empty() else null
	r.active = 0
	r.build.refresh(false)
	return r


func _sword(keys: Array) -> Sword:
	var s := Sword.new(d.swords[0], d)
	s.ins = {}
	for k in keys:
		s.ins[k] = 10.0
	return s


func _foe(r: Rules, at: Vector2) -> Enemy:
	var e := r.spawn_at(&"wraith", at)
	e.max_hp = 500.0
	e.hp = 500.0
	e.stun = 99.0
	return e


func _effects(r: Rules) -> Array:
	var got: Array = []
	r.effect.connect(func(k: StringName, _at: Vector2, _i: Dictionary) -> void: got.append(k))
	return got


func _data() -> void:
	var B := d.build
	var all: Dictionary = {}
	var ok: bool = B != null and B.schools.size() == 6
	for s in B.schools:
		for k in (B.members[s] as PackedStringArray):
			ok = ok and d.inscriptions.has(k) and not all.has(k)
			all[k] = true
		ok = ok and (B.tier_text[s] as PackedStringArray).size() == 3
		for t in (B.tier_text[s] as PackedStringArray):
			ok = ok and not t.contains("·")
	check.call(ok and all.size() == 36 and d.inscriptions.size() == 36, "빌드: 각인 36종이 여섯 갈래에 하나씩 든다(글에 가운뎃점 없음)")


func _counts() -> void:
	var r := _rules(1, ["날", "긴 날", "출혈"], ["날", "불씨"])
	r.lord_marks.append(&"꿰뚫기")
	var c := Build.counts(r)
	check.call(int(c.edge) == 4 and int(c.blood) == 1 and int(c.element) == 1 and int(c.wind) == 0, "빌드: 두 칸 검의 각인 + 새김을 센다(같은 각인도 하나씩) %s" % [c])
	check.call(Build.tier(r, "edge") == 4 and Build.tier(r, "blood") == 0, "빌드: 단계는 2·4·6 중 닿은 것")
	r.field = true
	check.call(int(Build.counts(r).edge) == 0 and Build.tier(r, "edge") == 0, "빌드: 들판에서는 꺼진다")
	r.field = false
	var off := Rules.new(d, 1)
	off.slots[0] = _sword(["날", "긴 날"])
	check.call(int(Build.counts(off).edge) == 0, "빌드: 켜지 않은 판(결투·들판·마을·시험)은 0")


func _tier_signal() -> void:
	var r := _rules(2, ["날"])
	var ups: Array = []
	var changed: Array = []
	r.build_tier_up.connect(func(s: StringName, t: int) -> void: ups.append([s, t]))
	r.build_changed.connect(func(c: Dictionary) -> void: changed.append(c))
	r.step()
	check.call(ups.is_empty(), "빌드: 하나뿐이면 단계 없음")
	r.slots[1] = _sword(["긴 날", "넓은 날", "꿰뚫기"])
	r.step()
	check.call(ups == [[&"edge", 4]] and changed.size() == 1 and int(changed[0].edge) == 4, "빌드: 칸이 바뀌면 build_changed, 오른 단계는 build_tier_up %s" % [ups])


func _edge() -> void:
	var r := _rules(3, ["날", "긴 날"])
	var fx := _effects(r)
	r.start_night()
	r.enemies.clear()
	r.lord.face = 0.0
	var e := _foe(r, r.lord.pos + Vector2(3.0, 0.0))
	for k in 2:
		r.build.on_swing()
	check.call(r.projectiles.is_empty(), "칼날 2: 두 번째 베기까지는 검기가 없다")
	r.build.on_swing()
	check.call(r.projectiles.size() == 1 and r.projectiles[0].kind == &"build_wave" and not r.projectiles[0].pierce and fx.has(&"build_wave"), "칼날 2: 세 번째 베기마다 검기(꿰뚫지 않음)")
	for t in 30:
		r.step()
	check.call(e.hp < 500.0 and r.projectiles.is_empty(), "칼날 2: 검기가 앞의 적을 맞히고 사라진다")
	var r4 := _rules(4, ["날", "긴 날", "넓은 날"], ["꿰뚫기", "무리 베기", "무거움"])
	r4.start_night()
	for k in 3:
		r4.build.on_swing()
	check.call(r4.projectiles.size() == 2 and r4.projectiles.all(func(p: Projectile) -> bool: return p.pierce), "칼날 4·6: 검기가 두 갈래, 6이면 꿰뚫는다")
	var base := _rules(4, ["날"])
	check.call(is_equal_approx(float(r4.powers.stats().reach), float(base.powers.stats().reach) * d.build.edge_reach * (1.0 + 10.0 / 100.0)), "칼날 6: 베기 사거리 +30%")


func _blood() -> void:
	var r := _rules(5, ["출혈", "흡혈"])
	r.start_night()
	r.enemies.clear()
	r.lord.hp = 50.0
	var e := _foe(r, r.lord.pos + Vector2(2.0, 0.0))
	r.hurt(e, 9999.0, Vector2.ZERO, false)
	check.call(e.dead and is_equal_approx(r.lord.hp, 50.0 + d.build.blood_heal), "피 2: 쓰러뜨리면 체력 2 (%.1f)" % r.lord.hp)
	var r4 := _rules(5, ["출혈", "흡혈", "피의 값", "처형"])
	var full: float = float(r4.powers.stats().dmg)
	r4.lord.hp = r4.max_hp() * 0.3
	check.call(is_equal_approx(float(r4.powers.stats().dmg), full * d.build.blood_low_dmg), "피 4: 체력 절반 아래면 피해 +25%")
	var r6 := _rules(6, ["출혈", "흡혈", "피의 값"], ["처형", "마지막 일격", "광기"])
	var fx := _effects(r6)
	r6.start_night()
	r6.enemies.clear()
	var a := _foe(r6, r6.lord.pos + Vector2(3.0, 0.0))
	var b := _foe(r6, r6.lord.pos + Vector2(4.0, 0.0))
	r6.hurt(a, 9999.0, Vector2.ZERO, false)
	check.call(fx.has(&"build_blood") and b.hp < 500.0, "피 6: 쓰러뜨린 적이 피로 터져 둘레를 친다")


func _element() -> void:
	var r := _rules(7, ["불씨", "서리"])
	var fx := _effects(r)
	r.start_night()
	r.enemies.clear()
	var e := _foe(r, r.lord.pos + Vector2(3.0, 0.0))
	r.powers.after_strike(e, 1.0, 20.0)
	check.call(is_equal_approx(e.scorch_t, d.build.burn_time) and e.scorch_dps > 0.0, "원소 2: 맞힌 적이 3초 탄다")
	var hp0: float = e.hp
	for t in 15:
		r.step()
	check.call(e.hp < hp0 and fx.has(&"build_burn"), "원소 2: 타는 동안 틱마다 피해, 화면에 불꽃(build_burn)")
	for t in roundi(d.build.burn_time * 30.0) + 5:
		r.step()
	check.call(e.scorch_t == 0.0, "원소 2: 3초 뒤 꺼진다")
	var r4 := _rules(8, ["불씨", "서리", "번개", "새벽"])
	var fx4 := _effects(r4)
	r4.start_night()
	r4.enemies.clear()
	var a := _foe(r4, r4.lord.pos + Vector2(3.0, 0.0))
	var b := _foe(r4, r4.lord.pos + Vector2(4.0, 0.0))
	r4.powers.after_strike(a, 1.0, 20.0)
	r4.hurt(a, 9999.0, Vector2.ZERO, false)
	check.call(fx4.has(&"build_blast") and b.hp < 500.0, "원소 4: 타던 적이 쓰러지면 터진다")
	var r6 := _rules(9, ["불씨", "서리", "번개"], ["새벽", "연격", "거인 베기"])
	var fx6 := _effects(r6)
	r6.start_night()
	r6.enemies.clear()
	var c := _foe(r6, r6.lord.pos + Vector2(3.0, 0.0))
	for k in d.build.bolt_every:
		r6.build.on_swing()
	check.call(fx6.has(&"build_bolt") and c.hp < 500.0, "원소 6: 다섯 번째 베기마다 번개")


func _wind() -> void:
	var r := _rules(10, ["가벼움", "잔상"])
	var base := _rules(10, ["가벼움"])
	check.call(is_equal_approx(r.powers.dash_cooldown(), base.powers.dash_cooldown() * d.build.dash_cd_mult), "바람 2: 구르기 쉬는 시간 -30%")
	var r4 := _rules(11, ["가벼움", "잔상", "돌진 베기"], ["바꿔 쥐기", "가벼운 손", "날랜 발"])
	var fx := _effects(r4)
	r4.start_night()
	r4.enemies.clear()
	r4.lord.face = 0.0
	var e := _foe(r4, r4.lord.pos + Vector2(1.5, 0.0))
	var i := LordInput.new()
	i.dash = true
	i.move = Vector2.RIGHT
	r4.step(i)
	for t in 10:
		r4.step()
	check.call(fx.has(&"build_dash_cut") and e.hp < 500.0, "바람 4: 구르며 지난 자리를 벤다")
	check.call(r4.build.crit_t > 0.0, "바람 6: 구른 뒤 치명 창")
	var m: float = r4.build.swing_mult()
	check.call(is_equal_approx(m, d.build.crit_mult) and r4.build.crit_t == 0.0 and fx.has(&"build_crit"), "바람 6: 구른 뒤 다음 베기가 치명타(한 번)")


func _iron() -> void:
	var r := _rules(12, ["단단함", "막기"])
	var fx := _effects(r)
	r.start_night()
	r.enemies.clear()
	var e := _foe(r, r.lord.pos + Vector2(1.5, 0.0))
	e.stun = 0.0
	r.build.on_counter()
	check.call(fx.has(&"build_shock") and e.hp < 500.0 and not fx.has(&"build_stun"), "쇠 2: 반격하면 충격파")
	var r4 := _rules(12, ["단단함", "막기", "가시", "버팀"])
	var r0 := _rules(12, ["단단함"])
	check.call(is_equal_approx(r4.powers.lord_damage(10.0, null), r0.powers.lord_damage(10.0, null) * d.build.iron_taken * (1.0 - 0.1)), "쇠 4: 받는 피해 -20%")
	var r6 := _rules(13, ["단단함", "막기", "가시"], ["버팀", "밀쳐내기", "숫돌"])
	var fx6 := _effects(r6)
	r6.start_night()
	r6.enemies.clear()
	var a := _foe(r6, r6.lord.pos + Vector2(3.0, 0.0))
	a.stun = 0.0
	r6.build.on_counter()
	check.call(fx6.has(&"build_stun") and is_equal_approx(a.stun, d.build.stun_time), "쇠 6: 반격하면 둘레 적이 모두 기절")


func _hunt() -> void:
	var r := _rules(14, ["사냥", "첫 타"])
	r.start_night()
	r.enemies.clear()
	var e := _foe(r, r.lord.pos + Vector2(2.0, 0.0))
	r.hurt(e, 9999.0, Vector2.ZERO, false)
	check.call(r.build.hunt_ready and is_equal_approx(r.build.swing_mult(), d.build.hunt_next) and is_equal_approx(r.build.swing_mult(), 1.0), "사냥 2: 쓰러뜨리면 다음 베기 한 번 +50%")
	var r4 := _rules(14, ["사냥", "첫 타", "등 뒤", "망령 베기"])
	var el := _foe(r4, r4.lord.pos + Vector2(2.0, 0.0))
	el.elite = true
	check.call(is_equal_approx(r4.build.strike_mult(el), d.build.hunt_elite), "사냥 4: 정예에게 +30%")
	var r6 := _rules(15, ["사냥", "첫 타", "등 뒤"], ["망령 베기", "행운", "투박함"])
	var fx := _effects(r6)
	r6.start_night()
	r6.enemies.clear()
	var a := _foe(r6, r6.lord.pos + Vector2(2.0, 0.0))
	var b := _foe(r6, r6.lord.pos + Vector2(3.0, 1.0))
	var c := _foe(r6, r6.lord.pos + Vector2(5.0, 0.0))
	r6.hurt(a, 9999.0, Vector2.ZERO, false)
	r6.hurt(b, 9999.0, Vector2.ZERO, false)
	check.call(not fx.has(&"build_ghost"), "사냥 6: 연쇄 2에는 분신이 없다")
	var d0 := _foe(r6, r6.lord.pos + Vector2(4.0, 2.0))
	r6.hurt(d0, 9999.0, Vector2.ZERO, false)
	check.call(r6.chain == 3 and fx.has(&"build_ghost") and c.hp < 500.0, "사냥 6: 연쇄 3마다 분신이 한 번 벤다")


func _marks() -> void:
	var r := _rules(16, ["날", "긴 날"])
	var offers: Array = []
	var paths: Array = []
	r.mark_offered.connect(func(o: Array) -> void: offers.append(o))
	r.path_offered.connect(func(c: Array) -> void: paths.append(c))
	r.start_night()
	r.skip_night()
	check.call(offers.size() == 1 and r.mark_offer.size() == d.build.offer_count and not r.path_open and paths.is_empty() and r.phase == Rules.Phase.DAY, "새김: 밤을 이기면 갈림길 전에 고르기")
	var o: Array = offers[0]
	var keys: Dictionary = {}
	var has_top: bool = false
	var full: bool = true
	for x in o:
		keys[x.key] = true
		has_top = has_top or x.school == &"edge"
		for f in ["key", "name", "text", "school", "from", "to", "unlock_text"]:
			full = full and (x as Dictionary).has(f)
		full = full and not String(x.text).contains("·")
	check.call(keys.size() == 3 and has_top and full, "새김: 셋은 겹치지 않고 하나는 지금 가장 많은 갈래, 옵션 칸이 다 있다")
	var t0: int = r.tick
	var p0: Vector2 = r.lord.pos
	var i := LordInput.new()
	i.move = Vector2.RIGHT
	r.step(i)
	r.start_night()
	check.call(r.lord.pos == p0 and r.phase == Rules.Phase.DAY and r.tick == t0 + 1, "새김: 고르는 동안 시간이 멈추고 밤도 오지 않는다")
	var edge_pick: int = -1
	for k in o.size():
		if o[k].school == &"edge":
			edge_pick = k
	var ups: Array = []
	r.build_tier_up.connect(func(s: StringName, t: int) -> void: ups.append([s, t]))
	check.call(int(o[edge_pick].from) == 2 and int(o[edge_pick].to) == 3 and o[edge_pick].unlock_text == "", "새김: 칼날 2 → 3은 켜질 것이 없다")
	r.choose_mark(edge_pick)
	check.call(r.lord_marks.size() == 1 and r.mark_offer.is_empty() and r.path_open and paths.size() == 1, "새김: 고르면 몸에 남고 갈림길이 열린다")
	check.call(int(Build.counts(r).edge) == 3, "새김: 새김도 갈래에 센다")
	r.slots[0] = null
	r.slots[1] = null
	check.call(int(Build.counts(r).edge) == 1, "새김: 검이 없어져도 새김은 남는다")
	var full6 := _rules(17, ["날"])
	for k in d.build.max_marks:
		full6.lord_marks.append(&"출혈")
	full6.start_night()
	full6.skip_night()
	check.call(full6.mark_offer.is_empty() and full6.path_open, "새김: 최대 6이면 건너뛰고 바로 갈림길")


## 같은 시드·같은 입력이면 빌드 효과(검기·화상·폭발)까지 같다.
func _same() -> void:
	var hs: Array[int] = []
	for run in 2:
		var r := _rules(77, ["날", "긴 날", "불씨", "서리"], ["번개", "새벽", "출혈", "흡혈"])
		r.debug_god = false
		r.lord.hp = 9999.0
		r.start_night()
		for t in 600:
			var i := LordInput.new()
			i.attack = true
			i.aim_valid = true
			var foe: Enemy = null
			for e in r.enemies:
				if not e.dead:
					foe = e
					break
			i.aim = foe.pos if foe else r.lord.pos + Vector2.RIGHT
			if foe and foe.pos.distance_to(r.lord.pos) > 2.0:
				i.move = (foe.pos - r.lord.pos).normalized()
			r.step(i)
		hs.append(r.state_hash())
		if run == 0:
			check.call(r.kills > 0, "빌드 결정성: 봇이 적을 벤다 (%d)" % r.kills)
	check.call(hs[0] == hs[1], "빌드 결정성: 같은 시드, 같은 입력이면 state_hash가 같다")


func _six_zones() -> void:
	var r := _rules(18, ["날"])
	check.call(r.zone_count() == 6 and d.run.zone_names[5] == "정상", "6구역: 기슭 … 정상")
	r.zone = 5
	check.call(r.last_zone() and r.power_zone() == 9, "6구역: 정상은 예전 10구역 세기")
	var bosses: Array = []
	r.boss_spawned.connect(func(e: Enemy) -> void: bosses.append(e))
	r.start_night()
	for t in roundi(d.run.night_length * d.run.tick_rate) + 30:
		r.step()
	check.call(bosses.size() == 1 and (bosses[0] as Enemy).data.boss, "6구역: 마지막 구역의 밤에 언덕지기")
	r.hurt(bosses[0], 999999.0, Vector2.ZERO, true)
	r.step()
	check.call(r.phase == Rules.Phase.OVER and r.won and r.mark_offer.is_empty(), "6구역: 언덕지기를 쓰러뜨리면 이긴다(새김 없음)")
	var r0 := _rules(19, [])
	r0.zone = 1
	r0.field = true
	check.call(r0.power_zone() == 1, "세기 단계: 들판은 구역 수 그대로")
	r0.field = false
	check.call(r0.power_zone() == 2, "세기 단계: 언덕 2구역은 세기 단계 2(0부터)")
