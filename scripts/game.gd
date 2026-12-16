class_name Game
extends Node3D
## 한 판 화면: 거인, 내 몸, 다른 사람의 상자 몸, HUD. 규칙 판정은 호스트(다음 단계에서 잠 게이지), 여기서는 보여 주기와 내 몸만.

var session: NetSession
var mic: Mic
var level: GiantLevel
var player: ShhPlayer
var hud: Hud
var remotes: Dictionary = {}   # id -> RemoteBody
var debug_net: bool = false
var _dbg_t: float = 0.0


func start(p_session: NetSession, p_mic: Mic) -> void:
	session = p_session
	mic = p_mic
	level = GiantLevel.new()
	add_child(level)
	level.build()
	player = ShhPlayer.new()
	add_child(player)
	var slot: int = _slot_of(session.local_id)
	player.global_position = level.spawn_points[slot]
	player.look_at_dir(0.0, -0.1)   # -Z, 거인 쪽
	player.landed.connect(func(d: float, k: int) -> void: hud.show_fall(d, k))
	hud = Hud.new()
	add_child(hud)
	session.remote_state.connect(_on_remote_state)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _slot_of(id: int) -> int:
	var ids: Array = session.players.keys()
	ids.sort()
	return clampi(ids.find(id), 0, Tuning.MAX_PLAYERS - 1)


func _remote(id: int) -> RemoteBody:
	if remotes.has(id):
		return remotes[id]
	var rb := RemoteBody.new()
	add_child(rb)
	rb.setup(_slot_of(id), str(session.players.get(id, "?")))
	remotes[id] = rb
	return rb


func _on_remote_state(pid: int, _flags: int, pos: Vector3, yaw: float) -> void:
	_remote(pid).push_state(pos, yaw)


func _process(dt: float) -> void:
	if session == null:
		return
	var lv: int = mic.current_level()
	session.push_local(dt, player.flags(), player.global_position, player.yaw(), lv)
	hud.update_local(player.stamina, player.hanging, mic.ratio(), lv, mic.fake, mic.baseline <= 0.0)
	var lines: Array[String] = []
	for id in session.players:
		var l: int = int(session.levels.get(id, 0))
		if id == session.local_id:
			l = lv
		lines.append("%s%s  %s" % [session.players[id], " (나)" if id == session.local_id else "", MicLevels.level_name(l)])
		if id != session.local_id and remotes.has(id):
			remotes[id].set_noise(l)
			remotes[id].set_nick(str(session.players[id]))
	hud.set_roster(lines)
	# 나간 사람 치우기
	for id in remotes.keys():
		if not session.players.has(id):
			remotes[id].queue_free()
			remotes.erase(id)
	if debug_net:
		_dbg_t -= dt
		if _dbg_t <= 0.0:
			_dbg_t = 1.0
			print("[net] id=%d host=%s players=%d remotes=%d levels=%s loud=%s" % [session.local_id, session.is_host(), session.players.size(), remotes.size(), session.levels, session.has_loud])


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
