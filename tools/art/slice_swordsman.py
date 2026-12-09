# pixelcore로 구운 검객 판(tools/art/swordsman.js ?part=0..N-1, 칸 96, 줄마다 한 사람)을 옆으로 이어 붙이고
# 줄마다 한 장으로 잘라 assets/swordsman/<이름>.png 로 넣는다. 바탕 열쇠색(#ff00ff)은 투명으로.
# 줄 이름은 swordsman.js의 LOOKS 차례와 같다. enemy.png(예전 이름)는 첫 적 검객 그림을 그대로 둔다.
# python3 tools/art/slice_swordsman.py <저장소 뿌리> <판0.png> <판1.png> ...
import sys
import json
from pathlib import Path
from PIL import Image

ROWS = ["player", "enemy_ash_knight", "enemy_frost_widow", "enemy_bone_choir"]
# 폰 GPU는 4096칸보다 넓은 그림을 못 읽는 일이 많아, 한 사람 그림을 COLS칸씩 여러 줄로 접는다(frames.json의 cols와 같게).
COLS = 11

root = Path(sys.argv[1])
parts = [Image.open(p).convert("RGBA") for p in sys.argv[2:]]
count = len(json.loads((root / "assets" / "swordsman" / "frames.json").read_text())["frames"])
cell = parts[0].size[1] // len(ROWS)
im = Image.new("RGBA", (count * cell, cell * len(ROWS)), (255, 0, 255, 255))
x = 0
for p in parts:
    w = min(p.size[0], (count * cell) - x)
    if w <= 0:
        break
    im.paste(p.crop((0, 0, w, p.size[1])), (x, 0))
    x += w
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
fold(im.crop((0, cell, im.size[0], cell * 2))).save(out / "enemy.png")
print("rows", len(ROWS), "frames", im.size[0] // cell)
