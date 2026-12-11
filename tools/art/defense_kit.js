// @ts-check
// 성문 지키기 그림(pixelcore). 바탕은 열쇠색(→ 투명), 오른쪽(적이 오는 쪽)을 본다.
//   ?part=towers  384×288: 세울 것 6가지(포탑·대포·서리탑·지뢰·벽·토템) × 3단. 칸 64×96, 발밑 (32, 94). 줄 = 단(1~3).
//   ?part=gate    320×136: 성문 3가지(멀쩡·금 감·부서짐), 칸 96×136, 발밑 (48, 134) + 탄 3가지(불 구슬·쇠 포탄·서리 조각) 16×16 (x 288, y 0/16/32).
// 밝고 어두움은 그리지 않는다(면 방향만 적고 엔진의 해가 계산한다). 빛나는 곳은 emis로.
// 자르기: python3 tools/art/slice_defense.py <towers.png> <gate.png> <저장소 뿌리>
import { createApp, setFrame, bakeScene, Z, rampFrom, buildPalette, registerPalette, hexToLinear } from './engine/pixelcore.js';
import { Sprite, rng } from './px_sprite.js';

const Q = new URLSearchParams(globalThis.location?.search ?? '');
const PART = Q.get('part') === 'gate' ? 'gate' : 'towers';
const W = PART === 'towers' ? 384 : 320, H = PART === 'towers' ? 288 : 136;
setFrame(W, H);

const STONE = rampFrom([0x0c0b12, 0x26242f, 0x45424f, 0x6c6876, 0x9c98a4, 0xc8c4cc], 12);
const MOSS = rampFrom([0x0c1408, 0x223a16, 0x40662a, 0x7aa050], 7);
const IRON = rampFrom([0x0a0b10, 0x22252e, 0x444a58, 0x767e90, 0xb4bccc], 10);
const BRONZE = rampFrom([0x140a04, 0x4a2c10, 0x8e5a22, 0xd09848, 0xffe0a0], 10);
const GOLD = rampFrom([0x2a1806, 0x8a6018, 0xe0b040, 0xfff0a0], 8);
const WOOD = rampFrom([0x120804, 0x3a2010, 0x6a4020, 0xa06a38, 0xd8a868], 10);
const EMBER = rampFrom([0x5a1404, 0xe05010, 0xffb040, 0xfff0a0], 7);
const ICE = rampFrom([0x0a1a34, 0x245a90, 0x5aa8e0, 0xb0e4ff, 0xf0fcff], 9);
const LEAF = rampFrom([0x081a0c, 0x1e5a2a, 0x40a04a, 0x9ae07a, 0xe8ffc0], 8);
const RED = rampFrom([0x2a0408, 0x8a1020, 0xe04040, 0xffa0a0], 7);
const CLOTH = rampFrom([0x1a0408, 0x5a0c18, 0xa01e2a, 0xe04a40], 7);
const DIRT = rampFrom([0x140c08, 0x3a281a, 0x6a4c32, 0x9a7a54], 7);
const INK = 0x07060a, KEY = 0xff00ff;
registerPalette('def', buildPalette({ ramps: [STONE, MOSS, IRON, BRONZE, GOLD, WOOD, EMBER, ICE, LEAF, RED, CLOTH, DIRT], colors: [INK, KEY] }));

const mid = (/** @type {number[]} */ r, k = 0.55) => r[Math.round((r.length - 1) * k)];
const FOOT = 94;

/** 상자 면: 왼쪽·오른쪽 가장자리는 옆을, 위 가장자리는 위를 본다(둥근 모서리 느낌) */
function slab(/** @type {Sprite} */ s, /** @type {number} */ x0, /** @type {number} */ y0, /** @type {number} */ w, /** @type {number} */ h, /** @type {(x:number,y:number)=>number} */ col, k = 0.7) {
  for (let y = y0; y < y0 + h; y++) for (let x = x0; x < x0 + w; x++) {
    const u = (x - x0 + 0.5) / w * 2 - 1, v = (y - y0 + 0.5) / h;
    const nx = Math.abs(u) > 0.7 ? Math.sign(u) * k * (Math.abs(u) - 0.7) / 0.3 : u * 0.15;
    const ny = y - y0 < 2 ? -k : 0.05 * v;
    s.set(x, y, col(x, y), nx, ny);
  }
}

/** 돌 쌓기: 줄마다 어긋난 벽돌, 줄눈은 어둡게, 몇 개는 이끼 */
function bricks(/** @type {number} */ seed, bw = 8, bh = 5, ramp = STONE, moss = 0.08) {
  const R = rng(seed);
  const tone = new Map();
  return (/** @type {number} */ x, /** @type {number} */ y) => {
    const row = Math.floor(y / bh), off = (row % 2) * (bw >> 1), col = Math.floor((x + off) / bw);
    if (y % bh === 0 || (x + off) % bw === 0) return ramp[2];
    const key = `${row},${col}`;
    if (!tone.has(key)) tone.set(key, R());
    const t = tone.get(key) ?? 0;
    if (t < moss) return MOSS[3];
    return ramp[4 + Math.floor(t * 4)];
  };
}

/** 받침돌: 바닥 너비 w, 높이 h, 위가 조금 좁다 */
function plinth(/** @type {Sprite} */ s, /** @type {number} */ w, /** @type {number} */ h, seed = 1) {
  const c = bricks(seed, 7, 4);
  for (let y = FOOT - h; y <= FOOT; y++) {
    const t = (FOOT - y) / h, half = Math.round(w / 2 - t * 3);
    for (let x = 32 - half; x <= 32 + half; x++) {
      const u = (x - 32) / half;
      s.set(x, y, y === FOOT - h ? STONE[9] : c(x, y), u * 0.6, y === FOOT - h ? -0.8 : 0.1);
    }
  }
}

// ---------- 포탑: 돌 받침 + 도는 몸통 + 포신(3단은 쌍포신·금 테·깃발) ----------
function turret(/** @type {number} */ lv) {
  const s = new Sprite();
  plinth(s, 30 + lv * 4, 14, 3 + lv);
  const body = lv === 1 ? BRONZE : IRON;
  const cy = FOOT - 14 - 9 - lv;
  // 회전대
  for (let x = 32 - 12 - lv; x <= 32 + 12 + lv; x++) s.set(x, FOOT - 14, mid(IRON, 0.4), 0, -0.6);
  s.blob(32, cy, 11 + lv, 9 + lv, mid(body, 0.55));
  if (lv >= 2) for (let a = 0; a < 6; a++) s.set(32 + Math.cos(a * 1.05) * (8 + lv), cy + Math.sin(a * 1.05) * (6 + lv), mid(IRON, 0.85), Math.cos(a * 1.05) * 0.6, Math.sin(a * 1.05) * 0.6);
  if (lv === 3) for (let x = 20; x <= 44; x++) s.set(x, cy + 4, mid(GOLD, 0.6), 0, 0.3);
  // 포신
  const barrels = lv === 3 ? [-4, 4] : [0];
  for (const dy of barrels) {
    const len = 18 + lv * 3;
    s.capsule(36, cy - 2 + dy, 36 + len, cy - 5 + dy, lv === 1 ? 3 : 3.5, mid(lv === 1 ? BRONZE : IRON, 0.5));
    s.capsule(36 + len - 2, cy - 5 + dy, 36 + len + 1, cy - 5.5 + dy, 4.2, mid(lv === 3 ? GOLD : IRON, 0.65));
    s.set(36 + len + 2, cy - 5.5 + dy, EMBER[4], 0, 0, 110);
    s.set(36 + len + 2, cy - 4.5 + dy, EMBER[3], 0, 0, 80);
  }
  // 조준창과 불씨
  s.blob(28, cy - 3, 3, 2.5, IRON[1]);
  s.set(29, cy - 3, EMBER[4], 0, 0, 130);
  if (lv === 3) {
    s.capsule(22, cy - 6, 22, cy - 30, 0.8, mid(WOOD, 0.5));
    for (let y = 0; y < 8; y++) for (let x = 0; x < 10 - (y % 2); x++) s.set(21 - x, cy - 29 + y, mid(CLOTH, 0.6 - x * 0.02), -0.1, 0.1);
  }
  return s;
}

// ---------- 대포: 나무 수레 + 바퀴 + 위로 든 쇠 포신, 옆에 포탄 더미 ----------
function wheel(/** @type {Sprite} */ s, /** @type {number} */ cx, /** @type {number} */ cy, /** @type {number} */ r, back = false) {
  const R0 = back ? 0.3 : 0.55;
  for (let y = -r; y <= r; y++) for (let x = -r; x <= r; x++) {
    const d = Math.hypot(x, y);
    if (d <= r && d >= r - 2) s.set(cx + x, cy + y, mid(WOOD, R0 + 0.1), x / r * 0.7, y / r * 0.7);
  }
  for (let k = 0; k < 6; k++) {
    const a = k * Math.PI / 3 + 0.3;
    s.capsule(cx, cy, cx + Math.cos(a) * (r - 2), cy + Math.sin(a) * (r - 2), 0.6, mid(WOOD, R0));
  }
  s.blob(cx, cy, 2, 2, mid(IRON, 0.7));
}

function cannon(/** @type {number} */ lv) {
  const s = new Sprite();
  const r = 8 + lv;
  wheel(s, 24, FOOT - r, r, true);
  // 수레
  for (let x = 14; x <= 46; x++) for (let y = FOOT - r - 4; y <= FOOT - r + 3; y++) s.set(x, y - Math.round((x - 14) * 0.18), mid(WOOD, 0.5 + ((y + x) % 7 === 0 ? -0.15 : 0)), 0, y === FOOT - r - 4 ? -0.6 : 0.2);
  // 포신(위로 든다)
  const bar = lv === 3 ? BRONZE : IRON;
  const bx0 = 18, by0 = FOOT - r - 10, len = 30 + lv * 4, rr = 5 + lv * 0.8;
  const ang = -0.42;
  const ex = bx0 + Math.cos(ang) * len, ey = by0 + Math.sin(ang) * len;
  for (let t = 0; t <= 1; t += 0.02) s.capsule(bx0 + (ex - bx0) * t, by0 + (ey - by0) * t, bx0 + (ex - bx0) * t, by0 + (ey - by0) * t, rr * (1 - t * 0.25), mid(bar, 0.45));
  s.blob(bx0 - 2, by0 + 1, rr + 1, rr + 1, mid(bar, 0.35));
  for (const t of lv >= 2 ? [0.3, 0.62, 0.97] : [0.4, 0.97]) {
    const x = bx0 + (ex - bx0) * t, y = by0 + (ey - by0) * t;
    s.capsule(x - 1, y - rr * 0.95, x + 1, y + rr * 0.95, 1.2, mid(lv === 3 ? GOLD : IRON, 0.75));
  }
  s.blob(ex + 1, ey, 2.4, 2.4, INK);
  wheel(s, 40, FOOT - r, r);
  // 포탄 더미
  if (lv >= 2) {
    const balls = lv === 3 ? [[6, 0], [12, 0], [9, -5]] : [[8, 0], [13, 0]];
    for (const [x, y] of balls) s.blob(x, FOOT - 3 + y, 3, 3, mid(IRON, 0.35));
  }
  return s;
}

// ---------- 서리탑: 좁아지는 돌 탑, 창마다 푸른 빛, 꼭대기 얼음 수정 ----------
function frost(/** @type {number} */ lv) {
  const s = new Sprite();
  const h = 40 + lv * 8, wb = 20 + lv * 2;
  const c = bricks(30 + lv, 6, 4, STONE, 0.04);
  for (let y = FOOT - h; y <= FOOT; y++) {
    const t = (FOOT - y) / h, half = Math.round(wb / 2 - t * 4);
    for (let x = 32 - half; x <= 32 + half; x++) s.set(x, y, c(x, y), (x - 32) / half * 0.65, 0.05);
  }
  // 띠와 창
  for (let k = 1; k <= lv + 1; k++) {
    const y = FOOT - Math.round(h * k / (lv + 2));
    const half = Math.round(wb / 2 - (FOOT - y) / h * 4) + 1;
    for (let x = 32 - half; x <= 32 + half; x++) s.set(x, y, mid(ICE, 0.35), (x - 32) / half * 0.6, -0.5);
    for (let yy = 3; yy <= 6; yy++) { s.set(31, y + yy, ICE[6], 0, 0, 70); s.set(32, y + yy, ICE[5], 0, 0, 60); }
  }
  // 꼭대기 받침과 수정
  const top = FOOT - h;
  for (let x = 32 - 8; x <= 32 + 8; x++) for (let y = top - 3; y <= top; y++) s.set(x, y, mid(STONE, 0.75), (x - 32) / 8 * 0.6, -0.6);
  for (let x = 24; x <= 40; x += 4) s.set(x, top - 4, mid(STONE, 0.75), 0, -0.7);
  const ch = 10 + lv * 2, cw = 5 + lv;
  for (let y = 0; y <= ch; y++) {
    const half = Math.round(cw * (y < ch * 0.4 ? y / (ch * 0.4) : (ch - y) / (ch * 0.6)));
    for (let x = -half; x <= half; x++) s.set(32 + x, top - 6 - ch + y, x < 0 ? ICE[7] : ICE[5], x / (half + 1) * 0.8, -0.2, 50 + (x === 0 ? 40 : 0));
  }
  if (lv === 3) for (const [dx, dy] of [[-12, -14], [12, -10]]) for (let y = -3; y <= 3; y++) for (let x = -1; x <= 1; x++) if (Math.abs(x) + Math.abs(y) <= 3) s.set(32 + dx + x, top + dy + y - 6, ICE[6], x * 0.5, 0, 60);
  return s;
}

// ---------- 지뢰: 흙 둔덕에 반쯤 묻힌 쇠 뚜껑, 가시, 붉은 불빛 ----------
function mine(/** @type {number} */ lv) {
  const s = new Sprite();
  const rw = 10 + lv * 2;
  for (let y = FOOT - 3; y <= FOOT; y++) for (let x = 32 - rw - 4; x <= 32 + rw + 4; x++) if (Math.abs(x - 32) <= rw + 4 - (FOOT - y)) s.set(x, y, mid(DIRT, 0.4 + ((x * 7 + y) % 5) * 0.06), 0, -0.4);
  const cy = FOOT - 3;
  for (let y = -6 - lv; y <= 0; y++) for (let x = -rw; x <= rw; x++) {
    const d = (x / rw) ** 2 + (y / (6 + lv)) ** 2;
    if (d <= 1) s.set(32 + x, cy + y, mid(IRON, 0.45 + (Math.abs(x) % 4 === 0 ? -0.1 : 0)), x / rw * 0.8, y / (6 + lv) * 0.8);
  }
  for (let k = -2; k <= 2; k++) {
    const x = 32 + k * (rw / 2.4), y = cy - (6 + lv) * Math.sqrt(Math.max(0, 1 - ((x - 32) / rw) ** 2));
    s.capsule(x, y, x + k * 1.2, y - 4 - lv, 0.6, mid(IRON, 0.8));
  }
  s.blob(32, cy - 6 - lv, 2, 1.5, RED[2]);
  s.set(32, cy - 7 - lv, RED[5], 0, 0, 150);
  s.set(31, cy - 7 - lv, RED[4], 0, 0, 110);
  return s;
}

// ---------- 벽: 돌 쌓은 벽, 앞(오른쪽)에 깎은 말뚝, 2단 쇠 띠, 3단 성가퀴·깃발 ----------
function wall(/** @type {number} */ lv) {
  const s = new Sprite();
  const h = 30 + lv * 10, w = 30 + lv * 2;
  const c = bricks(50 + lv, 9, 6, STONE, 0.1);
  slab(s, 32 - w / 2, FOOT - h, w, h + 1, c);
  if (lv >= 2) for (const yy of [FOOT - h + 8, FOOT - 10]) for (let x = 32 - w / 2; x < 32 + w / 2; x++) { s.set(x, yy, mid(IRON, 0.55), 0, -0.3); if (x % 6 === 0) s.set(x, yy, mid(IRON, 0.9), 0, -0.6); }
  if (lv === 3) {
    for (let k = 0; k < 4; k++) slab(s, 32 - w / 2 + k * (w / 4) + 1, FOOT - h - 6, Math.floor(w / 4) - 3, 6, (x, y) => STONE[7 + ((x + y) % 2)]);
    s.capsule(32 - w / 2 + 2, FOOT - h - 6, 32 - w / 2 + 2, FOOT - h - 26, 0.8, mid(WOOD, 0.5));
    for (let y = 0; y < 9; y++) for (let x = 0; x < 9 - (y % 3 === 2 ? 1 : 0); x++) s.set(32 - w / 2 + 3 + x, FOOT - h - 25 + y, mid(CLOTH, 0.62), 0.1, 0.1);
  }
  // 말뚝
  const stakes = 2 + lv;
  for (let k = 0; k < stakes; k++) {
    const y = FOOT - 4 - k * ((h - 12) / stakes);
    s.capsule(32 + w / 2 - 4, y, 32 + w / 2 + 9 + (k % 2) * 3, y - 6, 1.4, mid(WOOD, 0.55));
    s.set(32 + w / 2 + 10 + (k % 2) * 3, y - 7, WOOD[8], 0.5, -0.5);
  }
  return s;
}

// ---------- 토템: 깎은 나무 기둥에 얼굴이 단마다 하나씩, 초록 눈빛, 꼭대기 잎 날개 ----------
function totem(/** @type {number} */ lv) {
  const s = new Sprite();
  for (const [dx, r] of [[-9, 4], [8, 3.5], [0, 5]]) s.blob(32 + dx, FOOT - 2, r + lv * 0.5, 2.6, mid(STONE, 0.6));
  const faces = lv + 1, fh = 14;
  const top = FOOT - 4 - faces * fh;
  for (let y = top; y <= FOOT - 3; y++) for (let x = 32 - 7; x <= 32 + 7; x++) {
    const u = (x - 32) / 7;
    s.set(x, y, mid(WOOD, 0.5 + ((y - top) % fh < 2 ? -0.2 : 0) + (Math.abs(u) > 0.8 ? -0.1 : 0)), u * 0.8, 0);
  }
  for (let f = 0; f < faces; f++) {
    const fy = top + f * fh + 4;
    const pal = f % 2 ? WOOD : BRONZE;
    // 이마 띠, 눈, 입
    for (let x = 32 - 8; x <= 32 + 8; x++) s.set(x, fy - 2, mid(pal, 0.75), (x - 32) / 8 * 0.7, -0.6);
    for (const ex of [28, 36]) { s.set(ex, fy + 2, LEAF[6], 0, 0, 120); s.set(ex + 1, fy + 2, LEAF[5], 0, 0, 90); s.set(ex, fy + 3, WOOD[1], 0, 0); s.set(ex + 1, fy + 3, WOOD[1], 0, 0); }
    for (let x = 29; x <= 35; x++) { s.set(x, fy + 7, WOOD[1], 0, 0); if (x % 2 === 0) s.set(x, fy + 6, WOOD[8], 0, -0.4); }
    s.capsule(32, fy + 3, 33, fy + 5, 0.7, mid(WOOD, 0.75));
  }
  // 잎 날개
  for (const side of [-1, 1]) for (let k = 0; k < 2 + lv; k++) {
    const a = -0.4 - k * 0.32;
    const x0 = 32 + side * 6, y0 = top + 3;
    s.capsule(x0, y0, x0 + side * Math.cos(a) * (12 + k * 2), y0 + Math.sin(a) * (12 + k * 2), 1.6, LEAF[3 + (k % 3)], 0.6);
  }
  s.blob(32, top - 3, 3, 3, LEAF[6]);
  s.set(32, top - 3, LEAF[7], 0, 0, 130);
  return s;
}

// ---------- 성문: 돌 탑 둘, 아치, 나무 문(쇠 띠), 횃불. 상태 0 멀쩡 · 1 금 감 · 2 부서짐 ----------
const GF = 134, GX = 48;
function gate(/** @type {number} */ st) {
  const s = new Sprite();
  const R = rng(91 + st * 13);
  const c = bricks(70, 8, 5, STONE, 0.12);
  const hole = (/** @type {number} */ x, /** @type {number} */ y) => {
    if (st === 0) return false;
    const holes = st === 1 ? [[20, 40, 4], [74, 70, 3], [16, 96, 3]] : [[20, 40, 6], [74, 64, 7], [14, 92, 5], [80, 30, 5], [66, 104, 4]];
    return holes.some(([hx, hy, r]) => Math.hypot(x - hx, y - hy) < r);
  };
  // 탑 둘
  for (const tx of [6, 66]) {
    for (let y = 6; y <= GF; y++) for (let x = tx; x < tx + 24; x++) {
      const u = (x - tx - 11.5) / 12;
      if (hole(x, y)) { s.set(x, y, STONE[1], -u * 0.4, 0); continue; }
      s.set(x, y, c(x, y), u * 0.7, 0.05);
    }
    for (let k = 0; k < 3; k++) for (let y = 0; y < 6; y++) for (let x = 0; x < 6; x++) {
      if (st === 2 && k === 1 && tx === 66) continue;
      s.set(tx + 1 + k * 9 + x, y, STONE[8 + ((x + y) % 2)], 0, y === 0 ? -0.7 : 0);
    }
    // 화살 구멍
    for (let y = 30; y < 40; y++) s.set(tx + 11, y, INK, 0, 0);
    // 횃불
    const fx = tx + (tx < 40 ? 20 : 3), fy = 62;
    s.capsule(fx, fy, fx, fy + 6, 0.8, mid(IRON, 0.5));
    if (st < 2) { s.blob(fx, fy - 2, 1.8, 2.5, EMBER[4]); s.set(fx, fy - 2, EMBER[6], 0, 0, 160); s.set(fx, fy - 4, EMBER[5], 0, 0, 120); }
  }
  // 아치 벽(탑 사이)
  for (let y = 14; y <= GF; y++) for (let x = 30; x < 66; x++) {
    const ax = x - GX + 0.5, archTop = 56 + Math.max(0, 0);
    const inside = y > archTop - Math.sqrt(Math.max(0, 15 * 15 - ax * ax)) + 15 && Math.abs(ax) < 15;
    if (inside) continue;
    s.set(x, y, hole(x, y) ? STONE[1] : c(x, y), 0, y < 18 ? -0.6 : 0.05);
  }
  // 문
  const R2 = rng(5);
  for (let y = 57; y <= GF; y++) for (let x = 34; x < 62; x++) {
    const ax = x - GX + 0.5;
    if (y < 71 - Math.sqrt(Math.max(0, 14 * 14 - ax * ax)) + 0) continue;
    if (Math.abs(ax) >= 14) continue;
    const plank = Math.floor((x - 34) / 5);
    let col = mid(WOOD, 0.45 + ((plank * 7) % 3) * 0.06);
    if ((x - 34) % 5 === 0) col = WOOD[2];
    if (st >= 1 && R2() < (st === 1 ? 0.05 : 0.12)) col = WOOD[1];
    if (st === 2 && Math.hypot(ax + 2, y - 104) < 11) { s.set(x, y, INK, 0, 0); continue; }
    s.set(x, y, col, ax / 14 * 0.25, 0);
  }
  for (const by of [78, 104, 124]) for (let x = 34; x < 62; x++) { if (st === 2 && Math.hypot(x - GX + 2, by - 104) < 11) continue; s.set(x, by, mid(IRON, 0.5), 0, -0.4); if ((x - 34) % 6 === 2) s.set(x, by, mid(IRON, 0.9), 0, -0.6); }
  // 금
  if (st >= 1) {
    for (let k = 0; k < (st === 1 ? 4 : 9); k++) {
      let x = 10 + R() * 76, y = 20 + R() * 100;
      for (let i = 0; i < 8; i++) { x += (R() - 0.5) * 3; y += 1.5; if (s.has(x, y)) s.set(x, y, STONE[1], 0, 0); }
    }
  }
  // 무너진 돌 더미
  if (st === 2) for (let k = 0; k < 9; k++) s.blob(12 + R() * 72, GF - 2 - R() * 3, 2 + R() * 3, 2 + R() * 2, mid(STONE, 0.5 + R() * 0.3));
  // 박힌 화살
  if (st >= 1) for (let k = 0; k < (st === 1 ? 3 : 6); k++) { const x = 40 + R() * 40, y = 40 + R() * 80; s.capsule(x, y, x + 7, y - 1, 0.5, mid(WOOD, 0.6)); s.set(x + 8, y - 1, mid(LEAF, 0.4), 0, 0); }
  return s;
}

function bolts() {
  const out = [];
  let s = new Sprite();
  s.blob(8, 8, 4, 4, EMBER[3]); s.blob(7, 7, 2.5, 2.5, EMBER[5]); s.set(7, 7, EMBER[6], 0, 0, 200);
  for (let i = 0; i < 4; i++) s.set(2 + i, 8 + (i % 2), EMBER[2 + (i % 2)], 0, 0, 90);
  for (const p of s.px.values()) p.e = Math.max(p.e, 80);
  out.push(s);
  s = new Sprite(); s.blob(8, 8, 4.5, 4.5, mid(IRON, 0.4)); out.push(s);
  s = new Sprite();
  for (let x = -6; x <= 6; x++) { const hh = Math.round(2.5 * (1 - Math.abs(x) / 7)); for (let y = -hh; y <= hh; y++) s.set(8 + x, 8 + y, y < 0 ? ICE[7] : ICE[5], 0, y * 0.3, 90); }
  out.push(s);
  return out;
}

const scene = (/** @type {any} */ app) => ({
  camera: { x: 0, y: 0 },
  enter() {
    const baked = bakeScene({
      seed: 17, view: [W, H], size: [W, H],
      layers: [{ name: 'play', z: Z.SURFACE, parallax: 1, finish: true }],
      stages: [{ name: PART, paint(/** @type {any} */ ctx) {
        const P = ctx.layers.play;
        if (PART === 'towers') {
          const kinds = [turret, cannon, frost, mine, wall, totem];
          for (let lv = 1; lv <= 3; lv++) kinds.forEach((f, i) => f(lv).commit(P, i * 64, (lv - 1) * 96, INK));
          return;
        }
        for (let st = 0; st < 3; st++) gate(st).commit(P, st * 96, 0, INK);
        bolts().forEach((b, i) => b.commit(P, 288, i * 16, INK));
      } }],
    });
    app.renderer.setEnvironment({
      palette: 'def',
      sky: { top: hexToLinear(KEY), bottom: hexToLinear(KEY), gain: 1 },
      sun: { dir: [0.55, 0.83], intensity: 1.3, wrap: 0.2, face: 0.45, color: [1.0, 0.9, 0.8] },
      ambient: { near: [0.15, 0.13, 0.18], far: [0.15, 0.13, 0.18] },
      bloom: { halo: 0, enabled: false }, lights: { dither: 0, wobble: 0 }, grade: { dither: 0 },
    });
    app.renderer.preloadPalette('def');
    app.setLayers(baked);
  },
  render() {},
  inspect: () => ({}),
  boxes: () => [{ name: 'all', x: 0, y: 0, w: W, h: H }],
});

const app = await createApp({ canvas: /** @type {HTMLCanvasElement} */ (document.getElementById('view')), width: W, height: H,
  seed: 17, scenes: { main: scene }, initial: 'main' });
app.start();
