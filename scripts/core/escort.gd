class_name Escort
extends RefCounted
## 보스의 호위·증원: 보스는 혼자 오지 않는다. 맞붙을 때 호위 졸개를 데리고 나오고,
## 체력이 CALLS 몫 아래로 떨어질 때마다 졸개를 더 부른다(한 명은 내 등 뒤에서).
## 탑 FROM_FLOOR층부터와 검의 시련 모든 판. 끝없는 무리는 없음. 졸개 종류는 그 바이옴 무리에서.

const FROM_FLOOR: int = 2
## 보스 체력이 이 몫 아래가 되면 증원(차례로 한 번씩).
const CALLS: Array[float] = [0.66, 0.33]
const MAX_START: int = 3


## 처음 호위 수: 탑은 층이 오를수록, 시련은 판이 오를수록.
static func start_count(p_floor: int, p_round: int) -> int:
	if p_round > 0:
		return mini(MAX_START, 1 + (p_round - 1) / 3)
	return mini(MAX_START, 1 + p_floor / 8)


## 증원 한 번에 오는 수.
static func call_count(start: int) -> int:
	return start + 1


static func on_floor(p_floor: int) -> bool:
	return p_floor >= FROM_FLOOR


## 바이옴 졸개 종류.
static func pool(biome: String) -> Array[String]:
	var out: Array[String] = []
	for k: Variant in Biome.POOLS.get(biome, Biome.POOLS["castle"]):
		out.append(String(k))
	if biome == "castle" and not out.has("archer"):
		out.append("archer")
	return out
