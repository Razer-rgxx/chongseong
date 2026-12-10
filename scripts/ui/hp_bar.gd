class_name HpBar
extends Control
## 체력바(화면 꾸밈, 규칙과 무관): 그냥 줄어드는 막대 대신
## - 맞으면 앞 막대는 바로 줄고, 깎인 만큼 밝은 잔상(chip)이 CHIP_HOLD초 남았다가 부드럽게 따라 내려온다.
## - 맞는 순간 앞 막대가 하얗게 번쩍이고 막대가 좌우로 짧게 흔들리며 살짝 부푼다(깎인 양이 클수록 세게).
## - 회복은 연한 초록 미리보기가 먼저 차고, 앞 막대가 뒤따라 차오른다.
## - 체력이 LOW 아래면 앞 막대가 천천히 깜빡인다. 5칸마다 얇은 눈금, 위쪽 1/3에 밝은 띠(입체감).

const CHIP_HOLD: float = 0.45
const CHIP_SPEED: float = 2.2     # 잔상이 따라가는 빠르기(1초에 남은 차이의 몫, 지수 감쇠)
const FLASH_SEC: float = 0.12
const SHAKE_SEC: float = 0.25
const LOW: float = 0.25
const TICK_EVERY: int = 5

var color: Color = Color.RED
var max_value: float = 1.0
var value: float = 1.0

var _front: float = 1.0      # 앞 막대(보이는 값)
var _chip: float = 1.0       # 깎인 잔상 끝
var _heal: float = 1.0       # 회복 미리보기 끝
var _hold: float = 0.0
var _flash: float = 0.0
var _shake: float = 0.0
var _shake_pow: float = 0.0
var _t: float = 0.0
var _ready_done: bool = false


func setup(p_color: Color, p_max: float) -> void:
	color = p_color
	max_value = maxf(1.0, p_max)
	value = max_value
	_front = value
	_chip = value
	_heal = value
	custom_minimum_size = Vector2(0, 18)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## 새 체력(매 틱 불러도 된다: 바뀔 때만 연출).
func set_hp(v: float, p_max: float) -> void:
	p_max = maxf(1.0, p_max)
	if p_max != max_value:
		max_value = p_max
	if not _ready_done:
		_ready_done = true
		value = v
		_front = v
		_chip = v
		_heal = v
		return
	if is_equal_approx(v, value):
		return
	if v < value:
		# 맞음: 앞은 바로, 잔상은 잠깐 뒤
		var lost: float = (value - v) / max_value
		_chip = maxf(_chip, _front)
		_front = v
		_heal = minf(_heal, v)
		_hold = CHIP_HOLD
		_flash = FLASH_SEC
		_shake = SHAKE_SEC
		_shake_pow = clampf(3.0 + lost * 40.0, 3.0, 9.0)
	else:
		# 회복: 미리보기가 먼저, 앞 막대가 따라 찬다
		_heal = v
		_chip = minf(_chip, v)
		_hold = CHIP_HOLD * 0.6
	value = v
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	_flash = maxf(0.0, _flash - delta)
	_shake = maxf(0.0, _shake - delta)
	var k: float = 1.0 - exp(-CHIP_SPEED * 2.0 * delta)
	if _hold > 0.0:
		_hold -= delta
	else:
		if _chip > _front:
			_chip = lerpf(_chip, _front, k)
			if _chip - _front < max_value * 0.002:
				_chip = _front
		if _front < _heal:
			_front = lerpf(_front, _heal, k)
			if _heal - _front < max_value * 0.002:
				_front = _heal
	# 흔들림·부풂
	var s: float = _shake / SHAKE_SEC
	pivot_offset = size * 0.5
	scale = Vector2(1.0, 1.0 + 0.25 * s * s)
	queue_redraw()


func _draw() -> void:
	var s: float = _shake / SHAKE_SEC
	var ox: float = sin(_t * 90.0) * _shake_pow * s * s
	var r: Rect2 = Rect2(Vector2(ox, 0), size)
	var w: float = r.size.x
	# 바탕
	draw_rect(r, Color("14151f"))
	var fw: float = w * clampf(_front / max_value, 0.0, 1.0)
	var cw: float = w * clampf(_chip / max_value, 0.0, 1.0)
	var hw: float = w * clampf(_heal / max_value, 0.0, 1.0)
	# 회복 미리보기(연한 초록)
	if hw > fw:
		draw_rect(Rect2(r.position + Vector2(fw, 0), Vector2(hw - fw, r.size.y)), Color(0.6, 1.0, 0.65, 0.55 + 0.25 * sin(_t * 14.0)))
	# 깎인 잔상(밝게, 머무는 동안은 거의 흰색 → 따라 내려가며 막대 색 쪽으로)
	if cw > fw:
		var hot: float = clampf(_hold / CHIP_HOLD, 0.0, 1.0)
		var chip_col: Color = color.lightened(0.55).lerp(Color(1, 0.97, 0.9), hot * 0.7)
		draw_rect(Rect2(r.position + Vector2(fw, 0), Vector2(cw - fw, r.size.y)), chip_col)
	# 앞 막대
	var front_col: Color = color
	if value / max_value < LOW and value > 0.0:
		front_col = color.lerp(Color.WHITE, 0.25 + 0.25 * sin(_t * 7.0))
	if _flash > 0.0:
		front_col = front_col.lerp(Color.WHITE, _flash / FLASH_SEC)
	if fw > 0.0:
		draw_rect(Rect2(r.position, Vector2(fw, r.size.y)), front_col)
		draw_rect(Rect2(r.position, Vector2(fw, r.size.y * 0.33)), Color(1, 1, 1, 0.22))
		draw_rect(Rect2(r.position + Vector2(0, r.size.y - 2.0), Vector2(fw, 2.0)), Color(0, 0, 0, 0.25))
	# 눈금(5칸마다)
	var n: int = int(max_value)
	for i: int in range(TICK_EVERY, n, TICK_EVERY):
		var x: float = r.position.x + w * float(i) / max_value
		draw_line(Vector2(x, r.position.y + 2.0), Vector2(x, r.end.y - 2.0), Color(0, 0, 0, 0.35), 1.0)
	# 테두리
	draw_rect(r, Color(1, 1, 1, 0.18), false, 1.0)
