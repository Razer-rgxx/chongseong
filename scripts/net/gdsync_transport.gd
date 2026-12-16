class_name GdSyncTransport
extends NetTransport
## GD-Sync 전송(중계 서버라 포트를 열 필요 없음). 로비 이름으로 만들고 들어간다. 최대 4명.
## 플러그인은 autoload로 두지 않고 처음 쓸 때 /root/GDSync로 올린다(키가 없으면 올리지도 않는다).
## 키는 git에 올리지 않고 user://gdsync_keys.cfg([keys] public, private)에서 읽는다. 없으면 NO_KEYS.
## 플러그인 API는 call로만 닿는다(플러그인이 없어도 이 파일은 열린다).

const PLUGIN_SCRIPT: String = "res://addons/GD-Sync/MultiplayerClient.gd"
const NODE_NAME: String = "GDSync"
const SIGNALS: Array[String] = ["connected", "connection_failed", "disconnected", "lobby_created", "lobby_creation_failed",
		"lobby_joined", "lobby_join_failed", "client_joined", "client_left"]

## 키 파일 자리(시험은 다른 경로를 넣는다).
static var keys_path: String = Tuning.GDSYNC_KEYS_PATH

var lobby_name: String = ""
var _want_host: bool = false
var _gd: Variant = null
var _relay: NetRelay = null
var _hooked: bool = false
var _closed: bool = false
var _started: bool = false
var _t: float = 0.0


static func load_keys() -> Dictionary:
	var out: Dictionary = {"public": "", "private": ""}
	var cfg := ConfigFile.new()
	if cfg.load(keys_path) == OK:
		out.public = str(cfg.get_value("keys", "public", "")).strip_edges()
		out.private = str(cfg.get_value("keys", "private", "")).strip_edges()
	return out


static func has_keys() -> bool:
	var k: Dictionary = load_keys()
	return k.public != "" and k.private != ""


static func plugin_present() -> bool:
	return ResourceLoader.exists(PLUGIN_SCRIPT)


## 키 파일이 있어야 할 실제 컴퓨터 경로(안내용).
static func keys_os_path() -> String:
	return ProjectSettings.globalize_path(keys_path)


## 로비 이름을 GD-Sync에 쓸 수 있게 다듬는다(공백 제거, 접두사).
static func full_name(lobby: String) -> String:
	var s: String = lobby.strip_edges().replace(" ", "_")
	return Tuning.GDSYNC_PREFIX + s.substr(0, 24)


func host(lobby: String) -> void:
	_start(lobby, true)


func join(lobby: String) -> void:
	_start(lobby, false)


func _start(lobby: String, as_host: bool) -> void:
	if _started or _closed:
		return
	if lobby.strip_edges() == "":
		set_status(Status.FAILED, "로비 이름을 적어 주세요.")
		return
	if not plugin_present():
		set_status(Status.FAILED, "GD-Sync 플러그인이 없습니다(addons/GD-Sync).")
		return
	if not has_keys():
		set_status(Status.NO_KEYS, "GD-Sync 키가 없습니다")
		return
	_started = true
	_want_host = as_host
	lobby_name = full_name(lobby)
	_t = 0.0
	set_status(Status.CONNECTING, "서버에 접속하는 중")
	_boot()


func _boot() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		set_status(Status.FAILED, "장면 트리가 없습니다.")
		return
	_gd = tree.root.get_node_or_null(NODE_NAME)
	if _gd == null:
		var scr := load(PLUGIN_SCRIPT) as GDScript
		_gd = scr.new()
		(_gd as Node).name = NODE_NAME
		tree.root.add_child.call_deferred(_gd)
		await tree.process_frame
		await tree.process_frame
	if _closed:
		return
	var keys: Dictionary = load_keys()
	var cc: Variant = _gd.get("_connection_controller")
	if cc != null and (str(cc.get("_PUBLIC_KEY")) == "" or str(cc.get("_PRIVATE_KEY")) == ""):
		cc.set("_PUBLIC_KEY", keys.public)
		cc.set("_PRIVATE_KEY", keys.private)
		var lg: Variant = _gd.get("_logger")
		if lg != null:
			lg.call("register_redacted_value", keys.public)
			lg.call("register_redacted_value", keys.private)
	_relay = NetRelay.ensure(tree)
	_relay.transport = self
	_gd.call("expose_func", Callable(_relay, "receive"))
	_hook(true)
	if bool(_gd.call("is_active")) and int(_gd.call("get_client_id")) >= 0:
		_on_connected()
	else:
		_gd.call("start_multiplayer")


func _hook(on: bool) -> void:
	if on == _hooked or _gd == null or not is_instance_valid(_gd):
		return
	_hooked = on
	for s in SIGNALS:
		var c := Callable(self, "_on_" + s)
		if on:
			(_gd as Object).connect(s, c)
		elif (_gd as Object).is_connected(s, c):
			(_gd as Object).disconnect(s, c)


func _on_connected() -> void:
	if _closed:
		return
	my_id = int(_gd.call("get_client_id"))
	if _want_host:
		_gd.call("lobby_create", lobby_name, "", true, Tuning.MAX_PLAYERS, {"game": Tuning.GDSYNC_TAG_GAME})
	else:
		_gd.call("lobby_join", lobby_name)


func _on_connection_failed(error: int) -> void:
	if _closed:
		return
	_started = false
	set_status(Status.FAILED, "키가 틀렸습니다. 공개 키와 비밀 키를 확인하세요." if error == 0 else "서버에 닿지 않습니다.")


func _on_disconnected() -> void:
	if _closed:
		return
	_started = false
	set_status(Status.FAILED, "서버와의 연결이 끊겼습니다.")


func _on_lobby_created(n: String) -> void:
	if _closed:
		return
	lobby_name = n
	_gd.call("lobby_join", n)


func _on_lobby_creation_failed(_n: String, _error: int) -> void:
	if not _closed:
		set_status(Status.FAILED, "방을 만들지 못했습니다(같은 이름의 방이 있을 수 있음).")


func _on_lobby_joined(n: String) -> void:
	if _closed:
		return
	lobby_name = n
	is_host = _want_host
	my_id = int(_gd.call("get_client_id"))
	set_status(Status.IN_LOBBY, "방에 들어왔습니다")


func _on_lobby_join_failed(_n: String, _error: int) -> void:
	if not _closed:
		set_status(Status.FAILED, "방에 들어가지 못했습니다(이름이 틀렸거나 가득 참).")


func _on_client_joined(id: int) -> void:
	if not _closed and id != my_id and status == Status.IN_LOBBY:
		peer_joined.emit(id)


func _on_client_left(id: int) -> void:
	if not _closed and id != my_id:
		peer_left.emit(id)


func peers() -> Array[int]:
	var out: Array[int] = []
	if _gd == null or _closed or status != Status.IN_LOBBY or not is_instance_valid(_gd):
		return out
	for id in _gd.call("lobby_get_all_clients"):
		if int(id) != my_id:
			out.append(int(id))
	return out


func send_to(id: int, data: PackedByteArray, reliable: bool = false) -> void:
	if status != Status.IN_LOBBY or _gd == null or _relay == null or not is_instance_valid(_gd):
		return
	_gd.callv("call_func_on" if reliable else "call_func_on_unreliable", [id, Callable(_relay, "receive"), NetTransport.wrap(my_id, data)])


func poll(dt: float) -> void:
	if status == Status.CONNECTING:
		_t += dt
		if _t > Tuning.CONNECT_TIMEOUT:
			_started = false
			set_status(Status.FAILED, "서버에 닿지 않습니다.")


func close() -> void:
	if _closed:
		return
	_closed = true
	if _gd != null and is_instance_valid(_gd):
		_hook(false)
		if bool(_gd.call("is_active")):
			if lobby_name != "":
				_gd.call("lobby_leave")
			_gd.call("stop_multiplayer")
	if _relay != null and is_instance_valid(_relay):
		_relay.transport = null
		_relay.queue_free()
	_relay = null
	if status != Status.NO_KEYS and status != Status.FAILED:
		set_status(Status.CLOSED)
