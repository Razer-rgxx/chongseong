class_name NetTransport
extends RefCounted
## 전송 인터페이스. 구현: GdSyncTransport(GD-Sync 로비), EnetTransport(같은 컴퓨터 127.0.0.1).
## 패킷은 [보낸 이 id s32][내용]이고, 받으면 received(from, 내용)을 낸다.

enum Status { IDLE, NO_KEYS, CONNECTING, IN_LOBBY, FAILED, CLOSED }

signal status_changed(status: int, text: String)
signal peer_joined(id: int)
signal peer_left(id: int)
signal received(from: int, data: PackedByteArray)

var status: int = Status.IDLE
var status_text: String = ""
var my_id: int = 0
var is_host: bool = false   # 방을 만든 쪽


func host(_lobby: String) -> void:
	pass


func join(_lobby: String) -> void:
	pass


## 지금 방에 있는 나 말고 다른 사람들의 id.
func peers() -> Array[int]:
	return []


func send_to(_id: int, _data: PackedByteArray, _reliable: bool = false) -> void:
	pass


func poll(_dt: float) -> void:
	pass


func close() -> void:
	pass


func set_status(s: int, text: String = "") -> void:
	status = s
	status_text = text
	status_changed.emit(s, text)


static func wrap(from: int, data: PackedByteArray) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(4)
	out.encode_s32(0, from)
	out.append_array(data)
	return out


## 받은 묶음을 푼다: [from, 내용]. 4바이트보다 짧으면 from = -1.
static func unwrap(packet: PackedByteArray) -> Array:
	if packet.size() < 5:
		return [-1, PackedByteArray()]
	return [packet.decode_s32(0), packet.slice(4)]
