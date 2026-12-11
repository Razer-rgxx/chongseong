class_name LevelBadge
extends Control
## 레벨 방패: 육각 방패 + 가운데 큰 수. 레벨 화면 머리와 레벨 업 연출에서 쓴다.

var n: int = 1:
	set(v):
		n = v
		if _num != null:
			_num.text = str(v)
var col: Color = Color("f2c14e")
var _num: Label


static func make(p_n: int, sz: float, p_col: Color = Color("f2c14e")) -> LevelBadge:
	var b: LevelBadge = LevelBadge.new()
	b.col = p_col
	b.custom_minimum_size = Vector2(sz, sz * 1.1)
	b.size = b.custom_minimum_size
	b.pivot_offset = b.size * 0.5
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b._num = UiTheme.label(str(p_n), int(sz * 0.42), Color.WHITE, false)
	b._num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b._num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b._num.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b._num.offset_top = -sz * 0.04
	b._num.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.0, 0.9))
	b._num.add_theme_constant_override("outline_size", maxi(4, int(sz * 0.06)))
	b._num.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(b._num)
	b.n = p_n
	return b


func _shape(k: float) -> PackedVector2Array:
	var c: Vector2 = size * 0.5
	var w: float = size.x * 0.5 * k
	var h: float = size.y * 0.5 * k
	return PackedVector2Array([c + Vector2(0, -h), c + Vector2(w, -h * 0.55), c + Vector2(w, h * 0.35), c + Vector2(0, h), c + Vector2(-w, h * 0.35), c + Vector2(-w, -h * 0.55)])


func _draw() -> void:
	draw_colored_polygon(_shape(1.0), col.darkened(0.45))
	draw_colored_polygon(_shape(0.86), col)
	draw_colored_polygon(_shape(0.72), Color("2a1a3a").lerp(col.darkened(0.7), 0.3))
	var top: PackedVector2Array = _shape(0.72)
	draw_colored_polygon(PackedVector2Array([top[5], top[0], top[1], (top[1] + top[2]) * 0.5, size * 0.5 + Vector2(0, -size.y * 0.05), (top[5] + top[4]) * 0.5]), Color(1, 1, 1, 0.08))
	var outline: PackedVector2Array = _shape(1.0)
	outline.append(outline[0])
	draw_polyline(outline, col.lightened(0.35), 2.0)
