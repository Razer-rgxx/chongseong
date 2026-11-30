class_name RaidData
extends Resource
## 마을 약탈과 습격 수치(docs/village_raid.md).

@export_group("창고와 약탈")
@export var vault_share: float = 0.2      ## 조각 중 털릴 수 있는 몫
@export var vault_cap: int = 400          ## 털릴 수 있는 최대 조각
@export var loot_take: float = 0.8        ## 약탈률 100%일 때 창고에서 가져오는 몫
@export var vault_weight: float = 0.5     ## 약탈률 중 창고를 부순 몫(나머지는 터렛 부순 비율)
@export var shield_hours: float = 8.0     ## 털린 뒤 약탈 목록에서 빠지는 시간
@export var remove_refund: float = 0.5    ## 터렛을 빼면 돌려받는 조각 몫
@export var max_turrets: int = 8

@export_group("상대 찾기")
@export var find_count: int = 4           ## 약탈 지도에 보이는 마을 수
@export var find_band: float = 0.35       ## 내 세기 ± 이 몫 안에서 먼저 찾는다
@export var power_per_tier: int = 60      ## 마을 단계마다 세기
@export var power_per_vault: float = 0.2  ## 창고 조각마다 세기

@export_group("실시간 약탈(2단계)")
@export var call_time: float = 5.0        ## 방어자에게 알린 뒤 둘 다 들어가기까지(초)
@export var raid_time: float = 600.0      ## 안전 상한(초): 오픈월드라 판 시간은 없고, 끊긴 싸움이 끝없이 가지 않게만
@export var exit_margin: float = 0.9      ## 공격자가 마을 가장자리에서 이만큼(칸) 안으로 오면 빠져나간 것
@export var vault_hp: float = 400.0       ## 창고 체력
@export var house_hp: float = 220.0       ## 건물 표적 체력
@export var respawn_time: float = 4.0     ## 방어자가 쓰러진 뒤 창고 옆에서 다시 일어서기까지(초)
@export var target_radius: float = 1.2    ## 표적 몸 반지름(칸)

@export_group("주민 방어병")
@export var guard_max: int = 6            ## 마을 주민 중 나서는 수의 최대
@export var guard_hp: float = 70.0
@export var guard_speed: float = 3.2      ## 칸/초
@export var guard_damage: float = 7.0
@export var guard_interval: float = 1.1
@export var guard_reach: float = 1.3      ## 칸
@export var guard_radius: float = 0.45
