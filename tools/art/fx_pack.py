# 이펙트 2000개 목록(assets/fx/catalog.json)을 만든다. 다시 칠하기·꾸밈 없이 모두 모양이 다른 그림:
#   그린 것 114개 = pixelfx(patch-gg/pixelfx, MIT)로 구운 시트(64색으로 줄여 assets/fx/<key>.png)
#   게임이 그리는 것 = 원소 20가지 × 모양 FORMS(scripts/ui/fx_proc.gd가 숫자대로 그린다)
# 이펙트마다 원소(elem)·하는 일(act)·놓는 자리(role)를 적어 두고, 기술 내용에 맞는 이펙트를 고를 때 쓴다(FxMatch).
#   1) node tools/art/fx_bake.mjs <pixelfx 뿌리> <구운 폴더> $(python3 tools/art/fx_pack.py --ids)
#   2) python3 tools/art/fx_pack.py <구운 폴더> <저장소 뿌리>
import json
import sys
from pathlib import Path

# 기본 효과 114개: pixelfx id → (한국어 이름, 놓는 자리)
#   dir  = 쓰는 사람 앞, 상대 쪽을 본다(광선·숨결·베기)   shot = 칼끝에서 상대에게 날아간다(불덩이·창)
#   hit  = 상대 자리에서 터진다                         self = 쓰는 사람 자리(축복·방패·모으기)
BASES = {
    "arcane/arcane-beam": ("비전 광선", "dir"), "arcane/arcane-missiles": ("비전 화살비", "dir"),
    "arcane/arcane-orb": ("비전 구슬", "shot"), "arcane/magic-circle-cast": ("마법진 기둥", "self"),
    "arcane/mana-burst": ("마나 폭발", "hit"), "arcane/portal": ("차원문", "hit"),
    "arcane/rune-circle": ("룬 고리", "self"), "arcane/spell-charge": ("주문 모으기", "self"),
    "arcane/star-fall": ("별똥비", "hit"), "arcane/time-stop": ("시간 멈춤", "hit"),
    "explosions/barrel-explosion": ("통 폭발", "hit"), "explosions/big-explosion": ("대폭발", "hit"),
    "explosions/dirt-explosion": ("흙 폭발", "hit"), "explosions/implosion": ("안으로 터짐", "hit"),
    "explosions/nuke": ("버섯구름", "hit"), "explosions/plasma-explosion": ("플라스마 폭발", "hit"),
    "explosions/small-explosion": ("작은 폭발", "hit"), "explosions/smoke-bomb": ("연막", "hit"),
    "fire/fire-breath": ("불 숨결", "dir"), "fire/fire-ring": ("불의 고리", "hit"),
    "fire/fire-tornado": ("불 회오리", "hit"), "fire/fireball": ("불덩이", "shot"),
    "fire/flame-pillar": ("불기둥", "hit"), "fire/flamethrower": ("화염 줄기", "dir"),
    "fire/meteor": ("운석", "hit"), "fire/spirit-flame": ("도깨비불", "self"),
    "holy/blessing": ("축복", "self"), "holy/divine-shield": ("신성 방패", "self"),
    "holy/feather-burst": ("깃털 흩날림", "hit"), "holy/halo": ("후광", "self"),
    "holy/heal-aoe": ("치유의 원", "self"), "holy/heal": ("치유", "self"),
    "holy/holy-pillar": ("빛기둥", "hit"), "holy/smite": ("천벌", "hit"), "holy/sunburst": ("햇살 폭발", "hit"),
    "ice/blizzard-vortex": ("눈보라 회오리", "hit"), "ice/frost-breath": ("서리 숨결", "dir"),
    "ice/frost-nova": ("서리 폭발", "hit"), "ice/ice-crystal": ("얼음 결정", "self"),
    "ice/ice-lance": ("얼음 창", "shot"), "ice/ice-shatter": ("얼음 부숨", "hit"),
    "ice/ice-spikes": ("얼음 가시 물결", "dir"), "ice/icicle-fall": ("고드름 낙하", "hit"),
    "ice/snowflake-burst": ("눈꽃 터짐", "hit"),
    "impacts/blunt-hit": ("둔기 타격", "hit"), "impacts/crit-hit": ("급소 일격", "hit"),
    "impacts/ground-slam": ("땅 내려찍기", "hit"), "impacts/heavy-landing": ("묵직한 착지", "hit"),
    "impacts/hit-spark": ("칼끝 불똥", "hit"), "impacts/parry": ("칼날 맞부딪힘", "hit"),
    "impacts/shield-block": ("방패 막기", "self"),
    "lightning/ball-lightning": ("구슬 번개", "shot"), "lightning/chain-lightning": ("연쇄 번개", "dir"),
    "lightning/charge-up": ("번개 모으기", "self"), "lightning/lightning-strike": ("낙뢰", "hit"),
    "lightning/storm-cloud": ("먹구름", "hit"), "lightning/thunderclap": ("천둥소리", "hit"),
    "lightning/zap-hit": ("찌릿 타격", "hit"),
    "melee/claw-swipe": ("발톱 할퀴기", "dir"), "melee/dagger-flurry": ("단검 난무", "dir"),
    "melee/double-slash": ("십자 베기", "dir"), "melee/hammer-smash": ("망치 내려치기", "dir"),
    "melee/heavy-cleave": ("도끼 내려베기", "dir"), "melee/scythe-reap": ("낫 거두기", "dir"),
    "melee/spear-sweep": ("창 쓸기", "dir"), "melee/spin-slash": ("회전 베기", "dir"),
    "melee/sword-slash": ("칼날 베기", "dir"), "melee/thrust": ("찌르기", "dir"),
    "melee/uppercut": ("올려치기", "dir"), "melee/whip-crack": ("채찍 휘두르기", "dir"),
    "nature/acid-splash": ("산성 튀김", "hit"), "nature/boulder": ("바위 굴리기", "dir"),
    "nature/earth-spike": ("땅 가시", "hit"), "nature/healing-bloom": ("치유 꽃", "self"),
    "nature/leaf-storm": ("잎사귀 바람", "self"), "nature/poison-cloud": ("독구름", "hit"),
    "nature/quake": ("땅 갈라짐", "hit"), "nature/root-snare": ("뿌리 옭아매기", "hit"),
    "nature/spore-burst": ("포자 터짐", "hit"), "nature/thorns": ("가시덤불", "dir"),
    "nature/tornado": ("회오리바람", "hit"), "nature/toxic-puddle": ("독 웅덩이", "hit"),
    "nature/vine-whip": ("덩굴 채찍", "dir"),
    "projectiles/energy-disc": ("빛 원반", "shot"), "projectiles/magic-missile": ("마법 화살", "dir"),
    "projectiles/plasma-shot": ("플라스마 탄", "shot"), "projectiles/laser-bolt": ("빛 화살", "shot"),
    "scifi/emp-blast": ("전자 파동", "hit"), "scifi/force-field": ("육각 방벽", "self"),
    "shadow/black-hole": ("검은 구멍", "hit"), "shadow/dark-explosion": ("어둠 폭발", "hit"),
    "shadow/eclipse": ("일식", "hit"), "shadow/grasping-hands": ("움켜쥐는 손", "hit"),
    "shadow/hex-sigil": ("저주 인장", "hit"), "shadow/necro-skulls": ("해골 맴돌기", "self"),
    "shadow/shadow-flames": ("그림자 불꽃", "hit"), "shadow/shadow-tendrils": ("그림자 촉수", "hit"),
    "shadow/soul-drain": ("영혼 빨아들이기", "dir"), "shadow/void-orb": ("공허 구슬", "hit"),
    "spawn/poof": ("펑 연기", "hit"), "spawn/spawn-portal": ("소환문", "hit"), "spawn/summon-rise": ("소환 솟아오름", "hit"),
    "water/geyser": ("물기둥", "hit"), "water/splash": ("물보라", "hit"), "water/water-jet": ("물줄기", "dir"),
    "water/water-orb": ("물방울 구슬", "shot"), "water/wave-crash": ("파도 덮침", "hit"), "water/whirlpool": ("소용돌이", "hit"),
    "weather/blizzard": ("눈보라", "hit"), "weather/storm": ("폭풍우", "hit"), "weather/shooting-stars": ("별똥별", "hit"),
    "weather/god-rays": ("하늘 빛살", "hit"), "weather/cherry-blossoms": ("벚꽃 흩날림", "hit"),
    "weather/falling-leaves": ("낙엽 바람", "hit"),
}
CATS = {"arcane": "비전", "explosions": "폭발", "fire": "불", "holy": "신성", "ice": "얼음", "impacts": "타격",
        "lightning": "번개", "melee": "베기", "nature": "자연", "projectiles": "날리기", "scifi": "기계",
        "shadow": "그림자", "spawn": "소환", "water": "물", "weather": "하늘"}
TOTAL = 2000
# 어색하게 보이던 것 다듬기(게임 안 셰이더):
#   top  = 위쪽 이만큼(그림 높이 비율)을 지운다(앞 0.4는 다, 나머지는 서서히) — 하늘에서 내려오는 빛·번개가 허공에서 칼로 자른 듯 끊기지 않게
#   edge = 네 가장자리를 서서히 지운다, dark = 이 밝기보다 어두운 바탕을 지운다 — 날씨 그림의 어두운 네모 상자를 없앤다
SOFT = {
    "arcane/star-fall": {"top": 0.3}, "arcane/magic-circle-cast": {"top": 0.3},
    "fire/flame-pillar": {"top": 0.2}, "fire/meteor": {"top": 0.25},
    "holy/holy-pillar": {"top": 0.5}, "holy/smite": {"top": 0.4}, "ice/icicle-fall": {"top": 0.3},
    "lightning/lightning-strike": {"top": 0.3},
    "weather/blizzard": {"top": 0.3, "edge": 0.18, "dark": 0.3}, "weather/storm": {"top": 0.3, "edge": 0.18, "dark": 0.25},
    "weather/shooting-stars": {"top": 0.3, "edge": 0.18, "dark": 0.2}, "weather/god-rays": {"top": 0.35, "edge": 0.2, "dark": 0.3},
    "weather/cherry-blossoms": {"edge": 0.18, "dark": 0.3}, "weather/falling-leaves": {"edge": 0.18, "dark": 0.3},
}


# 그린 것의 원소(갈래 기본값, 아래 ELEM_OF가 덮는다)와 하는 일
CAT_ELEM = {"arcane": "비전", "explosions": "불", "fire": "불", "holy": "빛", "ice": "서리", "impacts": "강철",
            "lightning": "번개", "melee": "강철", "nature": "꽃잎", "projectiles": "비전", "scifi": "번개",
            "shadow": "그림자", "spawn": "영혼", "water": "물", "weather": "바람"}
ELEM_OF = {"explosions/dirt-explosion": "바위", "explosions/smoke-bomb": "안개", "explosions/plasma-explosion": "비전",
           "arcane/star-fall": "별", "fire/meteor": "용암", "impacts/ground-slam": "바위", "impacts/heavy-landing": "바위",
           "nature/acid-splash": "독", "nature/poison-cloud": "독", "nature/toxic-puddle": "독", "nature/spore-burst": "독",
           "nature/boulder": "바위", "nature/earth-spike": "바위", "nature/quake": "바위", "nature/tornado": "바람",
           "nature/leaf-storm": "바람", "shadow/soul-drain": "영혼", "shadow/necro-skulls": "영혼", "spawn/poof": "안개",
           "weather/blizzard": "서리", "weather/storm": "번개", "weather/shooting-stars": "별", "weather/god-rays": "빛",
           "weather/cherry-blossoms": "꽃잎", "ice/ice-crystal": "수정", "melee/claw-swipe": "피", "shadow/eclipse": "별"}
# 하는 일: attack(때림) · bind(묶음) · guard(막음) · heal(낫게) · aura(힘 모으기·강해짐) · move(움직임)
ACT_OF = {"holy/blessing": "aura", "holy/halo": "aura", "holy/heal": "heal", "holy/heal-aoe": "heal",
          "nature/healing-bloom": "heal", "holy/divine-shield": "guard", "scifi/force-field": "guard",
          "impacts/shield-block": "guard", "impacts/parry": "guard", "arcane/rune-circle": "aura", "arcane/spell-charge": "aura",
          "lightning/charge-up": "aura", "fire/spirit-flame": "aura", "arcane/magic-circle-cast": "aura",
          "ice/ice-crystal": "guard", "nature/root-snare": "bind", "shadow/grasping-hands": "bind",
          "shadow/hex-sigil": "bind", "arcane/time-stop": "bind", "shadow/shadow-tendrils": "bind",
          "nature/leaf-storm": "aura", "shadow/necro-skulls": "aura", "arcane/portal": "move", "spawn/spawn-portal": "move",
          "spawn/poof": "move", "explosions/smoke-bomb": "move", "shadow/soul-drain": "heal"}

# 원소: 어두움 → 밝음 색 5개와 알갱이 꼴(fx_proc.gd)
ELEMS = {
    "불": (["#4a1208", "#b8300e", "#ff7a1a", "#ffd060", "#fff6d0"], "flame"),
    "서리": (["#0a2050", "#2a64d0", "#6cc4ff", "#cdeeff", "#ffffff"], "shard"),
    "번개": (["#141860", "#3a5cf0", "#70e8ff", "#c8f8ff", "#ffffff"], "bolt"),
    "빛": (["#6a4810", "#c89a20", "#ffe060", "#fff6c0", "#ffffff"], "glow"),
    "그림자": (["#08030e", "#24103a", "#552a86", "#9a62d8", "#dcc8ff"], "smoke"),
    "독": (["#0a2808", "#2a7418", "#78d430", "#c8ff70", "#f0ffd0"], "bubble"),
    "바람": (["#1e3c3a", "#4a8a80", "#9cdccc", "#dcfff4", "#ffffff"], "streak"),
    "물": (["#06204a", "#1060b0", "#30a0e8", "#a0e0ff", "#ffffff"], "drop"),
    "바위": (["#24160c", "#553820", "#8e6438", "#c8a070", "#eedcb8"], "rock"),
    "피": (["#240206", "#640a14", "#b81626", "#ff4848", "#ffd0c8"], "drop"),
    "비전": (["#180838", "#5228c8", "#9c6cff", "#dcc4ff", "#ffffff"], "spark"),
    "꽃잎": (["#4e0e3a", "#b83c7a", "#ff8cc4", "#ffd6ea", "#ffffff"], "petal"),
    "강철": (["#1c2028", "#545e72", "#9aa6bc", "#dce4f0", "#ffffff"], "shard"),
    "영혼": (["#052626", "#167070", "#4cdccc", "#c0fff2", "#ffffff"], "wisp"),
    "용암": (["#1c0604", "#6a1406", "#d83a0a", "#ff9a2a", "#ffe880"], "rock"),
    "모래": (["#3a2a10", "#7a5c28", "#c09a54", "#ead08a", "#fff4d0"], "dust"),
    "수정": (["#2a0a3a", "#6a3ab0", "#b88aff", "#ecd8ff", "#ffffff"], "shard"),
    "별": (["#0c0c30", "#3a3aa0", "#8a9aff", "#e0e8ff", "#ffffff"], "star"),
    "안개": (["#1a1c24", "#4a5060", "#8a92a4", "#c8ced8", "#eef0f4"], "smoke"),
    "황금": (["#3a2808", "#8a6010", "#d8a820", "#ffe070", "#fffbe0"], "glow"),
}
# 모양: 이름 → (그리는 꼴, 숫자, 놓는 자리, 하는 일). 꼴과 숫자는 fx_proc.gd가 읽는다.
#   자리: dir 앞으로 · shot 날아감 · hit 상대 자리 · self 내 자리 / 땅(발밑)에 놓는 것은 숫자에 "ground": 1
FORMS = {
    "고리": ("ring", {"n": 1, "ground": 1}, "hit", "attack"), "겹고리": ("ring", {"n": 3, "ground": 1}, "hit", "attack"),
    "조임 고리": ("ring", {"n": 2, "shrink": 1}, "hit", "bind"), "톱니 고리": ("ring", {"n": 1, "teeth": 10}, "hit", "attack"),
    "도는 고리": ("ring", {"n": 1, "dash": 8, "spin": 1}, "self", "aura"), "땅 고리": ("ring", {"n": 1, "flat": 1, "ground": 1}, "hit", "attack"),
    "파문": ("ring", {"n": 5, "flat": 1, "thin": 1, "ground": 1}, "hit", "attack"), "큰 고리": ("ring", {"n": 1, "r": 1.5}, "hit", "attack"),
    "기둥": ("pillar", {"n": 1}, "hit", "attack"), "쌍기둥": ("pillar", {"n": 2}, "hit", "attack"),
    "세 기둥": ("pillar", {"n": 3}, "hit", "attack"), "가는 기둥": ("pillar", {"n": 1, "w": 0.5, "h": 1.3}, "hit", "attack"),
    "솟는 기둥": ("pillar", {"n": 1, "top": 1}, "hit", "attack"), "휘감는 기둥": ("pillar", {"n": 1, "spiral": 1}, "hit", "attack"),
    "기둥 숲": ("pillar", {"n": 5, "w": 0.35}, "hit", "attack"), "굵은 기둥": ("pillar", {"n": 1, "w": 1.8}, "hit", "attack"),
    "터짐": ("burst", {"n": 18}, "hit", "attack"), "큰 터짐": ("burst", {"n": 34, "r": 1.4}, "hit", "attack"),
    "별꼴 터짐": ("burst", {"n": 12, "rays": 8}, "hit", "attack"), "꽃 터짐": ("burst", {"n": 20, "lobes": 5}, "hit", "attack"),
    "연쇄 터짐": ("burst", {"n": 10, "chain": 3}, "hit", "attack"), "분수": ("burst", {"n": 24, "fountain": 1, "ground": 1}, "hit", "attack"),
    "안으로 터짐": ("burst", {"n": 22, "implode": 1}, "hit", "attack"), "두 번 터짐": ("burst", {"n": 14, "twice": 1}, "hit", "attack"),
    "광선": ("beam", {"n": 1}, "dir", "attack"), "굵은 광선": ("beam", {"n": 1, "w": 2.0}, "dir", "attack"),
    "세 줄 광선": ("beam", {"n": 3}, "dir", "attack"), "나선 광선": ("beam", {"n": 2, "helix": 1}, "dir", "attack"),
    "끊긴 광선": ("beam", {"n": 1, "dash": 1}, "dir", "attack"), "부채 광선": ("beam", {"n": 5, "fan": 1}, "dir", "attack"),
    "휘는 광선": ("beam", {"n": 1, "wavy": 1}, "dir", "attack"),
    "비": ("rain", {"n": 26}, "hit", "attack"), "폭우": ("rain", {"n": 60}, "hit", "attack"),
    "큰 덩이 낙하": ("rain", {"n": 4, "big": 1}, "hit", "attack"), "사선 비": ("rain", {"n": 30, "slant": 1}, "hit", "attack"),
    "한 줄기 낙하": ("rain", {"n": 1, "big": 2}, "hit", "attack"), "소나기": ("rain", {"n": 40, "wide": 1}, "hit", "attack"),
    "흩날림": ("rain", {"n": 22, "drift": 1}, "hit", "attack"),
    "참격": ("arc", {"n": 1}, "dir", "attack"), "십자 참격": ("arc", {"n": 2, "cross": 1}, "dir", "attack"),
    "세 겹 참격": ("arc", {"n": 3}, "dir", "attack"), "올려 베기": ("arc", {"n": 1, "up": 1}, "dir", "attack"),
    "회전 참격": ("arc", {"n": 1, "full": 1}, "dir", "attack"), "날아가는 초승달": ("arc", {"n": 1, "fly": 1}, "dir", "attack"),
    "내려 베기": ("arc", {"n": 1, "down": 1}, "dir", "attack"), "난도질": ("arc", {"n": 7, "rand": 1}, "hit", "attack"),
    "구슬": ("orb", {"n": 1}, "shot", "attack"), "쌍구슬": ("orb", {"n": 2}, "shot", "attack"),
    "세 구슬": ("orb", {"n": 3}, "shot", "attack"), "꼬리 구슬": ("orb", {"n": 1, "tail": 2}, "shot", "attack"),
    "나선 구슬": ("orb", {"n": 2, "helix": 1}, "shot", "attack"), "창": ("orb", {"n": 1, "lance": 1}, "shot", "attack"),
    "원반": ("orb", {"n": 1, "disc": 1}, "shot", "attack"), "화살": ("orb", {"n": 1, "dart": 1}, "shot", "attack"),
    "소용돌이": ("spiral", {"n": 30}, "hit", "bind"), "회오리": ("spiral", {"n": 40, "cone": 1, "ground": 1}, "hit", "attack"),
    "맴도는 구슬": ("spiral", {"n": 4, "orbit": 1}, "self", "aura"), "나선 오름": ("spiral", {"n": 24, "rise": 1, "ground": 1}, "self", "aura"),
    "휘감기": ("spiral", {"n": 3, "wrap": 1}, "hit", "bind"),
    "가시": ("spike", {"n": 3, "ground": 1}, "hit", "attack"), "가시 줄": ("spike", {"n": 7, "row": 1, "ground": 1}, "dir", "attack"),
    "가시 왕관": ("spike", {"n": 8, "crown": 1, "ground": 1}, "hit", "bind"), "솟구침": ("spike", {"n": 1, "big": 1, "ground": 1}, "hit", "attack"),
    "가시 비": ("spike", {"n": 12, "small": 1, "ground": 1}, "hit", "attack"),
    "파도": ("wave", {"n": 1, "ground": 1}, "dir", "attack"), "두 겹 파도": ("wave", {"n": 2, "ground": 1}, "dir", "attack"),
    "땅 물결": ("wave", {"n": 3, "low": 1, "ground": 1}, "dir", "attack"), "충격파": ("wave", {"n": 1, "shock": 1, "ground": 1}, "dir", "attack"),
    "앞 물결": ("wave", {"n": 1, "tall": 1, "ground": 1}, "dir", "attack"),
    "기운": ("aura", {"n": 20, "ground": 1}, "self", "aura"), "짙은 기운": ("aura", {"n": 44, "ground": 1}, "self", "aura"),
    "날개": ("aura", {"n": 2, "wings": 1, "ground": 1}, "self", "aura"), "후광": ("aura", {"n": 1, "halo": 1, "ground": 1}, "self", "aura"),
    "발밑 불씨": ("aura", {"n": 16, "feet": 1, "ground": 1}, "self", "aura"), "몸 감싸기": ("aura", {"n": 3, "wrap": 1, "ground": 1}, "self", "aura"),
    "방벽": ("dome", {"n": 1, "ground": 1}, "self", "guard"), "둥근 방벽": ("dome", {"n": 1, "sphere": 1}, "self", "guard"),
    "겹 방벽": ("dome", {"n": 3, "ground": 1}, "self", "guard"), "앞 방패": ("dome", {"n": 1, "front": 1, "ground": 1}, "self", "guard"),
    "깨지는 방벽": ("dome", {"n": 1, "crack": 1, "ground": 1}, "self", "guard"),
    "사슬": ("bind", {"n": 3, "chain": 1, "ground": 1}, "hit", "bind"), "올가미": ("bind", {"n": 2, "noose": 1, "ground": 1}, "hit", "bind"),
    "감옥": ("bind", {"n": 6, "cage": 1, "ground": 1}, "hit", "bind"), "낙인": ("bind", {"n": 1, "sigil": 1, "ground": 1}, "hit", "bind"),
    "덫": ("bind", {"n": 2, "jaws": 1, "ground": 1}, "hit", "bind"),
    "섬광": ("flash", {"n": 1}, "hit", "attack"), "별빛": ("flash", {"n": 6, "twinkle": 1}, "hit", "attack"),
    "번뜩임": ("flash", {"n": 1, "quick": 1}, "hit", "attack"), "눈부심": ("flash", {"n": 1, "big": 1}, "hit", "attack"),
    "치유 오름": ("heal", {"n": 10, "plus": 1, "ground": 1}, "self", "heal"), "치유 고리": ("heal", {"n": 2, "ring": 1, "ground": 1}, "self", "heal"),
    "생명 꽃": ("heal", {"n": 6, "bloom": 1, "ground": 1}, "self", "heal"),
    "잔상": ("move", {"n": 5, "trail": 1, "ground": 1}, "self", "move"), "사라짐": ("move", {"n": 18, "vanish": 1, "ground": 1}, "self", "move"),
    "나타남": ("move", {"n": 18, "appear": 1, "ground": 1}, "self", "move"),
}
# 소환물(포탑·드론·떠도는 검 …): 대본 spawn 물체의 모습으로 쓰기 좋게 되풀이해도 자연스럽다. 2000개 뒤에 원소마다 붙인다.
#   하는 일 summon(부림), 블랙홀은 bind, 벽은 guard, 깃발은 aura.
SUMMON_FORMS = {
    "포탑": ("summon", {"kind": "turret", "ground": 1}, "self", "summon"),
    "쌍포탑": ("summon", {"kind": "turret", "twin": 1, "ground": 1}, "self", "summon"),
    "대포": ("summon", {"kind": "cannon", "ground": 1}, "self", "summon"),
    "마탑": ("summon", {"kind": "tower", "ground": 1}, "self", "summon"),
    "드론": ("summon", {"kind": "drone"}, "self", "summon"),
    "떠도는 검": ("summon", {"kind": "swords", "n": 3}, "self", "summon"),
    "토템": ("summon", {"kind": "totem", "ground": 1}, "self", "summon"),
    "지뢰": ("summon", {"kind": "mine", "ground": 1}, "self", "summon"),
    "수호령": ("summon", {"kind": "spirit"}, "self", "summon"),
    "소환진": ("summon", {"kind": "circle", "ground": 1}, "self", "summon"),
    "수정탑": ("summon", {"kind": "crystal", "ground": 1}, "self", "summon"),
    "분신": ("summon", {"kind": "mirror", "ground": 1}, "self", "summon"),
    "블랙홀": ("summon", {"kind": "hole"}, "hit", "bind"),
    "벽": ("summon", {"kind": "wall", "ground": 1}, "self", "guard"),
    "깃발": ("summon", {"kind": "banner", "ground": 1}, "self", "aura"),
}
# 그리는 꼴마다 그림 칸(가로·세로)과 기준점(땅이면 아래 가운데, 아니면 가운데)
SHAPE_BOX = {"ring": (180, 120), "pillar": (160, 240), "burst": (170, 170), "beam": (260, 90), "rain": (180, 240),
             "arc": (170, 150), "orb": (120, 60), "spiral": (150, 190), "spike": (200, 150), "wave": (260, 120),
             "aura": (130, 170), "dome": (150, 150), "bind": (140, 170), "flash": (160, 160), "heal": (130, 170), "move": (150, 160),
             "summon": (130, 130)}


def summon_effects() -> list:
    out = []
    for fi, (fname, (shape, par, role, act)) in enumerate(SUMMON_FORMS.items()):
        for ei, el in enumerate(ELEMS):
            out.append({"ko": f"{el} {fname}", "proc": {"shape": shape, **par}, "elem": el, "act": act, "role": role,
                        "seed": 5000 + fi * 31 + ei})
    return out


def extend(path: Path) -> None:
    """그린 시트 없이도: 이미 있는 catalog.json의 앞 TOTAL개는 그대로 두고 소환물만 다시 붙인다."""
    cat = json.loads(path.read_text())
    cat["effects"] = cat["effects"][:TOTAL] + summon_effects()
    cat["shapes"]["summon"] = {"w": SHAPE_BOX["summon"][0], "h": SHAPE_BOX["summon"][1]}
    assert len({e["ko"].replace(" ", "") for e in cat["effects"]}) == len(cat["effects"])
    path.write_text(json.dumps(cat, ensure_ascii=False, separators=(",", ":")))
    print(f"effects {len(cat['effects'])}")


def main() -> None:
    if sys.argv[1:] == ["--ids"]:
        print(" ".join(BASES))
        return
    if sys.argv[1:2] == ["--extend"]:
        extend(Path(sys.argv[2]))
        return
    from PIL import Image
    src = Path(sys.argv[1])
    root = Path(sys.argv[2])
    out = root / "assets" / "fx"
    out.mkdir(parents=True, exist_ok=True)
    idx = {e["id"]: e for e in json.loads((src / "_index.json").read_text())}
    bases, effects = [], []
    for bi, (fid, (ko, role)) in enumerate(BASES.items()):
        e = idx[fid]
        im = Image.open(src / (e["key"] + ".png")).convert("RGBA")
        q = im.quantize(colors=64, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE)
        q.save(out / (e["key"] + ".png"), optimize=True)
        b = {"key": e["key"], "id": fid, "ko": ko, "cat": CATS[fid.split("/")[0]], "role": role,
             "w": e["w"], "h": e["h"], "frames": e["frames"], "fps": e["fps"], "cols": e["cols"],
             "pivot": e["pivot"], "loop": e["loop"], "dur": e["duration"]}
        b.update(SOFT.get(fid, {}))
        bases.append(b)
        effects.append({"ko": ko, "base": bi, "elem": ELEM_OF.get(fid, CAT_ELEM[fid.split("/")[0]]),
                        "act": ACT_OF.get(fid, "attack"), "role": role})
    flat = {x["ko"].replace(" ", "") for x in effects}
    # 게임이 그리는 것: 원소 × 모양. 이름(띄어쓰기 빼고)이 그린 것과 겹치면 뺀다. 2000개가 넘으면 모양을 돌아가며 덜어 낸다.
    procs = []
    for fi, (fname, (shape, par, role, act)) in enumerate(FORMS.items()):
        for ei, el in enumerate(ELEMS):
            ko = f"{el} {fname}"
            if ko.replace(" ", "") in flat:
                continue
            procs.append({"ko": ko, "proc": {"shape": shape, **par}, "elem": el, "act": act, "role": role, "seed": fi * 31 + ei})
    extra = len(effects) + len(procs) - TOTAL
    assert extra >= 0, extra
    # 덜어 낼 것: 뒤쪽 모양·뒤쪽 원소부터 겹치지 않게(앞쪽의 흔한 이름 "불 고리" 같은 것은 남긴다)
    drop, i = set(), 0
    names = [p["ko"] for p in procs]
    forms, elems = list(FORMS), list(ELEMS)
    while len(drop) < extra:
        ko = f"{elems[-1 - (i * 3) % len(elems)]} {forms[-1 - i % len(forms)]}"
        if ko in names:
            drop.add(ko)
        i += 1
    effects += [p for p in procs if p["ko"] not in drop]
    assert len(effects) == TOTAL, len(effects)
    assert len({e["ko"].replace(" ", "") for e in effects}) == TOTAL
    effects += summon_effects()
    elems_out = {k: {"pal": v[0], "style": v[1]} for k, v in ELEMS.items()}
    cat = {"source": "patch-gg/pixelfx (MIT) + fx_proc.gd — tools/art/fx_pack.py", "elems": elems_out,
           "shapes": {k: {"w": w, "h": h} for k, (w, h) in SHAPE_BOX.items()}, "bases": bases, "effects": effects}
    (out / "catalog.json").write_text(json.dumps(cat, ensure_ascii=False, separators=(",", ":")))
    print(f"bases {len(bases)}, procs {len(effects) - len(bases)}, effects {len(effects)}")


if __name__ == "__main__":
    main()
