class_name TplNetLink
extends RefCounted
## 전송 인터페이스. TplLockstep은 이것만 알고 실제 네트워크(ENet, WebRTC, Steam, GD-Sync …)는 모른다.
## 구현: TplLoopLink(한 프로세스 안 시험용, 지연·뒤섞임·빠짐 흉내). 실제 전송은 이것을 이어받아 send/poll을 채운다.

enum Status { IDLE, CONNECTING, SEARCHING, WAITING, MATCHED, FAILED, CLOSED }

signal received(data: PackedByteArray)
signal peer_joined()
signal peer_left()
signal status_changed(status: int)
signal polled(delta: float)

var status: int = Status.IDLE
var error_text: String = ""
## 방장(방을 만든 쪽): 0번 자리이고 시작 시드를 정한다.
var is_host: bool = false


## reliable이 false면 빠질 수 있다(입력 묶음은 겹쳐 보내서 메운다).
func send(_data: PackedByteArray, _reliable: bool = false) -> void:
	pass


func peer_present() -> bool:
	return false


func find_match() -> void:
	pass


func close() -> void:
	pass


func poll(delta: float) -> void:
	polled.emit(delta)


func set_status(s: int, text: String = "") -> void:
	error_text = text
	if s == status:
		return
	status = s
	status_changed.emit(s)
