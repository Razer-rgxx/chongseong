class_name FallRules
extends RefCounted
## 낙하 높이 판정(노드 없음). 잠 게이지 반영은 다음 단계, 지금은 높이 측정과 등급만.

enum Kind { NONE, THUD, STUN }

## 떨어진 높이(m) = 공중에서 가장 높았던 y - 착지 y. 음수는 0.
static func drop_height(peak_y: float, land_y: float) -> float:
	return maxf(0.0, peak_y - land_y)


static func classify(drop: float) -> int:
	if drop >= Tuning.FALL_STUN_MIN:
		return Kind.STUN
	if drop >= Tuning.FALL_THUD_MIN:
		return Kind.THUD
	return Kind.NONE


static func kind_name(k: int) -> String:
	return ["없음", "쿵", "기절"][clampi(k, 0, 2)]
