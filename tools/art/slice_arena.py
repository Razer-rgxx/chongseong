# pixelcore로 320칸 너비씩(양옆 겹침 포함) 구운 배경 조각(tools/art/arena_bg.js ?part=far|near&x0=...)을 이어 붙여
# assets/arena/far.png(960×360), near.png(1280×360)로 넣는다. 바탕 열쇠색(#ff00ff)은 투명으로.
# python3 tools/art/slice_arena.py <저장소 뿌리> <조각 폴더> [바이옴]   (조각 이름: far_0.png, far_320.png, …, near_0.png, …)
# 바이옴(ice·ash·bone)을 주면 assets/arena/<바이옴>_far.png, <바이옴>_near.png로 넣는다(arena_bg.js ?biome=).
import sys
from pathlib import Path
from PIL import Image

root, src = Path(sys.argv[1]), Path(sys.argv[2])
prefix = (sys.argv[3] + "_") if len(sys.argv) > 3 and sys.argv[3] != "castle" else ""
out = root / "assets" / "arena"
out.mkdir(parents=True, exist_ok=True)
for part, w in (("far", 960), ("near", 1280)):
    im = Image.new("RGBA", (w, 360), (0, 0, 0, 0))
    for x0 in range(0, w, 320):
        piece = Image.open(src / f"{part}_{x0}.png").convert("RGBA")
        m = (piece.size[0] - 320) // 2   # 양옆 겹친 칸(arena_bg.js의 M)은 버린다
        im.paste(piece.crop((m, 0, m + 320, 360)), (x0, 0))
    px = im.load()
    for y in range(im.size[1]):
        for x in range(im.size[0]):
            if px[x, y][:3] == (255, 0, 255):
                px[x, y] = (0, 0, 0, 0)
    im.save(out / f"{prefix}{part}.png")
    print(part, im.size)
