class_name Biome
extends RefCounted
## 탑의 바이옴: 5층마다 바뀐다(노을 시계탑 → 얼어붙은 회랑 → 불탄 성 → 뼈 묘지 → 다시 처음, 바퀴마다 세짐).
## 바이옴마다 졸개 무리 섞임과 버릇이 다르고, 바이옴 마지막 층(5의 배수)에는 그 바이옴의 검을 쥔 보스.
##   chill  얼음: 졸개·화살에 맞으면 잠깐 느려진다.
##   burst  불: 쓰러진 졸개가 잠시 뒤 터진다(가까이 있으면 맞는다).
##   revive 뼈: 쓰러진 졸개가 한 번 다시 일어난다(처음 쓰러질 땐 동전 없음).

const FLOORS_PER: int = 5
const IDS: PackedStringArray = ["castle", "ice", "ash", "bone"]
const NAMES: Dictionary = {"castle": "노을 시계탑", "ice": "얼어붙은 회랑", "ash": "불탄 성", "bone": "뼈 묘지"}
const TRAITS: Dictionary = {"castle": "", "ice": "chill", "ash": "burst", "bone": "revive"}
## 무리 섞임(같은 이름이 여럿이면 더 자주 나온다). castle은 예전 그대로(궁수는 2층부터).
const POOLS: Dictionary = {
	"castle": ["spear", "twin"],
	"ice": ["spear", "spear", "archer", "twin"],
	"ash": ["twin", "twin", "spear", "archer"],
	"bone": ["spear", "twin", "archer", "archer"],
}
## 바이옴 마지막 층 보스의 검(빈 값이면 평소 차례).
const BOSS_FILES: Dictionary = {
	"ice": "res://data/enemy_swords/frost_widow.json",
	"ash": "res://data/enemy_swords/ash_knight.json",
	"bone": "res://data/enemy_swords/bone_choir.json",
}
const TRAIT_NOTES: Dictionary = {
	"chill": "맞으면 잠깐 느려짐",
	"burst": "쓰러진 졸개가 터짐",
	"revive": "졸개가 한 번 다시 일어남",
}

## chill: 이만큼 느려진다(배수)·이만큼 동안.
const CHILL_MUL: float = 0.6
const CHILL_SEC: float = 1.5
## burst: 쓰러지고 이만큼 뒤 터진다·닿는 거리·피해.
const FUSE_TICKS: int = 45
const BURST_R: float = 56.0
const BURST_DMG: int = 2
## revive: 쓰러지고 이만큼 뒤 일어난다·일어날 때 체력.
const REVIVE_TICKS: int = 90
const REVIVE_HP: int = 2


static func for_floor(p_floor: int) -> String:
	return IDS[posmod((maxi(1, p_floor) - 1) / FLOORS_PER, IDS.size())]


static func name_of(id: String) -> String:
	return String(NAMES.get(id, NAMES["castle"]))


static func trait_of(id: String) -> String:
	return String(TRAITS.get(id, ""))


static func note_of(id: String) -> String:
	return String(TRAIT_NOTES.get(trait_of(id), ""))


## 바이옴 마지막 층(5의 배수)인가.
static func last_floor(p_floor: int) -> bool:
	return maxi(1, p_floor) % FLOORS_PER == 0


## 이 층 보스 검 파일(바이옴 마지막 층에만, 없으면 "").
static func boss_file(p_floor: int) -> String:
	if not last_floor(p_floor):
		return ""
	return String(BOSS_FILES.get(for_floor(p_floor), ""))


## 이 층 무리에서 고를 졸개 종류들.
static func pool(p_floor: int) -> Array[String]:
	var f: int = maxi(1, p_floor)
	var id: String = for_floor(f)
	var out: Array[String] = []
	for k: Variant in POOLS[id]:
		out.append(String(k))
	if id == "castle" and f >= 2:
		out.append("archer")
	return out
