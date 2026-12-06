class_name Run
extends RefCounted
## 한 판: 싸움 다섯을 차례로(싸움마다 상대 무리가 한 명씩 나온다). 내 쪽은 주인 무리(Party).
## 이기면 고르기(새 주인 합류 또는 모두 회복) → 대장간 → 다음 싸움.
## 고르기(choose)와 대장간(forge_strike, forge_carve, forge_leave)은 틱 사이에 부르는 함수다.

signal changed

enum Phase { DUEL, PICK, FORGE, OVER }

var data: GameData
var tuning: Tuning
var rng := RandomNumberGenerator.new()
var blade := Blade.new()
var party := Party.new()
var fight_index: int = 0
var duel: Duel
var phase: int = Phase.DUEL
## 고르기 카드: {"kind": "join", "wielder": WielderData} 또는 {"kind": "heal"}
var choices: Array[Dictionary] = []
var forge_strikes_left: int = 0
var forge_carves_left: int = 0
var won: bool = false
var end_reason: String = ""     ## broken, owner, victory
var past_wielders: Array[String] = []
var carve_log: Array[String] = []
var forge_log: Array[String] = []

## 지금 나를 쥔 주인.
var wielder: WielderData:
	get:
		return party.member()


func _init(p_data: GameData, p_seed: int) -> void:
	data = p_data
	tuning = data.tuning
	rng.seed = p_seed
	blade.nick_cap = tuning.nick_cap
	for id in tuning.start_party:
		var w := data.wielder(id)
		party.add(w)
		past_wielders.append(w.name)
	_new_duel()


func fight() -> FightData:
	return data.fights[fight_index]


## 이 싸움의 우두머리(마지막 상대). 보상 주인과 새김은 이 상대의 것.
func boss() -> FoeData:
	return data.foe(fight().foe_ids[fight().foe_ids.size() - 1])


func _new_duel() -> void:
	duel = Duel.new(tuning, data.fight_foes(fight_index), party, blade, rng)
	phase = Phase.DUEL


func step(inp: DragInput) -> void:
	if phase != Phase.DUEL:
		return
	duel.step(inp)
	if duel.phase == Duel.Phase.WON:
		_after_win()
	elif duel.phase == Duel.Phase.LOST:
		end_reason = duel.lost_reason
		phase = Phase.OVER
		changed.emit()


func _after_win() -> void:
	if fight_index >= data.fights.size() - 1:
		won = true
		end_reason = "victory"
		phase = Phase.OVER
		changed.emit()
		return
	choices = _roll_choices()
	phase = Phase.PICK
	changed.emit()


## 합류 카드(쓰러진 우두머리 쪽 주인 먼저, 나머지는 무리에 없는 주인 중 랜덤) + 회복 카드 하나.
## 무리가 꽉 찼으면 회복만.
func _roll_choices() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var joins: Array[WielderData] = []
	if party.size() < tuning.party_max:
		var fw := data.wielder(boss().wielder_id)
		if fw != null and not party.has(fw):
			joins.append(fw)
		var pool: Array[WielderData] = []
		for w in data.wielders:
			if not party.has(w) and not joins.has(w):
				pool.append(w)
		for i in range(pool.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var t := pool[i]
			pool[i] = pool[j]
			pool[j] = t
		for w in pool:
			if joins.size() >= tuning.pick_count - 1:
				break
			joins.append(w)
	for w in joins:
		out.append({"kind": "join", "wielder": w})
	out.append({"kind": "heal"})
	return out


func choose(i: int) -> void:
	if phase != Phase.PICK or i < 0 or i >= choices.size():
		return
	var c := choices[i]
	if c.kind == "join":
		var w: WielderData = c.wielder
		party.add(w)
		past_wielders.append(w.name)
	else:
		party.heal_all()
	choices.clear()
	forge_strikes_left = tuning.forge_strikes
	forge_carves_left = 1
	for w in blade.wounds:
		w["band_c"] = rng.randf_range(tuning.band_center_min, tuning.band_center_max)
	phase = Phase.FORGE
	changed.emit()


## 상처 i를 펴는 힘 칸(0~1).
func band(i: int) -> Vector2:
	var w := blade.wounds[i]
	var width: float = {"chip": tuning.band_chip, "bend": tuning.band_bend, "crack": tuning.band_crack}[w.kind]
	var c: float = w.get("band_c", (tuning.band_center_min + tuning.band_center_max) * 0.5)
	return Vector2(c - width * 0.5, c + width * 0.5)


## 망치로 상처 i를 force(0~1) 힘으로 친다. 결과: fixed 펴짐, worse 더 나빠짐, weak 약함, none 못 침.
func forge_strike(i: int, force: float) -> String:
	if phase != Phase.FORGE or forge_strikes_left <= 0 or i < 0 or i >= blade.wounds.size():
		return "none"
	if force < tuning.band_weak:
		return "none"
	forge_strikes_left -= 1
	var w := blade.wounds[i]
	var b := band(i)
	var desc := Blade.describe(w)
	if force >= b.x and force <= b.y:
		blade.wounds.remove_at(i)
		forge_log.append("%s 폄" % desc)
		return "fixed"
	if force > b.y:
		if w.kind == "chip":
			w.kind = "bend"
		elif w.kind == "bend":
			w.kind = "crack"
		else:
			var nw := blade.take(w.spot, "crack", w.t, w.side, tuning.wound_size_crack)
			nw["band_c"] = w.band_c
		forge_log.append("%s 너무 세게 쳐 %s" % [desc, Blade.describe(w)])
		if blade.broken(tuning.crack_limit):
			end_reason = "broken"
			phase = Phase.OVER
			changed.emit()
		return "worse"
	return "weak"


## 이긴 상대의 힘을 상처 i에 새긴다(그 상처가 그 힘이 된다).
func forge_carve(i: int) -> bool:
	if phase != Phase.FORGE or forge_carves_left <= 0 or i < 0 or i >= blade.wounds.size():
		return false
	var w := blade.wounds[i]
	if w.power != "":
		return false
	var f := boss()
	w.power = f.id
	w.power_name = f.power_name
	w.key = f.power_key
	w.value = f.power_value
	forge_carves_left -= 1
	carve_log.append("%s에 %s (%s)" % [Blade.SPOT_NAMES[w.spot], f.power_name, f.name])
	return true


func forge_leave() -> void:
	if phase != Phase.FORGE:
		return
	fight_index += 1
	_new_duel()
	changed.emit()


func state_hash() -> int:
	return hash([phase, fight_index, rng.state, party.snapshot(), blade.snapshot(), forge_strikes_left,
		forge_carves_left, end_reason, duel.state_hash()])
