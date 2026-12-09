class_name Growth
extends RefCounted
## 검 단련: 동전으로 검을 키운다. 단련은 검마다 따로 남는다(SwordData.growth, 보관함에 넣어도 그대로).
## 새긴 기술·대가는 바꾸지 않고, 몸·베기만 세진다. 적 검은 단련이 없다.

const TRACKS: Array[Dictionary] = [
	{"id": "body", "name": "몸 단련", "max": 3, "prices": [40, 80, 140], "desc": "최대 체력 +5"},
	{"id": "reach", "name": "날 늘이기", "max": 3, "prices": [40, 80, 140], "desc": "칼날이 길어져 베기가 6칸 더 닿는다"},
	{"id": "edge", "name": "날 벼리기", "max": 2, "prices": [70, 150], "desc": "1단: 찌르기·공중 베기 피해 +1 / 2단: 모든 베기 피해 +1"},
	{"id": "combo4", "name": "4타 회전 베기", "max": 1, "prices": [160], "desc": "찌르기 뒤 이어 누르면 몸을 돌려 앞뒤를 다 베는 회전 베기(피해 2)"},
]
const HP_PER: int = 5
const REACH_PER: float = 6.0


static func track(id: String) -> Dictionary:
	for t: Dictionary in TRACKS:
		if t["id"] == id:
			return t
	return {}


## 저장에서 읽은 단련 값을 다듬는다(모르는 것은 버리고, 0~최대로 자름).
static func clean(raw: Variant) -> Dictionary:
	var out: Dictionary = {}
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	for t: Dictionary in TRACKS:
		var v: Variant = (raw as Dictionary).get(t["id"])
		if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT:
			var n: int = clampi(int(v), 0, int(t["max"]))
			if n > 0:
				out[t["id"]] = n
	return out


static func level(s: SwordData, id: String) -> int:
	return int(s.growth.get(id, 0)) if s != null else 0


## 다음 단 값(다 올렸으면 -1).
static func price(s: SwordData, id: String) -> int:
	var t: Dictionary = track(id)
	if t.is_empty():
		return -1
	var lv: int = level(s, id)
	return int(t["prices"][lv]) if lv < int(t["max"]) else -1


## 단련할 검: 들고 있는 검(아직 없으면 기본 검을 든다).
static func _sword(save: SaveState, t: WeightTable) -> SwordData:
	if save.sword == null:
		save.set_sword(DefaultSword.make(t))
	return save.sword


## 못 하는 까닭(할 수 있으면 "").
static func why_not(save: SaveState, id: String) -> String:
	if track(id).is_empty():
		return "없는 단련"
	var s: SwordData = save.sword
	var p: int = price(s, id) if s != null else int(track(id)["prices"][0])
	if p < 0:
		return "다 올림"
	if save.coins < p:
		return "동전 모자람"
	return ""


static func buy(save: SaveState, id: String, t: WeightTable) -> bool:
	if why_not(save, id) != "":
		return false
	var s: SwordData = _sword(save, t)
	save.coins -= price(s, id)
	s.growth[id] = level(s, id) + 1
	return true


# ---------- 싸움에 쓰는 값 ----------

static func hp_bonus(s: SwordData) -> int:
	return level(s, "body") * HP_PER


static func reach_bonus(s: SwordData) -> float:
	return level(s, "reach") * REACH_PER


## 베기 종류마다 더하는 피해.
static func dmg_bonus(s: SwordData, kind: String) -> int:
	var lv: int = level(s, "edge")
	if lv >= 2:
		return 1
	if lv == 1 and kind in ["thrust", "air"]:
		return 1
	return 0


static func has_combo4(s: SwordData) -> bool:
	return level(s, "combo4") > 0


## 짧은 한 줄(검 카드용). 단련이 없으면 "".
static func describe(s: SwordData) -> String:
	var parts: PackedStringArray = []
	for t: Dictionary in TRACKS:
		var lv: int = level(s, String(t["id"]))
		if lv > 0:
			parts.append("%s %d" % [String(t["name"]), lv] if int(t["max"]) > 1 else String(t["name"]))
	return " · ".join(parts)
