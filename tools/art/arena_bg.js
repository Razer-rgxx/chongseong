// @ts-check
// 싸움판 배경(pixelcore): 해 질 녘 시계탑 안 같은 어두운 돌 홀, 따뜻한 등불, 톱니바퀴, 그리고 거대한 검들의 그림자.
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

const STONE = rampFrom([0x07070c, 0x1a1a26, 0x34344a, 0x585872, 0x8a8aa2], 12);
const BRONZE = rampFrom([0x100804, 0x3a2410, 0x7a5020, 0xc89040, 0xffe0a0], 11);
const SKY = rampFrom([0x2a1030, 0x7a2a3a, 0xd0583a, 0xf8a050, 0xffe0a0], 12);
const SHADOW = rampFrom([0x060408, 0x140c18, 0x241626], 5);
const LAMP = rampFrom([0x803010, 0xffa040, 0xffe8b0], 6);
const INK = 0x050508, KEY = 0xff00ff;
const WARM = hexToLinear(0xffa850);
const LIT = mixRamps([STONE, BRONZE], [WARM], { fill: [0.08, 0.08, 0.1] });
registerPalette('arena', buildPalette({ ramps: [STONE, BRONZE, SKY, SHADOW, LAMP, ...LIT], colors: [INK, KEY] }));

const R = rng(PART === 'far' ? 31 : 47);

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
  // 벽 앞에 큰 톱니바퀴(반쯤 보임)
  gear(58, 14, BRONZE, 4).commit(P, 20, 70, INK, 0.58);
  gear(40, 11, BRONZE, 3).commit(P, 330, 40, INK, 0.58);
  gear(70, 16, BRONZE, 3).commit(P, 940, 110, INK, 0.58);
  gear(30, 9, BRONZE, 4).commit(P, 620, 250, INK, 0.58);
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
  const PILLARS = [70, 400, 730, 1060];
  for (const px of PILLARS) {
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
  // 바닥 가장자리의 작은 톱니와 사슬 더미
  gear(16, 8, BRONZE, 4).commit(P, 236, GROUND - 4, INK, Z.SURFACE + 0.04);
  gear(11, 7, BRONZE, 3).commit(P, 902, GROUND - 2, INK, Z.SURFACE + 0.04);
}

const LAMPS_NEAR = [235, 565, 895, 1210];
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
