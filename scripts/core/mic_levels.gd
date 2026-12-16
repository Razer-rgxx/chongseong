class_name MicLevels
extends RefCounted
## 마이크 음량 계산과 단계 판정(노드 없음, 테스트 대상).

enum Level { WHISPER, NORMAL, LOUD }

## 샘플 묶음의 RMS(좌우 중 큰 쪽).
static func rms(frames: PackedVector2Array) -> float:
	if frames.is_empty():
		return 0.0
	var l: float = 0.0
	var r: float = 0.0
	for f in frames:
		l += f.x * f.x
		r += f.y * f.y
	var n: float = float(frames.size())
	return sqrt(maxf(l, r) / n)


## 기준값 대비 단계. 기준값이 0 이하면 보정 안 된 것이라 보통으로 본다.
static func classify(level: float, baseline: float) -> int:
	if baseline <= 0.0:
		return Level.NORMAL
	var ratio: float = level / baseline
	if ratio < Tuning.WHISPER_BELOW:
		return Level.WHISPER
	if ratio >= Tuning.LOUD_FROM:
		return Level.LOUD
	return Level.NORMAL


## 보정: 3초 동안 잰 음량들의 평균. 너무 작으면 -1(실패).
static func calibrate(samples: PackedFloat32Array) -> float:
	if samples.is_empty():
		return -1.0
	var sum: float = 0.0
	for s in samples:
		sum += s
	var avg: float = sum / float(samples.size())
	return avg if avg >= Tuning.MIN_BASELINE else -1.0


static func level_name(l: int) -> String:
	return ["속삭임", "보통", "큰 소리"][clampi(l, 0, 2)]


static func save_baseline(value: float, path: String = Tuning.MIC_CFG_PATH) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("mic", "baseline", value)
	cfg.save(path)


## 저장된 기준값. 없으면 0.
static func load_baseline(path: String = Tuning.MIC_CFG_PATH) -> float:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return 0.0
	return float(cfg.get_value("mic", "baseline", 0.0))
