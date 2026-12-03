class_name AdminHost
extends Node
## 관리자 계정일 때 루트에 서서, 검 콘솔(` / F6)이 없는 장면(들판·무덤·마을)에서도 같은 콘솔을 연다(docs/account.md).
## 언덕(main)은 자기 콘솔이 있어 건드리지 않는다. 장면의 `rules`(Rules)가 있으면 그것으로 검·조각·날씨를 돌린다.
## 열려 있는 동안 트리를 멈춘다.

const NAME: String = "AdminHost"

var _layer: CanvasLayer
var _console: SwordConsole
var _was_paused: bool = false
var _was_mouse: Input.MouseMode = Input.MOUSE_MODE_VISIBLE


static func ensure() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root.get_node_or_null(NAME) != null:
		return
	var h := AdminHost.new()
	h.name = NAME
	tree.root.add_child.call_deferred(h)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


## 임시 개발용(Account.DEV_ADMIN_KEY, 출시 때 false): 숫자 1을 누르면 이 세션만 관리자가 되고 바로 관리 콘솔이 열린다
## (2026-11-30 사용자: "어드민 키는 1로"). 그동안 1은 검 칸 1 대신 콘솔이다(칸은 Q로 바꾼다).
## 글자를 치는 중이거나 1로 고르는 창(검 고르기·제단·갈림길)이 떠 있으면 원래대로 둔다.
func _input(event: InputEvent) -> void:
	if not Account.DEV_ADMIN_KEY:
		return
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	# 키보드마다(68키 등)·입력기마다 오는 값이 달라 셋 중 하나라도 1이면 받는다
	if k.physical_keycode != KEY_1 and k.keycode != KEY_1 and k.unicode != 49 and k.keycode != KEY_KP_1:
		return
	print("[관리] 1 키 받음")
	var focus: Control = get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit:
		print("[관리] 글 입력 중이라 안 엶: ", focus.get_path())
		return
	if _console != null and _console.visible:
		return
	var scene: Node = get_tree().current_scene
	if scene == null or _picking(scene):
		print("[관리] 고르기 창이 떠 있어 안 엶")
		return
	if not Account.is_admin():
		Account.dev_admin = true
		_notify("관리자 켜짐 (이 판만) · 1 또는 ` · F6으로 콘솔")
	var own: Variant = scene.get("_console")   # 언덕은 자기 콘솔이 있다
	if own is SwordConsole:
		if (own as SwordConsole).visible:
			return
		if scene.has_method("_capture"):
			scene.call("_capture", false)
		(own as SwordConsole).open()
	else:
		_open(scene)
	get_viewport().set_input_as_handled()


## 1로 무언가를 고르는 창이 떠 있나(언덕의 검 고르기·제단·갈림길).
func _picking(scene: Node) -> bool:
	var hud: Variant = scene.get("_hud")
	if hud is Object:
		for m in ["choice_open", "altar_is_open", "map_open"]:
			if (hud as Object).has_method(m) and bool((hud as Object).call(m)):
				return true
	return false


func _notify(text: String) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 101
	add_child(layer)
	var b := Band.make(layer, 90.0, 720.0, 46.0, 20)
	b.show_for(text, 2.2)
	get_tree().create_timer(3.0).timeout.connect(layer.queue_free)


func _unhandled_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo or not Account.is_admin():
		return
	if k.physical_keycode != KEY_QUOTELEFT and k.physical_keycode != KEY_F6:
		return
	var scene: Node = get_tree().current_scene
	if scene == null or scene.get("_console") != null:
		return   # 언덕은 자기 콘솔이 있다
	if _console != null and _console.visible:
		return
	_open(scene)
	get_viewport().set_input_as_handled()


func _open(scene: Node) -> void:
	if _console == null:
		_layer = CanvasLayer.new()
		_layer.layer = 100
		add_child(_layer)
		_console = SwordConsole.new()
		_console.process_mode = Node.PROCESS_MODE_ALWAYS
		_console.setup(GameData.load_default())
		_layer.add_child(_console)
		_console.closed.connect(_on_closed)
		_console.picked.connect(_on_pick)
		_console.shards_given.connect(_on_shards)
		_console.command.connect(_on_command)
	_was_paused = get_tree().paused
	_was_mouse = Input.mouse_mode
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_console.open()


func _on_closed() -> void:
	get_tree().paused = _was_paused
	Input.mouse_mode = _was_mouse


func _rules() -> Rules:
	var s: Node = get_tree().current_scene
	return s.get("rules") as Rules if s != null else null


func _meta() -> Meta:
	var s: Node = get_tree().current_scene
	var m: Variant = s.get("meta") if s != null else null
	return m as Meta if m is Meta else Meta.load_or_new()


func _on_pick(d: SwordData, slot: int) -> void:
	var r := _rules()
	if r == null:
		return
	var k: int = slot if slot >= 0 else r.active
	r.give(d, k)
	if r.active != k:
		r.swap(k)


func _on_shards(n: int) -> void:
	var m := _meta()
	m.shards = maxi(0, m.shards + n)
	m.save()


func _on_command(cmd: Dictionary) -> void:
	AdminCmd.apply(cmd, _rules(), _meta())
	# 마을에서 `균열 터짐`을 치면 다시 들어올 필요 없이 바로 방어전(2026-12-02 "균열이 안 터짐")
	var s: Node = get_tree().current_scene
	if cmd.get("name", "") == "균열" and s != null and s.has_method("_start_defense"):
		s.call_deferred("_start_defense")
	if cmd.get("name", "") in ["잠금", "터렛"] and s != null and s.has_method("_refresh_locks"):
		s.call_deferred("_refresh_locks")
