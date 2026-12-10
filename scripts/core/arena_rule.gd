class_name ArenaRule
extends RefCounted
## 결투마다 붙는 판 규칙(하나). 탑 FROM_FLOOR층부터, 검의 시련은 모든 판. 보스전(바이옴 보스 층·시련 마지막 판)은 없다. 보스와 맞붙는 순간 켜진다.
## 대본 기술의 판 규칙(ScriptRunner.rules)과 같은 것을 쓰되, 판이 끝날 때까지 가거나(늘) 때때로 켜진다(on초 켜짐, off초 꺼짐).
## 기술이 같은 규칙을 덮어쓰면 그 기술 규칙이 끝난 뒤 판 규칙이 돌아온다.

const FROM_FLOOR: int = 3
const LIST: Array[Dictionary] = [
	{"id": "dark", "name": "어둠", "note": "내 둘레만 보인다", "rule": "dark"},
	{"id": "narrow", "name": "좁은 결투장", "note": "벽이 가깝다", "rule": "walls", "value": 560.0},
	{"id": "low_gravity", "name": "낮은 중력", "note": "높이 뜨고 천천히 떨어진다", "rule": "gravity", "value": 0.45},
	{"id": "slow", "name": "느린 시간", "note": "모두 느리게 움직인다", "rule": "time", "value": 0.7},
	{"id": "fast", "name": "빠른 시간", "note": "모두 빠르게 움직인다", "rule": "time", "value": 1.3},
	{"id": "flip", "name": "뒤집히는 바람", "note": "때때로 내 좌우가 뒤집힌다", "rule": "flip", "on": 3.0, "off": 7.0},
	{"id": "turns", "name": "차례 종", "note": "때때로 한 수씩 번갈아 움직인다", "rule": "turns", "on": 4.0, "off": 9.0},
]


static func pick(rng: RandomNumberGenerator) -> String:
	return String(LIST[rng.randi_range(0, LIST.size() - 1)]["id"])


static func info(id: String) -> Dictionary:
	for a: Dictionary in LIST:
		if a["id"] == id:
			return a
	return {}


static func pulsed(id: String) -> bool:
	return info(id).has("on")


## 탑 이 층에 판 규칙이 붙나. 바이옴 보스 층(5의 배수)은 규칙 없이 맞붙는다.
static func on_floor(p_floor: int) -> bool:
	return p_floor >= FROM_FLOOR and not Biome.last_floor(p_floor)
