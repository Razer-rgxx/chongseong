// @ts-check
// 싸움판 배경(pixelcore): 해 질 녘 시계탑 안 같은 어두운 돌 홀, 따뜻한 등불, 톱니바퀴, 그리고 거대한 검들의 그림자.
// 바이옴(?biome=castle|ice|ash|bone): 탑 5층마다 바뀐다. 같은 홀 뼈대(창·기둥·등불·거대한 검 그림자)에 색과 소품만 바꾼다.
//   castle 노을 시계탑(톱니) · ice 얼어붙은 회랑(고드름·얼음 결정, 푸른 빛) · ash 불탄 성(찢긴 깃발·불씨, 붉은 하늘) · bone 뼈 묘지(해골 벽감·뼈 더미, 푸른 넋불)
// 두 장을 따로 굽는다(주소 뒤 ?part=far | near):
//   far  960×360  뒤 벽(시차 0.5): 돌 벽, 높은 아치 창 너머 노을, 창과 벽을 가로지르는 거대한 검 실루엣, 큰 톱니바퀴.
//   near 1280×360 싸움 면(시차 1): 돌 바닥(땅 줄 y = 300), 기둥, 사슬에 매단 등불. 나머지는 열쇠색(→ 투명).
// 빛: 해 없음(실내). 등불은 점광(따뜻한 색), 창은 노을빛이 부드럽게 스민다. 밝고 어두움은 엔진이 계산한다.
import { createApp, setFrame, bakeScene, Z, rampFrom, buildPalette, registerPalette, hexToLinear, mixRamps } from './engine/pixelcore.js';
import { Sprite, rng } from './px_sprite.js';

// 두 장 모두 좌우가 이어지게(옆으로 여러 장 붙여도 이음매 없음) 굽는다.
// 소프트웨어 GL에서 한 번에 굽기엔 커서 ?x0= 부터 320칸 너비씩 나눠 굽고(slice_arena.py가 이어 붙임), 좌표는 늘 전체 판 기준.
const Q = new URLSearchParams(globalThis.location?.search ?? '');
const PART = Q.get('part') === 'near' ? 'near' : 'far';
const W = PART === 'far' ? 960 : 1280, H = 360, GROUND = 300;
// 조각 가장자리는 빛·그늘이 끊겨 이음매가 보이므로 양옆 M칸씩 더 굽고 자를 때 버린다.
const M = 24, CW = 320 + M * 2, X0 = Number(Q.get('x0') ?? 0) - M;
setFrame(CW, H);
/** 판 좌표로 칠하면 이 조각 안만 칠하는 층. 판은 옆으로 이어 붙여 쓰므로(탑의 긴 길) 좌우를 W로 감는다. */
const chunk = (/** @type {any} */ L) => ({ brush: (/** @type {any} */ o) => { const b = L.brush(o); return { put: (/** @type {number} */ x, /** @type {number} */ y, /** @type {number} */ c) => {
  for (const k of [-W, 0, W]) if (x + k >= X0 && x + k < X0 + CW) b.put(x + k - X0, y, c);
} }; } });

const BIOME = ['ice', 'ash', 'bone'].includes(Q.get('biome') ?? '') ? /** @type {string} */ (Q.get('biome')) : 'castle';
/** 바이옴 색: 돌 · 쇠붙이(소품) · 창 너머 하늘 · 그림자 · 등불 · 빛 색 · 천(깃발) */
const THEMES = /** @type {Record<string, {stone:number[], accent:number[], sky:number[], shadow:number[], lamp:number[], warm:number, cloth:number[]}>} */ ({
  castle: { stone: [0x07070c, 0x1a1a26, 0x34344a, 0x585872, 0x8a8aa2], accent: [0x100804, 0x3a2410, 0x7a5020, 0xc89040, 0xffe0a0],
    sky: [0x2a1030, 0x7a2a3a, 0xd0583a, 0xf8a050, 0xffe0a0], shadow: [0x060408, 0x140c18, 0x241626], lamp: [0x803010, 0xffa040, 0xffe8b0], warm: 0xffa850,
    cloth: [0x140608, 0x401418, 0x702028, 0xa03838] },
  ice: { stone: [0x04060e, 0x131c34, 0x2a3e60, 0x56789e, 0x9cc0de], accent: [0x061224, 0x1a3c60, 0x3a7aac, 0x8ad0f2, 0xeafcff],
    sky: [0x030614, 0x0a1a3a, 0x124a5e, 0x2e9a86, 0x9cf0c4], shadow: [0x02040a, 0x08101e, 0x101c30], lamp: [0x1c5490, 0x7ccaff, 0xeafaff], warm: 0x8cd4ff,
    cloth: [0x0a1020, 0x1c2c50, 0x30508a, 0x5a80c0] },
  ash: { stone: [0x060404, 0x1a1210, 0x34221e, 0x5a3a30, 0x86604c], accent: [0x0a0404, 0x2a1008, 0x6a2a10, 0xd0601c, 0xffc860],
    sky: [0x160404, 0x4e0e08, 0xa02810, 0xec6a1c, 0xffd060], shadow: [0x060202, 0x140806, 0x22100c], lamp: [0x9a1e06, 0xff7020, 0xffe0a0], warm: 0xff7a30,
    cloth: [0x100404, 0x3a0c0c, 0x6c1a14, 0x9a3020] },
  bone: { stone: [0x060807, 0x1a221e, 0x36443a, 0x5c6e60, 0x94a494], accent: [0x14100a, 0x4a4232, 0x8e8468, 0xd2caaa, 0xfffbea],
    sky: [0x020604, 0x061a14, 0x0e3a2a, 0x26704a, 0x7ccc9a], shadow: [0x020403, 0x08100c, 0x101c16], lamp: [0x146a52, 0x5cf0c0, 0xe0fff4], warm: 0x6cf0c4,
    cloth: [0x0a0c0a, 0x22281e, 0x3c4432, 0x5a6248] },
});
const TH = THEMES[BIOME];
const STONE = rampFrom(TH.stone, 12);
const BRONZE = rampFrom(TH.accent, 11);
const SKY = rampFrom(TH.sky, 12);
const SHADOW = rampFrom(TH.shadow, 5);
const LAMP = rampFrom(TH.lamp, 6);
const CLOTH = rampFrom(TH.cloth, 7);
const INK = 0x050508, KEY = 0xff00ff;
const WARM = hexToLinear(TH.warm);
const LIT = mixRamps([STONE, BRONZE], [WARM], { fill: [0.08, 0.08, 0.1] });
registerPalette('arena', buildPalette({ ramps: BIOME === 'castle' ? [STONE, BRONZE, SKY, SHADOW, LAMP, ...LIT] : [STONE, BRONZE, SKY, SHADOW, LAMP, CLOTH, ...LIT], colors: [INK, KEY] }));

const R = rng((PART === 'far' ? 31 : 47) + (BIOME === 'castle' ? 0 : BIOME.length * 101));

/** 돌 벽돌 면: 줄마다 어긋난 돌, 돌마다 조금 다른 면 방향(볼록). */
function stoneWall(/** @type {any} */ P, /** @type {number} */ x0, /** @type {number} */ y0, /** @type {number} */ w, /** @type {number} */ h, /** @type {number} */ z, base = 4, bw = 22, bh = 10) {
  for (let y = y0; y < y0 + h; y++) {
    const row = Math.floor((y - y0) / bh), off = (row % 2) * (bw / 2), fy = (y - y0) % bh;
    for (let x = x0; x < x0 + w; x++) {
      const fx = (x - x0 + off) % bw, id = row * 97 + Math.floor((x - x0 + off) / bw);
      const mortar = fy === 0 || fx === 0;
      const tone = base + ((id * 7919) % 3) - 1;
      const nx = mortar ? 0 : (fx < 2 ? -0.5 : fx > bw - 3 ? 0.5 : 0), ny = mortar ? 0 : (fy < 2 ? -0.55 : fy > bh - 3 ? 0.45 : 0);
      P.brush({ z, occ: 0, nx, ny, emis: 0, mat: null }).put(x, y, STONE[mortar ? 1 : Math.max(2, tone)]);
    }
  }
}

/** 톱니바퀴: 테·바퀴살·이. 면은 둥글게 볼록. */
function gear(/** @type {number} */ r, /** @type {number} */ teeth, /** @type {number[]} */ ramp, /** @type {number} */ c0) {
  const s = new Sprite();
  for (let y = -r - 4; y <= r + 4; y++) for (let x = -r - 4; x <= r + 4; x++) {
    const d = Math.hypot(x, y), a = Math.atan2(y, x);
    const tooth = Math.cos(a * teeth) > 0.35 && d <= r + 3 && d > r;
    const rim = d <= r && d >= r - 4;
    const hub = d <= r * 0.22;
    const spoke = d < r - 3 && [0, 1, 2, 3, 4, 5].some((k) => Math.abs(Math.sin(a - k * Math.PI / 3)) * d < 2.2 && Math.cos(a - k * Math.PI / 3) > 0);
    if (tooth || rim || hub || spoke) {
      const k = d > 0 ? 0.6 : 0;
      s.set(x, y, ramp[c0 + (rim || tooth ? 1 : 0)], (x / (d || 1)) * k * (rim ? 1 : 0.5), (y / (d || 1)) * k * (rim ? 1 : 0.5));
    }
  }
  return s;
}

/** 거대한 검 실루엣(그림자 판): 각도 a(도), 길이 L, 폭 hw, 날밑 모양 g. 빛을 받지 않는 검은 판. */
function giantSword(/** @type {any} */ P, /** @type {number} */ cx, /** @type {number} */ cy, /** @type {number} */ a, /** @type {number} */ L, /** @type {number} */ hw, /** @type {number} */ g, /** @type {number} */ z, /** @type {number} */ c) {
  const r = a * Math.PI / 180, ux = Math.sin(r), uy = -Math.cos(r), px = -uy, py = ux;
  const put = (/** @type {number} */ u, /** @type {number} */ v) => P.brush({ z, occ: 0, nx: 0, ny: 0, emis: 0, mat: { unlit: true } }).put(Math.round(cx + ux * u + px * v), Math.round(cy + uy * u + py * v), c);
  for (let u = 0; u <= L; u += 0.5) {
    const tip = L * 0.85, w = u > tip ? hw * (L - u) / (L - tip) : hw;
    for (let v = -w; v <= w; v += 0.5) put(u, v);
  }
  const gw = g === 0 ? hw * 4 : hw * 3;
  for (let v = -gw; v <= gw; v += 0.5) for (let u = -hw * 0.6; u <= 0; u += 0.5) put(u + (g === 1 ? Math.abs(v) * 0.35 : 0), v);
  for (let u = -hw * 4.5; u <= -hw * 0.6; u += 0.5) for (let v = -hw * 0.45; v <= hw * 0.45; v += 0.5) put(u, v);
  for (let t = 0; t < 6.3; t += 0.05) put(-hw * 5 + Math.cos(t) * hw * 0.8, Math.sin(t) * hw * 0.8);
  for (let u = 0; u < hw * 0.8; u += 0.5) for (let v = -hw * 0.8; v <= hw * 0.8; v += 0.5) put(-hw * 5 + u - hw * 0.4, v * 0.9);
}

/** 고드름: 위(x, y)에 매달려 len칸 아래로 가늘어진다. 빛 쪽(왼쪽)은 밝게. */
function icicle(/** @type {any} */ P, /** @type {number} */ x, /** @type {number} */ y, /** @type {number} */ len, /** @type {number} */ w, /** @type {number} */ z) {
  for (let i = 0; i < len; i++) {
    const hw = Math.max(0, Math.round(w * (1 - i / len)));
    for (let dx = -hw; dx <= hw; dx++) P.brush({ z, occ: 0, nx: dx / (hw + 1) * 0.8, ny: 0, emis: i > len - 3 ? 40 : 0, mat: null }).put(x + dx, y + i, BRONZE[dx < 0 ? 9 : dx === 0 ? 8 : 6]);
  }
}

/** 얼음 결정 무리: 바닥(x, y)에서 위로 솟은 뾰족한 기둥 몇 개(면마다 빛 방향이 다르다). */
function crystals(/** @type {any} */ P, /** @type {number} */ x, /** @type {number} */ y, /** @type {number} */ h, /** @type {number} */ z) {
  const spikes = [[-0.35, 0.6, 3], [0, 1, 5], [0.3, 0.7, 4], [0.55, 0.45, 3]];
  for (const [lean, k, hw] of spikes) {
    const H2 = Math.round(h * k);
    for (let i = 0; i < H2; i++) {
      const w = Math.max(0, Math.round(hw * (1 - i / H2)));
      const cx = Math.round(x + lean * h * 0.4 + lean * i);
      for (let dx = -w; dx <= w; dx++) P.brush({ z, occ: 0, nx: dx < 0 ? -0.7 : 0.7, ny: -0.2, emis: i > H2 - 4 ? 60 : 8, mat: null }).put(cx + dx, y - i, BRONZE[dx < 0 ? 9 : dx === 0 ? 10 : 7]);
    }
  }
}

/** 찢긴 깃발: 막대에 매달려 아래로, 끝은 톱니처럼 해짐. */
function banner(/** @type {any} */ P, /** @type {number} */ x, /** @type {number} */ y, /** @type {number} */ w, /** @type {number} */ h, /** @type {number} */ z) {
  for (let dx = -3; dx <= w + 3; dx++) P.brush({ z, occ: 0, nx: 0, ny: -0.5, emis: 0, mat: null }).put(x + dx, y, BRONZE[5]);
  for (let dx = 0; dx < w; dx++) {
    const rag = Math.round(h - 4 - Math.abs(Math.sin(dx * 1.7 + x)) * 10 - (dx % 5 === 0 ? 6 : 0));
    for (let i = 1; i < rag; i++) {
      const fold = Math.sin(dx * 0.6) * 0.6;
      const burnt = i > rag - 3;
      P.brush({ z, occ: 0, nx: fold, ny: 0, emis: burnt ? 50 : 0, mat: null }).put(x + dx, y + i, burnt ? LAMP[2] : CLOTH[2 + Math.round((fold + 0.6) * 2)]);
    }
  }
  // 가운데 문장(검 하나)
  for (let i = 8; i < Math.min(h - 14, 34); i++) P.brush({ z, occ: 0, nx: 0, ny: 0, emis: 0, mat: null }).put(x + Math.floor(w / 2), y + i, BRONZE[7]);
  for (let dx = -4; dx <= 4; dx++) P.brush({ z, occ: 0, nx: 0, ny: 0, emis: 0, mat: null }).put(x + Math.floor(w / 2) + dx, y + 14, BRONZE[7]);
}

/** 불씨: 떠다니는 빛 점들(빛난다). */
function embers(/** @type {any} */ P, /** @type {number} */ n, /** @type {number} */ y0, /** @type {number} */ y1, /** @type {number} */ z) {
  for (let i = 0; i < n; i++) {
    const x = Math.floor(R() * W), y = Math.floor(y0 + R() * (y1 - y0)), big = R() < 0.25;
    P.brush({ z, occ: 0, nx: 0, ny: 0, emis: 160, mat: { unlit: true } }).put(x, y, LAMP[big ? 5 : 4]);
    if (big) P.brush({ z, occ: 0, nx: 0, ny: 0, emis: 120, mat: { unlit: true } }).put(x, y + 1, LAMP[3]);
  }
}

/** 해골 하나(너비 9, 높이 9): 둥근 머리, 검은 눈구멍 둘, 이. */
function skull(/** @type {any} */ P, /** @type {number} */ x, /** @type {number} */ y, /** @type {number} */ z, glow = false) {
  for (let dy = -4; dy <= 4; dy++) for (let dx = -4; dx <= 4; dx++) {
    const head = dy <= 1 && Math.hypot(dx, dy + 0.5) <= 4.4;
    const jaw = dy > 1 && Math.abs(dx) <= 2;
    if (!head && !jaw) continue;
    const eye = dy >= -1 && dy <= 0 && (dx === -2 || dx === -1 || dx === 1 || dx === 2) && !(dx === -1 && dy === -1) && !(dx === 1 && dy === -1);
    const tooth = dy === 3 && dx % 2 === 0;
    const c = eye ? (glow ? LAMP[4] : INK) : tooth ? BRONZE[5] : BRONZE[Math.max(5, 9 - Math.round(Math.hypot(dx + 1.5, dy + 2) * 0.8))];
    P.brush({ z, occ: 0, nx: dx / 5, ny: dy / 6, emis: eye && glow ? 140 : 0, mat: null }).put(x + dx, y + dy, c);
  }
}

/** 뼈 더미: 바닥(x, y)에 가로 뼈들과 해골 몇 개. */
function bonePile(/** @type {any} */ P, /** @type {number} */ x, /** @type {number} */ y, /** @type {number} */ w, /** @type {number} */ z) {
  for (let i = 0; i < w / 3; i++) {
    const bx = x + Math.floor(R() * w), by = y - Math.floor(R() * 8), len = 6 + Math.floor(R() * 8), up = R() < 0.5 ? -0.3 : 0.25;
    for (let t = 0; t <= len; t++) {
      const ex = t === 0 || t === len;
      for (let k = ex ? -1 : 0; k <= (ex ? 1 : 0); k++) P.brush({ z, occ: 0, nx: 0, ny: -0.4, emis: 0, mat: null }).put(bx + t, Math.round(by + t * up) + k, BRONZE[ex ? 8 : 7]);
    }
  }
  for (let i = 0; i < Math.max(1, Math.floor(w / 30)); i++) skull(P, x + 6 + Math.floor(R() * (w - 12)), y - 6, z);
}

function paintFar(/** @type {any} */ ctx) {
  const P = chunk(ctx.layers.wall), S = chunk(ctx.layers.sky);
  // 창 너머 노을: 위는 보라, 아래로 갈수록 주황(띠 단계)
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const t = y / H, i = Math.min(SKY.length - 1, Math.floor(t * t * 1.6 * SKY.length));
    S.brush({ z: Z.SKY ?? 0.98, occ: 0, nx: 0, ny: 0, emis: 0, mat: { unlit: true } }).put(x, y, SKY[i]);
  }
  // 창 너머 먼 첨탑들
  for (let x = 0; x < W; x += 1) {
    const h = 30 + Math.round(18 * Math.abs(Math.sin(x * 0.021)) + 30 * (Math.sin(x * 0.0071) > 0.82 ? 1 : 0));
    for (let y = GROUND - 40 - h; y < GROUND; y++) S.brush({ z: 0.9, occ: 0, nx: 0, ny: 0, emis: 0, mat: { unlit: true } }).put(x, y, SKY[1]);
  }
  // 아치 창 3개(벽에 뚫림)
  const WINDOWS = [{ x: 120, w: 130 }, { x: 415, w: 130 }, { x: 710, w: 130 }];
  const inWindow = (/** @type {number} */ x, /** @type {number} */ y) => WINDOWS.some((w) => {
    const cx = w.x + w.w / 2, r = w.w / 2, top = 70 + r;
    if (x < w.x || x >= w.x + w.w || y > GROUND - 30) return false;
    return y >= top || Math.hypot(x - cx, y - top) <= r;
  });
  // 창 너머(벽 뒤) 거대한 검 실루엣: 노을을 등진 검은 그림자
  // 땅에 거꾸로 꽂힌 검들: 날밑과 손잡이가 노을 앞에 그림자로 선다
  giantSword(S, 168, 150, 188, 260, 10, 0, 0.8, SHADOW[1]);
  giantSword(S, 500, 128, 174, 280, 13, 1, 0.8, SHADOW[0]);
  giantSword(S, 795, 165, 195, 240, 9, 0, 0.8, SHADOW[1]);
  giantSword(S, 232, 200, 170, 200, 6, 1, 0.82, SHADOW[2]);
  // 돌 벽(창 자리는 비움)
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    if (inWindow(x, y)) continue;
    const row = Math.floor(y / 10), off = (row % 2) * 11, fy = y % 10, fx = (x + off) % 22, id = row * 97 + Math.floor((x + off) / 22);
    const mortar = fy === 0 || fx === 0, tone = 3 + ((id * 7919) % 3) - 1;
    const nx = mortar ? 0 : (fx < 2 ? -0.5 : fx > 19 ? 0.5 : 0), ny = mortar ? 0 : (fy < 2 ? -0.55 : fy > 7 ? 0.45 : 0);
    P.brush({ z: 0.62, occ: 0, nx, ny, emis: 0, mat: null }).put(x, y, STONE[mortar ? 1 : Math.max(2, tone)]);
  }
  // 창틀: 아치 둘레 돌테(볼록)
  for (const w of WINDOWS) {
    const cx = w.x + w.w / 2, r = w.w / 2, top = 70 + r;
    for (let y = 60; y < GROUND - 22; y++) for (let x = w.x - 8; x < w.x + w.w + 8; x++) {
      if (inWindow(x, y)) continue;
      const d = y >= top ? Math.min(Math.abs(x - w.x), Math.abs(x - (w.x + w.w - 1))) : Math.abs(Math.hypot(x - cx, y - top) - r);
      if (d < 7) P.brush({ z: 0.6, occ: 0, nx: (x < cx ? 1 : -1) * (y >= top ? 0.6 : 0.3), ny: y < top ? 0.5 : 0, emis: 0, mat: null }).put(x, y, STONE[d < 2 ? 6 : 5]);
    }
    for (let x = w.x - 10; x < w.x + w.w + 10; x++) for (let y = GROUND - 30; y < GROUND - 22; y++) P.brush({ z: 0.6, occ: 0, nx: 0, ny: y < GROUND - 27 ? -0.7 : 0.3, emis: 0, mat: null }).put(x, y, STONE[6]);
    // 창살(가는 십자)
    for (let y = 75; y < GROUND - 30; y++) if (inWindow(cx, y)) P.brush({ z: 0.61, occ: 0, nx: 0, ny: 0, emis: 0, mat: null }).put(cx, y, STONE[2]);
    for (let x = w.x; x < w.x + w.w; x++) if (inWindow(x, 170)) P.brush({ z: 0.61, occ: 0, nx: 0, ny: 0, emis: 0, mat: null }).put(x, 170, STONE[2]);
  }
  if (BIOME === 'castle') {
    // 벽 앞에 큰 톱니바퀴(반쯤 보임)
    gear(58, 14, BRONZE, 4).commit(P, 20, 70, INK, 0.58);
    gear(40, 11, BRONZE, 3).commit(P, 330, 40, INK, 0.58);
    gear(70, 16, BRONZE, 3).commit(P, 940, 110, INK, 0.58);
    gear(30, 9, BRONZE, 4).commit(P, 620, 250, INK, 0.58);
  } else if (BIOME === 'ice') {
    // 창 위·벽 위 고드름, 벽 밑 얼음 결정, 창턱에 쌓인 눈
    for (const w of WINDOWS) {
      for (let x = w.x - 6; x < w.x + w.w + 6; x += 5 + Math.floor(R() * 5)) icicle(P, x, GROUND - 22, 6 + Math.floor(R() * 14), 1 + Math.floor(R() * 2), 0.585);
      for (let x = w.x - 10; x < w.x + w.w + 10; x++) for (let y = GROUND - 33; y < GROUND - 30; y++) P.brush({ z: 0.59, occ: 0, nx: 0, ny: -0.8, emis: 0, mat: null }).put(x, y, BRONZE[10]);
    }
    for (let x = 4; x < W; x += 7 + Math.floor(R() * 9)) icicle(P, x, 0, 10 + Math.floor(R() * 30), 1 + Math.floor(R() * 3), 0.58);
    for (const cx of [40, 330, 620, 900]) crystals(P, cx, GROUND - 1, 40 + Math.floor(R() * 30), 0.58);
  } else if (BIOME === 'ash') {
    // 창 사이 찢긴 깃발, 떠다니는 불씨, 벽의 그을음
    for (const bx of [40, 330, 625, 905]) banner(P, bx - 16, 40, 34, 110 + Math.floor(R() * 40), 0.585);
    for (let i = 0; i < 40; i++) {
      const sx = Math.floor(R() * W), sy = 20 + Math.floor(R() * 200), r = 10 + R() * 26;
      for (let y = -r; y <= r; y++) for (let x = -r; x <= r; x++) if (Math.hypot(x, y * 1.6) < r && R() < 0.5 && !inWindow(sx + x, sy + y)) P.brush({ z: 0.595, occ: 0, nx: 0, ny: 0, emis: 0, mat: null }).put(sx + x, sy + y, STONE[1]);
    }
    embers(P, 140, 10, GROUND - 10, 0.55);
  } else {
    // 벽에 판 해골 벽감(줄줄이), 벽 밑 뼈 더미
    for (let row = 0; row < 3; row++) for (let x = 0; x < W; x += 22) {
      const y = 36 + row * 26 + (row === 2 ? 170 : 0);
      if (inWindow(x + 11, y) || inWindow(x, y - 9) || inWindow(x + 22, y + 9)) continue;
      for (let dy = -10; dy <= 10; dy++) for (let dx = 1; dx < 21; dx++) if (dy > -3 || Math.hypot(dx - 11, dy + 3) < 10) P.brush({ z: 0.595, occ: 0, nx: 0, ny: 0, emis: 0, mat: null }).put(x + dx, y + dy, SHADOW[0]);
      if (R() < 0.8) skull(P, x + 11, y + 4, 0.59, R() < 0.12);
    }
    for (const cx of [20, 300, 600, 880]) bonePile(P, cx, GROUND - 1, 60, 0.58);
  }
  // 벽 등잔(받침 + 불꽃, 불꽃은 빛난다)
  for (const x of SCONCES) {
    const s = new Sprite();
    for (let y = 0; y <= 8; y++) for (let dx = -2; dx <= 2; dx++) if (y > 4 || Math.abs(dx) <= 1) s.set(x + dx, 96 + y, BRONZE[y > 6 ? 4 : 5], dx * 0.4, y > 6 ? 0.6 : 0);
    for (let dx = -4; dx <= 4; dx++) s.set(x + dx, 95, BRONZE[6], 0, -0.7);
    for (let y = 0; y < 7; y++) { const hw = y < 2 ? 0 : y < 5 ? 1 : 2; for (let dx = -hw; dx <= hw; dx++) s.set(x + dx, 87 + y, LAMP[y < 3 ? 5 : 3], 0, 0, 125); }
    s.commit(P, 0, 0, INK, 0.57);
  }
  // 벽에 드리운 거대한 검 그림자(벽 위의 어두운 판)
  giantSword(P, 300, 90, 172, 320, 14, 1, 0.57, SHADOW[2]);
  giantSword(P, 600, 60, 190, 340, 12, 0, 0.57, SHADOW[2]);
}

function paintNear(/** @type {any} */ ctx) {
  const P = chunk(ctx.layers.play);
  // 바닥: 돌판 길(윗면은 위를 보고 앞면은 앞을 본다)
  for (let y = GROUND; y < H; y++) for (let x = 0; x < W; x++) {
    const top = y < GROUND + 6;
    const fx = (x + (Math.floor((y - GROUND) / 12) % 2) * 20) % 40, fy = (y - GROUND) % 12;
    const seam = !top && (fx === 0 || fy === 0);
    const tone = top ? 6 : 4 + (((Math.floor(x / 40) + Math.floor(y / 12)) * 31) % 3) - 1;
    P.brush({ z: Z.SURFACE, occ: 255, nx: 0, ny: top ? -0.9 : 0.15, emis: 0, mat: null }).put(x, y, STONE[seam ? 1 : tone]);
  }
  for (let x = 0; x < W; x++) P.brush({ z: Z.SURFACE, occ: 255, nx: 0, ny: -1, emis: 0, mat: null }).put(x, GROUND, STONE[8]);
  // 기둥: 둥근 기둥(가로로 볼록), 위아래 받침
  for (const px of PILLARS_NEAR) {
    for (let y = 0; y < GROUND; y++) for (let x = -14; x <= 14; x++) {
      const cap = y > GROUND - 14 || (y % 120 < 8 && y > 20);
      const hw = cap ? 14 : 11;
      if (Math.abs(x) > hw) continue;
      const fl = !cap && (x + 20) % 5 === 0;
      P.brush({ z: Z.SURFACE + 0.02, occ: 0, nx: x / (hw + 2), ny: cap ? -0.3 : 0, emis: 0, mat: null }).put(px + x, y, STONE[fl ? 3 : cap ? 6 : 5]);
    }
  }
  // 등불: 기둥 사이 사슬에 매달린 등(몸은 빛난다)
  for (const lx of LAMPS_NEAR) {
    for (let y = 0; y < LAMP_Y - 10; y++) if (y % 4 !== 3) P.brush({ z: Z.SURFACE + 0.03, occ: 0, nx: y % 4 === 0 ? -0.5 : 0.5, ny: 0, emis: 0, mat: null }).put(lx, y, BRONZE[y % 4 === 0 ? 5 : 3]);
    const s = new Sprite();
    for (let y = -10; y <= 10; y++) {
      const hw = y < -6 ? 3 + (y + 10) : y > 6 ? 7 - (y - 6) : 7;
      for (let x = -hw; x <= hw; x++) {
        const frame = Math.abs(x) === hw || y === -10 || y === 10 || y === -6 || y === 6 || x === 0;
        if (frame) s.set(x, y, BRONZE[5], x / (hw + 1), y / 11);
        else s.set(x, y, LAMP[3 + (Math.abs(x) < 3 ? 2 : 0)], 0, 0, 120);
      }
    }
    s.commit(P, lx, LAMP_Y, INK, Z.SURFACE + 0.03);
  }
  if (BIOME === 'castle') {
    // 바닥 가장자리의 작은 톱니와 사슬 더미
    gear(16, 8, BRONZE, 4).commit(P, 236, GROUND - 4, INK, Z.SURFACE + 0.04);
    gear(11, 7, BRONZE, 3).commit(P, 902, GROUND - 2, INK, Z.SURFACE + 0.04);
  } else if (BIOME === 'ice') {
    // 바닥 위 눈, 기둥 머리 고드름, 바닥 얼음 결정
    for (let x = 0; x < W; x++) { const h = 2 + Math.round(1.5 * Math.sin(x * 0.09) + Math.sin(x * 0.023)); for (let y = GROUND - h; y < GROUND + 1; y++) P.brush({ z: Z.SURFACE + 0.01, occ: 255, nx: 0, ny: -0.9, emis: 0, mat: null }).put(x, y, BRONZE[y === GROUND - h ? 10 : 9]); }
    for (const px of PILLARS_NEAR) for (let dx = -14; dx <= 14; dx += 4) icicle(P, px + dx, GROUND - 14 - 106, 5 + Math.floor(R() * 12), 1, Z.SURFACE + 0.025);
    crystals(P, 160, GROUND - 2, 34, Z.SURFACE + 0.04);
    crystals(P, 980, GROUND - 2, 26, Z.SURFACE + 0.04);
  } else if (BIOME === 'ash') {
    // 바닥 틈에 빛나는 불 줄, 무너진 돌 더미, 불씨
    for (let i = 0; i < 14; i++) {
      let x = Math.floor(R() * W), y = GROUND + 6 + Math.floor(R() * 40);
      for (let k = 0; k < 20 + R() * 30; k++) { P.brush({ z: Z.SURFACE + 0.01, occ: 255, nx: 0, ny: 0, emis: 120, mat: { unlit: true } }).put(x, y, LAMP[k % 3 === 0 ? 4 : 3]); x += 1; y += R() < 0.3 ? (R() < 0.5 ? -1 : 1) : 0; }
    }
    for (const rx of [150, 640, 1000]) for (let i = 0; i < 10; i++) { const s = new Sprite(); const r = 3 + Math.floor(R() * 5); for (let y = -r; y <= 0; y++) for (let x = -r - 2; x <= r + 2; x++) if (Math.hypot(x * 0.8, y) <= r) s.set(x, y, STONE[3 + (x + y < 0 ? 2 : 0)], x / (r + 2), y / (r + 1)); s.commit(P, rx + Math.floor(R() * 50) - 25, GROUND - Math.floor(R() * 4), INK, Z.SURFACE + 0.04); }
    embers(P, 60, 20, GROUND - 4, Z.SURFACE + 0.05);
  } else {
    // 바닥에 흩어진 뼈와 해골, 기둥 밑 촛불
    bonePile(P, 140, GROUND - 1, 70, Z.SURFACE + 0.04);
    bonePile(P, 640, GROUND - 1, 50, Z.SURFACE + 0.04);
    bonePile(P, 1000, GROUND - 1, 80, Z.SURFACE + 0.04);
    for (const px of PILLARS_NEAR) for (const dx of [-22, -18, 19, 24]) {
      const h = 5 + ((px + dx) % 4);
      for (let y = 0; y < h; y++) P.brush({ z: Z.SURFACE + 0.04, occ: 0, nx: 0, ny: 0, emis: 0, mat: null }).put(px + dx, GROUND - 1 - y, BRONZE[8]);
      P.brush({ z: Z.SURFACE + 0.04, occ: 0, nx: 0, ny: 0, emis: 150, mat: { unlit: true } }).put(px + dx, GROUND - 1 - h, LAMP[5]);
      P.brush({ z: Z.SURFACE + 0.04, occ: 0, nx: 0, ny: 0, emis: 120, mat: { unlit: true } }).put(px + dx, GROUND - 2 - h, LAMP[4]);
    }
  }
}

const LAMPS_NEAR = [235, 565, 895, 1210];
const PILLARS_NEAR = [70, 400, 730, 1060];
const LAMP_Y = 120;
const LAMPS_FAR = [{ x: 185, y: 140 }, { x: 480, y: 140 }, { x: 775, y: 140 }];
const SCONCES = [60, 365, 655, 905];

const scene = (/** @type {any} */ app) => ({
  camera: { x: 0, y: 0 },
  enter() {
    const layers = PART === 'far'
      ? [{ name: 'sky', z: 0.8, parallax: 1, finish: true }, { name: 'wall', z: 0.6, parallax: 1, finish: true }]
      : [{ name: 'play', z: Z.SURFACE, parallax: 1, finish: true }];
    const baked = bakeScene({
      seed: 21, view: [CW, H], size: [CW, H], layers,
      stages: [{ name: PART, paint: PART === 'far' ? paintFar : paintNear }],
    });
    app.renderer.setEnvironment({
      palette: 'arena',
      sky: { top: hexToLinear(KEY), bottom: hexToLinear(KEY), gain: 1 },
      sun: { intensity: 0 },
      ambient: { near: [0.12, 0.11, 0.15], far: [0.12, 0.11, 0.15] },
      gi: { sky: [0, 0, 0], emissiveGain: 2.2 },
      lights: { dither: 0.02, wobble: 0 },
      bloom: { halo: 0, enabled: false }, grade: { dither: 0 },
    });
    app.renderer.preloadPalette('arena');
    app.setLayers(baked);
  },
  render(/** @type {any} */ r) {
    for (const k of [-W, 0, W]) {   // 감은 판: 옆 판의 등불도 이 조각을 비춘다
      if (PART === 'near') for (const x of LAMPS_NEAR) r.addLight({ x: x + k - X0, y: LAMP_Y, color: WARM, intensity: 2.4, radius: 190, kind: 'point' });
      else {
        for (const l of LAMPS_FAR) r.addLight({ x: l.x + k - X0, y: l.y + 90, color: WARM, intensity: 0.5, radius: 160, kind: 'point', soft: true });
        for (const x of SCONCES) r.addLight({ x: x + k - X0, y: 90, color: WARM, intensity: 1.6, radius: 170, kind: 'point' });
      }
    }
  },
  inspect: () => ({}),
  boxes: () => [{ name: 'all', x: 0, y: 0, w: CW, h: H }],
});

const app = await createApp({ canvas: /** @type {HTMLCanvasElement} */ (document.getElementById('view')), width: CW, height: H,
  seed: 21, scenes: { main: scene }, initial: 'main' });
app.start();
