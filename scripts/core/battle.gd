class_name Battle
extends RefCounted
## 한 판의 규칙. 적 한 마리, 내 체력 5칸. 랜덤은 시드 있는 rng 하나만 쓴다(대가 고르기, 적 공격).
## 싸움 중에는 AI를 부르지 않는다.

const MAX_HP: int = 5
const MAX_STATUS: int = 5
const ENEMY_HP: int = 30
const ENEMY_NAME: String = "쥐 왕"
## 적 공격이 2칸일 확률.
const HEAVY_CHANCE: float = 0.2

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var sword: SwordData
var save: SaveState
var date: String

var me_hp: int = MAX_HP
var enemy_hp: int = ENEMY_HP
var enemy_max: int = ENEMY_HP
var shield: int = 0
var enemy_skip: int = 0
var no_attack: int = 0
var stun: int = 0
var turn: int = 0
var over: bool = false
var won: bool = false
var history: Array[Dictionary] = []


func _init(p_sword: SwordData, p_save: SaveState, p_seed: int, p_date: String, p_enemy_hp: int = ENEMY_HP) -> void:
	sword = p_sword
	save = p_save
	date = p_date
	rng.seed = p_seed
	enemy_hp = p_enemy_hp
	enemy_max = p_enemy_hp
	# 지난 판에서 이어진 대가
	stun = save.take_pending_stun()


## 금 때문에 줄어든 실제 효과.
func power(i: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var cr: int = save.crack[i]
	for e: Dictionary in sword.skills[i].effects:
		var w: String = e["w"]
		var n: int = int(e["n"])
		if w != "win_now" and cr > 0:
			if n > 0:
				n = maxi(0, n - cr)
			if n == 0:
				continue
		out.append({"w": w, "n": n})
	return out


func can_act() -> bool:
	return not over and stun == 0


func can_use(i: int) -> bool:
	return can_act() and i >= 0 and i < sword.skills.size() and save.can_use_skill(i, date)


func use_skill(i: int) -> Dictionary:
	if not can_use(i):
		return {}
	turn += 1
	var sk: SwordData.Skill = sword.skills[i]
	var ev: Dictionary = {"turn": turn, "kind": "skill", "skill": i, "effects": [], "blocked": false}
	save.note_use(i, date)
	var blocked: bool = no_attack > 0
	if blocked:
		no_attack -= 1
	for e: Dictionary in power(i):
		var n: int = int(e["n"])
		match String(e["w"]):
			"enemy_hp":
				if blocked:
					ev["blocked"] = true
				else:
					enemy_hp = maxi(0, enemy_hp - n)
			"self_hp":
				me_hp = clampi(me_hp + n, 0, MAX_HP)
			"shield":
				shield = mini(shield + n, MAX_STATUS)
			"enemy_skip":
				enemy_skip = mini(enemy_skip + n, MAX_STATUS)
			"win_now":
				enemy_hp = 0
		ev["effects"].append(e)
	# 대가 3개 중 하나를 랜덤으로 붙인다.
	var k: int = rng.randi_range(0, sk.costs.size() - 1)
	ev["cost_index"] = k
	ev["cost"] = sk.costs[k]
	ev["cost_name"] = sk.cost_names[k] if k < sk.cost_names.size() else ""
	for c: Dictionary in sk.costs[k]:
		_apply_cost(i, c)
	_check_end()
	if not over:
		ev["enemy"] = _enemy_turn()
	ev["me_hp"] = me_hp
	ev["enemy_hp"] = enemy_hp
	history.append(ev)
	return ev


## 못 움직이는 턴: 적만 움직인다.
func skip_turn() -> Dictionary:
	if over or stun <= 0:
		return {}
	turn += 1
	stun -= 1
	var ev: Dictionary = {"turn": turn, "kind": "stunned"}
	ev["enemy"] = _enemy_turn()
	ev["me_hp"] = me_hp
	ev["enemy_hp"] = enemy_hp
	history.append(ev)
	return ev


func _apply_cost(i: int, c: Dictionary) -> void:
	var n: int = int(c["n"])
	match String(c["w"]):
		"no_attack":
			no_attack = mini(no_attack + n, MAX_STATUS)
		"stun":
			stun = mini(stun + n, MAX_STATUS)
		"self_hp":
			me_hp = maxi(0, me_hp - n)
		"next_fight_stun":
			save.add_next_fight_stun(n)
		"daily_limit":
			save.add_daily_limit(i, n, date)
		"sword_crack":
			save.add_crack(i)


func _enemy_turn() -> Dictionary:
	var r: Dictionary = {}
	if enemy_skip > 0:
		enemy_skip -= 1
		r["skip"] = true
	else:
		var dmg: int = 2 if rng.randf() < HEAVY_CHANCE else 1
		r["dmg"] = dmg
		if shield > 0:
			r["shielded"] = true
		else:
			me_hp = maxi(0, me_hp - dmg)
	if shield > 0:
		shield -= 1
	_check_end()
	return r


func _check_end() -> void:
	if over:
		return
	if enemy_hp <= 0:
		over = true
		won = true
	elif me_hp <= 0:
		over = true
		won = false
	if over:
		save.battles += 1
		if won:
			save.wins += 1


## 같은 시드 비교용: 한 판의 기록을 글로.
func log_text() -> String:
	return JSON.stringify(history)
