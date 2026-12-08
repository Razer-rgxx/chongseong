# pixelcore로 구운 검객 판(tools/art/swordsman.js ?part=0,1,2, 칸 96, 줄 0 나 / 줄 1 적)을 옆으로 이어 붙이고
# 줄마다 한 장으로 잘라 assets/swordsman/player.png, enemy.png 로 넣는다. 바탕 열쇠색(#ff00ff)은 투명으로.
# python3 tools/art/slice_swordsman.py <저장소 뿌리> <판0.png> <판1.png> <판2.png> [프레임 수]
import sys
from pathlib import Path
from PIL import Image

import json

root = Path(sys.argv[1])
parts = [Image.open(p).convert("RGBA") for p in sys.argv[2:5]]
count = len(json.loads((root / "assets" / "swordsman" / "frames.json").read_text())["frames"])
cell = parts[0].size[1] // 2
im = Image.new("RGBA", (count * cell, cell * 2), (255, 0, 255, 255))
x = 0
for p in parts:
    w = min(p.size[0], (count * cell) - x)
    im.paste(p.crop((0, 0, w, p.size[1])), (x, 0))
    x += w
px = im.load()
for y in range(im.size[1]):
    for x in range(im.size[0]):
        if px[x, y][:3] == (255, 0, 255):
            px[x, y] = (0, 0, 0, 0)
out = root / "assets" / "swordsman"
out.mkdir(parents=True, exist_ok=True)
for row, name in enumerate(["player", "enemy"]):
    im.crop((0, row * cell, im.size[0], row * cell + cell)).save(out / f"{name}.png")
print("rows 2, frames", im.size[0] // cell)
