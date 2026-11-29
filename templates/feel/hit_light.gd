class_name TplHitLight
extends Node3D
## 맞은 자리에 0.1초쯤 켜졌다 꺼지는 따뜻한 점광원. 땅과 벽이 같이 밝아져 "때렸다"가 산다.
## 빛 pool개를 미리 만들어 가장 오래된 것부터 돌려 쓴다(그림자 없음). 웹·모바일은 enabled = false로 끈다.
##
## 쓰는 법:  var hl := TplHitLight.new(); add_child(hl)
##          hl.flash(hit_pos, is_big_hit)

@export var enabled: bool = true
@export var pool: int = 4
@export var time: float = 0.1
@export var energy: float = 2.2
@export var energy_big: float = 4.0
@export var light_range: float = 5.5
@export var attenuation: float = 1.6
@export var color: Color = Color(1.0, 0.62, 0.3)

var _lights: Array[OmniLight3D] = []
var _t: Array[float] = []
var _e: Array[float] = []


func _ready() -> void:
	if not enabled:
		return
	for i in pool:
		var l := OmniLight3D.new()
		l.light_color = color
		l.omni_range = light_range
		l.omni_attenuation = attenuation
		l.shadow_enabled = false
		l.light_energy = 0.0
		l.visible = false
		add_child(l)
		_lights.append(l)
		_t.append(0.0)
		_e.append(0.0)


func flash(at: Vector3, big: bool = false, scale: float = 1.0, col: Color = Color(0, 0, 0, 0)) -> void:
	if _lights.is_empty():
		return
	var best: int = 0
	for i in _lights.size():
		if _t[i] <= 0.0:
			best = i
			break
		if _t[i] < _t[best]:
			best = i
	var l: OmniLight3D = _lights[best]
	_e[best] = (energy_big if big else energy) * scale
	_t[best] = time
	l.light_color = color if col.a <= 0.0 else col
	l.global_position = at + Vector3(0, 0.3, 0)
	l.light_energy = _e[best]
	l.visible = true


func _process(delta: float) -> void:
	for i in _lights.size():
		if _t[i] > 0.0:
			_t[i] = maxf(0.0, _t[i] - delta)
			var k: float = _t[i] / time   # 바로 켜지고 빠르게 꺼진다
			_lights[i].light_energy = _e[i] * k * k
			if _t[i] <= 0.0:
				_lights[i].visible = false
