# 검 부품 더 그리기(파이썬, PIL): sword_kit.js(pixelcore)와 같은 약속으로 칸 PNG를 바로 assets/sword_parts/ 에 쓴다.
#   쇠는 회색으로만(밝기 → 재질 색은 Godot SwordPainter가), 가죽·천·종이는 제 색, 표시색 0x00ff00 빛남·0x00a000 약한 빛·0x0000ff 구멍,
#   초록 보석(G > R, B)은 빛 색으로 돈다. 둘레는 먹선(0x101114) 한 칸.
# 칸 크기·붙는 점(sword_kit.js 위 주석과 같다):
#   날 32×80 뿌리 맨 아래 (16,77) · 홈 16×40 (몸통 줄 j = 칸 아래에서 위로, 가운데 x=8) · 날밑 48×24 가운데 (24,12)
#   손잡이 16×44 위 가운데 (8,1) · 장식 48×48 가운데 (24,24)
# 쓰는 법: python3 tools/art/sword_parts_more.py  (같은 입력이면 늘 같은 그림)
import math
import random
from pathlib import Path

from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "assets" / "sword_parts"
STOPS = [0x0a0c10, 0x34383e, 0x7a7e84, 0xc8ccd0, 0xffffff]
INK = (16, 17, 20, 255)
GLOW = (0, 255, 0, 255)
GLOWD = (0, 160, 0, 255)
HOLE = (0, 0, 255, 255)
SUN = (0.6, 0.8)


def _rgb(h):
    return ((h >> 16) & 255, (h >> 8) & 255, h & 255)


def ramp(stops, n):
    out = []
    for i in range(n):
        t = i / (n - 1) * (len(stops) - 1)
        k = min(int(t), len(stops) - 2)
        f = t - k
        a, b = _rgb(stops[k]), _rgb(stops[k + 1])
        out.append(tuple(round(a[j] + (b[j] - a[j]) * f) for j in range(3)) + (255,))
    return out


STEEL = ramp(STOPS, 14)
LEATHER = ramp([0x140a06, 0x4a2a1a, 0x8a5838, 0xcc9a6c], 10)
CLOTH = ramp([0x16040a, 0x5a1424, 0xa82c40, 0xf07a84], 10)
GEM = ramp([0x002408, 0x009030, 0x40ff70, 0xd8ffe0], 9)
PAPER = ramp([0x5a4a2a, 0xb09a68, 0xe8d6a8, 0xfff6dc], 6)
FEATHER = ramp([0x202a3a, 0x50607a, 0x9aaac0, 0xeef2f8], 8)


class Sprite:
    """칸 하나: (x, y) → ("s", 쇠 밝기, nx, ny) 또는 ("c", 색) 또는 ("m", 표시색)."""

    def __init__(self):
        self.px = {}

    def s(self, x, y, i, nx=0.0, ny=0.0):
        self.px[(round(x), round(y))] = ("s", i, nx, ny)

    def c(self, x, y, col):
        self.px[(round(x), round(y))] = ("c", col)

    def mark(self, x, y, col):
        self.px[(round(x), round(y))] = ("m", col)

    def blob(self, cx, cy, rx, ry, i, fn=None):
        for y in range(math.floor(cy - ry), math.ceil(cy + ry) + 1):
            for x in range(math.floor(cx - rx), math.ceil(cx + rx) + 1):
                dx, dy = (x - cx) / max(rx, 0.01), (y - cy) / max(ry, 0.01)
                if dx * dx + dy * dy <= 1.0:
                    if fn:
                        self.c(x, y, fn(dx, dy))
                    else:
                        self.s(x, y, i, dx * 0.8, dy * 0.8)

    def capsule(self, x0, y0, x1, y1, r, i):
        n = int(max(abs(x1 - x0), abs(y1 - y0)) * 2) + 1
        for k in range(n + 1):
            t = k / n
            cx, cy = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
            for y in range(math.floor(cy - r), math.ceil(cy + r) + 1):
                for x in range(math.floor(cx - r), math.ceil(cx + r) + 1):
                    if (x - cx) ** 2 + (y - cy) ** 2 <= r * r:
                        self.s(x, y, i, (x - cx) / (r + 0.5), (y - cy) / (r + 0.5))

    def color_of(self, v):
        if v[0] == "s":
            _, i, nx, ny = v
            light = nx * SUN[0] - ny * SUN[1]
            k = max(0, min(13, round(i + 2.5 * light) - 3))
            return STEEL[k]
        return v[1]

    def commit(self, img, ox, oy, ink=True):
        w, h = img.size
        filled = set(self.px)
        if ink:
            for (x, y) in list(filled):
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    q = (x + dx, y + dy)
                    if q in filled:
                        continue
                    X, Y = ox + q[0], oy + q[1]
                    if 0 <= X < w and 0 <= Y < h and img.getpixel((X, Y))[3] == 0:
                        img.putpixel((X, Y), INK)
        for (x, y), v in self.px.items():
            X, Y = ox + x, oy + y
            if 0 <= X < w and 0 <= Y < h:
                img.putpixel((X, Y), self.color_of(v))


# ---------------- 날 (32×80, 뿌리 맨 아래 (16,77)) ----------------
BASE, BODY = 4, 40


def blade_rows(id_, r, k):
    """줄 r의 [x0, x1] 조각들. k: 끝 부분에서 0→1, 몸통이면 -1."""
    if id_ == 10:   # 낫날: 끝에서 한쪽으로 크게 굽은 갈고리
        if k < 0:
            return [(-3, 4)]
        hook = round(9 * math.sin(k * math.pi * 0.9))
        return [(-3 + round(k * 2) - hook, 4 - round(k * 5) - hook)]
    if id_ == 11:   # 불꽃날: 양날이 불꽃처럼 너울대며 비틀린다
        if k >= 0:
            return [(-round(4 * (1 - k)) + round(2 * k), round(4 * (1 - k)) + round(2 * k))]
        a = 4 + round(1.6 * math.sin((r - BASE) * 0.55))
        b = 4 + round(1.6 * math.sin((r - BASE) * 0.55 + 1.9))
        return [(-a, b)] if r >= BASE else [(-5, 5)]
    if id_ == 12:   # 이빨날: 양옆에 상어 이빨
        if k >= 0:
            return [(-round(4 * (1 - k)), round(4 * (1 - k)))]
        t = (r - BASE) % 4
        tooth = 3 - t if r >= BASE + 2 else 0
        return [(-4 - max(0, tooth - 1), 4 + max(0, tooth - 1))]
    if id_ == 13:   # 도끼날: 위쪽에 넓은 도끼 머리
        if k >= 0:
            return [(-round(3 * (1 - k)), round(11 * (1 - k) ** 0.6))]
        if r >= BASE + 26:
            u = (r - BASE - 26) / 14
            return [(-3, 3 + round(8 * math.sin(u * math.pi * 0.5 + 0.2)))]
        return [(-3, 3)]
    if id_ == 14:   # 깃털날: 가운데 깃대에 비스듬한 깃
        if k >= 0:
            hw = round(4 * math.cos(k * math.pi * 0.5))
            return [(-hw, hw)]
        if r < BASE:
            return [(-3, 3)]
        notch = (r - BASE) % 7 == 6
        hw = 5 - (1 if notch else 0)
        return [(-hw, -1), (1, hw)] if notch else [(-hw, hw)]
    if id_ == 15:   # 번개날: 지그재그로 꺾인 날
        if k >= 0:
            off = round(3 * (1 - k)) if k < 0.5 else -round(2 * k)
            return [(-round(3 * (1 - k)) + off, round(3 * (1 - k)) + off)]
        if r < BASE:
            return [(-4, 4)]
        z = (r - BASE) % 14
        off = round((z if z < 7 else 14 - z) * 0.9) - 3
        return [(-3 + off, 3 + off)]
    if id_ == 16:   # 창날: 가는 대 위에 넓은 잎꼴 창촉
        if k >= 0:
            hw = round(6 * (1 - k) ** 0.8)
            return [(-hw, hw)]
        if r >= BASE + 28:
            u = (r - BASE - 28) / 12
            hw = 2 + round(4 * math.sin(u * math.pi * 0.5))
            return [(-hw, hw)]
        return [(-2, 2)] if r >= BASE else [(-4, 4)]
    if id_ == 17:   # 열쇠날: 몸통 끝 가까이 한쪽에 열쇠 이
        if k >= 0:
            return [(-3, 3)] if k < 0.6 else [(-1, 1)]
        if BASE + 28 <= r < BASE + 38:
            bit = (r - BASE - 28) % 3 != 2
            return [(-3, 3 + (5 if bit else 2))]
        return [(-3, 3)]
    return [(-4, 4)]


BLADE_TIP = {10: 14, 11: 12, 12: 10, 13: 8, 14: 10, 15: 9, 16: 16, 17: 6}
BLADE_NAMES = {10: "낫날", 11: "불꽃날", 12: "이빨날", 13: "도끼날", 14: "깃털날", 15: "번개날", 16: "창날", 17: "열쇠날"}


def blade(id_):
    s = Sprite()
    tip = BLADE_TIP[id_]
    top = BASE + BODY + tip
    for r in range(top):
        k = (r - BASE - BODY) / tip if r >= BASE + BODY else -1
        for a0, a1 in blade_rows(id_, r, k):
            x0, x1 = min(a0, a1), max(a0, a1)
            mid = (x0 + x1) / 2
            for x in range(x0, x1 + 1):
                edge = x in (x0, x1)
                nx = -0.8 if x < mid - 0.3 else (0.8 if x > mid + 0.3 else 0.0)
                if edge:
                    nx = -0.95 if x == x0 else 0.95
                ny = -0.15 - (0.35 if k >= 0 else 0)
                c = 10 if edge else 8
                if id_ == 14 and not edge and x != round(mid):   # 깃: 비스듬한 결
                    c = 9 if (r + abs(x)) % 3 == 0 else 7
                if id_ == 16 and r < BASE + 28 and r >= BASE:      # 창 대: 감긴 쇠
                    c = 6 if (r % 4) < 2 else 8
                if r < BASE:
                    ny, c = 0.2, 6
                s.s(x, -r, c, nx, ny)
    if id_ == 11:   # 불꽃: 가운데 빛 줄기
        for r in range(BASE + 3, BASE + BODY - 2, 2):
            s.mark(round(1.2 * math.sin(r * 0.55 + 1.0)), -r, GLOWD)
    if id_ == 17:   # 열쇠 고리 구멍
        for r in (BASE + 8, BASE + 9):
            s.mark(0, -r, HOLE)
    if id_ == 13:   # 도끼 머리 테
        for r in range(BASE + 27, BASE + BODY):
            s.s(3, -r, 5, 0.2, 0.0)
    return s


# ---------------- 홈 (16×40) ----------------
def fuller(id_):
    s = Sprite()
    for j in range(3, 35):
        y = -j
        if id_ == 6:   # 룬 새김: 끊긴 빛 마디
            t = (j - 3) % 6
            if t in (0, 1, 3):
                s.mark(0, y, GLOW if t != 3 else GLOWD)
            if t == 1:
                s.mark(-1, y, GLOWD)
                s.mark(1, y, GLOWD)
        if id_ == 7:   # 물결 홈
            x = round(1.2 * math.sin(j * 0.7))
            s.s(x, y, 3, 0.0, 0.5)
    return s


# ---------------- 날밑 (48×24, 가운데 (24,12)) ----------------
def guard(id_):
    s = Sprite()
    if id_ == 8:   # 톱니바퀴
        for y in range(-9, 10):
            for x in range(-9, 10):
                d = math.hypot(x, y)
                a = math.atan2(y, x)
                rim = 6.5 + (1.6 if math.cos(a * 8) > 0.3 else 0)
                if 3.2 <= d <= rim:
                    s.s(x, y, 9, x / 10, y / 10)
        for x in range(-2, 3):
            s.s(x, 0, 7, 0, 0.3)
        for a in range(4):
            t = a * math.pi / 2 + math.pi / 4
            s.s(round(math.cos(t) * 4.5), round(math.sin(t) * 4.5), 12, -0.3, -0.5)
    if id_ == 9:   # 박쥐 날개: 뼈대와 늘어진 막
        for side in (-1, 1):
            for x in range(3, 21):
                top = -1 - round(5 * math.sin(x / 20 * math.pi))
                scallop = 2 + round(2.5 * abs(math.sin(x * math.pi / 6)))
                for y in range(top, scallop + 1):
                    s.s(side * x, y, 7 if y > top else 10, side * 0.4, -0.6 if y == top else 0.3)
        s.blob(0, 0, 3, 3, 10)
    if id_ == 10:   # S자 꼬임
        for side in (-1, 1):
            px, py = 0, 0
            for i in range(1, 25):
                t = i / 24
                x = side * (2 + 13 * t)
                y = -side * 4.5 * math.sin(t * math.pi * 1.6)
                s.capsule(px, py, x, y, 1.6 - 0.6 * t, 10 - round(t * 2))
                px, py = x, y
            s.blob(side * 16, -side * 4.5 * math.sin(math.pi * 1.6), 1.8, 1.8, 11)
    if id_ == 11:   # 방패형: 작은 방패 + 보석
        for y in range(-6, 8):
            hw = 9 if y < 2 else round(9 * (1 - (y - 1) / 7) ** 0.7)
            for x in range(-hw, hw + 1):
                e = abs(x) == hw or y == -6
                s.s(x, y, 10 if e else 7, x / 12, y / 10)
        s.blob(0, 0, 2.6, 2.6, 0, lambda dx, dy: GEM[6 if dy < 0 else 4])
        s.c(-1, -1, GEM[8])
    if id_ == 12:   # 나뭇가지: 갈라진 가지
        for side in (-1, 1):
            s.capsule(0, 0, side * 16, -3, 1.4, 8)
            s.capsule(side * 7, -1, side * 11, -8, 1.0, 8)
            s.capsule(side * 12, -2, side * 18, 2, 0.9, 8)
            s.capsule(side * 4, 0, side * 6, 5, 0.9, 7)
            for lx, ly in ((side * 11, -9), (side * 18, 3), (side * 16, -4)):
                s.blob(lx, ly, 1.6, 1.2, 0, lambda dx, dy: GEM[5 if dx < 0 else 3])
        s.blob(0, 0, 3, 2.5, 9)
    return s


# ---------------- 손잡이 (16×44, 위 가운데 (8,1)) ----------------
def grip(id_):
    s = Sprite()
    length = {6: 16, 7: 14, 8: 15}[id_]
    for y in range(length):
        for x in range(-2, 3):
            nx = x * 0.35
            if id_ == 6:   # 붕대 감기(빛바랜 천)
                band = (y + (x > 0)) % 3 == 0
                s.c(x, y, PAPER[2 if band else 3])
            elif id_ == 7:   # 비늘 감기
                sc = ((y // 2) + (x + 4) // 2) % 2
                s.s(x, y, 9 if sc else 6, nx, -0.4 if sc else 0.3)
            else:   # 검은 가죽 + 쇠 고리
                if y % 5 == 2:
                    s.s(x, y, 10, nx, 0.0)
                else:
                    s.c(x, y, LEATHER[2 if (x + y) % 2 else 1])
    for x in range(-2, 3):
        s.s(x, 0, 8, x * 0.3, -0.4)
    py = length + 2
    if id_ == 6:   # 술 장식
        s.blob(0, py - 1, 2.2, 2.2, 9)
        for k, dx in enumerate((-2, -1, 0, 1, 2)):
            for y in range(py + 1, py + 8 + (k % 2)):
                s.c(dx, y, CLOTH[6 if (y + k) % 3 else 4])
    if id_ == 7:   # 용머리 끝: 벌린 입 + 빛나는 눈
        s.blob(0, py, 3.2, 3.0, 10)
        for y in range(py + 2, py + 6):
            s.s(-2, y, 9, -0.6, 0.4)
            s.s(2, y + (1 if y > py + 3 else 0), 9, 0.6, 0.4)
        s.mark(-1, py - 1, GLOW)
        s.mark(1, py - 1, GLOW)
        s.s(-3, py - 3, 11, -0.6, -0.6)
        s.s(3, py - 3, 11, 0.6, -0.6)
    if id_ == 8:   # 고리 끝(반지)
        for a in range(40):
            t = a / 40 * math.tau
            for rr in (3.2, 3.9):
                s.s(math.cos(t) * rr, py + 3 + math.sin(t) * rr, 10, math.cos(t) * 0.8, math.sin(t) * 0.8)
        s.blob(0, py - 1, 2, 1.5, 9)
    return s


# ---------------- 장식 (48×48, 가운데 (24,24)) ----------------
def ornament(id_):
    s = Sprite()
    if id_ == 8:   # 깃털 달기(날밑에서 늘어진 깃털 둘)
        for x0, sway in ((7, -3), (12, 5)):
            y0 = 2
            for y in range(16):
                t = y / 15
                cx = x0 + sway * t * 0.6
                hw = 2.2 * math.sin(t * math.pi) + 0.4
                for x in range(round(cx - hw), round(cx + hw) + 1):
                    s.c(x, y0 + y, FEATHER[5 if x <= cx else 3] if (y % 3) else FEATHER[6])
                s.c(round(cx), y0 + y, FEATHER[7])
        s.capsule(8, 0, 11, 3, 0.9, 9)
    if id_ == 9:   # 방울 둘
        for bx, by in ((9, 8), (-9, 10)):
            s.capsule(bx * 0.6, 1, bx, by - 3, 0.6, 8)
            for y in range(-3, 4):
                hw = round(2.8 * math.sqrt(max(0, 1 - ((y + 0.5) / 4) ** 2)) + (0.6 if y > 0 else 0))
                for x in range(-hw, hw + 1):
                    s.s(bx + x, by + y, 10, x / 4, y / 5)
            s.s(bx, by + 4, 5)
            s.s(bx - 1, by - 2, 13, -0.6, -0.6)
    if id_ == 10:   # 룬 고리(날 가운데 뒤에 떠 있는 빛 글 고리)
        for a in range(90):
            t = a / 90 * math.tau
            s.s(math.cos(t) * 13, math.sin(t) * 13, 9, math.cos(t) * 0.6, math.sin(t) * 0.6)
        for a in range(8):
            t = a / 8 * math.tau + 0.2
            cx, cy = math.cos(t) * 16.5, math.sin(t) * 16.5
            s.mark(round(cx), round(cy), GLOW)
            s.mark(round(cx + math.cos(t + 1.6)), round(cy + math.sin(t + 1.6)), GLOWD)
    if id_ == 11:   # 부적 종이: 날밑에 매단 길쭉한 종이 두 장
        for bx, ln in ((-8, 16), (8, 12)):
            s.capsule(bx * 0.5, 1, bx, 3, 0.6, 8)
            for y in range(3, 3 + ln):
                for x in range(bx - 2, bx + 3):
                    s.c(x, y, PAPER[2] if (y < 3 + ln - 1) else PAPER[1])
            for y in range(5, 3 + ln - 2, 2):
                s.c(bx + ((y // 2) % 2) - 1, y, CLOTH[3])
                s.c(bx, y + 1, CLOTH[3])
    return s


def sheet(size, anchor, sprite, name):
    img = Image.new("RGBA", size, (0, 0, 0, 0))
    sprite.commit(img, anchor[0], anchor[1])
    img.save(OUT / f"{name}.png", optimize=True)


def main():
    random.seed(7)
    for i in BLADE_TIP:
        sheet((32, 80), (16, 77), blade(i), f"blade_{i}")
    for i in (6, 7):
        img = Image.new("RGBA", (16, 40), (0, 0, 0, 0))
        fuller(i).commit(img, 8, 39, ink=False)
        img.save(OUT / f"fuller_{i}.png", optimize=True)
    for i in range(8, 13):
        sheet((48, 24), (24, 12), guard(i), f"guard_{i}")
    for i in (6, 7, 8):
        sheet((16, 44), (8, 1), grip(i), f"grip_{i}")
    for i in range(8, 12):
        sheet((48, 48), (24, 24), ornament(i), f"ornament_{i}")
    print("ok")


if __name__ == "__main__":
    main()
