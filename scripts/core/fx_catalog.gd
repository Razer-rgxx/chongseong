class_name FxCatalog
extends RefCounted
## 이펙트 2000개 목록(assets/fx/catalog.json, tools/art/fx_pack.py가 만든다). 다시 칠하기·꾸밈 없이 모두 모양이 다르다:
##   그린 것 114개(pixelfx(patch-gg/pixelfx, MIT)로 구운 시트, 이름 = 효과 이름)
##   게임이 그리는 것(FxProc): 원소 20가지 × 모양, 이름 = "원소 모양"(예: 불 고리, 서리 세 기둥)
## 이펙트마다 원소(elem)·하는 일(act: attack·bind·guard·heal·aura·move)·놓는 자리(role)가 있다(FxMatch가 기술에 맞춰 고른다).
## 규칙(싸움)은 이펙트를 모른다 — 보이는 것만 정한다.

const PATH: String = "res://assets/fx/catalog.json"
const DEFAULT_NAME: String = "칼날 베기"
## 예전 저장(fx_kind) → 효과 이름
const LEGACY: Dictionary = {"slash": "칼날 베기", "burst": "작은 폭발", "beam": "비전 광선", "rain": "별똥비", "swirl": "불 회오리"}

static var _data: Dictionary = {}
static var _by_name: Dictionary = {}
static var _by_flat: Dictionary = {}
static var _proc_base: Dictionary = {}
static var _forms: Dictionary = {}   # 모양 이름 → 그 모양 이펙트 번호들


static func data() -> Dictionary:
	if _data.is_empty() and FileAccess.file_exists(PATH):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if typeof(d) == TYPE_DICTIONARY:
			_data = d
			for i: int in (_data["effects"] as Array).size():
				var e: Dictionary = _data["effects"][i]
				var ko: String = String(e["ko"])
				_by_name[ko] = i
				_by_flat[ko.replace(" ", "")] = i
				if e.has("proc"):
					var form: String = ko.substr(String(e["elem"]).length() + 1)
					if not _forms.has(form):
						_forms[form] = []
					(_forms[form] as Array).append(i)
	return _data


static func count() -> int:
	return (data().get("effects", []) as Array).size()


static func effect(i: int) -> Dictionary:
	var e: Array = data().get("effects", [])
	return e[clampi(i, 0, e.size() - 1)] if not e.is_empty() else {}


static func name_of(i: int) -> String:
	return String(effect(i).get("ko", ""))


## 게임이 그리는 이펙트인가.
static func is_proc(i: int) -> bool:
	return effect(i).has("proc")


static func elem_of(i: int) -> String:
	return String(effect(i).get("elem", ""))


static func act_of(i: int) -> String:
	return String(effect(i).get("act", "attack"))


static func role_of(i: int) -> String:
	return String(effect(i).get("role", "hit"))


## 그림 정보: 그린 것은 시트(key·칸·기준점…), 게임이 그리는 것은 proc(꼴·숫자)과 원소 색·그림 칸.
static func base_of(i: int) -> Dictionary:
	var e: Dictionary = effect(i)
	if e.is_empty():
		return {}
	if not e.has("proc"):
		return (data()["bases"] as Array)[int(e["base"])]
	var k: int = clampi(i, 0, count() - 1)
	if not _proc_base.has(k):
		var spec: Dictionary = e["proc"]
		var box: Dictionary = (data().get("shapes", {}) as Dictionary).get(String(spec["shape"]), {"w": 160, "h": 160})
		var w: float = float(box["w"])
		var h: float = float(box["h"])
		var ground: bool = float(spec.get("ground", 0)) > 0.0
		_proc_base[k] = {"ko": String(e["ko"]), "role": String(e["role"]), "w": w, "h": h,
			"pivot": [w * 0.5, h if ground else h * 0.5], "proc": spec, "seed": int(e.get("seed", k)),
			"elem": (data().get("elems", {}) as Dictionary).get(String(e["elem"]), {})}
	return _proc_base[k]


## 원소 이름들(목록 순서).
static func elems() -> PackedStringArray:
	return PackedStringArray((data().get("elems", {}) as Dictionary).keys())


## 이름으로 찾는다: 똑같은 이름 → 띄어쓰기 무시 → 목록 이름이 들어 있으면 가장 긴 것 → 모양 이름(+원소 낱말) → 못 찾으면 -1.
## 예전 저장 이름("핏빛 서리 폭발", "거대한 낙뢰")은 든 효과 이름으로 찾아진다.
static func find(text: String) -> int:
	data()
	var t: String = text.strip_edges()
	if _by_name.has(t):
		return _by_name[t]
	var flat: String = t.replace(" ", "")
	if flat.is_empty():
		return -1
	if _by_flat.has(flat):
		return _by_flat[flat]
	var best: int = -1
	var best_len: int = 1
	for nm: String in _by_flat:
		if nm.length() > best_len and flat.contains(nm):
			best = _by_flat[nm]
			best_len = nm.length()
	if best >= 0:
		return best
	# 모양 이름이 들었으면 그 모양 중 원소가 맞는 것(없으면 첫 것)
	var form: String = ""
	for f: String in _forms:
		if flat.contains(f.replace(" ", "")) and f.length() > form.length():
			form = f
	if form != "":
		var el: String = FxMatch.elem_of_text(t)
		for i: Variant in _forms[form]:
			if elem_of(int(i)) == el:
				return int(i)
		return int((_forms[form] as Array)[0])
	return -1


## 예전 저장(fx_kind·fx_hue): 그 효과(색은 이제 없다).
static func from_legacy(kind: String, _hue: int) -> int:
	return maxi(0, find(String(LEGACY.get(kind, DEFAULT_NAME))))


## AI에게 줄 목록: 그린 것은 갈래마다 이름, 게임이 그리는 것은 원소와 모양(이름 = "원소 모양").
static func prompt_list() -> String:
	var by_cat: Dictionary = {}
	for i: int in count():
		if is_proc(i):
			continue
		var c: String = String(base_of(i)["cat"])
		if not by_cat.has(c):
			by_cat[c] = []
		(by_cat[c] as Array).append(name_of(i))
	var lines: PackedStringArray = []
	for c: String in by_cat:
		lines.append("  %s: %s" % [c, ", ".join(PackedStringArray(by_cat[c]))])
	data()
	lines.append("  게임이 그리는 것(이름 = \"원소 모양\", 예: 불 고리, 서리 세 기둥, 그림자 사슬)")
	lines.append("    원소: %s" % ", ".join(elems()))
	lines.append("    모양: %s" % ", ".join(PackedStringArray(_forms.keys())))
	return "\n".join(lines)
