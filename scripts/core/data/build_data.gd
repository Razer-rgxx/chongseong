class_name BuildData
extends Resource
## 언덕 빌드 쌓기(docs/hill_build.md): 각인 36종을 여섯 갈래로 묶고, 같은 갈래가 2·4·6개면 단계가 켜진다.
## 갈래의 각인 목록은 data/inscriptions의 key(한국어)다. 수치는 모두 칸·초·배수.
## 피해 배수(…_mult)는 쥔 검의 한 번 휘두르기 피해(Powers.stats().dmg)에 곱한다.

## 갈래 id(순서가 화면 순서다).
@export var schools: PackedStringArray = PackedStringArray(["edge", "blood", "element", "wind", "iron", "hunt"])
@export var names: PackedStringArray = PackedStringArray(["칼날", "피", "원소", "바람", "쇠", "사냥"])
## 화면 색(BuildBar.COLORS와 같은 값).
@export var colors: PackedColorArray = PackedColorArray([Color(0.86, 0.88, 0.9), Color(0.82, 0.16, 0.14), Color(1.0, 0.56, 0.2), Color(0.52, 0.86, 0.72), Color(0.5, 0.64, 0.84), Color(0.7, 0.54, 0.94)])
## 갈래 → 각인 key 여섯.
@export var members: Dictionary = {
	"edge": PackedStringArray(["날", "긴 날", "넓은 날", "꿰뚫기", "무리 베기", "무거움"]),
	"blood": PackedStringArray(["출혈", "흡혈", "피의 값", "처형", "마지막 일격", "광기"]),
	"element": PackedStringArray(["불씨", "서리", "번개", "새벽", "연격", "거인 베기"]),
	"wind": PackedStringArray(["가벼움", "날랜 발", "돌진 베기", "잔상", "바꿔 쥐기", "가벼운 손"]),
	"iron": PackedStringArray(["단단함", "막기", "가시", "버팀", "밀쳐내기", "숫돌"]),
	"hunt": PackedStringArray(["사냥", "첫 타", "등 뒤", "망령 베기", "행운", "투박함"]),
}
## 갈래 → 단계(2, 4, 6)마다 켜지는 것의 글(가운뎃점을 쓰지 않는다).
@export var tier_text: Dictionary = {
	"edge": PackedStringArray(["세 번째 베기마다 검기가 앞으로 날아간다", "검기가 두 갈래로 날아간다", "베기 사거리 30% 늘고 검기가 꿰뚫는다"]),
	"blood": PackedStringArray(["쓰러뜨리면 체력 2", "체력 절반 아래면 피해 25% 더", "쓰러뜨린 적이 피로 터져 둘레를 친다"]),
	"element": PackedStringArray(["맞힌 적이 3초 동안 탄다", "타던 적이 쓰러지면 터진다", "다섯 번째 베기마다 번개가 셋을 잇는다"]),
	"wind": PackedStringArray(["구르기 쉬는 시간 30% 줄어든다", "구르며 지난 자리를 벤다", "구른 뒤 1초 안 다음 베기가 치명타"]),
	"iron": PackedStringArray(["반격하면 충격파가 퍼진다", "받는 피해 20% 줄어든다", "반격하면 둘레 적이 모두 기절한다"]),
	"hunt": PackedStringArray(["쓰러뜨리면 다음 베기 피해 50% 더", "정예와 우두머리에게 피해 30% 더", "연쇄 3마다 분신이 한 번 벤다"]),
}
## 단계 문턱.
@export var tiers: PackedInt32Array = PackedInt32Array([2, 4, 6])

@export_group("새김")
## 영주 몸에 새길 수 있는 각인 수(판 동안).
@export var max_marks: int = 6
## 한 번에 보이는 각인 수(그중 하나는 지금 가장 많은 갈래).
@export var offer_count: int = 3

@export_group("칼날")
## 몇 번째 휘두르기마다 검기(2단계).
@export var wave_every: int = 3
@export var wave_mult: float = 0.6
## 검기 빠르기(칸/초)·거리(칸)·폭(칸).
@export var wave_speed: float = 14.0
@export var wave_dist: float = 4.5
@export var wave_width: float = 1.1
## 4단계 두 갈래가 벌어지는 각도(도, 가운데에서 한쪽).
@export var wave_spread_deg: float = 12.0
## 6단계 베기 사거리 배수.
@export var edge_reach: float = 1.3

@export_group("피")
@export var blood_heal: float = 2.0
## 4단계: 체력이 이 몫 아래면 피해 배수.
@export var blood_low_hp: float = 0.5
@export var blood_low_dmg: float = 1.25
## 6단계: 쓰러뜨린 적의 피 터짐(반경 칸, 피해 배수).
@export var blood_burst_radius: float = 2.2
@export var blood_burst_mult: float = 0.5

@export_group("원소")
## 2단계 화상: 시간(초)·초당 피해(휘두르기 피해에 곱한다).
@export var burn_time: float = 3.0
@export var burn_dps_mult: float = 0.25
## 화면에 불꽃을 다시 알리는 틈(초).
@export var burn_fx_every: float = 0.25
## 4단계 터짐(반경 칸, 피해 배수).
@export var blast_radius: float = 2.2
@export var blast_mult: float = 0.8
## 6단계 번개: 몇 번째 휘두르기마다, 몇 명, 잇는 거리(칸), 피해 배수.
@export var bolt_every: int = 5
@export var bolt_count: int = 3
@export var bolt_range: float = 7.0
@export var bolt_mult: float = 0.7

@export_group("바람")
@export var dash_cd_mult: float = 0.7
## 4단계 구르며 벰(피해 배수, 몸 둘레 칸).
@export var dash_cut_mult: float = 0.6
@export var dash_cut_radius: float = 0.9
## 6단계 치명: 구른 뒤 이 초 안의 다음 베기 피해 배수.
@export var crit_window: float = 1.0
@export var crit_mult: float = 2.0

@export_group("쇠")
@export var shock_radius: float = 2.8
@export var shock_mult: float = 0.6
@export var shock_knock: float = 1.0
@export var iron_taken: float = 0.8
@export var stun_radius: float = 3.5
@export var stun_time: float = 1.5

@export_group("사냥")
@export var hunt_next: float = 1.5
@export var hunt_elite: float = 1.3
## 6단계 분신: 연쇄 몇마다, 찾는 거리(칸), 판정 반경(칸), 피해 배수.
@export var ghost_every: int = 3
@export var ghost_range: float = 7.0
@export var ghost_radius: float = 1.4
@export var ghost_mult: float = 1.2


func school_of(key: String) -> String:
	for s in members:
		if (members[s] as PackedStringArray).has(key):
			return s
	return ""


func name_of(school: String) -> String:
	var i: int = schools.find(school)
	return names[i] if i >= 0 else school


func color_of(school: String) -> Color:
	var i: int = schools.find(school)
	return colors[i] if i >= 0 and i < colors.size() else Color.WHITE


## 그 갈래가 n개에 닿을 때 켜지는 글(문턱이 아니면 "").
func unlock_text(school: String, n: int) -> String:
	var i: int = tiers.find(n)
	if i < 0 or not tier_text.has(school):
		return ""
	var t: PackedStringArray = tier_text[school]
	return t[i] if i < t.size() else ""
