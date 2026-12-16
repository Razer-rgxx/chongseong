class_name Stamina
extends RefCounted
## 스태미나 증감(노드 없음). 매달리면 줄고, 서 있으면 차고, 0이면 미끄러진다.

## 한 걸음 뒤의 값. hanging: 매달림, resting: 바닥에 서 있음(둘 다 아니면 그대로).
static func step(value: float, dt: float, hanging: bool, resting: bool) -> float:
	if hanging:
		value -= Tuning.STAMINA_HANG_COST * dt
	elif resting:
		value += Tuning.STAMINA_REST_GAIN * dt
	return clampf(value, 0.0, Tuning.STAMINA_MAX)


static func should_slip(value: float) -> bool:
	return value <= 0.0


## 다시 잡을 수 있나(미끄러진 직후 바로 또 매달리는 것을 막는다).
static func can_grab(value: float) -> bool:
	return value >= Tuning.STAMINA_REGRAB_MIN
