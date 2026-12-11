class_name SwordDesign
extends RefCounted
## 검 디자인 숫자: 부품 번호(날·홈·날밑·장식·손잡이) + 길이·폭·휨·날 끝·재질·빛 색·오라.
## AI가 고른 숫자에, 플레이어가 쓴 글로 만든 씨앗이 마지막 비틀기를 더한다(같은 입력이라도 글이 다르면 조금씩 다르다).
## 그림은 SwordPainter(scripts/ui)가 그린다. 여기는 숫자만.

const BLADES: PackedStringArray = ["곧은 장검", "넓은 대검", "굽은 도", "톱날", "물결날", "쪼개진 쌍날", "끝이 갈라진 날", "수정 조각 날", "뼈 날", "각진 판 날",
	"낫날", "불꽃날", "이빨날", "도끼날", "깃털날", "번개날", "창날", "열쇠날"]
const FULLERS: PackedStringArray = ["없음", "한 줄", "두 줄", "빛나는 홈", "뚫린 홈", "사슬무늬", "룬 새김", "물결 홈"]
const GUARDS: PackedStringArray = ["십자", "날개", "초승달", "해살(가시 고리)", "해골", "뿔", "고리 여러 겹", "상자형", "톱니바퀴", "박쥐 날개", "S자 꼬임", "방패형", "나뭇가지"]
const ORNAMENTS: PackedStringArray = ["없음", "고리 달기", "가시 띠", "사슬", "천 자락", "떠 있는 조각", "후광", "보석", "깃털 달기", "방울", "룬 고리", "부적 종이"]
const GRIPS: PackedStringArray = ["짧은 손잡이·둥근 끝", "긴 양손 손잡이", "쇠줄 손잡이·보석 끝", "발톱이 쥔 구슬", "구슬 줄", "뼈 손잡이·가시 끝", "붕대 손잡이·술", "비늘 손잡이·용머리", "검은 가죽·고리 끝"]
const MATERIALS: PackedStringArray = ["쇠", "금", "검정", "뼈", "수정", "핏빛", "청동", "옥", "흑요석", "얼음"]
const AURAS: PackedStringArray = ["없음", "불티", "번개", "서리", "검은 연기", "빛줄기", "꽃잎", "별가루", "물방울", "독 거품", "바람결"]

## 키마다 [작은 값, 큰 값]. glow_hue는 0~359를 돈다.
const RANGE: Dictionary = {
	"blade": Vector2i(0, 17), "fuller": Vector2i(0, 7), "guard": Vector2i(0, 12), "ornament": Vector2i(0, 11),
	"grip": Vector2i(0, 8), "length": Vector2i(1, 5), "width": Vector2i(1, 5), "curve": Vector2i(-3, 3),
	"tip": Vector2i(0, 4), "mat": Vector2i(0, 9), "hilt_mat": Vector2i(0, 9), "glow_hue": Vector2i(0, 359),
	"aura": Vector2i(0, 10),
}
const KEYS: PackedStringArray = ["blade", "fuller", "guard", "ornament", "grip", "length", "width", "curve", "tip", "mat", "hilt_mat", "glow_hue", "aura"]


static func base() -> Dictionary:
	return {"blade": 0, "fuller": 1, "guard": 0, "ornament": 0, "grip": 0, "length": 3, "width": 3, "curve": 0,
		"tip": 2, "mat": 0, "hilt_mat": 0, "glow_hue": 200, "aura": 0}


static func clamp_value(key: String, v: int) -> int:
	var r: Vector2i = RANGE[key]
	if key == "glow_hue":
		return posmod(v, 360)
	return clampi(v, r.x, r.y)


## 모자란 키는 기본값, 넘는 숫자는 자른다.
static func cleaned(d: Dictionary) -> Dictionary:
	var out: Dictionary = base()
	for k: String in KEYS:
		var v: Variant = d.get(k, out[k])
		if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT:
			out[k] = clamp_value(k, int(round(float(v))))
	return out


## 쓴 글 → 씨앗(FNV-1a 32비트). 같은 글이면 늘 같은 씨앗.
static func seed_from_text(text: String) -> int:
	var h: int = 2166136261
	for b: int in text.to_utf8_buffer():
		h = ((h ^ b) * 16777619) & 0xffffffff
	return h


## 씨앗의 비트로 조금 비튼다(난수 없음). 씨앗 0이면 그대로.
static func twist(d: Dictionary, text_seed: int) -> Dictionary:
	var out: Dictionary = cleaned(d)
	if text_seed == 0:
		return out
	var bits: int = text_seed
	var step4: Array[int] = [0, -1, 1, 0]
	out["length"] = clamp_value("length", out["length"] + step4[bits & 3])
	bits >>= 2
	out["width"] = clamp_value("width", out["width"] + step4[bits & 3])
	bits >>= 2
	var step8: Array[int] = [0, 0, 0, -1, 1, 0, 0, 0]
	out["curve"] = clamp_value("curve", out["curve"] + step8[bits & 7])
	bits >>= 3
	out["tip"] = clamp_value("tip", out["tip"] + step4[bits & 3])
	bits >>= 2
	out["glow_hue"] = clamp_value("glow_hue", out["glow_hue"] + (bits & 31) - 15)
	return out


## 갤러리·적 검 만들기용: 모든 숫자를 고르게 뽑는다.
static func random(rng: RandomNumberGenerator) -> Dictionary:
	var out: Dictionary = {}
	for k: String in KEYS:
		var r: Vector2i = RANGE[k]
		out[k] = rng.randi_range(r.x, r.y)
	return out


## 사람이 읽는 한 줄(검 카드·디버그).
static func describe(d: Dictionary) -> String:
	return "%s · %s 홈 · %s 날밑 · %s · %s" % [BLADES[d["blade"]], FULLERS[d["fuller"]], GUARDS[d["guard"]], MATERIALS[d["mat"]], AURAS[d["aura"]]]
