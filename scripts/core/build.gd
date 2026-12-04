class_name Build
extends RefCounted
## 언덕 빌드 쌓기(docs/hill_build.md): 각인 36종을 여섯 갈래로 묶고, 같은 갈래가 2·4·6개면 싸우는 방식이 바뀐다.
## 셈은 쥔 칸 검들의 각인 + 영주 새김(Rules.lord_marks). 판 안에서만 쌓이고(Rules가 판마다 새로 만든다) 판이 끝나면 사라진다.
## 효과 자리는 Powers·Moves가 부른다(휘두름 수, 맞힘, 쓰러뜨림, 맞음, 구르기, 반격, 연쇄). 수치는 data/build.tres(BuildData).
## 화면에는 Rules.effect(kind 이름은 docs/hill_build.md 표)와 Rules.build_tier_up·build_changed·mark_offered로 알린다.
## 랜덤은 Rules.rng만. 언덕 판에서만 켜진다(active: 들판·결투·약탈·마을 허수아비에서는 꺼진다).

var r: Rules
## 판 동안 휘두른 수(칼날·원소의 n번째 베기).
var swings: int = 0
## 사냥 2단계: 다음 베기 피해가 오른다.
var hunt_ready: bool = false
## 바람 6단계: 남은 동안 다음 베기가 치명타.
var crit_t: float = 0.0
## 마지막으로 알린 단계와 수(갈래 id → 값).
var _tiers: Dictionary = {}
var _counts: Dictionary = {}
var _dash_hit: Dictionary = {}


func _init(rules: Rules) -> void:
	r = rules


# ---------------------------------------------------------------- 셈

## 빌드가 듣는가: 언덕 판에서만.
func active() -> bool:
	return r.build_on and r.data.build != null and not r.duel and not r.field and not r.yard and r.raid == null and r.lords.size() < 2


## 갈래 id(String) → 수. 꺼져 있으면 모두 0. 같은 각인이 두 검에 있으면 둘로 센다.
static func counts(rules: Rules) -> Dictionary:
	var B: BuildData = rules.data.build
	var out: Dictionary = {}
	if B == null:
		return out
	for s in B.schools:
		out[s] = 0
	if rules.build == null or not rules.build.active():
		return out
	for sw in rules.slots:
		if sw == null:
			continue
		for k in sw.ins:
			var s: String = B.school_of(String(k))
			if s != "":
				out[s] += 1
	for k in rules.lord_marks:
		var s: String = B.school_of(String(k))
		if s != "":
			out[s] += 1
	return out


## 그 갈래의 켜진 단계(0, 2, 4, 6).
static func tier(rules: Rules, school: String) -> int:
	return _tier_of(rules.data.build, int(counts(rules).get(school, 0)))


static func _tier_of(B: BuildData, n: int) -> int:
	var t: int = 0
	if B == null:
		return 0
	for k in B.tiers:
		if n >= k:
			t = k
	return t


func _t(school: String) -> int:
	if not active():
		return 0
	return Build.tier(r, school)


## 셈을 다시 해 바뀌었으면 build_changed, 오른 단계마다 build_tier_up을 낸다(Rules.step 처음과 choose_mark).
func refresh(emit: bool = true) -> void:
	var c := Build.counts(r)
	if c == _counts:
		return
	_counts = c
	if emit:
		r.build_changed.emit(c.duplicate())
	for s in c:
		var t: int = _tier_of(r.data.build, int(c[s]))
		var was: int = int(_tiers.get(s, 0))
		_tiers[s] = t
		if emit and t > was:
			r.build_tier_up.emit(StringName(s), t)


func hash_parts() -> Array:
	var parts: Array = [swings, hunt_ready, crit_t, str(r.lord_marks), r.mark_offer.size()]
	for o in r.mark_offer:
		parts.append(o.key)
	for e in r.enemies:
		parts.append_array([e.scorch_t, e.scorch_dps])
	return parts


# ---------------------------------------------------------------- 새김

func wants_mark() -> bool:
	return active() and r.lord_marks.size() < r.data.build.max_marks


## 새김 셋: 하나는 지금 가장 많은 갈래(모두 0이면 아무 갈래)에서, 나머지는 서른여섯 중에서 겹치지 않게.
func make_offer() -> Array[Dictionary]:
	var B: BuildData = r.data.build
	var c := Build.counts(r)
	var top: String = ""
	var best: int = 0
	for s in B.schools:
		if int(c.get(s, 0)) > best:
			best = int(c[s])
			top = s
	if top == "":
		top = B.schools[r.rng.randi_range(0, B.schools.size() - 1)]
	var all: Array[String] = []
	for s in B.schools:
		for k in (B.members[s] as PackedStringArray):
			all.append(k)
	var picked: Array[String] = []
	var tops: PackedStringArray = B.members[top]
	picked.append(tops[r.rng.randi_range(0, tops.size() - 1)])
	var tries: int = 0
	while picked.size() < mini(B.offer_count, all.size()) and tries < 200:
		tries += 1
		var k: String = all[r.rng.randi_range(0, all.size() - 1)]
		if not picked.has(k):
			picked.append(k)
	# 가장 많은 갈래 것이 늘 첫째면 고르기가 뻔하다: 자리를 섞는다
	var at: int = r.rng.randi_range(0, picked.size() - 1)
	var first: String = picked[0]
	picked[0] = picked[at]
	picked[at] = first
	var out: Array[Dictionary] = []
	for k in picked:
		var s: String = B.school_of(k)
		var from: int = int(c.get(s, 0))
		out.append({
			"key": StringName(k), "name": k, "school": StringName(s),
			"text": "%s 갈래에 하나를 더한다. 검이 부러지거나 바뀌어도 이 판 동안 남는다." % B.name_of(s),
			"from": from, "to": from + 1, "unlock_text": B.unlock_text(s, from + 1),
		})
	return out


# ---------------------------------------------------------------- 휘두르기

## 좌클릭 한 번(Moves.attack). 칼날: n번째마다 검기, 원소 6: n번째마다 번개.
func on_swing() -> void:
	if not active():
		return
	var B: BuildData = r.data.build
	swings += 1
	var edge: int = _t("edge")
	if edge >= 2 and B.wave_every > 0 and swings % B.wave_every == 0:
		var dirs: Array[float] = [r.lord.face]
		if edge >= 4:
			var a: float = deg_to_rad(B.wave_spread_deg)
			dirs = [r.lord.face - a, r.lord.face + a]
		for f in dirs:
			_wave(f, edge >= 6)
	if _t("element") >= 6 and B.bolt_every > 0 and swings % B.bolt_every == 0:
		_bolt()


func _wave(face: float, pierce: bool) -> void:
	var B: BuildData = r.data.build
	var at: Vector2 = r.lord.pos
	r.moves.shoot_wave(at, face, B.wave_mult, B.wave_speed, B.wave_width, B.wave_dist, pierce)
	r.effect.emit(&"build_wave", at, {"dir": Vector2.from_angle(face), "pierce": pierce, "dist": B.wave_dist, "time": B.wave_dist / maxf(0.1, B.wave_speed)})


## 번개: 영주에게 가장 가까운 적부터 bolt_count명을 차례로 잇는다.
func _bolt() -> void:
	var B: BuildData = r.data.build
	var dmg: float = _dmg() * B.bolt_mult
	var pts := PackedVector2Array([r.lord.pos])
	var from: Vector2 = r.lord.pos
	var hit: Array[Enemy] = []
	for n in B.bolt_count:
		var best: Enemy = null
		var bd: float = B.bolt_range
		for e in r.enemies:
			if e.dead or hit.has(e) or e.data.still:
				continue
			var d: float = e.pos.distance_to(from)
			if d < bd:
				bd = d
				best = e
		if best == null:
			break
		hit.append(best)
		pts.append(best.pos)
		from = best.pos
	if hit.is_empty():
		return
	r.effect.emit(&"build_bolt", r.lord.pos, {"points": pts})
	for e in hit:
		r.hurt(e, dmg, Vector2.ZERO, false)


## 피해 배수(휘두르기 하나 전체, Powers.swing_damage): 사냥 2(쓰러뜨린 뒤 첫 베기), 바람 6(구른 뒤 치명).
func swing_mult() -> float:
	if not active():
		return 1.0
	var B: BuildData = r.data.build
	var m: float = 1.0
	if hunt_ready:
		hunt_ready = false
		if _t("hunt") >= 2:
			m *= B.hunt_next
	if crit_t > 0.0:
		crit_t = 0.0
		if _t("wind") >= 6:
			m *= B.crit_mult
			r.effect.emit(&"build_crit", r.lord.pos, {})
	return m


## Powers.stats의 피해 배수(피 4: 체력 절반 아래).
func dmg_mult() -> float:
	if _t("blood") >= 4 and r.lord.hp < r.max_hp() * r.data.build.blood_low_hp:
		return r.data.build.blood_low_dmg
	return 1.0


## Powers.stats의 사거리 배수(칼날 6).
func reach_mult() -> float:
	return r.data.build.edge_reach if _t("edge") >= 6 else 1.0


## 적 하나에 붙는 배수(사냥 4: 정예·우두머리·언덕지기).
func strike_mult(e: Enemy) -> float:
	if _t("hunt") >= 4 and (e.elite or e.hunt or e.chief != &"" or (e.data != null and e.data.boss)):
		return r.data.build.hunt_elite
	return 1.0


## 벤 뒤(Powers.after_strike). 원소 2: 화상.
func on_hit(e: Enemy, base: float) -> void:
	if e.dead or _t("element") < 2:
		return
	var B: BuildData = r.data.build
	if e.scorch_t <= 0.0:
		e.scorch_fx = 0.0
		e.scorch_dps = 0.0
	e.scorch_t = B.burn_time
	e.scorch_dps = maxf(e.scorch_dps, base * B.burn_dps_mult)


## 쓰러뜨렸을 때(Powers.on_kill). 피 2·6, 원소 4, 사냥 2·6.
func on_kill(e: Enemy) -> void:
	if not active() or e.data.still:
		return
	var B: BuildData = r.data.build
	if _t("blood") >= 2:
		r.powers.heal(B.blood_heal)
	if _t("hunt") >= 2:
		hunt_ready = true
	var dmg: float = _dmg()
	if e.scorch_t > 0.0 and _t("element") >= 4:
		e.scorch_t = 0.0
		r.effect.emit(&"build_blast", e.pos, {"radius": B.blast_radius})
		_burst_at(e.pos, B.blast_radius, dmg * B.blast_mult, e)
	if _t("blood") >= 6:
		r.effect.emit(&"build_blood", e.pos, {"radius": B.blood_burst_radius})
		_burst_at(e.pos, B.blood_burst_radius, dmg * B.blood_burst_mult, e)
	if _t("hunt") >= 6 and B.ghost_every > 0 and r.chain > 0 and r.chain % B.ghost_every == 0:
		_ghost(e.pos, dmg * B.ghost_mult)


func _burst_at(at: Vector2, radius: float, d: float, skip: Enemy) -> void:
	for o in r.enemies.duplicate():
		if o != skip and not o.dead and not o.data.still and o.pos.distance_to(at) < radius + o.radius:
			r.hurt(o, d, Vector2.ZERO, false)


## 사냥 6: 분신이 가장 가까운 산 적 하나를 벤다(그 둘레 ghost_radius 안 모두).
func _ghost(at: Vector2, d: float) -> void:
	var B: BuildData = r.data.build
	var best: Enemy = null
	var bd: float = B.ghost_range
	for o in r.enemies:
		if o.dead or o.data.still:
			continue
		var dd: float = o.pos.distance_to(at)
		if dd < bd:
			bd = dd
			best = o
	if best == null:
		return
	var dir: Vector2 = best.pos - at
	dir = dir.normalized() if dir.length() > 0.001 else Vector2.from_angle(r.lord.face)
	r.effect.emit(&"build_ghost", best.pos, {"dir": dir})
	var near: Array[Enemy] = []
	for o in r.enemies:
		if not o.dead and not o.data.still and o.pos.distance_to(best.pos) < B.ghost_radius + o.radius:
			near.append(o)
	for o in near:
		r.hurt(o, d, dir * 0.5, false)


## 쥔 검의 한 번 휘두르기 피해(효과 피해의 바탕).
func _dmg() -> float:
	return float(r.powers.stats().dmg)


# ---------------------------------------------------------------- 맞음과 구르기와 반격

## 영주가 받는 피해 배수(쇠 4, Powers.lord_damage).
func taken_mult() -> float:
	return r.data.build.iron_taken if _t("iron") >= 4 else 1.0


## 구르기 쉬는 시간 배수(바람 2, Powers.dash_cooldown).
func dash_cd_mult() -> float:
	return r.data.build.dash_cd_mult if _t("wind") >= 2 else 1.0


## 구르기 시작(Powers.on_dash). 바람 4: 지나갈 길을 알린다. 바람 6: 치명 창.
func on_dash() -> void:
	_dash_hit.clear()
	var w: int = _t("wind")
	if w >= 4:
		var D := r.data.lord
		var to: Vector2 = r.lord.pos + r.lord.dash_dir * D.dash_speed * D.dash_time
		r.effect.emit(&"build_dash_cut", r.lord.pos, {"to": to})
	if w >= 6:
		crit_t = r.data.lord.dash_time + r.data.build.crit_window


## 구르는 틱마다(Powers.dash_tick). 바람 4: 몸에 닿은 적을 한 번씩 벤다.
func dash_tick() -> void:
	if _t("wind") < 4:
		return
	var B: BuildData = r.data.build
	var d: float = -1.0
	for e in r.enemies.duplicate():
		if e.dead or e.data.still or _dash_hit.has(e.id) or e.pos.distance_to(r.lord.pos) >= B.dash_cut_radius + e.radius:
			continue
		_dash_hit[e.id] = true
		if d < 0.0:
			d = _dmg() * B.dash_cut_mult
		r.hurt(e, d, Vector2.ZERO, false)


## 반격 자세로 받아쳤을 때(Moves.parried). 쇠 2: 충격파, 쇠 6: 둘레 기절.
func on_counter() -> void:
	var it: int = _t("iron")
	if it < 2:
		return
	var B: BuildData = r.data.build
	var at: Vector2 = r.lord.pos
	r.effect.emit(&"build_shock", at, {"radius": B.shock_radius})
	var d: float = _dmg() * B.shock_mult
	for e in r.enemies.duplicate():
		if e.dead or e.data.still or e.pos.distance_to(at) >= B.shock_radius + e.radius:
			continue
		var dir: Vector2 = e.pos - at
		dir = dir.normalized() if dir.length() > 0.001 else Vector2.from_angle(r.lord.face)
		r.hurt(e, d, dir * B.shock_knock * r.data.lord.knockback, false)
	if it >= 6:
		r.effect.emit(&"build_stun", at, {"radius": B.stun_radius, "time": B.stun_time})
		for e in r.enemies:
			if not e.dead and not e.data.boss and e.pos.distance_to(at) < B.stun_radius + e.radius:
				e.stun = maxf(e.stun, B.stun_time)


# ---------------------------------------------------------------- 시간

## 매 밤 틱(Powers.tick).
func tick(dt: float) -> void:
	if crit_t > 0.0:
		crit_t = maxf(0.0, crit_t - dt)


## 적 하나의 화상(Powers.enemy_tick).
func enemy_tick(e: Enemy, dt: float) -> void:
	if e.scorch_t <= 0.0:
		return
	e.scorch_fx -= dt
	if e.scorch_fx <= 0.0:
		e.scorch_fx = r.data.build.burn_fx_every if r.data.build else 0.25
		r.effect.emit(&"build_burn", e.pos, {})
	r.hurt(e, e.scorch_dps * dt, Vector2.ZERO, false, true)
	e.scorch_t -= dt
	if e.scorch_t <= 0.0 and not e.dead:
		e.scorch_t = 0.0
		e.scorch_dps = 0.0
