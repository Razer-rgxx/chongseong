class_name DragInput
extends RefCounted
## 틱마다 규칙에 넘기는 입력 하나. 위치는 1280x720 화면 좌표.

var down: bool = false     ## 누르고 있나(좌클릭, 터치)
var pos: Vector2 = Vector2.ZERO
var charge: bool = false   ## 모으기(우클릭, Space)를 누르고 있나
var swap: int = -1         ## 이 틱에 교대할 주인 번호(내 턴에만, -1 없음)


static func make(p_down: bool, p_pos: Vector2, p_charge: bool = false, p_swap: int = -1) -> DragInput:
	var i := DragInput.new()
	i.swap = p_swap
	i.down = p_down
	i.pos = p_pos
	i.charge = p_charge
	return i
