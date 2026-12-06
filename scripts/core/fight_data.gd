class_name FightData
extends Resource
## 싸움 하나: 상대 무리가 한 명씩 나온다. 보상(주인, 새김)은 마지막 상대(우두머리)의 것. data/fights/<id>.tres

@export var id: String = ""
@export var name: String = ""
@export var foe_ids: PackedStringArray = PackedStringArray()
