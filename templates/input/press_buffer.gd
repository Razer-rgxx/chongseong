class_name TplPressBuffer
extends RefCounted
## 선입력: 누른 순간부터 window초 동안 "눌렀다"로 남겨, 게임이 받아 줄 수 있는 때(휘두르기가 끝난 틱 등)에 쓰이게 한다.
## 받아 줬으면 바로 비운다. 공격·구르기·점프처럼 "눌렀는데 씹혔다"가 생기는 입력에 쓴다.
##
## 쓰는 법:  var atk := TplPressBuffer.new()
##          _input:  if ev.is_action_pressed("attack"): atk.press(0.15)
##          틱마다:  var ok := try_attack(atk.on());  atk.end_tick(dt, ok)

var left: float = 0.0


func press(window: float) -> void:
	left = maxf(window, 0.0)


func on() -> bool:
	return left > 0.0


func end_tick(dt: float, consumed: bool) -> void:
	left = 0.0 if consumed else maxf(0.0, left - dt)
