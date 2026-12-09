class_name Tower
extends RefCounted
## 진행: 검의 탑. 한 판 = 한 층 = 결투장에서 그 층 적 검객과 결투 한 판. 이기면 다음 층, 지면 그 층에 다시.
## 층이 오를수록 적 검이 목록 차례로 바뀌고(EnemySwords.for_floor) 조금씩 세진다(체력 foe_hp, 움직임 EnemyAi.level).
## 보상: 층 보너스(+ 길을 켰으면 주운 동전), 이기면 새김 변경권 조각 1개(3개 = 변경권 1장).

## 길·졸개(StageLayout·Mob·StageTerrain·MobView): 지우지 않고 꺼 둠. true면 예전처럼 길을 지나 문 너머에서 결투.
const STAGE_ON: bool = false
## 졸개 무리: 층마다 보스 검객 앞에 창병·쌍검·궁수 무리가 먼저 몰려온다.
const WAVES_ON: bool = true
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


## 이 층의 졸개 무리: [[종류, ...], ...]. 1~2층은 한 무리, 그 위는 두 무리. 층이 오를수록 수가 는다(무리당 최대 4).
## 궁수는 2층부터. 고르는 것은 판의 시드 rng(같은 시드면 같은 무리).
static func waves(p_floor: int, rng: RandomNumberGenerator) -> Array:
	var f: int = maxi(1, p_floor)
	var pool: Array[String] = ["spear", "twin"]
	if f >= 2:
		pool.append("archer")
	var n_waves: int = 1 if f <= 2 else 2
	var per: int = clampi(1 + (f + 1) / 2, 2, 4)
	var out: Array = []
	for w: int in n_waves:
		var kinds: Array[String] = []
		for i: int in per:
			kinds.append(pool[rng.randi_range(0, pool.size() - 1)])
		out.append(kinds)
	return out
