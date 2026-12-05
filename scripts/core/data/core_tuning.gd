class_name CoreTuning
extends Resource
## 핵심 고리(내 검 한 자루, docs/core_loop.md)의 결투·대장간 수치. data/core/tuning.tres 한 장.
## 시험판(hill/index.html)의 ME·SCAR·FORGE_STRIKES·LV_DMG와 맞춘 첫 값이라 테스트하며 바뀐다. 시간은 초.

@export_group("내 몸과 칼")
@export var me_hp: float = 100.0
@export var fast_wind: float = 0.24
@export var fast_rec: float = 0.3
@export var fast_dmg: float = 10.0
## 이 시간(초) 이상 누르고 있다 떼면 무거운 베기.
@export var heavy_charge: float = 0.3
@export var heavy_wind: float = 0.22
@export var heavy_rec: float = 0.55
@export var heavy_dmg: float = 24.0
## 칼 +1마다 내 피해가 이만큼(비율) 늘어난다.
@export var lv_dmg: float = 0.07

@export_group("받기와 흘리기")
## 맞기 직전 이 시간(초) 안에 받기를 눌렀으면 흘리기.
@export var parry_window: float = 0.18
## 흘리기를 당한 쪽이 휘청이는 시간.
@export var stagger: float = 0.75
## 무거운 베기가 받기를 깰 때 받은 쪽이 휘청이는 시간(서리가 있으면 서리 값).
@export var guard_break_stag: float = 0.8
@export var guard_break_stag_frost: float = 1.1
## 무거운 베기에 맞은 쪽이 휘청이는 시간(서리가 있으면 서리 값).
@export var heavy_hit_stag: float = 0.45
@export var heavy_hit_stag_frost: float = 1.0
## 상대의 무거운 베기를 내가 받았을 때 내 자세가 깨져 휘청이는 시간(철벽이 있으면 안 깨진다).
@export var heavy_blocked_stag: float = 0.6
## 바람: 빠른 베기 들어 올리는 시간에 곱한다.
@export var wind_fast_mult: float = 0.75

@export_group("상대 버릇 공통")
## 결투 시작 뒤 상대가 처음 움직이기까지.
@export var first_gap: float = 1.2
## 상대가 내 빠른 베기를 받거나 흘리려고 반응하는 때: 받는 시간은 들어 올리는 시간의 이 비율 앞서고,
## 흘리려는 상대는 맞기 (최소 + 0~범위)초 앞에서 받기를 누른다. 받기는 이 시간 뒤에 푼다.
@export var react_lead_frac: float = 0.8
@export var react_parry_lead_min: float = 0.03
@export var react_parry_lead_range: float = 0.12
@export var react_hold: float = 0.25
## 드는 척: 무거운 베기 들어 올리는 시간에 곱하는 값, 그 뒤 빠르게 베는 시간(빠른 베기 들어 올리기에 곱).
@export var feint_wind_mult: float = 0.55
@export var feint_fast_mult: float = 0.7

@export_group("상처")
@export var max_scars: int = 7
## 상처가 생기는 자리(0 칼자루 쪽 ~ 1 칼끝 쪽)의 범위. 이 안에서 고른다.
@export var scar_p_min: float = 0.25
@export var scar_p_max: float = 0.93
## 이만큼보다 가까운 자리에 또 받으면 새 상처 대신 그 자리가 금이 된다.
@export var scar_merge: float = 0.08
## 상처마다 알맞은 힘 칸(0~1). 너무 약하면 덜 펴지고(휨은 그대로) 너무 세면 나빠진다.
@export var nick_lo: float = 0.38
@export var nick_hi: float = 0.66
@export var bend_lo: float = 0.70
@export var bend_hi: float = 0.95
@export var crack_lo: float = 0.12
@export var crack_hi: float = 0.34

@export_group("대장간")
## 담금질까지 망치질 수.
@export var forge_strikes: int = 3
## 이보다 약하게 끌었다 놓으면 망치질로 치지 않는다.
@export var forge_min_power: float = 0.05
## 너무 세게 친 금이 번지는 자리 이동(칼 길이 비율)과 번질 수 있는 가장 끝.
@export var crack_spread: float = 0.07
@export var crack_p_cap: float = 0.95


func scar_range(kind: StringName) -> Vector2:
	match kind:
		&"nick":
			return Vector2(nick_lo, nick_hi)
		&"bend":
			return Vector2(bend_lo, bend_hi)
		&"crack":
			return Vector2(crack_lo, crack_hi)
	return Vector2(0.4, 0.6)


static func scar_name(kind: StringName) -> String:
	match kind:
		&"nick":
			return "이 빠짐"
		&"bend":
			return "휨"
		&"crack":
			return "금"
	return "상처"
