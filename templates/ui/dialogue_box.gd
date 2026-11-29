class_name TplDialogueBox
extends Control
## 대사 창(영화식): 말을 걸면 화면 위아래에 검은 띠가 내려와 장면을 좁히고, 아래 어두운 판에 이름과 대사가 한 글자씩 나온다.
## 다 나오면 오른쪽 아래에 "E 다음"/"E 닫기". 나오는 중에 다시 누르면 한꺼번에 다 보인다.
##
## 쓰는 법:  var d := TplDialogueBox.make(hud)
##          d.show_line("문지기", "언덕에 오르려거든 검부터 챙기게.")
##          입력에서:  if d.is_typing(): d.finish_typing()  else: 다음 줄 또는 d.hide_box()

@export var width: float = 1180.0
@export var height: float = 170.0
@export var bottom: float = 58.0
@export var bar_height: float = 46.0       ## 위아래 검은 띠
@export var chars_per_sec: float = 38.0
@export var name_color: Color = Color(0.95, 0.8, 0.5)
@export var text_color: Color = Color(0.93, 0.88, 0.78)
@export var line_color: Color = Color(0.78, 0.64, 0.4)
@export var next_text: String = "E  다음"
@export var close_text: String = "E  닫기"

var _name: Label
var _line: Label
var _hint: Label
var _bars: Array[ColorRect] = []
var _hold: bool = false
var _t: float = 0.0
var _chars: int = 0
var _bar: float = 0.0
var _last: bool = false


static func make(parent: Node) -> TplDialogueBox:
	var d := TplDialogueBox.new()
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for top in [true, false]:
		var b := ColorRect.new()
		b.color = Color(0, 0, 0, 0.94)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		b.offset_top = 0.0
		b.offset_bottom = 0.0
		parent.add_child(b)
		d._bars.append(b)
	parent.add_child(d)
	d._build()
	return d


func _build() -> void:
	set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	offset_left = -width / 2.0
	offset_right = width / 2.0
	offset_bottom = -bottom
	offset_top = -bottom - height
	var bg := TextureRect.new()
	bg.texture = TplNoticeBand.fade_texture(Color(0.012, 0.009, 0.007), 0.86, 0.18)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var rule := TextureRect.new()
	rule.texture = TplNoticeBand.fade_texture(line_color, 0.6, 0.2)
	rule.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rule.stretch_mode = TextureRect.STRETCH_SCALE
	rule.set_anchors_preset(Control.PRESET_TOP_WIDE)
	rule.offset_bottom = 1.0
	add_child(rule)
	_name = Label.new()
	_name.add_theme_font_size_override("font_size", 20)
	_name.add_theme_color_override("font_color", name_color)
	_name.position = Vector2(width * 0.13, 18)
	add_child(_name)
	_line = Label.new()
	_line.add_theme_font_size_override("font_size", 19)
	_line.add_theme_color_override("font_color", text_color)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.position = Vector2(width * 0.13, 56)
	_line.size = Vector2(width * 0.74, height - 70)
	_line.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	add_child(_line)
	_hint = Label.new()
	_hint.add_theme_font_size_override("font_size", 15)
	_hint.add_theme_color_override("font_color", Color(text_color, 0.75))
	_hint.position = Vector2(width * 0.82, height - 36)
	add_child(_hint)
	modulate.a = 0.0
	visible = false


func show_line(who: String, text: String, last: bool = false) -> void:
	_name.text = who
	_line.text = text
	_chars = text.length()
	_line.visible_characters = 0
	_t = 0.0
	_last = last
	_hint.visible = false
	_hold = true
	visible = true


func is_typing() -> bool:
	return _line.visible_characters >= 0 and _line.visible_characters < _chars


func finish_typing() -> void:
	_line.visible_characters = -1


func hide_box() -> void:
	_hold = false


func is_showing() -> bool:
	return _hold


func _process(delta: float) -> void:
	var want: float = 1.0 if _hold else 0.0
	modulate.a = move_toward(modulate.a, want, delta / (0.2 if _hold else 0.3))
	_bar = move_toward(_bar, want, delta / 0.35)
	var e: float = _bar * _bar * (3.0 - 2.0 * _bar)
	_bars[0].offset_bottom = bar_height * e
	_bars[1].offset_top = -bar_height * e
	if not _hold and modulate.a <= 0.0:
		visible = false
		return
	if is_typing():
		_t += delta
		_line.visible_characters = mini(_chars, int(_t * chars_per_sec))
	if not is_typing() and _hold:
		_line.visible_characters = -1
		_hint.text = close_text if _last else next_text
		_hint.visible = true
