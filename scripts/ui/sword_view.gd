class_name SwordView
extends Control
## 모양 숫자에 맞는 픽셀 검을 조립해 그린다: 손잡이 + 날밑 + 날(assets/swords/).
## 날은 길이·폭·휨·날 모양으로 고른 PNG, 색(hue)은 셰이더로 날에만 입힌다. 픽셀은 정수 배로만 키운다.

const DIR: String = "res://assets/swords/"
const TINT: Shader = preload("res://scripts/ui/blade_tint.gdshader")

var shape: Dictionary = {"length": 3, "width": 2, "curve": 0, "edge": 0, "guard": 0, "hue": 200}
## 1픽셀을 몇 칸으로 그릴지(정수).
var px: int = 5
var _blade: TextureRect
var _guard: TextureRect
var _grip: TextureRect


static func blade_key(sh: Dictionary) -> String:
	var l: int = 0 if int(sh["length"]) <= 2 else (1 if int(sh["length"]) == 3 else 2)
	var w: int = 0 if int(sh["width"]) <= 2 else 1
	var c: int = 0 if int(sh["curve"]) <= 2 else 1
	return "blade_e%d_c%d_l%d_w%d" % [int(sh["edge"]), c, l, w]


func _ready() -> void:
	_grip = _make_rect()
	_guard = _make_rect()
	_blade = _make_rect()
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = TINT
	_blade.material = m
	set_shape(shape)


func _make_rect() -> TextureRect:
	var r: TextureRect = TextureRect.new()
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r


func set_shape(sh: Dictionary, p_px: int = -1) -> void:
	shape = sh.duplicate()
	if p_px > 0:
		px = p_px
	if _blade == null:
		return
	_blade.texture = _tex(blade_key(shape))
	_guard.texture = _tex("guard_%d" % int(shape["guard"]))
	_grip.texture = _tex("grip")
	var hue: float = float(int(shape["hue"])) / 360.0
	(_blade.material as ShaderMaterial).set_shader_parameter("tint", Color.from_hsv(hue, 0.65, 1.0))
	_layout()


func _tex(name: String) -> Texture2D:
	var p: String = DIR + name + ".png"
	if ResourceLoader.exists(p):
		return load(p)
	return null


## 아래에서 위로: 손잡이, 날밑, 날. 가운데 맞춤. 이음매는 먹선 한 줄이 겹치게(1픽셀).
func _layout() -> void:
	var parts: Array[TextureRect] = [_grip, _guard, _blade]
	var total_h: int = 0
	var max_w: int = 0
	var n: int = 0
	for r: TextureRect in parts:
		if r.texture != null:
			total_h += r.texture.get_height()
			max_w = maxi(max_w, r.texture.get_width())
			n += 1
	total_h -= maxi(0, n - 1)
	custom_minimum_size = Vector2(max_w * px, total_h * px)
	var bottom: int = total_h
	for r: TextureRect in parts:
		if r.texture == null:
			r.visible = false
			continue
		r.visible = true
		var w: int = r.texture.get_width()
		var h: int = r.texture.get_height()
		var top: int = bottom - h
		r.position = Vector2((max_w - w) / 2 * px, top * px)
		r.size = Vector2(w * px, h * px)
		bottom = top + 1
	queue_redraw()


## 날 끝(위)의 화면 자리: 이펙트가 나오는 곳.
func tip_global() -> Vector2:
	return global_position + Vector2(size.x / 2.0, 0.0)
