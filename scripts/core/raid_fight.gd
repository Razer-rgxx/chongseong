class_name RaidFight
extends RefCounted
## 실시간 마을 약탈 싸움(docs/village_raid.md 2단계). Rules의 1대1 결투 위에 얹는다:
## 자리 0 = 방어자(방장, 제 마을), 자리 1 = 공격자. 두 쪽 컴퓨터가 같은 입력으로 같은 결과를 내야 하므로 랜덤을 쓰지 않는다.
## - 공격자가 부술 것(공격자 자리의 맞힐 것에 더한다): 창고·건물·터렛·주민 방어병. 모두 Rules의 적(Enemy)이라 Moves가 그대로 맞힌다.
## - 공격자를 때리는 것: 방어자 영주(결투 그대로), 터렛(act: shoot·aura·trap·blade, shoot·blade는 민다), 주민 방어병(다가와 벤다).
## - 방어자가 쓰러지면 respawn_time 뒤 창고 옆에서 다시 일어선다.
## - 끝(2026-11-30 오픈월드로 고침: 정해진 판 시간이 없다): 공격자가 쓰러지면 막은 것, 창고가 부서지면 털린 것,
##   공격자가 마을 가장자리로 빠져나가면(`exit_margin`) 그때까지 부순 만큼. `raid_time`은 끊긴 싸움을 끝내는 안전 상한뿐.
## 틱마다: rules.step_duel(방어자 입력, 공격자 입력) 다음에 step(dt).

const DEF: int = 0
const ATT: int = 1

signal turret_fired(t: Dictionary)          ## 터렛이 쐈다·태웠다·찔렀다(화면)
signal guard_struck(g: Dictionary)          ## 주민 방어병이 벴다
signal target_broken(kind: StringName, id: StringName)   ## 부서졌다: vault·house·turret·guard
signal defender_down()
signal defender_up()
signal over(result: Dictionary)

var rules: Rules
var d: GameData
var profile: Dictionary
var left: float = 0.0
var done: bool = false
var result: Dictionary = {}
var vault: Enemy = null
var houses: Array[Dictionary] = []     ## {id, e}
var turrets: Array[Dictionary] = []    ## {slot, kind, pos, cd, shown, e}
var guards: Array[Dictionary] = []     ## {i, e, cd}
var _down_t: float = -1.0
var _armed: bool = false   ## 공격자가 가장자리에서 한 번 안쪽으로 들어온 뒤에야 빠져나감을 센다


## profile: 방어자 마을 기록(RaidProfile: defs·built·residents·vault·name).
func _init(p_rules: Rules, p_d: GameData, p_profile: Dictionary) -> void:
	rules = p_rules
	d = p_d
	profile = p_profile


## 결투를 열고 방어자 마을을 세운다. Grid.size는 마을 크기로 둔다. att_at: 공격자가 마을에 걸어 들어온 자리(마을 칸).
func start(sword_def: Sword, sword_att: Sword, att_at: Vector2 = RaidLayout.ENTRY) -> void:
	var R: RaidData = d.raid
	rules.start_duel(sword_def, sword_att)
	rules.raid = self
	left = R.raid_time
	# 자리: 방어자는 창고 옆, 공격자는 남쪽 길 끝
	_place(DEF, RaidLayout.VAULT + Vector2(-2.0, 1.5), -PI / 2.0)
	_place(ATT, rules._clamp_cells(att_at), (RaidLayout.VAULT - att_at).angle())
	_armed = false
	var foes: Array[Enemy] = rules._seats[ATT].foes
	rules.enemy_died.connect(_on_died)
	vault = _target(&"vault", RaidLayout.VAULT, R.vault_hp)
	foes.append(vault)
	var built: Array = profile.get("built", [])
	var by_id: Dictionary = {}
	for b in d.buildings:
		by_id[String(b.id)] = b
	var ids: Array = built.duplicate()
	ids.sort()
	for bid in ids:
		var bd: BuildingData = by_id.get(str(bid))
		if bd == null:
			continue
		var e := _target(&"house", bd.plot, R.house_hp)
		houses.append({"id": StringName(str(bid)), "e": e})
		foes.append(e)
	var defs: Dictionary = profile.get("defs", {})
	var slots: Array = defs.keys()
	slots.sort_custom(func(a: Variant, b: Variant) -> bool: return int(str(a)) < int(str(b)))
	for k in slots:
		var i: int = int(str(k))
		var kind := StringName(str(defs[k]))
		var td: TurretData = d.turrets.get(kind)
		if td == null or not RaidLayout.slot_ok(i):
			continue
		var e := _target(&"turret", RaidLayout.SLOTS[i], td.hp)
		turrets.append({"slot": i, "kind": kind, "pos": RaidLayout.SLOTS[i], "cd": 0.0, "shown": not td.hidden, "e": e})
		foes.append(e)
	var n: int = mini(int(profile.get("residents", 0)), R.guard_max)
	for i in n:
		var at: Vector2 = RaidLayout.VAULT + Vector2(-3.0 + 1.5 * float(i % 4), 2.5 + float(i / 4))
		var e := _target(&"guard", at, R.guard_hp)
		e.radius = R.guard_radius
		guards.append({"i": i, "e": e, "cd": 0.0})
		foes.append(e)


func _place(seat: int, at: Vector2, face: float) -> void:
	var L: LordState = rules.lords[seat]
	L.pos = at
	L.prev_pos = at
	L.face = face
	rules._sync_proxy(seat)


## 부술 수 있는 표적 하나(움직이지 않는 Rules 적. 주민 방어병은 RaidFight가 옮긴다).
func _target(kind: StringName, at: Vector2, hp: float) -> Enemy:
	var e := Enemy.new()
	e.id = rules._new_id()
	e.data = EnemyData.new()
	e.data.id = StringName("raid_" + String(kind))
	e.data.still = kind != &"guard"
	e.radius = d.raid.target_radius
	e.max_hp = hp
	e.hp = hp
	e.pos = at
	e.prev_pos = at
	return e


## 표적이 부서졌다(Rules.enemy_died): 화면이 RaidVillage.set_broken으로 그린다. 4단계(2026-11-30).
func _on_died(e: Enemy) -> void:
	if e == vault:
		target_broken.emit(&"vault", &"")
		return
	for h in houses:
		if h.e == e:
			target_broken.emit(&"house", h.id)
			return
	for t in turrets:
		if t.e == e:
			target_broken.emit(&"turret", StringName(str(t.slot)))
			return
	for g in guards:
		if g.e == e:
			target_broken.emit(&"guard", StringName(str(g.i)))
			return


func _attacker() -> LordState:
	return rules.lords[ATT]


## 터렛·주민 방어병이 공격자를 때린다(결투의 맞음 규칙 그대로: 구르기·맞은 뒤 무적·반격 자세).
func _hit_attacker(damage: float, _from: Vector2, knock: Vector2 = Vector2.ZERO) -> void:
	rules._duel_hurt(ATT, damage, knock, false)


## 한 틱(rules.step_duel 다음).
func step(dt: float) -> void:
	if done or rules.duel_phase != Rules.DUEL_FIGHT:
		return
	var R: RaidData = d.raid
	left -= dt
	for g in guards:
		(g.e as Enemy).prev_pos = (g.e as Enemy).pos
	_step_turrets(dt)
	_step_guards(dt, R)
	_step_defender(dt, R)
	var at_edge: bool = _at_edge(_attacker().pos)
	if not at_edge:
		_armed = true
	if _attacker().hp <= 0.0:
		_finish(false)
	elif vault.dead:
		_finish(true)
	elif _armed and at_edge:
		_finish(true, true)
	elif left <= 0.0:
		_finish(true)


## 마을 가장자리(빠져나가는 자리)인가. 마을 크기는 RaidLayout.SIZE(변경 땅 안에서 싸워도 마을 칸으로 본다).
func _at_edge(p: Vector2) -> bool:
	var m: float = d.raid.exit_margin
	var sz: Vector2 = RaidLayout.SIZE
	return p.x <= m or p.y <= m or p.x >= sz.x - m or p.y >= sz.y - m


func _step_turrets(dt: float) -> void:
	var A: LordState = _attacker()
	for t in turrets:
		if (t.e as Enemy).dead:
			continue
		t.cd = maxf(0.0, float(t.cd) - dt)
		if float(t.cd) > 0.0:
			continue
		var td: TurretData = d.turrets[t.kind]
		var act: StringName = Turrets.act_of(td)
		if td.damage <= 0.0 or act == Turrets.WALL:
			continue
		var off: Vector2 = A.pos - (t.pos as Vector2)
		if off.length() > td.reach:
			continue
		# shoot·blade는 터렛에서 바깥으로 민다(blade = 둘레 베기, 공격자는 하나뿐). aura·trap은 밀지 않는다.
		var kick: Vector2 = Vector2.ZERO
		if (act == Turrets.SHOOT or act == Turrets.BLADE) and td.knock > 0.0:
			kick = (off.normalized() if off.length() > 0.001 else Vector2.RIGHT) * td.knock
		_hit_attacker(td.damage, t.pos, kick)
		t.cd = td.interval
		t.shown = true
		turret_fired.emit(t)


## 살아 있는 벽 터렛(wall)의 막힘 원 [자리, 반지름]. 장면이 rules.set_blockers에 더한다(부서지면 빠진다).
func wall_blockers() -> Array:
	var out: Array = []
	for t in turrets:
		var td: TurretData = d.turrets[t.kind]
		if not (t.e as Enemy).dead and Turrets.act_of(td) == Turrets.WALL:
			out.append([t.pos, td.reach])
	return out


func _step_guards(dt: float, R: RaidData) -> void:
	var A: LordState = _attacker()
	for g in guards:
		var e: Enemy = g.e
		if e.dead:
			continue
		g.cd = maxf(0.0, float(g.cd) - dt)
		var to: Vector2 = A.pos - e.pos
		var dist: float = to.length()
		if dist > R.guard_reach:
			e.pos = rules._clamp_cells(e.pos + to / dist * minf(dist - R.guard_reach * 0.8, R.guard_speed * dt))
			e.face = to / dist
		elif float(g.cd) <= 0.0:
			_hit_attacker(R.guard_damage, e.pos)
			g.cd = R.guard_interval
			guard_struck.emit(g)


func _step_defender(dt: float, R: RaidData) -> void:
	var D: LordState = rules.lords[DEF]
	if _down_t < 0.0:
		if D.hp <= 0.0:
			_down_t = R.respawn_time
			defender_down.emit()
		return
	_down_t -= dt
	if _down_t <= 0.0:
		_down_t = -1.0
		D.hp = d.duel.hp
		D.invuln = 1.5
		_place(DEF, RaidLayout.VAULT + Vector2(-2.0, 1.5), -PI / 2.0)
		defender_up.emit()


## 부순 것 셈.
func broken() -> Dictionary:
	var hs: Array = []
	for h in houses:
		if (h.e as Enemy).dead:
			hs.append(h.id)
	var tb: int = 0
	for t in turrets:
		if (t.e as Enemy).dead:
			tb += 1
	return {"houses": hs, "turrets": tb, "vault": vault.dead}


## 끝: robbed가 false면 막은 것(약탈률 0). fled: 공격자가 빠져나갔다.
func _finish(robbed: bool, fled: bool = false) -> void:
	done = true
	var b: Dictionary = broken()
	var total: int = houses.size() + turrets.size()
	var got: int = int(b.turrets) + (b.houses as Array).size()
	var rate: float = RaidLoot.rate(total, got, bool(b.vault), d.raid) if robbed else 0.0
	var vault_n: int = int(profile.get("vault", 0))
	result = {"defended": not robbed, "rate": rate, "taken": RaidLoot.taken(vault_n, rate, d.raid) if robbed else 0,
		"houses": (b.houses as Array) if robbed else [], "turrets": int(b.turrets), "vault": bool(b.vault),
		"defender": str(profile.get("name", "")), "time": d.raid.raid_time - left, "fled": fled}
	rules.phase = Rules.Phase.OVER
	rules.duel_phase = Rules.DUEL_DONE
	over.emit(result)


## state_hash에 더할 것(락스텝 두 쪽이 같은지).
func hash_parts() -> Array:
	var p: Array = [snappedf(left, 0.001), done, _down_t, vault.hp, _armed]
	for h in houses:
		p.append((h.e as Enemy).hp)
	for t in turrets:
		p.append_array([(t.e as Enemy).hp, t.cd, t.shown])
	for g in guards:
		p.append_array([(g.e as Enemy).pos, (g.e as Enemy).hp, g.cd])
	return p
