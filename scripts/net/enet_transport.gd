class_name EnetTransport
extends NetTransport
## ENet 로컬 대체 경로(127.0.0.1, 같은 컴퓨터 창 두 개). GD-Sync가 안 될 때 쓴다. 방 이름은 쓰지 않는다.

var _tree: SceneTree = null
var _relay: NetRelay = null
var _peer: ENetMultiplayerPeer = null
var _t: float = 0.0
var _hooked: bool = false
var _closed: bool = false


func _setup() -> bool:
	_tree = Engine.get_main_loop() as SceneTree
	if _tree == null:
		set_status(Status.FAILED, "장면 트리가 없습니다.")
		return false
	_relay = NetRelay.ensure(_tree)
	_relay.transport = self
	return true


func _hook() -> void:
	var mp: MultiplayerAPI = _tree.get_multiplayer()
	mp.peer_connected.connect(_on_peer_connected)
	mp.peer_disconnected.connect(_on_peer_disconnected)
	mp.connected_to_server.connect(_on_connected)
	mp.connection_failed.connect(_on_failed)
	mp.server_disconnected.connect(_on_server_gone)
	_hooked = true


func host(_lobby: String) -> void:
	if not _setup():
		return
	_peer = ENetMultiplayerPeer.new()
	_peer.set_bind_ip("127.0.0.1")
	var err: int = _peer.create_server(Tuning.ENET_PORT, Tuning.MAX_PLAYERS - 1)
	if err != OK:
		set_status(Status.FAILED, "방을 만들지 못했습니다(포트 %d가 이미 쓰이는 중일 수 있음)." % Tuning.ENET_PORT)
		return
	_hook()
	_tree.get_multiplayer().multiplayer_peer = _peer
	is_host = true
	my_id = 1
	set_status(Status.IN_LOBBY, "방을 만들었습니다(로컬 127.0.0.1)")


func join(_lobby: String) -> void:
	if not _setup():
		return
	_peer = ENetMultiplayerPeer.new()
	var err: int = _peer.create_client("127.0.0.1", Tuning.ENET_PORT)
	if err != OK:
		set_status(Status.FAILED, "접속하지 못했습니다.")
		return
	_hook()
	_tree.get_multiplayer().multiplayer_peer = _peer
	is_host = false
	_t = 0.0
	set_status(Status.CONNECTING, "접속하는 중(로컬 127.0.0.1)")


func peers() -> Array[int]:
	var out: Array[int] = []
	if _tree == null or _closed or _peer == null:
		return out
	for p in _tree.get_multiplayer().get_peers():
		out.append(int(p))
	return out


func send_to(id: int, data: PackedByteArray, reliable: bool = false) -> void:
	if _relay == null or _closed or status != Status.IN_LOBBY:
		return
	_relay.rpc_id(id, "enet_reliable" if reliable else "enet_unreliable", NetTransport.wrap(my_id, data))


func poll(dt: float) -> void:
	if status == Status.CONNECTING:
		_t += dt
		if _t > Tuning.CONNECT_TIMEOUT:
			set_status(Status.FAILED, "서버에 닿지 않습니다. 호스트가 먼저 떠 있어야 합니다.")


func _on_connected() -> void:
	my_id = _tree.get_multiplayer().get_unique_id()
	set_status(Status.IN_LOBBY, "들어왔습니다(로컬)")


func _on_failed() -> void:
	set_status(Status.FAILED, "접속하지 못했습니다.")


func _on_server_gone() -> void:
	set_status(Status.CLOSED, "호스트가 나갔습니다.")
	peer_left.emit(1)


func _on_peer_connected(id: int) -> void:
	peer_joined.emit(id)


func _on_peer_disconnected(id: int) -> void:
	peer_left.emit(id)


func close() -> void:
	if _closed:
		return
	_closed = true
	if _tree != null and _hooked:
		var mp: MultiplayerAPI = _tree.get_multiplayer()
		for pair in [[mp.peer_connected, _on_peer_connected], [mp.peer_disconnected, _on_peer_disconnected],
				[mp.connected_to_server, _on_connected], [mp.connection_failed, _on_failed], [mp.server_disconnected, _on_server_gone]]:
			if (pair[0] as Signal).is_connected(pair[1]):
				(pair[0] as Signal).disconnect(pair[1])
		mp.multiplayer_peer = OfflineMultiplayerPeer.new()
	if _peer != null:
		_peer.close()
	if _relay != null and is_instance_valid(_relay):
		_relay.transport = null
		_relay.queue_free()
	_relay = null
	if status != Status.FAILED:
		set_status(Status.CLOSED)
