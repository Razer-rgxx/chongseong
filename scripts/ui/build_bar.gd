class_name BuildBar
extends Control
## 빌드 갈래 줄(docs/hill_build.md): 왼쪽 아래 검 카드 위에 갈래 여섯 칸(아이콘 + 숫자 + 2·4·6 눈금).
## 켜진 단계의 눈금과 숫자는 갈래 색, 0인 갈래는 흐리다. flash(갈래, 단계)는 그 칸을 번쩍이고 화면 가장자리를 그 갈래 빛으로 한 번 물들인다.
## 규칙과 무관한 화면. 갈래 색·이름은 여기 한 곳(BuildFx·MarkPick도 여기서 읽는다). set_colors로 BuildData 색을 덮을 수 있다.

const ORDER: Array[StringName] = [&"edge", &"blood", &"element", &"wind", &"iron", &"hunt"]
const NAMES: Dictionary = {&"edge": "칼날", &"blood": "피", &"element": "원소", &"wind": "바람", &"iron": "쇠", &"hunt": "사냥"}
## 어두운 사실풍이라 채도를 눌렀다: 칼날 은빛, 피 검붉음, 원소 잿불 주황, 바람 옅은 청록, 쇠 찬 푸른 회색, 사냥 어스름 보라.
const COLORS: Dictionary = {
	&"edge": Color(0.86, 0.88, 0.9),
	&"blood": Color(0.82, 0.16, 0.14),
	&"element": Color(1.0, 0.56, 0.2),
	&"wind": Color(0.52, 0.86, 0.72),
	&"iron": Color(0.5, 0.64, 0.84),
	&"hunt": Color(0.7, 0.54, 0.94),
}
const TIERS: Array[int] = [2, 4, 6]

const CELL := Vector2(60, 50)
const GAP: float = 4.0

static var _icons: Dictionary = {}
static var _colors: Dictionary = {}

var _counts: Dictionary = {}
var _flash: Dictionary = {}    # 갈래 → 0~1(칸 번쩍임)
var _pop: Dictionary = {}      # 갈래 → 0~1(숫자가 바뀐 순간 튐)
var _edge: ColorRect
var _edge_mat: ShaderMaterial


## 갈래 색(set_colors로 덮었으면 그것).
static func color(school: StringName) -> Color:
	if _colors.has(school):
		return _colors[school]
	return COLORS.get(school, UiKit.LINE)


static func school_name(school: StringName) -> String:
	return NAMES.get(school, str(school))


static func icon(school: StringName) -> Texture2D:
	if not _icons.has(school):
		var p: String = "res://assets/ui/build/%s.svg" % school
		_icons[school] = load(p) as Texture2D if ResourceLoader.exists(p) else null
	return _icons[school]


## BuildData의 색으로 덮는다(id → Color). 비우면 COLORS.
static func set_colors(c: Dictionary) -> void:
	_colors = c.duplicate()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(CELL.x * 6.0 + GAP * 5.0, CELL.y)
	size = custom_minimum_size


func _ready() -> void:
	_edge = ColorRect.new()
	_edge.top_level = true   # 이 줄은 작지만 가장자리 빛은 화면 전체
	_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edge_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform vec4 tint : source_color = vec4(1.0);
uniform float amount = 0.0;
void fragment() {
	vec2 d = abs(UV - 0.5) * 2.0;
	float e = max(pow(d.x, 6.0), pow(d.y, 4.0));
	float v = smoothstep(0.15, 1.0, e) * amount;
	COLOR = vec4(tint.rgb, v * 0.7);
}
"""
	_edge_mat.shader = sh
	_edge.material = _edge_mat
	_edge.visible = false
	add_child(_edge)
	set_process(false)


func set_counts(counts: Dictionary) -> void:
	for s in ORDER:
		var n: int = int(counts.get(s, counts.get(String(s), 0)))
		if n != int(_counts.get(s, 0)):
			_pop[s] = 1.0
			set_process(true)
		_counts[s] = n
	queue_redraw()


func count(school: StringName) -> int:
	return int(_counts.get(school, 0))


## 켜진 단계(0, 2, 4, 6).
func tier_of(school: StringName) -> int:
	var n: int = count(school)
	var t: int = 0
	for k in TIERS:
		if n >= k:
			t = k
	return t


## 그 칸이 번쩍이고 화면 가장자리가 그 갈래 빛으로 한 번(단계가 높을수록 조금 더 세게).
func flash(school: StringName, tier: int) -> void:
	_flash[school] = 1.0
	set_process(true)
	if _edge == null:
		return
	_edge.position = Vector2.ZERO
	_edge.size = get_viewport_rect().size
	_edge.visible = true
	_edge_mat.set_shader_parameter("tint", color(school))
	var peak: float = 0.6 + 0.2 * clampf((tier - 2) / 4.0, 0.0, 1.0)
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void: _edge_mat.set_shader_parameter("amount", v), 0.0, peak, 0.08)
	tw.tween_method(func(v: float) -> void: _edge_mat.set_shader_parameter("amount", v), peak, 0.0, 0.7).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void: _edge.visible = false)


## 확인 그림용: 칸 번쩍임과 가장자리 빛을 그 순간 값(0~1)으로 멈춘다.
func pose_flash(school: StringName, k: float) -> void:
	_flash[school] = k
	if _edge:
		_edge.position = Vector2.ZERO
		_edge.size = get_viewport_rect().size
		_edge.visible = k > 0.0
		_edge_mat.set_shader_parameter("tint", color(school))
		_edge_mat.set_shader_parameter("amount", 0.7 * k)
	queue_redraw()


func _process(delta: float) -> void:
	var live: bool = false
	for d in [_flash, _pop]:
		for s in d.keys():
			d[s] = maxf(0.0, float(d[s]) - delta * 2.2)
			live = live or d[s] > 0.0
	queue_redraw()
	if not live:
		set_process(false)


func _draw() -> void:
	var font: Font = get_theme_default_font()
	for i in ORDER.size():
		var s: StringName = ORDER[i]
		var o := Vector2(i * (CELL.x + GAP), 0)
		var n: int = count(s)
		var t: int = tier_of(s)
		var col: Color = color(s)
		var fl: float = float(_flash.get(s, 0.0))
		var dim: bool = n <= 0
		# 바닥: 검은 판, 켜진 단계가 있으면 아래쪽이 갈래 빛으로 살짝 물든다
		var r := Rect2(o, CELL)
		draw_rect(r, Color(0.035, 0.03, 0.025, 0.82 if not dim else 0.6))
		if t > 0:
			var glow: float = 0.06 + 0.04 * (t / 2.0)
			for k in 4:
				var h: float = CELL.y * (0.25 + 0.15 * k)
				draw_rect(Rect2(o + Vector2(0, CELL.y - h), Vector2(CELL.x, h)), Color(col, glow * 0.35))
		if fl > 0.0:
			draw_rect(r, Color(col.lightened(0.2), 0.6 * fl))
		var border: Color = Color(col, 0.75) if t > 0 else Color(UiKit.LINE, 0.18 if dim else 0.35)
		draw_rect(r, border, false, 1.0)
		if fl > 0.0:
			draw_rect(r.grow(2.0 + 4.0 * (1.0 - fl)), Color(col, 0.6 * fl), false, 2.0)
		# 아이콘(놋쇠빛 그대로, 0이면 흐리게, 켜지면 밝게)
		var tex: Texture2D = icon(s)
		var ir := Rect2(o + Vector2(5, 5), Vector2(26, 26))
		if tex:
			var mod := Color(1, 1, 1, 0.28) if dim else (Color(1.35, 1.25, 1.1, 1.0) if t > 0 else Color(1, 1, 1, 0.85))
			draw_texture_rect(tex, ir, false, mod)
		# 숫자
		var pop: float = float(_pop.get(s, 0.0))
		var fs: int = 20 + int(round(4.0 * pop))
		var ncol: Color = col.lightened(0.15) if t > 0 else (Color(UiKit.MUTED, 0.45) if dim else UiKit.TEXT)
		var txt: String = str(n)
		var tw: float = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var base := o + Vector2(CELL.x - 6.0 - tw, 26.0 + fs * 0.0)
		draw_string(font, base + Vector2(0, 2), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.6))
		draw_string(font, base, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ncol)
		# 2·4·6 눈금: 여섯 마디 줄 위에 단계마다 마름모
		var y: float = CELL.y - 10.0
		var x0: float = o.x + 6.0
		var w: float = CELL.x - 12.0
		var seg: float = w / 6.0
		for k in 6:
			var a := Vector2(x0 + k * seg + 1.0, y)
			var on: bool = k < n
			draw_line(a, a + Vector2(seg - 2.0, 0), Color(col, 0.85) if on and t > 0 else (Color(UiKit.TEXT, 0.55) if on else Color(UiKit.LINE, 0.2)), 2.0)
		for k in TIERS:
			var c := Vector2(x0 + k * seg - 1.0, y)
			var lit: bool = n >= k
			var pts := PackedVector2Array([c + Vector2(0, -4), c + Vector2(4, 0), c + Vector2(0, 4), c + Vector2(-4, 0)])
			if lit:
				draw_colored_polygon(pts, col.lightened(0.1))
			else:
				draw_colored_polygon(pts, Color(0.035, 0.03, 0.025, 1.0))
				pts.append(pts[0])
				draw_polyline(pts, Color(UiKit.LINE, 0.25 if dim else 0.5), 1.0)
