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

@export_group("습격(컴퓨터)")
@export var raid_chance: float = 0.25     ## 판을 끝내고 마을에 돌아올 때 약탈자가 올 확률
@export var raid_lose: float = 0.5        ## 지면 창고 몫에서 잃는 비율
