// @ts-check
// 검객 몸과 동작 프레임(pixelcore): 서기 2, 걷기 6, 뛰기 2, 구르기 6, 베기 4, 기술 준비 2, 기술 1, 맞음 1, 기절 2, 쓰러짐 1.
// 줄 0 = 나(푸른 망토), 줄 1 = 적 검객(붉은 망토, 흰 머리, 가면). 칸 96×96, 오른쪽을 본다.
// 검은 그리지 않는다: Godot이 손 자리(swordsman_meta.mjs → frames.json)에 짜 맞춘 검을 각도대로 든다.
// 몸은 관절 사이 둥근 막대(면 방향 있음)로 그리고, 빛은 엔진의 해가 계산한다. 바탕은 열쇠색.
import { createApp, setFrame, bakeScene, Z, rampFrom, buildPalette, registerPalette, hexToLinear } from './engine/pixelcore.js';
import { Sprite } from './px_sprite.js';
import { CELL, solve, frames } from './swordsman_pose.js';

// 소프트웨어 GL에서 한 번에 다 그리면 느려서 ?part=0|1|2 로 9칸씩 나눠 굽는다(자른 뒤 이어 붙임).
const ALL = frames();
const PARTS = 3, PER = Math.ceil(ALL.length / PARTS);
const PART = Number(new URLSearchParams(globalThis.location?.search ?? '').get('part') ?? 0);
const FR = ALL.slice(PART * PER, PART * PER + PER);
const W = PER * CELL, H = CELL * 2;
setFrame(W, H);

const SKIN = rampFrom([0x2a140e, 0x7a4632, 0xc88a64, 0xf4cca4], 9);
const PALE = rampFrom([0x1a1a22, 0x5a5a6a, 0xa8a8b4, 0xe8e8f0], 9);
const BLUE = rampFrom([0x0a1424, 0x1e3a5c, 0x3a6a94, 0x7aaed0], 10);
const RED = rampFrom([0x1a0408, 0x5a1020, 0x9a2232, 0xd8606a], 10);
const DARK = rampFrom([0x0a0a10, 0x24242e, 0x44445a, 0x76768e], 9);
const LEATHER = rampFrom([0x140a06, 0x3e2416, 0x6e4426, 0xa8744a], 9);
const HAIR_B = rampFrom([0x0e0806, 0x3a2216, 0x6a4028], 7);
const HAIR_W = rampFrom([0x2a2a34, 0x8a8a9a, 0xe0e0ea], 7);
const SCARF = rampFrom([0x2a0606, 0x8a1a14, 0xe0442c, 0xffa070], 9);
const GOLD = rampFrom([0x2a1806, 0x8a6018, 0xe0b040], 7);
const INK = 0x0c0c12, KEY = 0xff00ff, EYE = 0xff3040;
registerPalette('man', buildPalette({ ramps: [SKIN, PALE, BLUE, RED, DARK, LEATHER, HAIR_B, HAIR_W, SCARF, GOLD], colors: [INK, KEY, EYE] }));

const LOOKS = [
  { cloak: BLUE, tunic: DARK, skin: SKIN, hair: HAIR_B, scarf: SCARF, mask: false },
  { cloak: RED, tunic: DARK, skin: PALE, hair: HAIR_W, scarf: GOLD, mask: true },
];

/** @param {any} pose @param {any} look */
function body(pose, look) {
  const s = new Sprite();
  const { J } = solve(pose);
  const mid = (/** @type {number[]} */ r, k = 0.55) => r[Math.round((r.length - 1) * k)];
  const back = (/** @type {number[]} */ r) => mid(r, 0.38);
  // 뒤 팔·뒤 다리(어둡게)
  s.capsule(J.shB.x, J.shB.y, J.elbowB.x, J.elbowB.y, 2.4, back(look.cloak));
  s.capsule(J.elbowB.x, J.elbowB.y, J.handB.x, J.handB.y, 2.1, back(look.cloak));
  s.blob(J.handB.x, J.handB.y, 2, 2, back(LEATHER));
  s.capsule(J.hip.x, J.hip.y, J.kneeB.x, J.kneeB.y, 3.2, back(look.tunic));
  s.capsule(J.kneeB.x, J.kneeB.y, J.footB.x, J.footB.y, 2.8, back(look.tunic));
  s.blob(J.footB.x + 1.5, J.footB.y, 3.5, 2.2, back(LEATHER));
  // 망토 자락: 어깨 뒤에서 엉덩이 뒤로
  const fx = J.hip.x - J.shoulder.x, fy = J.hip.y - J.shoulder.y, fl = Math.hypot(fx, fy) || 1;
  const bx = -fy / fl, by = fx / fl;   // 몸 뒤쪽(오른쪽을 보면 왼쪽)
  for (let i = 0; i <= 6; i++) {
    const t = i / 6;
    const px = J.shoulder.x + fx * t * 1.15 + bx * (3 + t * 4), py = J.shoulder.y + fy * t * 1.15 + by * (3 + t * 4);
    s.capsule(px, py, px - bx * 3, py - by * 3, 3 + t * 1.5, mid(look.cloak, 0.45));
  }
  // 몸통·허리띠
  s.capsule(J.hip.x, J.hip.y, J.shoulder.x, J.shoulder.y, 5.2, mid(look.tunic));
  s.capsule(J.hip.x, J.hip.y - 1, J.hip.x + (J.shoulder.x - J.hip.x) * 0.12, J.hip.y + (J.shoulder.y - J.hip.y) * 0.12 - 1, 5.4, mid(LEATHER));
  s.capsule(J.shoulder.x - bx * 1, J.shoulder.y - by * 1, J.shoulder.x + (J.hip.x - J.shoulder.x) * 0.3, J.shoulder.y + (J.hip.y - J.shoulder.y) * 0.3, 5.6, mid(look.cloak));
  // 머리: 얼굴, 머리칼(뒤·위), 목도리
  s.blob(J.head.x, J.head.y, 5.6, 6, mid(look.skin));
  const hx = J.head.x - J.neck.x, hy = J.head.y - J.neck.y, hl = Math.hypot(hx, hy) || 1;
  const ux = hx / hl, uy = hy / hl;   // 머리 위쪽
  const fx2 = -uy, fy2 = ux;          // 얼굴 앞쪽(오른쪽)
  for (let a = -1; a <= 1; a += 0.25) {
    s.blob(J.head.x + ux * 3 - fx2 * (2 + a), J.head.y + uy * 3 - fy2 * (2 + a), 4.6, 3.6, mid(look.hair));
  }
  s.blob(J.head.x - fx2 * 4.5 - ux * 1, J.head.y - fy2 * 4.5 - uy * 1, 3, 4, mid(look.hair));
  const ex = J.head.x + fx2 * 3 + ux * 0.5, ey = J.head.y + fy2 * 3 + uy * 0.5;
  if (look.mask) {
    for (let k = -1; k <= 2; k++) s.set(J.head.x + fx2 * k + ux * 0.5, J.head.y + fy2 * k + uy * 0.5, DARK[2], 0, 0);
    s.set(ex, ey, EYE, 0, 0, 120);
  } else s.set(ex, ey, INK, 0, 0);
  s.capsule(J.neck.x - fx2 * 1, J.neck.y - fy2 * 1, J.neck.x + fx2 * 2, J.neck.y + fy2 * 2, 2.8, mid(look.scarf));
  s.capsule(J.neck.x - fx2 * 2, J.neck.y - fy2 * 2, J.neck.x - fx2 * 8 - ux * 3, J.neck.y - fy2 * 8 - uy * 3 + 4, 1.6, mid(look.scarf, 0.45));
  // 앞 다리·앞 팔(검 쥔 손)
  s.capsule(J.hip.x, J.hip.y, J.kneeF.x, J.kneeF.y, 3.3, mid(look.tunic, 0.62));
  s.capsule(J.kneeF.x, J.kneeF.y, J.footF.x, J.footF.y, 2.9, mid(look.tunic, 0.62));
  s.blob(J.footF.x + 1.5, J.footF.y, 3.6, 2.3, mid(LEATHER));
  s.capsule(J.shF.x, J.shF.y, J.elbowF.x, J.elbowF.y, 2.5, mid(look.cloak, 0.62));
  s.capsule(J.elbowF.x, J.elbowF.y, J.handF.x, J.handF.y, 2.2, mid(look.cloak, 0.62));
  s.blob(J.handF.x, J.handF.y, 2.3, 2.3, mid(LEATHER, 0.7));
  return s;
}

const scene = (/** @type {any} */ app) => ({
  camera: { x: 0, y: 0 },
  enter() {
    const baked = bakeScene({
      seed: 9, view: [W, H], size: [W, H],
      layers: [{ name: 'play', z: Z.SURFACE, parallax: 1, finish: true }],
      stages: [{ name: 'men', paint(/** @type {any} */ ctx) {
        const P = ctx.layers.play;
        FR.forEach((f, i) => LOOKS.forEach((look, row) => body(f.pose, look).commit(P, i * CELL, row * CELL, INK)));
      } }],
    });
    app.renderer.setEnvironment({
      palette: 'man',
      sky: { top: hexToLinear(KEY), bottom: hexToLinear(KEY), gain: 1 },
      sun: { dir: [0.55, 0.83], intensity: 1.35, wrap: 0.2, face: 0.45, color: [1.0, 0.92, 0.82] },
      ambient: { near: [0.14, 0.13, 0.16], far: [0.14, 0.13, 0.16] },
      bloom: { halo: 0, enabled: false }, lights: { dither: 0, wobble: 0 }, grade: { dither: 0 },
    });
    app.renderer.preloadPalette('man');
    app.setLayers(baked);
  },
  render() {},
  inspect: () => ({}),
  boxes: () => [{ name: 'idle', x: 0, y: 0, w: CELL, h: CELL }],
});

const app = await createApp({ canvas: /** @type {HTMLCanvasElement} */ (document.getElementById('view')), width: W, height: H,
  seed: 9, scenes: { main: scene }, initial: 'main' });
app.start();
