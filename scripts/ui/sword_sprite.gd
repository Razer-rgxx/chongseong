class_name SwordSprite
extends Node2D
## 짜 맞춘 검 한 자루를 그린다. 이 노드의 (0,0)이 손잡이(쥐는 점)이고, 날은 위(-y)로 선다.
## 빛나는 칸(홈·새긴 글)은 더해 그리고 천천히 숨 쉬듯 밝아졌다 어두워진다. 오라는 SwordAura.

var info: Dictionary = {}
## 0~1: 기술 예고(적이 기술 직전) 때 빛을 키운다.
var glow_boost: float = 0.0:
	set(v):
		glow_boost = v
		if _aura:
			_aura.boost = v
var _body: Sprite2D
var _glow: Sprite2D
var _aura: SwordAura
var _t: float = 0.0


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_body = Sprite2D.new()
	_body.centered = false
	add_child(_body)
	_glow = Sprite2D.new()
	_glow.centered = false
	var m: CanvasItemMaterial = CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = m
	add_child(_glow)
	_aura = SwordAura.new()
	add_child(_aura)


## design: SwordDesign 사전, engrave: 날에 새길 글(플레이어가 쓴 설정·기술).
func set_sword(design: Dictionary, engrave: String = "") -> void:
	info = SwordPainter.paint(design, engrave)
	var off: Vector2 = -Vector2(info["hand"])
	_body.texture = ImageTexture.create_from_image(info["image"])
	_body.position = off
	_glow.texture = ImageTexture.create_from_image(info["glow"])
	_glow.position = off
	_aura.position = off
	_aura.kind = info["aura"]
	_aura.color = info["glow_color"]
	_aura.spine = info["spine"]
	_aura.half = info["half"]
	_aura.queue_redraw()


## 손잡이에서 본 날 끝 자리(이 노드 좌표).
func tip_local() -> Vector2:
	if info.is_empty():
		return Vector2(0, -40)
	return Vector2(info["tip"]) - Vector2(info["hand"])


func _process(delta: float) -> void:
	_t += delta
	var a: float = 0.55 + 0.25 * sin(_t * 2.4) + glow_boost * 0.9
	_glow.modulate = Color(1, 1, 1, clampf(a, 0.0, 1.0))
	_glow.scale = Vector2.ONE
