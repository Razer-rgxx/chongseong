# pixelcore로 구운 검 부품 판(tools/art/sword_kit.js, 384×252, 1배)을 칸째로 잘라 assets/sword_parts/ 에 PNG로 넣는다.
# 칸은 잘라도 크기가 그대로라 붙는 점이 칸 안의 같은 자리다(sword_kit.js 위 주석, scripts/ui/sword_painter.gd).
# 바탕 열쇠색(#ff00ff)은 투명으로.  python3 tools/art/slice_kit.py <판.png> <저장소 뿌리>
import sys
from pathlib import Path
from PIL import Image

src, root = Path(sys.argv[1]), Path(sys.argv[2])
im = Image.open(src).convert("RGBA")
px = im.load()
for y in range(im.size[1]):
    for x in range(im.size[0]):
        if px[x, y][:3] == (255, 0, 255):
            px[x, y] = (0, 0, 0, 0)

out = root / "assets" / "sword_parts"
out.mkdir(parents=True, exist_ok=True)
# 이름, 첫 번호, 개수, 칸 y, 칸 너비, 칸 높이
ROWS = [("blade", 0, 10, 0, 32, 80), ("fuller", 1, 5, 84, 16, 40), ("guard", 0, 8, 128, 48, 24),
        ("grip", 0, 6, 156, 16, 44), ("ornament", 1, 7, 204, 48, 48)]
n = 0
for name, first, count, y, cw, ch in ROWS:
    for i in range(count):
        im.crop((i * cw, y, i * cw + cw, y + ch)).save(out / f"{name}_{first + i}.png")
        n += 1
print("parts", n)
