class_name Endless
extends RefCounted
## 끝없는 무리: 졸개 무리가 끝없이 몰려오고 갈수록 세진다(수·체력). BOSS_EVERY번째 무리마다 보스 검객이 나선다
## (쓰러뜨리면 쉬었다가 더 세져서 다음 차례에 다시). 쓰러질 때까지 버틴 무리 수가 기록(SaveState.best_waves).
## 고르는 것은 판의 시드 rng 하나(같은 시드면 같은 무리).

const BOSS_EVERY: int = 5
## 무리를 다 쓰러뜨린 뒤 다음 무리까지 쉬는 틱.
const REST: int = 90
const MAX_PER_WAVE: int = 7
## 버틴 무리 하나에 더 주는 동전, 보스 하나에 더 주는 동전.
const COINS_PER_WAVE: int = 2
const COINS_PER_BOSS: int = 10


static func is_boss(n: int) -> bool:
	return n > 0 and n % BOSS_EVERY == 0


## n번째 무리(1부터)의 졸개 종류들. 2마리에서 시작해 두 무리마다 하나씩 는다(최대 MAX_PER_WAVE). 궁수는 2번째부터.
static func wave(n: int, rng: RandomNumberGenerator) -> Array[String]:
	var pool: Array[String] = ["spear", "twin"]
	if n >= 2:
		pool.append("archer")
	var out: Array[String] = []
	for i: int in mini(2 + (maxi(1, n) - 1) / 2, MAX_PER_WAVE):
		out.append(pool[rng.randi_range(0, pool.size() - 1)])
	return out


## n번째 무리 졸개에 더하는 체력(세 무리마다 +1).
static func mob_hp_bonus(n: int) -> int:
	return (maxi(1, n) - 1) / 3


## k번째(0부터) 보스의 체력과 움직임 단계.
static func boss_hp(k: int) -> int:
	return mini(24 + 6 * maxi(0, k), 72)


static func boss_level(k: int) -> int:
	return 1 + 2 * maxi(0, k)


## 판이 끝났을 때 저장에 넣는다. 돌려주는 것: {coins, bonus, waves, best, new_best}(화면용).
static func finish(save: SaveState, cleared: int, bosses: int, picked_coins: int) -> Dictionary:
	var bonus: int = COINS_PER_WAVE * cleared + COINS_PER_BOSS * bosses
	save.coins += picked_coins + bonus
	var new_best: bool = cleared > save.best_waves
	save.best_waves = maxi(save.best_waves, cleared)
	return {"coins": picked_coins, "bonus": bonus, "waves": cleared, "best": save.best_waves, "new_best": new_best}
