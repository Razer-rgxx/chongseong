// @ts-check
// 검객 몸과 동작 프레임(pixelcore): 서기 2, 걷기 6, 뛰기 2, 구르기 6, 베기 4, 기술 준비 2, 기술 1, 맞음 1, 기절 2, 쓰러짐 1.
// 줄마다 한 사람(LOOKS 차례): 0 = 나(주인공 기사: 두툼한 은백 판금, 금 테, 큰 둥근 어깨받이, 금 테 두른 통 투구, 사슬 허리, 붉은 앞천, 해진 보라 망토),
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
// 주인공 기사: 그림자로 갈수록 푸른 보라가 되는 은백 강철, 진한 금, 짙은 보라 망토, 붉은 앞천
const STEEL = rampFrom([0x120f26, 0x2c2a58, 0x56598e, 0x9aa2c8, 0xdfe4f2, 0xffffff], 12);
const GOLDK = rampFrom([0x2e1606, 0x6e3e0e, 0xb27a16, 0xe8b828, 0xfff08a], 9);
const CAPE = rampFrom([0x0c0818, 0x1e1840, 0x352c66, 0x5a4e92, 0x9488c0], 9);
const TABARD = rampFrom([0x2a0410, 0x6e0c1a, 0xb41e26, 0xec4a3c, 0xff9070], 8);
const INK = 0x0c0c12, KEY = 0xff00ff, EYE_R = 0xff3040, EYE_G = 0xffd040, EYE_C = 0x80f0ff, EYE_V = 0xd080ff;
registerPalette('man', buildPalette({
  ramps: [STEEL, GOLDK, CAPE, TABARD, SKIN, PALE, SILVER, GOLD, CRIMSON, HAIR_R, DARK, CHAR, ASH, EMBER, ICE, FROST, HAIR_W, VIOLET, BONE, LEATHER, BRONZE, TEAL, FOREST],
  colors: [INK, KEY, EYE_R, EYE_G, EYE_C, EYE_V],
}));

/**
 * 사람마다 다른 것.
 * @typedef {{ name:string, cloak:number[]|null, cape:number, coat:number[], legs:number[], arm:number[], hand:number[], boot:number[],
 *   trim:number[]|null, pauldron:number, head:'helm'|'char_helm'|'crown'|'skull'|'plume'|'mask'|'hood', hair:number[]|null, hairLen:number,
 *   eye:number, robe:number[]|null, collar:number[]|null, embers:boolean, veil:number[]|null, quiver?:boolean, scales?:boolean, knight?:boolean }} Look
 */
/** @type {Look[]} */
const LOOKS = [
  { name: 'player', cloak: CAPE, cape: 1.6, coat: STEEL, legs: STEEL, arm: STEEL, hand: STEEL, boot: STEEL,
    trim: GOLDK, pauldron: 4.2, head: 'helm', hair: null, hairLen: 0, eye: EYE_R, robe: null, collar: null, embers: false, veil: null, knight: true },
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
// ?set=2: 주인공만 두 배 크기(192칸)로 더 자세히(게임은 반으로 줄여 같은 크기로 그린다).
const SET = Number(new URLSearchParams(globalThis.location?.search ?? '').get('set') ?? 0);
const HI = SET === 2;
LOOKS.splice(0, LOOKS.length, ...(SET === 1 ? LOOKS.slice(4) : HI ? LOOKS.slice(0, 1) : LOOKS.slice(0, 4)));
const OUT = HI ? CELL * 2 : CELL;
const W = PER * OUT, H = OUT * LOOKS.length;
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
  if (look.knight) return knight(s, J, look, sway, HI ? 2 : 1, { fx, fy, fl, bx, by, ux, uy, fx2, fy2, mid, back });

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
 * 주인공 기사: 크고 두툼한 은백 판금(가슴은 통처럼 불룩, 어깨받이는 둥근 큰 판 + 겹판), 허리는 잘록하게 사슬 갑옷과 허리띠,
 * 앞에 늘어진 붉은 앞천, 금 테두리, 얼굴 가리개에 금 테 두른 닫힌 투구(눈 틈에 붉은 빛 한 점), 끝이 해진 짙은 보라 긴 망토.
 * 판마다 흰 반짝임 줄과 보라 그늘, 어두운 이음매로 갈라 장난감처럼 보이지 않게.
 * 좌표는 96칸 기준, K배로 늘려 그린다(K=2: 192칸).
 * @param {Sprite} S @param {any} J @param {Look} look @param {number} sway @param {number} K @param {any} v
 */
function knight(S, J, look, sway, K, v) {
  const { fx, fy, fl, bx, by, ux, uy, fx2, fy2 } = v;
  const dx = fx / fl, dy = fy / fl, ax = -bx, ay = -by;
  const R = (/** @type {number[]} */ r, /** @type {number} */ k) => r[Math.max(0, Math.min(r.length - 1, Math.round((r.length - 1) * k)))];
  const ST = (/** @type {number} */ k) => R(STEEL, k), GD = (/** @type {number} */ k) => R(GOLDK, k);
  const SEAM = R(STEEL, 0.1), SEAM_B = R(STEEL, 0.03);
  const lerp = (/** @type {any} */ p, /** @type {any} */ q, /** @type {number} */ t) => ({ x: p.x + (q.x - p.x) * t, y: p.y + (q.y - p.y) * t });
  const blob = (/** @type {number} */ x, /** @type {number} */ y, /** @type {number} */ rx, /** @type {number} */ ry, /** @type {number} */ c, k = 0.85) => S.blob(x * K, y * K, rx * K, ry * K, c, k);
  const cap = (/** @type {number} */ x0, /** @type {number} */ y0, /** @type {number} */ x1, /** @type {number} */ y1, /** @type {number} */ r, /** @type {number} */ c, k = 0.8) => S.capsule(x0 * K, y0 * K, x1 * K, y1 * K, r * K, c, k);
  const line = (/** @type {number} */ x0, /** @type {number} */ y0, /** @type {number} */ x1, /** @type {number} */ y1, /** @type {number} */ c, e = 0) => {
    const n = Math.ceil(Math.hypot(x1 - x0, y1 - y0) * K * 1.4) + 1;
    for (let i = 0; i <= n; i++) {
      const x = (x0 + (x1 - x0) * i / n) * K, y = (y0 + (y1 - y0) * i / n) * K;
      const old = S.px.get(`${Math.round(x)},${Math.round(y)}`);
      S.set(x, y, c, old ? old.nx : 0, old ? old.ny : 0, e);
    }
  };
  const L = (/** @type {any} */ p, /** @type {any} */ q, /** @type {number} */ c, e = 0) => line(p.x, p.y, q.x, q.y, c, e);
  const dot = (/** @type {number} */ x, /** @type {number} */ y, /** @type {number} */ c, e = 0) => line(x, y, x, y, c, e);
  const fr = (/** @type {any} */ o, /** @type {number} */ vx, /** @type {number} */ vy) => {
    const l = Math.hypot(vx, vy) || 1, X = vx / l, Y = vy / l, PX = Y, PY = -X;
    return { p: (/** @type {number} */ q, /** @type {number} */ w) => ({ x: o.x + X * q + PX * w, y: o.y + Y * q + PY * w }), X, Y, PX, PY };
  };
  const poly = (/** @type {{x:number,y:number}[]} */ pts, /** @type {number} */ c, nx = 0, ny = 0) => {
    const P = pts.map((q) => ({ x: q.x * K, y: q.y * K }));
    const x0 = Math.floor(Math.min(...P.map((q) => q.x))), x1 = Math.ceil(Math.max(...P.map((q) => q.x)));
    const y0 = Math.floor(Math.min(...P.map((q) => q.y))), y1 = Math.ceil(Math.max(...P.map((q) => q.y)));
    for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
      let inside = false;
      for (let i = 0, j = P.length - 1; i < P.length; j = i++) {
        const A = P[i], B = P[j];
        if ((A.y > y) !== (B.y > y) && x < (B.x - A.x) * (y - A.y) / (B.y - A.y) + A.x) inside = !inside;
      }
      if (inside) S.set(x, y, c, nx, ny);
    }
  };
  /** 둥근 판: 어두운 테 한 칸 → 판 → 빛 쪽(위·앞) 흰 반짝임 호 */
  const plate = (/** @type {number} */ x, /** @type {number} */ y, /** @type {number} */ rx, /** @type {number} */ ry, tone = 0.62, rim = 0.8) => {
    blob(x, y, rx + rim, ry + rim, SEAM);
    blob(x, y, rx, ry, ST(tone));
    for (let a = -2.4; a < -0.9; a += 0.05) dot(x + Math.cos(a) * rx * 0.62, y + Math.sin(a) * ry * 0.62, ST(0.95), 8);
  };
  /** 마디 판(통 모양): 두꺼운 캡슐 + 빛 쪽 줄 + 이음매 둘 */
  const tube = (/** @type {any} */ p, /** @type {any} */ q, /** @type {number} */ r0, /** @type {number} */ r1, tone = 0.62, dark = false) => {
    const F = fr(p, q.x - p.x, q.y - p.y), len = Math.hypot(q.x - p.x, q.y - p.y);
    const r = (r0 + r1) / 2;
    cap(p.x, p.y, q.x, q.y, r + 0.7, dark ? SEAM_B : SEAM);
    cap(p.x, p.y, q.x, q.y, r, ST(dark ? tone * 0.72 : tone));
    for (const t of [0.5]) { const c = F.p(len * t, 0); L({ x: c.x + F.PX * r, y: c.y + F.PY * r }, { x: c.x - F.PX * r, y: c.y - F.PY * r }, dark ? SEAM_B : SEAM); }
    // 빛 쪽(위를 보는 옆) 반짝임 줄
    const sg = (F.PY < 0 || (F.PY === 0 && F.PX < 0)) ? 1 : -1;
    L(F.p(len * 0.12, sg * r0 * 0.55), F.p(len * 0.85, sg * r1 * 0.55), ST(dark ? 0.5 : 0.97), dark ? 0 : 6);
    return F;
  };

  const H = J.head, Ft = fr(J.shoulder, fx, fy);   // 몸통 틀: s 0(어깨)~18(엉덩이), w 앞
  const kneeMid = lerp(J.kneeF, J.kneeB, 0.5), footMid = lerp(J.footF, J.footB, 0.5);

  // 1) 망토: 어깨 뒤에서 발목까지 크게, 뒤로 날리고 끝이 들쭉날쭉 해졌다. 안감은 밝은 보라.
  const hem = lerp(kneeMid, footMid, 0.8);
  const CP = (/** @type {number} */ o, /** @type {number} */ t, /** @type {number} */ rag) => ({
    x: J.shoulder.x + (hem.x - J.shoulder.x) * t + bx * (1.5 + o * (3 + t * 9)) + sway * t * t * 2.6 * (0.5 + o),
    y: J.shoulder.y + 0.5 + (hem.y - rag * t * t - J.shoulder.y - 0.5) * t + by * (1.5 + o * (3 + t * 9)) - o * t * 1.5 });
  const panels = 6, rags = [0.4, 2.2, 0.8, 2.8, 1.0, 2.0, 0.6];
  for (let j = 0; j < panels; j++) {
    const o0 = j / panels, o1 = (j + 1) / panels, pts = [];
    for (let i = 0; i <= 10; i++) pts.push(CP(o0, i / 10, rags[j]));
    // 해진 끝: 가운데가 더 처지거나 덜 처진 톱니
    const m = CP((o0 + o1) / 2, 1, (rags[j] + rags[j + 1]) / 2 + (j % 2 ? -1.6 : 1.4));
    pts.push(m);
    for (let i = 10; i >= 0; i--) pts.push(CP(o1, i / 10, rags[j + 1]));
    const fold = j % 2 ? 0.55 : -0.25;   // 주름: 판마다 빛 받는 쪽이 번갈아
    poly(pts, R(CAPE, j === panels - 1 ? 0.72 : 0.46 + (j % 2) * 0.08), bx * fold, -0.3);
  }
  for (let j = 1; j < panels; j++) for (let i = 2; i < 10; i++) { const a = CP(j / panels, i / 10, rags[j]), b2 = CP(j / panels, (i + 1) / 10, rags[j]); L(a, b2, R(CAPE, 0.18)); }

  // 2) 뒤 다리·뒤 팔(어둡게)
  const leg = (/** @type {any} */ knee, /** @type {any} */ foot, /** @type {boolean} */ dark) => {
    const d = dark ? 0.72 : 1;
    // 허벅지 판(두툼) · 정강이 판
    const F = tube(lerp(J.hip, knee, 0.18), knee, 3.5, 3.0, 0.62, dark);
    const G = tube(knee, lerp(knee, foot, 0.9), 2.7, 2.3, 0.62, dark);
    // 허벅지 이음매
    for (const q of [0.45, 0.72]) { const c = lerp(J.hip, knee, q); L({ x: c.x + F.PX * 3.4, y: c.y + F.PY * 3.4 }, { x: c.x - F.PX * 3.4, y: c.y - F.PY * 3.4 }, dark ? SEAM_B : SEAM); }
    // 무릎 덮개: 둥근 판 + 금 테 + 앞 날개
    plate(knee.x + F.PX * 0.8, knee.y + F.PY * 0.8, 2.8, 2.6, 0.7 * d);
    for (let a = 0; a < Math.PI * 2; a += 0.08) dot(knee.x + F.PX * 0.8 + Math.cos(a) * 2.8, knee.y + F.PY * 0.8 + Math.sin(a) * 2.6, GD(dark ? 0.35 : 0.66));
    const wing = { x: knee.x + F.PX * 3.4, y: knee.y + F.PY * 3.4 };
    poly([{ x: knee.x + F.PX * 2 - F.X * 1.6, y: knee.y + F.PY * 2 - F.Y * 1.6 }, wing, { x: knee.x + F.PX * 2 + F.X * 1.8, y: knee.y + F.PY * 2 + F.Y * 1.8 }], GD(dark ? 0.35 : 0.72), G.PX * 0.5, -0.5);
    // 쇠신: 발등 판 + 금 앞코
    const toe = { x: foot.x + G.PX * 5.6 + G.X * 0.6, y: foot.y + G.PY * 5.6 + G.Y * 0.6 };
    blob(foot.x + G.PX * 1.6, foot.y + G.PY * 1.6, 4.2, 2.7, SEAM);
    blob(foot.x + G.PX * 1.6, foot.y + G.PY * 1.6, 3.6, 2.2, ST(0.6 * d));
    poly([{ x: foot.x + G.PX * 3.2 - G.X * 1.8, y: foot.y + G.PY * 3.2 - G.Y * 1.8 }, toe, { x: foot.x + G.PX * 3.2 + G.X * 1.8, y: foot.y + G.PY * 3.2 + G.Y * 1.8 }], GD(dark ? 0.35 : 0.7), 0.3, -0.5);
    // 정강이 아래 금 띠
    const ank = lerp(knee, foot, 0.78);
    L({ x: ank.x + G.PX * 2.4, y: ank.y + G.PY * 2.4 }, { x: ank.x - G.PX * 2.4, y: ank.y - G.PY * 2.4 }, GD(dark ? 0.35 : 0.68));
  };
  const arm = (/** @type {any} */ sh, /** @type {any} */ el, /** @type {any} */ hd, /** @type {boolean} */ dark) => {
    const d = dark ? 0.72 : 1;
    tube(sh, el, 2.6, 2.4, 0.62, dark);
    const V = tube(el, lerp(el, hd, 0.82), 2.6, 2.2, 0.62, dark);
    plate(el.x, el.y, 2.5, 2.5, 0.72 * d, 0.6);   // 팔꿈치 덮개
    dot(el.x, el.y, GD(dark ? 0.35 : 0.75));
    // 판 장갑 + 금 손목
    const cuff = lerp(el, hd, 0.78);
    L({ x: cuff.x + V.PX * 2.7, y: cuff.y + V.PY * 2.7 }, { x: cuff.x - V.PX * 2.7, y: cuff.y - V.PY * 2.7 }, GD(dark ? 0.35 : 0.72));
    L({ x: cuff.x + V.PX * 2.7 + V.X * 0.6, y: cuff.y + V.PY * 2.7 + V.Y * 0.6 }, { x: cuff.x - V.PX * 2.7 + V.X * 0.6, y: cuff.y - V.PY * 2.7 + V.Y * 0.6 }, GD(dark ? 0.3 : 0.55));
    plate(hd.x, hd.y, 2.6, 2.6, 0.6 * d, 0.6);
    L({ x: hd.x - V.PX * 1.8, y: hd.y - V.PY * 1.8 }, { x: hd.x + V.PX * 1.8, y: hd.y + V.PY * 1.8 }, dark ? SEAM_B : SEAM);
  };
  const pauldron = (/** @type {any} */ sh, /** @type {any} */ el, /** @type {boolean} */ dark) => {
    const d = dark ? 0.72 : 1;
    const ul = Math.hypot(el.x - sh.x, el.y - sh.y) || 1;
    const vx = (el.x - sh.x) / ul * 0.45 + dx * 0.55, vy = (el.y - sh.y) / ul * 0.45 + dy * 0.55, vl = Math.hypot(vx, vy) || 1;
    const P = (/** @type {number} */ k) => ({ x: sh.x + vx / vl * k, y: sh.y + vy / vl * k });
    // 아래로 겹친 판 둘(금 테)
    for (const [k, rx, ry] of [[4.0, 3.8, 2.2], [2.2, 4.5, 2.6]]) {
      const c = P(k);
      blob(c.x, c.y, rx + 0.7, ry + 0.7, SEAM);
      blob(c.x, c.y, rx, ry, ST(0.6 * d));
      for (let a = 0.05; a < Math.PI * 0.95; a += 0.05) dot(c.x + Math.cos(a) * rx, c.y + Math.sin(a) * ry, GD(dark ? 0.35 : 0.68));
    }
    // 큰 둥근 윗판 + 금 테 + 반짝임
    const c = { x: P(-1.6).x + bx * 0.8, y: P(-1.6).y + by * 0.8 };
    plate(c.x, c.y, 5.0, 3.9, 0.7 * d, 0.8);
    for (let a = -0.2; a < Math.PI + 0.2; a += 0.04) dot(c.x + Math.cos(a) * 5.0, c.y + Math.sin(a) * 3.9, GD(dark ? 0.35 : 0.72));
  };

  leg(J.kneeB, J.footB, true);
  pauldron(J.shB, J.elbowB, true);
  arm(J.shB, J.elbowB, J.handB, true);

  // 3) 몸통: 사슬 허리 → 통 같은 가슴판(반짝임·그늘) → 목 받침(금 테) → 허리띠(금 고리) → 허리 아래 가리개
  for (let i = 0; i < 6; i++) {   // 사슬 갑옷(허리~엉덩이): 어두운 바탕에 격자 점
    const p0 = Ft.p(9 + i * 2, 0), p1 = Ft.p(11 + i * 2, 0);
    cap(p0.x, p0.y, p1.x, p1.y, 4.3 - i * 0.05, R(STEEL, 0.22));
  }
  for (let q = 10; q <= 20.5; q += 0.5) for (let w = -4; w <= 4; w += 0.5) {
    if (((q * 2 + w * 2) | 0) % 2 === 0) { const p = Ft.p(q, w); const o = S.px.get(`${Math.round(p.x * K)},${Math.round(p.y * K)}`); if (o) dot(p.x, p.y, R(STEEL, 0.42)); }
  }
  // 가슴판(크고 불룩)
  const ch = Ft.p(4.6, 1.4);
  blob(ch.x, ch.y, 8.0, 7.6, SEAM);
  blob(ch.x, ch.y, 7.2, 6.9, ST(0.64));
  // 아래쪽 그늘(보라) · 위 앞쪽 반짝임
  for (let a = 0.3; a < 2.6; a += 0.03) for (const r of [0.88, 0.94]) dot(ch.x + Math.cos(a) * 7.2 * r, ch.y + Math.sin(a) * 6.9 * r, ST(0.4));
  for (let a = -2.2; a < -0.7; a += 0.03) dot(ch.x + Math.cos(a) * 4.6, ch.y + Math.sin(a) * 4.4, ST(0.98), 10);
  for (let a = -1.9; a < -1.0; a += 0.03) dot(ch.x + Math.cos(a) * 3.9, ch.y + Math.sin(a) * 3.7, ST(0.98), 10);
  // 가슴 가운데 능선(앞쪽 세로)
  L(Ft.p(-0.5, 7.0), Ft.p(9.6, 6.6), ST(0.85));
  // 가슴판 아래 금 테
  for (let a = 0.2; a < 2.9; a += 0.03) dot(ch.x + Math.cos(a) * 7.6, ch.y + Math.sin(a) * 7.3, GD(0.66));
  // 목 받침
  const nk = Ft.p(-2.0, 0.4);
  blob(nk.x, nk.y, 4.0, 2.6, SEAM);
  blob(nk.x, nk.y, 3.4, 2.0, ST(0.6));
  for (let a = -Math.PI; a < 0; a += 0.05) dot(nk.x + Math.cos(a) * 3.4, nk.y + Math.sin(a) * 2.0, GD(0.72));
  // 허리띠 + 금 고리
  const bl = Ft.p(13.2, 0);
  L(Ft.p(12.6, -4.5), Ft.p(12.6, 4.6), GD(0.3)); L(Ft.p(13.2, -4.5), Ft.p(13.2, 4.7), GD(0.4)); L(Ft.p(13.8, -4.4), Ft.p(13.8, 4.6), GD(0.3));
  const bk = Ft.p(13.2, 4.4);
  blob(bk.x, bk.y, 1.3, 1.3, GD(0.78));
  dot(bk.x, bk.y, GD(0.3));
  void bl;
  // 허리 아래 가리개(앞·뒤): 금 테 두른 판
  const tasset = (/** @type {any} */ knee, /** @type {number} */ side, /** @type {boolean} */ dark) => {
    const F = fr(J.hip, knee.x - J.hip.x, knee.y - J.hip.y);
    const pts = [F.p(-2.6, side * 0.2), F.p(-2.6, side * 4.6), F.p(5.8, side * 5.0), F.p(6.6, side * 0.6)];
    poly(pts.map((q) => ({ x: q.x - F.PX * 0.0, y: q.y })), SEAM, 0, 0);
    const inner = [F.p(-2.2, side * 0.6), F.p(-2.2, side * 4.2), F.p(5.4, side * 4.5), F.p(6.0, side * 1.0)];
    poly(inner, ST(dark ? 0.36 : 0.62), F.PX * side * 0.5, F.PY * side * 0.5 - 0.3);
    L(F.p(5.6, side * 0.8), F.p(5.4, side * 4.5), GD(dark ? 0.35 : 0.7));
    L(F.p(-1.6, side * 2.6), F.p(4.8, side * 2.8), ST(dark ? 0.5 : 0.95), dark ? 0 : 6);
  };
  tasset(J.kneeB, -1, true);

  // 4) 투구: 위가 둥근 통 투구, 앞은 평평한 얼굴 가리개 + 금 이마 테 + 가운데 금 세로줄, 눈 틈(붉은 빛 한 점), 숨구멍
  const Hf = fr(H, -ux, -uy);   // s 아래, w 앞
  const helm = [Hf.p(-5.4, -3.4), Hf.p(-6.0, 0.2), Hf.p(-5.2, 3.4), Hf.p(-3.8, 4.8), Hf.p(4.0, 4.8), Hf.p(4.6, 2.0), Hf.p(4.4, -3.6), Hf.p(2.0, -4.6), Hf.p(-3.4, -4.6)];
  poly(helm.map((q) => ({ x: q.x + (q.x - H.x) * 0.16, y: q.y + (q.y - H.y) * 0.16 })), SEAM);
  poly(helm, ST(0.62), -0.2 * fx2, -0.5);
  poly([Hf.p(-3.8, 4.8), Hf.p(4.0, 4.8), Hf.p(4.4, 2.6), Hf.p(-3.4, 2.6)], ST(0.5), 0.6 * fx2, 0.1);     // 앞면(평평)
  poly([Hf.p(-5.4, -3.4), Hf.p(-6.0, 0.2), Hf.p(-5.2, 3.4), Hf.p(-3.6, 2.4), Hf.p(-4.2, -3.0)], ST(0.85), -0.3, -0.7);   // 윗면(빛)
  for (let a = -2.6; a < -1.0; a += 0.05) dot(H.x + Math.cos(a) * 3.4, H.y + Math.sin(a) * 3.6, ST(0.98), 10);
  L(Hf.p(-3.4, 2.7), Hf.p(-3.4, 5.0), GD(0.78)); L(Hf.p(-2.8, 2.7), Hf.p(-2.8, 5.0), GD(0.6));   // 금 이마 테
  L(Hf.p(-3.6, 2.4), Hf.p(-5.0, -2.8), GD(0.66));                                                  // 테가 옆으로 돌아감
  L(Hf.p(-2.4, 4.9), Hf.p(4.0, 4.9), GD(0.72));                                                    // 가운데 세로 금줄(앞 끝)
  for (const q of [-1.4, -0.9]) L(Hf.p(q, 0.6), Hf.p(q, 4.6), INK);                               // 눈 틈
  dot(Hf.p(-1.15, 3.6).x, Hf.p(-1.15, 3.6).y, look.eye, 160);
  dot(Hf.p(-1.15, 4.1).x, Hf.p(-1.15, 4.1).y, look.eye, 120);
  for (let i = 0; i < 3; i++) for (let j = 0; j < 2; j++) dot(Hf.p(1.2 + i * 0.9, 3.4 + j * 0.8).x, Hf.p(1.2 + i * 0.9, 3.4 + j * 0.8).y, INK);   // 숨구멍
  L(Hf.p(4.2, -3.4), Hf.p(4.5, 4.5), GD(0.6));                                                     // 아래 금 테

  // 5) 앞 다리 → 앞 가리개 → 붉은 앞천 → 앞 팔 → 앞 어깨받이
  leg(J.kneeF, J.footF, false);
  tasset(J.kneeF, 1, false);
  {   // 붉은 앞천: 허리띠 앞에서 무릎 아래까지 늘어지고 걸음에 따라 뒤로 끌린다, 끝은 해짐
    const top = Ft.p(13.6, 4.4), top2 = Ft.p(13.6, 0.6);
    const len = 17, sw = sway * 1.2 - 1.0;
    const hx = dx * 0.5, hy = dy * 0.5 + 0.5, hl = Math.hypot(hx, hy) || 1;   // 몸통 축과 아래 사이로 늘어진다(구르면 몸 따라 돈다)
    const at = (/** @type {any} */ o, /** @type {number} */ t) => ({ x: o.x + hx / hl * len * t + sw * t * t, y: o.y + hy / hl * len * t });
    const pts = [];
    for (let i = 0; i <= 8; i++) pts.push(at(top, i / 8));
    pts.push({ x: at(top, 1).x - 0.8, y: at(top, 1).y + 0.8 }, { x: (at(top, 1).x + at(top2, 1).x) / 2, y: at(top, 1).y - 0.6 }, { x: at(top2, 1).x + 0.6, y: at(top2, 1).y + 1.0 });
    for (let i = 8; i >= 0; i--) pts.push(at(top2, i / 8));
    poly(pts.map((q) => ({ x: q.x, y: q.y })), SEAM_B);
    poly(pts, R(TABARD, 0.55), 0.2, -0.2);
    for (let i = 1; i < 8; i++) L(at(lerp(top, top2, 0.55), i / 8), at(lerp(top, top2, 0.55), (i + 1) / 8), R(TABARD, 0.3));   // 가운데 주름
    for (let i = 0; i < 8; i++) L(at(lerp(top, top2, 0.12), i / 8), at(lerp(top, top2, 0.12), (i + 1) / 8), R(TABARD, 0.85));  // 앞 가장자리 빛
    L(lerp(top, top2, 0), lerp(top, top2, 1), GD(0.7));   // 위 금 테
  }
  arm(J.shF, J.elbowF, J.handF, false);
  pauldron(J.shF, J.elbowF, false);
  return S;
}

const scene = (/** @type {any} */ app) => ({
  camera: { x: 0, y: 0 },
  enter() {
    const baked = bakeScene({
      seed: 9, view: [W, H], size: [W, H],
      layers: [{ name: 'play', z: Z.SURFACE, parallax: 1, finish: true }],
      stages: [{ name: 'men', paint(/** @type {any} */ ctx) {
        const P = ctx.layers.play;
        FR.forEach((f, i) => LOOKS.forEach((look, row) => body(f.pose, look, PART * PER + i).commit(P, i * OUT, row * OUT, INK)));
      } }],
    });
    app.renderer.setEnvironment({
      palette: 'man',
      sky: { top: hexToLinear(KEY), bottom: hexToLinear(KEY), gain: 1 },
      sun: { dir: HI ? [-0.35, 0.94] : [0.55, 0.83], intensity: 1.35, wrap: 0.2, face: 0.45, color: [1.0, 0.92, 0.82] },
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
