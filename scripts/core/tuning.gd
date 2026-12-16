class_name Tuning
extends RefCounted
## 수치는 여기 한 곳에만 둔다(기획서 v0.1 시작값, 플레이테스트로 조정).

# 개발용 가짜 마이크 키(1 속삭임, 2 보통, 3 큰 소리). 출시 전에 false.
const FAKE_MIC_KEYS: bool = true
const FAKE_BASE: float = 0.05            # 가짜 마이크 기준 음량(보통 말 = 기준값 100%)
const FAKE_RATIO_WHISPER: float = 0.3
const FAKE_RATIO_NORMAL: float = 1.0
const FAKE_RATIO_LOUD: float = 2.2

# 마이크
const MIC_BUS: String = "MicCapture"
const WHISPER_BELOW: float = 0.5         # 기준 대비 50% 미만 = 속삭임
const LOUD_FROM: float = 1.6             # 기준 대비 160% 이상 = 큰 소리
const CALIB_SECONDS: float = 3.0
const MIN_BASELINE: float = 0.002        # 이보다 작으면 보정 실패(마이크가 죽었거나 너무 조용함)
const MIC_SMOOTH: float = 0.25           # 음량 평활(초)
const MIC_CFG_PATH: String = "user://mic.cfg"

# 스태미나
const STAMINA_MAX: float = 100.0
const STAMINA_HANG_COST: float = 12.0    # 매달림 초당 -12
const STAMINA_REST_GAIN: float = 20.0    # 서 있으면 초당 +20
const STAMINA_REGRAB_MIN: float = 10.0   # 미끄러진 뒤 다시 잡으려면 필요한 값

# 낙하(미터)
const FALL_THUD_MIN: float = 3.0         # 3m 이상 착지 = 쿵(게이지 +8, 다음 단계)
const FALL_STUN_MIN: float = 8.0         # 8m 이상 = 기절(+15, 다음 단계)

# 몸
const WALK_SPEED: float = 4.5
const JUMP_SPEED: float = 5.2
const GRAVITY: float = 14.0
const CLIMB_SPEED: float = 2.2
const GRAB_REACH: float = 1.3
const EYE_HEIGHT: float = 1.6
const MOUSE_SENS: float = 0.0025

# 네트워크
const MAX_PLAYERS: int = 4
const STATE_HZ: float = 20.0             # 몸 위치
const NOISE_HZ: float = 10.0             # 소음 숫자(호스트로)
const SHARED_HZ: float = 10.0            # 호스트 공유 상태(0.1초)
const ENET_PORT: int = 7777
const GDSYNC_PREFIX: String = "shh_"
const GDSYNC_TAG_GAME: String = "shh_giant"
const GDSYNC_KEYS_PATH: String = "user://gdsync_keys.cfg"
const CONNECT_TIMEOUT: float = 12.0
