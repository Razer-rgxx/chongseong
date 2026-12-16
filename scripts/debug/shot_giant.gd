extends SceneTree
## 거인 화면 사진: xvfb-run + gl_compatibility로
## godot --rendering-driver opengl3 --path . -s scripts/debug/shot_giant.gd -- <out.png>
## 같은 프로세스에서 호스트로 시작(--autostart=1)한 뒤 발치 위쪽에서 거인 전체를 본다. 상자 동료 하나를 세워 소음 표시도 같이 찍는다.

var _f: int = 0
var _out: String = "/home/claude/shots/shh_v01.png"


func _init() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	if a.size() > 0 and not a[0].begins_with("--"):
		_out = a[0]
	change_scene_to_file("res://scenes/main.tscn")


func _process(_d: float) -> bool:
	_f += 1
	var main: Node = current_scene
	if main == null:
		return false
	if _f == 3:
		main.args["autostart"] = "1"
		main._connect(LobbyUi.Mode.LOCAL, "shot", "사진", true)
	if _f == 40 and main.game != null:
		var g: Game = main.game
		g.player.set_physics_process(false)
		g.player.global_position = Vector3(6.0, 14.0, 52.0)
		g.player.velocity = Vector3.ZERO
		g.player.look_at_dir(0.12, -0.42)
		var rb: RemoteBody = g._remote(99)
		g.session.players[99] = "동료"
		rb.push_state(Vector3(3.0, 5.0, 16.0), 0.3)
		rb.position = Vector3(3.0, 5.0, 16.0)
		rb.set_noise(2)
		g.set_process(false)
	if _f == 60:
		root.get_viewport().get_texture().get_image().save_png(_out)
		print("saved ", _out)
		quit()
	return false
