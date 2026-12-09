// @ts-check
// 검객 몸과 동작 프레임(pixelcore): 서기 2, 걷기 6, 뛰기 2, 구르기 6, 베기 4, 기술 준비 2, 기술 1, 맞음 1, 기절 2, 쓰러짐 1.
// 줄마다 한 사람(LOOKS 차례): 0 = 나(주인공: 돌아온 용사 — 맨얼굴, 헝클어진 검은 머리, 긴 검은 코트, 붉은 목도리, 호리호리한 몸),
// 1 = 잿빛 기사(불탄 검은 갑옷, 불씨 금, 재 망토), 2 = 서리 과부(얼음 왕관, 흰 머리, 긴 푸른 옷, 너울),
// 3 = 뼈 성가대(해골, 보라 성가복, 흰 깃, 두건).
// 졸개 무리: 4 = 창병(청동 비늘 갑옷, 청록 깃털 투구, 짧은 청록 겉옷), 5 = 쌍검(검은 몸 싸개, 복면, 긴 붉은 목도리),
// 6 = 궁수(초록 두건 망토, 가죽 옷, 등에 화살통). 칸 96×96, 오른쪽을 본다.
// 검은 그리지 않는다: Godot이 손 자리(swordsman_meta.mjs → frames.json)에 짜 맞춘 검을 각도대로 든다.
// 몸은 관절 사이 둥근 막대(면 방향 있음)로 그리고, 빛은 엔진의 해가 계산한다. 바탕은 열쇠색.
import { createApp, setFrame, bakeScene, Z, rampFrom, buildPalette, registerPalette, hexToLinear } from './engine/pixelcore.js';
import { Sprite } from './px_sprite.js';
import { CELL, solve, frames } from './swordsman_pose.js';

// 소프트웨어 GL에서 한 번에 다 그리면 느려서 ?part=0..PARTS-1 로 5칸씩 나눠 굽는다(자른 뒤 이어 붙임).
const ALL = frames();
const PER = 5, PARTS = Math.ceil(ALL.length / PER);
const PART = Number(new URLSearchParams(globalThis.location?.search ?? '').get('part') ?? 0);
const FR = ALL.slice(PART * PER, PART * PER + PER);

const SKIN = rampFrom([0x2a140e, 0x7a4632, 0xc88a64, 0xf4cca4], 7);
const PALE = rampFrom([0x1a2030, 0x6a7a94, 0xb8c8dc, 0xeef4ff], 7);
const SILVER = rampFrom([0x1c1e28, 0x5c6274, 0xa8b0c4, 0xe8ecf6, 0xffffff], 10);
const GOLD = rampFrom([0x2a1806, 0x8a5a14, 0xd89a30, 0xffd870], 8);
const CRIMSON = rampFrom([0x1a0408, 0x5a0c16, 0xa01824, 0xe0403a], 10);
const HAIR_R = rampFrom([0x2a0606, 0x8a1a10, 0xd8401e, 0xff8a50], 8);
const DARK = rampFrom([0x0a0a10, 0x24242e, 0x44445a, 0x76768e], 8);
const CHAR = rampFrom([0x101014, 0x2e2c32, 0x56525a, 0x8e8890], 8);
const ASH = rampFrom([0x1e1a1c, 0x4e4448, 0x8a7e7c, 0xc8bcb4], 8);
const EMBER = rampFrom([0x5a1404, 0xe05010, 0xffb040, 0xfff0a0], 6);
const ICE = rampFrom([0x0e1c34, 0x2a5a8a, 0x6aa8d8, 0xbce4ff], 9);
const FROST = rampFrom([0x9ad8ff, 0xd8f4ff, 0xffffff], 4);
const HAIR_W = rampFrom([0x2a2a3a, 0x8a94aa, 0xe4ecf8], 6);
const VIOLET = rampFrom([0x120818, 0x3a1a4a, 0x6a2e82, 0xa060c0], 9);
const BONE = rampFrom([0x3a3830, 0x9a9688, 0xe8e6dc, 0xffffff], 7);
const LEATHER = rampFrom([0x140a06, 0x3e2416, 0x6e4426, 0xa8744a], 7);
const BRONZE = rampFrom([0x1e1206, 0x6a4418, 0xb88034, 0xf0c070], 8);
const TEAL = rampFrom([0x061a1c, 0x0e5a5a, 0x22a09a, 0x7ae6d8], 7);
const FOREST = rampFrom([0x08140a, 0x1e4220, 0x3e7a36, 0x8cc070], 8);
const COAT = rampFrom([0x0a0b12, 0x1c1e2c, 0x343a52, 0x5c6684, 0x98a2c0], 9);
const HAIR_K = rampFrom([0x06060c, 0x161a28, 0x2e3650, 0x56648c], 7);
const INK = 0x0c0c12, KEY = 0xff00ff, EYE_R = 0xff3040, EYE_G = 0xffd040, EYE_C = 0x80f0ff, EYE_V = 0xd080ff;
registerPalette('man', buildPalette({
  ramps: [COAT, HAIR_K, SKIN, PALE, SILVER, GOLD, CRIMSON, HAIR_R, DARK, CHAR, ASH, EMBER, ICE, FROST, HAIR_W, VIOLET, BONE, LEATHER, BRONZE, TEAL, FOREST],
  colors: [INK, KEY, EYE_R, EYE_G, EYE_C, EYE_V],
}));

/**
 * 사람마다 다른 것.
 * @typedef {{ name:string, cloak:number[]|null, cape:number, coat:number[], legs:number[], arm:number[], hand:number[], boot:number[],
 *   trim:number[]|null, pauldron:number, head:'hero'|'helm'|'char_helm'|'crown'|'skull'|'plume'|'mask'|'hood', hair:number[]|null, hairLen:number,
 *   eye:number, robe:number[]|null, collar:number[]|null, embers:boolean, veil:number[]|null, quiver?:boolean, scales?:boolean, hero?:boolean }} Look
 */
/** @type {Look[]} */
const LOOKS = [
  { name: 'player', cloak: null, cape: 0, coat: COAT, legs: CHAR, arm: COAT, hand: CHAR, boot: COAT,
    trim: null, pauldron: 0, head: 'hero', hair: HAIR_K, hairLen: 0, eye: EYE_C, robe: null, collar: null, embers: false, veil: null, hero: true },
  { name: 'enemy_ash_knight', cloak: ASH, cape: 1.2, coat: CHAR, legs: CHAR, arm: CHAR, hand: CHAR, boot: CHAR,
    trim: null, pauldron: 3.6, head: 'char_helm', hair: null, hairLen: 0, eye: EYE_R, robe: null, collar: null, embers: true, veil: null },
  { name: 'enemy_frost_widow', cloak: null, cape: 0, coat: ICE, legs: ICE, arm: ICE, hand: PALE, boot: ICE,
    trim: FROST, pauldron: 0, head: 'crown', hair: HAIR_W, hairLen: 12, eye: EYE_C, robe: ICE, collar: null, embers: false, veil: PALE },
  { name: 'enemy_bone_choir', cloak: VIOLET, cape: 0.8, coat: VIOLET, legs: VIOLET, arm: VIOLET, hand: BONE, boot: DARK,
    trim: null, pauldron: 0, head: 'skull', hair: null, hairLen: 0, eye: EYE_V, robe: VIOLET, collar: BONE, embers: false, veil: null },
  { name: 'soldier_spear', cloak: TEAL, cape: 0.7, coat: BRONZE, legs: LEATHER, arm: BRONZE, hand: LEATHER, boot: BRONZE,
    trim: null, pauldron: 3.2, head: 'plume', hair: TEAL, hairLen: 7, eye: EYE_G, robe: null, collar: null, embers: false, veil: null, scales: true },
  { name: 'soldier_twin', cloak: null, cape: 0, coat: DARK, legs: DARK, arm: DARK, hand: LEATHER, boot: DARK,
    trim: null, pauldron: 0, head: 'mask', hair: CRIMSON, hairLen: 11, eye: EYE_R, robe: null, collar: null, embers: false, veil: null },
  { name: 'soldier_archer', cloak: FOREST, cape: 1.1, coat: LEATHER, legs: LEATHER, arm: LEATHER, hand: SKIN, boot: LEATHER,
    trim: null, pauldron: 0, head: 'hood', hair: null, hairLen: 0, eye: EYE_G, robe: null, collar: null, embers: false, veil: null, quiver: true },
];
// 한 번에 7줄을 그리면 소프트웨어 GL이 멈춰서 ?set=0(검객 4줄) / ?set=1(졸개 3줄)로 나눠 굽는다.
const SET = Number(new URLSearchParams(globalThis.location?.search ?? '').get('set') ?? 0);
LOOKS.splice(0, LOOKS.length, ...(SET === 1 ? LOOKS.slice(4) : LOOKS.slice(0, 4)));
const W = PER * CELL, H = CELL * LOOKS.length;
setFrame(W, H);

/** @param {any} pose @param {Look} look @param {number} fi */
function body(pose, look, fi) {
  const s = new Sprite();
  const { J } = solve(pose);
  const mid = (/** @type {number[]} */ r, k = 0.55) => r[Math.round((r.length - 1) * k)];
  const back = (/** @type {number[]} */ r) => mid(r, 0.35);
  const fx = J.hip.x - J.shoulder.x, fy = J.hip.y - J.shoulder.y, fl = Math.hypot(fx, fy) || 1;
  const bx = -fy / fl, by = fx / fl;   // 몸 뒤쪽(오른쪽을 보면 왼쪽)
  const hx = J.head.x - J.neck.x, hy = J.head.y - J.neck.y, hl = Math.hypot(hx, hy) || 1;
  const ux = hx / hl, uy = hy / hl;   // 머리 위쪽
  const fx2 = -uy, fy2 = ux;          // 얼굴 앞쪽(오른쪽)
  const sway = pose.sway ?? 0;
  if (look.hero) return hero(s, J, look, sway, fi, { fx, fy, fl, bx, by, ux, uy, fx2, fy2, mid, back });

  // 망토: 어깨 뒤에서 아래로 길게, 끝으로 갈수록 넓고 뒤로 날림
  if (look.cloak) {
    const n = 9;
    for (let i = 0; i <= n; i++) {
      const t = i / n;
      const reach = look.cape * t;
      const px = J.shoulder.x + fx * reach + bx * (2 + t * 5 * look.cape) + sway * t * 1.5;
      const py = J.shoulder.y + fy * reach + by * (2 + t * 5 * look.cape);
      s.capsule(px, py, px - bx * (3 + t * 2), py - by * (3 + t * 2), 3 + t * 2.2 * look.cape, mid(look.cloak, 0.42 - t * 0.12));
    }
    if (look.trim) {   // 망토 끝단 금 테
      const t = 1, reach = look.cape;
      const px = J.shoulder.x + fx * reach + bx * (2 + 5 * look.cape) + sway * 1.5, py = J.shoulder.y + fy * reach + by * (2 + 5 * look.cape);
      s.capsule(px - bx * 2 - 2, py + 2.5 + look.cape * 1.5, px + 2, py + 2.5 + look.cape * 1.5, 0.7, mid(look.trim, 0.5));
    }
  }
  // 화살통(궁수): 등에 비스듬히, 위로 깃 셋
  if (look.quiver) {
    const qx = J.shoulder.x + bx * 4 + fx * 0.15, qy = J.shoulder.y + by * 4 + fy * 0.15;
    const ex = qx + fx * 0.75 + bx * 1.5, ey = qy + fy * 0.75 + by * 1.5;
    s.capsule(qx - fx * 0.1 + bx * 2, qy - fy * 0.1 + by * 2 - 3, ex, ey, 2.4, mid(LEATHER, 0.45));
    for (const o of [-1.5, 0, 1.5]) {
      const tx = qx + bx * (3 + o) - fx * 0.35, ty = qy + by * (3 + o) - fy * 0.35 - 4;
      s.capsule(qx + bx * (2 + o * 0.5), qy + by * (2 + o * 0.5) - 2, tx, ty, 0.6, mid(BONE, 0.6));
      s.set(tx, ty, mid(CRIMSON, 0.6), 0, -0.5);
    }
  }
  // 머리칼(투구·왕관 뒤로 길게 흩날림): 망토 위, 몸 뒤
  if (look.hair) {
    for (let i = 0; i < look.hairLen; i++) {
      const t = i / Math.max(1, look.hairLen - 1);
      // 깃털(plume)은 정수리에서, 목도리(mask)는 목에서, 머리칼은 뒤통수에서
      const up = look.head === 'plume' ? 5 : look.head === 'mask' ? -5.5 : 0;
      const wide = look.head === 'plume' ? 0.85 : look.head === 'mask' ? 0.7 : 1;
      const px = J.head.x + ux * up - fx2 * (3 + i * 1.1) - ux * (i * 1.3 - 2) + sway * t * (look.head === 'mask' ? 2 : 1);
      const py = J.head.y + uy * up - fy2 * (3 + i * 1.1) - uy * (i * 1.3 - 2);
      s.blob(px, py, (3.6 - t * 1.8) * wide, (3.0 - t * 1.4) * wide, mid(look.hair, 0.66 - t * 0.25));
    }
  }
  // 뒤 팔·뒤 다리(어둡게)
  s.capsule(J.shB.x, J.shB.y, J.elbowB.x, J.elbowB.y, 2.4, back(look.arm));
  s.capsule(J.elbowB.x, J.elbowB.y, J.handB.x, J.handB.y, 2.1, back(look.arm));
  s.blob(J.handB.x, J.handB.y, 2, 2, back(look.hand));
  if (!look.robe) {
    s.capsule(J.hip.x, J.hip.y, J.kneeB.x, J.kneeB.y, 3.2, back(look.legs));
    s.capsule(J.kneeB.x, J.kneeB.y, J.footB.x, J.footB.y, 2.8, back(look.legs));
  }
  s.blob(J.footB.x + 1.5, J.footB.y, 3.5, 2.2, back(look.boot));
  // 긴 옷자락(성가복·드레스): 엉덩이에서 두 발 사이로 퍼진다
  if (look.robe) {
    for (let i = 0; i <= 10; i++) {
      const t = i / 10;
      const ax = J.hip.x + (J.footB.x - J.hip.x) * t, ay = J.hip.y + (J.footB.y - 1 - J.hip.y) * t;
      const cx = J.hip.x + (J.footF.x - J.hip.x) * t, cy = J.hip.y + (J.footF.y - 1 - J.hip.y) * t;
      s.capsule(ax, ay, cx, cy, 3.6 + t * 1.6, mid(look.robe, 0.5 - t * 0.12));
    }
    if (look.trim) s.capsule(J.footB.x - 3, J.footB.y - 2, J.footF.x + 3, J.footF.y - 2, 0.8, mid(look.trim, 0.6));
  }
  // 몸통
  s.capsule(J.hip.x, J.hip.y, J.shoulder.x, J.shoulder.y, 5.2, mid(look.coat, look.coat === SILVER ? 0.45 : 0.55));
  if (look.coat === SILVER || look.coat === CHAR) {
    // 가슴판: 앞쪽이 볼록
    s.blob(J.shoulder.x + (J.hip.x - J.shoulder.x) * 0.35 - bx * 1.2, J.shoulder.y + (J.hip.y - J.shoulder.y) * 0.35 - by * 1.2, 4.4, 5, mid(look.coat, 0.66));
  }
  // 청동 비늘(창병): 몸통 앞에 엇갈린 점
  if (look.scales) {
    for (let r = 0; r < 4; r++) for (let c = 0; c < 2; c++) {
      const t = 0.15 + r * 0.2, o = -1.5 + c * 2.2 + (r % 2) * 1.1;
      s.set(J.shoulder.x + (J.hip.x - J.shoulder.x) * t + bx * o, J.shoulder.y + (J.hip.y - J.shoulder.y) * t + by * o, mid(BRONZE, 0.85), -bx * 0.4, 0.3, 20);
    }
  }
  // 허리띠
  if (!look.robe) {
    const wx = J.hip.x + (J.shoulder.x - J.hip.x) * 0.1, wy = J.hip.y + (J.shoulder.y - J.hip.y) * 0.1;
    s.capsule(wx + bx * 5, wy + by * 5, wx - bx * 5, wy - by * 5, 1.2, look.coat === SILVER ? mid(GOLD, 0.6) : mid(LEATHER, 0.6));
  } else {
    const wx = J.hip.x + (J.shoulder.x - J.hip.x) * 0.25, wy = J.hip.y + (J.shoulder.y - J.hip.y) * 0.25;
    s.capsule(wx + bx * 5, wy + by * 5, wx - bx * 5, wy - by * 5, 0.8, look.trim ? mid(look.trim, 0.5) : mid(look.robe, 0.25));
  }
  if (look.coat === SILVER) {
    // 가슴 가운데 금 십자(주인공 표식)
    const cx = J.shoulder.x + (J.hip.x - J.shoulder.x) * 0.38 - bx * 2.6, cy = J.shoulder.y + (J.hip.y - J.shoulder.y) * 0.38 - by * 2.6;
    for (let k = -2; k <= 2; k++) s.set(cx, cy + k, mid(GOLD, 0.8), -bx * 0.3, 0, 30);
    for (let k = -1; k <= 1; k++) s.set(cx + k, cy - 1, mid(GOLD, 0.8), -bx * 0.3, 0, 30);
    // 짧은 진홍 허리 천
    s.capsule(J.hip.x - bx * 1.5, J.hip.y + 1, J.hip.x - bx * 2 + (J.kneeF.x - J.hip.x) * 0.45, J.hip.y + 1 + (J.kneeF.y - J.hip.y) * 0.45, 2.6, mid(CRIMSON, 0.5));
  }
  // 성가대 흰 깃
  if (look.collar) {
    s.capsule(J.shoulder.x - bx * 1.2 - 2, J.shoulder.y + 1, J.shoulder.x + 2.5, J.shoulder.y + 1, 2.4, mid(look.collar, 0.7));
    s.capsule(J.shoulder.x + 1, J.shoulder.y + 2, J.shoulder.x + (J.hip.x - J.shoulder.x) * 0.45 + 1.5, J.shoulder.y + (J.hip.y - J.shoulder.y) * 0.45, 1.2, mid(look.collar, 0.8));
  }
  // 불씨 금(잿빛 기사): 몸통·다리에 빛나는 점
  if (look.embers) {
    const spots = [[0.2, 1.5], [0.45, -1.2], [0.7, 0.8], [0.3, -2.4]];
    for (const [t, o] of spots) {
      const x = J.shoulder.x + (J.hip.x - J.shoulder.x) * t + bx * o, y = J.shoulder.y + (J.hip.y - J.shoulder.y) * t + by * o;
      s.set(x, y, EMBER[2], 0, 0, 90);
      s.set(x + 1, y + 1, EMBER[1], 0, 0, 60);
    }
    s.set((J.hip.x + J.kneeF.x) / 2 + 1, (J.hip.y + J.kneeF.y) / 2, EMBER[2], 0, 0, 90);
  }

  // 머리
  if (look.head === 'skull') {
    // 두건 + 해골
    s.blob(J.head.x - fx2 * 1 + ux * 0.5, J.head.y - fy2 * 1 + uy * 0.5, 6.6, 7, mid(VIOLET, 0.42));
    s.blob(J.head.x + fx2 * 1.2, J.head.y + fy2 * 1.2, 4.6, 5.2, mid(BONE, 0.7));
    const ex = J.head.x + fx2 * 3 + ux * 0.6, ey = J.head.y + fy2 * 3 + uy * 0.6;
    for (const [a, b] of [[0, 0], [-1, 0], [0, 1], [-1, 1], [-2.5, 0], [-2.5, 1]]) s.mark(ex + fx2 * a - ux * b, ey + fy2 * a - uy * b, INK);
    s.set(ex, ey, look.eye, 0, 0, 140);
    s.set(ex - fx2 * 2.5, ey - fy2 * 2.5, look.eye, 0, 0, 100);
    for (let k = 0; k < 3; k++) s.set(J.head.x + fx2 * (1.5 + k) - ux * 3.2, J.head.y + fy2 * (1.5 + k) - uy * 3.2, k % 2 ? INK : mid(BONE, 0.8), 0, 0);
  } else if (look.head === 'plume') {
    // 둥근 청동 투구 + 얼굴 가리개 + 정수리에서 뒤로 늘어진 청록 깃털(hair가 깃털)
    s.blob(J.head.x, J.head.y, 5.6, 6.2, mid(BRONZE, 0.6));
    s.blob(J.head.x + fx2 * 2.6 - ux * 1.2, J.head.y + fy2 * 2.6 - uy * 1.2, 2.6, 3, mid(SKIN, 0.55));
    s.capsule(J.head.x - fx2 * 5 + ux * 2, J.head.y - fy2 * 5 + uy * 2, J.head.x + fx2 * 5 + ux * 2, J.head.y + fy2 * 5 + uy * 2, 1.1, mid(BRONZE, 0.8));
    for (let k = 0; k <= 3; k++) s.mark(J.head.x + fx2 * k + ux * 0.2, J.head.y + fy2 * k + uy * 0.2, INK);
    s.capsule(J.head.x + fx2 * 3 - ux * 1, J.head.y + fy2 * 3 - uy * 1, J.head.x + fx2 * 3 - ux * 4, J.head.y + fy2 * 3 - uy * 4, 0.8, mid(BRONZE, 0.75));
    s.set(J.head.x + fx2 * 2 + ux * 0.2, J.head.y + fy2 * 2 + uy * 0.2, look.eye, 0, 0, 100);
    s.capsule(J.head.x + ux * 5, J.head.y + uy * 5, J.head.x + ux * 7.5 - fx2 * 1, J.head.y + uy * 7.5 - fy2 * 1, 1.4, mid(TEAL, 0.7));
  } else if (look.head === 'mask') {
    // 검은 두건 싸개 + 붉은 눈 틈 + 이마 매듭
    s.blob(J.head.x, J.head.y, 5.2, 5.8, mid(DARK, 0.55));
    for (let k = 0; k <= 4; k++) s.mark(J.head.x + fx2 * (k - 0.5) + ux * 0.8, J.head.y + fy2 * (k - 0.5) + uy * 0.8, k < 2 ? INK : mid(SKIN, 0.55));
    s.set(J.head.x + fx2 * 3 + ux * 0.8, J.head.y + fy2 * 3 + uy * 0.8, look.eye, 0, 0, 150);
    s.set(J.head.x + fx2 * 1.5 + ux * 0.8, J.head.y + fy2 * 1.5 + uy * 0.8, look.eye, 0, 0, 90);
    s.blob(J.head.x - fx2 * 4.5 + ux * 2, J.head.y - fy2 * 4.5 + uy * 2, 1.6, 1.6, mid(CRIMSON, 0.6));
  } else if (look.head === 'hood') {
    // 뾰족한 초록 두건, 그늘진 얼굴에 눈만
    s.blob(J.head.x - fx2 * 0.5, J.head.y - fy2 * 0.5, 6.2, 6.8, mid(FOREST, 0.5));
    s.capsule(J.head.x - fx2 * 3 + ux * 4, J.head.y - fy2 * 3 + uy * 4, J.head.x - fx2 * 7 + ux * 5.5, J.head.y - fy2 * 7 + uy * 5.5, 1.6, mid(FOREST, 0.45));
    s.blob(J.head.x + fx2 * 2.4 - ux * 0.5, J.head.y + fy2 * 2.4 - uy * 0.5, 3, 3.6, mid(DARK, 0.3));
    s.set(J.head.x + fx2 * 3.4 + ux * 0.4, J.head.y + fy2 * 3.4 + uy * 0.4, look.eye, 0, 0, 120);
    s.set(J.head.x + fx2 * 1.8 + ux * 0.4, J.head.y + fy2 * 1.8 + uy * 0.4, look.eye, 0, 0, 80);
  } else if (look.head === 'crown') {
    s.blob(J.head.x, J.head.y, 5.4, 6, mid(PALE, 0.7));
    // 너울(뒤로 늘어진 천)
    if (look.veil) for (let i = 0; i < 7; i++) {
      const t = i / 6;
      s.blob(J.head.x - fx2 * (3.5 + i * 0.9) + ux * (2 - i * 1.8) + sway * t, J.head.y - fy2 * (3.5 + i * 1.0) + uy * (2 - i * 1.8), 2.8, 2.4, mid(look.veil, 0.85 - t * 0.2));
    }
    for (let a = -1; a <= 1; a += 0.5) s.blob(J.head.x + ux * 3 - fx2 * (1.5 + a), J.head.y + uy * 3 - fy2 * (1.5 + a), 4.4, 3.2, mid(HAIR_W, 0.7));
    // 얼음 왕관: 위로 솟은 가시 셋
    for (const o of [-2.5, 0, 2.5]) {
      const bx0 = J.head.x + ux * 5 + fx2 * o, by0 = J.head.y + uy * 5 + fy2 * o;
      const len = o === 0 ? 5 : 3.5;
      s.capsule(bx0, by0, bx0 + ux * len, by0 + uy * len, 0.7, FROST[1]);
      s.set(bx0 + ux * len, by0 + uy * len, FROST[2], 0, 0, 80);
    }
    s.set(J.head.x + fx2 * 3 + ux * 0.5, J.head.y + fy2 * 3 + uy * 0.5, look.eye, 0, 0, 120);
  } else {
    // 투구(은 / 그을린 검정): 둥근 통, 눈 틈, 볏·뿔
    const helm = look.head === 'helm' ? SILVER : CHAR;
    s.blob(J.head.x, J.head.y, 5.8, 6.3, mid(helm, 0.55));
    // 눈 틈(먹선) + 빛나는 눈
    for (let k = -1; k <= 3; k++) s.mark(J.head.x + fx2 * k + ux * 0.6, J.head.y + fy2 * k + uy * 0.6, INK);
    s.set(J.head.x + fx2 * 3 + ux * 0.6, J.head.y + fy2 * 3 + uy * 0.6, look.eye, 0, 0, 130);
    if (look.head === 'helm') {
      // 금 테 + 앞으로 뾰족한 턱 + 뒤로 휜 뿔 둘
      for (let k = -4; k <= 4; k++) s.set(J.head.x + fx2 * k - ux * 2.6, J.head.y + fy2 * k - uy * 2.6, mid(GOLD, 0.6), 0, 0.4);
      s.capsule(J.head.x + fx2 * 4, J.head.y + fy2 * 4 - uy * 1.5, J.head.x + fx2 * 6.5 - ux * 2, J.head.y + fy2 * 6.5 - uy * 2, 1, mid(SILVER, 0.75));
      for (const o of [1.5, -1.5]) {
        const rx = J.head.x + ux * 4.5 + fx2 * o, ry = J.head.y + uy * 4.5 + fy2 * o;
        const tx = rx + ux * 4 - fx2 * 5.5, ty = ry + uy * 4 - fy2 * 5.5;
        s.capsule(rx, ry, tx, ty, 1.1, mid(SILVER, o > 0 ? 0.8 : 0.55));
        s.set(tx, ty, mid(GOLD, 0.8), 0, -0.5, 20);
      }
    } else {
      // 납작한 위판 + 금 간 불씨
      s.capsule(J.head.x - fx2 * 5 + ux * 5, J.head.y - fy2 * 5 + uy * 5, J.head.x + fx2 * 5 + ux * 5, J.head.y + fy2 * 5 + uy * 5, 1.2, mid(CHAR, 0.45));
      s.set(J.head.x - fx2 * 2 + ux * 3, J.head.y - fy2 * 2 + uy * 3, EMBER[2], 0, 0, 90);
      // 뒤로 늘어진 재 연기 깃
      for (let i = 0; i < 5; i++) s.blob(J.head.x - fx2 * (5 + i * 1.6) + ux * (4 - i), J.head.y - fy2 * (5 + i * 1.6) + uy * (4 - i) + sway * i * 0.2, 1.8, 1.4, mid(ASH, 0.5 - i * 0.06));
    }
  }

  // 앞 다리
  if (!look.robe) {
    s.capsule(J.hip.x, J.hip.y, J.kneeF.x, J.kneeF.y, 3.3, mid(look.legs, 0.62));
    s.capsule(J.kneeF.x, J.kneeF.y, J.footF.x, J.footF.y, 2.9, mid(look.legs, 0.62));
    if (look.trim && look.legs === SILVER) s.blob(J.kneeF.x + 0.5, J.kneeF.y, 2, 2, mid(GOLD, 0.6));
  }
  s.blob(J.footF.x + 1.5, J.footF.y, 3.6, 2.3, mid(look.boot, 0.62));
  // 어깨 갑옷(크고 둥글게, 금 테)
  if (look.pauldron > 0) {
    s.blob(J.shF.x - 0.5, J.shF.y - 0.5, look.pauldron, look.pauldron * 0.85, mid(look.coat, 0.72));
    if (look.trim) {
      for (let a = 0.2; a < Math.PI * 0.95; a += 0.22) {
        s.set(J.shF.x - 0.5 + Math.cos(a) * look.pauldron, J.shF.y - 0.5 + Math.sin(a) * look.pauldron * 0.85, mid(look.trim, 0.65), Math.cos(a) * 0.6, Math.sin(a) * 0.6);
      }
    }
    if (look.embers) s.set(J.shF.x, J.shF.y - 1, EMBER[2], 0, 0, 90);
  }
  // 앞 팔(검 쥔 손)
  s.capsule(J.shF.x, J.shF.y, J.elbowF.x, J.elbowF.y, 2.5, mid(look.arm, 0.62));
  s.capsule(J.elbowF.x, J.elbowF.y, J.handF.x, J.handF.y, 2.2, mid(look.arm, 0.62));
  if (look.trim && look.arm === SILVER) s.blob((J.elbowF.x + J.handF.x) / 2, (J.elbowF.y + J.handF.y) / 2, 2.4, 1.6, mid(GOLD, 0.55));
  s.blob(J.handF.x, J.handF.y, 2.3, 2.3, mid(look.hand, 0.7));
  return s;
}

/**
 * 주인공(돌아온 용사): 호리호리하고 다리가 긴 몸, 맨얼굴에 날카로운 눈, 헝클어진 검은 머리,
 * 무릎까지 오는 긴 검은 코트(뒷자락이 날림), 목에 감아 뒤로 흩날리는 붉은 목도리, 검은 장갑·장화.
 * @param {Sprite} s @param {any} J @param {Look} look @param {number} sway @param {number} fi @param {any} v
 */
function hero(s, J, look, sway, fi, v) {
  const { fx, fy, fl, bx, by, ux, uy, fx2, fy2, mid, back } = v;
  const dx = fx / fl, dy = fy / fl;                       // 어깨 → 엉덩이 방향
  const H = J.head, N = J.neck;
  const wave = (/** @type {number} */ i) => Math.sin(i * 1.2 + fi * 1.7) * 0.7;
  // 붉은 목도리 꼬리: 목 뒤에서 뒤로 흩날린다(몸 뒤)
  for (let i = 0; i <= 7; i++) {
    const t = i / 7;
    const x = J.shoulder.x - fx2 * (1.5 + i * 0.9) + dx * i * 1.3 + bx * sway * t * 1.2 + fx2 * wave(i) * t * 0, y = J.shoulder.y - fy2 * (1.5 + i * 0.9) + dy * i * 1.3 + by * sway * t * 1.2 + wave(i) * t * 0.6;
    s.capsule(x, y, x - fx2 * 0.8, y - fy2 * 0.8, 1.6 - t * 0.5, mid(CRIMSON, 0.6 - t * 0.15));
  }
  // 코트 뒷자락: 허리 뒤에서 무릎 아래까지, 끝이 뒤로 날린다
  const kneeMid = { x: (J.kneeF.x + J.kneeB.x) / 2, y: (J.kneeF.y + J.kneeB.y) / 2 };
  const tail = { x: kneeMid.x + bx * (4 + Math.abs(sway) * 1.3) + dx * 3, y: kneeMid.y + by * (4 + Math.abs(sway) * 1.3) + dy * 3 };
  for (let i = 0; i <= 8; i++) {
    const t = i / 8;
    const ax = J.hip.x + bx * 2.6 - dx * 3 + (tail.x - J.hip.x - bx * 2.6 + dx * 3) * t, ay = J.hip.y + by * 2.6 - dy * 3 + (tail.y - J.hip.y - by * 2.6 + dy * 3) * t;
    s.capsule(ax, ay, ax - bx * (2.5 + t * 1.5), ay - by * (2.5 + t * 1.5), 2.2 + t * 1.2, mid(COAT, 0.42 - t * 0.08));
  }
  // 뒤 팔·뒤 다리(어둡게)
  s.capsule(J.shB.x, J.shB.y, J.elbowB.x, J.elbowB.y, 2.0, back(COAT));
  s.capsule(J.elbowB.x, J.elbowB.y, J.handB.x, J.handB.y, 1.8, back(COAT));
  s.blob(J.handB.x, J.handB.y, 1.8, 1.8, back(CHAR));
  s.capsule(J.hip.x, J.hip.y, J.kneeB.x, J.kneeB.y, 2.7, back(CHAR));
  s.capsule(J.kneeB.x, J.kneeB.y, J.footB.x, J.footB.y, 2.3, back(CHAR));
  const bootB = { x: J.kneeB.x + (J.footB.x - J.kneeB.x) * 0.45, y: J.kneeB.y + (J.footB.y - J.kneeB.y) * 0.45 };
  s.capsule(bootB.x, bootB.y, J.footB.x, J.footB.y, 2.5, mid(COAT, 0.15));
  s.blob(J.footB.x + 1.5, J.footB.y, 3.3, 2, mid(COAT, 0.15));
  // 코트 앞자락(앞 다리 뒤): 허리 앞에서 허벅지 중간까지
  s.capsule(J.hip.x - bx * 1.5, J.hip.y - by * 1.5, J.hip.x + (J.kneeF.x - J.hip.x) * 0.6 - bx * 1, J.hip.y + (J.kneeF.y - J.hip.y) * 0.6 - by * 1, 2.4, mid(COAT, 0.5));
  // 몸통: 어깨는 넓고 허리는 가늘게(코트)
  for (let i = 0; i < 6; i++) {
    const t0 = i / 6, t1 = (i + 1) / 6;
    const r = 4.4 - t0 * 1.3;
    s.capsule(J.shoulder.x + fx * t0, J.shoulder.y + fy * t0, J.shoulder.x + fx * t1, J.shoulder.y + fy * t1, r, mid(COAT, 0.5));
  }
  // 열린 앞섶 사이 셔츠(짙은 회청) 한 줄
  for (let t = 0.12; t <= 0.86; t += 0.06) {
    const r = 4.4 - t * 1.3 - 0.9;
    s.set(J.shoulder.x + fx * t - bx * r, J.shoulder.y + fy * t - by * r, mid(PALE, 0.32), -bx * 0.5, -by * 0.5);
  }
  // 허리띠 + 은 버클
  const wx = J.hip.x - fx * 0.12, wy = J.hip.y - fy * 0.12;
  s.capsule(wx + bx * 3.3, wy + by * 3.3, wx - bx * 3.3, wy - by * 3.3, 0.8, mid(LEATHER, 0.3));
  s.set(wx - bx * 3, wy - by * 3, mid(SILVER, 0.8), -bx * 0.4, 0, 10);
  // 목(맨살) + 목도리 감은 데
  s.capsule(J.shoulder.x, J.shoulder.y, N.x + ux * 1.5, N.y + uy * 1.5, 1.5, mid(SKIN, 0.5));
  s.capsule(J.shoulder.x - fx2 * 1.5 + ux * 0.4, J.shoulder.y - fy2 * 1.5 + uy * 0.4, J.shoulder.x + fx2 * 1.8 + ux * 0.8, J.shoulder.y + fy2 * 1.8 + uy * 0.8, 1.7, mid(CRIMSON, 0.55));
  // 얼굴: 작은 머리, 앞으로 빠진 갸름한 턱
  s.blob(H.x + fx2 * 1.1 - ux * 0.4, H.y + fy2 * 1.1 - uy * 0.4, 3.8, 4.3, mid(SKIN, 0.72));
  s.capsule(H.x + fx2 * 1.0 - ux * 2.4, H.y + fy2 * 1.0 - uy * 2.4, H.x + fx2 * 2.6 - ux * 4.2, H.y + fy2 * 2.6 - uy * 4.2, 1.2, mid(SKIN, 0.68));
  // 머리칼: 정수리와 뒤통수만 덮고, 뒷머리는 목덜미까지
  s.blob(H.x - fx2 * 1.2 + ux * 1.9, H.y - fy2 * 1.2 + uy * 1.9, 4.3, 3.5, mid(HAIR_K, 0.5));
  s.blob(H.x - fx2 * 2.6 - ux * 0.6, H.y - fy2 * 2.6 - uy * 0.6, 2.3, 3.2, mid(HAIR_K, 0.45));
  // 뒤로 뻗친 머리 끝 셋(움직이면 더 날린다)
  for (let i = 0; i < 3; i++) {
    const ox = H.x - fx2 * 3 + ux * (2.6 - i * 1.8), oy = H.y - fy2 * 3 + uy * (2.6 - i * 1.8);
    const tx = ox - fx2 * (2.6 - i * 0.4) + ux * (1.0 - i * 0.7) + sway * 0.5, ty = oy - fy2 * (2.6 - i * 0.4) + uy * (1.0 - i * 0.7);
    s.capsule(ox, oy, tx, ty, 1.0 - i * 0.15, mid(HAIR_K, 0.55));
  }
  // 위로 선 머리 끝 둘
  for (const o of [-1.6, 0.6]) s.capsule(H.x + fx2 * o + ux * 4.4, H.y + fy2 * o + uy * 4.4, H.x + fx2 * (o - 1.4) + ux * 6, H.y + fy2 * (o - 1.4) + uy * 6, 0.7, mid(HAIR_K, 0.62));
  // 앞머리: 이마를 덮고 눈썹 위까지 삐죽하게
  for (const [o, l] of [[0.6, 2.8], [1.8, 3.2], [3.0, 2.2]]) {
    const ax = H.x + fx2 * o + ux * 3.6, ay = H.y + fy2 * o + uy * 3.6;
    s.capsule(ax, ay, ax + fx2 * 1.1 - ux * l, ay + fy2 * 1.1 - uy * l, 0.8, mid(HAIR_K, 0.62));
  }
  // 눈: 가늘고 날카롭게(먹선 둘, 눈꼬리 올라감) + 차가운 빛 한 점
  const ex = H.x + fx2 * 2.5 - ux * 0.1, ey = H.y + fy2 * 2.5 - uy * 0.1;
  s.mark(ex - fx2 * 0.9 - ux * 0.3, ey - fy2 * 0.9 - uy * 0.3, INK);
  s.mark(ex, ey, INK);
  s.set(ex + fx2 * 0.9 + ux * 0.5, ey + fy2 * 0.9 + uy * 0.5, look.eye, 0, 0, 70);
  // 코끝·입 그늘
  s.set(H.x + fx2 * 4.4 - ux * 1.4, H.y + fy2 * 4.4 - uy * 1.4, mid(SKIN, 0.7), 0.6, 0);
  s.set(H.x + fx2 * 2.9 - ux * 3.0, H.y + fy2 * 2.9 - uy * 3.0, mid(SKIN, 0.35), 0, 0);
  // 귀
  s.set(H.x - fx2 * 0.4 - ux * 0.6, H.y - fy2 * 0.4 - uy * 0.6, mid(SKIN, 0.5), -fx2 * 0.4, 0);
  // 앞 다리: 짙은 바지 + 무릎 아래 긴 장화
  s.capsule(J.hip.x, J.hip.y, J.kneeF.x, J.kneeF.y, 2.8, mid(CHAR, 0.5));
  s.capsule(J.kneeF.x, J.kneeF.y, J.footF.x, J.footF.y, 2.4, mid(CHAR, 0.5));
  const bootF = { x: J.kneeF.x + (J.footF.x - J.kneeF.x) * 0.4, y: J.kneeF.y + (J.footF.y - J.kneeF.y) * 0.4 };
  s.capsule(bootF.x, bootF.y, J.footF.x, J.footF.y, 2.6, mid(COAT, 0.3));
  s.blob(J.footF.x + 1.5, J.footF.y, 3.4, 2.1, mid(COAT, 0.3));
  // 앞 팔: 코트 소매, 소맷부리 접힘, 검은 장갑
  s.capsule(J.shF.x, J.shF.y, J.elbowF.x, J.elbowF.y, 2.1, mid(COAT, 0.62));
  s.capsule(J.elbowF.x, J.elbowF.y, J.handF.x, J.handF.y, 1.9, mid(COAT, 0.62));
  const cuff = { x: J.elbowF.x + (J.handF.x - J.elbowF.x) * 0.72, y: J.elbowF.y + (J.handF.y - J.elbowF.y) * 0.72 };
  s.blob(cuff.x, cuff.y, 2.2, 2.2, mid(COAT, 0.75));
  s.blob(J.handF.x, J.handF.y, 2, 2, mid(CHAR, 0.35));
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
        FR.forEach((f, i) => LOOKS.forEach((look, row) => body(f.pose, look, PART * PER + i).commit(P, i * CELL, row * CELL, INK)));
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
