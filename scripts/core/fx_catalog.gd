class_name FxCatalog
extends RefCounted
## 이펙트 2000개 목록(assets/fx/catalog.json, tools/art/fx_pack.py가 만든다): 한국어 이름 · 기본 효과 · 다시 칠한 색 · 꾸밈.
## 이름은 "[꾸밈] [색] 효과"(꾸밈: 거대한·빠른·번쩍이는·겹친, 본래 색이면 색 없이).
## 기본 효과 114개는 pixelfx(patch-gg/pixelfx, MIT)로 구운 그림. 규칙(싸움)은 이펙트를 모른다 — 보이는 것만 정한다.

const PATH: String = "res://assets/fx/catalog.json"
const DEFAULT_NAME: String = "칼날 베기"
## 예전 저장(fx_kind) → 기본 효과 이름
const LEGACY: Dictionary = {"slash": "칼날 베기", "burst": "작은 폭발", "beam": "비전 광선", "rain": "별똥비", "swirl": "불 회오리"}
const TINT_HUE: Dictionary = {"핏빛": 0, "주홍": 25, "황금": 48, "초록": 130, "청록": 178, "푸른": 215, "보랏빛": 270, "분홍": 320}

static var _data: Dictionary = {}
static var _by_name: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty() and FileAccess.file_exists(PATH):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if typeof(d) == TYPE_DICTIONARY:
			_data = d
			for i: int in (_data["effects"] as Array).size():
				_by_name[String(_data["effects"][i]["ko"])] = i
	return _data


static func count() -> int:
	return (data().get("effects", []) as Array).size()


static func effect(i: int) -> Dictionary:
	var e: Array = data().get("effects", [])
	return e[clampi(i, 0, e.size() - 1)] if not e.is_empty() else {}


static func name_of(i: int) -> String:
	return String(effect(i).get("ko", ""))


static func base_of(i: int) -> Dictionary:
	var e: Dictionary = effect(i)
	return (data()["bases"] as Array)[int(e["base"])] if not e.is_empty() else {}


static func tint_of(i: int) -> String:
	return String(effect(i).get("tint", ""))


## 꾸밈 이름(없으면 "").
static func mod_of(i: int) -> String:
	return String(effect(i).get("mod", ""))


## 꾸밈이 하는 일(size·speed·add·double). 없으면 빈 사전.
static func mod_spec(i: int) -> Dictionary:
	return (data().get("mods", {}) as Dictionary).get(mod_of(i), {})


## 같은 갈래에서 i와 다른 효과 j번째(검 이펙트 → 기술마다 다른 이펙트). seed·j가 같으면 늘 같다.
## 같은 갈래의 다른 기본 효과를 seed부터 돌려 가며 고르고(색·꾸밈은 되도록 그대로), 한 바퀴 돌면 다음 색·꾸밈.
static func sibling(i: int, j: int, seed: int = 0) -> int:
	var e: Dictionary = effect(i)
	if e.is_empty():
		return i
	var bases: Array = data()["bases"]
	var bi: int = int(e["base"])
	var cat: String = String(bases[bi]["cat"])
	var same: Array[int] = []
	for k: int in bases.size():
		if String(bases[k]["cat"]) == cat and k != bi:
			same.append(k)
	if same.is_empty():
		return i
	# 기본 효과를 돌려 가며 고르고, 한 바퀴 돌면 그 효과의 다음 색·꾸밈으로
	var nb: int = same[posmod(seed + j, same.size())]
	var rank: int = maxi(0, j) / same.size()
	var cand: Array = []
	for k: int in count():
		var x: Dictionary = effect(k)
		if int(x["base"]) != nb:
			continue
		var sc: int = (2 if String(x["tint"]) == String(e["tint"]) else 0) + (1 if String(x.get("mod", "")) == String(e.get("mod", "")) else 0)
		cand.append([-sc, k])
	if cand.is_empty():
		return i
	cand.sort()
	return int(cand[mini(rank, cand.size() - 1)][1])


## 색 이름 → 어두움→밝음 색 5개(없으면 빈 배열 = 본래 색).
static func ramp(tint: String) -> PackedColorArray:
	var out: PackedColorArray = []
	for h: Variant in (data().get("tints", {}) as Dictionary).get(tint, []):
		out.append(Color(String(h)))
	return out


## 이름으로 찾는다: 똑같은 이름 → 띄어쓰기 무시 → 기본 효과 이름이 들어 있으면 그 효과(색·꾸밈 낱말이 맞는 것). 못 찾으면 -1.
static func find(text: String) -> int:
	data()
	var t: String = text.strip_edges()
	if _by_name.has(t):
		return _by_name[t]
	var flat: String = t.replace(" ", "")
	for nm: String in _by_name:
		if nm.replace(" ", "") == flat:
			return _by_name[nm]
	# 가장 긴 기본 효과 이름이 든 것 → 그 효과 중 색·꾸밈이 맞는 것(없는 조합이면 색을 먼저 맞춘다)
	var best: int = -1
	var best_len: int = 0
	var bases: Array = data().get("bases", [])
	for bi: int in bases.size():
		var ko: String = String(bases[bi]["ko"])
		if flat.contains(ko.replace(" ", "")) and ko.length() > best_len:
			best = bi
			best_len = ko.length()
	if best < 0:
		return -1
	var rest: String = flat.replace(String(bases[best]["ko"]).replace(" ", ""), "")
	var asked_tint: bool = false
	for tn: String in data().get("tints", {}):
		asked_tint = asked_tint or rest.contains(tn)
	var pick: int = -1
	var pick_s: int = -1
	for i: int in count():
		var e: Dictionary = effect(i)
		if int(e["base"]) != best:
			continue
		var tint: String = String(e["tint"])
		var md: String = String(e.get("mod", ""))
		var sc: int = 0
		if md != "":
			sc += 2 if rest.contains(md) else -2
		if tint != "":
			sc += 3 if rest.contains(tint) else (-3 if asked_tint else -1)
		if sc > pick_s:
			pick_s = sc
			pick = i
	return pick


## 예전 저장(fx_kind·fx_hue): 그 기본 효과에서 색상각이 가장 가까운 것.
static func from_legacy(kind: String, hue: int) -> int:
	var base_i: int = find(String(LEGACY.get(kind, DEFAULT_NAME)))
	if base_i < 0:
		return 0
	var bi: int = int(effect(base_i)["base"])
	var best: int = base_i
	var best_d: float = 999.0
	for i: int in count():
		var e: Dictionary = effect(i)
		if int(e["base"]) != bi or String(e.get("mod", "")) != "":
			continue
		var tint: String = String(e["tint"])
		if tint == "":
			tint = String(base_of(i).get("native", ""))
		if not TINT_HUE.has(tint):
			continue
		var d: float = absf(float(TINT_HUE[tint]) - hue)
		d = minf(d, 360.0 - d)
		if d < best_d:
			best_d = d
			best = i
	return best


## AI에게 줄 목록: 갈래마다 기본 효과 이름, 그 다음 색과 꾸밈. 2000개를 다 늘어놓지 않는다(어떤 조합이든 가장 가까운 것으로 찾는다).
static func prompt_list() -> String:
	var bases: Array = data().get("bases", [])
	var by_cat: Dictionary = {}
	for bi: int in bases.size():
		var c: String = String(bases[bi]["cat"])
		if not by_cat.has(c):
			by_cat[c] = []
		(by_cat[c] as Array).append(String(bases[bi]["ko"]))
	var lines: PackedStringArray = []
	for c: String in by_cat:
		lines.append("  %s: %s" % [c, ", ".join(PackedStringArray(by_cat[c]))])
	lines.append("  색: %s (없으면 본래 색)" % "·".join(PackedStringArray((data().get("tints", {}) as Dictionary).keys())))
	lines.append("  꾸밈: %s (없어도 된다)" % "·".join(PackedStringArray((data().get("mods", {}) as Dictionary).keys())))
	return "\n".join(lines)
