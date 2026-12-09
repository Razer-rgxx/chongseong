// @ts-check
// 검객 몸과 동작 프레임(pixelcore): 서기 2, 걷기 6, 뛰기 2, 구르기 6, 베기 4, 기술 준비 2, 기술 1, 맞음 1, 기절 2, 쓰러짐 1.
// 줄마다 한 사람(LOOKS 차례): 0 = 나(주인공 기사: 은빛 판금 갑옷, 금 테, 겹친 큰 어깨받이, 가시 투구에 붉은 눈빛, 긴 붉은 머리, 큰 진홍 망토),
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
const INK = 0x0c0c12, KEY = 0xff00ff, EYE_R = 0xff3040, EYE_G = 0xffd040, EYE_C = 0x80f0ff, EYE_V = 0xd080ff;
registerPalette('man', buildPalette({
  ramps: [SKIN, PALE, SILVER, GOLD, CRIMSON, HAIR_R, DARK, CHAR, ASH, EMBER, ICE, FROST, HAIR_W, VIOLET, BONE, LEATHER, BRONZE, TEAL, FOREST],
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
  { name: 'player', cloak: CRIMSON, cape: 1.6, coat: SILVER, legs: SILVER, arm: SILVER, hand: SILVER, boot: SILVER,
    trim: GOLD, pauldron: 4.2, head: 'helm', hair: HAIR_R, hairLen: 9, eye: EYE_R, robe: null, collar: null, embers: false, veil: null, knight: true },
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
 * 주인공(기사): 은빛 판금 갑옷에 금 테두리, 겹겹이 큰 어깨받이, 위로 솟은 가시 하나 달린 닫힌 투구(눈 틈에 붉은 빛),
 * 투구 뒤로 흩날리는 긴 붉은 머리, 종아리까지 오는 큰 진홍 망토, 판 사이로 보이는 검은 속옷, 금 무릎 장식.
 * 키가 크고 어깨가 넓다. 좌표는 96칸 기준이고 K배로 늘려 그린다(K=2면 192칸: 선·이음매를 한 칸 굵기로 더 자세히).
 * @param {Sprite} S @param {any} J @param {Look} look @param {number} sway @param {number} K @param {any} v
 */
function knight(S, J, look, sway, K, v) {
  const { fx, fy, fl, bx, by, ux, uy, fx2, fy2, mid, back } = v;
  const dx = fx / fl, dy = fy / fl;            // 어깨 → 엉덩이
  const ax = -bx, ay = -by;                    // 몸 앞쪽
  const T = (/** @type {number} */ t) => ({ x: J.shoulder.x + fx * t, y: J.shoulder.y + fy * t });   // 몸통 위 점(0 어깨 ~ 1 엉덩이)
  const lerp = (/** @type {any} */ p, /** @type {any} */ q, /** @type {number} */ t) => ({ x: p.x + (q.x - p.x) * t, y: p.y + (q.y - p.y) * t });
  const blob = (/** @type {number} */ x, /** @type {number} */ y, /** @type {number} */ rx, /** @type {number} */ ry, /** @type {number} */ c, k = 0.85) => S.blob(x * K, y * K, rx * K, ry * K, c, k);
  const cap = (/** @type {number} */ x0, /** @type {number} */ y0, /** @type {number} */ x1, /** @type {number} */ y1, /** @type {number} */ r, /** @type {number} */ c, k = 0.8) => S.capsule(x0 * K, y0 * K, x1 * K, y1 * K, r * K, c, k);
  /** 한 칸 굵기 선: 밑에 있던 면 방향을 그대로 쓴다(이음매·테두리) */
  const line = (/** @type {number} */ x0, /** @type {number} */ y0, /** @type {number} */ x1, /** @type {number} */ y1, /** @type {number} */ c, e = 0) => {
    const n = Math.ceil(Math.hypot(x1 - x0, y1 - y0) * K * 1.4) + 1;
    for (let i = 0; i <= n; i++) {
      const x = (x0 + (x1 - x0) * i / n) * K, y = (y0 + (y1 - y0) * i / n) * K;
      const old = S.px.get(`${Math.round(x)},${Math.round(y)}`);
      S.set(x, y, c, old ? old.nx : 0, old ? old.ny : 0, e);
    }
  };
  const dot = (/** @type {number} */ x, /** @type {number} */ y, /** @type {number} */ c, e = 0) => line(x, y, x, y, c, e);
  /** 마름모(금 무릎 장식·장식 못) */
  const diamond = (/** @type {number} */ x, /** @type {number} */ y, /** @type {number} */ r, /** @type {number} */ c) => {
    for (let yy = -r; yy <= r; yy += 1 / K) for (let xx = -r; xx <= r; xx += 1 / K) {
      if (Math.abs(xx) + Math.abs(yy) <= r) S.set((x + xx) * K, (y + yy) * K, c, xx / r * 0.7, yy / r * 0.7);
    }
  };
  const ST = (/** @type {number} */ k) => mid(SILVER, k), GD = (/** @type {number} */ k) => mid(GOLD, k);
  /** 판 하나: 어두운 테두리 한 칸 + 판(겹친 판끼리 갈라져 보이게) */
  const plate = (/** @type {number} */ x, /** @type {number} */ y, /** @type {number} */ rx, /** @type {number} */ ry, /** @type {number} */ c) => {
    blob(x, y, rx + 0.8, ry + 0.8, ST(0.12));
    blob(x, y, rx, ry, c);
  };
  const SEAM = ST(0.18), SEAM_B = ST(0.1);
  const H = J.head;

  // 1) 망토: 두 어깨에서 종아리까지, 아래로 갈수록 넓고 뒤로 날린다. 세로 주름은 어두운 줄.
  const kneeMid = lerp(J.kneeF, J.kneeB, 0.5), footMid = lerp(J.footF, J.footB, 0.5);
  const hem = lerp(kneeMid, footMid, 0.55);
  const n = 14;
  for (let i = 0; i <= n; i++) {
    const t = i / n;
    const cx = J.shoulder.x + (hem.x - J.shoulder.x) * t + bx * (2.5 + t * 5.5) + sway * t * t * 2.2;
    const cy = J.shoulder.y + 1 + (hem.y - J.shoulder.y - 1) * t + by * (2.5 + t * 5.5);
    cap(cx, cy, cx - bx * (2 + t * 3), cy - by * (2 + t * 3), 3.4 + t * 2.6, mid(CRIMSON, 0.46 - t * 0.12));
  }
  for (const o of [-2.2, 0.6, 3.2]) {   // 주름
    for (let i = 3; i < n; i++) {
      const t = i / n, t2 = (i + 1) / n;
      const p = (/** @type {number} */ q) => ({ x: J.shoulder.x + (hem.x - J.shoulder.x) * q + bx * (2.5 + q * 5.5 + o * q) + sway * q * q * 2.2, y: J.shoulder.y + 1 + (hem.y - J.shoulder.y - 1) * q + by * (2.5 + q * 5.5 + o * q) });
      const p0 = p(t), p1 = p(t2);
      line(p0.x, p0.y, p1.x, p1.y, mid(CRIMSON, 0.18));
    }
  }

  // 2) 긴 붉은 머리: 투구 뒤통수에서 등을 따라 흘러내리고 끝이 뒤로 날린다(가닥 넷)
  for (let g = 0; g < 4; g++) {
    for (let i = 0; i < 12; i++) {
      const t = i / 11;
      const x = H.x - fx2 * (2.6 + t * 3.5 + g * 0.7) - ux * (t * 13 - 2.5) + dx * t * 2 + sway * t * t * 2;
      const y = H.y - fy2 * (2.6 + t * 3.5 + g * 0.7) - uy * (t * 13 - 2.5) + dy * t * 2 + Math.sin(t * 5 + g) * 0.4;
      blob(x, y, 1.9 - t * 0.9, 1.9 - t * 0.9, mid(HAIR_R, 0.66 - t * 0.22 - g * 0.07));
    }
  }
  // ── 각진 판: 몸 마디마다 축(s, 아래로) · 앞(w) 좌표계를 세우고 판을 다각형으로 채운다. 면마다 방향이 하나라 모서리가 날카롭다.
  const fr = (/** @type {any} */ o, /** @type {number} */ vx, /** @type {number} */ vy) => {
    const l = Math.hypot(vx, vy) || 1, X = vx / l, Y = vy / l, PX = Y, PY = -X;
    return { p: (/** @type {number} */ q, /** @type {number} */ w) => ({ x: o.x + X * q + PX * w, y: o.y + Y * q + PY * w }),
      n: (/** @type {number} */ ns, /** @type {number} */ nw) => ({ x: X * ns + PX * nw, y: Y * ns + PY * nw }) };
  };
  /** 다각형 채우기(점은 96칸 좌표), 면 방향 하나 */
  const poly = (/** @type {{x:number,y:number}[]} */ pts, /** @type {number} */ c, /** @type {{x:number,y:number}} */ nv, e = 0) => {
    const P = pts.map((q) => ({ x: q.x * K, y: q.y * K }));
    const x0 = Math.floor(Math.min(...P.map((q) => q.x))), x1 = Math.ceil(Math.max(...P.map((q) => q.x)));
    const y0 = Math.floor(Math.min(...P.map((q) => q.y))), y1 = Math.ceil(Math.max(...P.map((q) => q.y)));
    for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
      let inside = false;
      for (let i = 0, j = P.length - 1; i < P.length; j = i++) {
        const A = P[i], B = P[j];
        if ((A.y > y) !== (B.y > y) && x < (B.x - A.x) * (y - A.y) / (B.y - A.y) + A.x) inside = !inside;
      }
      if (inside) S.set(x, y, c, nv.x, nv.y, e);
    }
  };
  const edges = (/** @type {{x:number,y:number}[]} */ pts, /** @type {number} */ c, closed = true) => {
    for (let i = 0; i < pts.length - (closed ? 0 : 1); i++) { const A = pts[i], B = pts[(i + 1) % pts.length]; line(A.x, A.y, B.x, B.y, c); }
  };
  const upish = (/** @type {any} */ F) => (F.n(0, 1).y + F.n(0, 1).x * 0.4 < 0 ? 1 : -1);   // 위(빛 쪽)를 보는 옆
  /** 판 한 장: s0~s1, 위 가장자리 w0a..w0b, 아래 w1a..w1b. 가운데 능선(mid)에서 두 면으로 갈라 빛 쪽 면은 밝게. */
  const slab = (/** @type {any} */ F, /** @type {number} */ s0, /** @type {number} */ s1, /** @type {number} */ w0a, /** @type {number} */ w0b, /** @type {number} */ w1a, /** @type {number} */ w1b, /** @type {number} */ tone, opt = {}) => {
    const md0 = opt.m0 ?? (w0a + w0b) / 2, md1 = opt.m1 ?? (w1a + w1b) / 2, sg = upish(F);
    const A = [F.p(s0, w0a), F.p(s0, md0), F.p(s1, md1), F.p(s1, w1a)], B = [F.p(s0, md0), F.p(s0, w0b), F.p(s1, w1b), F.p(s1, md1)];
    // B는 +w 쪽 면
    poly(A, ST(tone * (sg < 0 ? 1.12 : 0.78)), F.n(0, -0.7));
    poly(B, ST(tone * (sg > 0 ? 1.12 : 0.78)), F.n(opt.tilt ?? 0, 0.7));
    line(F.p(s0, md0).x, F.p(s0, md0).y, F.p(s1, md1).x, F.p(s1, md1).y, ST(Math.min(0.98, tone * 1.35)));
    edges([F.p(s0, w0a), F.p(s0, w0b), F.p(s1, w1b), F.p(s1, w1a)], opt.dark ? SEAM_B : SEAM);
    if (opt.gold) line(F.p(s1, w1a).x, F.p(s1, w1a).y, F.p(s1, w1b).x, F.p(s1, w1b).y, GD(opt.dark ? 0.4 : 0.68));
  };
  const facet = (/** @type {any} */ F, /** @type {number[][]} */ pts, /** @type {number} */ c, /** @type {number} */ ns, /** @type {number} */ nw, seam = SEAM) => {
    const P = pts.map(([q, w]) => F.p(q, w));
    poly(P, c, F.n(ns, nw));
    if (seam) edges(P, seam);
    return P;
  };
  const Ft = fr(J.shoulder, fx, fy);   // 몸통(0 어깨 ~ 18 엉덩이, w 앞)

  // 3) 뒤 어깨받이·뒤 팔(어둡게)
  const pauldron = (/** @type {any} */ sh, /** @type {any} */ el, /** @type {boolean} */ dark) => {
    const ux2 = el.x - sh.x, uy2 = el.y - sh.y, ul2 = Math.hypot(ux2, uy2) || 1;
    const F = fr({ x: sh.x - dx * 1.2, y: sh.y - dy * 1.2 }, dx * 0.6 + ux2 / ul2 * 0.4, dy * 0.6 + uy2 / ul2 * 0.4);
    const k = dark ? 0.55 : 1;
    slab(F, 3.0, 5.6, -4.4, 4.8, -4.0, 4.2, 0.6 * k, { gold: true, dark });
    slab(F, 0.8, 3.4, -5.0, 5.6, -4.6, 5.0, 0.62 * k, { gold: true, dark });
    // 큰 윗판: 위 면(빛) + 앞 면, 날카로운 꼭짓점
    facet(F, [[-4.6, -4.8], [-5.8, -0.4], [-5.0, 4.4], [-2.2, 4.8], [-2.4, -4.6]], ST(0.86 * k), -0.75, 0.15, dark ? SEAM_B : SEAM);
    facet(F, [[-2.4, -4.6], [-2.2, 4.8], [-0.6, 6.2], [1.2, 5.8], [1.2, -5.2]], ST(0.66 * k), 0.1, 0.65, dark ? SEAM_B : SEAM);
    line(F.p(-2.3, -4.6).x, F.p(-2.3, -4.6).y, F.p(-2.2, 4.8).x, F.p(-2.2, 4.8).y, ST(dark ? 0.5 : 0.97));
    edges([F.p(1.2, -5.2), F.p(1.2, 5.8), F.p(-0.6, 6.2)], GD(dark ? 0.4 : 0.72), false);
    if (!dark) diamond(F.p(-1.6, 1.2).x, F.p(-1.6, 1.2).y, 0.9, GD(0.8));
  };
  const arm = (/** @type {any} */ sh, /** @type {any} */ el, /** @type {any} */ hd, /** @type {boolean} */ dark) => {
    const k = dark ? 0.55 : 1, U = fr(sh, el.x - sh.x, el.y - sh.y), V = fr(el, hd.x - el.x, hd.y - el.y);
    cap(el.x, el.y, hd.x, hd.y, 1.5, mid(DARK, 0.2));
    slab(U, 0.2, 10.6, -2.3, 2.4, -2.1, 2.1, 0.6 * k, { dark });
    slab(V, 1.4, 8.6, -2.3, 2.4, -1.9, 2.0, 0.6 * k, { dark });
    line(V.p(7.4, -1.95).x, V.p(7.4, -1.95).y, V.p(7.4, 2.05).x, V.p(7.4, 2.05).y, GD(dark ? 0.4 : 0.7));
    facet(V, [[8.6, -2.4], [8.6, 2.5], [10.8, 2.9], [13.0, 1.9], [13.2, -2.3]], ST(0.62 * k), 0, upish(V) * 0.6, dark ? SEAM_B : SEAM);   // 판 장갑
    line(V.p(11, -2.2).x, V.p(11, -2.2).y, V.p(11, 2.6).x, V.p(11, 2.6).y, dark ? SEAM_B : SEAM);
    facet(U, [[9.4, 0.2], [12, 3.0], [14.4, 0.2], [12, -2.6]], ST(0.78 * k), 0, upish(U) * 0.6, dark ? SEAM_B : SEAM);   // 팔꿈치 덮개
    if (!dark) diamond(U.p(12, 0.3).x, U.p(12, 0.3).y, 0.8, GD(0.75));
  };
  pauldron(J.shB, J.elbowB, true);
  arm(J.shB, J.elbowB, J.handB, true);

  // 4) 다리 한 짝: 검은 속옷 위에 허벅지 판 셋(겹침), 각진 무릎 덮개(금 마름모), 앞 능선 있는 정강이 판, 끝이 뾰족한 쇠신
  const leg = (/** @type {any} */ knee, /** @type {any} */ foot, /** @type {boolean} */ dark) => {
    const k = dark ? 0.55 : 1, F = fr(J.hip, knee.x - J.hip.x, knee.y - J.hip.y), G = fr(knee, foot.x - knee.x, foot.y - knee.y);
    const kk = F.p(3, 0);
    cap(kk.x, kk.y, knee.x, knee.y, 2.0, mid(DARK, dark ? 0.15 : 0.3));
    cap(knee.x, knee.y, foot.x, foot.y, 2.0, mid(DARK, dark ? 0.15 : 0.3));
    for (let i = 0; i < 3; i++) slab(F, 0.4 + i * 4.6, 5.6 + i * 4.6, -2.9 + i * 0.1, 3.0 - i * 0.1, -2.7 + i * 0.1, 2.8 - i * 0.1, 0.6 * k, { dark, m0: 0.8, m1: 0.7 });
    slab(G, 1.4, 12.8, -2.5, 3.0, -1.9, 2.3, 0.6 * k, { dark, m0: 1.2, m1: 0.8 });
    // 쇠신: 정강이 끝에서 앞으로 꺾여 뾰족(앞 = 정강이 축의 앞)
    facet(G, [[12.6, -2.4], [12.6, 2.6], [14.0, 5.0], [15.2, 6.6], [16.4, 6.4], [16.4, -2.6]], ST(0.62 * k), -0.4, 0.4, dark ? SEAM_B : SEAM);
    for (const w of [1.4, 3.4]) line(G.p(13.0 + w * 0.3, w).x, G.p(13.0 + w * 0.3, w).y, G.p(16.3, w).x, G.p(16.3, w).y, dark ? SEAM_B : SEAM);
    // 무릎 덮개
    facet(F, [[13.2, 0.4], [16, 3.9], [18.8, 0.6], [16.2, -2.6]], ST(0.8 * k), 0, upish(F) * 0.5, dark ? SEAM_B : SEAM);
    diamond(F.p(16, 1.0).x, F.p(16, 1.0).y, 1.3, dark ? GD(0.35) : GD(0.7));
  };
  leg(J.kneeB, J.footB, true);

  // 5) 몸통: 검은 속옷 → 각진 등판·가슴판(두 면, 가운데 능선, 금 테) → 겹친 배 판 셋 → 허리 아래 가리개
  cap(J.shoulder.x, J.shoulder.y, J.hip.x, J.hip.y, 4.0, mid(DARK, 0.3));
  facet(Ft, [[-1.0, -4.8], [-1.6, 1.0], [10.6, 1.4], [11.2, -4.4]], ST(0.48), 0, -0.5);          // 등·옆 판
  facet(Ft, [[-1.6, 1.0], [-1.0, 4.4], [4.6, 6.4], [4.6, 1.2]], ST(0.78), -0.6, 0.5);            // 가슴 윗면
  facet(Ft, [[4.6, 1.2], [4.6, 6.4], [9.6, 5.0], [11.2, 2.4], [10.6, 1.4]], ST(0.62), 0.25, 0.7); // 가슴 아랫면
  line(Ft.p(-1.4, 1.0).x, Ft.p(-1.4, 1.0).y, Ft.p(10.6, 1.4).x, Ft.p(10.6, 1.4).y, ST(0.9));      // 옆 능선
  line(Ft.p(4.6, 1.4).x, Ft.p(4.6, 1.4).y, Ft.p(4.6, 6.2).x, Ft.p(4.6, 6.2).y, ST(0.95));         // 가슴 꺾임
  edges([Ft.p(11.2, -4.4), Ft.p(10.8, 1.4), Ft.p(11.2, 2.4), Ft.p(9.6, 5.0)], GD(0.68), false);  // 가슴판 아래 금 테
  for (let i = 0; i < 3; i++) slab(Ft, 11.4 + i * 2.2, 13.8 + i * 2.2, -4.3 + i * 0.1, 4.2 - i * 0.3, -4.1 + i * 0.1, 3.9 - i * 0.3, 0.58, { m0: 1.4, m1: 1.4 });
  // 목 받침 + 금 목 테
  facet(Ft, [[-3.6, -2.6], [-3.9, 2.9], [-0.6, 3.6], [-0.4, -3.2]], ST(0.6), -0.3, 0.4);
  line(Ft.p(-0.9, -4.6).x, Ft.p(-0.9, -4.6).y, Ft.p(-1.2, 4.2).x, Ft.p(-1.2, 4.2).y, GD(0.75));
  // 허리 아래 가리개: 앞(넓적다리 위로)·뒤
  const Fth = fr(J.hip, J.kneeF.x - J.hip.x, J.kneeF.y - J.hip.y), Fbh = fr(J.hip, J.kneeB.x - J.hip.x, J.kneeB.y - J.hip.y);
  slab(Fbh, -1.5, 5.0, -4.2, -0.4, -4.6, -0.8, 0.42, { gold: true });
  slab(Fth, -1.8, 6.4, 0.6, 4.6, 1.0, 5.0, 0.62, { gold: true });

  // 6) 투구: 각진 닫힌 투구 — 윗면·옆면·앞면 세 면, 앞으로 뾰족한 얼굴 가리개, 눈 틈 붉은 빛, 숨구멍, 위 가시, 아래 금 테
  const Hf = fr(H, -ux, -uy);   // s 아래, w 앞(얼굴)
  facet(Hf, [[-5.0, -2.6], [-5.6, 1.0], [-3.4, 4.2], [-1.0, 4.7], [0.6, 5.7], [2.4, 4.5], [4.4, 2.6], [4.6, -1.6], [3.2, -4.3], [-2.6, -4.5]], ST(0.5), 0, -0.4);
  facet(Hf, [[-5.0, -2.6], [-5.6, 1.0], [-3.4, 4.2], [-2.8, 2.4], [-3.6, -3.0]], ST(0.86), -0.8, 0.1, 0);       // 윗면
  facet(Hf, [[-3.4, 4.2], [-1.0, 4.7], [0.6, 5.7], [2.4, 4.5], [4.4, 2.6], [3.0, 2.0], [-2.8, 2.4]], ST(0.7), 0.1, 0.75, 0);   // 앞면
  edges(Hf === null ? [] : [Hf.p(-5.6, 1.0), Hf.p(-3.4, 4.2)], ST(0.97), false);
  line(Hf.p(-2.8, 2.4).x, Hf.p(-2.8, 2.4).y, Hf.p(3.0, 2.0).x, Hf.p(3.0, 2.0).y, ST(0.95));                  // 앞 모서리
  line(Hf.p(-3.6, -3.0).x, Hf.p(-3.6, -3.0).y, Hf.p(-2.8, 2.4).x, Hf.p(-2.8, 2.4).y, ST(0.75));
  for (const q of [-0.9, -0.4]) line(Hf.p(q, 0.6).x, Hf.p(q, 0.6).y, Hf.p(q - 0.1, 5.0).x, Hf.p(q - 0.1, 5.0).y, INK);   // 눈 틈
  line(Hf.p(-0.65, 2.6).x, Hf.p(-0.65, 2.6).y, Hf.p(-0.7, 4.7).x, Hf.p(-0.7, 4.7).y, look.eye, 160);
  for (let i = 0; i < 3; i++) dot(Hf.p(1.8 + i * 0.7, 3.4 - i * 0.5).x, Hf.p(1.8 + i * 0.7, 3.4 - i * 0.5).y, INK);   // 숨구멍
  facet(Hf, [[-5.2, -0.9], [-5.5, 1.1], [-9.6, 0.3]], ST(0.9), -0.6, 0.3);                                         // 위 가시
  edges([Hf.p(3.2, -4.3), Hf.p(4.6, -1.6), Hf.p(4.4, 2.6)], GD(0.7), false);                                         // 아래 금 테

  // 7) 앞 다리 · 8) 앞 팔 · 9) 앞 어깨받이(팔 위를 덮는다)
  leg(J.kneeF, J.footF, false);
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
