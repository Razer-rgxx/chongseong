class_name CoreSession
extends RefCounted
## 핵심 고리 장면 사이에 넘기는 값(저장 안 함). 어느 상대와 겨루는지, 언덕에서 어디에 서는지.
static var foe_index: int = 0
## 언덕에 돌아올 때 설 자리(NAN이면 처음 자리).
static var spawn: Vector3 = Vector3(NAN, 0.0, 0.0)
