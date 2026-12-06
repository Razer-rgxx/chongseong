class_name FoeData
extends Resource
## 상대 한 명. data/foes/<id>.tres

@export var id: String = ""
@export var name: String = ""
@export var texture: String = ""          ## 칼 그림(없으면 자리 표시 도형)
@export var hp: int = 40
@export var chips: int = 8                ## 체력을 칼의 이 빠짐 몇 개로 보일지
@export var damage: int = 1               ## 못 막으면 주인 체력 -
@export var guard_start: int = 0          ## 처음 막는 방향(0 위 1 아래 2 왼쪽 3 오른쪽)

@export_group("버릇")
@export_enum("stubborn", "rhythm", "feint", "twin", "keeper") var habit: String = "stubborn"
@export var omen_time: float = 1.0        ## 빛이 차오르는 시간
@export var omen_jitter: float = 0.15     ## 조짐 시간 흔들림(리듬은 0)
@export var heavy_chance: float = 0.3     ## 무거운 공격일 확률
@export var same_chance: float = 0.0      ## 고집: 지난 방향을 다시 고를 확률
@export var late_chance: float = 0.0      ## 리듬: 한 박자 늦을 확률
@export var beat: float = 0.0             ## 리듬: 한 박자
@export var feint_chance: float = 0.0     ## 속임수: 꺾을 확률
@export var feint_point: float = 0.55     ## 속임수: 조짐의 어디쯤에서 꺾는지

@export_group("보상")
@export var wielder_id: String = ""       ## 쓰러진 상대 쪽 주인
@export var power_name: String = ""       ## 상처에 새기는 힘
@export var power_text: String = ""
@export_enum("damage_mul", "block_slack", "omen_mul", "charge_step") var power_key: String = "damage_mul"
@export var power_value: float = 0.0
