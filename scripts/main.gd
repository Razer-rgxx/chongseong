extends Node
## 시작점: 로비 → (방 안, 보정) → 게임. 실행 인자(-- 뒤): --host --join --local --lobby=이름 --nick=이름
## --autostart=N(호스트: N명 모이면 바로 시작) --quit-after=초 --real-mic --debug-net

var mic: Mic
var ui: LobbyUi
var session: NetSession = null
var game: Game = null
var args: Dictionary = {}
var _quit_t: float = -1.0


func _ready() -> void:
	Controls.register()
	args = _parse_args()
	mic = Mic.new()
	add_child(mic)
	if args.has("real-mic"):
		mic.use_real_mic()
	mic.calibrated.connect(_on_calibrated)
	ui = LobbyUi.new()
	add_child(ui)
	ui.host_pressed.connect(func(m: int, l: String, n: String) -> void: _connect(m, l, n, true))
	ui.join_pressed.connect(func(m: int, l: String, n: String) -> void: _connect(m, l, n, false))
	ui.calibrate_pressed.connect(_begin_calibration)
	ui.start_pressed.connect(func() -> void: if session != null: session.start_game())
	ui.leave_pressed.connect(func() -> void: _leave("방을 나갔습니다."))
	if args.has("nick"):
		ui.set_nick(str(args.nick))
	if args.has("lobby"):
		ui.set_lobby(str(args.lobby))
	if args.has("local"):
		ui.set_mode(LobbyUi.Mode.LOCAL)
	if args.has("quit-after"):
		_quit_t = float(args["quit-after"])
	if args.has("host") or args.has("join"):
		var mode: int = LobbyUi.Mode.LOCAL if args.has("local") else LobbyUi.Mode.GDSYNC
		_connect.call_deferred(mode, str(args.get("lobby", "쉿방")), str(args.get("nick", "손님")), args.has("host"))


func _parse_args() -> Dictionary:
	var out: Dictionary = {}
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			continue
		var kv: PackedStringArray = a.substr(2).split("=", true, 1)
		out[kv[0]] = kv[1] if kv.size() > 1 else true
	return out


func _connect(mode: int, lobby: String, nick: String, as_host: bool) -> void:
	if session != null:
		return
	var t: NetTransport = EnetTransport.new() if mode == LobbyUi.Mode.LOCAL else GdSyncTransport.new()
	session = NetSession.new()
	add_child(session)
	session.setup(t, nick)
	t.status_changed.connect(_on_net_status)
	session.roster_changed.connect(_refresh_room)
	session.started.connect(_enter_game)
	session.closed.connect(func(reason: String) -> void: _leave(reason))
	ui.set_status("연결하는 중...")
	if as_host:
		t.host(lobby)
	else:
		t.join(lobby)


func _on_net_status(s: int, text: String) -> void:
	match s:
		NetTransport.Status.IN_LOBBY:
			ui.show_room(session.is_host())
			ui.set_status(text)
			_refresh_room()
		NetTransport.Status.NO_KEYS:
			ui.set_status("GD-Sync 키가 없습니다")
			_drop_session()
		NetTransport.Status.FAILED:
			if game == null:
				ui.set_status(text)
				_drop_session()
		NetTransport.Status.CONNECTING:
			ui.set_status(text)


func _drop_session() -> void:
	if session != null:
		session.close()
		session.queue_free()
		session = null
	ui.show_menu()


func _leave(reason: String) -> void:
	if game != null:
		game.queue_free()
		game = null
		ui.visible = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_drop_session()
	ui.set_status(reason)


func _refresh_room() -> void:
	if session == null:
		return
	var lines: Array[String] = []
	for id in session.players:
		lines.append("%s%s%s" % [session.players[id], " (호스트)" if id == session.host_id else "", " (나)" if id == session.local_id else ""])
	ui.set_roster(lines)
	_update_mic_info()
	if session.is_host() and args.has("autostart") and session.players.size() >= int(args.autostart) and not session.in_game:
		session.start_game()


func _update_mic_info() -> void:
	if mic.baseline > 0.0:
		ui.set_mic_info("마이크 기준값 %.4f%s" % [mic.baseline, "  (가짜 마이크 키 켜짐: 1 속삭임, 2 보통, 3 큰 소리)" if mic.fake else ""])
	else:
		ui.set_mic_info("마이크 보정이 안 됐습니다. 보정을 먼저 해 주세요.")


func _begin_calibration() -> void:
	var hint: String = "평소 말하는 목소리로 3초 동안 말하세요."
	if mic.fake:
		hint += "\n(가짜 마이크: 3초 동안 2 키를 누르고 계세요)"
	ui.show_calibration(true, hint)
	mic.start_calibration()


func _process(dt: float) -> void:
	if mic.calibrating():
		ui.set_calib_progress(mic.calib_progress())
	if _quit_t >= 0.0:
		_quit_t -= dt
		if _quit_t < 0.0:
			if session != null:
				session.close()
			get_tree().quit()


func _on_calibrated(b: float) -> void:
	ui.show_calibration(false)
	ui.set_status("보정 완료(기준값 %.4f)" % b if b > 0.0 else "너무 조용합니다. 마이크를 확인하고 다시 해 주세요.")
	_update_mic_info()


func _enter_game() -> void:
	ui.visible = false
	game = Game.new()
	game.debug_net = args.has("debug-net")
	add_child(game)
	game.start(session, mic)
