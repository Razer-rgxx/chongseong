class_name TplModalDim
extends ColorRect
## 창 뒤 화면을 흐리고 어둡게 하는 판(blur_dim.gdshader). 창(Control)을 이 판의 자식으로 넣으면 된다.
## open()은 0.2초에 걸쳐 흐려지고, 열린 동안 다른 CanvasLayer(HUD·지도·안내)를 숨겼다가 닫으면 되돌린다.
##
## 쓰는 법:
##   var dim := TplModalDim.make(hud_layer)   # CanvasLayer나 전체 화면 Control
##   dim.add_child(my_window)
##   dim.open()   …   dim.close()

const SHADER: Shader = preload("res://templates/ui/blur_dim.gdshader")

@export var fade_time: float = 0.2
@export var hide_other_layers: bool = true   ## 열린 동안 다른 CanvasLayer를 숨긴다
@export var keep_layers_from: int = 90       ## 이 번호 이상의 CanvasLayer(콘솔·불러오기 화면)는 그대로 둔다

var _hidden: Array = []


static func make(parent: Node) -> TplModalDim:
	var d := TplModalDim.new()
	d.set_anchors_preset(Control.PRESET_FULL_RECT)
	d.mouse_filter = Control.MOUSE_FILTER_STOP
	var m := ShaderMaterial.new()
	m.shader = SHADER
	d.material = m
	d.visible = false
	parent.add_child(d)
	return d


func open() -> void:
	if visible:
		return
	if hide_other_layers:
		_hide_others()
	visible = true
	var sm := material as ShaderMaterial
	sm.set_shader_parameter("dim", 0.0)
	create_tween().tween_method(func(v: float) -> void: sm.set_shader_parameter("dim", v), 0.0, 1.0, fade_time).set_ease(Tween.EASE_OUT)


func close() -> void:
	visible = false
	for n in _hidden:
		if is_instance_valid(n):
			n.visible = true
	_hidden.clear()


func _hide_others() -> void:
	var mine: CanvasLayer = null
	var p: Node = get_parent()
	while p != null and mine == null:
		mine = p as CanvasLayer
		p = p.get_parent()
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
		var l := n as CanvasLayer
		if l != mine and l.visible and l.layer < keep_layers_from:
			l.visible = false
			_hidden.append(l)
	if mine != null:   # 같은 층의 다른 것(체력 막대 등)도
		for c in mine.get_children():
			if c != self and c is CanvasItem and (c as CanvasItem).visible and not is_ancestor_of(c):
				(c as CanvasItem).visible = false
				_hidden.append(c)
