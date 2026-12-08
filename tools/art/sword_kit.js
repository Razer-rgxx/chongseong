// @ts-check
// 검 부품 한 판(pixelcore): 날 10, 홈 5(+없음), 날밑 8, 장식 7(+없음), 손잡이·끝장식 6.
// 쇠 부분은 회색으로만 그리고(재질 색은 Godot에서 밝기 → 재질 색 줄로 바꾼다), 가죽·천은 제 색.
// 표시색(빛 받지 않음): 0x00ff00 빛남, 0x00a000 약한 빛남, 0x0000ff 구멍. 초록 보석 줄은 Godot에서 빛 색으로 돈다.
// 바탕은 열쇠색(자홍) → tools/art/slice_kit.py 가 투명으로 잘라 assets/sword_parts/ 에 넣는다.
// 칸 자리(모두 고정, 잘라도 크기 그대로라 붙는 점이 칸 안의 같은 자리):
//   날   10 × (32×80), y 0     날 뿌리 맨 아래 줄 = 칸 (16, 77). 줄 r: 0~3 뿌리, 4~43 몸통(40줄), 44~ 끝.
//   홈    5 × (16×40), y 84    홈 줄 j = 날 몸통 줄 r=4+j, 가운데 x=8 = 날 가운데.
//   날밑  8 × (48×24), y 128   가운데 (24,12) = 날 뿌리 아래 / 손잡이 위가 만나는 점.
//   손잡이 6 × (16×44), y 156  위 가운데 (8,1)이 날밑 가운데 바로 아래.
//   장식  7 × (48×48), y 204   가운데 (24,24)가 붙는 점(날밑·날 뿌리·날 가운데).
import { createApp, setFrame, bakeScene, Z, rampFrom, buildPalette, registerPalette, hexToLinear } from './engine/pixelcore.js';
import { Sprite, rng } from './px_sprite.js';

const W = 384, H = 252;
setFrame(W, H);

const STEEL = rampFrom([0x0a0c10, 0x34383e, 0x7a7e84, 0xc8ccd0, 0xffffff], 14);
const LEATHER = rampFrom([0x140a06, 0x4a2a1a, 0x8a5838, 0xcc9a6c], 10);
const CLOTH = rampFrom([0x16040a, 0x5a1424, 0xa82c40, 0xf07a84], 10);
const GEM = rampFrom([0x002408, 0x009030, 0x40ff70, 0xd8ffe0], 9);
const INK = 0x101114, KEY = 0xff00ff, GLOW = 0x00ff00, GLOWD = 0x00a000, HOLE = 0x0000ff;
registerPalette('kit', buildPalette({ ramps: [STEEL, LEATHER, CLOTH, GEM], colors: [INK, KEY, GLOW, GLOWD, HOLE] }));
const S = (/** @type {number} */ i) => STEEL[Math.max(0, Math.min(STEEL.length - 1, i))];

// ---------------- 날 ----------------
const BASE = 4, BODY = 40;
/** 줄 r마다 [x0,x1] 조각들. 가운데 0. 날마다 끝 길이가 다르다. */
const BLADES = [
  { name: '곧은 장검', tip: 11, row: (/** @type {number} */ r, /** @type {number} */ k) => k < 0 ? [[-4, 4]] : [[-Math.round(4 * (1 - k)), Math.round(4 * (1 - k))]] },
  { name: '넓은 대검', tip: 8, row: (r, k) => {
    const hw = r < BASE ? 7 : 7 - Math.floor((r - BASE) / 20);
    if (k < 0) return [[-hw, hw]];
    return [[-hw + Math.round(k * (hw + 1)), hw - Math.round(k * k * hw * 0.6)]];
  } },
  { name: '굽은 도', tip: 10, bend: 4, row: (r, k) => {
    if (k < 0) return [[-2, 3]];
    return [[-2, Math.round(3 - k * 5)]];
  } },
  { name: '톱날', tip: 10, row: (r, k) => {
    if (k >= 0) return [[-Math.round(4 * (1 - k)), Math.round(4 * (1 - k))]];
    const t = r >= BASE + 2 ? (r - BASE) % 5 : 9;
    return [[-4, 4 + (t === 0 ? 3 : t === 1 ? 2 : t === 2 ? 1 : 0)]];
  } },
  { name: '물결날', tip: 10, row: (r, k) => {
    if (k >= 0) return [[-Math.round(4 * (1 - k)), Math.round(4 * (1 - k))]];
    const hw = r < BASE ? 5 : 4 + Math.round(1.4 * Math.sin((r - BASE) * Math.PI * 2 / 9));
    return [[-hw, hw]];
  } },
  { name: '쪼개진 쌍날', tip: 9, row: (r, k) => {
    if (k >= 0) { const a = Math.round(-5 + k * 2), b = Math.round(-2 - k * 1); const c = Math.round(2 + k * 1), d = Math.round(5 - k * 2); return k > 0.85 ? [[-4, -4], [4, 4]] : [[a, b], [c, d]]; }
    if (r < BASE + 14) return [[-5, 5]];
    return [[-5, -2], [2, 5]];
  } },
  { name: '끝이 갈라진 날', tip: 12, row: (r, k) => {
    if (k < 0) return [[-4, 4]];
    const hw = Math.round(4 - k * 1.5), notch = Math.round(k * 4.2);
    return notch >= 1 ? [[-hw, -notch], [notch, hw]] : [[-hw, hw]];
  } },
  { name: '수정 조각 날', tip: 14, row: (r, k) => {
    if (k >= 0) return [[-Math.round(4 * (1 - k) ** 1.4), Math.round(3 * (1 - k))]];
    const seg = Math.floor(r / 6), w = [4, 5, 3, 5, 4, 3, 5, 4][seg % 8], j = (r % 6 === 0) ? 1 : 0;
    return [[-w - j, w - 1 + (seg % 2)]];
  } },
  { name: '뼈 날', tip: 6, row: (r, k) => {
    if (k >= 0) { const hw = Math.round(4 * Math.sqrt(1 - k * k)); return [[-hw, hw]]; }
    const knob = (r - BASE) % 9;
    return [[-4 - (knob === 3 || knob === 4 ? 1 : 0), 4 - (knob === 6 || knob === 7 ? 2 : 0)]];
  } },
  { name: '각진 판 날', tip: 7, row: (r, k) => {
    const hw = r < BASE ? 6 : 6 - Math.floor((r - BASE) / 14);
    if (k < 0) return [[-hw, hw]];
    return [[-hw + Math.round(k * hw * 2), hw]];
  } },
];

/** 날 하나를 그린다: 뿌리 맨 아래 (0,0), 위로 -r. 단면은 가운데 등줄을 사이로 양쪽이 바깥을 본다. */
function blade(/** @type {number} */ id) {
  const b = BLADES[id], s = new Sprite(), top = BASE + BODY + b.tip;
  const R = rng(101 + id * 17);
  for (let r = 0; r < top; r++) {
    const k = r >= BASE + BODY ? (r - BASE - BODY) / b.tip : -1;
    const bend = b.bend ? Math.round(b.bend * ((r / top) ** 2)) : 0;
    for (const [a0, a1] of b.row(r, k)) {
      const x0 = Math.min(a0, a1) + bend, x1 = Math.max(a0, a1) + bend, mid = (x0 + x1) / 2;
      for (let x = x0; x <= x1; x++) {
        const edge = x === x0 || x === x1;
        let nx = x < mid - 0.3 ? -0.8 : x > mid + 0.3 ? 0.8 : 0;
        if (edge) nx = x === x0 ? -0.95 : 0.95;
        let ny = -0.15 - (k >= 0 ? 0.35 : 0);
        let c = S(edge ? 10 : 8);
        if (id === 7) {   // 수정: 면마다 평평한 깎은 면
          const facet = Math.floor((r + (x > mid ? 3 : 0)) / 6) % 3;
          nx = facet === 0 ? -0.7 : facet === 1 ? 0.2 : 0.75; ny = facet === 2 ? -0.5 : 0.1;
          c = S(9 + facet);
        }
        if (id === 8) {   // 뼈: 가로 마디와 구멍
          const ring = (r - BASE) % 9 === 0 && r > BASE;
          ny = ring ? 0.6 : -0.1; c = S(ring ? 6 : 9);
        }
        if (id === 9) {   // 판: 넓은 평면 + 1칸 비스듬한 날
          nx = edge ? nx : 0; ny = edge ? -0.2 : -0.05;
          if (!edge && (x === x0 + 1 || x === x1 - 1)) { nx = x === x0 + 1 ? -0.4 : 0.4; }
          c = S(edge ? 11 : 7);
        }
        if (r < BASE) { ny = 0.2; c = S(6); }   // 뿌리(리카소): 무딘 쇠
        s.set(x, -r, c, nx, ny);
      }
    }
  }
  if (id === 8) for (const r of [12, 21, 30]) { s.mark(1, -(BASE + r), HOLE); s.mark(1, -(BASE + r) - 1, HOLE); }
  if (id === 7) for (let i = 0; i < 4; i++) {   // 수정: 옆으로 튀어나온 조각
    const r = BASE + 6 + Math.floor(R() * 30), side = i % 2 ? 1 : -1, x0 = side * (5 + 1);
    for (let d = 0; d < 3; d++) s.set(x0 + side * d, -r - d, S(11 - d), side * 0.8, -0.5);
  }
  return s;
}

// ---------------- 홈(풀러) ----------------
/** 홈 j(0~39) = 날 몸통 줄. 가운데 0. 1 한 줄, 2 두 줄, 3 빛나는 홈, 4 뚫린 홈, 5 사슬무늬 */
function fuller(/** @type {number} */ id) {
  const s = new Sprite(), j0 = 3, j1 = 34;
  for (let j = j0; j <= j1; j++) {
    const y = -j;
    if (id === 1) { s.set(0, y, S(3), 0, 0.5); }
    if (id === 2) { s.set(-1, y, S(3), 0.6, 0.3); s.set(1, y, S(3), -0.6, 0.3); }
    if (id === 3) { s.mark(0, y, GLOW); }
    if (id === 4) { const t = (j - j0) % 7; if (t >= 1 && t <= 4) s.mark(0, y, HOLE); else s.set(0, y, S(3), 0, 0.5); }
    if (id === 5) {
      const t = (j - j0) % 6;
      if (t === 0 || t === 5) s.set(0, y, S(10), 0, t === 0 ? 0.6 : -0.6);
      else { s.set(-1, y, S(10), -0.7, 0); s.set(1, y, S(10), 0.7, 0); s.set(0, y, S(2), 0, 0.4); }
    }
  }
  return s;
}

// ---------------- 날밑 ----------------
/** 가운데 (0,0)에서 그린다. */
function guard(/** @type {number} */ id) {
  const s = new Sprite();
  if (id === 0) {   // 십자
    for (let x = -10; x <= 10; x++) for (let y = -1; y <= 1; y++) s.set(x, y, S(9), 0, y * 0.7);
    s.blob(-11, 0, 2, 2, S(9)); s.blob(11, 0, 2, 2, S(9));
    s.blob(0, 0, 2.5, 2.5, S(10), 0.6);
  }
  if (id === 1) {   // 날개
    for (const side of [-1, 1]) for (let i = 0; i < 4; i++) {
      const len = 16 - i * 3, y0 = 1 - i * 2;
      s.capsule(side * 2, 1, side * (2 + len), y0 - 4 - i, 1.4, S(9 - i), 0.7);
    }
    s.blob(0, 0, 3, 2.5, S(10));
  }
  if (id === 2) {   // 초승달(위로 벌어진)
    for (let y = -12; y <= 4; y++) for (let x = -14; x <= 14; x++) {
      const o = Math.hypot(x / 14, (y + 8) / 11), i = Math.hypot(x / 11, (y + 10) / 9.5);
      if (o <= 1 && i > 1 && y >= -10) s.set(x, y, S(9), x / 16, (y + 4) / 10);
    }
  }
  if (id === 3) {   // 해살: 가시 둥근 고리
    for (let y = -7; y <= 7; y++) for (let x = -7; x <= 7; x++) { const d = Math.hypot(x, y); if (d <= 6.5 && d >= 3.5) s.set(x, y, S(9), x / 8, y / 8); }
    for (let a = 0; a < 8; a++) { const t = a * Math.PI / 4 + Math.PI / 8; for (let d = 7; d <= 10; d++) s.set(Math.cos(t) * d, Math.sin(t) * d, S(11 - (d - 7)), Math.cos(t) * 0.8, Math.sin(t) * 0.8); }
    for (let x = -3; x <= 3; x++) s.set(x, 0, S(8), 0, 0.2);
  }
  if (id === 4) {   // 해골
    s.blob(0, -1, 5, 4.5, S(11));
    for (let x = -3; x <= 3; x++) for (let y = 3; y <= 5; y++) s.set(x, y, S(10), 0, 0.5);
    for (const ex of [-2, 2]) { s.set(ex, -1, INK); s.set(ex, 0, INK); s.set(ex + (ex < 0 ? -1 : 1), -1, INK); }
    s.set(0, 2, INK); s.set(-2, 5, S(4)); s.set(0, 5, S(4)); s.set(2, 5, S(4));
    for (const side of [-1, 1]) { s.capsule(side * 5, 1, side * 12, 2, 1.2, S(10)); s.blob(side * 13, 2, 1.5, 1.5, S(11)); }
  }
  if (id === 5) {   // 뿔
    for (const side of [-1, 1]) {
      let px = side * 3, py = 0;
      for (let i = 0; i <= 14; i++) {
        const t = i / 14, x = side * (3 + 10 * Math.sin(t * 1.4)), y = 1 - 12 * t * t, r = 2.4 * (1 - t) + 0.4;
        s.capsule(px, py, x, y, r, S(10 - Math.round(t * 3)), 0.7); px = x; py = y;
      }
    }
    s.blob(0, 1, 4, 2.5, S(8));
  }
  if (id === 6) {   // 고리 여러 겹
    for (let x = -6; x <= 6; x++) s.set(x, 0, S(9), 0, 0); s.set(0, -1, S(9)); s.set(0, 1, S(9));
    for (const side of [-1, 1]) for (let i = 0; i < 3; i++) {
      const cx = side * (7 + i * 4), cy = 0, r = 2.4 - i * 0.3;
      for (let a = 0; a < 24; a++) { const t = a / 24 * Math.PI * 2; s.set(cx + Math.cos(t) * r, cy + Math.sin(t) * r, S(10 - i), Math.cos(t) * 0.8, Math.sin(t) * 0.8); }
    }
  }
  if (id === 7) {   // 상자형
    for (let x = -8; x <= 8; x++) for (let y = -3; y <= 3; y++) {
      const e = Math.abs(x) === 8 || Math.abs(y) === 3;
      s.set(x, y, S(e ? 10 : 7), Math.abs(x) === 8 ? Math.sign(x) * 0.8 : 0, Math.abs(y) === 3 ? Math.sign(y) * 0.8 : 0);
    }
    for (const x of [-6, 6]) { s.set(x, -1, S(12), -0.3, -0.5); s.set(x, 1, S(12), -0.3, -0.5); }
    for (let x = -3; x <= 3; x++) s.set(x, 0, S(5), 0, 0.5);
  }
  return s;
}

// ---------------- 손잡이·끝장식 ----------------
/** 위 가운데 (0,0)에서 아래로. */
function grip(/** @type {number} */ id) {
  const s = new Sprite();
  const LEN = [13, 24, 15, 15, 13, 18][id];
  for (let y = 0; y < LEN; y++) for (let x = -2; x <= 2; x++) {
    const nx = x * 0.35;
    if (id === 5) { const seg = y % 5 === 4; s.set(x, y, S(seg ? 6 : 10), nx, seg ? 0.6 : 0); continue; }
    if (id === 2) { s.set(x, y, S((y + x) % 2 ? 6 : 9), nx, (y % 2) * 0.4 - 0.2); continue; }   // 쇠줄 감기
    const wrap = ((y + (x + 3)) % 4) < 2;   // 가죽 감기(마름모)
    s.set(x, y, LEATHER[wrap ? 6 : 4], nx, wrap ? -0.3 : 0.3);
  }
  for (let x = -2; x <= 2; x++) s.set(x, 0, S(8), x * 0.3, -0.4);   // 위 쇠테
  const py = LEN + 2;
  if (id === 0) s.blob(0, py, 3, 3, S(9));
  if (id === 1) { for (let x = -4; x <= 4; x++) for (let y = -1; y <= 1; y++) s.set(x, py + y, S(9), x * 0.15, y * 0.7); s.blob(0, py + 2, 2, 1.5, S(10)); }
  if (id === 2) { s.blob(0, py + 1, 4, 4, S(8)); s.blob(0, py + 1, 2.6, 2.6, GEM[5], 0.9); s.set(-1, py, GEM[8], -0.6, -0.6); }
  if (id === 3) {
    s.blob(0, py + 2, 3, 3, GEM[5], 0.9);
    for (const sx of [-1, 0, 1]) s.capsule(sx * 1, py - 2, sx * 3.5, py + 3 + Math.abs(sx), 0.9, S(10), 0.6);
  }
  if (id === 4) { s.blob(0, py, 2.5, 2.5, S(9)); for (let i = 0; i < 3; i++) s.blob(i % 2 ? 1 : -1, py + 5 + i * 4, 1.6, 1.6, i === 2 ? GEM[5] : S(10)); s.set(0, py + 3, S(5)); }
  if (id === 5) { s.blob(0, py, 3, 3, S(10)); for (const [dx, dy] of [[-4, 1], [4, 1], [0, 5], [-3, 4], [3, 4]]) s.set(dx, py + dy, S(12), dx * 0.2, dy * 0.2); }
  return s;
}

// ---------------- 장식 ----------------
/** 붙는 점 (0,0). 1 고리, 2 가시 띠, 3 사슬, 4 천 자락, 5 떠 있는 조각, 6 후광, 7 보석 */
function ornament(/** @type {number} */ id) {
  const s = new Sprite();
  const ring = (/** @type {number} */ cx, /** @type {number} */ cy, /** @type {number} */ r, /** @type {number} */ c) => {
    for (let a = 0; a < 40; a++) { const t = a / 40 * Math.PI * 2; s.set(cx + Math.cos(t) * r, cy + Math.sin(t) * r, c, Math.cos(t) * 0.8, Math.sin(t) * 0.8); }
  };
  if (id === 1) { for (const side of [-1, 1]) { ring(side * 9, 5, 3.2, S(10)); s.set(side * 9, 1, S(9)); } }
  if (id === 2) {
    for (let x = -6; x <= 6; x++) for (let y = -1; y <= 1; y++) s.set(x, y, S(8), x * 0.12, y * 0.6);
    for (let i = -2; i <= 2; i++) for (let d = 1; d <= 3; d++) s.set(i * 3 + (i === 0 ? 0 : Math.sign(i) * Math.floor(d / 2)), -1 - d, S(11 - d), Math.sign(i) * 0.6, -0.7);
    for (const side of [-1, 1]) for (let d = 1; d <= 3; d++) s.set(side * (6 + d), 0, S(11 - d), side * 0.9, 0);
  }
  if (id === 3) {
    for (let i = 0; i < 7; i++) {
      const t = i / 6, x = 10 + t * 4 + Math.sin(t * 3) * 2, y = 1 + t * 18;
      if (i % 2) { s.set(x, y - 1, S(10), 0, -0.6); s.set(x, y + 1, S(10), 0, 0.6); s.set(x - 1, y, S(9), -0.7, 0); s.set(x + 1, y, S(9), 0.7, 0); }
      else { s.set(x, y, S(11), 0, 0); s.set(x, y - 1, S(9), 0, -0.4); s.set(x, y + 1, S(9), 0, 0.4); }
    }
    s.blob(16, 21, 2, 2, S(10));
  }
  if (id === 4) {
    s.blob(-4, 2, 2, 2, CLOTH[6]);
    for (const [len, sway, w] of [[18, -6, 2], [14, -2, 1.5]]) {
      for (let y = 0; y < len; y++) {
        const t = y / len, cx = -4 + sway * t + Math.sin(t * 4) * 1.5, hw = w * (1 - t * 0.3);
        for (let x = Math.round(cx - hw); x <= Math.round(cx + hw); x++) s.set(x, 3 + y, CLOTH[(y % 6 < 3) ? 6 : 5], (x - cx) / (hw + 1), Math.sin(t * 4) * 0.4);
      }
    }
  }
  if (id === 5) {
    for (const [cx, cy, h, w] of [[-12, -10, 5, 2], [13, -3, 6, 2], [-11, 9, 4, 1.5], [12, 13, 4, 1.5], [-14, -1, 3, 1]]) {
      for (let y = -h; y <= h; y++) { const hw = Math.round(w * (1 - Math.abs(y) / (h + 1))); for (let x = -hw; x <= hw; x++) s.set(cx + x, cy + y, GEM[x <= 0 ? 6 : 4], x < 0 ? -0.6 : 0.6, y < 0 ? -0.4 : 0.3); }
    }
  }
  if (id === 6) {
    for (let a = 0; a < 120; a++) { const t = a / 120 * Math.PI * 2; for (const r of [15, 16]) s.set(Math.cos(t) * r, Math.sin(t) * r, S(10), Math.cos(t) * (r === 16 ? 0.7 : -0.5), Math.sin(t) * (r === 16 ? 0.7 : -0.5)); }
    for (let a = 0; a < 12; a++) { const t = a / 12 * Math.PI * 2; s.mark(Math.round(Math.cos(t) * 18.5), Math.round(Math.sin(t) * 18.5), GLOWD); }
  }
  if (id === 7) {
    s.blob(0, 0, 4.5, 4, S(9));
    for (let y = -3; y <= 3; y++) { const hw = 3 - Math.abs(y) * 0.7; for (let x = Math.round(-hw); x <= Math.round(hw); x++) s.set(x, y, GEM[y < 0 ? 6 : 4], x < 0 ? -0.5 : 0.5, y < 0 ? -0.6 : 0.4); }
    s.set(-1, -2, GEM[8], -0.6, -0.7);
  }
  return s;
}

export const LAYOUT = {
  blade: { y: 0, cw: 32, ch: 80, ax: 16, ay: 77 }, fuller: { y: 84, cw: 16, ch: 40, ax: 8 },
  guard: { y: 128, cw: 48, ch: 24, ax: 24, ay: 12 }, grip: { y: 156, cw: 16, ch: 44, ax: 8, ay: 1 },
  ornament: { y: 204, cw: 48, ch: 48, ax: 24, ay: 24 },
};

const scene = (/** @type {any} */ app) => ({
  camera: { x: 0, y: 0 },
  enter() {
    const L = LAYOUT;
    const baked = bakeScene({
      seed: 5, view: [W, H], size: [W, H],
      layers: [{ name: 'play', z: Z.SURFACE, parallax: 1, finish: true }],
      stages: [{ name: 'parts', paint(/** @type {any} */ ctx) {
        const P = ctx.layers.play;
        for (let i = 0; i < 10; i++) blade(i).commit(P, i * L.blade.cw + L.blade.ax, L.blade.y + L.blade.ay, INK);
        // 홈: 몸통 줄 j=0 이 칸 맨 아래 줄(y+39)
        for (let i = 1; i <= 5; i++) fuller(i).commit(P, (i - 1) * L.fuller.cw + L.fuller.ax, L.fuller.y + L.fuller.ch - 1, 0, Z.ACTOR + 0.01);
        for (let i = 0; i < 8; i++) guard(i).commit(P, i * L.guard.cw + L.guard.ax, L.guard.y + L.guard.ay, INK);
        for (let i = 0; i < 6; i++) grip(i).commit(P, i * L.grip.cw + L.grip.ax, L.grip.y + L.grip.ay, INK);
        for (let i = 1; i <= 7; i++) ornament(i).commit(P, (i - 1) * L.ornament.cw + L.ornament.ax, L.ornament.y + L.ornament.ay, INK);
      } }],
    });
    app.renderer.setEnvironment({
      palette: 'kit',
      sky: { top: hexToLinear(KEY), bottom: hexToLinear(KEY), gain: 1 },
      sun: { dir: [0.6, 0.8], intensity: 1.45, wrap: 0.1, face: 0.35, color: [1.0, 0.98, 0.94] },
      ambient: { near: [0.09, 0.09, 0.11], far: [0.09, 0.09, 0.11] },
      bloom: { halo: 0, enabled: false }, lights: { dither: 0, wobble: 0 }, grade: { dither: 0 },
    });
    app.renderer.preloadPalette('kit');
    app.setLayers(baked);
  },
  render() {},
  inspect: () => ({}),
  boxes: () => [{ name: 'blades', x: 0, y: 0, w: 320, h: 80 }],
});

const app = await createApp({ canvas: /** @type {HTMLCanvasElement} */ (document.getElementById('view')), width: W, height: H,
  seed: 5, scenes: { main: scene }, initial: 'main' });
app.start();
