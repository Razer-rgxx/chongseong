class_name Level
extends RefCounted
## 검객 레벨(계정 하나)과 검 숙련도(검마다). 싸움이 끝나면 둘 다 같은 경험치를 받는다.
##   검객 레벨: 어느 모드든 쌓인다. 오를 때마다 동전·무료 이펙트 두루마리, 5레벨마다 레벨로만 열리는 망토 색·검 빛,
##     10레벨마다 칭호.
##   검 숙련도: 들고 싸운 검(새긴 검)에만 쌓인다(기본 검은 없음). 오를 때마다 동전·무료 두루마리,
##     5단·10단에 검 이름 앞 별칭, 10단에 "한몸" 망토(든 검의 빛 색을 따른다, 어느 검으로든 한 번 열면 계속).
## 보상은 모으는 것뿐이다: 체력·피해 같은 싸움 숫자는 바뀌지 않는다. 랜덤 없음.

const MAX_LV: int = 50
const MAX_MASTERY: int = 10
## 칭호: [레벨, 이름] (그 레벨에 오르면 바뀐다)
const TITLES: Array = [[1, "풋내기"], [10, "떠돌이 검객"], [20, "이름난 검객"], [30, "검호"], [40, "검성"], [50, "검신"]]
## 숙련 별칭: 단 → 검 이름 앞에 붙는 말
const EPITHETS: Dictionary = {5: "손에 익은", 10: "한몸이 된"}
const BOND_CAPE: String = "cape:bond"

## 경험치: 판 결과마다(화면이 끝날 때 부른다)
const TOWER_WIN: int = 20
const TOWER_WIN_PER_FLOOR: int = 2
const TOWER_LOSS: int = 6
const ENDLESS_PER_WAVE: int = 6
const ENDLESS_PER_BOSS: int = 12
const ENDLESS_BASE: int = 2
const TRIAL_WIN: int = 14
const TRIAL_LOSS: int = 4
const TRIAL_CLEAR: int = 30
const TURN_WIN: int = 12
const TURN_LOSS: int = 4


## lv에서 다음 레벨까지 필요한 경험치.
static func need(lv: int) -> int:
	return 40 + 10 * lv


## 숙련 m단까지 모아야 하는 경험치(0단 = 0).
static func mastery_total(m: int) -> int:
	return 30 * m * (m + 1)


static func mastery_of(xp: int) -> int:
	var m: int = 0
	while m < MAX_MASTERY and xp >= mastery_total(m + 1):
		m += 1
	return m


## 지금 단에서 다음 단까지 [모은 것, 필요한 것] (끝 단이면 [0, 0]).
static func mastery_progress(xp: int) -> Vector2i:
	var m: int = mastery_of(xp)
	if m >= MAX_MASTERY:
		return Vector2i.ZERO
	return Vector2i(xp - mastery_total(m), mastery_total(m + 1) - mastery_total(m))


static func title(lv: int) -> String:
	var out: String = ""
	for t: Array in TITLES:
		if lv >= int(t[0]):
			out = t[1]
	return out


## 이 레벨에 오르면 새로 붙는 칭호("" = 없음).
static func title_at(lv: int) -> String:
	for t: Array in TITLES:
		if int(t[0]) == lv:
			return t[1]
	return ""


## 검의 별칭("" = 없음).
static func epithet(sw: SwordData) -> String:
	if sw == null:
		return ""
	var m: int = mastery_of(sw.mastery_xp)
	var best: int = 0
	for k: int in EPITHETS:
		if m >= k and k > best:
			best = k
	return String(EPITHETS.get(best, ""))


## 별칭을 붙인 검 이름.
static func sword_title(sw: SwordData) -> String:
	var e: String = epithet(sw)
	return sw.name if e == "" else "%s %s" % [e, sw.name]


# ---------- 판마다 경험치 ----------

static func for_tower(won: bool, floor_no: int) -> int:
	return TOWER_WIN + TOWER_WIN_PER_FLOOR * maxi(1, floor_no) if won else TOWER_LOSS


static func for_endless(waves: int, bosses: int) -> int:
	return ENDLESS_BASE + ENDLESS_PER_WAVE * maxi(0, waves) + ENDLESS_PER_BOSS * maxi(0, bosses)


## 시련 결투 하나(cleared = 이 결투로 7판을 다 깼다).
static func for_trial(won: bool, cleared: bool) -> int:
	return (TRIAL_WIN if won else TRIAL_LOSS) + (TRIAL_CLEAR if cleared else 0)


static func for_turn(won: bool) -> int:
	return TURN_WIN if won else TURN_LOSS


# ---------- 보상 ----------

## 레벨 L에 오르면 받는 것: {lv, coins, scrolls, item(Wardrobe 열쇠 또는 ""), title}
static func level_reward(lv: int) -> Dictionary:
	return {"lv": lv, "coins": 10 + 2 * lv, "scrolls": 3 if lv % 5 == 0 else 1, "item": Wardrobe.level_item(lv), "title": title_at(lv)}


## 숙련 m단에 오르면 받는 것: {m, coins, scrolls, epithet, item}
static func mastery_reward(m: int) -> Dictionary:
	return {"m": m, "coins": 15 * m, "scrolls": 3 if EPITHETS.has(m) else 1, "epithet": String(EPITHETS.get(m, "")), "item": BOND_CAPE if m == MAX_MASTERY else ""}


## 경험치를 넣고 오른 만큼 보상을 저장에 넣는다(숙련은 들고 있는 새긴 검에).
## 돌려주는 것: {xp, lv, ups: [level_reward…], m_ups: [mastery_reward…], sword: 숙련이 쌓인 검 이름("" = 없음), m: 그 검의 단}
static func gain(save: SaveState, xp: int) -> Dictionary:
	var out: Dictionary = {"xp": maxi(0, xp), "lv": save.lv, "ups": [], "m_ups": [], "sword": "", "m": 0}
	if xp <= 0:
		return out
	if save.lv < MAX_LV:
		save.xp += xp
		while save.lv < MAX_LV and save.xp >= need(save.lv):
			save.xp -= need(save.lv)
			save.lv += 1
			var r: Dictionary = level_reward(save.lv)
			save.coins += int(r["coins"])
			save.free_scrolls += int(r["scrolls"])
			(out["ups"] as Array).append(r)
		if save.lv >= MAX_LV:
			save.xp = 0
	out["lv"] = save.lv
	var sw: SwordData = save.sword
	if sw != null:
		var m0: int = mastery_of(sw.mastery_xp)
		sw.mastery_xp = mini(sw.mastery_xp + xp, mastery_total(MAX_MASTERY))
		var m1: int = mastery_of(sw.mastery_xp)
		for m: int in range(m0 + 1, m1 + 1):
			var r: Dictionary = mastery_reward(m)
			save.coins += int(r["coins"])
			save.free_scrolls += int(r["scrolls"])
			if String(r["item"]) != "":
				save.owned[String(r["item"])] = true
			(out["m_ups"] as Array).append(r)
		out["sword"] = sw.name
		out["m"] = m1
	return out


## 결과 화면에 붙일 글 줄.
static func lines(r: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = []
	if int(r.get("xp", 0)) <= 0:
		return out
	var s: String = "경험치 +%d" % int(r["xp"])
	if not (r["ups"] as Array).is_empty():
		s += " · 레벨 %d!" % int(r["lv"])
	if String(r["sword"]) != "" and not (r["m_ups"] as Array).is_empty():
		s += " · 「%s」 숙련 %d단!" % [String(r["sword"]), int(r["m"])]
	out.append(s)
	return out
