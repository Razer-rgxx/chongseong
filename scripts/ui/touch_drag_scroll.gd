class_name TouchDragScroll
extends Node
## 글 칸(LineEdit)·단추는 손가락 누름을 먼저 가져가서, 그 위에서 끌면 ScrollContainer가 안 움직인다.
## 이 노드가 그 위에서 시작한 끌기를 대신 받아 스크롤한다(조금 끌면 글 칸 초점을 놓고, 단추는 손을 떼도 안 눌리게 잠깐 막는다).

const DEADZONE: float = 14.0

var _scroll: ScrollContainer
var _grips: Array[Control] = []
var _active: bool = false
var _dragging: bool = false
var _moved: float = 0.0
var _start: Vector2
## 끌기 동안 막아 둔 단추 → 원래 disabled
var _held: Dictionary = {}


func setup(scroll: ScrollContainer, grips: Array[Control]) -> TouchDragScroll:
	_scroll = scroll
	_grips = grips
	return self


func _on_grip(p: Vector2) -> bool:
	for g: Control in _grips:
		if is_instance_valid(g) and g.is_visible_in_tree() and g.get_global_rect().has_point(p):
			return true
	return false


func _input(event: InputEvent) -> void:
	if _scroll == null or not _scroll.is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var t: InputEventScreenTouch = event
		if t.index != 0:
			return
		if t.pressed:
			_active = _on_grip(t.position)
			_dragging = false
			_moved = 0.0
			_start = t.position
		else:
			if _dragging:
				get_viewport().set_input_as_handled()
				_release_buttons.call_deferred()
			_active = false
			_dragging = false
	elif event is InputEventScreenDrag and _active:
		var d: InputEventScreenDrag = event
		if d.index != 0:
			return
		_moved += d.relative.y
		if not _dragging and absf(_moved) > DEADZONE:
			_dragging = true
			var f: Control = get_viewport().gui_get_focus_owner()
			if f != null and _grips.has(f):
				f.release_focus()
			for g: Control in _grips:
				if g is BaseButton and g.get_global_rect().has_point(_start) and not _held.has(g):
					_held[g] = (g as BaseButton).disabled
					(g as BaseButton).disabled = true
			_scroll.scroll_vertical -= int(_moved)
		elif _dragging:
			_scroll.scroll_vertical -= int(d.relative.y)
		if _dragging:
			get_viewport().set_input_as_handled()


func _release_buttons() -> void:
	await get_tree().process_frame
	for b: Variant in _held:
		if is_instance_valid(b):
			(b as BaseButton).disabled = _held[b]
	_held.clear()


## 단추·글 칸이 아닌 것(판·글·그림)은 누름을 스크롤에 넘기게 한다. 다시 그린 뒤에도 불러 준다.
static func pass_through(root: Node) -> void:
	for c: Node in root.find_children("*", "Control", true, false):
		if not (c is BaseButton or c is LineEdit or c is ScrollBar):
			(c as Control).mouse_filter = Control.MOUSE_FILTER_PASS
