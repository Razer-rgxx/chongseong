class_name CoreFoeData
extends Resource
## 언덕에 꽂힌 검의 주인 한 사람(검객 혼). data/core/foes/*.tres 한 줄 = 한 사람. 시험판 FOES와 같은 첫 값.

@export var id: StringName = &""
## 언덕에서 서는 순서(작을수록 아래).
@export var order: int = 0
@export var display_name: String = ""
@export var lore: String = ""
@export var hp: float = 80.0
## 다음 행동까지의 간격(초) 최소와 최대.
@export var gap_min: float = 0.55
@export var gap_max: float = 1.05
## 행동이 무거운 베기일 확률, 무거운 베기를 드는 척으로 속일 확률.
@export_range(0.0, 1.0) var heavy_p: float = 0.1
@export_range(0.0, 1.0) var feint_p: float = 0.0
## 내 빠른 베기를 보면 받으려 할 확률, 그때 흘리기로 노릴 확률.
@export_range(0.0, 1.0) var def_p: float = 0.25
@export_range(0.0, 1.0) var parry_p: float = 0.2
## 칼을 세우고 기다린다(공격하지 않을 때 늘 받기).
@export var guard_stance: bool = false
## 무거운 베기·빠른 베기 들어 올리는 시간(초).
@export var heavy_wind: float = 0.55
@export var fast_wind: float = 0.28
## 이 사람이 주는 피해에 곱한다.
@export var dmg: float = 0.8
## 몸 색(화면).
@export var color: Color = Color(0.72, 0.63, 0.48)
## 이기면 얻는 전리품: 키(wind·iron·frost), 이름, 설명, 새겼을 때 빛 색.
@export var prize_id: StringName = &""
@export var prize_name: String = ""
@export var prize_text: String = ""
@export var prize_color: Color = Color.WHITE
