# pixelcore로 구운 탑의 길 그림(tools/art/stage_kit.js ?part=mobs, ?part=kit)을 assets/stage/mobs.png, kit.png로 넣는다.
# 바탕 열쇠색(#ff00ff)은 투명으로.  python3 tools/art/slice_stage.py <저장소 뿌리> <mobs.png> <kit.png>
import sys
from pathlib import Path
from PIL import Image

root = Path(sys.argv[1])
out = root / "assets" / "stage"
out.mkdir(parents=True, exist_ok=True)
for src, name in ((sys.argv[2], "mobs.png"), (sys.argv[3], "kit.png")):
    im = Image.open(src).convert("RGBA")
    px = im.load()
    for y in range(im.size[1]):
        for x in range(im.size[0]):
            if px[x, y][:3] == (255, 0, 255):
                px[x, y] = (0, 0, 0, 0)
    im.save(out / name)
    print(name, im.size)
