class_name TplQuestTracker
extends PanelContainer
## 퀘스트(할 일) 추적 줄: 화면 오른쪽 가장자리에 제목 한 줄만. 판 없이 옅은 그늘과 왼쪽 금빛 줄, 마름모 하나.
## 두 번 클릭·두 번 터치하면 마름모 하나로 접히고, 다시 두 번 누르면 편다. 경고(alert)가 있으면 붉은 줄로 바뀐다.
## 다른 UI를 가리지 않게 화면 높이의 y_ratio에 붙는다(지도 창 아래, 아래쪽 카드 위가 보통 비어 있다).
##
## 쓰는 법:  var q := TplQuestTracker.make(hud)
##          q.set_title("문지기와 이야기하기")   …   q.done_flash()
##          q.folded_changed.connect(func(f): 저장)

signal folded_changed(folded: bool)

const RED := Color(0.92, 0.28, 0.22)

@export var y_ratio: float = 0.44
@export var margin_right: float = 14.0
@export var font_size: int = 15
@export var title_color: Color = Color(0.95, 0.86, 0.66)
@export var line_color: Color = Color(0.78, 0.64, 0.4)

var folded: bool = false
var _gem: Control
var _title: Label
var _alert: String = ""
var _flash: ColorRect


static func make(parent: Node) -> TplQuestTracker:
	var q := TplQuestTracker.new()
	parent.add_child(q)
	return q


## 트리에 붙기 전에도 set_title 등을 부를 수 있게 만들 때 짓는다.
func _init() -> void:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.02, 0.016, 0.012, 0.5)
	st.border_color = Color(line_color, 0.7)
	st.border_width_left = 2
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 5
	st.content_margin_bottom = 5
	add_theme_stylebox_override("panel", st)
	mouse_filter = Control.MOUSE_FILTER_STOP
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_top = y_ratio
	anchor_bottom = y_ratio
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	_gem = Control.new()
	_gem.custom_minimum_size = Vector2(12, 18)
	_gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gem.draw.connect(func() -> void:
		var c := Vector2(6, 9)
		var r: float = 5.0
		_gem.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), RED if _alert != "" else line_color))
	row.add_child(_gem)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", font_size)
	_title.add_theme_color_override("font_color", title_color)
	row.add_child(_title)
	_flash = ColorRect.new()
	_flash.color = Color(1.0, 0.82, 0.45, 0.0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)
	gui_input.connect(_on_input)
	_refresh()


func set_title(t: String) -> void:
	_title.text = t
	_refresh()


## 경고 줄(빈 글이면 끈다). 있으면 제목 대신 붉게.
func set_alert(t: String) -> void:
	_alert = t
	_refresh()


func set_folded(f: bool) -> void:
	if folded == f:
		return
	folded = f
	folded_changed.emit(f)
	_refresh()


## 단계를 끝냈을 때 한 번 번쩍인다.
func done_flash() -> void:
	_flash.color.a = 0.55
	create_tween().tween_property(_flash, "color:a", 0.0, 0.9)


func _on_input(ev: InputEvent) -> void:
	var twice: bool = (ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).double_click) \
			or (ev is InputEventScreenTouch and (ev as InputEventScreenTouch).pressed and (ev as InputEventScreenTouch).double_tap)
	if twice:
		set_folded(not folded)
		accept_event()


func _refresh() -> void:
	if _title == null:
		return
	_title.visible = not folded and (_title.text != "" or _alert != "")
	if _alert != "":
		_title.text = _alert
		_title.add_theme_color_override("font_color", RED)
	else:
		_title.add_theme_color_override("font_color", title_color)
	modulate.a = 0.7 if folded else 1.0
	_gem.queue_redraw()
	_fit.call_deferred()


## 글자 폭이 정해진 뒤 오른쪽 끝에 붙인다(오른쪽으로 넘쳐 잘리지 않게).
func _fit() -> void:
	var w: float = get_combined_minimum_size().x
	offset_right = -margin_right
	offset_left = -margin_right - w
	size.x = w
	_flash.size = size
