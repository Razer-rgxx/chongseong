class_name TurretData
extends Resource
## 마을 터렛 하나(docs/village_raid.md). 내 마을에서는 습격해 온 적을, 남의 마을에서는 약탈하러 온 영주를 막는다.

@export var id: StringName = &""
@export var display_name: String = ""
@export var desc: String = ""
@export var order: int = 0
## 시대: past(과거)·now(당대)·future(미래). 과거는 Meta.past_open(), 미래는 Meta.rift_open() 뒤에만 놓는다.
@export var era: StringName = &"now"
## 하는 일: shoot(가장 가까운 하나)·aura(둘레 모두 태움)·trap(숨었다 찌름)·wall(막힘)·blade(둘레 모두 한 번에 베고 바깥으로 민다).
@export var act: StringName = &"shoot"
## 값: 조각과 재료(재료 id → 수).
@export var cost_shards: int = 40
@export var cost_mats: Dictionary = {}
## 남의 마을에서 부술 때의 체력.
@export var hp: float = 120.0
## 칸 단위. 쇠뇌탑은 사거리, 화로·함정은 반경.
@export var reach: float = 9.0
@export var damage: float = 10.0
## 몇 초마다 한 번.
@export var interval: float = 1.2
## 맞힌 적을 미는 세기(칸/초, shoot은 터렛에서 멀어지는 쪽, blade는 바깥으로).
@export var knock: float = 0.0
## 지속 피해(화로): 화면에 맞음 신호를 보내지 않는다.
@export var burn: bool = false
## 막힘(목책): 반지름 칸.
@export var blocks: bool = false
## 안 보이다가 밟히면 드러난다(함정).
@export var hidden: bool = false
## 약탈 세기에 더하는 값.
@export var power: int = 10


const ERA_TAGS: Dictionary = {&"past": "[과거]", &"now": "[당대]", &"future": "[미래]"}


## 시대 꼬리를 붙인 이름("[당대] 쇠뇌탑").
func full_name() -> String:
	return "%s %s" % [ERA_TAGS.get(era, "[당대]"), display_name]
