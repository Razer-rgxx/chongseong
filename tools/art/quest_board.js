// @ts-check
// 용병 의뢰판(pixelcore): 전투 탭 맨 위. 나무 판에 지역 의뢰서가 핀으로 꽂혀 있고 하나를 골라 그 지역으로 간다.
//   ?part=board   328×224: 두꺼운 통나무 틀(쇠 징), 안쪽 세로 널판, 위 가운데 이름패(글은 Godot이 쓴다), 땅에 박힌 다리 둘.
//                 의뢰서 자리(이 판 좌표, Godot scripts/ui/quest_board.gd와 같게): 위 줄 x 30·134·238, y 30 / 아래 줄 x 82·186, y 112.
//   ?part=posters 300×76: 의뢰서 5장(60×76, 왼쪽부터 시련·탑·끝없는 무리·턴제·성문 지키기). 찢긴 가장자리 누런 종이, 위 가운데 붉은 핀.
//                 y 3~11 별 자리(빈칸), y 12~46 먹 그림(지역), y 48~73 글 자리(빈칸, Godot이 지역 이름을 쓴다).
// 종이·나무는 면 방향만 적고 해가 밝기를 계산한다. 먹 그림은 빛을 받지 않는 먹(mark).
// 자르기: python3 tools/art/slice_quest.py <board.png> <posters.png> <저장소 뿌리>
import { createApp, setFrame, bakeScene, Z, rampFrom, buildPalette, registerPalette, hexToLinear } from './engine/pixelcore.js';
import { Sprite, rng } from './px_sprite.js';

const Q = new URLSearchParams(globalThis.location?.search ?? '');
const PART = Q.get('part') === 'posters' ? 'posters' : 'board';
const W = PART === 'board' ? 328 : 300, H = PART === 'board' ? 224 : 76;
setFrame(W, H);

const WOOD = rampFrom([0x140a04, 0x3a2210, 0x6a4222, 0x9a683a, 0xc8945a, 0xe8bc80], 12);
const PLANK = rampFrom([0x1c1008, 0x3e2814, 0x604024, 0x806040], 8);
const IRON = rampFrom([0x0c0c12, 0x2a2c36, 0x555a68, 0x9098a8], 7);
const PAPER = rampFrom([0x6a5232, 0xb89c6a, 0xe0caa0, 0xfaf0d6], 9);
const INKR = rampFrom([0x1a1008, 0x3a2414, 0x5a3a20], 4);
const RED = rampFrom([0x3a0608, 0x8a1418, 0xd03a30, 0xff8a70], 6);
const GRASS = rampFrom([0x0c1a08, 0x24461a, 0x4a7a30, 0x86b850], 7);
const INK = 0x0a0806, KEY = 0xff00ff;
registerPalette('quest', buildPalette({ ramps: [WOOD, PLANK, IRON, PAPER, INKR, RED, GRASS], colors: [INK, KEY] }));
const R = rng(PART === 'board' ? 7 : 19);
const mid = (/** @type {number[]} */ r, k = 0.55) => r[Math.max(0, Math.min(r.length - 1, Math.round((r.length - 1) * k)))];

/** 둥근 통나무 결 막대: 가로(h=true)면 위아래가, 세로면 좌우가 둥글다. 나뭇결 줄과 옹이. */
function beam(/** @type {Sprite} */ s, /** @type {number} */ x0, /** @type {number} */ y0, /** @type {number} */ w, /** @type {number} */ h, /** @type {boolean} */ horiz) {
  for (let y = y0; y < y0 + h; y++) for (let x = x0; x < x0 + w; x++) {
    const u = horiz ? (y - y0 + 0.5) / h * 2 - 1 : (x - x0 + 0.5) / w * 2 - 1;
    const along = horiz ? x : y;
    const grain = Math.sin(along * 0.23 + (horiz ? y : x) * 1.7) > 0.86;
    s.set(x, y, grain ? mid(WOOD, 0.35) : mid(WOOD, 0.62 - Math.abs(u) * 0.12), horiz ? 0 : u * 0.75, horiz ? u * 0.75 : 0);
  }
}

/** 쇠 징: 네모 머리, 위가 밝은 볼록 면. */
function stud(/** @type {Sprite} */ s, /** @type {number} */ x, /** @type {number} */ y) {
  for (let dy = -2; dy <= 2; dy++) for (let dx = -2; dx <= 2; dx++) s.set(x + dx, y + dy, mid(IRON, Math.abs(dx) === 2 || Math.abs(dy) === 2 ? 0.45 : 0.7), dx * 0.3, dy * 0.3);
}

function board() {
  const s = new Sprite();
  // 다리 둘(땅까지)
  for (const lx of [12, 300]) beam(s, lx, 18, 16, 202, false);
  // 안쪽 널판(세로, 판마다 조금 다른 색, 틈은 어둡게)
  for (let x = 20; x < 308; x++) for (let y = 24; y < 198; y++) {
    const p = Math.floor((x - 20) / 24), fx = (x - 20) % 24;
    const seam = fx === 0;
    const tone = 0.5 + ((p * 37) % 3) * 0.08 + (Math.sin(y * 0.15 + p * 3) > 0.9 ? -0.12 : 0);
    s.set(x, y, seam ? PLANK[0] : mid(PLANK, tone), seam ? 0 : (fx < 2 ? -0.4 : fx > 21 ? 0.4 : 0), 0.05);
  }
  // 틀: 위·아래 가로 통나무, 좌우 세로
  beam(s, 8, 12, 312, 14, true);
  beam(s, 8, 194, 312, 12, true);
  beam(s, 8, 12, 14, 194, false);
  beam(s, 306, 12, 14, 194, false);
  for (let x = 16; x <= 312; x += 12) { stud(s, x, 19); stud(s, x, 200); }
  for (let y = 31; y <= 190; y += 12) { stud(s, 15, y); stud(s, 313, y); }
  // 이름패: 위 가운데, 둥근 모서리 판 + 깎은 테 + 양끝 쇠 모서리
  const px0 = 104, px1 = 224, py0 = 0, py1 = 26;
  for (let y = py0; y <= py1; y++) for (let x = px0; x <= px1; x++) {
    const cut = (x - px0 < 6 && y - py0 < 6 - (x - px0)) || (px1 - x < 6 && y - py0 < 6 - (px1 - x)) || (x - px0 < 6 && py1 - y < 6 - (x - px0)) || (px1 - x < 6 && py1 - y < 6 - (px1 - x));
    if (cut) continue;
    const edge = x - px0 < 3 || px1 - x < 3 || y - py0 < 3 || py1 - y < 3;
    const groove = !edge && (x - px0 === 4 || px1 - x === 4 || y - py0 === 4 || py1 - y === 4);
    s.set(x, y, groove ? mid(WOOD, 0.3) : mid(WOOD, edge ? 0.6 : 0.78), edge ? (x - px0 < 3 ? -0.6 : px1 - x < 3 ? 0.6 : 0) : 0, edge ? (y - py0 < 3 ? -0.6 : py1 - y < 3 ? 0.6 : 0) : 0);
  }
  for (const cx of [px0 + 3, px1 - 3]) for (let dy = -3; dy <= 3; dy++) for (let dx = -3; dx <= 3; dx++) if (Math.abs(dx) + Math.abs(dy) <= 4) s.set(cx + dx, 13 + dy, mid(IRON, 0.6 + (dy < 0 ? 0.2 : 0)), dx * 0.2, dy * 0.25);
  // 다리 밑 풀
  for (const lx of [12, 300]) for (let k = 0; k < 12; k++) {
    const x = lx - 6 + Math.floor(R() * 28), hgt = 3 + Math.floor(R() * 6);
    for (let i = 0; i < hgt; i++) s.set(x + Math.round(Math.sin(i * 0.8) * 0.8), 223 - i, mid(GRASS, 0.4 + i / hgt * 0.5), 0, -0.5);
  }
  return s;
}

/** 의뢰서 한 장(0..4): 찢긴 가장자리 종이 + 핀 + 먹 그림. */
function poster(/** @type {number} */ k) {
  const s = new Sprite();
  const PR = rng(100 + k * 13);
  const nL = [], nR = [];
  for (let y = 0; y < 76; y++) { nL.push(PR() < 0.25 ? 1 : 0); nR.push(PR() < 0.25 ? 1 : 0); }
  for (let y = 1; y < 76; y++) for (let x = 0; x < 60; x++) {
    if (x < nL[y] || x > 59 - nR[y]) continue;
    if ((y === 1 || y === 75) && PR() < 0.3) continue;
    const curl = y > 66 ? (y - 66) / 10 : 0;
    const tone = 0.68 + (Math.sin(x * 0.9 + y * 0.4) > 0.92 ? -0.12 : 0) - (x < 3 || x > 56 ? 0.08 : 0);
    s.set(x, y, mid(PAPER, tone), (x - 30) / 60 * 0.3, -0.15 + curl * 0.6);
  }
  // 그림 칸 테두리(먹)
  for (let x = 5; x <= 54; x++) { s.mark(x, 12, INKR[1]); s.mark(x, 46, INKR[1]); }
  for (let y = 12; y <= 46; y++) { s.mark(5, y, INKR[1]); s.mark(54, y, INKR[1]); }
  const ink = (/** @type {number} */ x, /** @type {number} */ y, c = INKR[0]) => { if (x > 5 && x < 54 && y > 12 && y < 46) s.mark(x, y, c); };
  const line = (/** @type {number} */ ax, /** @type {number} */ ay, /** @type {number} */ bx, /** @type {number} */ by, c = INKR[0]) => { const n = Math.ceil(Math.max(Math.abs(bx - ax), Math.abs(by - ay))); for (let i = 0; i <= n; i++) ink(Math.round(ax + (bx - ax) * i / n), Math.round(ay + (by - ay) * i / n), c); };
  const fill = (/** @type {number} */ x0, /** @type {number} */ y0, /** @type {number} */ x1, /** @type {number} */ y1, c = INKR[1]) => { for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) ink(x, y, c); };
  const disc = (/** @type {number} */ cx, /** @type {number} */ cy, /** @type {number} */ r, c = INKR[0], ring = false) => { for (let y = -r; y <= r; y++) for (let x = -r; x <= r; x++) { const d = Math.hypot(x, y); if (ring ? Math.abs(d - r) < 0.7 : d <= r) ink(cx + x, cy + y, c); } };
  // 땅 줄
  const ground = () => { for (let x = 6; x < 54; x++) ink(x, 42 + (x % 7 === 0 ? -1 : 0), INKR[1]); };
  switch (k) {
    case 0: { // 서리재(시련): 눈 덮인 봉우리 고개, 바위에 꽂힌 검
      for (let x = 6; x < 54; x++) { const h = 26 + Math.abs(((x * 3) % 34) - 17) * 0.8; ink(x, Math.round(h)); }
      for (let x = 6; x < 54; x++) { const h = 26 + Math.abs(((x * 3) % 34) - 17) * 0.8; if (h < 30) for (let y = Math.round(h); y < h + 2; y++) ink(x, y, INKR[2]); }
      fill(22, 36, 38, 41, INKR[1]); line(21, 41, 39, 41); line(22, 36, 38, 36);
      line(30, 18, 30, 35); line(31, 18, 31, 35, INKR[1]); line(26, 22, 35, 22); fill(29, 15, 32, 17, INKR[0]);
      for (const hx of [10, 46]) { ink(hx, 16, RED[2]); ink(hx + 1, 16, RED[2]); ink(hx - 1, 17, RED[2]); ink(hx + 2, 17, RED[2]); ink(hx, 18, RED[2]); ink(hx + 1, 18, RED[2]); ink(hx + 0.5, 19, RED[2]); }
      ground();
      break;
    }
    case 1: { // 검바위 탑: 높은 탑과 시계
      fill(23, 16, 36, 41, INKR[2]); for (let y = 16; y <= 41; y++) { ink(23, y); ink(36, y); }
      for (let x = 21; x <= 38; x++) ink(x, 15);
      for (const bx of [21, 25, 29, 33, 37]) fill(bx, 12, bx + 1, 14, INKR[0]);
      disc(29.5, 23, 4, INKR[0], true); line(29.5, 23, 29.5, 20); line(29.5, 23, 32, 23);
      for (let y = 30; y <= 41; y += 5) fill(28, y, 31, y + 2, INKR[0]);
      for (let x = 6; x < 54; x++) if (x < 20 || x > 39) ink(x, 38 + Math.round(Math.sin(x * 0.5) * 1.5), INKR[1]);
      ground();
      break;
    }
    case 2: { // 검은벌(끝없는 무리): 들판 가득 투구와 창
      for (let row = 0; row < 3; row++) for (let i = 0; i < 7; i++) {
        const x = 9 + i * 6 + (row % 2) * 3, y = 24 + row * 6;
        disc(x, y, 2, row === 2 ? INKR[0] : INKR[1]);
        line(x + 2, y - 6, x + 2, y + 3, INKR[1]);
        ink(x + 2, y - 7, INKR[0]);
      }
      for (let x = 6; x < 54; x++) ink(x, 40, INKR[1]);
      ink(48, 16, RED[2]); ink(49, 16, RED[2]); ink(48, 17, RED[2]);
      break;
    }
    case 3: { // 구지가하(턴제): 달 아래 엇갈린 두 검
      disc(30, 23, 8, INKR[2], true);
      line(14, 41, 44, 15); line(15, 41, 45, 15, INKR[1]);
      line(46, 41, 16, 15); line(45, 41, 15, 15, INKR[1]);
      line(17, 34, 22, 39); line(43, 34, 38, 39);
      for (let x = 6; x < 54; x++) ink(x, 43 - Math.abs(((x * 2) % 30) - 15) * 0.15, INKR[1]);
      break;
    }
    default: { // 모리내(성문 지키기): 탑 둘 사이 성문, 앞에 포탑, 화살
      fill(10, 22, 17, 41, INKR[2]); fill(33, 22, 40, 41, INKR[2]);
      for (const bx of [10, 14, 33, 37]) fill(bx, 19, bx + 2, 21, INKR[0]);
      fill(17, 26, 33, 41, INKR[1]); for (let x = 20; x <= 30; x++) ink(x, 31 - Math.round(Math.sqrt(Math.max(0, 25 - (x - 25) ** 2)))); fill(21, 32, 29, 41, INKR[0]);
      fill(44, 36, 50, 41, INKR[1]); line(47, 36, 52, 32);
      for (const [ax, ay] of [[40, 16], [46, 20], [36, 14]]) { line(ax, ay, ax - 5, ay + 3, INKR[1]); ink(ax - 6, ay + 4, RED[2]); }
      for (let x = 6; x < 54; x++) ink(x, 43 + (x % 5 === 0 ? 1 : 0), INKR[2]);
      ground();
    }
  }
  // 핀(붉은 구슬 + 그림자)
  for (let dy = -2; dy <= 2; dy++) for (let dx = -2; dx <= 2; dx++) if (Math.hypot(dx, dy) <= 2.3) s.set(30 + dx, 4 + dy, mid(RED, 0.5 + (dx + dy < 0 ? 0.3 : 0)), dx * 0.4, dy * 0.4);
  s.mark(31, 7, INKR[1]);
  return s;
}

const scene = (/** @type {any} */ app) => ({
  camera: { x: 0, y: 0 },
  enter() {
    const baked = bakeScene({
      seed: 5, view: [W, H], size: [W, H],
      layers: [{ name: 'play', z: Z.SURFACE, parallax: 1, finish: true }],
      stages: [{ name: PART, paint(/** @type {any} */ ctx) {
        const P = ctx.layers.play;
        if (PART === 'board') { board().commit(P, 0, 0, INK); return; }
        for (let k = 0; k < 5; k++) poster(k).commit(P, k * 60, 0, INK);
      } }],
    });
    app.renderer.setEnvironment({
      palette: 'quest',
      sky: { top: hexToLinear(KEY), bottom: hexToLinear(KEY), gain: 1 },
      sun: { dir: [0.55, 0.83], intensity: 1.3, wrap: 0.25, face: 0.5, color: [1.0, 0.93, 0.82] },
      ambient: { near: [0.2, 0.18, 0.2], far: [0.2, 0.18, 0.2] },
      bloom: { halo: 0, enabled: false }, lights: { dither: 0, wobble: 0 }, grade: { dither: 0 },
    });
    app.renderer.preloadPalette('quest');
    app.setLayers(baked);
  },
  render() {},
  inspect: () => ({}),
  boxes: () => [{ name: 'all', x: 0, y: 0, w: W, h: H }],
});

const app = await createApp({ canvas: /** @type {HTMLCanvasElement} */ (document.getElementById('view')), width: W, height: H,
  seed: 5, scenes: { main: scene }, initial: 'main' });
app.start();
