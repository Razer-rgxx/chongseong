// @ts-check
// 문장 전투 Godot 판의 그림 재료: 검 날 36가지(날 모양 3 × 휨 2 × 길이 3 × 폭 2), 날밑 3, 손잡이 1, 쥐 왕 1.
// 모두 한 판에 구워(bake) 엔진의 해(왼쪽 위에서)로 비추고, 바탕은 열쇠색(자홍)이라 뒤에서 잘라 PNG로 뽑는다.
// 빛은 계산한다: 칸마다 면의 방향(normal)만 정하고 밝고 어두움은 그리지 않는다.
import { createApp, setFrame, bakeScene, Z, rampFrom, buildPalette, registerPalette, hexToLinear } from './engine/pixelcore.js';

const W = 384, H = 240;
setFrame(W, H);

const STEEL = rampFrom([0x0c1018, 0x3c4858, 0x8494a6, 0xd4e0ee, 0xffffff], 14);
const GOLD = rampFrom([0x241606, 0x7a5414, 0xd0a040, 0xfff0b0], 11);
const LEATHER = rampFrom([0x120806, 0x40241a, 0x7a4c34, 0xc08c64], 10);
const FUR = rampFrom([0x0e0a0e, 0x43363a, 0x857069, 0xcdbcac, 0xfff6ea], 15);
const PINK = rampFrom([0x2e1014, 0x9a4c56, 0xeea0a6, 0xfff0f0], 8);
const EMBER = rampFrom([0x3a0610, 0xd02430, 0xffa080, 0xfff0e0], 8);
const ROBE = rampFrom([0x12040a, 0x541626, 0x9c2c42, 0xe0687c, 0xffd8de], 12);
const INK = 0x14151f, KEY = 0xff00ff;
registerPalette('art', buildPalette({ ramps: [STEEL, GOLD, LEATHER, FUR, PINK, EMBER, ROBE], colors: [INK, KEY] }));

/** 칸 하나에 그리는 작은 그림: 칸마다 색·면 방향·빛남. 다 그린 뒤 한 번에 굽고 바깥 한 칸은 먹선. */
class Sprite {
  constructor() { /** @type {Map<string, {c:number,nx:number,ny:number,e:number}>} */ this.px = new Map(); }
  /** @param {number} x @param {number} y @param {number} c @param {number} [nx] @param {number} [ny] @param {number} [e] */
  set(x, y, c, nx = 0, ny = 0, e = 0) { this.px.set(`${Math.round(x)},${Math.round(y)}`, { c, nx, ny, e }); }
  has(/** @type {number} */ x, /** @type {number} */ y) { return this.px.has(`${x},${y}`); }
  /** 둥근 덩어리: 가장자리일수록 바깥을 본다 */
  blob(/** @type {number} */ cx, /** @type {number} */ cy, /** @type {number} */ rx, /** @type {number} */ ry, /** @type {number} */ c, k = 0.85) {
    for (let y = Math.floor(cy - ry); y <= Math.ceil(cy + ry); y++) for (let x = Math.floor(cx - rx); x <= Math.ceil(cx + rx); x++) {
      const dx = (x - cx) / rx, dy = (y - cy) / ry, d = dx * dx + dy * dy;
      if (d <= 1) this.set(x, y, c, dx * k, dy * k);
    }
  }
  /** 굽기: 바깥 한 칸 먹선(4방향) */
  commit(/** @type {any} */ P, /** @type {number} */ ox, /** @type {number} */ oy, outline = true) {
    for (const [k, p] of this.px) {
      const [x, y] = k.split(',').map(Number);
      P.brush({ z: Z.ACTOR, occ: 0, nx: p.nx, ny: p.ny, emis: p.e, mat: null }).put(ox + x, oy + y, p.c);
    }
    if (!outline) return;
    const ring = new Set();
    for (const k of this.px.keys()) {
      const [x, y] = k.split(',').map(Number);
      for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) if (!this.has(x + dx, y + dy)) ring.add(`${x + dx},${y + dy}`);
    }
    for (const k of ring) {
      const [x, y] = k.split(',').map(Number);
      P.brush({ z: Z.ACTOR + 0.002, occ: 0, nx: 0, ny: 0, emis: 0, mat: { unlit: true } }).put(ox + x, oy + y, INK);
    }
  }
}

// ---------- 날 ----------
const LENS = [26, 36, 46], HALF = [2, 4];
/** 날 하나: 아래 가운데(0,0)에서 위로. edge 0 매끈, 1 톱니(왼날), 2 물결. curve 0 곧음, 1 휨(오른쪽으로). */
function blade(/** @type {number} */ edge, /** @type {number} */ curve, /** @type {number} */ li, /** @type {number} */ wi) {
  const s = new Sprite(), L = LENS[li], hw = HALF[wi];
  const tipLen = Math.max(5, Math.round(L * 0.16));
  for (let row = 0; row < L; row++) {
    const u = row / (L - 1);
    let cx = curve ? 5.5 * u * u : 0;
    if (edge === 2) cx += Math.sin(u * Math.PI * 6) * 1.1 * (1 - u * 0.6);   // 물결 날(크리스처럼 날 전체가 굽이침)
    let half = hw;
    const fromTip = L - 1 - row;
    if (fromTip < tipLen) half = hw * (fromTip / tipLen);
    let x0 = Math.round(cx - half), x1 = Math.round(cx + half);
    if (curve) x0 = Math.round(cx - half * 0.7);              // 휜 날은 등이 얇다
    if (edge === 1 && fromTip >= tipLen && row > 2 && row % 4 < 2) x0 -= 1;   // 톱니
    const mid = Math.round(cx);
    const y = -row;
    for (let x = x0; x <= x1; x++) {
      const side = x < mid ? -1 : x > mid ? 1 : 0;
      const outer = x === x0 || x === x1;
      // 가운데 등줄(능선)을 사이로 왼쪽 면은 왼쪽을, 오른쪽 면은 오른쪽을 본다. 날 끝 칸은 더 눕는다.
      const nx = side * (outer ? 0.95 : 0.7), ny = -0.2 - (fromTip < tipLen ? 0.4 : 0);
      s.set(x, y, STEEL[10], nx, ny);
    }
    // 홈(풀러): 날 아래쪽 2/3, 넓은 날만
    if (wi === 1 && row > 3 && row < L * 0.62) s.set(mid, y, STEEL[5], 0.0, 0.35);
  }
  // 날 뿌리(리카소): 맨 아래 두 줄은 조금 넓고 평평
  for (let x = -hw - 1; x <= hw + 1; x++) for (const y of [0, 1]) s.set(x, -y + 1, STEEL[6], x < 0 ? -0.2 : 0.2, 0.3);
  return s;
}

// ---------- 날밑 ----------
function guard(/** @type {number} */ g) {
  const s = new Sprite();
  if (g === 0) {          // 십자: 가로 막대, 끝이 살짝 굵다
    for (let x = -9; x <= 9; x++) for (let y = -1; y <= 1; y++) s.set(x, y, GOLD[6], 0, y * 0.8);
    for (const x of [-9, -8, 8, 9]) { s.set(x, -2, GOLD[6], 0, -0.8); s.set(x, 2, GOLD[6], 0, 0.8); }
    s.set(0, 0, EMBER[4], 0, -0.2, 70);   // 가운데 보석
  } else if (g === 1) {   // 둥근(쓰바): 옆에서 본 원판
    s.blob(0, 0, 7.5, 3.2, GOLD[5], 0.9);
    for (let x = -6; x <= 6; x += 3) s.set(x, -1, GOLD[3], 0, -0.5);
  } else {                // 날개: 위로 휘어 오르는 두 깃
    for (let i = 0; i <= 10; i++) {
      const y = Math.round(-Math.pow(i / 10, 1.6) * 6);
      for (const sg of [-1, 1]) {
        s.set(sg * i, y, GOLD[6], sg * 0.4, -0.6);
        s.set(sg * i, y + 1, GOLD[5], sg * 0.3, 0.5);
        if (i < 8) s.set(sg * i, y + 2, GOLD[4], 0, 0.8);
      }
    }
    s.blob(0, 1, 2.5, 2.5, GOLD[6], 0.8);
  }
  return s;
}

// ---------- 손잡이 ----------
function grip() {
  const s = new Sprite();
  for (let y = 0; y < 12; y++) for (let x = -1; x <= 1; x++) {
    const wrap = (y + x + 3) % 3 === 0;     // 비스듬히 감은 가죽
    s.set(x, y, wrap ? LEATHER[3] : LEATHER[5], x * 0.6, wrap ? 0.3 : -0.2);
  }
  s.blob(0, 13.5, 2.6, 1.8, GOLD[6], 0.9);   // 자루 끝
  return s;
}

// ---------- 쥐 왕(왼쪽을 본다) ----------
function ratKing() {
  const s = new Sprite();
  // 꼬리: 뒤(오른쪽)에서 휘어 올라감
  for (let i = 0; i <= 30; i++) {
    const t = i / 30, x = 22 + t * 12 + Math.sin(t * 3.2) * 3, y = 14 - t * 26 + t * t * 8;
    const r = 1.8 - t * 1.2;
    for (let dx = -2; dx <= 2; dx++) for (let dy = -2; dy <= 2; dy++) if (dx * dx + dy * dy <= r * r + 0.3) s.set(x + dx, y + dy, PINK[3], dx * 0.5, dy * 0.5);
  }
  // 망토(붉은 겉옷): 몸 뒤로 드리움
  s.blob(6, 10, 22, 15, ROBE[6], 0.7);
  // 몸통·배
  s.blob(2, 6, 18, 15, FUR[8], 0.85);
  s.blob(-3, 11, 10, 9, FUR[11], 0.6);
  // 망토 깃(흰 털 띠)
  for (let x = -12; x <= 14; x++) { const y = Math.round(-6 + Math.abs(x - 1) * 0.18); s.set(x, y, FUR[12], 0, -0.6); s.set(x, y + 1, FUR[12], 0, 0.2); }
  // 발
  s.blob(-9, 21, 5, 2.4, PINK[3], 0.7);
  s.blob(9, 21, 5, 2.4, PINK[3], 0.7);
  // 앞발(왼쪽 앞으로 내민 손)
  s.blob(-16, 8, 3, 3, PINK[4], 0.7);
  // 머리
  const hx = -12, hy = -10;
  s.blob(hx + 12, hy - 9, 5, 5, FUR[8], 0.8);                // 먼 귀
  s.blob(hx + 12, hy - 9, 3, 3, PINK[4], 0.5);
  s.blob(hx, hy, 12, 9, FUR[8], 0.85);                       // 머리
  for (let i = 0; i < 12; i++) {                             // 주둥이(왼쪽으로 뾰족)
    const x = hx - 10 - i, hh = 6 * (1 - i / 13);
    for (let y = Math.round(hy + 3 - hh); y <= Math.round(hy + 3 + hh * 0.7); y++) s.set(x, y, FUR[8], -0.5, (y - (hy + 3)) / 8);
  }
  s.blob(hx + 2, hy - 10, 5, 5, FUR[8], 0.8);                // 가까운 귀
  s.blob(hx + 2, hy - 10, 3, 3, PINK[4], 0.5);
  s.set(hx - 23, hy + 3, PINK[5], -0.6, -0.2); s.set(hx - 23, hy + 4, PINK[5], -0.6, 0.2); s.set(hx - 22, hy + 3, PINK[5], -0.4, -0.3);   // 코
  for (const y of [hy + 7, hy + 8, hy + 9]) { s.set(hx - 17, y, FUR[13], -0.3, 0); s.set(hx - 16, y, FUR[13], 0.3, 0); }   // 앞니
  // 눈: 붉은 불씨(빛남)
  s.set(hx - 7, hy - 3, INK, 0, 0); s.set(hx - 6, hy - 3, INK, 0, 0); s.set(hx - 5, hy - 3, INK, 0, 0);   // 찌푸린 눈썹
  s.set(hx - 6, hy - 2, EMBER[5], 0, 0, 110); s.set(hx - 5, hy - 2, EMBER[7], 0, 0, 130); s.set(hx - 6, hy - 1, EMBER[4], 0, 0, 100); s.set(hx - 5, hy - 1, EMBER[5], 0, 0, 110);
  s.set(hx + 4, hy - 2, EMBER[4], 0, 0, 90); s.set(hx + 4, hy - 1, EMBER[3], 0, 0, 70);
  // 왕관: 놋쇠 띠와 뾰족한 날 셋, 보석
  const cx = hx - 1, cy = hy - 12;
  for (let x = -8; x <= 8; x++) for (let y = 0; y <= 3; y++) s.set(cx + x, cy + y, GOLD[6], 0, y === 0 ? -0.6 : y === 3 ? 0.6 : 0);
  for (const [px, h] of [[-7, 5], [0, 8], [7, 5]]) for (let k = 1; k <= h; k++) {
    const w = Math.round((1 - k / h) * 2);
    for (let x = -w; x <= w; x++) s.set(cx + px + x, cy - k, GOLD[7], x < 0 ? -0.5 : x > 0 ? 0.5 : 0, -0.4);
  }
  s.set(cx, cy + 1, EMBER[5], 0, -0.3, 90);
  s.set(cx - 5, cy + 1, STEEL[11], 0, -0.4); s.set(cx + 5, cy + 1, STEEL[11], 0, -0.4);
  return s;
}

// 칸 배치: 날은 12×3 칸(22×56), 날밑·손잡이는 오른쪽 세로줄, 쥐 왕은 오른쪽 위.
export const LAYOUT = { blade: { x0: 0, y0: 0, cw: 22, ch: 56, cols: 12 }, guard: { x: 270, y0: 4, ch: 16 }, grip: { x: 283, y: 56 }, rat: { x: 340, y: 64 } };

const scene = (/** @type {any} */ app) => ({
  camera: { x: 0, y: 0 },
  enter() {
    const baked = bakeScene({
      seed: 3, view: [W, H], size: [W, H],
      layers: [{ name: 'play', z: Z.SURFACE, parallax: 1, finish: true }],
      stages: [{ name: 'parts', paint(/** @type {any} */ ctx) {
        const P = ctx.layers.play;
        const B = LAYOUT.blade;
        let i = 0;
        for (let e = 0; e < 3; e++) for (let c = 0; c < 2; c++) for (let l = 0; l < 3; l++) for (let w = 0; w < 2; w++, i++) {
          const col = i % B.cols, row = Math.floor(i / B.cols);
          blade(e, c, l, w).commit(P, B.x0 + col * B.cw + 11, B.y0 + row * B.ch + 52);
        }
        for (let g = 0; g < 3; g++) guard(g).commit(P, LAYOUT.guard.x + 13, LAYOUT.guard.y0 + g * LAYOUT.guard.ch + 8);
        grip().commit(P, LAYOUT.grip.x, LAYOUT.grip.y);
        ratKing().commit(P, LAYOUT.rat.x, LAYOUT.rat.y);
      } }],
    });
    app.renderer.setEnvironment({
      palette: 'art',
      sky: { top: hexToLinear(KEY), bottom: hexToLinear(KEY), gain: 1 },
      sun: { dir: [0.6, 0.8], intensity: 1.2, wrap: 0.15, face: 0.5, color: [1.0, 0.97, 0.92] },
      ambient: { near: [0.16, 0.17, 0.24], far: [0.16, 0.17, 0.24] },
      bloom: { halo: 0, enabled: false }, lights: { dither: 0, wobble: 0 }, grade: { dither: 0 },
    });
    app.renderer.preloadPalette('art');
    app.setLayers(baked);
  },
  render(/** @type {any} */ r) {
  },
  inspect: () => ({}),
  boxes: () => [{ name: 'ratking', x: LAYOUT.rat.x - 40, y: LAYOUT.rat.y - 34, w: 80, h: 60 }, { name: 'blades', x: 0, y: 0, w: 264, h: 168 }],
});

const app = await createApp({ canvas: /** @type {HTMLCanvasElement} */ (document.getElementById('view')), width: W, height: H,
  seed: 3, scenes: { main: scene }, initial: 'main' });
app.start();
