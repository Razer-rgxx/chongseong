class_name HeartsView
extends Control
## 내 체력 5칸: 픽셀 하트를 네모로 그린다.

const SHAPE: PackedStringArray = [
	".XX.XX.",
	"XXXXXXX",
	"XXXXXXX",
	".XXXXX.",
	"..XXX..",
	"...X...",
]
const P: int = 6

var hp: int = 5
var max_hp: int = 5
var flash: float = 0.0


func _init() -> void:
	custom_minimum_size = Vector2(max_hp * (7 * P + 12), 6 * P)


func set_hp(v: int) -> void:
	if v < hp:
		flash = 1.0
		set_process(true)
	hp = v
	queue_redraw()


func _process(delta: float) -> void:
	flash = maxf(0.0, flash - delta * 2.5)
	queue_redraw()
	if flash <= 0.0:
		set_process(false)


func _draw() -> void:
	for i: int in max_hp:
		var full: bool = i < hp
		var c: Color = Color("d9626b") if full else Color("33364a")
		if full and flash > 0.0:
			c = c.lerp(Color.WHITE, flash)
		var ox: int = i * (7 * P + 12)
		for y: int in SHAPE.size():
			for x: int in SHAPE[y].length():
				if SHAPE[y][x] == "X":
					var cc: Color = c
					if full and y == 1 and (x == 1 or x == 2):
						cc = Color("f2a0a6")
					draw_rect(Rect2(ox + x * P, y * P, P, P), cc)
