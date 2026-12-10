class_name TouchControls
extends Control
## 모바일 조작: 왼쪽 가상 이동 막대, 오른쪽 단추(베기·점프·구르기·기술 3개, 검의 시련에서는 최대 5개). 여러 손가락을 따로 읽는다.
## PC에서는 키보드로도: ←→ 또는 A D 이동, ↑ W 스페이스 점프, J 베기, K 또는 Shift 구르기, U I O 또는 1 2 3 기술(4·5번째는 5 6), P 또는 4 회복약.
## 눌린 순간은 다음 틱에 한 번만 나가도록 모아 두었다가 take_input()으로 꺼낸다.

const STICK_R: float = 110.0
const KNOB_R: float = 46.0
const DEAD: float = 0.25

## 단추: 이름, 가운데(1280×720 기준, 오른쪽 아래에서 잰다), 반지름.
const BUTTONS: Array[Dictionary] = [
	{"id": "slash", "label": "베기", "at": Vector2(-135, -125), "r": 70.0},
	{"id": "jump", "label": "점프", "at": Vector2(-275, -75), "r": 46.0},
	{"id": "roll", "label": "구르기", "at": Vector2(-85, -280), "r": 46.0},
	{"id": "skill0", "label": "", "at": Vector2(-400, -90), "r": 50.0},
	{"id": "skill1", "label": "", "at": Vector2(-340, -215), "r": 50.0},
	{"id": "skill2", "label": "", "at": Vector2(-215, -305), "r": 50.0},
	{"id": "potion", "label": "약", "at": Vector2(-70, -420), "r": 38.0},
]

## 기술 4~5개일 때: 베기 단추를 가운데 두고 바깥 둘레(반지름 SKILL_RING)에 기술을 고르게 늘어놓는다(왼쪽 → 위).
const SKILL_RING: float = 300.0
const SKILL_R_MANY: float = 50.0
const POTION_AT_MANY: Vector2 = Vector2(-60, -500)

## 지금 쓰는 단추 배치(기술 수에 따라 set_skill_count가 바꾼다).
var buttons: Array[Dictionary] = BUTTONS.duplicate(true)
var _stick_touch: int = -1
var _stick_center: Vector2 = Vector2.ZERO
var _stick_knob: Vector2 = Vector2.ZERO
var _btn_touch: Dictionary = {}   # 손가락 번호 → 단추 id
var _pressed: Dictionary = {}     # 이번 틱에 새로 눌린 단추
var _held: Dictionary = {}
var skill_names: PackedStringArray = ["", "", "", "", ""]
## 0~1: 남은 재사용 대기 비율.
var skill_cd: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var skill_ok: Array[bool] = [true, true, true, true, true]
var skill_count: int = 3
var attack_ok: bool = true
var potion_count: int = 0
var potion_ok: bool = false
var _font: Font


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = load(UiTheme.FONT_PATH) if ResourceLoader.exists(UiTheme.FONT_PATH) else ThemeDB.fallback_font


## 기술 단추 수(3~5). 4개 이상이면 겹치지 않게 다시 놓는다: 베기 단추 둘레 바깥 고리에 왼쪽부터 위로, 약은 더 위로.
func set_skill_count(n: int) -> void:
	skill_count = clampi(n, 1, skill_names.size())
	buttons = BUTTONS.duplicate(true)
	if skill_count <= 3:
		return
	var keep: Array[Dictionary] = []
	var center: Vector2 = Vector2.ZERO
	for b: Dictionary in buttons:
		if String(b["id"]) == "slash":
			center = b["at"]
		if not String(b["id"]).begins_with("skill") and String(b["id"]) != "potion":
			keep.append(b)
	for i: int in skill_count:
		# 180°(왼쪽) → 92°(거의 위)
		var a: float = deg_to_rad(180.0 - 88.0 * i / float(skill_count - 1))
		keep.append({"id": "skill%d" % i, "label": "", "at": center + Vector2(cos(a), -sin(a)) * SKILL_RING, "r": SKILL_R_MANY})
	keep.append({"id": "potion", "label": "약", "at": POTION_AT_MANY, "r": 38.0})
	buttons = keep


func _btn_pos(b: Dictionary) -> Vector2:
	return size + (b["at"] as Vector2)


func _stick_home() -> Vector2:
	return Vector2(190, size.y - 170)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var t: InputEventScreenTouch = event
		if t.pressed:
			_touch_down(t.index, t.position)
		else:
			_touch_up(t.index)
	elif event is InputEventScreenDrag:
		var d: InputEventScreenDrag = event
		if d.index == _stick_touch:
			_stick_knob = (d.position - _stick_center).limit_length(STICK_R)
			queue_redraw()
	elif event is InputEventKey and not event.is_echo():
		var k: InputEventKey = event
		var id: String = _key_id(k.physical_keycode)
		if id != "":
			if k.pressed:
				_pressed[id] = true
				_held[id] = true
			else:
				_held.erase(id)


func _key_id(code: Key) -> String:
	match code:
		KEY_UP, KEY_W, KEY_SPACE:
			return "jump"
		KEY_J, KEY_Z:
			return "slash"
		KEY_K, KEY_SHIFT, KEY_X:
			return "roll"
		KEY_U, KEY_1:
			return "skill0"
		KEY_I, KEY_2:
			return "skill1"
		KEY_O, KEY_3:
			return "skill2"
		KEY_5:
			return "skill3"
		KEY_6:
			return "skill4"
		KEY_P, KEY_4:
			return "potion"
	return ""


func _touch_down(index: int, p: Vector2) -> void:
	for b: Dictionary in buttons:
		if p.distance_to(_btn_pos(b)) <= float(b["r"]) + 14.0:
			_btn_touch[index] = b["id"]
			_pressed[b["id"]] = true
			_held[b["id"]] = true
			queue_redraw()
			return
	if p.x < size.x * 0.5 and _stick_touch < 0:
		_stick_touch = index
		_stick_center = p
		_stick_knob = Vector2.ZERO
		queue_redraw()


func _touch_up(index: int) -> void:
	if index == _stick_touch:
		_stick_touch = -1
		_stick_knob = Vector2.ZERO
	if _btn_touch.has(index):
		_held.erase(_btn_touch[index])
		_btn_touch.erase(index)
	queue_redraw()


## 이동 축(-1~1): 막대 또는 키보드.
func move_axis() -> float:
	var kb: float = 0.0
	if Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A):
		kb -= 1.0
	if Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D):
		kb += 1.0
	if kb != 0.0:
		return kb
	if _stick_touch < 0:
		return 0.0
	var x: float = _stick_knob.x / STICK_R
	return 0.0 if absf(x) < DEAD else signf(x)


## 한 틱 입력(Battle.step에 넘길 사전). 눌린 순간은 여기서 비운다.
func take_input() -> Dictionary:
	var inp: Dictionary = {"move": move_axis()}
	if _pressed.has("jump") or (_stick_touch >= 0 and _stick_knob.y < -STICK_R * 0.6 and not _held.has("stick_jump")):
		inp["jump"] = true
	if _stick_touch >= 0 and _stick_knob.y < -STICK_R * 0.6:
		_held["stick_jump"] = true
	else:
		_held.erase("stick_jump")
	if _pressed.has("slash"):
		inp["slash"] = true
	if _pressed.has("roll"):
		inp["roll"] = true
	for i: int in skill_count:
		if _pressed.has("skill%d" % i):
			inp["skill"] = i
	if _pressed.has("potion"):
		inp["potion"] = true
	_pressed.clear()
	return inp


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	# 막대
	var home: Vector2 = _stick_center if _stick_touch >= 0 else _stick_home()
	draw_circle(home, STICK_R, Color(1, 1, 1, 0.07))
	draw_arc(home, STICK_R, 0.0, TAU, 48, Color(1, 1, 1, 0.25), 3.0)
	draw_circle(home + _stick_knob, KNOB_R, Color(1, 1, 1, 0.22 if _stick_touch >= 0 else 0.12))
	# 단추
	for b: Dictionary in buttons:
		var p: Vector2 = _btn_pos(b)
		var r: float = b["r"]
		var id: String = b["id"]
		var held: bool = _held.has(id)
		var ok: bool = true
		var label: String = b["label"]
		var cd: float = 0.0
		if id.begins_with("skill"):
			var i: int = int(id.substr(5))
			label = skill_names[i]
			ok = skill_ok[i]
			cd = skill_cd[i]
		elif id == "slash":
			ok = attack_ok
		elif id == "potion":
			ok = potion_ok
			label = "약 %d" % potion_count
		var fill: Color = Color(1, 1, 1, 0.28 if held else 0.13)
		if not ok:
			fill = Color(0.4, 0.4, 0.45, 0.18)
		draw_circle(p, r, fill)
		if cd > 0.0:
			draw_arc(p, r - 5.0, -PI / 2.0, -PI / 2.0 + TAU * cd, 40, Color(0, 0, 0, 0.55), 10.0)
		draw_arc(p, r, 0.0, TAU, 48, Color(1, 0.85, 0.5, 0.65) if ok else Color(1, 1, 1, 0.2), 3.0)
		_draw_label(p, r, label, Color(1, 1, 1, 0.95 if ok else 0.45))


## 단추 글: 22로 들어가면 한 줄, 아니면 빈칸에서 두 줄, 그래도 넘치면 11.
func _draw_label(p: Vector2, r: float, text: String, col: Color) -> void:
	var room: float = r * 2.0 - 10.0
	var lines: PackedStringArray = [text]
	var fs: int = 22
	if _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
		var cut: int = -1
		for i: int in text.length():
			if text[i] == " " and (cut < 0 or absi(i - text.length() / 2) < absi(cut - text.length() / 2)):
				cut = i
		if cut > 0:
			lines = [text.substr(0, cut), text.substr(cut + 1)]
		for ln: String in lines:
			if _font.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
				fs = 11
	var lh: float = fs * 1.1
	var y0: float = p.y - lh * (lines.size() - 1) / 2.0 + fs * 0.35
	for k: int in lines.size():
		var tw: float = minf(_font.get_string_size(lines[k], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, room)
		draw_string(_font, Vector2(p.x - tw / 2.0, y0 + k * lh), lines[k], HORIZONTAL_ALIGNMENT_LEFT, room, fs, col)
