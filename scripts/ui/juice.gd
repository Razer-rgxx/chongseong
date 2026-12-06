class_name Juice
extends RefCounted
## 싸움 손맛(멈춤, 흔들림, 밀림, 번쩍, 날 나감, 소리) 조절 값은 모두 여기 한 곳. 규칙과 무관하다.

# 베기가 상대 칼에 들어갈 때
const SLASH_STOP_MIN := 0.04        ## 히트스톱(초), 세기 0
const SLASH_STOP_MAX := 0.09        ## 세기 1
const SLASH_SHAKE_MIN := 7.0        ## 긋기 방향 흔들림(픽셀)
const SLASH_SHAKE_MAX := 20.0
const PUSH_SPEED_MIN := 380.0       ## 상대 칼이 밀려나는 첫 속도(픽셀/초)
const PUSH_SPEED_MAX := 1100.0
const PUSH_SPIN := 5.0              ## 밀릴 때 도는 속도(라디안/초, 세기 1)
const SPRING_K := 260.0             ## 용수철 세기
const SPRING_DAMP := 15.0           ## 용수철 감쇠
const TRAIL_FLASH := Color(3.0, 2.7, 2.2, 1.0)   ## 맞는 순간 궤적 밝기
const TRAIL_FLASH_TIME := 0.16
const EDGE_FLASH_FORCE := 0.55      ## 이 세기 넘으면 화면 가장자리 번쩍
const EDGE_FLASH_ALPHA := 0.35       ## 가장자리 번쩍 세기(더하기 섞음)
const SPARKS_MIN := 14
const SPARKS_MAX := 34
const SHARD_COUNT_MIN := 3          ## 떨어져 나간 쇳조각 수
const SHARD_COUNT_MAX := 8
const SHARD_SIZE := Vector2(0.12, 0.32)  ## 쇳조각 크기(깎인 반지름에 곱함)
const STREAK_W_MIN := 5.0           ## 맞는 순간 궤적 번쩍 굵기
const STREAK_W_MAX := 11.0

# 튕겨 막힘(내 칼이 튕겨 나감)
const DEFLECT_STOP := 0.05
const DEFLECT_SHAKE := 9.0
const DEFLECT_KNOCK := 90.0         ## 내 칼이 밀려나는 거리
const DEFLECT_SPIN := 0.75          ## 내 칼이 꺾이는 각
const DEFLECT_SPARKS := 9

# 상대 턴
const OMEN_FLASH := 0.09            ## 조짐 시작 번쩍(초)
const TELL_FLASH := 0.12            ## 맞기 직전 번쩍(초)
const BEAM_W := 1.7                 ## 빛줄 굵기 배수

# 칼 깎기(512 텍스처 픽셀)
const NOTCH_MIN := 12.0             ## 크기 0일 때 반지름
const NOTCH_MAX := 44.0             ## 크기 1일 때 반지름
const NOTCH_RIM := 2.5              ## 새로 드러난 쇠 테두리 두께
const NOTCH_SHADE := 3.0            ## 그 안쪽 그늘

# 소리
const VOL_DB := -6.0
