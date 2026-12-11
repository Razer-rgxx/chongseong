class_name Battle
extends RefCounted
## 한 판의 규칙: 실시간 2D 횡스크롤, 고정 틱(초당 60번). 나 대 적 검객(다른 플레이어의 검을 쥔).
## 탑 한 층 = 1280칸 결투장에서 바로 맞붙기(floor를 주면 그 층의 적 체력·움직임).
## 판(StageLayout, 지금은 꺼 둠: Tower.STAGE_ON)을 주면 구덩이·발판·졸개(Mob)가 있는 길을 지나 문을 넘어야 적 검객이 깨어난다.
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
## 시전 시간도 대가다: 센 기술일수록 길게 서서 모은다(그동안 못 움직이고, 맞으면 끊기고 재사용 대기만 돈다).
## 세기 점수 CAST_FREE_SCORE까지는 PLAYER_CAST, 그 위로 1점마다 CAST_PER_SCORE초. 바로 이기는 기술은 WIN_CAST_SEC초.
const CAST_FREE_SCORE: float = 3.0
const CAST_PER_SCORE: float = 0.08
const WIN_CAST_SEC: float = 5.0
const SKILL_RANGE: float = 150.0
const SKILL_HEIGHT: float = 70.0
const MAX_STUN_SEC: float = 6.0
const MAX_NO_ATTACK_SEC: float = 10.0
## 구덩이: 이만큼 떨어지면 체력을 잃고 마지막으로 밟은 자리로 돌아온다.
const FALL_LIMIT: float = 140.0
const FALL_DMG: int = 3
const FALL_IFRAMES: int = 60
## 회복약 마시는 동안(맞으면 쏟는다).
const DRINK_TICKS: int = 30
const MOB_IFRAMES: int = 12
## 졸개 무리(탑 결투장): 보스는 오른쪽 끝에서 기다리다가 무리가 다 쓰러지면 깨어난다.
const BOSS_WAIT_X: float = 1190.0
const ARROW_LIFE: int = 300
const ARROW_KNOCK: float = 3.0
## 순간이동(teleport_behind): 적 등 뒤 이만큼 떨어진 곳, 옮긴 뒤 잠깐 맞지 않는다.
const BLINK_GAP: float = 30.0
const BLINK_IFRAMES: int = 10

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
## 탑 한 층(없으면 결투장).
var layout: StageLayout = null
var mobs: Array[Mob] = []
## 길에 놓인 동전 [{id, x, y, taken}]
var pickups: Array[Dictionary] = []
## 이번 판에 얻은 동전(주운 것 + 졸개).
var coins: int = 0
var potions_used: int = 0
var foe_awake: bool = true
var gate_closed: bool = false
var left_wall: float = EDGE
var right_wall: float = ARENA_W - EDGE
## 졸개 무리: 남은 무리들(무리 = 졸개 종류 목록). 지금 무리가 다 쓰러지면 다음 무리, 다 끝나면 보스.
var waves: Array = []
var wave_no: int = 0
var wave_total: int = 0
## 끝없는 무리(Endless): 무리가 끝없이 오고 BOSS_EVERY번째마다 보스. 내가 쓰러져야 끝난다.
var endless: bool = false
var waves_cleared: int = 0
var bosses_beaten: int = 0
var _wave_open: bool = false
var _rest_t: int = 0
## 날아가는 화살 [{id, x, y, vx, dmg, t}]
var arrows: Array[Dictionary] = []
var _arrow_id: int = 0
## 기술 대본 실행기(물체·판 규칙도 여기에).
var scripts: ScriptRunner = ScriptRunner.new()
## 탑 바이옴(Biome): 층에 따라 무리 섞임·졸개 버릇·배경이 바뀐다. 결투장·끝없는 무리는 castle.
var biome: String = "castle"
## 결투 판 규칙(ArenaRule id, 없으면 ""): 보스와 맞붙을 때 켜진다. 때때로 켜지는 규칙은 _arena_next 틱에 다시.
var arena: String = ""
var _arena_next: int = -1
var _held_in: Dictionary = {}
## 검의 시련(Gauntlet): 있으면 적 세기·바이옴·내 기술 강화 단을 거기서 받고, 판 밖 대가(금·다음 판 기절)는 시련 안에만 남긴다.
var gauntlet: Gauntlet = null
## 성문 지키기(Defense): 있으면 무리가 성문을 치고, 나는 자리마다 포탑 등을 세운다. 성문이 부서져야 끝난다.
var defense: Defense = null


func _init(p_sword: SwordData, p_save: SaveState, p_seed: int, p_date: String, p_foe_sword: SwordData = null, p_layout: StageLayout = null, p_floor: int = 0, p_endless: bool = false, p_gauntlet: Gauntlet = null, p_defense: Defense = null) -> void:
	save = p_save
	date = p_date
	rng.seed = p_seed
	layout = p_layout
	var foe_sword: SwordData = p_foe_sword
	if foe_sword == null:
		foe_sword = EnemySwords.for_floor(p_floor, TABLE) if p_floor > 0 else EnemySwords.pick(p_seed, TABLE)
	if layout == null:
		me = Fighter.new("나", p_sword, START_ME, 1, MAX_HP + Growth.hp_bonus(p_sword))
		foe = Fighter.new(foe_sword.name, foe_sword, START_FOE, -1, Tower.foe_hp(p_floor) if p_floor > 0 else MAX_HP)
		ai.level = maxi(1, p_floor)
		if p_defense != null:
			# 성문 지키기: 성문 앞에서 시작, 보스는 화면 밖에서 기다린다. 첫 무리 전에 세울 틈이 있다
			defense = p_defense
			me.x = Defense.START_ME
			left_wall = Defense.GATE_X + EDGE
			foe.hp = Endless.boss_hp(0)
			foe.max_hp = foe.hp
			foe_awake = false
			foe.x = BOSS_WAIT_X
		elif p_endless:
			# 끝없는 무리: 보스는 화면 밖에서 기다리고, 첫 무리가 바로 몰려온다
			endless = true
			foe.hp = Endless.boss_hp(0)
			foe.max_hp = foe.hp
			ai.level = Endless.boss_level(0)
			foe_awake = false
			foe.x = BOSS_WAIT_X
			_endless_step()
		elif p_floor > 0 and Tower.WAVES_ON:
			biome = Biome.for_floor(p_floor)
			waves = Tower.waves(p_floor, rng)
			wave_total = waves.size()
			if not waves.is_empty():
				foe_awake = false
				foe.x = BOSS_WAIT_X
				_next_wave()
	else:
		me = Fighter.new("나", p_sword, StageLayout.START_X, 1, MAX_HP + Growth.hp_bonus(p_sword))
		foe = Fighter.new(foe_sword.name, foe_sword, layout.boss_x, -1, Tower.foe_hp(layout.floor_no))
		foe_awake = false
		ai.level = layout.floor_no
		right_wall = layout.length - EDGE
		for i: int in layout.mobs.size():
			var md: Dictionary = layout.mobs[i]
			mobs.append(Mob.new(i, md["kind"], md["x"], md["y"]))
		for i: int in layout.coins.size():
			var cd: Dictionary = layout.coins[i]
			pickups.append({"id": i, "x": cd["x"], "y": cd["y"], "taken": false})
	if p_gauntlet != null:
		# 검의 시련: 졸개 없이 결투만, 판마다 조금 세지는 적
		gauntlet = p_gauntlet
		foe.max_hp = Gauntlet.foe_hp(gauntlet.round_no)
		foe.hp = foe.max_hp
		ai.level = Gauntlet.ai_level(gauntlet.round_no)
		biome = gauntlet.biome
	# 결투 판 규칙: 시련은 판마다 시련이 뽑아 둔 것, 탑은 FROM_FLOOR층부터 이 판의 시드로
	if gauntlet != null:
		arena = gauntlet.arena_rule()
	elif layout == null and not endless and defense == null and ArenaRule.on_floor(p_floor):
		arena = ArenaRule.pick(rng)
	if foe_awake:
		_arena_begin()
	# 지난 판에서 이어진 대가(시련이면 시련 안의 것)
	start_stun_sec = gauntlet.take_stun_sec() if gauntlet != null else RuleWords.seconds("next_fight_stun", save.take_pending_stun())
	me.stun_t = secs(start_stun_sec)


static func secs(s: float) -> int:
	return roundi(s * TICK_HZ)


## 금 때문에 줄어든 실제 효과(내 검만).
func power(i: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var cr: int = crack_of(i)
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


## 내 기술 i번의 금(시련이면 시련 안의 금, 4·5번째 기술은 시련에만 있다).
func crack_of(i: int) -> int:
	var src: Array[int] = gauntlet.crack if gauntlet != null else save.crack
	return src[i] if i >= 0 and i < src.size() else 0


## 내 기술 i번의 시련 강화 단(시련이 아니면 0).
func level_of(i: int) -> int:
	return gauntlet.level_of(i) if gauntlet != null else 0


## 기술의 세기 점수(재사용 대기·시전 시간의 바탕): 대본 기술은 세기 시험, 예전 기술은 효과 낱말 무게.
static func skill_score(sk: SwordData.Skill) -> float:
	if sk.legacy():
		return Balance.effect_score(sk.effects, TABLE)
	return float(sk.probe.get("score", 0.0))


## 바로 이기는 기술인가(효과 낱말 win_now, 또는 세기 시험에서 바로 이김).
static func wins_now(sk: SwordData.Skill) -> bool:
	if sk.legacy():
		for e: Dictionary in sk.effects:
			if String(e["w"]) == "win_now":
				return true
		return false
	return bool(sk.probe.get("win", false))


## 시전 시간(초): 바로 이기는 기술은 WIN_CAST_SEC, 아니면 세기만큼 길어진다.
static func cast_sec(sk: SwordData.Skill) -> float:
	if wins_now(sk):
		return WIN_CAST_SEC
	return float(PLAYER_CAST) / TICK_HZ + maxf(0.0, skill_score(sk) - CAST_FREE_SCORE) * CAST_PER_SCORE


## 기술 재사용 대기(초): 센 기술일수록 길다. 시련 2단 강화면 -30%.
func cooldown_sec(f: Fighter, i: int) -> float:
	var sk: SwordData.Skill = f.sword.skills[i]
	var base: float
	if sk.effects.is_empty():
		base = 3.0 + float(sk.probe.get("score", 0.0)) * 0.45
	else:
		base = 3.0 + Balance.effect_score(_effects_of(f, i), TABLE) * 0.45
	return base * (Gauntlet.cool_mul(level_of(i)) if f == me else 1.0)


func _can_skill(f: Fighter, i: int) -> bool:
	return not (over or i < 0 or i >= f.sword.skills.size() or not f.can_attack() or f.cd[i] > 0)


## 화면 단추용.
func can_use(i: int) -> bool:
	return _can_skill(me, i)


func cooldown_left(i: int) -> float:
	return float(me.cd[i]) / TICK_HZ


## 판 길이(결투장이면 1280).
func arena_w() -> float:
	return layout.length if layout != null else ARENA_W


## 화면 단추용: 지금 회복약을 마실 수 있나.
func can_drink() -> bool:
	return not over and save.potions > 0 and potions_used < Tower.POTIONS_PER_RUN and me.on_ground() \
		and not me.locked() and not me.busy() and me.hp < me.max_hp


func step(input: Dictionary) -> Array[Dictionary]:
	if over:
		return []
	_events = []
	tick += 1
	if defense != null:
		defense.handle(self, input)
	# 시간 흐름(대본의 time·턴제): 한 틱에 0~2걸음. 보통은 1걸음이라 예전과 똑같이 돈다.
	var n_me: int = _substeps(me)
	var n_foe: int = _substeps(foe)
	me.frozen = n_me == 0
	foe.frozen = n_foe == 0
	# 느린 시간이라 이 틱에 내가 한 걸음도 못 가면, 한 번 누른 입력(베기·기술 …)은 다음 걸음까지 들고 있는다
	if n_me == 0:
		for key: String in input:
			if key != "move" and key != "face":
				_held_in[key] = input[key]
		input = {}
	elif not _held_in.is_empty():
		var merged: Dictionary = _held_in.duplicate()
		merged.merge(input, true)
		input = merged
		_held_in = {}
	for k: int in maxi(n_me, n_foe):
		var sm: bool = k < n_me
		var sf: bool = k < n_foe
		if sm:
			_timers(me)
		if sf:
			_timers(foe)
		var foe_in: Dictionary = ai.think(self, rng) if foe_awake and sf else {}
		if sm:
			_control(me, _flip_input(me, input if k == 0 else _held(input)))
		if foe_awake and sf:
			_control(foe, _flip_input(foe, foe_in))
		if sm:
			_physics(me)
		if foe_awake and sf:
			_physics(foe)
		if k == 0:
			_mobs_step()
			_arrows_step()
		_separate()
		if sm:
			_resolve(me, foe)
		if foe_awake and sf:
			_resolve(foe, me)
	scripts.tick(self)
	_arena_tick()
	scripts.turn_tick(self)
	_pickups()
	_gate()
	_waves_step()
	_check_end()
	history.append_array(_events)
	return _events


## 이번 틱에 몇 걸음 가나: 내 시간 배수 × 판 시간 × (턴제면 내 차례만).
func _substeps(f: Fighter) -> int:
	var tf: float = f.mul("time") * scripts.world_time()
	var owner: Fighter = scripts.turn_owner()
	if owner != null and owner != f:
		tf = 0.0
	if tf == 1.0 and f.time_acc == 0.0:
		return 1
	f.time_acc += tf
	var n: int = mini(2, int(f.time_acc))
	f.time_acc -= n
	return n


## 한 틱에 두 걸음 가면 두 번째 걸음에는 한 번 누르는 입력(베기·뛰기 …)을 빼고 이어서 누르는 것만.
static func _held(input: Dictionary) -> Dictionary:
	return {"move": input.get("move", 0.0)}


func _flip_input(f: Fighter, inp: Dictionary) -> Dictionary:
	if not scripts.flipped(self, f) or not inp.has("move"):
		return inp
	var out: Dictionary = inp.duplicate()
	out["move"] = -float(inp["move"])
	return out


## 적이 나를 볼 수 있나(대본의 visible·어둠).
func foe_sees_me() -> bool:
	if not me.visible():
		return false
	return scripts.dark_by() != me or absf(me.x - foe.x) < 80.0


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
	f.no_move_t = maxi(0, f.no_move_t - 1)
	if f.dashing():
		f.dash_t -= 1
		if f.dash_t <= 0:
			f.dash_x = NAN
	f.shield_t = maxi(0, f.shield_t - 1)
	for k: int in f.cd.size():
		f.cd[k] = maxi(0, f.cd[k] - 1)
	match f.state:
		"roll":
			if f.state_t >= Fighter.ROLL_TICKS:
				f.set_state("idle")
		"slash":
			if f.state_t >= int(f.slash_spec()["ticks"]):
				f.set_state("idle")
		"cast":
			if f.state_t >= Fighter.CAST_RECOVER:
				f.set_state("idle")
		"hurt":
			if f.state_t >= Fighter.HURT_TICKS:
				f.set_state("idle")
		"drink":
			if f.state_t >= DRINK_TICKS:
				var before: int = f.hp
				f.hp = mini(f.max_hp, f.hp + Tower.POTION_HEAL)
				f.set_state("idle")
				_ev(f, "drink_done", {"heal": f.hp - before, "hp": f.hp})


func _control(f: Fighter, inp: Dictionary) -> void:
	if not f.alive():
		return
	var move: float = clampf(float(inp.get("move", 0.0)), -1.0, 1.0)
	if f.dashing() and not f.locked():
		return
	if f.no_move_t > 0:
		move = 0.0
		inp = inp.duplicate()
		inp.erase("jump")
		inp.erase("roll")
	var walk: float = Fighter.WALK * f.mul("speed")
	if f.locked():
		if f.state != "hurt":
			f.vx = 0.0
			if f.state in ["walk", "windup", "slash", "roll"]:
				f.skill = -1
				f.set_state("idle")
		return
	# 콤보: 베는 중에 다시 누르면 기억해 두었다가, 이어지는 틱이 되면 다음 타
	if f.state == "slash":
		f.slash_buf = Fighter.SLASH_BUFFER if inp.get("slash", false) else maxi(0, f.slash_buf - 1)
		var sp: Dictionary = f.slash_spec()
		if f.slash_buf > 0 and f.next_slash() != "" and f.state_t >= int(sp["chain"]) and f.no_attack_t <= 0 and f.on_ground():
			if inp.has("face"):
				f.face = 1 if int(inp["face"]) >= 0 else -1
			elif move != 0.0:
				f.face = 1 if move > 0.0 else -1
			f.start_slash(f.next_slash())
			f.vx = 0.0
			_ev(f, "slash", {"style": f.slash_kind})
			return
	if f.busy():
		if f.state == "roll":
			f.vx = f.face * Fighter.ROLL_SPEED * f.mul("speed")
		elif f.state == "slash" and f.on_ground() and f.state_t >= 2 and f.state_t <= int(f.slash_spec()["to"]):
			f.vx = f.face * float(f.slash_spec()["lunge"]) * f.mul("speed")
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
		f.vx = f.face * Fighter.ROLL_SPEED * f.mul("speed")
		_ev(f, "roll")
		return
	if f == me and inp.get("potion", false) and can_drink():
		save.potions -= 1
		potions_used += 1
		f.set_state("drink")
		f.vx = 0.0
		_ev(f, "drink", {"left": save.potions})
		return
	var sk: int = int(inp.get("skill", -1))
	if sk >= 0:
		if _can_skill(f, sk):
			f.skill = sk
			# 적은 적어도 TELEGRAPH만큼 예고한다(센 기술은 시전 시간만큼 더 길게)
			var ct: int = secs(cast_sec(f.sword.skills[sk]))
			f.windup_ticks = ct if f == me else maxi(TELEGRAPH, ct)
			f.set_state("windup")
			if f.on_ground():
				f.vx = 0.0
			_ev(f, "telegraph" if f != me else "cast", {"skill": sk, "name": f.sword.skills[sk].name})
			return
		if f.no_attack_t > 0:
			_ev(f, "no_attack")
	if inp.get("slash", false):
		if f.can_attack():
			f.start_slash("down" if f.on_ground() else "air")
			if f.on_ground():
				f.vx = 0.0
			_ev(f, "slash", {"style": f.slash_kind})
			return
		if f.no_attack_t > 0:
			_ev(f, "no_attack")
	if f.on_ground():
		f.vx = move * walk
		if inp.get("jump", false):
			f.vy = Fighter.JUMP_V
			f.y -= 0.01
			f.grounded = false
			f.set_state("jump")
			_ev(f, "jump")
		elif move != 0.0:
			f.set_state("walk")
		else:
			f.set_state("idle")
	else:
		f.vx = move * walk


func _physics(f: Fighter) -> void:
	if f.state == "hurt":
		f.vx *= 0.85
	var dx: float = f.vx
	if f.dashing():
		dx = clampf(f.dash_x - f.x, -f.dash_speed, f.dash_speed)
		if absf(f.dash_x - f.x) <= f.dash_speed:
			f.dash_x = NAN
	f.x = clampf(f.x + dx + f.push_vx, left_wall, right_wall)
	if f.push_vx != 0.0:
		f.push_vx *= 0.88
		if absf(f.push_vx) < 0.05:
			f.push_vx = 0.0
	var g: float = Fighter.GRAVITY * f.mul("gravity") * scripts.world_gravity()
	if f.grounded and g < 0.0:
		f.grounded = false   # 무게가 뒤집히면 떠오른다
	if f.grounded and layout != null:
		if is_nan(layout.support_at(f.x, f.y)):
			f.grounded = false   # 발판 끝이나 구덩이로 걸어 나감
		elif layout.walkable(f.x - 12.0, f.y) and layout.walkable(f.x + 12.0, f.y):
			f.safe_x = f.x
			f.safe_y = f.y
	if not f.grounded:
		var prev: float = f.y
		f.vy += g
		f.y += f.vy
		if f.y < -ScriptRunner.CEIL:
			f.y = -ScriptRunner.CEIL
			f.vy = 0.0
		if f.vy >= 0.0 and g >= 0.0:
			var land: float = NAN
			if layout != null:
				var p: Dictionary = layout.platform_at(f.x, prev, f.y)
				if not p.is_empty():
					land = p["y"]
			if is_nan(land) and prev <= 0.0 and f.y >= 0.0 and (layout == null or layout.solid_floor(f.x)):
				land = 0.0
			if not is_nan(land):
				f.y = land
				f.vy = 0.0
				f.grounded = true
				if f.state == "jump":
					f.set_state("idle")
		if layout != null and f.y > FALL_LIMIT:
			_fall(f)


## 구덩이에 빠짐: 체력을 잃고 마지막으로 밟은 단단한 자리로.
func _fall(f: Fighter) -> void:
	f.hp = maxi(0, f.hp - FALL_DMG)
	f.x = f.safe_x
	f.y = f.safe_y
	f.vx = 0.0
	f.vy = 0.0
	f.grounded = true
	f.skill = -1
	f.iframe_t = FALL_IFRAMES
	f.set_state("idle")
	_ev(f, "fall", {"dmg": FALL_DMG, "hp": f.hp})


## 두 몸이 겹치지 않게 민다(구르는 중이면 지나갈 수 있다).
func _separate() -> void:
	if not foe_awake or not me.alive() or not foe.alive() or me.state == "roll" or foe.state == "roll":
		return
	var dx: float = foe.x - me.x
	var need: float = Fighter.BODY_HALF * 2.0
	if absf(dx) >= need or absf(foe.y - me.y) > 30.0:
		return
	var sgn: float = 1.0 if dx >= 0.0 else -1.0
	var push: float = (need - absf(dx)) / 2.0
	me.x = clampf(me.x - sgn * push, left_wall, right_wall)
	foe.x = clampf(foe.x + sgn * push, left_wall, right_wall)


func _in_reach(a: Fighter, b: Fighter, r: float, h: float = 36.0) -> bool:
	var dx: float = (b.x - a.x) * a.face
	return dx >= -Fighter.BODY_HALF and dx <= r + Fighter.BODY_HALF and absf(b.y - a.y) < h


## 회전 베기: 앞뒤 어느 쪽이든 닿으면.
func _in_reach_both(a: Fighter, b: Fighter, r: float, h: float) -> bool:
	return absf(b.x - a.x) <= r + Fighter.BODY_HALF and absf(b.y - a.y) < h


func _resolve(a: Fighter, b: Fighter) -> void:
	if not a.alive():
		return
	var sp: Dictionary = a.slash_spec()
	if a.state == "slash" and not a.slash_hit and a.state_t >= int(sp["from"]) and a.state_t <= int(sp["to"]):
		var r: float = a.reach() + float(sp["reach"])
		var h: float = float(sp["h"])
		var dmg: int = int(sp["dmg"]) + Growth.dmg_bonus(a.sword, a.slash_kind)
		var both: bool = bool(sp.get("both", false))
		if a == me:
			for m: Mob in mobs:
				if m.alive() and m.iframe_t == 0 and _mob_in_reach(a, m, r + 6.0, 40.0, both):
					_hurt_mob(m, dmg, (1 if m.x >= a.x else -1) if both else a.face, "slash")
		if (b != foe or foe_awake) and (_in_reach_both(a, b, r, h) if both else _in_reach(a, b, r, h)):
			a.slash_hit = true
			var res: String = "hit"
			if not b.alive():
				res = "miss"
			elif b.invulnerable():
				res = "dodge"
			elif b.shield_t > 0:
				res = "block"
			if res != "hit":
				_ev(b, res, {"by": "slash"})
			else:
				var dir: int = a.face if not both else (1 if b.x >= a.x else -1)
				_hurt_dir(dir, b, dmg, "slash", float(sp["knock"]), Fighter.SLASH_HURT_IFRAMES)
				_events.back()["style"] = a.slash_kind
		scripts.slash_objects(self, a)
	if a.state == "windup" and a.state_t >= a.windup_ticks:
		_fire_skill(a, b)
		a.set_state("cast")


## 맞히기: 구르기 무적이면 피함, 막기 중이면 막힘, 아니면 체력이 줄고 비틀거린다(기술 예고도 끊긴다).
func _target_result(a: Fighter, b: Fighter, r: float, h: float) -> String:
	if not b.alive() or (b == foe and not foe_awake) or not _in_reach(a, b, r, h):
		return "miss"
	if b.invulnerable():
		return "dodge"
	if b.shield_t > 0:
		return "block"
	return "hit"


func _hurt(a: Fighter, b: Fighter, dmg: int, by: String) -> void:
	_hurt_dir(a.face, b, dmg, by)


func _hurt_dir(dir: int, b: Fighter, dmg: int, by: String, knock: float = 2.6, iframes: int = Fighter.HURT_IFRAMES) -> void:
	b.hp = maxi(0, b.hp - dmg)
	b.iframe_t = iframes
	if b.state == "windup":
		_ev(b, "interrupt", {"skill": b.skill})
		# 끊긴 기술도 재사용 대기는 돈다(바로 다시 모으지 못한다)
		if b.skill >= 0 and b.skill < b.cd.size():
			b.cd[b.skill] = secs(cooldown_sec(b, b.skill))
	b.skill = -1
	b.set_state("hurt")
	b.vx = dir * knock
	_ev(b, "hurt", {"dmg": dmg, "by": by, "hp": b.hp})


func _fire_skill(a: Fighter, b: Fighter) -> void:
	var i: int = a.skill
	a.skill = -1
	if i < 0:
		return
	var sk: SwordData.Skill = a.sword.skills[i]
	# 예전 검(효과 낱말)은 같은 일을 하는 대본으로 바꿔 돈다. 새 검은 AI가 쓴 대본.
	var legacy: bool = sk.legacy()
	var eff: Array[Dictionary] = _effects_of(a, i) if legacy else ([] as Array[Dictionary])
	# 금 간 예전 기술은 줄어든 효과로 대본을 만든다
	var run_steps: Array = SkillScript.from_effects(eff) if legacy else sk.run_steps()
	if a == me:
		# 시련 1단 강화: 위력 +30%(범위 한도는 그대로)
		run_steps = Gauntlet.scale_steps(run_steps, Gauntlet.power_mul(level_of(i)))
	var crack: int = crack_of(i) if a == me and not legacy else 0
	var at: int = _events.size()
	scripts.start(self, a, run_steps, crack)
	var res: String = scripts.first_result(self, a)
	var ev: Dictionary = {"t": tick, "who": "me" if a == me else "foe", "kind": "skill",
		"skill": i, "name": sk.name, "text": sk.text, "effects": eff, "result": res}
	a.cd[i] = secs(cooldown_sec(a, i))
	# 대가 3개 중 하나를 랜덤으로 붙인다.
	var k: int = rng.randi_range(0, sk.costs.size() - 1)
	ev["cost_index"] = k
	ev["cost"] = sk.costs[k]
	ev["cost_name"] = sk.cost_names[k] if k < sk.cost_names.size() else ""
	# 내 기술은 닿는 졸개 모두에게도(길·졸개를 켰을 때, 예전 효과 낱말만)
	var targeted: bool = false
	for e: Dictionary in eff:
		if String(e["w"]) in ["enemy_hp", "enemy_skip", "win_now"]:
			targeted = true
	if a == me and targeted:
		var hit_mobs: int = 0
		for m: Mob in mobs:
			if not m.alive() or not _mob_in_reach(a, m, SKILL_RANGE, SKILL_HEIGHT):
				continue
			hit_mobs += 1
			var mdmg: int = 0
			for e: Dictionary in eff:
				match String(e["w"]):
					"enemy_hp":
						mdmg += int(e["n"])
					"win_now":
						mdmg += m.hp
					"enemy_skip":
						m.stun_t = maxi(m.stun_t, secs(RuleWords.seconds("enemy_skip", int(e["n"]))))
			if mdmg > 0:
				_hurt_mob(m, mdmg, a.face, "skill")
		ev["mob_hits"] = hit_mobs
	_events.insert(at, ev)
	for c: Dictionary in sk.costs[k]:
		_apply_cost(a, i, c)


func _apply_cost(f: Fighter, i: int, c: Dictionary) -> void:
	var n: int = int(c["n"])
	var w: String = c["w"]
	# 시련 3단 강화: 대가 시간 -40%
	var tm: float = Gauntlet.cost_mul(level_of(i)) if f == me else 1.0
	match w:
		"no_attack":
			f.no_attack_t = mini(f.no_attack_t + secs(RuleWords.seconds(w, n) * tm), secs(MAX_NO_ATTACK_SEC))
		"no_move":
			f.no_move_t = mini(f.no_move_t + secs(RuleWords.seconds(w, n) * tm), secs(MAX_NO_ATTACK_SEC))
		"stun":
			f.stun_t = mini(f.stun_t + secs(RuleWords.seconds(w, n) * tm), secs(MAX_STUN_SEC))
		"self_hp":
			f.hp = maxi(0, f.hp - n)
		# 판 밖 대가는 내 검만 저장한다(적은 다른 플레이어의 검 그림자).
		"next_fight_stun":
			if f == me and gauntlet != null:
				gauntlet.add_stun_sec(RuleWords.seconds(w, n) * tm)
			elif f == me:
				save.add_next_fight_stun(n)
		"sword_crack":
			if f == me and gauntlet != null:
				gauntlet.add_crack(i)
			elif f == me:
				save.add_crack(i)


func _mob_body_y(m: Mob) -> float:
	if m.kind == "grunt":
		return m.y - 14.0
	return m.y - 22.0 if m.soldier() else m.y


func _mob_in_reach(a: Fighter, m: Mob, r: float, h: float, both: bool = false) -> bool:
	var dx: float = (m.x - a.x) * a.face
	if both:
		dx = absf(dx)
	return dx >= -Fighter.BODY_HALF - 4.0 and dx <= r + Fighter.BODY_HALF and absf(_mob_body_y(m) - (a.y - 22.0)) < h


func _mev(m: Mob, kind: String, extra: Dictionary = {}) -> void:
	var e: Dictionary = {"t": tick, "who": "mob", "id": m.id, "kind": kind}
	e.merge(extra)
	_events.append(e)


## 졸개가 맞는다. 방패병이 앞에서 막으면 false(by "blast" = 폭발은 못 막는다).
func _hurt_mob(m: Mob, dmg: int, dir: int, by: String) -> bool:
	if by != "blast" and m.guards(dir):
		m.iframe_t = MOB_IFRAMES
		m.x = clampf(m.x + dir * 3.0, left_wall, right_wall)
		_mev(m, "mob_guard", {"x": m.x, "y": _mob_body_y(m), "by": by})
		return false
	var armor: bool = bool(m.spec().get("armor", false))
	if m.state == "windup" and not armor:
		_mev(m, "interrupt")
	m.hp = maxi(0, m.hp - dmg)
	m.iframe_t = MOB_IFRAMES
	m.vx = 0.0 if armor else dir * 2.5
	if m.alive():
		# 거인: 맞아도 하던 것을 이어 한다
		if not armor:
			m.set_state("hurt")
		_mev(m, "hurt", {"dmg": dmg, "by": by, "armor": armor})
		return true
	m.set_state("dead")
	var tr: String = Biome.trait_of(biome)
	if tr == "revive" and m.soldier() and not m.revived:
		# 뼈: 처음 쓰러지면 동전 없이 누웠다가 다시 일어난다
		m.revived = true
		m.revive_t = Biome.REVIVE_TICKS
		_mev(m, "mob_down", {"x": m.x, "y": _mob_body_y(m)})
		return true
	if tr == "burst" and m.soldier():
		m.fuse_t = Biome.FUSE_TICKS
		_mev(m, "mob_fuse", {"x": m.x, "y": _mob_body_y(m)})
	var c: int = int(Mob.COINS.get(m.kind, 1))
	coins += c
	_mev(m, "mob_dead", {"coins": c, "x": m.x, "y": _mob_body_y(m)})
	return true


func _mobs_step() -> void:
	for m: Mob in mobs:
		if not m.alive():
			m.state_t += 1
			_mob_after_death(m)
			continue
		m.wall_l = left_wall
		m.wall_r = right_wall
		m.think(me, layout, rng)
		if m.soldier():
			m.x = clampf(m.x, left_wall, right_wall)
		if m.fire:
			m.fire = false
			if m.spec().has("heal"):
				_mob_heal(m)
			else:
				_shoot(m)
		if m.striking() and m.spec().has("blast"):
			_mob_blast(m)
			continue
		if defense != null and m.at_goal and m.striking():
			# 성문 지키기: 나 대신 성문·벽을 친다
			m.hit_done = true
			defense.hit_block(self, m.goal_slot, int(m.spec()["dmg"]))
			continue
		if not m.striking() or not me.alive():
			continue
		var touch: bool
		var knock: float = 2.6
		var dmg: int = Mob.DMG
		if m.soldier():
			var sp: Dictionary = m.spec()
			var sdx: float = (me.x - m.x) * m.face
			touch = sdx >= -Fighter.BODY_HALF and sdx <= float(sp["reach"]) + Fighter.BODY_HALF and absf(me.y - m.y) < 40.0
			knock = float(sp["knock"])
			dmg = int(sp["dmg"])
		elif m.kind == "grunt":
			var dx: float = (me.x - m.x) * m.face
			touch = dx >= -Fighter.BODY_HALF and dx <= Mob.GRUNT_REACH + Fighter.BODY_HALF and absf(me.y - m.y) < 36.0
		else:
			touch = Vector2(me.x - m.x, (me.y - 22.0) - m.y).length() < 22.0
		if not touch:
			continue
		m.hit_done = true
		if me.invulnerable():
			_ev(me, "dodge", {"by": "mob"})
		elif me.shield_t > 0:
			_ev(me, "block", {"by": "mob"})
		else:
			_hurt_dir(m.face, me, dmg, "mob", knock)
			_chill()


	_spread_soldiers()


## 주술사: 둘레(aura) 졸개의 체력을 heal만큼 채운다(끝까지만). 자기는 빼고.
func _mob_heal(m: Mob) -> void:
	var sp: Dictionary = m.spec()
	var n: int = 0
	for o: Mob in mobs:
		if o == m or not o.alive() or not o.soldier() or absf(o.x - m.x) > float(sp["aura"]) or o.hp >= o.max_hp:
			continue
		o.hp = mini(o.max_hp, o.hp + int(sp["heal"]))
		n += 1
	_mev(m, "mob_heal", {"x": m.x, "y": _mob_body_y(m), "r": float(sp["aura"]), "n": n})


## 폭탄병: 둘레(blast) 모두 — 나·성문·벽 — 에 dmg를 주고 사라진다(동전 없음).
func _mob_blast(m: Mob) -> void:
	var sp: Dictionary = m.spec()
	var r: float = float(sp["blast"])
	var by: float = _mob_body_y(m)
	m.hit_done = true
	_mev(m, "mob_burst", {"x": m.x, "y": by, "r": r, "bomb": true})
	if defense != null and m.at_goal:
		defense.hit_block(self, m.goal_slot, int(sp["dmg"]))
	if me.alive() and Vector2(me.x - m.x, (me.y - 22.0) - by).length() <= r:
		if me.invulnerable():
			_ev(me, "dodge", {"by": "burst"})
		elif me.shield_t > 0:
			_ev(me, "block", {"by": "burst"})
		else:
			_hurt_dir(1 if me.x >= m.x else -1, me, int(sp["dmg"]), "burst", float(sp["knock"]))
	m.hp = 0
	m.set_state("dead")
	_mev(m, "mob_gone", {"x": m.x, "y": by})


## 졸개끼리 한 자리에 겹치지 않게 조금씩 민다.
func _spread_soldiers() -> void:
	for i: int in mobs.size():
		var a: Mob = mobs[i]
		if not a.alive() or not a.soldier():
			continue
		for j: int in range(i + 1, mobs.size()):
			var b: Mob = mobs[j]
			if not b.alive() or not b.soldier():
				continue
			var d: float = b.x - a.x
			if absf(d) < 18.0:
				var push: float = (18.0 - absf(d)) * 0.25 * (1.0 if d >= 0.0 else -1.0)
				a.x = clampf(a.x - push, left_wall, right_wall)
				b.x = clampf(b.x + push, left_wall, right_wall)


## 궁수가 화살을 놓는다: 가슴 높이로 곧게 날아간다.
func _shoot(m: Mob) -> void:
	_arrow_id += 1
	var a: Dictionary = {"id": _arrow_id, "x": m.x + m.face * 14.0, "y": m.y - 30.0, "vx": m.face * Mob.ARROW_SPEED, "dmg": int(m.spec()["dmg"]), "t": 0}
	arrows.append(a)
	_mev(m, "shoot", {"arrow": _arrow_id, "x": a["x"], "y": a["y"], "vx": a["vx"]})


## 쓰러진 졸개의 바이옴 버릇: 터지기(burst)·다시 일어나기(revive).
func _mob_after_death(m: Mob) -> void:
	if m.fuse_t > 0:
		m.fuse_t -= 1
		if m.fuse_t == 0:
			m.fuse_t = -1
			_burst(m)
	if m.revive_t > 0:
		m.revive_t -= 1
		if m.revive_t == 0:
			m.revive_t = -1
			m.hp = Biome.REVIVE_HP
			m.hit_done = false
			m.iframe_t = MOB_IFRAMES
			m.set_state("idle")
			_mev(m, "mob_revive", {"x": m.x, "y": _mob_body_y(m)})


## 불: 쓰러진 졸개가 터진다. 가까우면 맞는다(구르기 무적·막기는 통한다).
func _burst(m: Mob) -> void:
	var by: float = _mob_body_y(m)
	_mev(m, "mob_burst", {"x": m.x, "y": by, "r": Biome.BURST_R})
	if not me.alive() or Vector2(me.x - m.x, (me.y - 22.0) - by).length() > Biome.BURST_R:
		return
	if me.invulnerable():
		_ev(me, "dodge", {"by": "burst"})
	elif me.shield_t > 0:
		_ev(me, "block", {"by": "burst"})
	else:
		_hurt_dir(1 if me.x >= m.x else -1, me, Biome.BURST_DMG, "burst", 3.0)


## 얼음: 졸개·화살에 맞으면 잠깐 느려진다.
func _chill() -> void:
	if Biome.trait_of(biome) != "chill" or not me.alive():
		return
	me.push_mod("speed", Biome.CHILL_MUL, tick + secs(Biome.CHILL_SEC))
	_ev(me, "chill", {"sec": Biome.CHILL_SEC})


## 화살: 베면 부러지고(베기 맞는 구간에 칼이 닿으면), 막기면 막히고, 구르기 무적이면 지나가고, 뛰면 넘는다.
func _arrows_step() -> void:
	var keep: Array[Dictionary] = []
	for a: Dictionary in arrows:
		a["x"] = float(a["x"]) + float(a["vx"])
		a["t"] = int(a["t"]) + 1
		var gone: String = ""
		if me.alive() and _cuts_arrow(a):
			gone = "cut"
			_ev(me, "arrow_cut", {"arrow": a["id"], "x": a["x"], "y": a["y"]})
		elif me.alive() and absf(float(a["x"]) - me.x) <= Fighter.BODY_HALF + 3.0 and float(a["y"]) < me.y and float(a["y"]) > me.y - Fighter.BODY_H:
			if me.invulnerable():
				pass   # 구르며 피함: 몸을 지나간다
			elif me.shield_t > 0:
				gone = "block"
				_ev(me, "block", {"by": "arrow", "arrow": a["id"]})
			else:
				gone = "hit"
				_hurt_dir(1 if float(a["vx"]) > 0.0 else -1, me, int(a["dmg"]), "arrow", ARROW_KNOCK)
				_events.back()["arrow"] = a["id"]
				_chill()
		if gone == "" and defense != null and defense.arrow_hits(self, a):
			gone = "wall"
			_ev(me, "arrow_gone", {"arrow": a["id"]})
		if gone == "" and (float(a["x"]) < left_wall - 60.0 or float(a["x"]) > right_wall + 60.0 or int(a["t"]) > ARROW_LIFE):
			gone = "out"
			_ev(me, "arrow_gone", {"arrow": a["id"]})
		if gone == "":
			keep.append(a)
	arrows = keep


func _cuts_arrow(a: Dictionary) -> bool:
	if me.state != "slash":
		return false
	var sp: Dictionary = me.slash_spec()
	if me.state_t < int(sp["from"]) - 1 or me.state_t > int(sp["to"]):
		return false
	var dx: float = (float(a["x"]) - me.x) * me.face
	if bool(sp.get("both", false)):
		dx = absf(dx)
	return dx >= -Fighter.BODY_HALF and dx <= me.reach() + float(sp["reach"]) + 6.0 and absf(float(a["y"]) - (me.y - 30.0)) < float(sp["h"])


## 다음 무리를 내보낸다: 내 앞(오른쪽) 화면 끝 즈음에서 걸어 들어오고, 둘째 무리부터는 하나가 등 뒤(왼쪽)에서.
func _next_wave() -> void:
	var kinds: Array = waves.pop_front()
	wave_no += 1
	for i: int in kinds.size():
		var behind: bool = wave_no >= 2 and i == kinds.size() - 1
		var x0: float = maxf(EDGE + 20.0, me.x - 260.0) if behind else minf(ARENA_W - 90.0 - i * 20.0, me.x + 280.0 + i * 55.0)
		var m: Mob = Mob.new(mobs.size(), String(kinds[i]), x0, 0.0)
		m.face = 1 if behind else -1
		mobs.append(m)
	_ev(me, "wave", {"no": wave_no, "total": wave_total, "n": kinds.size()})


## 무리가 다 쓰러지면 다음 무리, 없으면 보스가 깨어난다.
func _waves_step() -> void:
	if defense != null:
		defense.step(self)
		return
	if endless:
		_endless_step()
		return
	if foe_awake or over or wave_total == 0:
		return
	for m: Mob in mobs:
		if (m.alive() or m.pending()) and m.soldier():
			return
	if not waves.is_empty():
		_next_wave()
		return
	foe_awake = true
	_ev(foe, "boss", {"name": foe.sword.name})
	_arena_begin()


## 판 규칙을 켠다: 늘 가는 것은 판 끝까지, 때때로 켜지는 것은 off의 절반 뒤 처음.
func _arena_begin() -> void:
	if arena == "":
		return
	var a: Dictionary = ArenaRule.info(arena)
	_ev(foe, "arena", {"id": arena, "name": a["name"], "note": a["note"]})
	if a.has("on"):
		_arena_next = tick + secs(float(a["off"]) * 0.5)
	else:
		scripts.set_arena(self, a, -1.0)


func _arena_tick() -> void:
	if _arena_next < 0 or tick < _arena_next or not foe_awake:
		return
	var a: Dictionary = ArenaRule.info(arena)
	_arena_next = tick + secs(float(a["on"]) + float(a["off"]))
	scripts.set_arena(self, a, float(a["on"]))


## 끝없는 무리: 지금 무리(졸개들 또는 보스)가 다 쓰러지면 세고, 쉬었다가 다음 무리(갈수록 세짐).
func _endless_step() -> void:
	if over:
		return
	if _wave_open:
		if foe_awake:
			if foe.alive():
				return
			foe_awake = false
			foe.set_state("dead")
			foe.vx = 0.0
			bosses_beaten += 1
			_ev(foe, "boss_down", {"name": foe.sword.name, "no": wave_no})
		else:
			for m: Mob in mobs:
				if (m.alive() or m.pending()) and m.soldier():
					return
		_wave_open = false
		waves_cleared += 1
		_ev(me, "wave_clear", {"cleared": waves_cleared})
		_rest_t = Endless.REST
		return
	if _rest_t > 0:
		_rest_t -= 1
		return
	var n: int = wave_no + 1
	_wave_open = true
	if Endless.is_boss(n):
		# 보스: 더 세져서 화면 밖에서 다시 걸어 들어온다
		wave_no = n
		var k: int = bosses_beaten
		foe.max_hp = Endless.boss_hp(k)
		foe.hp = foe.max_hp
		ai.level = Endless.boss_level(k)
		foe.stun_t = 0
		foe.vx = 0.0
		foe.set_state("idle")
		foe.x = BOSS_WAIT_X
		foe_awake = true
		_ev(foe, "boss", {"name": foe.sword.name, "no": n})
		return
	var from: int = mobs.size()
	waves.append(Endless.wave(n, rng))
	_next_wave()
	for i: int in range(from, mobs.size()):
		mobs[i].add_hp(Endless.mob_hp_bonus(n))


## 남은 졸개 수(화면용).
func soldiers_left() -> int:
	var n: int = 0
	for m: Mob in mobs:
		if (m.alive() or m.revive_t > 0) and m.soldier():
			n += 1
	return n


func _pickups() -> void:
	for p: Dictionary in pickups:
		if not p["taken"] and absf(float(p["x"]) - me.x) < 14.0 and absf(float(p["y"]) - (me.y - 16.0)) < 26.0:
			p["taken"] = true
			coins += 1
			_ev(me, "coin", {"id": p["id"], "x": p["x"], "y": p["y"]})


## 문을 지나면 닫히고(뒤로 못 감) 적 검객이 깨어난다.
func _gate() -> void:
	if layout == null or gate_closed or me.x < layout.gate_x + 40.0:
		return
	gate_closed = true
	foe_awake = true
	left_wall = layout.gate_x + EDGE
	_ev(me, "gate")


func _check_end() -> void:
	if over:
		return
	if defense != null:
		# 성문 지키기: 성문이 부서지거나, 다시 일어날 횟수를 다 쓰고 쓰러지면 끝
		if defense.gate_hp > 0 and not defense.fallen:
			return
		over = true
		won = false
		save.battles += 1
		_ev(me, "end", {"won": false, "waves": defense.cleared, "fallen": defense.fallen})
		return
	if me.alive() and (foe.alive() or endless):
		return
	over = true
	won = foe.hp <= 0 and me.alive() and not endless
	for f: Fighter in [me, foe]:
		if not f.alive():
			f.set_state("dead")
			f.vx = 0.0
	save.battles += 1
	if won:
		save.wins += 1
	_ev(me, "end", {"won": won, "waves": waves_cleared})


## 같은 시드 비교용: 한 판의 기록을 글로.
func log_text() -> String:
	var ms: Array = []
	for m: Mob in mobs:
		ms.append(m.to_dict())
	return JSON.stringify({"ev": history, "me": me.to_dict(), "foe": foe.to_dict(), "mobs": ms, "coins": coins, "tick": tick, "arrows": arrows, "def": defense.to_dict() if defense != null else {}})
