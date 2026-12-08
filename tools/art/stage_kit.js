// @ts-check
// 탑의 길에 쓰는 그림(pixelcore). 주소 뒤 ?part=mobs | kit 로 나눠 굽는다. 바탕은 열쇠색(→ 투명).
//   mobs  칸 64×64. 줄 0 = 검 그림자 졸개(발이 (32, 60)): 서기 2, 걷기 4, 치켜들기 2, 베기 2, 맞음 1, 쓰러짐 1.
//         줄 1 = 떠도는 검(가운데 (32, 32), 날이 오른쪽): 떠 있기 4, 빛 모으기 2, 돌진 1, 맞음 1, 부서짐 1.
//   kit   192×200: 발판(64×20, 왼끝 16 | 가운데 32(이어 붙임) | 오른끝 16), 구덩이 가장자리(16×60 ×2),
//         결투장 문 창살(44×160), 동전(12×12), 상점 그림 24×24 ×7(회복약·부적·숫돌·새벽 물·변경권·조각·동전 주머니),
//         아래 탭 그림 24×24 ×5(y 202: 상점·가방·전투·검·설정).
// 밝고 어두움은 그리지 않는다(면 방향만 적고 엔진의 해가 계산한다). 빛나는 곳은 emis로.
import { createApp, setFrame, bakeScene, Z, rampFrom, buildPalette, registerPalette, hexToLinear } from './engine/pixelcore.js';
import { Sprite, rng } from './px_sprite.js';

const Q = new URLSearchParams(globalThis.location?.search ?? '');
const PART = Q.get('part') === 'kit' ? 'kit' : 'mobs';
const CELL = 64;
const GRUNT = 12, WISP = 9;
const W = PART === 'mobs' ? GRUNT * CELL : 192, H = PART === 'mobs' ? CELL * 2 : 230;
setFrame(W, H);

const SHADE = rampFrom([0x08060c, 0x1c1426, 0x34264a, 0x584474], 9);
const STEEL = rampFrom([0x14161c, 0x4a505e, 0x9098a8, 0xdce2ec], 9);
const RUST = rampFrom([0x1a0a06, 0x5a2a14, 0x9a5228], 6);
const BRONZE = rampFrom([0x100804, 0x3a2410, 0x7a5020, 0xc89040, 0xffe0a0], 10);
const FLAME = rampFrom([0x1a1040, 0x4a3aa8, 0x8a7aff, 0xd8d0ff], 8);
const EYE = rampFrom([0x400818, 0xc01848, 0xff70a0], 5);
const STONE = rampFrom([0x07070c, 0x1a1a26, 0x34344a, 0x585872, 0x8a8aa2], 12);
const RED = rampFrom([0x2a0408, 0x8a1020, 0xe04040, 0xffa0a0], 8);
const PAPER = rampFrom([0x3a2a10, 0xb89a60, 0xf0e0b0], 6);
const SKY = rampFrom([0x0a1a3a, 0x2a5aa8, 0x80c0ff, 0xe0f4ff], 8);
const GOLD = rampFrom([0x2a1806, 0x8a6018, 0xe0b040, 0xfff0a0], 8);
const INK = 0x07060a, KEY = 0xff00ff;
registerPalette('kit', buildPalette({ ramps: [SHADE, STEEL, RUST, BRONZE, FLAME, EYE, STONE, RED, PAPER, SKY, GOLD], colors: [INK, KEY] }));

const mid = (/** @type {number[]} */ r, k = 0.55) => r[Math.round((r.length - 1) * k)];
const rad = (/** @type {number} */ d) => d * Math.PI / 180;

// ---------- 검 그림자 졸개 ----------

/** 짧고 이 빠진 칼: 손(hx, hy)에서 각도 a(위에서 시계 방향)로 */
function shortBlade(/** @type {Sprite} */ s, /** @type {number} */ hx, /** @type {number} */ hy, /** @type {number} */ a, glow = 0) {
  const ux = Math.sin(rad(a)), uy = -Math.cos(rad(a)), px = -uy, py = ux;
  for (let u = -4; u <= 18; u += 0.5) {
    if (u < 0) { s.set(hx + ux * u, hy + uy * u, mid(RUST), 0, 0); continue; }
    const w = u > 14 ? (18 - u) * 0.5 : 1.6;
    for (let v = -w; v <= w; v += 0.5) {
      const notch = (Math.round(u) === 7 || Math.round(u) === 11) && v > 0.8;
      if (notch) continue;
      const edge = v > w - 0.8;
      s.set(hx + ux * u + px * v, hy + uy * u + py * v, edge ? STEEL[7] : (u > 6 && u < 9 ? RUST[3] : STEEL[5]), px * (v / 2), py * (v / 2), edge ? glow : 0);
    }
  }
  for (let v = -3.5; v <= 3.5; v += 0.5) s.set(hx + px * v, hy + py * v, mid(BRONZE, 0.4), 0, -0.4);
}

/** @param {{lean:number, step:number, arm:number, blade:number, bob?:number, glow?:number, dead?:boolean}} p */
function grunt(p) {
  const s = new Sprite();
  if (p.dead) {
    s.blob(30, 57, 13, 4, mid(SHADE, 0.5));
    s.blob(20, 55, 5, 4, mid(SHADE, 0.6));
    shortBlade(s, 42, 58, 100);
    return s;
  }
  const b = p.bob ?? 0;
  const lean = rad(p.lean);
  const hip = { x: 30, y: 50 + b };
  const sh = { x: hip.x + Math.sin(lean) * 14, y: hip.y - Math.cos(lean) * 14 };
  // 다리(짧고 굽음)
  s.capsule(hip.x - 2, hip.y, hip.x - 3 - p.step, 60, 2.3, SHADE[3]);
  s.capsule(hip.x + 3, hip.y, hip.x + 4 + p.step, 60, 2.3, SHADE[4]);
  s.blob(hip.x - 2 - p.step, 60, 3, 1.5, SHADE[2]);
  s.blob(hip.x + 5 + p.step, 60, 3, 1.5, SHADE[3]);
  // 누더기 망토 몸통: 아래로 갈수록 넓고 끝이 찢어짐
  for (let t = 0; t <= 1; t += 0.05) {
    const cx = sh.x + (hip.x - sh.x) * t, cy = sh.y + (hip.y - sh.y) * t;
    s.blob(cx - 1, cy, 6 + t * 4, 3, mid(SHADE, 0.5 + 0.1 * (1 - t)));
  }
  for (let k = -3; k <= 3; k++) {
    const len = 3 + ((k * 7 + 11) % 4);
    s.capsule(hip.x - 1 + k * 3, hip.y + 2, hip.x - 2 + k * 3.2, hip.y + 2 + len, 1, SHADE[3 + (k & 1)]);
  }
  // 두건 머리
  const hx = sh.x + Math.sin(lean) * 6 + 2, hy = sh.y - Math.cos(lean) * 6;
  s.blob(hx, hy, 6.5, 6, mid(SHADE, 0.62));
  s.blob(hx - 3, hy - 3, 4, 3, mid(SHADE, 0.7));
  s.capsule(hx - 4, hy + 2, hx - 9, hy + 6, 1.5, SHADE[4]);   // 두건 꼬리
  // 두건 속 어둠과 눈
  s.blob(hx + 2.5, hy + 0.5, 3, 3, SHADE[0]);
  const eg = p.glow ?? 0;
  s.set(hx + 2, hy, EYE[3 + (eg > 0 ? 1 : 0)], 0, 0, 90 + eg);
  s.set(hx + 4, hy, EYE[3 + (eg > 0 ? 1 : 0)], 0, 0, 90 + eg);
  // 팔과 칼
  const shoulder = { x: sh.x + 2, y: sh.y + 2 };
  const el = { x: shoulder.x + Math.sin(rad(p.arm)) * 7, y: shoulder.y + Math.cos(rad(p.arm)) * 7 };
  const hand = { x: el.x + Math.sin(rad(p.arm + 20)) * 6, y: el.y + Math.cos(rad(p.arm + 20)) * 6 };
  s.capsule(shoulder.x, shoulder.y, el.x, el.y, 2, mid(SHADE, 0.7));
  s.capsule(el.x, el.y, hand.x, hand.y, 1.8, mid(SHADE, 0.75));
  shortBlade(s, hand.x, hand.y, p.blade, eg);
  s.blob(hand.x, hand.y, 1.8, 1.8, SHADE[5]);
  return s;
}

const GRUNT_POSES = [
  { lean: 18, step: 0, arm: 40, blade: 70 },
  { lean: 20, step: 0, arm: 42, blade: 72, bob: 1 },
  { lean: 24, step: 3, arm: 35, blade: 65 },
  { lean: 22, step: 0, arm: 40, blade: 70, bob: -1 },
  { lean: 24, step: -3, arm: 45, blade: 75 },
  { lean: 22, step: 0, arm: 40, blade: 70, bob: -1 },
  { lean: 0, step: 1, arm: 165, blade: -15, glow: 60 },
  { lean: -4, step: 1, arm: 170, blade: -25, glow: 110, bob: 1 },
  { lean: 30, step: 3, arm: 90, blade: 100 },
  { lean: 34, step: 4, arm: 45, blade: 150 },
  { lean: -16, step: -2, arm: 15, blade: 40 },
  { lean: 0, step: 0, arm: 0, blade: 0, dead: true },
];

// ---------- 떠도는 검 ----------

/** @param {{a:number, flame:number, ph:number, glow?:number, trail?:number, broken?:boolean, dy?:number}} p */
function wisp(p) {
  const s = new Sprite();
  const cx = 32, cy = 32 + (p.dy ?? 0);
  const ux = Math.cos(rad(p.a)), uy = Math.sin(rad(p.a)), px = -uy, py = ux;
  const at = (/** @type {number} */ u, /** @type {number} */ v) => [cx + ux * u + px * v, cy + uy * u + py * v];
  // 혼불: 손잡이 둘레에서 뒤로 흩날린다(빛남)
  const R = rng(17 + Math.round(p.ph * 10));
  const fl = p.flame, trail = p.trail ?? 0;
  for (let i = 0; i < 26 * fl; i++) {
    const t = R(), u = -14 - t * (10 + trail) , v = (R() - 0.5) * (8 - t * 5) + Math.sin(p.ph + t * 6) * 2;
    const [x, y] = at(u, v);
    const r = (1 - t) * 3.2 + 0.6;
    for (let yy = -r; yy <= r; yy++) for (let xx = -r; xx <= r; xx++) if (xx * xx + yy * yy <= r * r) s.set(x + xx, y + yy, FLAME[Math.min(7, 2 + Math.round((1 - t) * 4))], 0, 0, 70 + (1 - t) * 60);
  }
  if (p.broken) {
    // 두 동강: 날 끝 조각은 떨어지며 돈다
    for (let u = 0; u <= 12; u += 0.5) for (let v = -2; v <= 2; v += 0.5) { const [x, y] = at(u, v); s.set(x, y, STEEL[v > 1 ? 7 : 4], px * v * 0.3, py * v * 0.3); }
    const tip = { x: cx + 14, y: cy + 10 };
    for (let u = 0; u <= 14; u += 0.5) { const w = u > 10 ? (14 - u) * 0.5 : 2; for (let v = -w; v <= w; v += 0.5) s.set(tip.x + u * 0.6 + v * 0.8, tip.y + u * 0.8 - v * 0.6, STEEL[5], 0, 0); }
  } else {
    // 날: 오른쪽으로, 끝은 뾰족, 가운데 홈
    for (let u = 0; u <= 24; u += 0.5) {
      const w = u > 18 ? (24 - u) * 0.42 : 2.5;
      for (let v = -w; v <= w; v += 0.5) {
        const [x, y] = at(u, v);
        const edge = v > w - 0.9;
        const groove = Math.abs(v) < 0.6 && u < 17;
        s.set(x, y, groove ? STEEL[3] : edge ? STEEL[8] : STEEL[6], px * (v / 3), py * (v / 3), edge ? (p.glow ?? 0) : 0);
      }
    }
  }
  // 날밑(청동, 눈 하나) · 손잡이 · 머리
  for (let v = -6; v <= 6; v += 0.5) for (let u = -2; u <= 0; u += 0.5) { const [x, y] = at(u, v); s.set(x, y, BRONZE[6], px * 0.3 * Math.sign(v), py * 0.3 * Math.sign(v)); }
  const [ex, ey] = at(-1, 0);
  s.set(ex, ey, EYE[4], 0, 0, 100 + (p.glow ?? 0));
  for (let u = -9; u <= -2; u += 0.5) for (let v = -1.2; v <= 1.2; v += 0.5) { const [x, y] = at(u, v); s.set(x, y, Math.round(u) % 2 ? RUST[3] : RUST[2], px * v * 0.4, py * v * 0.4); }
  const [mx, my] = at(-11, 0);
  s.blob(mx, my, 2.2, 2.2, BRONZE[5]);
  return s;
}

const WISP_POSES = [
  { a: 0, flame: 1, ph: 0, dy: 0 },
  { a: 2, flame: 1, ph: 1.5, dy: -1 },
  { a: 0, flame: 1, ph: 3, dy: -1 },
  { a: -2, flame: 1, ph: 4.5, dy: 0 },
  { a: -14, flame: 1.4, ph: 1, glow: 70 },
  { a: -18, flame: 1.6, ph: 2.5, glow: 120 },
  { a: 0, flame: 1.2, ph: 0.5, trail: 18, glow: 60 },
  { a: 24, flame: 0.6, ph: 2, dy: 2 },
  { a: 30, flame: 0, ph: 0, broken: true, dy: 4 },
];

// ---------- 길 조각·상점 그림 ----------

function ledge(/** @type {any} */ P) {
  // 왼끝(0~15) · 가운데(16~47, 16칸 주기라 옆으로 이어 붙여도 맞음) · 오른끝(48~63)
  for (let y = 0; y < 20; y++) for (let x = 0; x < 64; x++) {
    const capL = x < 16, capR = x >= 48;
    const inset = y > 14 ? Math.max(0, (y - 14) * 2) : 0;
    if ((capL && x < 2 + inset) || (capR && x > 61 - inset)) continue;
    const top = y < 3, trim = y === 12 || y === 13;
    const seam = !top && !trim && y < 12 && x % 16 === 0;
    const tone = top ? 8 : trim ? 0 : y > 13 ? 3 : 5;
    const ramp = trim ? BRONZE : STONE;
    const c = seam ? STONE[2] : trim ? BRONZE[y === 12 ? 6 : 4] : ramp[tone + ((Math.floor(x / 16) * 5 + y) % 2)];
    const nx = capL && x < 5 ? -0.6 : capR && x > 58 ? 0.6 : 0;
    P.brush({ z: Z.SURFACE, occ: 0, nx, ny: top ? -0.9 : y > 13 ? 0.6 : 0.1, emis: 0, mat: null }).put(x, y, c);
  }
}

function pitLip(/** @type {any} */ P, /** @type {number} */ ox, /** @type {boolean} */ left) {
  // 바닥이 부서져 구덩이로 꺼지는 가장자리(left: 바닥이 왼쪽, 구덩이가 오른쪽)
  const R = rng(left ? 5 : 6);
  const edge = [];
  for (let y = 0; y < 60; y++) edge.push(10 - Math.round(y * 0.08) - Math.round(R() * 3));
  for (let y = 0; y < 60; y++) for (let k = 0; k < 16; k++) {
    if (k > edge[y]) continue;
    const x = left ? k : 15 - k;
    const top = y < 6, rim = k > edge[y] - 2;
    const c = top ? STONE[rim ? 9 : 8] : STONE[rim ? 6 : 4 + ((y >> 3) % 2)];
    P.brush({ z: Z.SURFACE, occ: 0, nx: rim ? (left ? 0.7 : -0.7) : 0, ny: top ? -0.9 : 0.15, emis: 0, mat: null }).put(ox + x, y, c);
  }
}

function gateBars(/** @type {any} */ P, /** @type {number} */ ox, /** @type {number} */ oy) {
  for (let y = 0; y < 160; y++) for (let x = 0; x < 44; x++) {
    const bar = (x - 2) % 9 < 3 && x > 1 && x < 42;
    const band = (y > 8 && y < 13) || (y > 70 && y < 75) || (y > 132 && y < 137);
    const spike = y >= 148 && bar && Math.abs(((x - 2) % 9) - 1) <= (160 - y) / 6;
    if (y >= 148 && !spike) continue;
    if (!bar && !band) continue;
    const nx = bar && !band ? (((x - 2) % 9) - 1) * 0.6 : 0;
    P.brush({ z: Z.SURFACE, occ: 0, nx, ny: band ? (y % 5 < 2 ? -0.6 : 0.5) : 0, emis: 0, mat: null }).put(ox + x, oy + y, band ? BRONZE[4] : STEEL[3]);
  }
}

function coin(/** @type {Sprite} */ s, /** @type {number} */ cx, /** @type {number} */ cy, /** @type {number} */ r) {
  s.blob(cx, cy, r, r, GOLD[5]);
  for (let a = 0; a < 6.3; a += 0.1) s.set(cx + Math.cos(a) * (r - 1), cy + Math.sin(a) * (r - 1), GOLD[3], Math.cos(a) * 0.7, Math.sin(a) * 0.7);
  for (let k = -1; k <= 1; k++) s.set(cx + k, cy, GOLD[2], 0, 0);
  s.set(cx, cy - 1, GOLD[2], 0, 0);
  s.set(cx, cy + 1, GOLD[2], 0, 0);
  s.set(cx - r * 0.4, cy - r * 0.45, GOLD[7], 0, 0, 30);
}

/** 상점 그림 24×24 */
function icons() {
  const out = [];
  // 회복약: 붉은 물이 든 둥근 병
  let s = new Sprite();
  s.blob(12, 15, 7, 7, RED[5]);
  for (let y = 4; y < 9; y++) for (let x = 10; x <= 14; x++) s.set(x, y, STEEL[6], (x - 12) * 0.3, 0);
  for (let x = 9; x <= 15; x++) s.set(x, 3, RUST[4], 0, -0.6);
  s.blob(9, 13, 1.5, 2, RED[7], 0);
  out.push(s);
  // 부적: 누런 종이에 붉은 글
  s = new Sprite();
  for (let y = 2; y < 22; y++) for (let x = 7; x < 17; x++) s.set(x + (y > 18 ? (x % 2) : 0), y, PAPER[4], 0, 0);
  for (let y = 5; y < 19; y += 1) if (y % 4 !== 0) s.set(12, y, RED[4], 0, 0);
  for (let x = 9; x < 16; x++) { s.set(x, 7, RED[4], 0, 0); s.set(x, 13, RED[4], 0, 0); }
  s.set(10, 16, RED[4], 0, 0); s.set(14, 10, RED[4], 0, 0);
  out.push(s);
  // 숫돌: 비스듬한 돌 막대와 칼날 조각
  s = new Sprite();
  for (let u = 0; u < 16; u++) for (let v = -3; v <= 3; v++) s.set(5 + u + v * 0.3, 15 - u * 0.4 + v, STONE[v < -1 ? 8 : 6], v * 0.2, v * 0.25);
  for (let u = 0; u < 12; u++) for (let v = 0; v <= 1; v++) s.set(4 + u, 6 + v, STEEL[v ? 5 : 8], 0, v ? 0.4 : -0.4, v ? 0 : 40);
  out.push(s);
  // 새벽 물: 푸른 빛이 나는 가는 병
  s = new Sprite();
  for (let y = 8; y < 21; y++) { const hw = y < 11 ? 2 : 4; for (let x = 12 - hw; x <= 12 + hw; x++) s.set(x, y, SKY[y < 12 ? 6 : 4], (x - 12) / 5, 0, 60); }
  for (let y = 4; y < 8; y++) for (let x = 11; x <= 13; x++) s.set(x, y, PAPER[2], 0, 0);
  s.set(10, 14, SKY[7], 0, 0, 120);
  out.push(s);
  // 새김 변경권: 말린 두루마리와 붉은 봉인
  s = new Sprite();
  for (let y = 6; y < 18; y++) for (let x = 4; x < 20; x++) s.set(x, y, PAPER[y === 6 || y === 17 ? 3 : 4], 0, y === 6 ? -0.5 : y === 17 ? 0.5 : 0);
  s.capsule(3, 6, 3, 17, 2, PAPER[3]); s.capsule(20, 6, 20, 17, 2, PAPER[3]);
  for (let x = 7; x < 17; x += 1) if (x % 3) s.set(x, 10, SHADE[3], 0, 0);
  s.blob(15, 15, 3, 3, RED[4]);
  out.push(s);
  // 변경권 조각: 푸른 결정 파편
  s = new Sprite();
  for (let y = 4; y < 21; y++) { const hw = y < 12 ? (y - 4) * 0.6 : (21 - y) * 0.5; for (let x = Math.round(12 - hw); x <= 12 + hw; x++) s.set(x, y, FLAME[x < 12 ? 5 : 3], x < 12 ? -0.5 : 0.5, y < 12 ? -0.3 : 0.3, 40); }
  out.push(s);
  // 동전 주머니
  s = new Sprite();
  s.blob(12, 15, 7, 6, RUST[4]);
  s.capsule(9, 8, 15, 8, 1.5, RUST[3]);
  coin(s, 16, 8, 3.5);
  out.push(s);
  return out;
}

/** 아래 탭 그림 24×24: 상점 · 가방 · 전투 · 검(모루) · 설정(톱니) */
function tabIcons() {
  const out = [];
  // 상점: 줄무늬 차양 아래 좌판
  let s = new Sprite();
  for (let x = 3; x <= 20; x++) for (let y = 4; y <= 8; y++) s.set(x, y, (Math.floor((x - 3) / 3) % 2) ? PAPER[4] : RED[4], 0, -0.4);
  for (let x = 3; x <= 20; x += 3) s.set(x + 1, 9, RED[3], 0, 0.5);
  for (let y = 9; y <= 20; y++) { s.set(4, y, RUST[3], -0.5, 0); s.set(19, y, RUST[3], 0.5, 0); }
  for (let x = 4; x <= 19; x++) for (let y = 15; y <= 17; y++) s.set(x, y, RUST[y === 15 ? 5 : 4], 0, y === 15 ? -0.6 : 0.3);
  coin(s, 9, 13, 2); coin(s, 14, 13, 2);
  out.push(s);
  // 가방: 가죽 주머니와 덮개, 놋 고리
  s = new Sprite();
  s.blob(12, 14, 8, 7, RUST[4]);
  for (let x = 5; x <= 19; x++) for (let y = 8; y <= 12; y++) if (Math.abs(x - 12) <= 7 - (y - 8) * 0.4) s.set(x, y, RUST[5], 0, -0.5);
  s.capsule(8, 6, 16, 6, 1.2, RUST[3]);
  for (let y = 11; y <= 14; y++) for (let x = 11; x <= 13; x++) s.set(x, y, BRONZE[7], 0, 0, 20);
  s.set(12, 12, BRONZE[3], 0, 0);
  out.push(s);
  // 전투: 엇갈린 두 칼
  s = new Sprite();
  for (const d of [1, -1]) {
    for (let t = 0; t < 15; t++) { const x = 12 - d * 8 + d * t, y = 3 + t; s.set(x, y, STEEL[8], -d * 0.5, -0.5, 30); s.set(x + d, y, STEEL[5], d * 0.5, 0.5); }
    const hx = 12 + d * 6, hy = 17;
    s.capsule(hx - d * 2, hy + 2, hx + d * 2, hy - 2, 1, BRONZE[6]);
    s.capsule(hx + d * 1, hy + 1, hx + d * 4, hy + 4, 1, RUST[4]);
  }
  out.push(s);
  // 검: 모루 위 망치(새기기)
  s = new Sprite();
  for (let x = 3; x <= 20; x++) for (let y = 12; y <= 15; y++) s.set(x - (y === 12 && x < 7 ? 0 : 0), y, STONE[y === 12 ? 10 : 7], 0, y === 12 ? -0.7 : 0.2);
  for (let x = 2; x <= 5; x++) s.set(x, 12, STONE[9], -0.5, -0.5);
  for (let x = 9; x <= 15; x++) for (let y = 16; y <= 18; y++) s.set(x, y, STONE[6], 0, 0.3);
  for (let x = 6; x <= 18; x++) for (let y = 19; y <= 21; y++) s.set(x, y, STONE[5], 0, 0.5);
  s.capsule(10, 9, 20, 3, 1, RUST[4]);
  for (let x = 6; x <= 11; x++) for (let y = 7; y <= 10; y++) s.set(x, y, STEEL[7], 0, -0.4);
  s.set(13, 11, FLAME[7], 0, 0, 160); s.set(15, 10, GOLD[7], 0, 0, 160); s.set(11, 11, GOLD[6], 0, 0, 120);
  out.push(s);
  // 설정: 톱니바퀴
  s = new Sprite();
  for (let y = 0; y < 24; y++) for (let x = 0; x < 24; x++) {
    const dx = x - 11.5, dy = y - 11.5, r = Math.hypot(dx, dy), a = Math.atan2(dy, dx);
    const tooth = Math.cos(a * 8) > 0.35 ? 9.5 : 7.2;
    if (r <= tooth && r >= 3.2) s.set(x, y, STEEL[r < 5 ? 4 : 6], dx / 10, dy / 10);
  }
  out.push(s);
  return out;
}

const scene = (/** @type {any} */ app) => ({
  camera: { x: 0, y: 0 },
  enter() {
    const baked = bakeScene({
      seed: 13, view: [W, H], size: [W, H],
      layers: [{ name: 'play', z: Z.SURFACE, parallax: 1, finish: true }],
      stages: [{ name: PART, paint(/** @type {any} */ ctx) {
        const P = ctx.layers.play;
        if (PART === 'mobs') {
          GRUNT_POSES.forEach((p, i) => grunt(p).commit(P, i * CELL, 0, INK));
          WISP_POSES.forEach((p, i) => wisp(p).commit(P, i * CELL, CELL, INK));
          return;
        }
        ledge(P);
        pitLip(P, 64, true);
        pitLip(P, 80, false);
        gateBars(P, 100, 0);
        const c = new Sprite(); coin(c, 0, 0, 5); c.commit(P, 160, 8, INK);
        icons().forEach((s, i) => s.commit(P, i * 24, 172, INK));
        tabIcons().forEach((s, i) => s.commit(P, i * 24, 202, INK));
      } }],
    });
    app.renderer.setEnvironment({
      palette: 'kit',
      sky: { top: hexToLinear(KEY), bottom: hexToLinear(KEY), gain: 1 },
      sun: { dir: [0.55, 0.83], intensity: 1.3, wrap: 0.2, face: 0.45, color: [1.0, 0.9, 0.8] },
      ambient: { near: [0.15, 0.13, 0.18], far: [0.15, 0.13, 0.18] },
      bloom: { halo: 0, enabled: false }, lights: { dither: 0, wobble: 0 }, grade: { dither: 0 },
    });
    app.renderer.preloadPalette('kit');
    app.setLayers(baked);
  },
  render() {},
  inspect: () => ({}),
  boxes: () => [{ name: 'all', x: 0, y: 0, w: W, h: H }],
});

const app = await createApp({ canvas: /** @type {HTMLCanvasElement} */ (document.getElementById('view')), width: W, height: H,
  seed: 13, scenes: { main: scene }, initial: 'main' });
app.start();
