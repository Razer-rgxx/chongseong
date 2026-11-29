class_name TplCompassBand
extends Control
## 위쪽 방향 띠: 목표가 눈앞 기준 어느 쪽인지 마름모로, 뒤쪽이면 가장자리 쐐기로, 옆에 거리(m)를 적는다.
## 3D 카메라 앞 방향과 목표 위치(월드 좌표)만 있으면 된다.
##
## 쓰는 법:  var c := TplCompassBand.make(hud)
##          매 프레임: c.set_target(player.global_position, goal_pos)   (없으면 c.clear())

@export var width: float = 360.0
@export var band_height: float = 30.0
@export var top: float = 58.0
@export var color: Color = Color(0.95, 0.86, 0.66)
@export var line_color: Color = Color(0.78, 0.64, 0.4)
@export var danger: bool = false   ## 참이면 붉게

var _from: Vector3 = Vector3.ZERO
var _to: Vector3 = Vector3.INF


static func make(parent: Node) -> TplCompassBand:
	var c := TplCompassBand.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	c.offset_left = -c.width / 2.0
	c.offset_right = c.width / 2.0
	c.offset_top = c.top
	c.offset_bottom = c.top + c.band_height
	return c


func set_target(from: Vector3, to: Vector3) -> void:
	_from = from
	_to = to
	queue_redraw()


func clear() -> void:
	_to = Vector3.INF
	queue_redraw()


## 목표가 눈앞에서 얼마나 돌아 있나(라디안, 오른쪽 +). 없으면 INF.
func bearing() -> float:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if _to == Vector3.INF or cam == null:
		return INF
	var f: Vector3 = -cam.global_transform.basis.z
	var d: Vector3 = _to - _from
	if Vector2(d.x, d.z).length() < 0.01:
		return 0.0
	return wrapf(atan2(d.x, -d.z) - atan2(f.x, -f.z), -PI, PI)


func _draw() -> void:
	var b: float = bearing()
	if b == INF:
		return
	var w: float = size.x
	var cx: float = w / 2.0
	draw_rect(Rect2(0, 0, w, band_height), Color(0.02, 0.016, 0.012, 0.6))
	draw_line(Vector2(0, band_height - 1), Vector2(w, band_height - 1), Color(line_color, 0.45), 1.0)
	draw_line(Vector2(cx, 2), Vector2(cx, 9), Color(line_color, 0.6), 1.0)
	var x: float = cx + clampf(b / (PI / 2.0), -1.0, 1.0) * (cx - 14.0)
	var y: float = band_height * 0.5
	var col := Color(0.92, 0.28, 0.22) if danger else color
	if absf(b) <= PI / 2.0:
		var r: float = 6.0
		draw_colored_polygon(PackedVector2Array([Vector2(x, y - r), Vector2(x + r, y), Vector2(x, y + r), Vector2(x - r, y)]), col)
	else:
		var s: float = signf(b)
		draw_colored_polygon(PackedVector2Array([Vector2(x + s * 7.0, y), Vector2(x - s * 4.0, y - 8.0), Vector2(x - s * 4.0, y + 8.0)]), col)
	var dist: float = Vector2(_to.x - _from.x, _to.z - _from.z).length()
	var tx: float = x + (12.0 if x < cx * 1.5 else -48.0)
	draw_string(get_theme_default_font(), Vector2(tx, y + 5.0), "%dm" % roundi(dist), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.93, 0.88, 0.78, 0.85))


func _process(_delta: float) -> void:
	if _to != Vector3.INF:
		queue_redraw()   # 카메라가 돌면 다시 그린다
