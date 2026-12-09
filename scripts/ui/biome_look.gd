class_name BiomeLook
extends Node2D
## 바이옴(Biome)의 겉모습: 배경 그림 길, 졸개 색, 날씨(눈·불씨·푸른 넋). 규칙은 읽기만 한다.
## 이 노드 자체가 날씨 층(화면 좌표에 그린다, 카메라를 따라 조금 흘러간다).

const TINTS: Dictionary = {
	"castle": Color(1, 1, 1),
	"ice": Color(0.72, 0.88, 1.15),
	"ash": Color(1.2, 0.78, 0.66),
	"bone": Color(1.02, 1.08, 0.86),
}
const COUNT: int = 70

var kind: String = "castle"
var cam_x: float = 0.0
var _p: Array[Dictionary] = []
var _t: float = 0.0


## 배경 그림(part = far·near). 시계탑은 예전 그림.
static func arena_path(biome: String, part: String) -> String:
	var p: String = "res://assets/arena/%s_%s.png" % [biome, part]
	if biome == "castle" or not ResourceLoader.exists(p):
		return "res://assets/arena/%s.png" % part
	return p


static func tint(biome: String) -> Color:
	return TINTS.get(biome, Color(1, 1, 1))


func setup(p_kind: String) -> void:
	kind = p_kind
	visible = kind != "castle"
	_p.clear()
	for i: int in COUNT:
		_p.append(_spawn(true))


func _spawn(anywhere: bool) -> Dictionary:
	var r: Rect2 = get_viewport_rect()
	var d: Dictionary = {"x": randf() * r.size.x, "y": randf() * r.size.y if anywhere else -8.0, "z": randf_range(0.5, 1.0), "ph": randf() * TAU}
	match kind:
		"ash":
			# 불씨: 아래에서 위로
			if not anywhere:
				d["y"] = r.size.y + 8.0
			d["vy"] = -randf_range(18.0, 55.0)
		"bone":
			d["vy"] = -randf_range(5.0, 16.0)
		_:
			d["vy"] = randf_range(22.0, 60.0)
	return d


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	var r: Rect2 = get_viewport_rect()
	for i: int in _p.size():
		var d: Dictionary = _p[i]
		d["y"] = float(d["y"]) + float(d["vy"]) * delta
		d["x"] = float(d["x"]) + sin(_t * 1.3 + float(d["ph"])) * 14.0 * delta + (-10.0 if kind == "ice" else 0.0) * delta
		var y: float = float(d["y"])
		if y > r.size.y + 10.0 or y < -12.0:
			_p[i] = _spawn(false)
	queue_redraw()


func _draw() -> void:
	var w: float = get_viewport_rect().size.x
	for d: Dictionary in _p:
		var z: float = float(d["z"])
		var x: float = fposmod(float(d["x"]) - cam_x * 2.0 * z * 0.6, w + 20.0) - 10.0
		var y: float = float(d["y"])
		var s: float = roundf(2.0 + 2.0 * z)
		var c: Color
		match kind:
			"ice":
				c = Color(0.86, 0.94, 1.0, 0.35 + 0.45 * z)
			"ash":
				var fl: float = 0.6 + 0.4 * sin(_t * 9.0 + float(d["ph"]))
				c = Color(1.0, 0.55 + 0.3 * fl, 0.2, (0.35 + 0.5 * z) * fl)
				s = roundf(1.0 + 2.0 * z)
			_:
				var pul: float = 0.5 + 0.5 * sin(_t * 2.0 + float(d["ph"]))
				c = Color(0.55, 1.0, 0.72, (0.15 + 0.45 * z) * pul)
		draw_rect(Rect2(roundf(x), roundf(y), s, s), c)
