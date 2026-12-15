class_name Defense
extends RefCounted
## 성문 지키기(디펜스): 졸개 무리가 오른쪽에서 몰려와 왼쪽 성문을 친다. 나는 직접 싸우고,
## 정해진 자리(SLOTS)에 금화로 포탑·대포·서리탑·지뢰·벽·토템을 세운다(같은 자리를 다시 누르면 강화).
## 금화 = 처음 금화 + 졸개를 쓰러뜨려 얻은 동전 + 막은 무리 보상 - 쓴 것. 판 안에서만 쓴다.
## BOSS_EVERY번째 무리마다 보스 검객도 함께 온다. 성문이 부서지면 끝. 나는 쓰러져도 잠시 뒤 성문 앞에서 다시 일어나지만
## 횟수가 있고(REVIVES, 보스마다 +1), 다 쓰고 쓰러지면 끝. 나는 졸개가 나오는 곳(ME_MAX_X 오른쪽)에 못 간다.
## Battle이 고정 틱으로 부르고, 랜덤은 Battle의 시드 rng만 쓴다(무리 섞임).

const GATE_X: float = 70.0
const GATE_HALF: float = 26.0
const GATE_HP: int = 24
const START_ME: float = 300.0
const SLOTS: Array[float] = [200.0, 360.0, 520.0, 680.0, 840.0]
const START_GOLD: int = 35
const WAVE_GOLD: int = 8
const MAX_LV: int = 3
## 무리 사이 쉬는(세우는) 틱. "go"를 누르면 바로 다음 무리.
const BUILD_TICKS: int = 600
const SPAWN_GAP: int = 24
const MAX_PER_WAVE: int = 24
const BOSS_EVERY: int = 5
## 내가 이만큼 가까우면 졸개가 성문 대신 나를 친다.
const AGGRO: float = 150.0
## 쓰러지면 다시 일어나기까지(일어날 때마다 REVIVE_ADD씩 길어진다). 일어날 수 있는 횟수는 REVIVES,
## 보스를 쓰러뜨리면 하나 돌려받는다(REVIVES_MAX까지). 다 쓰고 쓰러지면 끝.
const REVIVE_TICKS: int = 420
const REVIVE_ADD: int = 180
const REVIVES: int = 2
const REVIVES_MAX: int = 3
## 나는 여기보다 오른쪽(졸개가 나오는 곳)으로 못 간다: 나오는 자리에서 베기만 해서 넘기지 못하게.
const ME_MAX_X: float = 960.0
const BOLT_SPEED: float = 7.0
const BOLT_LIFE: int = 100
const WALL_HALF: float = 14.0
## 판이 끝나면 저장에 주는 동전: 막은 무리·쓰러뜨린 보스마다.
const COINS_PER_WAVE: int = 4
const COINS_PER_BOSS: int = 10
## 세울 것. every 틱마다 쏨(range 안 가장 가까운 적), dmg 피해, splash 둘레 피해, stun 졸개 멈춤 틱,
## hp(벽: 졸개가 막혀 친다), heal(토템: 나·성문 회복), 지뢰는 밟으면 터지고 자리가 빈다.
const KINDS: Dictionary = {
	"turret": {"name": "포탑", "look": "불 포탑", "bolt": "불 구슬", "cost": 15, "every": 48, "range": 420.0, "dmg": 1},
	"cannon": {"name": "대포", "look": "바위 대포", "bolt": "바위 구슬", "cost": 30, "every": 120, "range": 520.0, "dmg": 3, "splash": 60.0},
	"frost": {"name": "서리탑", "look": "서리 마탑", "bolt": "서리 구슬", "cost": 25, "every": 80, "range": 380.0, "dmg": 1, "stun": 45},
	"mine": {"name": "지뢰", "look": "불 지뢰", "cost": 10, "dmg": 4, "splash": 70.0},
	"wall": {"name": "벽", "look": "바위 벽", "cost": 20, "hp": 14},
	"totem": {"name": "토템", "look": "꽃잎 토템", "cost": 25, "every": 240, "heal": 1, "range": 300.0},
}
const ORDER: Array[String] = ["turret", "cannon", "frost", "mine", "wall", "totem"]

var gate_hp: int = GATE_HP
var spent: int = 0
var cleared: int = 0
var bosses: int = 0
var wave_no: int = 0
## 자리마다 세운 것(없으면 빈 사전): {kind, lv, hp, next}
var towers: Array[Dictionary] = []
## 날아가는 탄 [{id, x, y, vx, vy, dmg, kind, mob(졸개 id, 보스면 -1), t}]
var bolts: Array[Dictionary] = []
var rest_t: int = BUILD_TICKS
var _open: bool = false
var _queue: Array = []
var _spawn_t: int = 0
var _bolt_id: int = 0
var _down_t: int = -1
## 남은 다시 일어나기 · 쓴 횟수 · 다 쓰고 쓰러짐(끝)
var revives: int = REVIVES
var revived: int = 0
var fallen: bool = false


func _init() -> void:
	for i: int in SLOTS.size():
		towers.append({})


static func info(kind: String) -> Dictionary:
	return KINDS.get(kind, {})


static func is_boss(n: int) -> bool:
	return n > 0 and n % BOSS_EVERY == 0


## n번째 무리(1부터)의 졸개 종류들. 3마리에서 시작해 한 무리마다 하나씩(최대 MAX_PER_WAVE). 궁수는 2번째부터.
## 무리가 갈수록 많아지고 섞이는 졸개가 늘어난다: 2 궁수 · 3 방패병 · 4 폭탄병 · 6 주술사 · 7 거인(맨 뒤), 12부터 거인 둘.
static func wave(n: int, rng: RandomNumberGenerator) -> Array[String]:
	n = maxi(1, n)
	var pool: Array[String] = ["spear", "twin"]
	for k: Array in [[2, "archer"], [3, "shield"], [4, "bomber"], [6, "shaman"]]:
		if n >= int(k[0]):
			pool.append(String(k[1]))
	var out: Array[String] = []
	for i: int in mini(2 + n + n / 2, MAX_PER_WAVE):
		out.append(pool[rng.randi_range(0, pool.size() - 1)])
	# 거인: 5번째부터 1, 9번째부터 2, 14번째부터 3
	var brutes: int = int(n >= 5) + int(n >= 9) + int(n >= 14)
	for j: int in brutes:
		out[out.size() - 1 - j] = "brute"
	return out


## n번째 무리 졸개에 더하는 체력(무리마다 +1, 10번째부터는 +2씩).
static func mob_hp_bonus(n: int) -> int:
	n = maxi(1, n)
	return n - 1 + maxi(0, n - 10)


## 세우기(lv 1) 또는 강화(lv+1) 값: 지금 단 × 처음 값.
static func cost_of(kind: String, lv: int) -> int:
	return int(info(kind).get("cost", 0)) * maxi(1, lv)


func gold(b: Battle) -> int:
	return START_GOLD + b.coins + WAVE_GOLD * cleared - spent


func resting() -> bool:
	return not _open


## 자리 i에 지금 누르면 드는 값(세우기면 kind, 강화면 그 자리의 것). 못 하면 -1.
func price(slot: int, kind: String) -> int:
	if slot < 0 or slot >= towers.size():
		return -1
	var t: Dictionary = towers[slot]
	if t.is_empty():
		return cost_of(kind, 1) if KINDS.has(kind) else -1
	if int(t["lv"]) >= MAX_LV or String(t["kind"]) == "mine":
		return -1
	return cost_of(String(t["kind"]), int(t["lv"]) + 1)


## 화면의 입력: {"build": [자리, 종류]}, {"up": 자리}, {"go": true}.
func handle(b: Battle, input: Dictionary) -> void:
	if input.has("build") and typeof(input["build"]) == TYPE_ARRAY and (input["build"] as Array).size() == 2:
		var bd: Array = input["build"]
		_build(b, int(bd[0]), String(bd[1]))
	if input.has("up"):
		_upgrade(b, int(input["up"]))
	if bool(input.get("go", false)) and not _open and rest_t > 0:
		rest_t = 0


func _build(b: Battle, slot: int, kind: String) -> void:
	if slot < 0 or slot >= towers.size() or not towers[slot].is_empty() or not KINDS.has(kind):
		return
	var c: int = cost_of(kind, 1)
	if gold(b) < c:
		b._ev(b.me, "tw_poor", {"slot": slot})
		return
	spent += c
	var t: Dictionary = {"kind": kind, "lv": 1, "next": b.tick + int(info(kind).get("every", 0)) / 2}
	if kind == "wall":
		t["hp"] = max_hp_of(t)
	towers[slot] = t
	b._ev(b.me, "tw_build", {"slot": slot, "kind": kind, "x": SLOTS[slot], "cost": c})


func _upgrade(b: Battle, slot: int) -> void:
	var c: int = price(slot, "")
	if c < 0 or towers[slot].is_empty():
		return
	if gold(b) < c:
		b._ev(b.me, "tw_poor", {"slot": slot})
		return
	spent += c
	var t: Dictionary = towers[slot]
	t["lv"] = int(t["lv"]) + 1
	if String(t["kind"]) == "wall":
		t["hp"] = max_hp_of(t)
	b._ev(b.me, "tw_up", {"slot": slot, "kind": t["kind"], "lv": t["lv"], "x": SLOTS[slot], "cost": c})


## 단에 따라: 피해 +(단-1), 쏘는 틈 -15%씩, 벽 체력 +8씩, 토템 회복 +1씩, 지뢰 피해 +2씩.
static func dmg_of(t: Dictionary) -> int:
	var k: String = t["kind"]
	var lv: int = int(t["lv"])
	if k == "mine":
		return int(info(k)["dmg"]) + 2 * (lv - 1)
	return int(info(k).get("dmg", 0)) + (lv - 1)


static func every_of(t: Dictionary) -> int:
	return maxi(10, roundi(float(info(String(t["kind"])).get("every", 60)) * (1.0 - 0.15 * (int(t["lv"]) - 1))))


static func max_hp_of(t: Dictionary) -> int:
	return int(info(String(t["kind"])).get("hp", 0)) + 8 * (int(t["lv"]) - 1)


# ---------- 졸개가 치는 것 ----------

## 졸개(x)가 왼쪽으로 가다 처음 막히는 것의 앞면 x와 그 자리(-1 = 성문).
func blocker(x: float) -> Array:
	var best: float = GATE_X + GATE_HALF
	var slot: int = -1
	for i: int in towers.size():
		var t: Dictionary = towers[i]
		if t.is_empty() or String(t["kind"]) != "wall":
			continue
		var front: float = SLOTS[i] + WALL_HALF
		if front <= x + 4.0 and front > best:
			best = front
			slot = i
	return [best, slot]


## 졸개 한 대(또는 화살)가 막는 것을 쳤다.
func hit_block(b: Battle, slot: int, dmg: int) -> void:
	if slot >= 0 and slot < towers.size() and String(towers[slot].get("kind", "")) != "wall":
		return   # 치려던 벽이 이미 부서졌다
	if slot >= 0 and slot < towers.size():
		var t: Dictionary = towers[slot]
		t["hp"] = int(t["hp"]) - dmg
		b._ev(b.me, "wall_hit", {"slot": slot, "dmg": dmg, "hp": t["hp"], "x": SLOTS[slot]})
		if int(t["hp"]) <= 0:
			towers[slot] = {}
			b._ev(b.me, "wall_break", {"slot": slot, "x": SLOTS[slot]})
		return
	gate_hp = maxi(0, gate_hp - dmg)
	b._ev(b.me, "gate_hit", {"dmg": dmg, "hp": gate_hp, "x": GATE_X})
	if gate_hp == 0:
		b._ev(b.me, "gate_break", {"x": GATE_X})


## 화살이 이번 틱에 막는 것을 지났으면 맞힌다(왼쪽으로 가는 것만).
func arrow_hits(b: Battle, a: Dictionary) -> bool:
	var vx: float = float(a["vx"])
	if vx >= 0.0:
		return false
	var x1: float = float(a["x"])
	var x0: float = x1 - vx
	var bl: Array = blocker(x0)
	if x1 <= float(bl[0]):
		hit_block(b, int(bl[1]), int(a["dmg"]))
		return true
	return false


# ---------- 한 틱 ----------

func step(b: Battle) -> void:
	if b.over:
		return
	_revive(b)
	if b.me.x > ME_MAX_X:
		b.me.x = ME_MAX_X
		b.me.vx = minf(b.me.vx, 0.0)
	for m: Mob in b.mobs:
		if m.alive() and m.soldier():
			var bl: Array = blocker(m.x)
			m.goal = float(bl[0])
			m.goal_slot = int(bl[1])
	_towers_step(b)
	_bolts_step(b)
	_waves(b)


## 지금 쓰러지면 다시 일어나기까지 틱.
func revive_ticks() -> int:
	return REVIVE_TICKS + REVIVE_ADD * revived


## 나는 쓰러지면 revive_ticks() 뒤 성문 앞에서 체력 절반으로 다시 일어난다(남은 횟수가 있으면). 없으면 끝.
func _revive(b: Battle) -> void:
	var me: Fighter = b.me
	if me.alive():
		_down_t = -1
		return
	if fallen:
		return
	if _down_t < 0:
		me.set_state("dead")
		me.vx = 0.0
		if revives <= 0:
			fallen = true
			b._ev(me, "down", {"sec": 0.0, "left": 0, "last": true})
			return
		revives -= 1
		_down_t = revive_ticks()
		revived += 1
		b._ev(me, "down", {"sec": float(_down_t) / Battle.TICK_HZ, "left": revives, "last": false})
		return
	_down_t -= 1
	if _down_t > 0:
		return
	_down_t = -1
	me.hp = maxi(1, me.max_hp / 2)
	me.x = GATE_X + GATE_HALF + 40.0
	me.y = 0.0
	me.vx = 0.0
	me.vy = 0.0
	me.stun_t = 0
	me.iframe_t = 90
	me.set_state("idle")
	b._ev(me, "revive", {"hp": me.hp})


func _waves(b: Battle) -> void:
	if _open:
		# 아직 나올 졸개
		if not _queue.is_empty():
			_spawn_t -= 1
			if _spawn_t <= 0:
				_spawn_t = SPAWN_GAP
				_spawn(b, String(_queue.pop_front()))
			return
		if b.foe_awake:
			if b.foe.alive():
				return
			b.foe_awake = false
			b.foe.set_state("dead")
			b.foe.vx = 0.0
			bosses += 1
			revives = mini(REVIVES_MAX, revives + 1)
			b._ev(b.foe, "boss_down", {"name": b.foe.sword.name, "no": wave_no, "revives": revives})
		for m: Mob in b.mobs:
			if (m.alive() or m.pending()) and m.soldier():
				return
		_open = false
		cleared += 1
		rest_t = BUILD_TICKS
		b._ev(b.me, "wave_clear", {"cleared": cleared, "gold": WAVE_GOLD})
		return
	if rest_t > 0:
		rest_t -= 1
		return
	wave_no += 1
	_open = true
	_queue = wave(wave_no, b.rng)
	_spawn_t = 0
	b._ev(b.me, "wave", {"no": wave_no, "total": 0, "n": _queue.size(), "boss": is_boss(wave_no)})
	if is_boss(wave_no):
		var k: int = bosses
		b.foe.max_hp = Endless.boss_hp(k)
		b.foe.hp = b.foe.max_hp
		b.ai.level = Endless.boss_level(k)
		b.foe.stun_t = 0
		b.foe.vx = 0.0
		b.foe.set_state("idle")
		b.foe.x = Battle.BOSS_WAIT_X
		b.foe_awake = true
		b._ev(b.foe, "boss", {"name": b.foe.sword.name, "no": wave_no})


func _spawn(b: Battle, kind: String) -> void:
	var m: Mob = Mob.new(b.mobs.size(), kind, b.right_wall - 10.0, 0.0)
	m.face = -1
	m.add_hp(mob_hp_bonus(wave_no))
	var bl: Array = blocker(m.x)
	m.goal = float(bl[0])
	m.goal_slot = int(bl[1])
	b.mobs.append(m)
	b._mev(m, "mob_in", {"x": m.x})


func _towers_step(b: Battle) -> void:
	for i: int in towers.size():
		var t: Dictionary = towers[i]
		if t.is_empty():
			continue
		var k: String = t["kind"]
		var x: float = SLOTS[i]
		match k:
			"mine":
				for m: Mob in b.mobs:
					if m.alive() and m.soldier() and absf(m.x - x) < 22.0:
						_boom(b, i, x)
						break
			"totem":
				if b.tick >= int(t["next"]):
					t["next"] = b.tick + every_of(t)
					var n: int = int(info(k)["heal"]) + int(t["lv"]) - 1
					var healed: bool = false
					if b.me.alive() and absf(b.me.x - x) <= float(info(k)["range"]) and b.me.hp < b.me.max_hp:
						b.me.hp = mini(b.me.max_hp, b.me.hp + n)
						b._ev(b.me, "heal", {"n": n, "by": "totem"})
						healed = true
					if gate_hp < GATE_HP:
						gate_hp = mini(GATE_HP, gate_hp + n)
						healed = true
					if healed:
						b._ev(b.me, "totem", {"slot": i, "x": x, "gate": gate_hp})
			"turret", "cannon", "frost":
				if b.tick >= int(t["next"]):
					var tgt: Array = _target(b, x, float(info(k)["range"]))
					if tgt.is_empty():
						continue
					t["next"] = b.tick + every_of(t)
					_fire(b, i, t, tgt)


## 사거리 안 가장 가까운 적: [x, y, 졸개 id 또는 -1(보스)].
func _target(b: Battle, x: float, rng_x: float) -> Array:
	var best: Array = []
	var bd: float = rng_x
	for m: Mob in b.mobs:
		if not m.alive() or not m.soldier():
			continue
		var d: float = absf(m.x - x)
		if d <= bd:
			bd = d
			best = [m.x, b._mob_body_y(m), m.id]
	if b.foe_awake and b.foe.alive():
		var d2: float = absf(b.foe.x - x)
		if d2 < bd:
			best = [b.foe.x, b.foe.y - 22.0, -1]
	return best


func _fire(b: Battle, slot: int, t: Dictionary, tgt: Array) -> void:
	_bolt_id += 1
	var from: Vector2 = Vector2(SLOTS[slot], -40.0)
	var v: Vector2 = (Vector2(float(tgt[0]), float(tgt[1])) - from).normalized() * BOLT_SPEED
	var bo: Dictionary = {"id": _bolt_id, "x": from.x, "y": from.y, "vx": v.x, "vy": v.y, "dmg": dmg_of(t), "kind": t["kind"], "lv": t["lv"], "mob": tgt[2], "t": 0}
	bolts.append(bo)
	b._ev(b.me, "tw_fire", {"slot": slot, "kind": t["kind"], "bolt": bo["id"], "x": from.x, "y": from.y})


func _bolts_step(b: Battle) -> void:
	var keep: Array[Dictionary] = []
	for bo: Dictionary in bolts:
		bo["t"] = int(bo["t"]) + 1
		var mid: int = int(bo["mob"])
		# 과녁이 살아 있으면 따라간다
		var aim: Vector2 = Vector2.INF
		if mid >= 0 and mid < b.mobs.size() and b.mobs[mid].alive():
			aim = Vector2(b.mobs[mid].x, b._mob_body_y(b.mobs[mid]))
		elif mid < 0 and b.foe_awake and b.foe.alive():
			aim = Vector2(b.foe.x, b.foe.y - 22.0)
		var p: Vector2 = Vector2(float(bo["x"]), float(bo["y"]))
		if aim != Vector2.INF:
			var v: Vector2 = (aim - p).normalized() * BOLT_SPEED
			bo["vx"] = v.x
			bo["vy"] = v.y
		p += Vector2(float(bo["vx"]), float(bo["vy"]))
		bo["x"] = p.x
		bo["y"] = p.y
		if aim != Vector2.INF and p.distance_to(aim) < 14.0:
			_bolt_hit(b, bo, p)
			continue
		if int(bo["t"]) > BOLT_LIFE or p.y > 20.0:
			b._ev(b.me, "bolt_gone", {"bolt": bo["id"]})
			continue
		keep.append(bo)
	bolts = keep


func _bolt_hit(b: Battle, bo: Dictionary, p: Vector2) -> void:
	var k: String = bo["kind"]
	var dmg: int = int(bo["dmg"])
	var r: float = float(info(k).get("splash", 0.0))
	b._ev(b.me, "bolt_hit", {"bolt": bo["id"], "kind": k, "x": p.x, "y": p.y, "r": r})
	var mid: int = int(bo["mob"])
	if r > 0.0:
		_splash(b, p, r, dmg, int(info(k).get("stun", 0)))
		return
	if mid >= 0:
		_hit_mob(b, b.mobs[mid], dmg, int(info(k).get("stun", 0)), p.x)
	else:
		_hit_boss(b, dmg)


func _hit_mob(b: Battle, m: Mob, dmg: int, stun: int, from_x: float, by: String = "tower") -> void:
	if not m.alive():
		return
	# 방패병이 앞에서 막으면 얼지도 않는다
	if not b._hurt_mob(m, dmg, 1 if m.x >= from_x else -1, by):
		return
	if stun > 0 and m.alive():
		m.stun_t = maxi(m.stun_t, stun)
		b._mev(m, "frozen", {"x": m.x})


## 보스에게는 체력만 깎는다(포탑이 기술을 끊지는 않는다).
func _hit_boss(b: Battle, dmg: int) -> void:
	var f: Fighter = b.foe
	if not f.alive() or f.invulnerable():
		return
	f.hp = maxi(0, f.hp - dmg)
	b._ev(f, "hurt", {"dmg": dmg, "by": "tower", "hp": f.hp})


func _splash(b: Battle, p: Vector2, r: float, dmg: int, stun: int) -> void:
	for m: Mob in b.mobs:
		if m.alive() and m.soldier() and Vector2(m.x - p.x, b._mob_body_y(m) - p.y).length() <= r + 10.0:
			_hit_mob(b, m, dmg, stun, p.x, "blast")
	if b.foe_awake and b.foe.alive() and Vector2(b.foe.x - p.x, b.foe.y - 22.0 - p.y).length() <= r + 10.0:
		_hit_boss(b, dmg)


func _boom(b: Battle, slot: int, x: float) -> void:
	var t: Dictionary = towers[slot]
	towers[slot] = {}
	var r: float = float(info("mine")["splash"])
	b._ev(b.me, "mine_boom", {"slot": slot, "x": x, "r": r})
	_splash(b, Vector2(x, -16.0), r, dmg_of(t), 0)


## 같은 시드 비교용.
func to_dict() -> Dictionary:
	return {"gate": gate_hp, "spent": spent, "cleared": cleared, "wave": wave_no, "towers": towers, "bolts": bolts.size(), "revives": revives}


## 판이 끝났을 때 저장에 넣는다. 돌려주는 것: {bonus, waves, best, new_best}(화면용).
static func finish(save: SaveState, waves: int, p_bosses: int) -> Dictionary:
	var bonus: int = COINS_PER_WAVE * waves + COINS_PER_BOSS * p_bosses
	save.coins += bonus
	var new_best: bool = waves > save.best_defense
	save.best_defense = maxi(save.best_defense, waves)
	return {"bonus": bonus, "waves": waves, "best": save.best_defense, "new_best": new_best}
