class_name Hud
extends CanvasLayer
## 게임 중 화면 글자. 스태미나, 내 소음 단계, 마지막 낙하, 같은 방 사람들의 소음.

var _stamina: ProgressBar
var _mic_bar: ProgressBar
var _mic_label: Label
var _fall: Label
var _roster: Label
var _help: Label


func _ready() -> void:
	var cross := Label.new()
	cross.text = "+"
	cross.set_anchors_preset(Control.PRESET_CENTER)
	cross.add_theme_font_size_override("font_size", 22)
	add_child(cross)

	_stamina = ProgressBar.new()
	_stamina.max_value = Tuning.STAMINA_MAX
	_stamina.custom_minimum_size = Vector2(260, 20)
	_stamina.position = Vector2(20, 660)
	_stamina.show_percentage = false
	add_child(_stamina)
	var sl := Label.new()
	sl.text = "스태미나"
	sl.position = Vector2(20, 634)
	add_child(sl)

	_mic_label = Label.new()
	_mic_label.position = Vector2(20, 14)
	add_child(_mic_label)
	_mic_bar = ProgressBar.new()
	_mic_bar.max_value = Tuning.LOUD_FROM * 1.5
	_mic_bar.custom_minimum_size = Vector2(260, 14)
	_mic_bar.position = Vector2(20, 42)
	_mic_bar.show_percentage = false
	add_child(_mic_bar)

	_fall = Label.new()
	_fall.position = Vector2(20, 70)
	add_child(_fall)

	_roster = Label.new()
	_roster.position = Vector2(1000, 14)
	add_child(_roster)

	_help = Label.new()
	_help.text = "WASD 이동  Space 점프  E나 좌클릭을 누르고 있으면 잡기  Esc 마우스 풀기" + ("  1/2/3 가짜 마이크" if Tuning.FAKE_MIC_KEYS else "")
	_help.position = Vector2(300, 690)
	add_child(_help)


func update_local(stamina: float, hanging: bool, mic_ratio: float, level: int, fake: bool, uncalibrated: bool) -> void:
	_stamina.value = stamina
	_mic_bar.value = mic_ratio
	var tag: String = "(가짜 키)" if fake else ""
	_mic_label.text = "소음 %s %s  기준 대비 %d%%%s%s" % [MicLevels.level_name(level), tag, int(mic_ratio * 100.0), "  [매달림]" if hanging else "", "  (보정 안 됨)" if uncalibrated else ""]


func show_fall(drop: float, kind: int) -> void:
	_fall.text = "낙하 %.1fm  %s" % [drop, FallRules.kind_name(kind)]


func set_roster(lines: Array[String]) -> void:
	_roster.text = "\n".join(lines)
