class_name Shop
extends RefCounted
## 탑 아래 상점: 동전으로 산다. 검 자체(새긴 글·기술)는 바꾸지 않고, 대가를 덜거나 싸움을 돕는 것만 판다.

const ITEMS: Array[Dictionary] = [
	{"id": "potion", "name": "회복약", "price": 20, "desc": "싸움 중에 마시면 체력 +10 (한 판에 3개까지)"},
	{"id": "charm", "name": "부적", "price": 25, "desc": "다음 판 시작 기절을 지운다"},
	{"id": "whetstone", "name": "숫돌", "price": 30, "desc": "검의 금을 기술마다 1씩 고친다"},
	{"id": "elixir", "name": "새벽 물", "price": 40, "desc": "오늘 막힌 기술 횟수를 다시 채운다"},
	{"id": "ticket", "name": "새김 변경권", "price": 100, "desc": "표를 다시 써서 검을 새로 새긴다"},
]
const MAX_POTIONS: int = 9


static func item(id: String) -> Dictionary:
	for it: Dictionary in ITEMS:
		if it["id"] == id:
			return it
	return {}


## 살 수 없는 까닭(살 수 있으면 "").
static func why_not(save: SaveState, id: String, date: String) -> String:
	var it: Dictionary = item(id)
	if it.is_empty():
		return "없는 물건"
	match id:
		"potion":
			if save.potions >= MAX_POTIONS:
				return "더 못 든다"
		"charm":
			if save.pending_stun <= 0:
				return "걸린 기절 없음"
		"whetstone":
			if save.crack.max() <= 0:
				return "금 없음"
		"elixir":
			save.can_use_skill(0, date)   # 날짜가 바뀌었으면 먼저 지운다
			if save.daily_limits.max() < 0:
				return "막힌 기술 없음"
	if save.coins < int(it["price"]):
		return "동전 모자람"
	return ""


static func buy(save: SaveState, id: String, date: String) -> bool:
	if why_not(save, id, date) != "":
		return false
	save.coins -= int(item(id)["price"])
	match id:
		"potion":
			save.potions += 1
		"charm":
			save.pending_stun = 0
		"whetstone":
			for i: int in save.crack.size():
				save.crack[i] = maxi(0, save.crack[i] - 1)
		"elixir":
			save.daily_uses = [0, 0, 0]
			save.daily_limits = [-1, -1, -1]
		"ticket":
			save.tickets += 1
	return true
