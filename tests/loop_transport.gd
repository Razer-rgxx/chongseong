extends NetTransport
## 시험용 메모리 전송: 한 프로세스 안의 여러 NetSession을 이어 준다(네트워크 없음).

static var hub: Dictionary = {}   # id -> LoopTransport
static var next_id: int = 1


static func reset() -> void:
	hub.clear()
	next_id = 1


func enter(as_host: bool) -> void:
	my_id = next_id
	next_id += 1
	is_host = as_host
	hub[my_id] = self
	set_status(Status.IN_LOBBY, "시험 방")
	for id in hub:
		if id != my_id:
			(hub[id] as NetTransport).peer_joined.emit(my_id)


func peers() -> Array[int]:
	var out: Array[int] = []
	for id in hub:
		if id != my_id:
			out.append(int(id))
	return out


func send_to(id: int, data: PackedByteArray, _reliable: bool = false) -> void:
	if hub.has(id):
		(hub[id] as NetTransport).received.emit(my_id, data)


func leave() -> void:
	hub.erase(my_id)
	for id in hub:
		(hub[id] as NetTransport).peer_left.emit(my_id)
