class_name Sfx
extends Node
## 코드로 만든 짧은 소리(미리 만든 PCM, 웹에서도 된다). 쇳소리, 둔탁한 소리, 이 나가는 소리, 단서 딸깍.
## 울림이 길면 종소리처럼 들리니 모두 짧게 끊는다. 올라가는 삐 소리는 쓰지 않는다.

const RATE := 22050

static var _bank: Dictionary = {}

var players: Array[AudioStreamPlayer] = []
var next: int = 0


func _ready() -> void:
	if _bank.is_empty():
		_build()
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.volume_db = Juice.VOL_DB
		add_child(p)
		players.append(p)


func play(name: String, pitch: float = 1.0, vol_db: float = 0.0) -> void:
	if not _bank.has(name) or players.is_empty():
		return
	var p := players[next]
	next = (next + 1) % players.size()
	p.stream = _bank[name]
	p.pitch_scale = clampf(pitch, 0.3, 3.0)
	p.volume_db = Juice.VOL_DB + vol_db
	p.play()


static func _build() -> void:
	var noise := RandomNumberGenerator.new()
	noise.seed = 77
	# 칼끼리 부딪힘: 짧은 잡음 + 어긋난 배음 몇 개(빨리 죽는다)
	_bank["clang"] = _make(0.17, func(t: float) -> float:
		var s := noise.randf_range(-1, 1) * exp(-t / 0.006) * 0.9
		s += sin(TAU * 1870.0 * t) * 0.45 * exp(-t / 0.045)
		s += sin(TAU * 2930.0 * t + 1.3) * 0.32 * exp(-t / 0.032)
		s += sin(TAU * 4410.0 * t + 0.4) * 0.22 * exp(-t / 0.022)
		s += sin(TAU * 6230.0 * t) * 0.12 * exp(-t / 0.015)
		s += sin(TAU * 210.0 * t) * 0.5 * exp(-t / 0.02)
		return s)
	# 날이 떨어져 나감: 잘게 부서지는 잡음 알갱이
	var grain := [0.0]
	_bank["chip"] = _make(0.13, func(t: float) -> float:
		if noise.randf() < 0.004:
			grain[0] = 1.0
		grain[0] *= 0.993
		return noise.randf_range(-1, 1) * (0.25 * exp(-t / 0.03) + 0.75 * grain[0]) * 0.8)
	# 둔탁함: 낮게 거른 잡음 + 낮은 울림
	var lp := [0.0]
	_bank["thud"] = _make(0.15, func(t: float) -> float:
		lp[0] = lerpf(lp[0], noise.randf_range(-1, 1), 0.08)
		return lp[0] * 3.0 * exp(-t / 0.03) + sin(TAU * 105.0 * t) * 0.7 * exp(-t / 0.04))
	# 단서 딸깍(높이가 변하지 않는 아주 짧은 소리)
	_bank["tick"] = _make(0.035, func(t: float) -> float:
		return noise.randf_range(-1, 1) * exp(-t / 0.003) * 0.8 + sin(TAU * 2600.0 * t) * 0.5 * exp(-t / 0.004))
	# 바람 가르는 소리(빛이 차오르기 시작)
	var bp := [0.0, 0.0]
	_bank["whoosh"] = _make(0.11, func(t: float) -> float:
		bp[0] = lerpf(bp[0], noise.randf_range(-1, 1), 0.35)
		bp[1] = lerpf(bp[1], bp[0], 0.35)
		var env := sin(clampf(t / 0.11, 0.0, 1.0) * PI)
		return (bp[0] - bp[1]) * 2.2 * env)


static func _make(dur: float, fn: Callable) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / RATE
		var fade := clampf((dur - t) / 0.01, 0.0, 1.0)
		var v := clampf(float(fn.call(t)) * fade, -1.0, 1.0)
		data.encode_s16(i * 2, int(v * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w
