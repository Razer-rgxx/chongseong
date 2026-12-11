# pixelcore로 구운 검객 판(tools/art/swordsman.js ?part=0..N-1, 칸 96, 줄마다 한 사람)을 옆으로 이어 붙이고
# 줄마다 한 장으로 잘라 assets/swordsman/<이름>.png 로 넣는다. 바탕 열쇠색(#ff00ff)은 투명으로.
# 줄 이름은 swordsman.js의 LOOKS 차례와 같다. enemy.png(예전 이름)는 첫 적 검객 그림을 그대로 둔다.
# python3 tools/art/slice_swordsman.py <저장소 뿌리> <검객 판0.png> ... -- <졸개 판0.png> ... [-- <주인공 두 배 판0.png> ...]
# 셋째 묶음(swordsman.js ?set=2)이 있으면 player.png를 두 배(192칸) 그림으로 바꾼다(게임이 반으로 줄여 그린다).
import sys
import json
from pathlib import Path
from PIL import Image

ROWS = ["player", "enemy_ash_knight", "enemy_frost_widow", "enemy_bone_choir", "soldier_spear", "soldier_twin", "soldier_archer"]
# 성문 무리(swordsman.js ?set=3)만 따로: python3 tools/art/slice_swordsman.py <저장소 뿌리> --set3 <판0.png> ...
SET3 = ["soldier_shield", "soldier_brute", "soldier_bomber", "soldier_shaman"]
# 폰 GPU는 4096칸보다 넓은 그림을 못 읽는 일이 많아, 한 사람 그림을 COLS칸씩 여러 줄로 접는다(frames.json의 cols와 같게).
COLS = 11

root = Path(sys.argv[1])
if len(sys.argv) > 2 and sys.argv[2] == "--set3":
    ROWS = SET3
    sys.argv = sys.argv[:2] + sys.argv[3:]
# 판 묶음: "--" 로 나눈다(swordsman.js ?set=0 검객 4줄, ?set=1 졸개 3줄). 묶음마다 옆으로 잇고 위아래로 쌓는다.
groups = [[]]
for a in sys.argv[2:]:
    if a == "--":
        groups.append([])
    else:
        groups[-1].append(a)
groups = [[Image.open(p).convert("RGBA") for p in g] for g in groups if g]
hi = groups.pop(2) if len(groups) > 2 else None
count = len(json.loads((root / "assets" / "swordsman" / "frames.json").read_text())["frames"])
cell = 96
im = Image.new("RGBA", (count * cell, cell * len(ROWS)), (255, 0, 255, 255))
y0 = 0
for parts in groups:
    x = 0
    for p in parts:
        w = min(p.size[0], (count * cell) - x)
        if w <= 0:
            break
        im.paste(p.crop((0, 0, w, p.size[1])), (x, y0))
        x += w
    y0 += parts[0].size[1]
assert y0 == cell * len(ROWS), (y0, len(ROWS))
px = im.load()
for y in range(im.size[1]):
    for x in range(im.size[0]):
        if px[x, y][:3] == (255, 0, 255):
            px[x, y] = (0, 0, 0, 0)
out = root / "assets" / "swordsman"
out.mkdir(parents=True, exist_ok=True)
def fold(strip):
    n = strip.size[0] // cell
    rows = (n + COLS - 1) // COLS
    g = Image.new("RGBA", (COLS * cell, rows * cell), (0, 0, 0, 0))
    for i in range(n):
        g.paste(strip.crop((i * cell, 0, i * cell + cell, cell)), ((i % COLS) * cell, (i // COLS) * cell))
    return g


for row, name in enumerate(ROWS):
    fold(im.crop((0, row * cell, im.size[0], row * cell + cell))).save(out / f"{name}.png")
if ROWS[0] == "player":
    fold(im.crop((0, cell, im.size[0], cell * 2))).save(out / "enemy.png")
if hi:
    # 주인공 두 배 그림: 192칸으로 이어 붙여 같은 차례로 접는다
    hc = cell * 2
    strip = Image.new("RGBA", (count * hc, hc), (255, 0, 255, 255))
    x = 0
    for p in hi:
        w = min(p.size[0], count * hc - x)
        if w <= 0:
            break
        strip.paste(p.crop((0, 0, w, hc)), (x, 0))
        x += w
    sp = strip.load()
    for y in range(strip.size[1]):
        for x in range(strip.size[0]):
            if sp[x, y][:3] == (255, 0, 255):
                sp[x, y] = (0, 0, 0, 0)
    cell = hc
    fold(strip).save(out / "player.png")
    cell = hc // 2
print("rows", len(ROWS), "frames", im.size[0] // cell, "hi" if hi else "")
