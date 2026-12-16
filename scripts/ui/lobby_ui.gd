class_name LobbyUi
extends Control
## 로비 화면: 닉네임, 로비 이름, 연결 방식(GD-Sync / 로컬 ENet), 호스트·참가, 방 안(사람 목록, 마이크 보정, 시작).

signal host_pressed(mode: int, lobby: String, nick: String)
signal join_pressed(mode: int, lobby: String, nick: String)
signal calibrate_pressed()
signal start_pressed()
signal leave_pressed()

enum Mode { GDSYNC, LOCAL }

var _nick: LineEdit
var _lobby: LineEdit
var _mode: OptionButton
var _status: Label
var _menu: VBoxContainer
var _room: VBoxContainer
var _roster: Label
var _mic_info: Label
var _start: Button
var _calib: VBoxContainer
var _calib_label: Label
var _calib_bar: ProgressBar


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.09, 0.08, 0.1)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(460, 0)
	col.add_theme_constant_override("separation", 10)
	center.add_child(col)
	var title := Label.new()
	title.text = "쉿, 거인"
	title.add_theme_font_size_override("font_size", 44)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	var sub := Label.new()
	sub.text = "v0.1  속삭이며 오르고, 비명은 삼가라"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(sub)

	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 8)
	col.add_child(_menu)
	_nick = _line(_menu, "닉네임", "손님%d" % (randi() % 90 + 10))
	_lobby = _line(_menu, "로비 이름", "쉿방")
	var mrow := HBoxContainer.new()
	var ml := Label.new()
	ml.text = "연결"
	ml.custom_minimum_size = Vector2(90, 0)
	mrow.add_child(ml)
	_mode = OptionButton.new()
	_mode.add_item("GD-Sync (친구와 인터넷)", Mode.GDSYNC)
	_mode.add_item("로컬 ENet (같은 컴퓨터, 127.0.0.1)", Mode.LOCAL)
	_mode.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mrow.add_child(_mode)
	_menu.add_child(mrow)
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 8)
	var hb := Button.new()
	hb.text = "호스트 만들기"
	hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.pressed.connect(func() -> void: host_pressed.emit(_mode.get_selected_id(), _lobby.text, _nick.text))
	var jb := Button.new()
	jb.text = "로비 이름으로 참가"
	jb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	jb.pressed.connect(func() -> void: join_pressed.emit(_mode.get_selected_id(), _lobby.text, _nick.text))
	brow.add_child(hb)
	brow.add_child(jb)
	_menu.add_child(brow)

	_room = VBoxContainer.new()
	_room.add_theme_constant_override("separation", 8)
	_room.visible = false
	col.add_child(_room)
	_roster = Label.new()
	_room.add_child(_roster)
	_mic_info = Label.new()
	_room.add_child(_mic_info)
	var cb := Button.new()
	cb.text = "마이크 보정 (평소 목소리로 3초)"
	cb.pressed.connect(func() -> void: calibrate_pressed.emit())
	_room.add_child(cb)
	_start = Button.new()
	_start.text = "시작 (호스트만)"
	_start.pressed.connect(func() -> void: start_pressed.emit())
	_room.add_child(_start)
	var lb := Button.new()
	lb.text = "나가기"
	lb.pressed.connect(func() -> void: leave_pressed.emit())
	_room.add_child(lb)

	_calib = VBoxContainer.new()
	_calib.visible = false
	col.add_child(_calib)
	_calib_label = Label.new()
	_calib_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_calib.add_child(_calib_label)
	_calib_bar = ProgressBar.new()
	_calib_bar.max_value = 1.0
	_calib.add_child(_calib_bar)

	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_status)


func _line(parent: Control, label: String, text: String) -> LineEdit:
	var row := HBoxContainer.new()
	var l := Label.new()
	l.text = label
	l.custom_minimum_size = Vector2(90, 0)
	row.add_child(l)
	var e := LineEdit.new()
	e.text = text
	e.max_length = 20
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(e)
	parent.add_child(row)
	return e


func set_status(text: String) -> void:
	_status.text = text


func show_menu() -> void:
	_menu.visible = true
	_room.visible = false
	_calib.visible = false


func show_room(is_host: bool) -> void:
	_menu.visible = false
	_room.visible = true
	_calib.visible = false
	_start.visible = is_host


func set_roster(lines: Array[String]) -> void:
	_roster.text = "방 안 (%d/%d)\n" % [lines.size(), Tuning.MAX_PLAYERS] + "\n".join(lines)


func set_mic_info(text: String) -> void:
	_mic_info.text = text


func show_calibration(on: bool, text: String = "") -> void:
	_calib.visible = on
	_room.visible = not on
	_calib_label.text = text


func set_calib_progress(p: float) -> void:
	_calib_bar.value = p


func set_nick(n: String) -> void:
	_nick.text = n


func set_lobby(n: String) -> void:
	_lobby.text = n


func set_mode(m: int) -> void:
	_mode.select(_mode.get_item_index(m))
