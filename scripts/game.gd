extends Node
## 자동 로드(Game). 저장 상태와 무게 표를 들고 있다. 규칙은 scripts/core/ 에 있다.

const WEIGHTS: WeightTable = preload("res://data/weights.tres")

var table: WeightTable = WEIGHTS
var state: SaveState = SaveState.new()
## 탑 화면에서 고른 싸움 방식: "trial"(검의 시련), "tower"(검의 탑 한 층), "endless"(끝없는 무리) 또는 "turn"(턴제 결투). 저장하지 않는다.
var mode: String = "tower"
## 하고 있는 검의 시련(없거나 끝났으면 새로 연다). 시련에서 얻은 것은 저장하지 않는다(끝나면 사라진다).
var gauntlet: Gauntlet = null
## 하고 있는 턴제 결투 사다리(없거나 끝났으면 새로 연다). 저장하지 않는다.
var turn_run: TurnRun = null


func _ready() -> void:
	state = SaveState.load_from()
	if state.seed_base == 0:
		# 시드의 밑값만 시계에서 한 번 정한다. 그 뒤 판마다 seed_base*1000 + 판 수.
		state.seed_base = int(Time.get_unix_time_from_system()) % 1000000 + 1


func today() -> String:
	return Time.get_date_string_from_system()


func save() -> void:
	state.save_to()


func next_seed() -> int:
	return state.seed_base * 1000 + state.battles


## 들고 싸울 검(아직 안 만들었으면 기본 검).
func current_sword() -> SwordData:
	if state.sword == null:
		return DefaultSword.make(table)
	return state.sword


## 이어 할 시련(없거나 끝났으면 지금 든 검으로 새로).
func trial() -> Gauntlet:
	if gauntlet == null or gauntlet.over:
		gauntlet = Gauntlet.new(current_sword(), next_seed(), state.crack)
	return gauntlet


## 이어 할 턴제 결투 사다리(없거나 끝났으면 지금 든 검으로 새로).
func turn_ladder() -> TurnRun:
	if turn_run == null or turn_run.over:
		turn_run = TurnRun.new(current_sword(), next_seed())
	return turn_run
