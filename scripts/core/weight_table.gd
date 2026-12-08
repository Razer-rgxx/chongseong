class_name WeightTable
extends Resource
## 규칙 낱말마다 숫자 범위와 무게 점수. 값은 data/weights.tres 에 둔다.
## effects[낱말] = {"min", "max", "per", "neg_per"(self_hp 음수일 때), "fixed"(숫자 없는 낱말)}
## costs[낱말]   = {"min", "max", "per", "fixed", "table"(n별 점수, daily_limit)}

@export var effects: Dictionary = {}
@export var costs: Dictionary = {}
## 효과 점수와 대가 점수가 이만큼 안이면 맞았다고 본다.
@export var tolerance: float = 1.5
## 일반 효과 점수의 위(넘으면 효과 숫자를 줄인다). win_now는 따로.
@export var max_effect_score: float = 22.0
## 대가가 모자랄 때 후보 하나에 더 붙일 수 있는 낱말 수.
@export var max_extra_costs: int = 2
## 효과가 아주 약해도 대가는 이만큼은 붙는다.
@export var min_cost_score: float = 2.0


func effect_range(word: String) -> Vector2i:
	var d: Dictionary = effects.get(word, {})
	return Vector2i(int(d.get("min", 1)), int(d.get("max", 1)))


func cost_range(word: String) -> Vector2i:
	var d: Dictionary = costs.get(word, {})
	return Vector2i(int(d.get("min", 1)), int(d.get("max", 1)))


func effect_points(word: String, n: int) -> float:
	var d: Dictionary = effects.get(word, {})
	if d.has("fixed"):
		return float(d["fixed"])
	if n < 0:
		return float(n) * float(d.get("neg_per", d.get("per", 1.0)))
	return float(n) * float(d.get("per", 1.0))


func cost_points(word: String, n: int) -> float:
	var d: Dictionary = costs.get(word, {})
	if d.has("fixed"):
		return float(d["fixed"])
	if d.has("table"):
		var tb: Array = d["table"]
		return float(tb[clampi(n - int(d.get("min", 1)), 0, tb.size() - 1)])
	return float(n) * float(d.get("per", 1.0))
