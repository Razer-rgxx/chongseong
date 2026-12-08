class_name Battle
extends RefCounted
## 한 판의 규칙: 실시간 2D 횡스크롤, 고정 틱(초당 60번). 나 대 적 검객(다른 플레이어의 검을 쥔).
## 랜덤은 시드 있는 rng 하나만 쓴다(대가 고르기, 적 움직임). 싸움 중에는 AI를 부르지 않는다.
## 화면은 매 틱 step(입력)을 부르고, 돌려받은 일(events)과 Fighter 상태를 그리기만 한다.
##
## 입력 사전: move(-1~1), jump, roll, slash(눌린 틱에만 true), skill(-1 또는 0~2), face(적만: 바라볼 쪽).
## 대가는 초 단위(RuleWords.SECONDS)로 바로 걸리고, 판 밖 대가는 SaveState에 남는다.

const TABLE: WeightTable = preload("res://data/weights.tres")
const TICK_HZ: int = 60
const ARENA_W: float = 1280.0
const EDGE: float = 24.0
const MAX_HP: int = 30
const START_ME: float = 420.0
const START_FOE: float = 760.0
## 내 기술: 짧게 휘두른 뒤 나간다. 적 기술: 예고(이름·검 빛) 뒤에 나간다.
const PLAYER_CAST: int = 8
const TELEGRAPH: int = 36
const SKILL_RANGE: float = 150.0
const SKILL_HEIGHT: float = 70.0
const MAX_STUN_SEC: float = 6.0
const MAX_NO_ATTACK_SEC: float = 10.0

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var save: SaveState
var date: String
var me: Fighter
var foe: Fighter
var ai: EnemyAi = EnemyAi.new()
var tick: int = 0
var over: bool = false
var won: bool = false
## 지난 판에서 이어져 이번 판 시작에 걸린 기절(초).
var start_stun_sec: float = 0.0
var history: Array[Dictionary] = []
var _events: Array[Dictionary] = []


func _init(p_sword: SwordData, p_save: SaveState, p_seed: int, p_date: String, p_foe_sword: SwordData = null) -> void:
	save = p_save
	date = p_date
	rng.seed = p_seed
	var foe_sword: SwordData = p_foe_sword if p_foe_sword != null else EnemySwords.pick(p_seed, TABLE)
	me = Fighter.new("나", p_sword, START_ME, 1, MAX_HP)
	foe = Fighter.new(foe_sword.name, foe_sword, START_FOE, -1, MAX_HP)
	# 지난 판에서 이어진 대가
	start_stun_sec = RuleWords.seconds("next_fight_stun", save.take_pending_stun())
	me.stun_t = secs(start_stun_sec)


static func secs(s: float) -> int:
	return roundi(s * TICK_HZ)


## 금 때문에 줄어든 실제 효과(내 검만).
func power(i: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var cr: int = save.crack[i]
	for e: Dictionary in me.sword.skills[i].effects:
		var w: String = e["w"]
		var n: int = int(e["n"])
		if w != "win_now" and cr > 0:
			if n > 0:
				n = maxi(0, n - cr)
			if n == 0:
				continue
		out.append({"w": w, "n": n})
	return out


func _effects_of(f: Fighter, i: int) -> Array[Dictionary]:
	if f == me:
		return power(i)
	return f.sword.skills[i].effects


## 기술 재사용 대기(초): 센 기술일수록 길다.
func cooldown_sec(f: Fighter, i: int) -> float:
	return 3.0 + Balance.effect_score(_effects_of(f, i), TABLE) * 0.45


func _can_skill(f: Fighter, i: int) -> bool:
	if over or i < 0 or i >= f.sword.skills.size() or not f.can_attack() or f.cd[i] > 0:
		return false
	return f != me or save.can_use_skill(i, date)


## 화면 단추용.
func can_use(i: int) -> bool:
	return _can_skill(me, i)


func cooldown_left(i: int) -> float:
	return float(me.cd[i]) / TICK_HZ


func step(input: Dictionary) -> Array[Dictionary]:
	if over:
		return []
	_events = []
	tick += 1
	_timers(me)
	_timers(foe)
	var foe_in: Dictionary = ai.think(self, rng)
	_control(me, input)
	_control(foe, foe_in)
	_physics(me)
	_physics(foe)
	_separate()
	_resolve(me, foe)
	_resolve(foe, me)
	_check_end()
	history.append_array(_events)
	return _events


func _ev(f: Fighter, kind: String, extra: Dictionary = {}) -> void:
	var e: Dictionary = {"t": tick, "who": "me" if f == me else "foe", "kind": kind}
	e.merge(extra)
	_events.append(e)


func _timers(f: Fighter) -> void:
	f.state_t += 1
	f.iframe_t = maxi(0, f.iframe_t - 1)
	f.roll_cd = maxi(0, f.roll_cd - 1)
	f.stun_t = maxi(0, f.stun_t - 1)
	f.no_attack_t = maxi(0, f.no_attack_t - 1)
	f.shield_t = maxi(0, f.shield_t - 1)
	for k: int in f.cd.size():
		f.cd[k] = maxi(0, f.cd[k] - 1)
	match f.state:
		"roll":
			if f.state_t >= Fighter.ROLL_TICKS:
				f.set_state("idle")
		"slash":
			if f.state_t >= Fighter.SLASH_TICKS:
				f.set_state("idle")
		"cast":
			if f.state_t >= Fighter.CAST_RECOVER:
				f.set_state("idle")
		"hurt":
			if f.state_t >= Fighter.HURT_TICKS:
				f.set_state("idle")


func _control(f: Fighter, inp: Dictionary) -> void:
	if not f.alive():
		return
	var move: float = clampf(float(inp.get("move", 0.0)), -1.0, 1.0)
	if f.locked():
		if f.state != "hurt":
			f.vx = 0.0
			if f.state in ["walk", "windup", "slash", "roll"]:
				f.skill = -1
				f.set_state("idle")
		return
	if f.busy():
		if f.state == "roll":
			f.vx = f.face * Fighter.ROLL_SPEED
		elif f.on_ground():
			f.vx = 0.0
		return
	if inp.has("face"):
		f.face = 1 if int(inp["face"]) >= 0 else -1
	elif move != 0.0:
		f.face = 1 if move > 0.0 else -1
	if inp.get("roll", false) and f.roll_cd == 0 and f.on_ground():
		if move != 0.0 and not inp.has("face"):
			f.face = 1 if move > 0.0 else -1
		f.set_state("roll")
		f.iframe_t = maxi(f.iframe_t, Fighter.ROLL_IFRAMES)
		f.roll_cd = Fighter.ROLL_TICKS + Fighter.ROLL_COOLDOWN
		f.vx = f.face * Fighter.ROLL_SPEED
		_ev(f, "roll")
		return
	var sk: int = int(inp.get("skill", -1))
	if sk >= 0:
		if _can_skill(f, sk):
			f.skill = sk
			f.windup_ticks = PLAYER_CAST if f == me else TELEGRAPH
			f.set_state("windup")
			if f.on_ground():
				f.vx = 0.0
			_ev(f, "telegraph" if f != me else "cast", {"skill": sk, "name": f.sword.skills[sk].name})
			return
		if f.no_attack_t > 0:
			_ev(f, "no_attack")
	if inp.get("slash", false):
		if f.can_attack():
			f.set_state("slash")
			f.slash_hit = false
			if f.on_ground():
				f.vx = 0.0
			_ev(f, "slash")
			return
		if f.no_attack_t > 0:
			_ev(f, "no_attack")
	if f.on_ground():
		f.vx = move * Fighter.WALK
		if inp.get("jump", false):
			f.vy = Fighter.JUMP_V
			f.y = -0.01
			f.set_state("jump")
			_ev(f, "jump")
		elif move != 0.0:
			f.set_state("walk")
		else:
			f.set_state("idle")
	else:
		f.vx = move * Fighter.WALK


func _physics(f: Fighter) -> void:
	if f.state == "hurt":
		f.vx *= 0.85
	f.x = clampf(f.x + f.vx, EDGE, ARENA_W - EDGE)
	if not f.on_ground() or f.vy < 0.0:
		f.vy += Fighter.GRAVITY
		f.y += f.vy
		if f.y >= 0.0:
			f.y = 0.0
			f.vy = 0.0
			if f.state == "jump":
				f.set_state("idle")


## 두 몸이 겹치지 않게 민다(구르는 중이면 지나갈 수 있다).
func _separate() -> void:
	if not me.alive() or not foe.alive() or me.state == "roll" or foe.state == "roll":
		return
	var dx: float = foe.x - me.x
	var need: float = Fighter.BODY_HALF * 2.0
	if absf(dx) >= need or absf(foe.y - me.y) > 30.0:
		return
	var sgn: float = 1.0 if dx >= 0.0 else -1.0
	var push: float = (need - absf(dx)) / 2.0
	me.x = clampf(me.x - sgn * push, EDGE, ARENA_W - EDGE)
	foe.x = clampf(foe.x + sgn * push, EDGE, ARENA_W - EDGE)


func _in_reach(a: Fighter, b: Fighter, r: float, h: float = 36.0) -> bool:
	var dx: float = (b.x - a.x) * a.face
	return dx >= -Fighter.BODY_HALF and dx <= r + Fighter.BODY_HALF and absf(b.y - a.y) < h


func _resolve(a: Fighter, b: Fighter) -> void:
	if not a.alive():
		return
	if a.state == "slash" and not a.slash_hit and a.state_t >= Fighter.SLASH_HIT_FROM and a.state_t <= Fighter.SLASH_HIT_TO:
		if _in_reach(a, b, a.reach()):
			a.slash_hit = true
			_strike(a, b, Fighter.SLASH_DMG, "slash")
	if a.state == "windup" and a.state_t >= a.windup_ticks:
		_fire_skill(a, b)
		a.set_state("cast")


## 맞히기: 구르기 무적이면 피함, 막기 중이면 막힘, 아니면 체력이 줄고 비틀거린다(기술 예고도 끊긴다).
func _target_result(a: Fighter, b: Fighter, r: float, h: float) -> String:
	if not b.alive() or not _in_reach(a, b, r, h):
		return "miss"
	if b.invulnerable():
		return "dodge"
	if b.shield_t > 0:
		return "block"
	return "hit"


func _strike(a: Fighter, b: Fighter, dmg: int, by: String) -> void:
	var res: String = _target_result(a, b, a.reach() + 4.0, 36.0)
	if res != "hit":
		_ev(b, res, {"by": by})
		return
	_hurt(a, b, dmg, by)


func _hurt(a: Fighter, b: Fighter, dmg: int, by: String) -> void:
	b.hp = maxi(0, b.hp - dmg)
	b.iframe_t = Fighter.HURT_IFRAMES
	if b.state == "windup":
		_ev(b, "interrupt", {"skill": b.skill})
	b.skill = -1
	b.set_state("hurt")
	b.vx = a.face * 2.6
	_ev(b, "hurt", {"dmg": dmg, "by": by, "hp": b.hp})


func _fire_skill(a: Fighter, b: Fighter) -> void:
	var i: int = a.skill
	a.skill = -1
	if i < 0:
		return
	var sk: SwordData.Skill = a.sword.skills[i]
	var eff: Array[Dictionary] = _effects_of(a, i)
	if a == me:
		save.note_use(i, date)
	var targeted: bool = false
	for e: Dictionary in eff:
		if String(e["w"]) in ["enemy_hp", "enemy_skip", "win_now"]:
			targeted = true
	var res: String = _target_result(a, b, SKILL_RANGE, SKILL_HEIGHT) if targeted else "self"
	var ev: Dictionary = {"skill": i, "name": sk.name, "text": sk.text, "effects": eff, "result": res}
	var dmg: int = 0
	for e: Dictionary in eff:
		var n: int = int(e["n"])
		match String(e["w"]):
			"enemy_hp":
				if res == "hit":
					dmg += n
			"enemy_skip":
				if res == "hit":
					b.stun_t = mini(b.stun_t + secs(RuleWords.seconds("enemy_skip", n)), secs(MAX_STUN_SEC))
			"win_now":
				if res == "hit":
					dmg += b.hp
			"self_hp":
				a.hp = clampi(a.hp + n, 0, a.max_hp)
			"shield":
				a.shield_t = maxi(a.shield_t, secs(RuleWords.seconds("shield", n)))
	a.cd[i] = secs(cooldown_sec(a, i))
	# 대가 3개 중 하나를 랜덤으로 붙인다.
	var k: int = rng.randi_range(0, sk.costs.size() - 1)
	ev["cost_index"] = k
	ev["cost"] = sk.costs[k]
	ev["cost_name"] = sk.cost_names[k] if k < sk.cost_names.size() else ""
	_ev(a, "skill", ev)
	if dmg > 0:
		_hurt(a, b, dmg, "skill")
	elif res in ["dodge", "block"]:
		_ev(b, res, {"by": "skill"})
	for c: Dictionary in sk.costs[k]:
		_apply_cost(a, i, c)


func _apply_cost(f: Fighter, i: int, c: Dictionary) -> void:
	var n: int = int(c["n"])
	var w: String = c["w"]
	match w:
		"no_attack":
			f.no_attack_t = mini(f.no_attack_t + secs(RuleWords.seconds(w, n)), secs(MAX_NO_ATTACK_SEC))
		"stun":
			f.stun_t = mini(f.stun_t + secs(RuleWords.seconds(w, n)), secs(MAX_STUN_SEC))
		"self_hp":
			f.hp = maxi(0, f.hp - n)
		# 판 밖 대가는 내 검만 저장한다(적은 다른 플레이어의 검 그림자).
		"next_fight_stun":
			if f == me:
				save.add_next_fight_stun(n)
		"daily_limit":
			if f == me:
				save.add_daily_limit(i, n, date)
		"sword_crack":
			if f == me:
				save.add_crack(i)


func _check_end() -> void:
	if over:
		return
	if me.alive() and foe.alive():
		return
	over = true
	won = foe.hp <= 0 and me.alive()
	for f: Fighter in [me, foe]:
		if not f.alive():
			f.set_state("dead")
			f.vx = 0.0
	save.battles += 1
	if won:
		save.wins += 1
	_ev(me, "end", {"won": won})


## 같은 시드 비교용: 한 판의 기록을 글로.
func log_text() -> String:
	return JSON.stringify({"ev": history, "me": me.to_dict(), "foe": foe.to_dict(), "tick": tick})
