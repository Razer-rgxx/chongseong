class_name TplCardTilt
extends Node2D
## 카드 손맛: 카드(Control)에 붙이면 마우스를 올렸을 때 커서 쪽으로 몇 도 기울고 살짝 커지며,
## 떠나면 감속하며 똑바로 돌아온다. 카드 아래에 떨어진 빛 받침줄을 그려 떠 있는 것처럼 보인다.
## Node2D라 컨테이너 배치에 끼지 않는다(카드의 rotation·scale만 만진다).
##
## 쓰는 법:  TplCardTilt.attach(card, Color.GOLD)
## 컨테이너 안의 카드면 카드 아래에 받침줄 자리(separation 12~16)를 남겨 둔다.

@export var max_deg: float = 3.0      ## 기울기 최대(도)
@export var lift: float = 1.03         ## 올렸을 때 크기
@export var speed: float = 12.0        ## 따라가는 빠르기(12면 약 0.25초)
@export var gap: float = 7.0           ## 받침줄이 카드 아래로 떨어진 거리(px)
@export var glow: Color = Color(0.72, 0.6, 0.4)
@export var glow_width: float = 0.84   ## 받침줄 너비(카드 폭의 몫)
@export var rest_glow: float = 0.55    ## 안 올렸을 때 받침줄 밝기(0이면 올렸을 때만)

var _card: Control
var _tilt: float = 0.0
var _up: float = 0.0


static func attach(card: Control, color: Color = Color(0.72, 0.6, 0.4), deg: float = 3.0) -> TplCardTilt:
	for c in card.get_children():
		if c is TplCardTilt:
			(c as TplCardTilt).glow = color
			(c as TplCardTilt).queue_redraw()
			return c as TplCardTilt
	var t := TplCardTilt.new()
	t.glow = color
	t.max_deg = deg
	t.name = "CardTilt"
	card.add_child(t)
	return t


func _ready() -> void:
	_card = get_parent() as Control
	show_behind_parent = true
	set_process(_card != null)


func _process(delta: float) -> void:
	if not _card.is_visible_in_tree():
		return
	var r: Rect2 = _card.get_global_rect()
	var m: Vector2 = _card.get_global_mouse_position()
	var on: bool = r.has_point(m)
	var want: float = 0.0
	if on and r.size.x > 1.0:
		want = clampf((m.x - r.get_center().x) / (r.size.x * 0.5), -1.0, 1.0)
	var k: float = 1.0 - exp(-speed * delta)
	var nt: float = lerpf(_tilt, want, k)
	var nu: float = lerpf(_up, 1.0 if on else 0.0, k)
	if absf(nt - _tilt) < 0.0005 and absf(nu - _up) < 0.0005 and not on:
		return
	pose(nt, nu)


## 기울기(-1~1)와 올림(0~1)을 바로 정한다(확인 그림용으로도 쓴다).
func pose(tilt: float, up: float) -> void:
	_tilt = tilt
	_up = up
	_card.pivot_offset = _card.size * 0.5
	_card.rotation = deg_to_rad(max_deg) * _tilt
	_card.scale = Vector2.ONE * lerpf(1.0, lift, _up)
	queue_redraw()


func _draw() -> void:
	if _card == null:
		return
	var s: Vector2 = _card.size
	var w: float = s.x * glow_width
	var y: float = s.y + gap + 3.0 * _up
	var shift: float = -_tilt * 5.0
	var a := Vector2((s.x - w) * 0.5 + shift, y)
	var b := Vector2((s.x + w) * 0.5 + shift, y)
	var on: float = lerpf(rest_glow, 1.0, _up)
	if on <= 0.01:
		return
	draw_line(a, b, Color(glow, 0.1 * on), 9.0)
	draw_line(a, b, Color(glow, 0.28 * on), 4.0)
	draw_line(a + Vector2(w * 0.06, 0), b - Vector2(w * 0.06, 0), Color(glow.lightened(0.25), 0.85 * on), 1.5)
