class_name Tower
extends RefCounted
## 진행: 검의 탑. 한 판 = 한 층(길을 지나 문 너머 적 검객과 결투). 이기면 다음 층, 지면 그 층에 다시.
## 보상: 길에서 주운 동전 + 층 보너스, 이기면 새김 변경권 조각 1개(3개 = 변경권 1장).

const SHARDS_PER_TICKET: int = 3
## 한 판에 마실 수 있는 회복약 수.
const POTIONS_PER_RUN: int = 3
const POTION_HEAL: int = 10


## 이 층 적 검객의 체력.
static func foe_hp(p_floor: int) -> int:
	return mini(24 + 3 * (maxi(1, p_floor) - 1), 48)


## 이 층을 깼을 때 더 주는 동전.
static func clear_bonus(p_floor: int) -> int:
	return 10 + 5 * maxi(1, p_floor)


## 판이 끝났을 때 저장에 넣는다. 돌려주는 것: {coins, bonus, shard, ticket, floor}(화면용).
static func finish(save: SaveState, won: bool, picked_coins: int) -> Dictionary:
	var out: Dictionary = {"coins": picked_coins, "bonus": 0, "shard": 0, "ticket": 0, "floor": save.floor_no}
	save.coins += picked_coins
	if won:
		var bonus: int = clear_bonus(save.floor_no)
		save.coins += bonus
		out["bonus"] = bonus
		save.shards += 1
		out["shard"] = 1
		if save.shards >= SHARDS_PER_TICKET:
			save.shards -= SHARDS_PER_TICKET
			save.tickets += 1
			out["ticket"] = 1
		save.floor_no += 1
		save.best_floor = maxi(save.best_floor, save.floor_no - 1)
	out["floor"] = save.floor_no
	return out
