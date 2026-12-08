class_name Sfx
extends Node
## 손맛 소리: 파일 없이 코드로 만든 짧은 소리(휘두름·맞음·막음·졸개 쓰러짐·동전·기술·내가 맞음).
## 한 번 만들어 두고(static) 같은 소리는 다시 쓴다. 몇 개를 겹쳐 낼 수 있게 플레이어를 여럿 둔다.

const RATE: int = 22050
const VOICES: int = 6

static var _bank: Dictionary = {}

var _players: Array[AudioStreamPlayer] = []
var _next: int = 0


func _ready() -> void:
	for i: int in VOICES:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)


## name: swing, hit, heavy, block, kill, coin, cast, hurt. pitch로 조금씩 흔들어 같은 소리가 덜 질리게.
func play(name: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var s: AudioStreamWAV = sound(name)
	if s == null:
		return
	var p: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = s
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()


static func sound(name: String) -> AudioStreamWAV:
	if _bank.has(name):
		return _bank[name]
	var data: PackedFloat32Array
	match name:
		"swing":
			data = _noise_sweep(0.16, 900.0, 3200.0, 0.35)
		"hit":
			data = _mix([_thump(0.12, 150.0, 55.0, 0.9), _noise_burst(0.07, 0.6, 2), _ring(0.05, 2400.0, 0.12)])
		"heavy":
			data = _mix([_thump(0.22, 120.0, 38.0, 1.0), _noise_burst(0.16, 0.7, 4), _ring(0.08, 1800.0, 0.15)])
		"block":
			data = _mix([_ring(0.28, 1650.0, 0.45), _ring(0.22, 2470.0, 0.3), _noise_burst(0.03, 0.4, 1)])
		"kill":
			data = _mix([_thump(0.25, 110.0, 40.0, 0.9), _noise_burst(0.22, 0.55, 6)])
		"coin":
			data = _mix([_beep(0.07, 1320.0, 0.35, 0.0), _beep(0.14, 1980.0, 0.35, 0.06)])
		"cast":
			data = _rise(0.32, 300.0, 1100.0, 0.35)
		"hurt":
			data = _mix([_thump(0.16, 95.0, 45.0, 0.9), _noise_burst(0.09, 0.45, 3)])
		_:
			return null
	var w: AudioStreamWAV = AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(data.size() * 2)
	for i: int in data.size():
		bytes.encode_s16(i * 2, int(clampf(data[i], -1.0, 1.0) * 32000.0))
	w.data = bytes
	_bank[name] = w
	return w


# ---------- 소리 조각(값은 -1~1, 정해진 씨앗으로 같은 소리) ----------

static func _env(i: int, n: int, attack: float = 0.004) -> float:
	var t: float = float(i) / RATE
	var a: float = clampf(t / attack, 0.0, 1.0)
	var d: float = 1.0 - float(i) / n
	return a * d * d


## 쿵: 높은 음에서 낮은 음으로 빠르게 떨어지는 사인.
static func _thump(dur: float, f0: float, f1: float, amp: float) -> PackedFloat32Array:
	var n: int = int(dur * RATE)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var ph: float = 0.0
	for i: int in n:
		var k: float = float(i) / n
		ph += TAU * lerpf(f0, f1, sqrt(k)) / RATE
		out[i] = sin(ph) * amp * _env(i, n, 0.002)
	return out


## 짧은 잡음(거칠기 hold: 같은 값을 몇 칸 유지해 낮게 들리게).
static func _noise_burst(dur: float, amp: float, hold: int) -> PackedFloat32Array:
	var n: int = int(dur * RATE)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 77 + hold
	var v: float = 0.0
	for i: int in n:
		if i % hold == 0:
			v = rng.randf_range(-1.0, 1.0)
		out[i] = v * amp * _env(i, n, 0.001)
	return out


## 쉭: 잡음을 한 칸 필터로 걸러 소리 높이가 올라가게(휘두름).
static func _noise_sweep(dur: float, f0: float, f1: float, amp: float) -> PackedFloat32Array:
	var n: int = int(dur * RATE)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	var lp: float = 0.0
	for i: int in n:
		var k: float = float(i) / n
		var a: float = clampf(TAU * lerpf(f0, f1, k) / RATE, 0.0, 1.0)
		lp += (rng.randf_range(-1.0, 1.0) - lp) * a
		var shape: float = sin(PI * k)
		out[i] = lp * amp * shape * 1.6
	return out


## 쨍: 금속이 울리는 사인(천천히 사라짐).
static func _ring(dur: float, f: float, amp: float) -> PackedFloat32Array:
	var n: int = int(dur * RATE)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	for i: int in n:
		out[i] = sin(TAU * f * i / RATE) * amp * _env(i, n, 0.001)
	return out


static func _beep(dur: float, f: float, amp: float, delay: float) -> PackedFloat32Array:
	var d: int = int(delay * RATE)
	var n: int = int(dur * RATE)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(d + n)
	for i: int in n:
		out[d + i] = (1.0 if sin(TAU * f * i / RATE) > 0.0 else -1.0) * amp * _env(i, n, 0.002)
	return out


static func _rise(dur: float, f0: float, f1: float, amp: float) -> PackedFloat32Array:
	var n: int = int(dur * RATE)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var ph: float = 0.0
	for i: int in n:
		var k: float = float(i) / n
		ph += TAU * lerpf(f0, f1, k * k) / RATE
		out[i] = (sin(ph) + 0.4 * sin(ph * 2.01)) * amp * sin(PI * k)
	return out


static func _mix(parts: Array) -> PackedFloat32Array:
	var n: int = 0
	for p: PackedFloat32Array in parts:
		n = maxi(n, p.size())
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	for p: PackedFloat32Array in parts:
		for i: int in p.size():
			out[i] += p[i]
	return out
