class_name Tuning
extends Resource
## 싸움 전체에 걸리는 수치. data/tuning.tres 하나. 길이는 1280x720 화면 픽셀, 시간은 초.

@export_group("틱")
@export var tick_rate: int = 60

@export_group("베기 시간")
@export var base_slash: float = 0.3      ## 기본 베기 시간
@export var max_slash: float = 4.0       ## 모아도 이 이상은 안 된다
@export var min_slash: float = 0.15      ## 휨이 쌓여도 이 아래로는 안 내려간다
@export var charge_step: float = 0.5     ## 모으기 한 번에 늘어나는 시간
@export var turn_gap: float = 0.55       ## 턴 사이 쉼

@export_group("베기 판정")
@export var foe_center: Vector2 = Vector2(640, 265)   ## 상대 칼 영역 가운데
@export var foe_radius: float = 140.0                 ## 이 안을 지나야 벤 것
@export var min_stroke: float = 60.0                  ## 이보다 짧은 긋기는 버린다
@export var slash_damage: float = 6.0                 ## 기준 긋기 하나의 피해
@export var len_ref: float = 300.0                    ## 기준 길이
@export var speed_ref: float = 1500.0                 ## 기준 속도(픽셀/초)
@export var len_mul_min: float = 0.3
@export var len_mul_max: float = 2.0
@export var speed_mul_min: float = 0.5
@export var speed_mul_max: float = 1.6
@export var adapt_after: int = 2                      ## 같은 방향을 이만큼 연달아 그으면 상대가 그쪽을 막는다

@export_group("막기")
@export var guard_center: Vector2 = Vector2(640, 470) ## 상대 공격이 모이는 곳(내 칼)
@export var lane_reach: float = 220.0                 ## 공격 길 길이
@export var lane_inner: float = 40.0                  ## 가운데 이만큼은 길에서 뺀다
@export var block_slack: float = 22.0                 ## 길에서 이만큼 떨어져도 막음
@export var block_min_angle: float = 35.0             ## 길과 이 각도 이상 엇갈려야 가로막음
@export var block_hold: float = 0.3                   ## 맞기 전 이 시간 안의 긋기만 막기로 친다
@export var parry_window: float = 0.07                ## 맞기 직전 이 안이면 튕김
@export var parry_charge: float = 0.2                 ## 튕기면 모은 시간 +
@export var heavy_mul: float = 1.6                    ## 무거운 공격이 주인에게 주는 피해 배수
@export var tell_lead: float = 0.1                    ## 맞기 이만큼 전에 마지막 번쩍(단서)

@export_group("상처")
@export var crack_limit: int = 2                      ## 금이 이보다 많으면 부러진다
@export var chip_damage_cut: float = 0.06             ## 이 빠짐 하나마다 베기 피해 -
@export var bend_slash_cut: float = 0.04              ## 휨 하나마다 기본 베기 시간 -
@export var wound_size_chip: float = 0.5              ## 막아서 떨어져 나간 크기(0~1, 이 빠짐)
@export var wound_size_bend: float = 0.65             ## 무거운 공격을 막았을 때
@export var wound_size_crack: float = 0.85            ## 같은 자리를 또 받아 금이 갔을 때
@export var nick_parry: float = 0.18                  ## 튕기면 양쪽 칼이 조금 나간다
@export var nick_deflect: float = 0.22                ## 튕겨 막힌 긋기: 내 칼
@export var nick_slash_min: float = 0.22              ## 내 베기가 상대 칼에 낸 이 나감 크기
@export var nick_slash_max: float = 0.8
@export var nick_slash_scale: float = 2.2             ## 피해 / 상대 체력 * 이것
@export var nick_cap: int = 24                        ## 칼 하나에 남는 이 나감 수

@export_group("대장간")
@export var forge_strikes: int = 3                    ## 대장간에서 칠 수 있는 망치 수
@export var band_chip: float = 0.22                   ## 힘 칸 너비(이 빠짐)
@export var band_bend: float = 0.15
@export var band_crack: float = 0.09
@export var band_center_min: float = 0.35
@export var band_center_max: float = 0.8
@export var band_weak: float = 0.05                   ## 이보다 약하면 치지 않은 것

@export_group("판")
@export var pick_count: int = 3                       ## 고르기 카드 수(합류 + 회복)
@export var start_party: PackedStringArray = PackedStringArray(["wanderer", "apprentice"])
@export var party_max: int = 4                        ## 주인 무리 최대
