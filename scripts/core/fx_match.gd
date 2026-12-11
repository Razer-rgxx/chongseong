class_name FxMatch
extends RefCounted
## 기술에 어울리는 이펙트 고르기(보이기만, 규칙과 상관없다).
## 원소: 기술 이름·연출 글의 낱말(없으면 검 이펙트의 원소). 하는 일: 기술 대본(때림·날림·묶음·막음·낫게·움직임·강해짐).
## AI가 기술마다 고른 이펙트도 원소나 하는 일이 크게 어긋나면 이것으로 바꾼다. 같은 검·같은 기술이면 늘 같다.

## 원소 → 낱말. 한 글자 낱말은 그 글자 하나이거나 뒤에 토씨가 붙을 때만 센다("물러나"·"피하다"는 안 센다).
const WORDS: Dictionary = {
	"불": ["불", "불꽃", "화염", "불길", "업화", "작열", "타오", "불타", "태우", "화륜", "화룡", "홍련", "잿불", "불씨", "불티"],
	"서리": ["서리", "얼음", "냉기", "빙결", "빙하", "동결", "얼어", "한기", "눈보라", "설원", "빙"],
	"번개": ["번개", "벼락", "뇌전", "뇌격", "천둥", "낙뢰", "전격", "전기", "뇌"],
	"빛": ["빛", "신성", "성스", "광휘", "섬광", "천상", "햇살", "태양", "광명", "성광", "축복", "광채"],
	"그림자": ["그림자", "어둠", "암흑", "칠흑", "심연", "흑염", "밤", "그늘"],
	"독": ["독", "맹독", "독기", "부식", "산성", "역병", "독안개"],
	"바람": ["바람", "돌풍", "질풍", "폭풍", "선풍", "풍", "태풍"],
	"물": ["물", "파도", "해일", "물결", "바다", "물방울", "격류", "수류"],
	"바위": ["바위", "대지", "땅", "지진", "암석", "돌", "산", "흙", "지각"],
	"피": ["피", "혈", "선혈", "흡혈", "핏빛", "혈풍"],
	"비전": ["마법", "비전", "마나", "주문", "룬", "마력", "마법진", "술식"],
	"꽃잎": ["꽃", "벚꽃", "꽃잎", "잎", "덩굴", "숲", "나무", "가시덤불"],
	"강철": ["강철", "칼날", "검기", "검풍", "쇠", "철", "검격", "참격"],
	"영혼": ["영혼", "혼", "유령", "망령", "원혼", "귀신", "넋"],
	"용암": ["용암", "마그마", "화산", "작열하는 돌"],
	"모래": ["모래", "사막", "먼지", "흙먼지", "모래바람"],
	"수정": ["수정", "보석", "결정", "크리스탈"],
	"별": ["별", "유성", "운석", "성좌", "은하", "우주", "별빛", "혜성"],
	"안개": ["안개", "연기", "연막", "환영", "환상", "아지랑이"],
	"황금": ["황금", "금빛", "금색", "금강"],
}
const JOSA: String = "을를이가의로에과와은는도만처"
## 모양 → [글 낱말들, 이펙트 모양 이름들]. 글에 낱말이 있으면 그 모양을 먼저 고른다.
## 모양 이름은 게임이 그리는 것은 모양 부분, 그린 것은 이름 전체와 견준다(한 글자는 똑같아야, 두 글자 이상은 들어 있으면).
const SHAPES: Array = [
	[["쌍포탑", "두 포탑"], ["쌍포탑"]],
	[["포탑", "터렛", "포대"], ["포탑", "쌍포탑"]],
	[["대포", "포격"], ["대포"]],
	[["마탑", "탑을 세"], ["마탑"]],
	[["드론", "기계 새"], ["드론"]],
	[["비검", "검을 띄", "떠도는 검", "날아다니는 검"], ["떠도는 검"]],
	[["토템", "장승"], ["토템"]],
	[["지뢰", "설치", "함정"], ["지뢰", "덫"]],
	[["수호령", "정령", "혼을 부"], ["수호령"]],
	[["소환진", "마법진"], ["소환진"]],
	[["수정탑"], ["수정탑"]],
	[["분신", "환영", "그림자 분"], ["분신"]],
	[["블랙홀", "빨아들"], ["블랙홀", "소용돌이"]],
	[["벽을", "장벽", "성벽"], ["벽"]],
	[["깃발", "군기"], ["깃발"]],
	[["내려치", "내려베", "내려찍", "내리친", "내리쳐", "내려친", "내려벤"], ["내려"]],
	[["올려치", "올려베", "올려", "치켜"], ["올려"]],
	[["찌르", "찌른", "찔러", "꿰뚫", "관통", "찌름"], ["찌르기", "창", "화살"]],
	[["가르", "갈라", "벤다", "베어", "베기", "베는", "참격", "난도"], ["참격", "베기", "난도질"]],
	[["회오리", "소용돌이", "돌며", "휩쓸", "휘몰"], ["회오리", "소용돌이"]],
	[["기둥", "솟아", "솟구", "치솟"], ["기둥", "솟구침", "솟는"]],
	[["폭발", "터지", "터뜨", "작렬", "폭파"], ["터짐", "폭발"]],
	[["쏟아", "떨어", "내리꽂", "퍼붓", "비처럼", "빗발"], ["비", "폭우", "소나기", "사선 비", "낙하", "별똥비"]],
	[["광선", "빔", "레이저", "뿜어", "내뿜"], ["광선", "숨결", "줄기"]],
	[["가시"], ["가시", "가시 줄", "가시 왕관", "가시 비", "가시덤불"]],
	[["파도", "물결", "해일", "충격파", "밀려"], ["파도", "물결", "충격파"]],
	[["고리", "원을"], ["고리"]],
	[["세워", "가로막", "방패", "막아"], ["앞 방패", "방패 막기", "신성 방패"]],
	[["감싸", "두르", "휘감"], ["몸 감싸기", "휘감기", "둥근 방벽"]],
	[["사슬", "묶어", "옭아"], ["사슬", "올가미", "휘감기"]],
	[["날개"], ["날개"]],
	[["별빛", "반짝"], ["별빛", "별똥비"]],
	[["던지", "던져", "날려", "쏘아", "쏜다"], ["구슬", "창", "화살", "원반"]],
]
## 하는 일 → 낱말(대본으로 못 정할 때)
const ACT_WORDS: Dictionary = {
	"summon": ["소환", "포탑", "터렛", "드론", "토템", "지뢰", "설치", "불러", "부른", "분신", "비검"],
	"guard": ["막", "방패", "방벽", "보호", "결계", "수호", "버티"],
	"heal": ["치유", "회복", "치료", "재생", "숨 돌리"],
	"bind": ["묶", "속박", "사슬", "멈추", "얼려", "가두", "옭아", "봉인", "기절"],
	"move": ["순간이동", "이동", "도약", "사라", "뒤로", "질주", "돌진", "그림자 걸음"],
	"aura": ["강화", "각성", "모으", "기를", "힘을", "빨라", "가속"],
}


## 글의 원소(가장 많이 나온 것, 같으면 먼저 나온 것). 없으면 "".
static func elem_of_text(text: String) -> String:
	var toks: PackedStringArray = []
	var cur: String = ""
	for ch: String in text:
		if ch in " \t\n.,!?·~-—:;\"'()[]「」『』":
			if cur != "":
				toks.append(cur)
			cur = ""
		else:
			cur += ch
	if cur != "":
		toks.append(cur)
	var best: String = ""
	var best_n: int = 0
	var best_at: int = 1 << 30
	for el: String in WORDS:
		var n: int = 0
		var first: int = 1 << 30
		for ti: int in toks.size():
			var tk: String = toks[ti]
			for w: String in WORDS[el]:
				var hit: bool = false
				if w.length() == 1:
					hit = tk == w or (tk.begins_with(w) and tk.length() <= 3 and JOSA.contains(tk.substr(1, 1)))
				else:
					hit = tk.contains(w)
				if hit:
					n += 1
					first = mini(first, ti)
					break
		if n > best_n or (n == best_n and n > 0 and first < best_at):
			best = el
			best_n = n
			best_at = first
	return best


## 기술이 하는 일: summon(가만히 있으며 되풀이하는 물체: 포탑·토템 …) · attack · shot(날려 때림) · bind · guard · heal · move · aura.
static func act_of_skill(sk: SwordData.Skill) -> String:
	var f: Dictionary = {}
	_scan(sk.run_steps(), f)
	if f.has("summon"):
		return "summon"
	if f.has("shot"):
		return "shot"
	if f.has("attack"):
		return "bind" if f.has("bind") and not f.has("big") else "attack"
	for a: String in ["bind", "guard", "heal", "move", "aura"]:
		if f.has(a):
			return a
	var txt: String = sk.name + " " + sk.text
	for a2: String in ACT_WORDS:
		for w: String in ACT_WORDS[a2]:
			if txt.contains(w):
				return a2
	return "attack"


static func _scan(steps: Array, f: Dictionary) -> void:
	for x: Variant in steps:
		if typeof(x) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = x
		var op: String = String(d.get("do", ""))
		var who: String = String(d.get("who", "me"))
		var field: String = String(d.get("field", ""))
		match op:
			"damage":
				if who in ["foe", "both", "hit"]:
					f["attack"] = true
					if typeof(d.get("n")) == TYPE_STRING or int(d.get("n", 0)) >= 3:
						f["big"] = true
			"heal":
				if who == "me":
					f["heal"] = true
			"set", "add":
				if who in ["foe", "hit"] and field in ["stun", "no_move", "no_attack", "speed", "time"]:
					f["bind"] = true
				elif who == "me" and field in ["shield", "invuln"]:
					f["guard"] = true
				elif who == "me":
					f["aura"] = true
			"move":
				if who == "me":
					f["move"] = true
				else:
					f["bind"] = true
			"spawn":
				# 스스로 무언가를 하는 물체(쏘는 포탑·따라다니는 드론·치유 토템)는 소환
				if typeof(d.get("every")) == TYPE_DICTIONARY:
					f["summon"] = true
				if d.has("toward") or absf(float(d.get("vx", 0.0))) > 0.0:
					var sub: Dictionary = {}
					if typeof(d.get("touch")) == TYPE_DICTIONARY:
						_scan((d["touch"] as Dictionary).get("steps", []), sub)
					if sub.has("attack") or sub.is_empty():
						f["shot"] = true
					else:
						f.merge(sub)
				else:
					for k: String in ["every", "touch"]:
						if typeof(d.get(k)) == TYPE_DICTIONARY:
							_scan((d[k] as Dictionary).get("steps", []), f)
		for k2: String in ["steps", "then", "else"]:
			if typeof(d.get(k2)) == TYPE_ARRAY:
				_scan(d[k2], f)


## 글에서 바라는 모양 이름들: SHAPES에서 먼저 걸린 줄(앞 줄이 더 좁은 뜻). 없으면 빈 배열.
static func shape_hints(text: String) -> PackedStringArray:
	for row: Variant in SHAPES:
		for w: String in row[0]:
			if text.contains(w):
				return PackedStringArray(row[1])
	return PackedStringArray()


## 이펙트 이름이 바라는 모양인가.
static func shape_ok(idx: int, hints: PackedStringArray) -> bool:
	var nm: String = FxCatalog.name_of(idx)
	var form: String = nm.substr(FxCatalog.elem_of(idx).length() + 1) if FxCatalog.is_proc(idx) else nm
	for h: String in hints:
		if form == h or (h.length() >= 2 and form.contains(h)):
			return true
	return false


## 하는 일에 맞는 이펙트인가.
static func fits(idx: int, act: String) -> bool:
	var a: String = FxCatalog.act_of(idx)
	var role: String = FxCatalog.role_of(idx)
	match act:
		"shot":
			return a == "attack" and role == "shot"
		"attack":
			return a == "attack" and role != "shot"
		"heal":
			return a == "heal"
		"move":
			return a == "move"
		"guard":
			return a == "guard"
		"bind":
			return a == "bind"
		"summon":
			return a == "summon"
		_:
			return a == "aura"


## 검 sw의 기술 k번 이펙트. AI가 고른 것이 맞으면 그것, 아니면 원소·하는 일이 맞는 것 중 하나(다른 기술과 겹치지 않게).
static func pick(sw: SwordData, k: int) -> int:
	if k < 0 or k >= sw.skills.size():
		return sw.fx_index()
	var sk: SwordData.Skill = sw.skills[k]
	var act: String = act_of_skill(sk)
	var el: String = elem_of_text(sk.name + " " + sk.text)
	if sk.fx >= 0 and fits(sk.fx, act) and (el == "" or FxCatalog.elem_of(sk.fx) == el):
		return sk.fx
	if el == "":
		el = elem_of_text(sw.name + " " + sw.desc)
	if el == "":
		el = FxCatalog.elem_of(sw.fx_index())
	var taken: Dictionary = {}
	for j: int in k:
		taken[pick(sw, j)] = true
	var seed: int = posmod((sw.name + "|" + sk.name).hash(), 100003)
	# 0) 원소·하는 일·모양 다 맞는 것 1) 원소·하는 일 2) 원소가 맞고 때림/안 때림만 맞는 것 3) 하는 일만 맞는 것
	var hints: PackedStringArray = shape_hints(sk.name + " " + sk.text)
	for pass_i: int in 4:
		if pass_i == 0 and hints.is_empty():
			continue
		var cand: Array[int] = []
		for i: int in FxCatalog.count():
			if taken.has(i):
				continue
			var ok: bool
			match pass_i:
				0:
					ok = FxCatalog.elem_of(i) == el and shape_ok(i, hints) and (fits(i, act) or (act == "attack" and fits(i, "shot")))
				1:
					ok = FxCatalog.elem_of(i) == el and fits(i, act)
				2:
					ok = FxCatalog.elem_of(i) == el and (FxCatalog.act_of(i) == "attack") == (act in ["attack", "shot"])
				_:
					ok = fits(i, act)
			if ok:
				cand.append(i)
		if not cand.is_empty():
			return cand[seed % cand.size()]
	return sw.fx_index()
