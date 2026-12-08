class_name SwordCard
extends Control
## 화면 칸(Control) 안에 검 한 자루를 px배로 세워 보인다. 검 만들기 화면·갤러리에서 쓴다.

var sprite: SwordSprite
var px: int = 3


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	sprite = SwordSprite.new()
	add_child(sprite)


func setup(design: Dictionary, engrave: String, p_px: int = 3) -> void:
	px = p_px
	sprite.set_sword(design, engrave)
	sprite.scale = Vector2(px, px)
	var sz: Vector2i = sprite.info["size"]
	custom_minimum_size = Vector2(sz) * px
	sprite.position = Vector2(sprite.info["hand"]) * px
