# pixelfx(patch-gg/pixelfx, MIT)로 구운 효과 시트를 게임에 넣는다: 64색으로 줄여 assets/fx/<key>.png,
# 이펙트 2000개 목록(한국어 이름·색·꾸밈·놓는 자리)은 assets/fx/catalog.json.
#   1) node tools/art/fx_bake.mjs <pixelfx 뿌리> <구운 폴더> $(python3 tools/art/fx_pack.py --ids)
#   2) python3 tools/art/fx_pack.py <구운 폴더> <저장소 뿌리>
import colorsys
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
# 다시 칠하는 색(어두움 → 밝음). 그림의 밝기를 이 줄에 대어 바꾼다(게임 안 셰이더).
TINTS = {
    "핏빛": ["#1a0206", "#5a0a14", "#b01828", "#ff4a4a", "#ffd0c8"],
    "주홍": ["#1a0802", "#6a2008", "#d85a10", "#ffa030", "#fff0b0"],
    "황금": ["#1a1004", "#6a4810", "#c89a20", "#ffe060", "#fffbe0"],
    "초록": ["#021a08", "#0a5a20", "#20b048", "#80ff80", "#e8ffe0"],
    "청록": ["#021618", "#0a4a50", "#18a8a8", "#60f0e0", "#e0fff8"],
    "푸른": ["#040820", "#10287a", "#2a68e0", "#70b8ff", "#e8f4ff"],
    "보랏빛": ["#0e0420", "#3a1070", "#8040d8", "#c890ff", "#f4e8ff"],
    "분홍": ["#1a0412", "#6a1048", "#d040a0", "#ff90d0", "#fff0f8"],
    "칠흑": ["#000000", "#12081c", "#2a1440", "#6a4890", "#d8c8f0"],
    "새하얀": ["#10141c", "#4a5468", "#98a4b8", "#dce4f0", "#ffffff"],
}
TINT_HUE = {"핏빛": 0, "주홍": 25, "황금": 48, "초록": 130, "청록": 178, "푸른": 215, "보랏빛": 270, "분홍": 320}
TOTAL = 2000
# 꾸밈(이름 맨 앞): 같은 그림을 다르게 튼다(게임 안 FxSheet). 색 다음으로 2000개를 채운다.
MODS = {"거대한": {"size": 1.4}, "빠른": {"speed": 1.7}, "번쩍이는": {"add": True}, "겹친": {"double": True}}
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


def native_tint(img) -> str:
    """그림의 주된 색에 가장 가까운 다시 칠하기 색(같은 색으로는 다시 칠하지 않는다)."""
    px = img.convert("RGBA").resize((max(1, img.width // 4), max(1, img.height // 4)))
    sx = sy = wsum = 0.0
    grey = 0.0
    import math
    for r, g, b, a in (px.get_flattened_data() if hasattr(px, 'get_flattened_data') else px.getdata()):
        if a < 40:
            continue
        h, l, s = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
        w = (a / 255) * s * l
        if s < 0.25:
            grey += a / 255
            continue
        sx += math.cos(h * 2 * math.pi) * w
        sy += math.sin(h * 2 * math.pi) * w
        wsum += w
    if wsum < 1e-3 or grey > wsum * 6:
        return "새하얀"
    hue = (math.degrees(math.atan2(sy, sx)) + 360) % 360
    return min(TINT_HUE, key=lambda k: min(abs(TINT_HUE[k] - hue), 360 - abs(TINT_HUE[k] - hue)))


def main() -> None:
    if sys.argv[1:] == ["--ids"]:
        print(" ".join(BASES))
        return
    from PIL import Image
    src = Path(sys.argv[1])
    root = Path(sys.argv[2])
    out = root / "assets" / "fx"
    out.mkdir(parents=True, exist_ok=True)
    idx = {e["id"]: e for e in json.loads((src / "_index.json").read_text())}
    names = list(TINTS)
    bases, effects, plain = [], [], []
    for bi, (fid, (ko, role)) in enumerate(BASES.items()):
        e = idx[fid]
        im = Image.open(src / (e["key"] + ".png")).convert("RGBA")
        q = im.quantize(colors=64, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE)
        q.save(out / (e["key"] + ".png"), optimize=True)
        nat = native_tint(im)
        b = {"key": e["key"], "id": fid, "ko": ko, "cat": CATS[fid.split("/")[0]], "role": role,
             "w": e["w"], "h": e["h"], "frames": e["frames"], "fps": e["fps"], "cols": e["cols"],
             "pivot": e["pivot"], "loop": e["loop"], "dur": e["duration"], "native": nat}
        b.update(SOFT.get(fid, {}))
        bases.append(b)
        # 본래 색 + 본래 색과 다른 모든 색
        tints = [""] + [n for n in names if n != nat]
        plain.append(tints)
        for t in tints:
            effects.append({"ko": f"{t} {ko}".strip(), "base": bi, "tint": t})
    # 남은 자리는 꾸밈: 기본 효과마다 고르게, 꾸밈·색을 돌려 가며(칠흑은 번쩍이지 않는다)
    mods = list(MODS)
    left = TOTAL - len(effects)
    nb = len(BASES)
    for bi in range(nb):
        k = left // nb + (1 if bi < left % nb else 0)
        tints = plain[bi]
        got, j = 0, 0
        while got < k:
            m = mods[(bi + j) % len(mods)]
            t = tints[(bi * 3 + j * 7) % len(tints)]
            j += 1
            if m == "번쩍이는" and t == "칠흑":
                continue
            ko = f"{m} {t} {BASES[list(BASES)[bi]][0]}".replace("  ", " ")
            if any(x["ko"] == ko for x in effects):
                continue
            effects.append({"ko": ko, "base": bi, "tint": t, "mod": m})
            got += 1
    assert len(effects) == TOTAL, len(effects)
    assert len({e["ko"] for e in effects}) == TOTAL
    cat = {"source": "patch-gg/pixelfx (MIT) — tools/art/fx_pack.py", "tints": TINTS, "mods": MODS, "bases": bases, "effects": effects}
    (out / "catalog.json").write_text(json.dumps(cat, ensure_ascii=False, separators=(",", ":")))
    print(f"bases {len(bases)}, effects {len(effects)}")


if __name__ == "__main__":
    main()
