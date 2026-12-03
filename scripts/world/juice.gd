class_name Juice
extends RefCounted
## 손맛 꾸밈(docs/hit_juice.md)의 조절 상수와 색 역할 한 곳. 규칙과 무관한 화면 값이라 마음대로 맞춰도 규칙은 안 바뀐다.
## 웹판(WebQuality.on())에서는 점광원을 끄고 알갱이를 WEB_KEEP 비율로 줄인다.

# ---- 색 역할: 영주 쪽은 놋쇠빛·흰빛, 적의 눈은 차가운 파랑, 위험 예고는 붉은색 ----
const LORD_LIGHT := Color(1.0, 0.72, 0.45)     ## 영주 둘레의 따뜻한 놋쇠빛(횃불)
const LORD_WHITE := Color(1.0, 0.95, 0.86)
const EYE_COLD := Color(0.7, 0.85, 1.0)        ## 보통 적의 눈
const EYE_ELITE := Color(1.0, 0.8, 0.35)       ## 정예·우두머리·보스의 눈(격을 보이는 예외)
const DANGER_DARK := Color(0.34, 0.035, 0.025) ## 위험 예고 땅 자국
const DANGER_HOT := Color(0.6, 0.09, 0.045)
const DANGER_EYE := Color(1.0, 0.16, 0.1)      ## 때리기 직전 눈이 기우는 붉은색
const DANGER_EYE_MIX: float = 0.6              ## 그 기울기(0~1)
const FIRE_WARM := Color(1.0, 0.6, 0.28)       ## 점광원·불똥의 주황

# ---- 1. 맞은 자리 점광원 ----
const HIT_LIGHT_POOL: int = 4                  ## 동시에 켤 수 있는 수(웹은 0)
const HIT_LIGHT_TIME: float = 0.1              ## 켜졌다 꺼지는 데 걸리는 초
const HIT_LIGHT_ENERGY: float = 2.2
const HIT_LIGHT_ENERGY_BIG: float = 3.6
const HIT_LIGHT_RANGE: float = 4.5

# ---- 2. 멈춤 프레임 동안 붙잡는 조각 ----
const HOLD_MIN: float = 0.06                  ## 멈춤 프레임이 없어도 최소로 붙잡는 초(0.05~0.08)
const HOLD_TIME: float = 0.07                 ## 작은 타격(LordData.hitstop과 같게)
const HOLD_TIME_BIG: float = 0.14             ## 큰 타격(hitstop_big)
const HOLD_SPEED: float = 0.03                 ## 붙잡는 동안 알갱이 시간 배수(0이면 아예 안 나온다)
const HOLD_RELEASE: float = 0.12               ## 놓은 뒤 속도가 0에서 1로 돌아오는 초(흩어지는 느낌)
const WEB_KEEP: float = 0.5                    ## 웹판 알갱이 비율

# ---- 3. 꾸밈 물건 튀기 ----
const KICK_REACH_PAD: float = 1.0              ## 베기 닿는 거리(m)에 더하는 여유
const KICK_SPEED: float = 3.4                  ## 튀는 세기(m/초). 2026-11-29 5 → 3.4("어색해": 너무 멀리·가볍게 날았다)
const KICK_UP: float = 2.2                     ## 위로 튀는 세기(m/초, 무게로 나눈다)
const KICK_SPIN: float = 7.0                   ## 앞구르기 빠르기(라디안/초, 무게로 나눈다)
const KICK_GRAVITY: float = 18.0               ## 떨어지는 가속(m/초²): 둥실 뜨지 않게 무겁게
const KICK_BOUNCE: float = 0.32                ## 땅에서 튕기는 몫
const KICK_BOUNCE_MIN: float = 1.6             ## 이보다 느리게 닿으면 안 튕긴다(m/초)
const KICK_WALL: float = 0.3                   ## 벽·막힘에서 되튀는 몫
const KICK_FRICTION: float = 5.0               ## 땅에서 미끄러지다 서는 빠르기
const KICK_SPIN_DAMP: float = 6.0              ## 땅에서 도는 것이 잦아드는 빠르기
const KICK_DELAY_FRAC: float = 0.4             ## 휘두르기 시작에서 동작 시간의 이 몫 뒤에 튄다(칼이 지나가는 때)
const KICK_DELAY_MAX: float = 0.16             ## 그래도 이보다 늦지는 않게(초)
const KICK_LIFE: float = 1.6                   ## 날고 구르다 서는 데 걸리는 가장 긴 초
const SCAN_XZ: float = 1.0                    ## 자동으로 모으는 물건의 최대 발자국(m). 2026-11-29 1.8 → 1.0(큰 바위가 튀어 이상했다)
const SCAN_THIN: float = 0.1                  ## 가장 얇은 쪽이 이보다 얇으면(판·널빤지) 안 모은다
const KICK_SETTLE: float = 0.25               ## 내려앉아 쉬는 자세로 돌아가는 초
const SCAN_Y_MIN: float = 0.12                ## 이보다 납작하면(자국·판) 안 모은다
const SCAN_Y_MAX: float = 1.6                 ## 이보다 높으면(기둥·나무·건물) 안 모은다
const SCAN_PARTS: int = 14                    ## 한 물건을 이루는 메시 수 한도
const KICK_MAX_MOVING: int = 14                 ## 한꺼번에 움직이는 물건 수

# ---- 4. 카메라 화각 조임(흔들기와 따로) ----
const FOV_PINCH_BIG: float = 4.0               ## 큰 베기(도). 2026-11-30 사용자 "다른 게임 수치에 맞춰": 흔한 FOV 펀치 최대 ±4도·25ms(docs/hit_juice.md 참고값)
const FOV_PINCH_FINISH: float = 4.0            ## 마무리·쓰러뜨림(도): 같은 최대 4도
const FOV_PINCH_HOLD: float = 0.05             ## 조인 채 머무는 초
const FOV_PINCH_DECAY: float = 40.0            ## 돌아오는 속도(도/초): 4도면 0.1초 + 머무름. 들어가는 빠르기 ATTACK 40은 시간 상수 25ms
const FOV_PINCH_ATTACK: float = 40.0           ## 조여 들어가는 빠르기(지수)

# ---- 5. 갑옷 불꽃 ----
const SPARK_COUNT: int = 10
const SPARK_COUNT_BIG: int = 18
const SHARD_COUNT: int = 3                     ## 작은 쇳조각
const SPARK_LIFE: float = 0.35
const SPARK_COLOR := Color(1.0, 0.55, 0.16)

# ---- 6. 체력이 깎인 몸 ----
const WOUND_MAX: float = 0.08                  ## (알베도 기울기, 보조) 체력 0일 때 몸이 젖는 정도(0~1). 2026-11-30 "빨갛게 바뀌는 게 너무 티남": 0.22 → 0.08
const WOUND_COLOR := Color(0.16, 0.025, 0.025)
const WOUND_START: float = 0.6                 ## 체력 비율이 이 아래로 내려가면 겹침이 오르기 시작(0.9 → 0.6)
const WOUND_ALPHA: float = 0.2                 ## 체력 0일 때 겹침 진하기(0.62 → 0.2)
const WOUND_COLOR_LIVE := Color(0.22, 0.03, 0.025)  ## 모든 재질 위에 얹는 어두운 핏빛(덜 붉게)

# ---- 7. 빛 웅덩이 대비(환경광은 어둡게, 불빛은 따뜻하고 둥글게) ----
const AMBIENT_NIGHT_MUL: float = 0.5           ## 언덕·들판 밤 환경광 배수
const AMBIENT_CRYPT_MUL: float = 0.55          ## 무덤 환경광 배수
const TORCH_ATTEN: float = 1.5                 ## 점광원 감쇠(클수록 가운데에 모이고 둥글다)
const TORCH_RANGE_MUL: float = 1.35            ## 영주 횃불·무덤 횃불 반경 배수(웅덩이를 키운다)
const TORCH_ENERGY_MUL: float = 1.7            ## 영주 횃불 세기 배수

# ---- 8. 언덕 싸움터 가장자리 안개 ----
const EDGE_FOG_INSET: float = 3.0              ## 안쪽 두 번째 장막이 가장자리에서 들어온 거리(m)
const EDGE_FOG_HEIGHT: float = 7.0             ## 높이(m)
const EDGE_FOG_COLOR := Color(0.03, 0.04, 0.06)
const EDGE_FOG_ALPHA: float = 0.45             ## 바닥에서의 진하기. 2026-12-03 0.85 → 0.45(둘레 꾸밈 HillDress가 검은 띠에 묻혀서)

# ---- 10. 쿼터뷰 발밑 고리 ----
const RING_RADIUS: float = 0.95
const RING_WIDTH: float = 0.07
const RING_ALPHA: float = 0.32


# ---- 11. 카메라 타격 반동(2026-11-30 사용자: "기울기 + 티는 안 나게 다가가는데 때리는 손맛"): camera_rig.impact ----
## 용수철 꼭대기 값(power 1 = 큰 베기). W는 빠르기(클수록 빨리 들어갔다 빨리 돌아온다, 꼭대기까지 1/W초).
const CAM_TILT_DEG: float = 2.4                ## 기울기(도), 맞은 쪽으로
const CAM_TILT_W: float = 14.0                 ## 약 0.07초에 꼭대기, 0.35초쯤 제자리
const CAM_TILT_MAX: float = 5.0
const CAM_PUSH: float = 0.32                   ## 다가가기(m): 티 안 나게 작게, 대신 빠르게
const CAM_PUSH_W: float = 20.0
const CAM_PUSH_MAX: float = 0.8
const CAM_PUSH_QUARTER: float = 2.5            ## 쿼터뷰는 멀어서 배로
const CAM_JOLT: float = 0.09                   ## 맞은 쪽으로 밀리는 거리(m)
const CAM_JOLT_W: float = 32.0
const CAM_POWER_HIT: float = 0.35              ## 보통 타격
const CAM_POWER_BIG: float = 1.0               ## 큰 베기
const CAM_POWER_FINISH: float = 1.5            ## 쓰러뜨림


static func web() -> bool:
	return WebQuality.on()


## 갑옷 입은 적인가: 방패, 우두머리, 보스, 무덤 기사·무덤 주인.
static func armored(e: Enemy) -> bool:
	if e == null or e.data == null:
		return false
	var D: EnemyData = e.data
	return D.guard_arc > 0.0 or D.boss or e.chief != &"" or D.id in [&"grave_knight", &"crypt_lord", &"guardian"]
