class_name TplLockstep
extends RefCounted
## 입력만 주고받는 락스텝(2인). 게임 규칙이 결정적(같은 시드·같은 입력이면 같은 결과)이면 상태를 보내지 않아도 된다.
## 내 입력은 지금 틱 + delay에 넣고, 아직 확인 안 된 최근 입력들을 묶음으로 겹쳐 보내(빠짐을 메운다), 두 입력이 다 있는 틱만 내준다.
## 가끔 상태 해시를 맞춰 어긋남(desync)을 알린다. 전송은 TplNetLink만 안다.
##
## 쓰는 법(고정 틱마다):
##   var ls := TplLockstep.new(link)          # link.is_host면 0번 자리
##   ls.push_local(my_input_bytes)            # 이번 틱 내 입력(언제나 같은 크기일 필요는 없다)
##   while ls.ready():                        # 둘 다 온 틱만큼
##       var inputs: Array = ls.pop()         # [0번 자리 입력, 1번 자리 입력]
##       game.step(inputs); ls.report_hash(ls.tick - 1, game.state_hash())
##   ls.stalled 가 참이면 상대 입력을 기다리는 중(화면은 멈춤 표시)

signal desync(tick: int)
signal peer_lost()

enum Msg { INPUTS = 1, HASH = 2 }

var link: TplNetLink
var seat: int = 0
var delay: int = 4              ## 입력이 쓰이기까지 틱(지연을 가린다)
var hash_every: int = 30
## 다음에 내줄 틱.
var tick: int = 0
var stalled: bool = false
var _local_tick: int = 0
var _inputs: Array[Dictionary] = [{}, {}]   # 자리 → {틱: 바이트}
var _hashes: Dictionary = {}                 # 틱 → 내 해시
var _their_hashes: Dictionary = {}
var _peer_acked: int = -1


func _init(p_link: TplNetLink, p_delay: int = 4) -> void:
	link = p_link
	delay = p_delay
	seat = 0 if link.is_host else 1
	link.received.connect(_on_received)
	link.peer_left.connect(func() -> void: peer_lost.emit())
	for t in delay:   # 처음 delay 틱은 빈 입력으로 채운다(양쪽 같게)
		_inputs[0][t] = PackedByteArray()
		_inputs[1][t] = PackedByteArray()
	_local_tick = delay


func push_local(data: PackedByteArray) -> void:
	_inputs[seat][_local_tick] = data
	_local_tick += 1
	_send_inputs()


func ready() -> bool:
	var ok: bool = _inputs[0].has(tick) and _inputs[1].has(tick)
	stalled = not ok
	return ok


func pop() -> Array:
	var out: Array = [_inputs[0][tick], _inputs[1][tick]]
	_inputs[1 - seat].erase(tick)   # 상대 입력은 쓴 뒤 버린다
	for t in _inputs[seat].keys():   # 내 입력은 상대가 받았다고 한 것만 버린다(다시 보내야 할 수 있다)
		if int(t) <= _peer_acked and int(t) < tick:
			_inputs[seat].erase(t)
	tick += 1
	return out


## 그 틱을 돈 뒤의 상태 해시. hash_every마다 상대와 맞춘다.
func report_hash(t: int, h: int) -> void:
	if t % hash_every != 0:
		return
	_hashes[t] = h
	var b := StreamPeerBuffer.new()
	b.put_u8(Msg.HASH)
	b.put_u32(t)
	b.put_u32(h & 0xffffffff)
	link.send(b.data_array, true)
	_check(t)


func _send_inputs() -> void:
	# 상대가 아직 못 받은 것부터 전부(묶음당 최대 255) 다시 보낸다: 빠지면 다음 묶음이 메운다
	var from: int = maxi(_peer_acked + 1, _local_tick - 255)
	var b := StreamPeerBuffer.new()
	b.put_u8(Msg.INPUTS)
	b.put_u32(from)
	b.put_u32(tick)   # 내가 다 받은 틱(상대가 덜 겹쳐 보내게)
	var n: int = maxi(0, _local_tick - from)
	b.put_u8(n)
	for t in range(from, _local_tick):
		var d: PackedByteArray = _inputs[seat].get(t, PackedByteArray())
		b.put_u16(d.size())
		b.put_data(d)
	link.send(b.data_array, false)


func _on_received(data: PackedByteArray) -> void:
	var b := StreamPeerBuffer.new()
	b.data_array = data
	var kind: int = b.get_u8()
	var other: int = 1 - seat
	if kind == Msg.INPUTS:
		var from: int = b.get_u32()
		_peer_acked = maxi(_peer_acked, int(b.get_u32()) - 1)
		var n: int = b.get_u8()
		for i in n:
			var size: int = b.get_u16()
			var got: Array = b.get_data(size)
			if not _inputs[other].has(from + i) and from + i >= tick:
				_inputs[other][from + i] = got[1] as PackedByteArray
	elif kind == Msg.HASH:
		var t: int = b.get_u32()
		_their_hashes[t] = b.get_u32()
		_check(t)


func _check(t: int) -> void:
	if _hashes.has(t) and _their_hashes.has(t):
		if int(_hashes[t]) & 0xffffffff != int(_their_hashes[t]):
			desync.emit(t)
		_hashes.erase(t)
		_their_hashes.erase(t)
