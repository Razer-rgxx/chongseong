# pixelcore로 구운 성문 지키기 판(tools/art/defense_kit.js)을 잘라 assets/defense/ 에 PNG로 넣는다.
#   towers 384×288: 칸 64×96, 발밑 (32, 94). 열 = 포탑·대포·서리탑·지뢰·벽·토템, 줄 = 단 1~3 → <kind>_<lv>.png
#   gate 320×136: 칸 96×136, 발밑 (48, 134) → gate_0~2.png(멀쩡·금 감·부서짐), 탄 16×16 → bolt_<kind>.png
# 바탕 열쇠색(#ff00ff)은 투명으로.  python3 tools/art/slice_defense.py <towers.png> <gate.png> <저장소 뿌리>
import sys
from pathlib import Path
from PIL import Image


def keyed(p):
    im = Image.open(p).convert("RGBA")
    px = im.load()
    for y in range(im.size[1]):
        for x in range(im.size[0]):
            if px[x, y][:3] == (255, 0, 255):
                px[x, y] = (0, 0, 0, 0)
    return im


towers, gate, root = keyed(sys.argv[1]), keyed(sys.argv[2]), Path(sys.argv[3])
out = root / "assets" / "defense"
out.mkdir(parents=True, exist_ok=True)
KINDS = ["turret", "cannon", "frost", "mine", "wall", "totem"]
n = 0
for lv in range(1, 4):
    for i, k in enumerate(KINDS):
        towers.crop((i * 64, (lv - 1) * 96, i * 64 + 64, lv * 96)).save(out / f"{k}_{lv}.png")
        n += 1
for st in range(3):
    gate.crop((st * 96, 0, st * 96 + 96, 136)).save(out / f"gate_{st}.png")
    n += 1
for i, k in enumerate(["turret", "cannon", "frost"]):
    gate.crop((288, i * 16, 304, i * 16 + 16)).save(out / f"bolt_{k}.png")
    n += 1
print("defense", n)
