class_name WielderData
extends Resource
## 나를 쥔 주인(손). data/wielders/<id>.tres

@export var id: String = ""
@export var name: String = ""
@export_multiline var desc: String = ""
@export var color: Color = Color("#d9c3a5")
@export var hp: int = 5
@export var damage_mul: float = 1.0       ## 베기 피해 배수
@export var base_slash_add: float = 0.0   ## 기본 베기 시간 +
@export var parry_add: float = 0.0        ## 튕김 창 +
@export var wobble: float = 0.0           ## 긋기 끝점 흔들림(픽셀)
@export var block_slack_add: float = 0.0  ## 막기 판정 +
@export var charge_add: float = 0.0       ## 모으기 한 칸 +
