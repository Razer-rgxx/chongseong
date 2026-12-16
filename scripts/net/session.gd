class_name NetSession
extends Node
## 방 안의 약속(호스트 한 곳이 판정). 동기화는 셋뿐이다:
##  1) 몸 위치(STATE): 각자 자기 몸을 호스트로 보내면 호스트가 나머지에게 퍼뜨린다.
##  2) 소음 숫자(NOISE): 현재 단계와 위치를 호스트로 보낸다.
##  3) 공유 상태(SHARED): 호스트가 0.1초마다 모두에게 보낸다(지금은 사람별 소음 단계와 마지막 큰 소리 자리. 잠 게이지·손은 다음 단계).

signal roster_changed()
signal started()
signal remote_state(pid: int, flags: int, pos: Vector3, yaw: float)
signal shared_updated()
signal closed(reason: String)

var transport: NetTransport
var nick: String = "손님"
var local_id: int = 0
var host_id: int = -1
var players: Dictionary = {}    # id -> 닉네임
var levels: Dictionary = {}     # id -> 소음 단계(MicLevels.Level), 호스트가 공유
var has_loud: bool = false
var loud_pos: Vector3 = Vector3.ZERO   # 가장 최근 큰 소리 난 자리(호스트가 기록)
var in_game: bool = false

var _state_t: float = 0.0
var _noise_t: float = 0.0
var _shared_t: float = 0.0
var _hello_t: float = 0.0
var _last_sent_level: int = -1
var _ended: bool = false


func setup(t: NetTransport, p_nick: String) -> void:
	transport = t
	nick = p_nick.strip_edges() if p_nick.strip_edges() != "" else "손님"
	t.received.connect(_on_received)
	t.peer_left.connect(_on_peer_left)
	t.status_changed.connect(_on_status)
	if t.status == NetTransport.Status.IN_LOBBY:
		_on_status(t.status, t.status_text)


func is_host() -> bool:
	return transport != null and transport.is_host


func _on_status(s: int, text: String) -> void:
	if s == NetTransport.Status.IN_LOBBY:
		local_id = transport.my_id
		if is_host():
			host_id = local_id
			players[local_id] = nick
			levels[local_id] = MicLevels.Level.WHISPER
			roster_changed.emit()
		else:
			_send_hello()
	elif (s == NetTransport.Status.FAILED or s == NetTransport.Status.CLOSED) and not _ended and in_game:
		_end(text if text != "" else "연결이 끊겼습니다.")


func _send_hello() -> void:
	for id in transport.peers():
		transport.send_to(id, NetCodec.hello(nick), true)
	_hello_t = 1.0


func _broadcast(data: PackedByteArray, reliable: bool, except: int = -1) -> void:
	for id in transport.peers():
		if id != except:
			transport.send_to(id, data, reliable)


func _to_host(data: PackedByteArray, reliable: bool) -> void:
	if host_id >= 0:
		transport.send_to(host_id, data, reliable)


# ---------------------------------------------------------------- 받기

func _on_received(from: int, data: PackedByteArray) -> void:
	var m: Dictionary = NetCodec.decode(data)
	if m.is_empty():
		return
	match int(m.kind):
		NetCodec.Kind.HELLO:
			if is_host() and not in_game and players.size() < Tuning.MAX_PLAYERS:
				players[from] = str(m.nick)
				levels[from] = MicLevels.Level.WHISPER
				_broadcast(NetCodec.roster(players), true)
				roster_changed.emit()
		NetCodec.Kind.ROSTER:
			if not is_host():
				host_id = from
				players = m.players
				for id in players:
					if not levels.has(id):
						levels[id] = MicLevels.Level.WHISPER
				roster_changed.emit()
		NetCodec.Kind.START:
			if not is_host() and from == host_id and not in_game:
				in_game = true
				started.emit()
		NetCodec.Kind.STATE:
			var pid: int = int(m.pid)
			if is_host():
				if from != pid or not players.has(from):
					return   # 남의 이름으로 보낸 것은 버린다
				_broadcast(data, false, from)
			elif from != host_id:
				return
			if pid != local_id:
				remote_state.emit(pid, int(m.flags), m.pos, float(m.yaw))
		NetCodec.Kind.NOISE:
			if is_host() and players.has(from):
				levels[from] = int(m.level)
				if int(m.level) == MicLevels.Level.LOUD:
					has_loud = true
					loud_pos = m.pos
		NetCodec.Kind.SHARED:
			if not is_host() and from == host_id:
				levels = m.levels
				has_loud = bool(m.has_loud)
				loud_pos = m.loud_pos
				shared_updated.emit()


func _on_peer_left(id: int) -> void:
	if is_host():
		if players.erase(id):
			levels.erase(id)
			_broadcast(NetCodec.roster(players), true)
			roster_changed.emit()
	elif id == host_id:
		_end("호스트가 나갔습니다.")


func _end(reason: String) -> void:
	if _ended:
		return
	_ended = true
	closed.emit(reason)


# ---------------------------------------------------------------- 시작·보내기

## 호스트만. 모두에게 시작을 알리고 자기도 시작한다.
func start_game() -> void:
	if not is_host() or in_game:
		return
	in_game = true
	_broadcast(NetCodec.start(), true)
	started.emit()


## 게임 중 매 프레임 부른다: 내 몸과 내 소음 단계. 보내는 빈도는 여기서 조절한다.
func push_local(dt: float, flags: int, pos: Vector3, yaw: float, level: int) -> void:
	_state_t -= dt
	_noise_t -= dt
	if _state_t <= 0.0:
		_state_t = 1.0 / Tuning.STATE_HZ
		var pkt: PackedByteArray = NetCodec.state(local_id, flags, pos, yaw)
		if is_host():
			_broadcast(pkt, false)
		else:
			_to_host(pkt, false)
	if _noise_t <= 0.0 or level != _last_sent_level:
		_noise_t = 1.0 / Tuning.NOISE_HZ
		_last_sent_level = level
		if is_host():
			levels[local_id] = level
			if level == MicLevels.Level.LOUD:
				has_loud = true
				loud_pos = pos
		else:
			_to_host(NetCodec.noise(level, pos), false)


func _process(dt: float) -> void:
	if transport == null or transport.status != NetTransport.Status.IN_LOBBY:
		return
	if not is_host() and host_id < 0:
		_hello_t -= dt
		if _hello_t <= 0.0:
			_send_hello()
	if is_host() and in_game:
		_shared_t -= dt
		if _shared_t <= 0.0:
			_shared_t = 1.0 / Tuning.SHARED_HZ
			_broadcast(NetCodec.shared(levels, has_loud, loud_pos), false)


func close() -> void:
	if transport != null:
		transport.close()
	_ended = true
