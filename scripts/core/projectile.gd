class_name Projectile extends RefCounted
## 날아가는 것(검기, 던진 칼). 적의 화살(kind arrow)은 Rules.enemy_projectiles에 따로 있다. Rules.projectiles에 있고 규칙이 틱마다 옮겨 맞힌다(물리로 맞히지 않는다).
## 화면(MoveFx)은 pos·prev_pos·dir·returning을 읽어 그린다.

var kind: StringName       # &"wave", &"boomerang", 적의 &"arrow"
var pos: Vector2           # 칸
var prev_pos: Vector2
var dir: Vector2           # 단위 벡터
var returning: bool        # 칼 던지기가 돌아오는 중
var element: StringName
var width: float           # 칸
var id: int
## 규칙만 쓰는 것: 빠르기(칸/초), 갈 거리, 지금까지 간 거리, 난 뒤 지난 시간, 이번 길에 맞힌 적(id → true), 어느 좌클릭의 것인지.
var speed: float = 0.0
var distance: float = 0.0
var travelled: float = 0.0
var age: float = 0.0
var max_time: float = 3.0
var hit_ids: Dictionary = {}
## false면 처음 맞힌 적에서 사라진다(빌드 쌓기 칼날 2·4단계 검기). 다른 것은 늘 꿰뚫는다.
var pierce: bool = true
var run: MoveRun
## 적의 화살: 쏜 적, 피해, 영주의 좌클릭에 부러졌는지(화면이 두 동강으로 그린다).
var owner: Enemy = null
var damage: float = 0.0
var cut: bool = false
## 보스 패턴(docs/boss_patterns.md): 적의 것 중 화살 말고 kind shock(참격파, 화살처럼 곧게), ring(충격파 고리: pos는 가운데, travelled가 지금 반지름,
## distance가 끝 반지름), fall(칼비·무덤 손: pos 자리에서 max_time초 뒤 터진다). look은 그림(sword, hand). 영주에게 맞았는지(고리는 한 번만 맞힌다).
var look: StringName = &""
var landed: bool = false
