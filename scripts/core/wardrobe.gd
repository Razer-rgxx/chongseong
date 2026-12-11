class_name Wardrobe
extends RefCounted
## 꾸미기·이펙트 두루마리: 동전을 쓰는 곳(겉모습만 바꾼다, 싸움 규칙은 그대로).
##   이펙트 두루마리: 동전으로 뽑으면 이펙트 2000개 중 하나가 나온다(그린 이펙트는 희귀). 뽑은 이펙트는 모아 두고,
##     들고 있는 검의 아무 기술에나 골라 붙일 수 있다(SwordData.Skill.fx_pick, 검에 남는다). 겹치면 동전 일부를 돌려준다.
##   망토 색: 주인공 망토를 다시 칠한다(산 것 중 하나를 입는다).
##   검 빛 색: 들고 있는 검의 빛 색(베기 궤적·잔상·홈 빛)을 바꾼다. 한 번 사면 어느 검에나.
##   검 오라: 들고 있는 검의 오라를 바꾼다. 한 번 사면 어느 검에나.
##   레벨 전용(lv): 검객 레벨이 오르면 열린다(동전으로 못 산다). 한몸 망토(mastery): 검 숙련 10단에 열리고 든 검의 빛 색을 따른다.
##   무료 두루마리: 레벨·숙련 보상(save.free_scrolls). 동전 대신 쓴다.
## 랜덤은 저장의 시드 밑값과 뽑은 횟수로 만든 rng 하나(같은 저장이면 같은 결과).

const SCROLL_PRICE: int = 40
const SCROLL_TEN_PRICE: int = 360
const DUP_REFUND: int = 10
## 그린 이펙트(시트)가 나올 몫
const RARE_CHANCE: float = 0.15
const MAX_OWNED_FX: int = 2000

## 망토: hue(-1이면 원래 보라 그대로), sat·val은 채도·밝기 배수.
const CAPES: Array[Dictionary] = [
	{"id": "violet", "name": "보라", "price": 0, "hue": -1.0, "sat": 1.0, "val": 1.0},
	{"id": "crimson", "name": "진홍", "price": 60, "hue": 0.0, "sat": 1.0, "val": 1.05},
	{"id": "navy", "name": "남색", "price": 60, "hue": 215.0, "sat": 1.0, "val": 1.0},
	{"id": "forest", "name": "숲", "price": 60, "hue": 135.0, "sat": 0.85, "val": 1.0},
	{"id": "rust", "name": "녹슨 주황", "price": 60, "hue": 22.0, "sat": 1.0, "val": 1.15},
	{"id": "gold", "name": "황금", "price": 90, "hue": 44.0, "sat": 1.1, "val": 1.35},
	{"id": "black", "name": "검정", "price": 90, "hue": 250.0, "sat": 0.25, "val": 0.55},
	{"id": "white", "name": "흰색", "price": 120, "hue": 220.0, "sat": 0.12, "val": 1.9},
	{"id": "ember", "name": "불씨", "price": 0, "lv": 5, "hue": 12.0, "sat": 1.25, "val": 1.45},
	{"id": "teal", "name": "청록", "price": 0, "lv": 15, "hue": 172.0, "sat": 0.95, "val": 1.05},
	{"id": "silver", "name": "은빛", "price": 0, "lv": 25, "hue": 210.0, "sat": 0.06, "val": 1.45},
	{"id": "abyss", "name": "심연", "price": 0, "lv": 35, "hue": 262.0, "sat": 1.1, "val": 0.38},
	{"id": "blossom", "name": "벚꽃", "price": 0, "lv": 45, "hue": 338.0, "sat": 0.55, "val": 1.6},
	{"id": "bond", "name": "한몸", "price": 0, "mastery": 10, "hue": 200.0, "sat": 1.0, "val": 1.1},
]
## 검 빛 색(SwordDesign.glow_hue)
const GLOWS: Array[Dictionary] = [
	{"id": "blood", "name": "핏빛", "price": 50, "hue": 0},
	{"id": "dusk", "name": "노을", "price": 50, "hue": 25},
	{"id": "amber", "name": "황금", "price": 50, "hue": 48},
	{"id": "jade", "name": "비취", "price": 50, "hue": 140},
	{"id": "sky", "name": "하늘", "price": 50, "hue": 195},
	{"id": "indigo", "name": "쪽빛", "price": 50, "hue": 232},
	{"id": "amethyst", "name": "자수정", "price": 50, "hue": 275},
	{"id": "rose", "name": "분홍", "price": 50, "hue": 325},
	{"id": "lime", "name": "연두", "price": 0, "lv": 10, "hue": 95},
	{"id": "celadon", "name": "청옥", "price": 0, "lv": 20, "hue": 170},
	{"id": "vermil", "name": "주홍", "price": 0, "lv": 30, "hue": 12},
	{"id": "orchid", "name": "연보라", "price": 0, "lv": 40, "hue": 300},
	{"id": "dawn", "name": "새벽", "price": 0, "lv": 50, "hue": 212},
]
## 검 오라(SwordDesign.AURAS 번호). 0(없음)은 공짜.
const AURA_PRICE: int = 80


static func cape(id: String) -> Dictionary:
	for c: Dictionary in CAPES:
		if c["id"] == id:
			return c
	return CAPES[0]


static func glow(id: String) -> Dictionary:
	for g: Dictionary in GLOWS:
		if g["id"] == id:
			return g
	return {}


## 입을 망토 모양: 한몸 망토는 든 검의 빛 색을 따른다.
static func cape_look(save: SaveState) -> Dictionary:
	var c: Dictionary = cape(save.cape)
	if c["id"] == "bond":
		c = c.duplicate()
		c["hue"] = float(int(save.sword.design.get("glow_hue", 200)) if save.sword != null else 200)
	return c


## 열쇠의 항목(망토·검 빛, 없으면 {}).
static func item(key: String) -> Dictionary:
	var p: PackedStringArray = key.split(":")
	if p.size() != 2:
		return {}
	if p[0] == "cape":
		var c: Dictionary = cape(p[1])
		return c if c["id"] == p[1] else {}
	if p[0] == "glow":
		return glow(p[1])
	return {}


## 레벨 lv에 열리는 것("" = 없음).
static func level_item(lv: int) -> String:
	for c: Dictionary in CAPES:
		if int(c.get("lv", 0)) == lv:
			return "cape:" + String(c["id"])
	for g: Dictionary in GLOWS:
		if int(g.get("lv", 0)) == lv:
			return "glow:" + String(g["id"])
	return ""


## 잠긴 까닭 짧게("Lv 5", "숙련 10단"; 동전으로 사는 것이면 "").
static func lock_tag(key: String) -> String:
	var it: Dictionary = item(key)
	if it.has("lv"):
		return "Lv %d" % int(it["lv"])
	if it.has("mastery"):
		return "숙련 %d단" % int(it["mastery"])
	return ""


## 산 것: "cape:navy", "glow:jade", "aura:3". 레벨 전용은 레벨이 되면 있다.
static func owned(save: SaveState, key: String) -> bool:
	if key == "cape:violet" or key == "aura:0":
		return true
	var it: Dictionary = item(key)
	if it.has("lv"):
		return save.lv >= int(it["lv"])
	return save.owned.has(key)


static func price(key: String) -> int:
	var p: PackedStringArray = key.split(":")
	if p.size() != 2:
		return -1
	match p[0]:
		"cape":
			var c: Dictionary = cape(p[1])
			return int(c["price"]) if c["id"] == p[1] else -1
		"glow":
			var g: Dictionary = glow(p[1])
			return int(g["price"]) if not g.is_empty() else -1
		"aura":
			var n: int = int(p[1])
			if not p[1].is_valid_int() or n < 0 or n >= SwordDesign.AURAS.size():
				return -1
			return 0 if n == 0 else AURA_PRICE
	return -1


## 못 사는 까닭(살 수 있으면 "").
static func why_not(save: SaveState, key: String) -> String:
	var pr: int = price(key)
	if pr < 0:
		return "없는 것"
	if owned(save, key):
		return "이미 있음"
	var it: Dictionary = item(key)
	if it.has("lv"):
		return "검객 레벨 %d에 열림" % int(it["lv"])
	if it.has("mastery"):
		return "검 숙련 %d단에 열림" % int(it["mastery"])
	if save.coins < pr:
		return "동전 모자람"
	return ""


static func buy(save: SaveState, key: String) -> bool:
	if why_not(save, key) != "":
		return false
	save.coins -= price(key)
	save.owned[key] = true
	return true


## 입기·바르기: 산 것만. 검 빛·오라는 들고 있는 검의 디자인을 바꾼다.
static func wear(save: SaveState, key: String) -> bool:
	if not owned(save, key) or price(key) < 0:
		return false
	var p: PackedStringArray = key.split(":")
	match p[0]:
		"cape":
			save.cape = p[1]
		"glow":
			if save.sword == null:
				return false
			save.sword.design["glow_hue"] = int(glow(p[1])["hue"])
		"aura":
			if save.sword == null:
				return false
			save.sword.design["aura"] = int(p[1])
	return true


## 지금 입은 것인가.
static func worn(save: SaveState, key: String) -> bool:
	var p: PackedStringArray = key.split(":")
	if p.size() != 2:
		return false
	match p[0]:
		"cape":
			return save.cape == p[1]
		"glow":
			return save.sword != null and not glow(p[1]).is_empty() and int(save.sword.design.get("glow_hue", -1)) == int(glow(p[1])["hue"])
		"aura":
			return save.sword != null and int(save.sword.design.get("aura", 0)) == int(p[1])
	return false


# ---------- 이펙트 두루마리 ----------

## n장(1 또는 10) 값.
static func scroll_price(n: int) -> int:
	return SCROLL_TEN_PRICE if n == 10 else SCROLL_PRICE * n


static func can_draw(save: SaveState, n: int) -> bool:
	return n in [1, 10] and save.coins >= scroll_price(n)


## 두루마리 n장을 편다: [{fx, name, rare, new}]. 겹친 것은 동전 DUP_REFUND를 돌려준다.
static func draw(save: SaveState, n: int) -> Array[Dictionary]:
	if not can_draw(save, n):
		return []
	save.coins -= scroll_price(n)
	return _roll(save, n)


## 무료 두루마리(레벨·숙련 보상)를 n장까지 편다(가진 만큼만).
static func draw_free(save: SaveState, n: int) -> Array[Dictionary]:
	var k: int = mini(n, save.free_scrolls)
	if k <= 0:
		return []
	save.free_scrolls -= k
	return _roll(save, k)


static func _roll(save: SaveState, n: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var sheets: Array[int] = []
	var procs: Array[int] = []
	for i: int in FxCatalog.count():
		if FxCatalog.is_proc(i):
			procs.append(i)
		else:
			sheets.append(i)
	for k: int in n:
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = hash([save.seed_base, save.scroll_draws, "scroll"])
		save.scroll_draws += 1
		var rare: bool = rng.randf() < RARE_CHANCE and not sheets.is_empty()
		var pool: Array[int] = sheets if rare or procs.is_empty() else procs
		var fx: int = pool[rng.randi_range(0, pool.size() - 1)]
		var nm: String = FxCatalog.name_of(fx)
		var fresh: bool = not save.fx_owned.has(nm)
		if fresh:
			if save.fx_owned.size() < MAX_OWNED_FX:
				save.fx_owned.append(nm)
		else:
			save.coins += DUP_REFUND
		out.append({"fx": fx, "name": nm, "rare": not FxCatalog.is_proc(fx), "new": fresh})
	return out


## 모은 이펙트 번호들(뽑은 차례).
static func owned_fx(save: SaveState) -> Array[int]:
	var out: Array[int] = []
	for nm: String in save.fx_owned:
		var i: int = FxCatalog.find(nm)
		if i >= 0 and FxCatalog.name_of(i) == nm:
			out.append(i)
	return out


## 들고 있는 검의 기술 k에 이펙트를 붙인다(fx = -1이면 기술에 맞춘 자동으로 되돌림). 모은 것만.
static func set_skill_fx(save: SaveState, k: int, fx: int) -> bool:
	if save.sword == null or k < 0 or k >= save.sword.skills.size():
		return false
	if fx >= 0 and not save.fx_owned.has(FxCatalog.name_of(fx)):
		return false
	save.sword.skills[k].fx_pick = fx
	return true
