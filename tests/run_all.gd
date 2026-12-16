extends SceneTree
## 규칙 테스트: godot --headless --path . -s tests/run_all.gd

const Loop := preload("res://tests/loop_transport.gd")

var passed: int = 0
var failed: int = 0


func _init() -> void:
	_mic()
	_stamina()
	_fall()
	_codec()
	_session()
	print("테스트 %d개 통과, %d개 실패" % [passed, failed])
	quit(1 if failed > 0 else 0)


func check(cond: bool, what: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("실패: ", what)


func near(a: float, b: float, eps: float = 0.001) -> bool:
	return absf(a - b) <= eps


# ---------------------------------------------------------------- 마이크 단계

func _mic() -> void:
	var base: float = 0.1
	check(MicLevels.classify(0.0, base) == MicLevels.Level.WHISPER, "무음 = 속삭임")
	check(MicLevels.classify(0.049, base) == MicLevels.Level.WHISPER, "49% = 속삭임")
	check(MicLevels.classify(0.05, base) == MicLevels.Level.NORMAL, "50% = 보통(경계)")
	check(MicLevels.classify(0.1, base) == MicLevels.Level.NORMAL, "100% = 보통")
	check(MicLevels.classify(0.159, base) == MicLevels.Level.NORMAL, "159% = 보통")
	check(MicLevels.classify(0.8, 0.5) == MicLevels.Level.LOUD, "160% = 큰 소리(경계)")
	check(MicLevels.classify(0.5, base) == MicLevels.Level.LOUD, "500% = 큰 소리")
	check(MicLevels.classify(0.5, 0.0) == MicLevels.Level.NORMAL, "기준값 없으면 보통")
	# 기준값이 다르면 같은 음량도 다르게 판정(사람마다 보정)
	check(MicLevels.classify(0.1, 0.02) == MicLevels.Level.LOUD, "기준값이 작은 사람에겐 같은 음량이 큰 소리")
	check(MicLevels.classify(0.1, 0.5) == MicLevels.Level.WHISPER, "기준값이 큰 사람에겐 속삭임")
	# RMS
	check(near(MicLevels.rms(PackedVector2Array()), 0.0), "빈 묶음 RMS 0")
	check(near(MicLevels.rms(PackedVector2Array([Vector2(0.5, 0.5), Vector2(-0.5, -0.5)])), 0.5), "RMS 0.5")
	check(near(MicLevels.rms(PackedVector2Array([Vector2(0.2, 0.6), Vector2(0.2, -0.6)])), 0.6), "좌우 중 큰 쪽")
	# 보정
	check(near(MicLevels.calibrate(PackedFloat32Array([0.1, 0.2, 0.3])), 0.2), "보정 평균")
	check(MicLevels.calibrate(PackedFloat32Array()) < 0.0, "샘플 없으면 실패")
	check(MicLevels.calibrate(PackedFloat32Array([0.0, 0.0001])) < 0.0, "너무 조용하면 실패")
	# 저장
	var p: String = "user://test_mic.cfg"
	MicLevels.save_baseline(0.0731, p)
	check(near(MicLevels.load_baseline(p), 0.0731, 0.0001), "기준값 저장·읽기")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	check(MicLevels.load_baseline(p) == 0.0, "파일 없으면 0")


# ---------------------------------------------------------------- 스태미나

func _stamina() -> void:
	check(near(Stamina.step(100.0, 1.0, true, false), 88.0), "매달림 초당 -12")
	check(near(Stamina.step(50.0, 0.5, true, false), 44.0), "매달림 0.5초 -6")
	check(near(Stamina.step(50.0, 1.0, false, true), 70.0), "서 있으면 초당 +20")
	check(near(Stamina.step(95.0, 1.0, false, true), 100.0), "최대 100에서 멈춤")
	check(near(Stamina.step(5.0, 1.0, true, false), 0.0), "0 밑으로 안 내려감")
	check(near(Stamina.step(60.0, 1.0, false, false), 60.0), "공중에서는 그대로")
	check(near(Stamina.step(60.0, 1.0, true, true), 48.0), "매달림이 우선")
	check(Stamina.should_slip(0.0), "0이면 미끄러짐")
	check(not Stamina.should_slip(0.1), "0.1이면 안 미끄러짐")
	check(not Stamina.can_grab(9.9), "10 미만이면 못 잡음")
	check(Stamina.can_grab(10.0), "10이면 잡을 수 있음")
	var v: float = 100.0
	var ticks: int = 0
	while not Stamina.should_slip(v):
		v = Stamina.step(v, 1.0 / 60.0, true, false)
		ticks += 1
	check(absf(float(ticks) / 60.0 - 100.0 / 12.0) < 0.1, "100에서 0까지 약 8.3초 매달림")


# ---------------------------------------------------------------- 낙하

func _fall() -> void:
	check(near(FallRules.drop_height(12.0, 4.0), 8.0), "낙하 높이 = 꼭대기 - 착지")
	check(near(FallRules.drop_height(4.0, 6.0), 0.0), "더 높은 곳에 착지하면 0")
	check(FallRules.classify(2.99) == FallRules.Kind.NONE, "3m 미만 아무 일 없음")
	check(FallRules.classify(3.0) == FallRules.Kind.THUD, "3m = 쿵")
	check(FallRules.classify(7.99) == FallRules.Kind.THUD, "8m 미만 = 쿵")
	check(FallRules.classify(8.0) == FallRules.Kind.STUN, "8m = 기절")
	check(FallRules.classify(30.0) == FallRules.Kind.STUN, "30m = 기절")


# ---------------------------------------------------------------- 패킷

func _codec() -> void:
	var h: Dictionary = NetCodec.decode(NetCodec.hello("민수"))
	check(h.kind == NetCodec.Kind.HELLO and h.nick == "민수", "HELLO 왕복(한글)")
	var r: Dictionary = NetCodec.decode(NetCodec.roster({1: "A", 7: "가나"}))
	check(r.players.size() == 2 and r.players[7] == "가나", "ROSTER 왕복")
	var s: Dictionary = NetCodec.decode(NetCodec.state(3, NetCodec.FLAG_CLIMBING, Vector3(1.5, 2.5, -3.5), 0.75))
	check(s.pid == 3 and s.flags == 1 and s.pos == Vector3(1.5, 2.5, -3.5) and near(s.yaw, 0.75), "STATE 왕복")
	var n: Dictionary = NetCodec.decode(NetCodec.noise(2, Vector3(4, 5, 6)))
	check(n.level == 2 and n.pos == Vector3(4, 5, 6), "NOISE 왕복")
	var sh: Dictionary = NetCodec.decode(NetCodec.shared({1: 0, 2: 2}, true, Vector3(1, 2, 3)))
	check(sh.levels[2] == 2 and sh.has_loud and sh.loud_pos == Vector3(1, 2, 3), "SHARED 왕복")
	check(NetCodec.decode(PackedByteArray([99])).is_empty(), "모르는 종류는 버림")
	check(NetCodec.decode(PackedByteArray([NetCodec.Kind.STATE, 1, 2])).is_empty(), "짧은 STATE는 버림")
	check(NetCodec.decode(PackedByteArray()).is_empty(), "빈 패킷은 버림")
	var w: Array = NetTransport.unwrap(NetTransport.wrap(42, PackedByteArray([1, 2, 3])))
	check(w[0] == 42 and (w[1] as PackedByteArray) == PackedByteArray([1, 2, 3]), "id 감싸기 왕복")


# ---------------------------------------------------------------- 호스트 중계(메모리 전송)

func _make(host: bool, nick: String) -> NetSession:
	var t: Object = Loop.new()
	var ses := NetSession.new()
	ses.setup(t, nick)
	t.enter(host)
	root.add_child(ses)
	return ses


func _session() -> void:
	Loop.reset()
	var h: NetSession = _make(true, "호스트")
	var a: NetSession = _make(false, "에이")
	var b: NetSession = _make(false, "비")
	check(h.players.size() == 3, "호스트가 셋을 모음")
	check(a.players.size() == 3 and a.host_id == h.local_id, "손님도 명단과 호스트 id를 받음")
	var got: Array = []
	b.remote_state.connect(func(pid: int, _f: int, pos: Vector3, _y: float) -> void: got.append([pid, pos]))
	a.push_local(0.0, NetCodec.FLAG_CLIMBING, Vector3(1, 2, 3), 0.5, MicLevels.Level.LOUD)
	check(got.size() == 1 and got[0][0] == a.local_id and got[0][1] == Vector3(1, 2, 3), "에이 몸이 호스트를 거쳐 비에게 감")
	check(h.levels[a.local_id] == MicLevels.Level.LOUD, "소음 단계가 호스트에 모임")
	check(h.has_loud and h.loud_pos == Vector3(1, 2, 3), "큰 소리 자리 기록")
	var echo: Array = []
	a.remote_state.connect(func(pid: int, _f: int, _p: Vector3, _y: float) -> void: echo.append(pid))
	a.push_local(1.0, 0, Vector3.ZERO, 0.0, MicLevels.Level.NORMAL)
	check(echo.is_empty(), "자기 몸은 되돌아오지 않음")
	var started: Array = []
	b.started.connect(func() -> void: started.append(1))
	b.start_game()
	check(started.is_empty(), "손님은 시작 못 함")
	h.start_game()
	check(started.size() == 1 and a.in_game, "호스트가 시작하면 모두 시작")
	h._process(1.0)
	check(b.levels.get(a.local_id, -1) == MicLevels.Level.NORMAL, "공유 상태로 소음 단계가 퍼짐")
	# 남의 이름으로 보낸 STATE는 버림
	var spoof: Array = []
	b.remote_state.connect(func(pid: int, _f: int, _p: Vector3, _y: float) -> void: spoof.append(pid))
	a.transport.send_to(h.local_id, NetCodec.state(b.local_id, 0, Vector3.ONE, 0.0))
	check(spoof.is_empty(), "남의 이름으로 보낸 몸은 버림")
	# 넷째까지, 다섯째는 못 들어옴
	Loop.reset()
	var h2: NetSession = _make(true, "H")
	for i in 4:
		_make(false, "P%d" % i)
	check(h2.players.size() == Tuning.MAX_PLAYERS, "최대 4명")
	# 나감
	var left: NetSession = _make(false, "x")
	check(left.players.size() <= Tuning.MAX_PLAYERS, "다섯째는 명단에 안 들어감")
	for s in [h, a, b, h2]:
		s.queue_free()
