extends SceneTree
## 등반 확인(헤드리스): 발 앞에서 잡기+위로 누르고 몇 초 뒤 높이를 찍는다.
## godot --headless --path . -s scripts/debug/climb_check.gd

var _f: int = 0
var p: ShhPlayer


func _init() -> void:
	Controls.register()
	var lv := GiantLevel.new()
	root.add_child(lv)
	lv.build()
	p = ShhPlayer.new()
	root.add_child(p)



func _process(_d: float) -> bool:
	_f += 1
	if _f == 1:
		p.global_position = Vector3(3.0, 0.1, 33.2)
		p.look_at_dir(0.0, 0.25)
	if _f == 20:
		Input.action_press("grab")
		Input.action_press("move_forward")
	if _f % 30 == 0:
		print("f=%d y=%.2f z=%.2f hang=%s stamina=%.1f" % [_f, p.global_position.y, p.global_position.z, p.hanging, p.stamina])
	if _f >= 300:
		quit()
	return false
