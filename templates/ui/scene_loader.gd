class_name TplSceneLoader
extends CanvasLayer
## 장면을 바꿀 때의 불러오기 화면. go()가 루트에 이 판을 얹어(장면이 바뀌어도 남는다) 먼저 화면을 덮고,
## 새 장면을 따로 읽으며(load_threaded_request) 진행 줄을 채우고, 장면을 바꾼 뒤 몇 화면 그려지면(무거운 _ready까지) 걷힌다.
## 그림(backdrop)이 있으면 어둡게 깔고 천천히 다가가며, 가는 곳 이름과 도움말 한 줄(tips, 6초마다 바뀜)을 보인다.
##
## 쓰는 법:  TplSceneLoader.tips = ["구르는 동안은 무적이다.", …]   # 한 번
##          TplSceneLoader.go(get_tree(), "res://scenes/field.tscn", "들판", "res://ui/loading.jpg")

static var tips: Array[String] = []

const FADE_IN: float = 0.25
const FADE_OUT: float = 0.45
const SETTLE_FRAMES: int = 4
const BAR_W: float = 420.0

var path: String = ""
var title: String = ""
var backdrop: String = ""
var _root: Control
var _bar: ColorRect
var _tip: Label
var _pic: TextureRect
var _state: int = 0   # 0 덮는 중, 1 읽는 중, 2 바꾼 뒤 기다림, 3 걷는 중
var _shown: float = 0.0
var _frames: int = 0
var _progress: float = 0.0
var _shown_p: float = 0.0
var _tip_t: float = 0.0
var _tip_i: int = 0


static func go(tree: SceneTree, to: String, place_name: String = "", picture: String = "") -> void:
	if tree.root.get_node_or_null("TplSceneLoader") != null:
		return
	var l := TplSceneLoader.new()
	l.name = "TplSceneLoader"
	l.path = to
	l.title = place_name
	l.backdrop = picture
	tree.root.add_child(l)


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.modulate.a = 0.0
	add_child(_root)
	var bg := ColorRect.new()
	bg.color = Color(0.012, 0.01, 0.008)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(bg)
	if backdrop != "" and ResourceLoader.exists(backdrop):
		_pic = TextureRect.new()
		_pic.texture = load(backdrop) as Texture2D
		_pic.set_anchors_preset(Control.PRESET_FULL_RECT)
		_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_pic.modulate = Color(0.45, 0.42, 0.4)
		_root.add_child(_pic)
		_pic.resized.connect(func() -> void: _pic.pivot_offset = _pic.size * 0.5)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	box.offset_left = -BAR_W
	box.offset_right = BAR_W
	box.offset_top = -170
	box.offset_bottom = -60
	box.add_theme_constant_override("separation", 12)
	_root.add_child(box)
	var name_l := Label.new()
	name_l.text = title
	name_l.add_theme_font_size_override("font_size", 26)
	name_l.add_theme_color_override("font_color", Color(0.95, 0.86, 0.66))
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(name_l)
	var back := ColorRect.new()
	back.color = Color(1, 1, 1, 0.12)
	back.custom_minimum_size = Vector2(BAR_W, 2)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(back)
	_bar = ColorRect.new()
	_bar.color = Color(0.85, 0.7, 0.42)
	_bar.size = Vector2(0, 2)
	back.add_child(_bar)
	_tip = Label.new()
	_tip.add_theme_font_size_override("font_size", 15)
	_tip.add_theme_color_override("font_color", Color(0.93, 0.88, 0.78, 0.7))
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_tip)
	if not tips.is_empty():
		_tip_i = int(Time.get_ticks_msec()) % tips.size()   # 꾸밈용(게임 규칙 랜덤 아님)
		_tip.text = tips[_tip_i]


func _process(delta: float) -> void:
	if _pic:
		_pic.scale = _pic.scale.lerp(Vector2.ONE * 1.06, 1.0 - exp(-0.08 * delta))
	if not tips.is_empty():
		_tip_t += delta
		if _tip_t > 6.0:
			_tip_t = 0.0
			_tip_i = (_tip_i + 1) % tips.size()
			_tip.text = tips[_tip_i]
	match _state:
		0:
			_shown += delta
			_root.modulate.a = clampf(_shown / FADE_IN, 0.0, 1.0)
			if _shown >= FADE_IN + 0.05:
				if ResourceLoader.load_threaded_request(path, "", true) != OK:
					get_tree().change_scene_to_file(path)
					_state = 2
				else:
					_state = 1
		1:
			var p: Array = []
			var st := ResourceLoader.load_threaded_get_status(path, p)
			if not p.is_empty():
				_progress = float(p[0]) * 0.85
			if st == ResourceLoader.THREAD_LOAD_LOADED:
				get_tree().change_scene_to_packed(ResourceLoader.load_threaded_get(path) as PackedScene)
				_state = 2
				_frames = 0
			elif st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				get_tree().change_scene_to_file(path)
				_state = 2
				_frames = 0
		2:
			_frames += 1
			_progress = lerpf(0.85, 1.0, clampf(float(_frames) / SETTLE_FRAMES, 0.0, 1.0))
			if _frames >= SETTLE_FRAMES:
				_state = 3
				_shown = 0.0
		3:
			_shown += delta
			_root.modulate.a = 1.0 - clampf(_shown / FADE_OUT, 0.0, 1.0)
			if _shown >= FADE_OUT:
				queue_free()
	_shown_p = lerpf(_shown_p, _progress, 1.0 - exp(-10.0 * delta))
	_bar.size.x = BAR_W * _shown_p
