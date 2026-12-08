# pixelcore로 구운 그림판(tools/art/sword_parts.js, 384×240)을 잘라 assets/ 에 PNG로 넣는다.
# 바탕 열쇠색(#ff00ff)은 투명으로. 날·날밑·손잡이는 붙는 축(가운데)을 기준으로 좌우 같게 자른다.
# python3 tools/art/slice.py <그림판.png> <저장소 뿌리>
import sys
from pathlib import Path
from PIL import Image

src, root = Path(sys.argv[1]), Path(sys.argv[2])
im = Image.open(src).convert("RGBA")
px = im.load()
W, H = im.size
for y in range(H):
    for x in range(W):
        r, g, b, a = px[x, y]
        if (r, g, b) == (255, 0, 255):
            px[x, y] = (0, 0, 0, 0)


def cut(x0, y0, x1, y1, axis=None):
    ys, xs = [], []
    for y in range(y0, y1):
        for x in range(x0, x1):
            if px[x, y][3]:
                ys.append(y)
                xs.append(x)
    top, bot = min(ys), max(ys)
    if axis is None:
        left, right = min(xs), max(xs)
    else:
        half = max(abs(x - axis) for x in xs)
        left, right = axis - half, axis + half
    return im.crop((left, top, right + 1, bot + 1))


sw = root / "assets" / "swords"
en = root / "assets" / "enemy"
sw.mkdir(parents=True, exist_ok=True)
en.mkdir(parents=True, exist_ok=True)
i = 0
for e in range(3):
    for c in range(2):
        for l in range(3):
            for w in range(2):
                col, row = i % 12, i // 12
                x0, y0 = col * 22, row * 56
                cut(x0, y0, x0 + 22, y0 + 56, axis=x0 + 11).save(sw / f"blade_e{e}_c{c}_l{l}_w{w}.png")
                i += 1
for g in range(3):
    cy = 4 + g * 16 + 8
    cut(266, cy - 9, 301, cy + 9, axis=283).save(sw / f"guard_{g}.png")
cut(276, 52, 291, 76, axis=283).save(sw / "grip.png")
cut(302, 18, 384, 104).save(en / "rat_king.png")
print("blades", i, "guards 3, grip 1, rat_king 1")
