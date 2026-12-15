class_name QuestBoard
extends Control
## 용병 의뢰판(전투 탭 맨 위): pixelcore로 구운 나무 판(assets/quest/board.png, 328×224)에 지역 의뢰서(poster_<방식>.png, 60×76)가
## 핀으로 꽂혀 있다. 하나를 누르면 그 지역(싸움 방식)을 고른다(picked). 고른 의뢰서는 들려서 반듯해지고 금빛 테.
## 의뢰서에는 별(어려움)·지역 이름·싸움 방식만 쓴다. 자리는 quest_board.js 위 주석과 같다.

signal picked(mode: String)

const BOARD: Vector2 = Vector2(328, 224)
const PAPER: Vector2 = Vector2(60, 76)
const SLOTS: Array[Vector2] = [Vector2(30, 30), Vector2(134, 30), Vector2(238, 30), Vector2(82, 112), Vector2(186, 112)]
const TILT: Array[float] = [-3.0, 2.5, -1.5, 2.0, -2.5]
const INK: Color = Color("3a2414")

var selected: String = ""
var _font: Font
var _board: Texture2D
var _posters: Dictionary = {}
var _t: float = 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP
	_font = load(UiTheme.FONT_PATH) if ResourceLoader.exists(UiTheme.FONT_PATH) else ThemeDB.fallback_font
	_board = load("res://assets/quest/board.png") if ResourceLoader.exists("res://assets/quest/board.png") else null
	for r: Dictionary in Region.LIST:
		var p: String = Region.poster(String(r["mode"]))
		_posters[r["mode"]] = load(p) if ResourceLoader.exists(p) else null
	resized.connect(_fit)
	_fit()


## 너비에 맞춰 판 비율로 높이를 잡는다.
func _fit() -> void:
	var w: float = maxf(size.x, 320.0)
	custom_minimum_size = Vector2(0, roundf(w * BOARD.y / BOARD.x))


func _sc() -> float:
	return size.x / BOARD.x


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var pressed: bool = (event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT) \
		or (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed)
	if not pressed:
		return
	var p: Vector2 = (event as InputEventMouseButton).position if event is InputEventMouseButton else (event as InputEventScreenTouch).position
	var sc: float = _sc()
	for i: int in Region.LIST.size():
		if Rect2(SLOTS[i] * sc, PAPER * sc).grow(4.0).has_point(p):
			var mode: String = String(Region.LIST[i]["mode"])
			selected = mode
			picked.emit(mode)
			accept_event()
			return


func _draw() -> void:
	var sc: float = _sc()
	if _board != null:
		draw_texture_rect(_board, Rect2(Vector2.ZERO, BOARD * sc), false)
	# 이름패 글
	var title: String = "용병 의뢰판"
	var tw: float = _font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, int(11 * sc)).x
	draw_string(_font, Vector2(164 * sc - tw * 0.5, 18 * sc), title, HORIZONTAL_ALIGNMENT_LEFT, -1, int(11 * sc), INK)
	# 고른 것은 맨 나중에(위에) 그린다
	var order: Array[int] = []
	for i: int in Region.LIST.size():
		if String(Region.LIST[i]["mode"]) != selected:
			order.append(i)
	for i: int in Region.LIST.size():
		if String(Region.LIST[i]["mode"]) == selected:
			order.append(i)
	for i: int in order:
		_poster(i, sc)
	draw_set_transform(Vector2.ZERO)


func _poster(i: int, sc: float) -> void:
	var r: Dictionary = Region.LIST[i]
	var mode: String = String(r["mode"])
	var on: bool = mode == selected
	var k: float = sc * (1.1 if on else 1.0)
	var c: Vector2 = (SLOTS[i] + PAPER * 0.5) * sc + (Vector2(0, -3.0 * sc + sin(_t * 3.0) * 1.5) if on else Vector2.ZERO)
	var rot: float = 0.0 if on else deg_to_rad(TILT[i])
	draw_set_transform(c, rot)
	var half: Vector2 = PAPER * 0.5 * k
	# 그림자
	draw_rect(Rect2(-half + Vector2(3, 4) * sc * 0.5, PAPER * k), Color(0, 0, 0, 0.35))
	if on:
		draw_rect(Rect2(-half - Vector2(3, 3), PAPER * k + Vector2(6, 6)), UiTheme.ACCENT, false, 3.0)
	var tex: Texture2D = _posters.get(mode)
	if tex != null:
		draw_texture_rect(tex, Rect2(-half, PAPER * k), false, Color.WHITE if on or selected == "" else Color(0.82, 0.8, 0.78))
	# 별(어려움)
	var n: int = int(r["stars"])
	for s: int in n:
		_star(Vector2((s - (n - 1) * 0.5) * 7.0 * k, (-38.0 + 9.0) * k), 2.4 * k, Color("8a1418"))
	# 지역 이름 · 싸움 방식
	_center_text(String(r["name"]), Vector2(0, (-38.0 + 60.0) * k), int(8.6 * k), INK if not on else Color("8a1418"))
	_center_text(String(r["what"]), Vector2(0, (-38.0 + 70.0) * k), int(6.4 * k), Color(INK, 0.75))


func _center_text(s: String, at: Vector2, sz: int, col: Color) -> void:
	var w: float = _font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	draw_string(_font, at - Vector2(w * 0.5, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)


func _star(c: Vector2, r: float, col: Color) -> void:
	var pts: PackedVector2Array = []
	for i: int in 10:
		var rr: float = r if i % 2 == 0 else r * 0.45
		var a: float = -PI / 2.0 + i * PI / 5.0
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(pts, col)
