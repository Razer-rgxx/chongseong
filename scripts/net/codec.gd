class_name NetCodec
extends RefCounted
## 패킷 만들기·읽기(노드 없음). 첫 바이트가 종류다.

enum Kind { HELLO = 1, ROSTER = 2, START = 3, STATE = 4, NOISE = 5, SHARED = 6 }

const FLAG_CLIMBING: int = 1
const FLAG_STUNNED: int = 2


static func _buf() -> StreamPeerBuffer:
	return StreamPeerBuffer.new()


static func _put_vec(b: StreamPeerBuffer, v: Vector3) -> void:
	b.put_float(v.x)
	b.put_float(v.y)
	b.put_float(v.z)


static func _get_vec(b: StreamPeerBuffer) -> Vector3:
	return Vector3(b.get_float(), b.get_float(), b.get_float())


static func _put_str(b: StreamPeerBuffer, s: String) -> void:
	var raw: PackedByteArray = s.to_utf8_buffer()
	if raw.size() > 40:
		raw = raw.slice(0, 40)
	b.put_u8(raw.size())
	b.put_data(raw)


static func _get_str(b: StreamPeerBuffer) -> String:
	var n: int = b.get_u8()
	if n == 0:
		return ""
	var arr: Array = b.get_data(n)
	return (arr[1] as PackedByteArray).get_string_from_utf8()


static func kind_of(data: PackedByteArray) -> int:
	return data[0] if data.size() > 0 else 0


static func hello(nick: String) -> PackedByteArray:
	var b := _buf()
	b.put_u8(Kind.HELLO)
	_put_str(b, nick)
	return b.data_array


static func roster(players: Dictionary) -> PackedByteArray:
	var b := _buf()
	b.put_u8(Kind.ROSTER)
	b.put_u8(players.size())
	for id in players:
		b.put_32(int(id))
		_put_str(b, str(players[id]))
	return b.data_array


static func start() -> PackedByteArray:
	return PackedByteArray([Kind.START])


static func state(pid: int, flags: int, pos: Vector3, yaw: float) -> PackedByteArray:
	var b := _buf()
	b.put_u8(Kind.STATE)
	b.put_32(pid)
	b.put_u8(flags)
	_put_vec(b, pos)
	b.put_float(yaw)
	return b.data_array


static func noise(level: int, pos: Vector3) -> PackedByteArray:
	var b := _buf()
	b.put_u8(Kind.NOISE)
	b.put_u8(level)
	_put_vec(b, pos)
	return b.data_array


## levels: {id: 단계}. loud_pos는 큰 소리가 가장 최근 난 자리(없으면 has_loud=false).
static func shared(levels: Dictionary, has_loud: bool, loud_pos: Vector3) -> PackedByteArray:
	var b := _buf()
	b.put_u8(Kind.SHARED)
	b.put_u8(levels.size())
	for id in levels:
		b.put_32(int(id))
		b.put_u8(int(levels[id]))
	b.put_u8(1 if has_loud else 0)
	_put_vec(b, loud_pos)
	return b.data_array


## 읽기. 모양이 틀리면 빈 Dictionary.
static func decode(data: PackedByteArray) -> Dictionary:
	if data.is_empty():
		return {}
	var b := _buf()
	b.data_array = data
	var kind: int = b.get_u8()
	var out: Dictionary = {"kind": kind}
	match kind:
		Kind.HELLO:
			if data.size() < 2:
				return {}
			out["nick"] = _get_str(b)
		Kind.ROSTER:
			if data.size() < 2:
				return {}
			var n: int = b.get_u8()
			var players: Dictionary = {}
			for i in mini(n, Tuning.MAX_PLAYERS):
				if b.get_available_bytes() < 5:
					return {}
				var id: int = b.get_32()
				players[id] = _get_str(b)
			out["players"] = players
		Kind.START:
			pass
		Kind.STATE:
			if data.size() < 22:
				return {}
			out["pid"] = b.get_32()
			out["flags"] = b.get_u8()
			out["pos"] = _get_vec(b)
			out["yaw"] = b.get_float()
		Kind.NOISE:
			if data.size() < 14:
				return {}
			out["level"] = clampi(b.get_u8(), 0, 2)
			out["pos"] = _get_vec(b)
		Kind.SHARED:
			if data.size() < 2:
				return {}
			var n2: int = b.get_u8()
			if data.size() < 2 + n2 * 5 + 13:
				return {}
			var levels: Dictionary = {}
			for i in n2:
				var pid: int = b.get_32()
				levels[pid] = clampi(b.get_u8(), 0, 2)
			out["levels"] = levels
			out["has_loud"] = b.get_u8() == 1
			out["loud_pos"] = _get_vec(b)
		_:
			return {}
	return out
