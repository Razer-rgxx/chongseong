class_name NetRelay
extends Node
## 전송 구현이 쓰는 작은 노드. 두 PC에서 노드 경로가 같아야 원격 호출이 이어지므로 늘 /root/NetRelay 하나.
## GD-Sync는 receive를 expose_func로 열어 부르고, ENet은 아래 @rpc 둘을 쓴다.

const NODE_NAME: String = "NetRelay"

var transport: NetTransport = null


## GD-Sync 쪽 받기.
func receive(packet: PackedByteArray) -> void:
	_deliver(packet)


@rpc("any_peer", "call_remote", "reliable")
func enet_reliable(packet: PackedByteArray) -> void:
	_deliver(packet)


@rpc("any_peer", "call_remote", "unreliable")
func enet_unreliable(packet: PackedByteArray) -> void:
	_deliver(packet)


func _deliver(packet: PackedByteArray) -> void:
	if transport == null:
		return
	var parts: Array = NetTransport.unwrap(packet)
	if int(parts[0]) < 0:
		return
	transport.received.emit(int(parts[0]), parts[1])


func _process(delta: float) -> void:
	if transport != null:
		transport.poll(delta)


## 루트에 하나만 세운다(있으면 그것).
static func ensure(tree: SceneTree) -> NetRelay:
	var n: Node = tree.root.get_node_or_null(NODE_NAME)
	if n != null:
		return n as NetRelay
	var r := NetRelay.new()
	r.name = NODE_NAME
	tree.root.add_child(r)
	return r
