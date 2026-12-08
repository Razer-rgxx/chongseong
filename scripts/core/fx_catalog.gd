class_name FxCatalog
extends RefCounted
## 이펙트 500개 목록(assets/fx/catalog.json, tools/art/fx_pack.py가 만든다): 한국어 이름 · 기본 효과 · 다시 칠한 색.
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


## 색 이름 → 어두움→밝음 색 5개(없으면 빈 배열 = 본래 색).
static func ramp(tint: String) -> PackedColorArray:
	var out: PackedColorArray = []
	for h: Variant in (data().get("tints", {}) as Dictionary).get(tint, []):
		out.append(Color(String(h)))
	return out


## 이름으로 찾는다: 똑같은 이름 → 띄어쓰기 무시 → 기본 효과 이름이 들어 있으면 그 효과(색 낱말도 맞으면 그 색). 못 찾으면 -1.
static func find(text: String) -> int:
	data()
	var t: String = text.strip_edges()
	if _by_name.has(t):
		return _by_name[t]
	var flat: String = t.replace(" ", "")
	for nm: String in _by_name:
		if nm.replace(" ", "") == flat:
			return _by_name[nm]
	# 가장 긴 기본 효과 이름이 든 것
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
	var first: int = -1
	for i: int in count():
		var e: Dictionary = effect(i)
		if int(e["base"]) != best:
			continue
		if first < 0:
			first = i
		var tint: String = String(e["tint"])
		if tint != "" and flat.begins_with(tint):
			return i
	return first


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
		if int(e["base"]) != bi:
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


## AI에게 줄 목록: 갈래마다 "기본 효과[색, 색…]". 이름은 "색 효과"(본래 색이면 효과 이름만).
static func prompt_list() -> String:
	var bases: Array = data().get("bases", [])
	var tints: Array = []
	for b: Variant in bases:
		tints.append([])
	for i: int in count():
		var e: Dictionary = effect(i)
		(tints[int(e["base"])] as Array).append(String(e["tint"]) if String(e["tint"]) != "" else "본래")
	var by_cat: Dictionary = {}
	for bi: int in bases.size():
		var c: String = String(bases[bi]["cat"])
		if not by_cat.has(c):
			by_cat[c] = []
		(by_cat[c] as Array).append("%s[%s]" % [String(bases[bi]["ko"]), "·".join(PackedStringArray(tints[bi]))])
	var lines: PackedStringArray = []
	for c: String in by_cat:
		lines.append("  %s: %s" % [c, ", ".join(PackedStringArray(by_cat[c]))])
	return "\n".join(lines)
