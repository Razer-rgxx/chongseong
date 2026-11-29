class_name TplComboMeter
extends Control
## 처치 연쇄(콤보) 숫자: 화면 오른쪽 가운데에 "×N"과 남은 시간 막대. 이을 때마다 튀어 오르고(길수록 크고 뜨거운 색),
## every의 배수에서는 금빛으로 크게 터지며 보상 글을 잠깐 띄운다. 시간이 다 되면 조용히 사라진다.
## 소리는 부르는 쪽이 낸다. 이을 때마다 반음씩 오르는 높이는 pitch(n)로 얻는다(AudioStreamPlayer.pitch_scale).
##
## 쓰는 법:  var cm := TplComboMeter.make(hud)
##          cm.bump(n, "조각 +3" if n % 5 == 0 else "", 3.0, 5)

const GOLD := Color(1.0, 0.84, 0.42)
const HOT := Color(1.0, 0.45, 0.22)
const TEXT := Color(0.93, 0.88, 0.78)
const W := 180.0
const H := 118.0

@export var head_text: String = "연쇄"

var _num: Label
var _head: Label
var _paid: Label
var _left: float = 0.0
var _window: float = 3.0
var _col: Color = TEXT
var _pop: Tween


## 연쇄 n의 소리 높이: 2에서 1, 이을 때마다 반음, 한 옥타브(14)에서 멈춘다.
static func pitch(n: int) -> float:
	return pow(2.0, float(clampi(n - 2, 0, 12)) / 12.0)


static func make(parent: Node) -> TplComboMeter:
	var m := TplComboMeter.new()
	m.anchor_left = 1.0
	m.anchor_right = 1.0
	m.anchor_top = 0.5
	m.anchor_bottom = 0.5
	m.offset_left = -W - 40.0
	m.offset_right = -40.0
	m.offset_top = -H * 0.5 + 70.0   # 2026-11-29: 오른쪽 가운데의 추적 줄(화면 높이 44%)과 안 겹치게 아래로
	m.offset_bottom = H * 0.5 + 70.0
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(m)
	return m


func _label(size_px: int, col: Color, y: float, h: float) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.position = Vector2(0, y)
	l.size = Vector2(W, h)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(l)
	return l


func _ready() -> void:
	_head = _label(15, Color(TEXT, 0.6), 0, 20)
	_head.text = head_text
	_num = _label(46, TEXT, 16, 56)
	_num.pivot_offset = Vector2(W * 0.5, 30)
	_paid = _label(18, GOLD, 92, 22)
	_paid.modulate.a = 0.0
	modulate.a = 0.0


## 연쇄가 n이 되었다. reward가 있으면 금빛으로 잠깐 띄운다. window: 다음까지 남은 초, every: 금빛으로 터지는 간격(0이면 없음).
func bump(n: int, reward: String, window: float, every: int) -> void:
	_window = maxf(0.1, window)
	_left = _window
	var milestone: bool = every > 0 and n % every == 0
	var heat: float = clampf(float(n - 2) / 14.0, 0.0, 1.0)
	_col = GOLD if milestone else TEXT.lerp(HOT, heat)
	_num.text = "×%d" % n
	_num.add_theme_color_override("font_color", _col)
	modulate.a = 1.0
	if _pop:
		_pop.kill()
	_pop = create_tween()
	_num.scale = Vector2.ONE * (1.75 if milestone else 1.22 + 0.25 * heat)
	_pop.tween_property(_num, "scale", Vector2.ONE, 0.4 if milestone else 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if reward != "":
		_paid.text = reward
		_paid.modulate.a = 1.0
		_paid.position.y = 94
		var tw := create_tween().set_parallel()
		tw.tween_property(_paid, "position:y", 84.0, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(_paid, "modulate:a", 0.0, 0.5).set_delay(0.9)
	queue_redraw()


func _process(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	if _left <= 0.0:
		create_tween().tween_property(self, "modulate:a", 0.0, 0.35)
	queue_redraw()


func _draw() -> void:
	if _left <= 0.0:
		return
	var k: float = clampf(_left / _window, 0.0, 1.0)
	var w: float = 120.0
	var x: float = (W - w) * 0.5
	draw_rect(Rect2(x, 76.0, w, 3), Color(0, 0, 0, 0.45))
	var a: float = 1.0 if k > 0.3 else 0.45 + 0.55 * absf(sin(_left * 18.0))   # 얼마 안 남으면 깜빡인다
	draw_rect(Rect2(x, 76.0, w * k, 3), Color(_col, a))
