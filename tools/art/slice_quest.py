# pixelcore로 구운 용병 의뢰판(tools/art/quest_board.js)을 잘라 assets/quest/ 에 넣는다.
#   board.png(328×224 그대로), poster_<싸움 방식>.png(60×76, 왼쪽부터 trial·tower·endless·turn·defense). 열쇠색(#ff00ff)은 투명으로.
# python3 tools/art/slice_quest.py <board.png> <posters.png> <저장소 뿌리>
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


board, posters, root = keyed(sys.argv[1]), keyed(sys.argv[2]), Path(sys.argv[3])
out = root / "assets" / "quest"
out.mkdir(parents=True, exist_ok=True)
board.save(out / "board.png")
for i, k in enumerate(["trial", "tower", "endless", "turn", "defense"]):
    posters.crop((i * 60, 0, i * 60 + 60, 76)).save(out / f"poster_{k}.png")
print("quest 6")
