// @ts-check
// 지역 싸움판 배경(pixelcore): 용병 의뢰판에서 고르는 바깥 지역. arena_bg.js와 같은 꼴(far 960×360 · near 1280×360, 땅 줄 y = 300,
// 좌우가 이어지고 ?x0= 부터 320칸씩 나눠 굽는다 → slice_arena.py <뿌리> <조각 폴더> <지역>).
//   ?region=morinae  모리내(성문 지키기): 해 뜰 녘 강가 마을. 먼 산 겹, 안개 낀 강, 소나무 숲, 기와 지붕 마을과 나무 망루.
//                    싸움 면은 다진 흙길, 풀, 끝을 깎은 통나무 울타리, 기둥 위 횃불.
//   ?region=gujigaha 구지가하(턴제 결투): 달밤 산꼭대기 돌 마당. 큰 달과 별, 구름 바다 위 봉우리, 돌탑과 굽은 소나무.
//                    싸움 면은 네모 돌판 마당, 돌 등롱(빛남), 금줄에 매단 종이 부적.
// 밝고 어두움은 그리지 않는다: 면 방향만 적고 엔진의 해·점광이 계산한다. 먼 것은 빛 안 받는 실루엣 판.
import { createApp, setFrame, bakeScene, Z, rampFrom, buildPalette, registerPalette, hexToLinear } from './engine/pixelcore.js';
import { Sprite, rng } from './px_sprite.js';

const Q = new URLSearchParams(globalThis.location?.search ?? '');
const PART = Q.get('part') === 'near' ? 'near' : 'far';
const REGION = Q.get('region') === 'gujigaha' ? 'gujigaha' : 'morinae';
const W = PART === 'far' ? 960 : 1280, H = 360, GROUND = 300;
const M = 24, CW = 320 + M * 2, X0 = Number(Q.get('x0') ?? 0) - M;
setFrame(CW, H);
const chunk = (/** @type {any} */ L) => ({ brush: (/** @type {any} */ o) => { const b = L.brush(o); return { put: (/** @type {number} */ x, /** @type {number} */ y, /** @type {number} */ c) => {
  const xi = Math.round(x), yi = Math.round(y);
  for (const k of [-W, 0, W]) if (xi + k >= X0 && xi + k < X0 + CW) b.put(xi + k - X0, yi, c);
} }; } });
/** 판 너비로 감기는 물결(이음매 없음): k = 판 한 바퀴에 도는 수 */
const wave = (/** @type {number} */ x, /** @type {number} */ k, ph = 0) => Math.sin(x * 2 * Math.PI * k / W + ph);

const MOR = REGION === 'morinae';
const SKY = rampFrom(MOR ? [0x1a2a4a, 0x3a5a7a, 0x8aa0a8, 0xf0c890, 0xffe8c0] : [0x02030c, 0x080c22, 0x141c40, 0x2a3466, 0x4a5a90], 12);
const HILL = rampFrom(MOR ? [0x18242e, 0x2a3c44, 0x44606a, 0x6a8a90, 0x9ab4b4] : [0x04060e, 0x0c1020, 0x182038, 0x283454, 0x404e74], 10);
const WOOD = rampFrom([0x140a04, 0x3a2412, 0x6a4424, 0x9a6a3a, 0xc89a5e], 10);
const STONE = rampFrom(MOR ? [0x141410, 0x34302a, 0x5a5448, 0x8a826e, 0xbab098] : [0x0c0c14, 0x24263a, 0x464a62, 0x70768e, 0xa8aec4], 12);
const LEAF = rampFrom(MOR ? [0x0a1408, 0x1c3416, 0x34562a, 0x5a8040, 0x96b860] : [0x04080a, 0x0c1a18, 0x1a3028, 0x2e4a3a, 0x4e6e54], 9);
const EARTH = rampFrom([0x1a1008, 0x3e2a18, 0x6a4a2c, 0x967048, 0xc0a070], 10);
const FIRE = rampFrom([0x601808, 0xe06018, 0xffb040, 0xfff0b0], 6);
const PAPER = rampFrom([0x4a3a24, 0x9a8460, 0xe0d0a8, 0xfff8e0], 6);
const RED = rampFrom([0x2a0608, 0x701418, 0xb02828, 0xe05a48], 6);
const MOON = rampFrom([0x8a90a8, 0xd0d8e8, 0xfffaf0], 5);
const INK = 0x06060a, KEY = 0xff00ff;
const WARM = hexToLinear(MOR ? 0xffa850 : 0xffc070);
registerPalette('region', buildPalette({ ramps: [SKY, HILL, WOOD, STONE, LEAF, EARTH, FIRE, PAPER, RED, MOON], colors: [INK, KEY] }));
const R = rng((PART === 'far' ? 71 : 93) + (MOR ? 0 : 500));

const flat = (/** @type {any} */ P, /** @type {number} */ z) => P.brush({ z, occ: 0, nx: 0, ny: 0, emis: 0, mat: { unlit: true } });
const lit = (/** @type {any} */ P, /** @type {number} */ z, nx = 0, ny = 0, emis = 0, occ = 0) => P.brush({ z, occ, nx, ny, emis, mat: null });

/** 산 겹: 높이 함수 h(x)로 위를 채운 실루엣 판(빛 안 받음). */
function ridge(/** @type {any} */ P, /** @type {number} */ z, /** @type {(x:number)=>number} */ h, /** @type {number} */ c, /** @type {number} */ bottom = GROUND) {
  for (let x = 0; x < W; x++) { const top = Math.round(h(x)); for (let y = top; y < bottom; y++) flat(P, z).put(x, y, c); }
}

/** 소나무 실루엣: 줄기 + 층진 가지(위로 갈수록 좁다). */
function pine(/** @type {any} */ P, /** @type {number} */ z, /** @type {number} */ x, /** @type {number} */ base, /** @type {number} */ h, /** @type {number} */ c) {
  for (let y = 0; y < h * 0.25; y++) flat(P, z).put(x, base - y, c);
  const tiers = 4;
  for (let t = 0; t < tiers; t++) {
    const y0 = base - h * 0.2 - t * h * 0.2, w = h * 0.32 * (1 - t / tiers) + 2;
    for (let dy = 0; dy < h * 0.24; dy++) { const ww = Math.round(w * (dy / (h * 0.24))); for (let dx = -ww; dx <= ww; dx++) flat(P, z).put(x + dx, y0 - h * 0.24 + dy, c); }
  }
}

/** 기와 지붕 집(실루엣): 처마가 위로 휜 지붕 + 벽(창 불빛 하나). */
function house(/** @type {any} */ P, /** @type {number} */ z, /** @type {number} */ x, /** @type {number} */ base, /** @type {number} */ w, /** @type {number} */ c, /** @type {number} */ glow) {
  const wh = Math.round(w * 0.45), rh = Math.round(w * 0.35);
  for (let y = base - wh; y < base; y++) for (let dx = 0; dx < w; dx++) flat(P, z).put(x + dx, y, c);
  for (let dy = 0; dy < rh; dy++) {
    const t = dy / rh, half = w * 0.5 + 6 - t * (w * 0.32), curl = Math.round((1 - t) * (1 - t) * 3);
    for (let dx = -half; dx <= half; dx++) flat(P, z).put(x + w / 2 + dx, base - wh - rh + dy - (Math.abs(dx) > half - 3 ? curl : 0), c);
  }
  if (glow >= 0) for (let y = 0; y < 4; y++) for (let dx = 0; dx < 4; dx++) P.brush({ z: z - 0.001, occ: 0, nx: 0, ny: 0, emis: 120, mat: { unlit: true } }).put(x + Math.round(w * 0.4) + dx, base - wh + 5 + y, FIRE[3]);
}

/** 굽은 소나무(가까이, 빛 받음): 휜 줄기, 가지 끝에 넓은 잎 덩이. */
function bentPine(/** @type {any} */ P, /** @type {number} */ z, /** @type {number} */ x, /** @type {number} */ base, /** @type {number} */ h, /** @type {number} */ lean) {
  let cx = x, cy = base;
  for (let i = 0; i < h; i++) {
    const t = i / h; cx = x + lean * t * t * h * 0.6; cy = base - i;
    const r = 4 - t * 2;
    for (let dx = -r; dx <= r; dx++) lit(P, z, dx / (r + 1) * 0.8, 0).put(cx + dx, cy, WOOD[(dx < 0 ? 4 : 3) + (i % 7 === 0 ? -1 : 0)]);
  }
  const clumps = [[0, 0, 22, 9], [-18 * Math.sign(lean || 1), 16, 16, 7], [14 * Math.sign(lean || 1), 26, 18, 7]];
  for (const [ox, oy, rx, ry] of clumps) {
    const kx = cx + ox, ky = cy + oy;
    if (oy > 0) for (let t = 0; t < 1; t += 0.05) lit(P, z, 0, 0).put(cx + ox * t, cy + oy * t, WOOD[3]);
    for (let y = -ry; y <= ry * 0.5; y++) for (let dx = -rx; dx <= rx; dx++) {
      const d = (dx / rx) ** 2 + (y / ry) ** 2;
      if (d > 1 || R() < 0.08) continue;
      lit(P, z - 0.001, dx / rx * 0.6, y < 0 ? -0.7 : 0.3).put(kx + dx, ky + y, LEAF[y < -ry * 0.3 ? 6 : 4 + ((dx + y) & 1)]);
    }
  }
}

// ---------------- 모리내 ----------------
function morinaeFar(/** @type {any} */ ctx) {
  const S = chunk(ctx.layers.sky), P = chunk(ctx.layers.wall);
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const t = y / GROUND;
    flat(S, 0.98).put(x, y, SKY[Math.min(11, Math.floor(1 + t * 12))]);
  }
  // 떠오르는 해(산 뒤), 엷은 구름 띠
  for (let y = -26; y <= 26; y++) for (let x = -26; x <= 26; x++) if (Math.hypot(x, y) <= 26) flat(S, 0.97).put(640 + x, 128 + y, Math.hypot(x, y) < 20 ? SKY[11] : SKY[10]);
  for (let i = 0; i < 9; i++) { const cx = Math.floor(R() * W), cy = 40 + Math.floor(R() * 120), w = 60 + R() * 120; for (let dx = 0; dx < w; dx++) for (let k = 0; k < 2 + (dx % 9 === 0 ? 1 : 0); k++) flat(S, 0.965).put(cx + dx, cy + k, SKY[7 + (k === 0 ? 1 : 0)]); }
  // 산 세 겹
  ridge(S, 0.95, (x) => 150 + 40 * wave(x, 2, 1) + 22 * wave(x, 5, 2), HILL[6]);
  ridge(S, 0.93, (x) => 185 + 32 * wave(x, 3, 4) + 14 * wave(x, 7), HILL[4]);
  ridge(P, 0.9, (x) => 215 + 20 * wave(x, 4, 2) + 8 * wave(x, 11, 1), HILL[2]);
  // 소나무 숲(먼 산 앞)
  for (let x = 0; x < W; x += 6 + Math.floor(R() * 8)) pine(P, 0.89, x, 238 + Math.floor(wave(x, 4, 2) * 6), 26 + Math.floor(R() * 24), HILL[1]);
  // 마을: 기와 지붕 집들, 나무 망루
  for (const [x, w] of [[80, 46], [140, 34], [380, 52], [445, 36], [700, 44], [760, 30]]) house(P, 0.88, x, 262, w, HILL[0], R() < 0.8 ? 1 : -1);
  for (const tx of [250, 590]) {
    for (let y = 175; y < 262; y++) for (const dx of [-10, 10]) flat(P, 0.875).put(tx + dx + Math.round((y - 175) * dx * 0.004), y, WOOD[1]);
    for (let y = 175; y < 262; y += 16) for (let dx = -10; dx <= 10; dx++) flat(P, 0.875).put(tx + dx, y + Math.round(dx * 0.6), WOOD[1]);
    for (let dy = 0; dy < 14; dy++) for (let dx = -16 + dy; dx <= 16 - dy; dx++) flat(P, 0.874).put(tx + dx, 160 + dy - 14 + dy, HILL[0]);
    for (let y = 0; y < 12; y++) for (let dx = -12; dx <= 12; dx++) flat(P, 0.875).put(tx + dx, 162 + y, WOOD[1]);
    for (let y = 0; y < 3; y++) for (let dx = -2; dx <= 2; dx++) P.brush({ z: 0.873, occ: 0, nx: 0, ny: 0, emis: 140, mat: { unlit: true } }).put(tx + dx, 166 + y, FIRE[3]);
  }
  // 강: 안개 낀 물(가로 빛 줄), 둑
  for (let y = 262; y < GROUND; y++) for (let x = 0; x < W; x++) {
    const shine = (y % 5 === 0 && wave(x, 13, y) > 0.55) || (Math.abs(x - 640) < 22 - (y - 262) * 0.3 && y % 3 === 0);
    flat(P, 0.86).put(x, y, shine ? SKY[9] : y < 266 ? HILL[3] : SKY[4 + ((y >> 2) & 1)]);
  }
  // 물안개
  for (let i = 0; i < 26; i++) { const cx = Math.floor(R() * W), cy = 250 + Math.floor(R() * 40), w = 30 + R() * 60; for (let dx = 0; dx < w; dx += 1) if ((dx + cy) % 2 === 0) flat(P, 0.855).put(cx + dx, cy, SKY[8]); }
}

function morinaeNear(/** @type {any} */ ctx) {
  const P = chunk(ctx.layers.play);
  // 다진 흙길: 윗면 풀 줄, 아래로 흙(돌 박힘)
  for (let y = GROUND; y < H; y++) for (let x = 0; x < W; x++) {
    const top = y - GROUND;
    const rut = top > 10 && top < 14 && wave(x, 40) > 0;
    const pebble = R() < 0.025;
    lit(P, Z.SURFACE, 0, top < 3 ? -0.9 : 0.1, 0, 255).put(x, y, top < 2 ? LEAF[5 + (x % 3 === 0 ? 1 : 0)] : top < 4 ? LEAF[3] : pebble ? STONE[6] : rut ? EARTH[3] : EARTH[5 + ((x * 7 + y * 3) % 5 === 0 ? -1 : 0) + (top > 30 ? -1 : 0)]);
  }
  // 풀포기
  for (let x = 0; x < W; x += 3 + Math.floor(R() * 6)) { const h = 3 + Math.floor(R() * 6); for (let i = 0; i < h; i++) lit(P, Z.SURFACE + 0.01, (i % 2 ? 0.4 : -0.4), -0.3).put(x + Math.round(Math.sin(i * 0.7) * 1.2), GROUND - i, LEAF[4 + (i > h - 3 ? 2 : 0)]); }
  // 끝을 깎은 통나무 울타리(뒤쪽, 땅에서 위로): 구간마다 몇 개씩
  for (const [x0, n] of [[160, 7], [480, 5], [760, 8], [1090, 6]]) {
    for (let k = 0; k < n; k++) {
      const x = x0 + k * 13, h = 40 + ((k * 37) % 5) * 5;
      for (let y = 0; y < h; y++) {
        const hw = y > h - 8 ? Math.max(0, Math.round(5 * (h - y) / 8)) : 5;
        for (let dx = -hw; dx <= hw; dx++) lit(P, Z.SURFACE + 0.02, dx / 6, y > h - 8 ? -0.5 : 0).put(x + dx, GROUND - 1 - y, WOOD[(dx === -hw || dx === hw) ? 1 : 3 + (y % 11 === 0 ? -1 : 0) + (dx > 1 ? 1 : 0)]);
      }
    }
    // 가로 묶음 끈
    for (const yy of [14, 32]) for (let x = x0 - 6; x < x0 + (n - 1) * 13 + 6; x++) lit(P, Z.SURFACE + 0.021, 0, -0.3).put(x, GROUND - yy + Math.round(Math.sin(x * 0.4)), EARTH[7]);
  }
  // 횃불 기둥(빛남)
  for (const tx of TORCHES) {
    for (let y = 0; y < 110; y++) for (let dx = -2; dx <= 2; dx++) lit(P, Z.SURFACE + 0.03, dx / 3, 0).put(tx + dx, GROUND - 1 - y, WOOD[dx < 0 ? 5 : 3]);
    for (let y = 0; y < 6; y++) for (let dx = -4; dx <= 4; dx++) lit(P, Z.SURFACE + 0.031, dx / 5, -0.3).put(tx + dx, GROUND - 110 - y, STONE[5]);
    const s = new Sprite();
    for (let y = 0; y < 14; y++) { const hw = y < 4 ? 1 : y < 9 ? 3 : 4; for (let dx = -hw; dx <= hw; dx++) s.set(tx + dx + (y < 5 ? Math.round(Math.sin(y)) : 0), GROUND - 130 + y, FIRE[y < 5 ? 4 : Math.abs(dx) < 2 ? 3 : 2], 0, 0, 150); }
    s.commit(P, 0, 0, INK, Z.SURFACE + 0.032);
  }
  // 강가 바위와 덤불
  for (const bx of [60, 380, 690, 980, 1230]) {
    const s = new Sprite(); const r = 8 + Math.floor(R() * 7);
    for (let y = -r; y <= 0; y++) for (let x = -r - 4; x <= r + 4; x++) if (Math.hypot(x * 0.8, y) <= r) s.set(x, y, STONE[5 + (y < -r * 0.5 ? 2 : 0)], x / (r + 4), y / (r + 1));
    for (let i = 0; i < 18; i++) { const a = R() * Math.PI, d = R() * r; s.set(Math.round(Math.cos(a) * d * 1.3) + r + 2, -Math.round(Math.sin(a) * d * 0.8), LEAF[3 + Math.floor(R() * 3)], 0.2, -0.6); }
    s.commit(P, bx, GROUND - 1, INK, Z.SURFACE + 0.04);
  }
}

// ---------------- 구지가하 ----------------
function gujigahaFar(/** @type {any} */ ctx) {
  const S = chunk(ctx.layers.sky), P = chunk(ctx.layers.wall);
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const t = y / GROUND;
    flat(S, 0.98).put(x, y, SKY[Math.min(11, Math.floor(t * 9))]);
  }
  // 별
  for (let i = 0; i < 160; i++) { const x = Math.floor(R() * W), y = Math.floor(R() * 200), big = R() < 0.15; flat(S, 0.975).put(x, y, MOON[big ? 4 : 2 + Math.floor(R() * 2)]); if (big) { flat(S, 0.975).put(x + 1, y, MOON[2]); flat(S, 0.975).put(x, y + 1, MOON[2]); } }
  // 큰 달(무늬 조금) + 달무리
  for (let y = -60; y <= 60; y++) for (let x = -60; x <= 60; x++) {
    const d = Math.hypot(x, y);
    if (d <= 44) flat(S, 0.97).put(300 + x, 96 + y, (Math.hypot(x + 12, y - 8) < 9 || Math.hypot(x - 14, y + 14) < 6 || Math.hypot(x - 6, y - 20) < 5) ? MOON[2] : d > 40 ? MOON[3] : MOON[4]);
  }
  // 봉우리 겹(뾰족)
  const peak = (/** @type {number} */ x, /** @type {number} */ k, /** @type {number} */ ph) => Math.abs(wave(x, k, ph));
  ridge(S, 0.95, (x) => 120 + 110 * (1 - peak(x, 3, 0.4)) * 0.7 + 12 * wave(x, 11), HILL[4]);
  ridge(S, 0.93, (x) => 160 + 100 * (1 - peak(x, 4, 1.7)) * 0.65 + 10 * wave(x, 13, 2), HILL[3]);
  // 구름 바다(봉우리 아래)
  for (let y = 222; y < GROUND; y++) for (let x = 0; x < W; x++) {
    const edge = 222 + 8 * wave(x, 9, 1) + 5 * wave(x, 23);
    if (y < edge) continue;
    flat(P, 0.91).put(x, y, y < edge + 2 ? MOON[2] : (y + (x >> 3)) % 9 === 0 ? MOON[0] : SKY[9 + ((y >> 3) & 1)]);
  }
  ridge(P, 0.9, (x) => 200 + 90 * (1 - peak(x, 2, 2.6)) * 0.8 + 6 * wave(x, 17), HILL[1], 236);
  // 돌탑(실루엣, 층마다 처마)
  for (const [tx, n] of [[720, 7], [140, 5]]) {
    let y = 236;
    for (let k = 0; k < n; k++) {
      const w = 22 - k * 2.4, hh = 10;
      for (let dy = 0; dy < hh; dy++) for (let dx = -w * 0.55; dx <= w * 0.55; dx++) flat(P, 0.889).put(tx + dx, y - dy, HILL[0]);
      for (let dx = -w; dx <= w; dx++) for (let dy = 0; dy < 3; dy++) flat(P, 0.889).put(tx + dx, y - hh - dy + (Math.abs(dx) > w - 4 ? -1 : 0), HILL[0]);
      y -= hh + 3;
    }
    for (let dy = 0; dy < 14; dy++) flat(P, 0.889).put(tx, y - dy, HILL[0]);
  }
  // 굽은 소나무 실루엣(봉우리 위)
  for (const [x, b, h] of [[420, 214, 40], [880, 222, 32], [40, 226, 28]]) {
    for (let i = 0; i < h; i++) for (let dx = -1; dx <= 1; dx++) flat(P, 0.888).put(x + dx + Math.round((i / h) ** 2 * 18), b - i, HILL[0]);
    for (const [ox, oy, rx] of [[18, -h, 18], [4, -h * 0.6, 12], [26, -h * 0.75, 10]]) for (let y = -4; y <= 2; y++) for (let dx = -rx; dx <= rx; dx++) if ((dx / rx) ** 2 + (y / 4.5) ** 2 <= 1) flat(P, 0.888).put(x + ox + dx, b + oy + y, HILL[0]);
  }
}

function gujigahaNear(/** @type {any} */ ctx) {
  const P = chunk(ctx.layers.play);
  // 네모 돌판 마당(윗면 위로, 앞면 앞으로), 이끼 낀 틈
  for (let y = GROUND; y < H; y++) for (let x = 0; x < W; x++) {
    const top = y < GROUND + 5;
    const row = Math.floor((y - GROUND - 5) / 14), fx = (x + (row % 2) * 24) % 48, fy = (y - GROUND - 5) % 14;
    const seam = !top && (fx === 0 || fy === 0);
    const moss = seam && R() < 0.35;
    const tone = top ? 8 : 5 + (((Math.floor((x + (row % 2) * 24) / 48) + row) * 37) % 3) - 1;
    lit(P, Z.SURFACE, 0, top ? -0.9 : 0.15, 0, 255).put(x, y, moss ? LEAF[3] : STONE[seam ? 2 : tone]);
  }
  for (let x = 0; x < W; x++) lit(P, Z.SURFACE, 0, -1, 0, 255).put(x, GROUND, STONE[10]);
  // 금줄(새끼줄)과 종이 부적: 등롱 사이에 처진 줄
  for (let i = 0; i < LANTERNS.length; i++) {
    const a = LANTERNS[i], b = (i + 1 < LANTERNS.length ? LANTERNS[i + 1] : LANTERNS[0] + W);
    for (let x = a; x <= b; x++) {
      const t = (x - a) / (b - a), y = GROUND - 64 + Math.round(Math.sin(t * Math.PI) * 26);
      lit(P, Z.SURFACE + 0.02, 0, -0.4).put(x, y, (x % 3 === 0) ? WOOD[6] : WOOD[8]);
      if ((x - a) % 34 === 17) for (let dy = 1; dy < 14; dy++) for (let dx = -2; dx <= 2; dx++) lit(P, Z.SURFACE + 0.021, dx * 0.15, 0).put(x + dx, y + dy + (dx === 2 && dy > 10 ? -2 : 0), (dx === 0 && dy > 3 && dy < 11) ? RED[3] : PAPER[4]);
    }
  }
  // 돌 등롱: 받침 기둥, 불집(빛남), 지붕돌
  for (const lx of LANTERNS) {
    const s = new Sprite();
    const st = (/** @type {number} */ x0, /** @type {number} */ x1, /** @type {number} */ y0, /** @type {number} */ y1, ny = 0) => { for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) s.set(x, y, STONE[7 + (x < (x0 + x1) / 2 ? -1 : 1)], (x - (x0 + x1) / 2) / ((x1 - x0) / 2 + 1) * 0.7, ny); };
    st(-12, 12, -6, 0, -0.2);
    st(-5, 5, -40, -7);
    st(-10, 10, -46, -41, -0.5);
    for (let y = -62; y <= -47; y++) for (let x = -9; x <= 9; x++) {
      const frame = Math.abs(x) >= 8 || y === -62 || y === -47 || x === 0;
      s.set(x, y, frame ? STONE[6] : FIRE[Math.abs(x) < 4 ? 3 : 2], frame ? x / 10 : 0, 0, frame ? 0 : 140);
    }
    for (let dy = 0; dy < 10; dy++) { const hw = 16 - dy * 1.4; for (let x = -hw; x <= hw; x++) s.set(Math.round(x), -63 - dy + (Math.abs(x) > hw - 3 && dy < 2 ? -1 : 0), STONE[8 - (dy > 6 ? 1 : 0)], x / (hw + 1) * 0.5, -0.6); }
    s.set(0, -74, STONE[9], 0, -0.8);
    s.commit(P, lx, GROUND - 1, INK, Z.SURFACE + 0.03);
  }
  // 굽은 소나무 둘(가장자리 쪽)
  bentPine(P, Z.SURFACE + 0.025, 330, GROUND - 1, 120, 0.6);
  bentPine(P, Z.SURFACE + 0.025, 1000, GROUND - 1, 100, -0.5);
  // 떨어진 솔잎
  for (let i = 0; i < 80; i++) lit(P, Z.SURFACE + 0.01, 0, -0.6).put(Math.floor(R() * W), GROUND + 1 + Math.floor(R() * 4), LEAF[4 + Math.floor(R() * 3)]);
}

const TORCHES = [100, 420, 740, 1060];
const LANTERNS = [140, 560, 760, 1180];

const scene = (/** @type {any} */ app) => ({
  camera: { x: 0, y: 0 },
  enter() {
    const layers = PART === 'far'
      ? [{ name: 'sky', z: 0.8, parallax: 1, finish: true }, { name: 'wall', z: 0.6, parallax: 1, finish: true }]
      : [{ name: 'play', z: Z.SURFACE, parallax: 1, finish: true }];
    const paint = PART === 'far' ? (MOR ? morinaeFar : gujigahaFar) : (MOR ? morinaeNear : gujigahaNear);
    const baked = bakeScene({ seed: 33, view: [CW, H], size: [CW, H], layers, stages: [{ name: PART, paint }] });
    app.renderer.setEnvironment({
      palette: 'region',
      sky: { top: hexToLinear(KEY), bottom: hexToLinear(KEY), gain: 1 },
      // 모리내: 해 뜰 녘 낮은 해(오른쪽 뒤에서) / 구지가하: 달빛(약하고 푸름)
      sun: MOR ? { dir: [-0.6, 0.8], intensity: 1.0, wrap: 0.25, face: 0.45, color: [1.0, 0.82, 0.62] }
        : { dir: [0.5, 0.86], intensity: 0.55, wrap: 0.3, face: 0.4, color: [0.62, 0.72, 1.0] },
      ambient: MOR ? { near: [0.2, 0.2, 0.24], far: [0.2, 0.2, 0.24] } : { near: [0.09, 0.1, 0.16], far: [0.09, 0.1, 0.16] },
      gi: { sky: [0, 0, 0], emissiveGain: 2.2 },
      lights: { dither: 0.02, wobble: 0 },
      bloom: { halo: 0, enabled: false }, grade: { dither: 0 },
    });
    app.renderer.preloadPalette('region');
    app.setLayers(baked);
  },
  render(/** @type {any} */ r) {
    if (PART !== 'near') return;
    for (const k of [-W, 0, W]) {
      if (MOR) for (const x of TORCHES) r.addLight({ x: x + k - X0, y: GROUND - 124, color: WARM, intensity: 1.3, radius: 150, kind: 'point' });
      else for (const x of LANTERNS) r.addLight({ x: x + k - X0, y: GROUND - 56, color: WARM, intensity: 2.2, radius: 160, kind: 'point' });
    }
  },
  inspect: () => ({}),
  boxes: () => [{ name: 'all', x: 0, y: 0, w: CW, h: H }],
});

const app = await createApp({ canvas: /** @type {HTMLCanvasElement} */ (document.getElementById('view')), width: CW, height: H,
  seed: 33, scenes: { main: scene }, initial: 'main' });
app.start();
