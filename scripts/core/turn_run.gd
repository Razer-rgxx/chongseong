class_name TurnRun
extends RefCounted
## 턴제 결투 사다리: 지기 전까지 결투를 이어 간다(판마다 적이 세지고, 적 검은 겹치지 않게 차례로 뽑는다).
## 내 검은 베껴 쓰고, 금·다음 판 쉼은 사다리 안에만 남는다. 기록은 한 번에 이긴 판 수 최고.
## 랜덤은 사다리의 시드 rng 하나(적 차례·판 시드).

const COINS_PER_WIN: int = 8

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var sword: SwordData
var wins: int = 0
var over: bool = false
var start_stun: int = 0
var crack: Array[int] = []
var _pool: PackedStringArray = []
var foe_file: String = ""


func _init(p_sword: SwordData, p_seed: int) -> void:
	rng.seed = p_seed
	sword = SwordData.from_dict(p_sword.to_dict())
	for i: int in sword.skills.size():
		crack.append(0)
	_next_foe()


func stage() -> int:
	return wins + 1


func _next_foe() -> void:
	if _pool.is_empty():
		_pool = EnemySwords.FILES.duplicate()
	var k: int = rng.randi_range(0, _pool.size() - 1)
	foe_file = _pool[k]
	_pool.remove_at(k)


func foe_sword(t: WeightTable) -> SwordData:
	var s: SwordData = EnemySwords.load_file(foe_file)
	if s == null:
		s = DefaultSword.make(t)
		s.name = "떠돌이의 검"
	return s


func foe_sprite() -> String:
	return EnemySwords.sprite_of(foe_file)


func make_duel(t: WeightTable) -> TurnDuel:
	return TurnDuel.new(sword, foe_sword(t), rng.randi(), stage(), start_stun, crack)


## 한 판이 끝났을 때: 이기면 다음 적, 지면 사다리 끝.
func finish_duel(d: TurnDuel) -> void:
	if over or not d.over:
		return
	crack = d.crack.duplicate()
	if d.won:
		wins += 1
		start_stun = d.next_stun
		_next_foe()
	else:
		over = true


## 사다리를 끝내고 보상·기록을 넣는다.
func finish(save: SaveState) -> Dictionary:
	over = true
	var coins: int = wins * COINS_PER_WIN
	save.coins += coins
	var best: bool = wins > save.turn_best
	save.turn_best = maxi(save.turn_best, wins)
	return {"wins": wins, "coins": coins, "new_best": best}
