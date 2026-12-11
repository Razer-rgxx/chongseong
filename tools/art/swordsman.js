// @ts-check
// 검객 몸과 동작 프레임(pixelcore): 서기 2, 걷기 6, 뛰기 2, 구르기 6, 베기 4, 기술 준비 2, 기술 1, 맞음 1, 기절 2, 쓰러짐 1.
// 줄마다 한 사람(LOOKS 차례): 0 = 나(주인공 기사: 두툼한 은백 판금, 금 테, 큰 둥근 어깨받이, 금 테 두른 통 투구, 사슬 허리, 붉은 앞천, 해진 보라 망토),
// 1 = 잿빛 기사(불탄 검은 갑옷, 불씨 금, 재 망토), 2 = 서리 과부(얼음 왕관, 흰 머리, 긴 푸른 옷, 너울),
// 3 = 뼈 성가대(해골, 보라 성가복, 흰 깃, 두건).
// 졸개 무리: 4 = 창병(청동 비늘 갑옷, 청록 깃털 투구, 짧은 청록 겉옷), 5 = 쌍검(검은 몸 싸개, 복면, 긴 붉은 목도리),
// 6 = 궁수(초록 두건 망토, 가죽 옷, 등에 화살통).
// 성문 무리: 7 = 방패병(쇠 솥 투구, 붉은 짧은 망토, 큰 연 방패, 손도끼), 8 = 거인(맨팔, 뿔 투구, 수염, 털 어깨, 가시 몽둥이),
// 9 = 폭탄병(가죽 모자에 둥근 고글, 주황 조끼, 가슴에 폭탄 띠, 손에 불 붙은 폭탄), 10 = 주술사(이끼 옷자락, 나무 탈과 깃, 뼈 목걸이, 초록 빛 지팡이).
// 졸개 손에 든 것(방패·몽둥이·폭탄·지팡이)은 몸과 같이 굽는다(검 각도를 따른다). 칸 96×96, 오른쪽을 본다.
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
const IRONR = rampFrom([0x0e1016, 0x2c323e, 0x566070, 0x949eb0, 0xd8e0ec], 8);
const ORANGE = rampFrom([0x2a0e04, 0x8a3a0e, 0xe07a20, 0xffc070], 7);
const MOSSR = rampFrom([0x0a1408, 0x24401c, 0x4a7a34, 0x9ac868], 7);
const STEEL = rampFrom([0x120f26, 0x2c2a58, 0x56598e, 0x9aa2c8, 0xdfe4f2, 0xffffff], 12);
const GOLDK = rampFrom([0x2e1606, 0x6e3e0e, 0xb27a16, 0xe8b828, 0xfff08a], 9);
const CAPE = rampFrom([0x0c0818, 0x1e1840, 0x352c66, 0x5a4e92, 0x9488c0], 9);
const TABARD = rampFrom([0x2a0410, 0x6e0c1a, 0xb41e26, 0xec4a3c, 0xff9070], 8);
const INK = 0x0c0c12, KEY = 0xff00ff, EYE_R = 0xff3040, EYE_G = 0xffd040, EYE_C = 0x80f0ff, EYE_V = 0xd080ff;
registerPalette('man', buildPalette({
  ramps: [STEEL, GOLDK, CAPE, TABARD, SKIN, PALE, SILVER, GOLD, CRIMSON, HAIR_R, DARK, CHAR, ASH, EMBER, ICE, FROST, HAIR_W, VIOLET, BONE, LEATHER, BRONZE, TEAL, FOREST, IRONR, ORANGE, MOSSR],
  colors: [INK, KEY, EYE_R, EYE_G, EYE_C, EYE_V],
}));

/**
 * 사람마다 다른 것.
 * @typedef {{ name:string, cloak:number[]|null, cape:number, coat:number[], legs:number[], arm:number[], hand:number[], boot:number[],
 *   trim:number[]|null, pauldron:number, head:'helm'|'char_helm'|'crown'|'skull'|'plume'|'mask'|'hood'|'kettle'|'horned'|'goggles'|'woodmask', hair:number[]|null, hairLen:number,
 *   eye:number, robe:number[]|null, collar:number[]|null, embers:boolean, veil:number[]|null, quiver?:boolean, scales?:boolean, knight?:boolean,
 *   held?:'shield'|'club'|'bomb'|'staff' }} Look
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
  { name: 'soldier_shield', cloak: CRIMSON, cape: 0.6, coat: IRONR, legs: LEATHER, arm: IRONR, hand: LEATHER, boot: IRONR,
    trim: null, pauldron: 3.4, head: 'kettle', hair: null, hairLen: 0, eye: EYE_G, robe: null, collar: null, embers: false, veil: null, held: 'shield' },
  { name: 'soldier_brute', cloak: null, cape: 0, coat: LEATHER, legs: DARK, arm: SKIN, hand: SKIN, boot: DARK,
    trim: null, pauldron: 4.4, head: 'horned', hair: HAIR_R, hairLen: 4, eye: EYE_R, robe: null, collar: null, embers: false, veil: null, held: 'club' },
  { name: 'soldier_bomber', cloak: null, cape: 0, coat: ORANGE, legs: LEATHER, arm: LEATHER, hand: LEATHER, boot: DARK,
    trim: null, pauldron: 0, head: 'goggles', hair: ORANGE, hairLen: 6, eye: EYE_G, robe: null, collar: null, embers: false, veil: null, held: 'bomb' },
  { name: 'soldier_shaman', cloak: MOSSR, cape: 0.9, coat: MOSSR, legs: MOSSR, arm: MOSSR, hand: BONE, boot: DARK,
    trim: BONE, pauldron: 0, head: 'woodmask', hair: null, hairLen: 0, eye: EYE_G, robe: MOSSR, collar: null, embers: false, veil: null, held: 'staff' },
];
// 한 번에 7줄을 그리면 소프트웨어 GL이 멈춰서 ?set=0(검객 4줄) / ?set=1(졸개 3줄) / ?set=3(성문 무리 4줄)로 나눠 굽는다.
// ?set=2: 주인공만 두 배 크기(192칸)로 더 자세히(게임은 반으로 줄여 같은 크기로 그린다).
const SET = Number(new URLSearchParams(globalThis.location?.search ?? '').get('set') ?? 0);
const HI = SET === 2;
LOOKS.splice(0, LOOKS.length, ...(SET === 1 ? LOOKS.slice(4, 7) : SET === 3 ? LOOKS.slice(7) : HI ? LOOKS.slice(0, 1) : LOOKS.slice(0, 4)));
const OUT = HI ? CELL * 2 : CELL;
const W = PER * OUT, H = OUT * LOOKS.length;
setFrame(W, H);

/** @param {any} pose @param {Look} look @param {number} fi */
function body(pose, look, fi) {
  const s = new Sprite();
  const { J, sword } = solve(pose);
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
  if (look.hair && look.head !== 'horned') {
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
  } else if (look.head === 'kettle') {
    // 쇠 솥 투구: 넓은 챙, 그늘 속 눈
    s.blob(J.head.x + fx2 * 1.5, J.head.y + fy2 * 1.5, 3.6, 4.4, mid(SKIN, 0.5));
    s.blob(J.head.x - fx2 * 0.3 + ux * 2.2, J.head.y - fy2 * 0.3 + uy * 2.2, 5.4, 4.4, mid(IRONR, 0.6));
    s.capsule(J.head.x - fx2 * 7 + ux * 0.6, J.head.y - fy2 * 7 + uy * 0.6, J.head.x + fx2 * 7 + ux * 0.6, J.head.y + fy2 * 7 + uy * 0.6, 1.2, mid(IRONR, 0.75));
    s.set(J.head.x + fx2 * 3 - ux * 1, J.head.y + fy2 * 3 - uy * 1, look.eye, 0, 0, 110);
    s.mark(J.head.x + fx2 * 2 - ux * 1, J.head.y + fy2 * 2 - uy * 1, INK);
  } else if (look.head === 'horned') {
    // 큰 맨머리 + 뿔 투구 + 붉은 수염(hair는 수염: 턱에서 아래로)
    s.blob(J.head.x + fx2 * 0.8, J.head.y + fy2 * 0.8, 5.6, 6, mid(SKIN, 0.55));
    s.blob(J.head.x - fx2 * 0.3 + ux * 2.6, J.head.y - fy2 * 0.3 + uy * 2.6, 6, 3.8, mid(IRONR, 0.55));
    for (const o of [3.5, -3.5]) {
      const rx = J.head.x + ux * 3 + fx2 * o, ry = J.head.y + uy * 3 + fy2 * o;
      s.capsule(rx, ry, rx + ux * 4 + fx2 * o * 0.9, ry + uy * 4 + fy2 * o * 0.9, 1.4, mid(BONE, o > 0 ? 0.8 : 0.55));
      s.capsule(rx + ux * 4 + fx2 * o * 0.9, ry + uy * 4 + fy2 * o * 0.9, rx + ux * 7 + fx2 * o * 0.6, ry + uy * 7 + fy2 * o * 0.6, 0.8, mid(BONE, 0.85));
    }
    for (let i = 0; i < 4; i++) s.blob(J.head.x + fx2 * (2.5 - i * 0.3) - ux * (3 + i * 1.3), J.head.y + fy2 * (2.5 - i * 0.3) - uy * (3 + i * 1.3), 3 - i * 0.5, 2.2, mid(HAIR_R, 0.55 - i * 0.05));
    s.set(J.head.x + fx2 * 3.2 + ux * 0.5, J.head.y + fy2 * 3.2 + uy * 0.5, look.eye, 0, 0, 130);
    s.mark(J.head.x + fx2 * 2.2 + ux * 1.3, J.head.y + fy2 * 2.2 + uy * 1.3, INK);
  } else if (look.head === 'goggles') {
    // 가죽 모자 + 큰 둥근 고글(빛 반사) + 코 가리개
    s.blob(J.head.x + fx2 * 1, J.head.y + fy2 * 1, 4.6, 5.2, mid(SKIN, 0.55));
    s.blob(J.head.x - fx2 * 0.5 + ux * 2, J.head.y - fy2 * 0.5 + uy * 2, 5.4, 4, mid(LEATHER, 0.55));
    const gx = J.head.x + fx2 * 3 + ux * 0.6, gy = J.head.y + fy2 * 3 + uy * 0.6;
    s.blob(gx, gy, 2.2, 2.2, mid(BRONZE, 0.6));
    s.set(gx, gy, mid(TEAL, 0.9), 0, 0, 90); s.set(gx - 0.8, gy - 0.8, mid(TEAL, 1), 0, 0, 140);
    s.capsule(gx - fx2 * 2, gy - fy2 * 2, J.head.x - fx2 * 5 + ux * 0.6, J.head.y - fy2 * 5 + uy * 0.6, 0.7, mid(LEATHER, 0.3));
    s.capsule(J.head.x + fx2 * 1 - ux * 3, J.head.y + fy2 * 1 - uy * 3, J.head.x + fx2 * 4.5 - ux * 2.5, J.head.y + fy2 * 4.5 - uy * 2.5, 1.4, mid(ORANGE, 0.45));
  } else if (look.head === 'woodmask') {
    // 길쭉한 나무 탈(초록 눈 구멍), 머리 뒤로 깃 다발, 뼈 목걸이
    s.blob(J.head.x - fx2 * 0.8, J.head.y - fy2 * 0.8, 5.6, 6.2, mid(MOSSR, 0.35));
    for (let k = 0; k < 4; k++) {
      const t = k / 3;
      s.capsule(J.head.x - fx2 * 3 + ux * 3, J.head.y - fy2 * 3 + uy * 3, J.head.x - fx2 * (7 + k) + ux * (9 - k * 2.4), J.head.y - fy2 * (7 + k) + uy * (9 - k * 2.4), 0.9, k % 2 ? mid(CRIMSON, 0.6) : mid(BONE, 0.75 - t * 0.1));
    }
    s.blob(J.head.x + fx2 * 2.6 - ux * 0.8, J.head.y + fy2 * 2.6 - uy * 0.8, 3.2, 5.8, mid(LEATHER, 0.7));
    for (const o of [3.2, 1.4]) s.set(J.head.x + fx2 * o + ux * 1, J.head.y + fy2 * o + uy * 1, look.eye, 0, 0, 160);
    for (let k = 0; k <= 2; k++) s.mark(J.head.x + fx2 * (1.8 + k * 0.7) - ux * 3.2, J.head.y + fy2 * (1.8 + k * 0.7) - uy * 3.2, INK);
    for (let k = -2; k <= 2; k++) s.set(J.neck.x + bx * k * 0.8 + 1, J.neck.y + 2 + Math.abs(k) * 0.3, mid(BONE, 0.8), 0, -0.2);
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
  if (look.held) held(s, J, look, sword, { bx, by, ux, uy, fx2, fy2, mid });
  s.blob(J.handF.x, J.handF.y, 2.3, 2.3, mid(look.hand, 0.7));
  return s;
}

/**
 * 졸개 손에 든 것: 검 각도(sword, 도)를 따라 손에서 뻗는다. 방패는 가슴 앞에 든다.
 * @param {Sprite} s @param {any} J @param {Look} look @param {number} sword @param {any} v
 */
function held(s, J, look, sword, v) {
  const { bx, by, mid } = v;
  const a = sword * Math.PI / 180, dx = Math.sin(a), dy = -Math.cos(a);   // 손에서 날 끝 쪽
  const px = -dy, py = dx;                                                 // 옆
  const at = (/** @type {number} */ t, /** @type {number} */ o = 0) => [J.handF.x + dx * t + px * o, J.handF.y + dy * t + py * o];
  if (look.held === 'club') {
    // 굵어지는 나무 몽둥이 + 쇠 가시 + 쇠 테
    for (let t = -4; t <= 24; t += 0.5) { const [x, y] = at(t); s.blob(x, y, 1.8 + Math.max(0, t) * 0.12, 1.8 + Math.max(0, t) * 0.12, mid(LEATHER, 0.55 + (t > 14 ? 0.1 : 0))); }
    for (const t of [9, 15]) { const [x, y] = at(t); s.capsule(x + px * 3, y + py * 3, x - px * 3, y - py * 3, 0.9, mid(IRONR, 0.7)); }
    for (const [t, o] of [[13, 1], [17, -1], [20, 1], [23, -1], [18, 1], [11, -1]]) {
      const [x, y] = at(t, o * (2.6 + t * 0.12)); const [x2, y2] = at(t + 1, o * (5 + t * 0.12));
      s.capsule(x, y, x2, y2, 0.5, mid(IRONR, 0.85));
    }
  } else if (look.held === 'staff') {
    // 굽은 나무 지팡이, 끝에 뼈 고리와 초록 빛 구슬
    for (let t = -18; t <= 16; t += 0.5) { const bend = t > 10 ? (t - 10) * 0.35 : 0; const [x, y] = at(t, bend); s.blob(x, y, 1.2, 1.2, mid(LEATHER, 0.6)); }
    const [ox, oy] = at(18, 2.5);
    s.blob(ox, oy, 3, 3, mid(MOSSR, 0.85));
    s.set(ox, oy, mid(MOSSR, 1), 0, 0, 200); s.set(ox - 1, oy - 1, mid(MOSSR, 0.9), 0, 0, 150); s.set(ox + 1, oy, mid(MOSSR, 0.9), 0, 0, 120);
    const [rx, ry] = at(13, 0); s.capsule(rx + px * 2.5, ry + py * 2.5, rx - px * 2.5, ry - py * 2.5, 0.8, mid(BONE, 0.7));
    for (const o of [-1, 1]) { const [fx, fy] = at(12, o * 3); s.capsule(fx, fy, fx + o * px * 2 - dx * 4, fy + o * py * 2 - dy * 4, 0.7, mid(CRIMSON, 0.6)); }
  } else if (look.held === 'bomb') {
    // 둥근 검은 폭탄 + 심지 + 불꽃
    const [cx, cy] = at(4);
    s.blob(cx, cy, 4.2, 4.2, mid(DARK, 0.4));
    s.set(cx - 1.5, cy - 1.5, mid(DARK, 0.9), -0.5, -0.5, 0);
    const [qx, qy] = at(8.5, 1.5);
    s.capsule(cx + dx * 3.5, cy + dy * 3.5, qx, qy, 0.6, mid(LEATHER, 0.7));
    s.set(qx, qy, EMBER[5], 0, 0, 220); s.set(qx + 1, qy - 1, EMBER[3], 0, 0, 160); s.set(qx - 1, qy - 1, EMBER[4], 0, 0, 140);
  } else if (look.held === 'shield') {
    // 손도끼(앞 손)
    for (let t = -3; t <= 12; t += 0.5) { const [x, y] = at(t); s.blob(x, y, 0.9, 0.9, mid(LEATHER, 0.6)); }
    for (let k = 0; k <= 5; k++) { const [x, y] = at(9 + k * 0.6, 0); const [x2, y2] = at(8 + k * 0.6, 4.5 - k * 0.3); s.capsule(x, y, x2, y2, 0.8, mid(IRONR, 0.6 + k * 0.05)); }
    // 큰 연 방패: 가슴 앞(몸 앞쪽), 위가 넓고 아래가 뾰족, 붉은 띠와 쇠 테, 가운데 쇠 돌기
    const sx = (J.shoulder.x + J.hip.x) / 2 - bx * 5.5 + 1, sy = (J.shoulder.y + J.hip.y) / 2 + 1;
    for (let y = -11; y <= 12; y++) {
      const half = y < 4 ? 6 : Math.round(6 * (12 - y) / 8);
      for (let x = -half; x <= half; x++) {
        const edge = Math.abs(x) === half || y === -11;
        const band = Math.abs(x) <= 1;
        const c = edge ? mid(IRONR, 0.75) : band ? mid(CRIMSON, 0.55) : mid(IRONR, 0.45 + (y % 4 === 0 ? -0.05 : 0));
        s.set(sx + x, sy + y, c, 0.55 + x / 12, y < -9 ? -0.6 : 0.05);
      }
    }
    s.blob(sx, sy - 2, 1.8, 1.8, mid(IRONR, 0.9));
  }
}

/**
 * 주인공 기사(도트 셀 명암): 판마다 그림자·중간·밝음·반짝임 네 단으로 직접 칠하고(엔진 빛은 고르게), 판 가장자리는 어두운 선으로 가른다.
 * 크게 각진 실루엣 — 통 투구(금 십자 테, 눈 틈에 붉은 빛), 두툼한 가슴판과 겹친 배 판, 큰 둥근 어깨받이(금 테),
 * 넓적다리 가리개, 큰 무릎 덮개, 종아리가 불룩한 정강이 판, 앞이 뾰족한 쇠신, 손목이 벌어진 판 장갑,
 * 사슬 허리, 붉은 앞천, 끝이 해진 보라 망토. 좌표는 96칸 기준, K배로 그린다.
 * @param {Sprite} S @param {any} J @param {Look} look @param {number} sway @param {number} K @param {any} v
 */
function knight(S, J, look, sway, K, v) {
  const { fx, fy, fl, bx, by, ux, uy } = v;
  const dx = fx / fl, dy = fy / fl;
  const R = (/** @type {number[]} */ r, /** @type {number} */ k) => r[Math.max(0, Math.min(r.length - 1, Math.round((r.length - 1) * k)))];
  const lerp = (/** @type {any} */ p, /** @type {any} */ q, /** @type {number} */ t) => ({ x: p.x + (q.x - p.x) * t, y: p.y + (q.y - p.y) * t });
  const LX = 0.45, LY = -0.89;   // 빛이 오는 쪽(앞 위)
  /** 그리기 도구(대상 그림에 K배로) */
  const G = (/** @type {Sprite} */ T) => ({
    blob: (/** @type {number} */ x, /** @type {number} */ y, /** @type {number} */ rx, /** @type {number} */ ry) => T.blob(x * K, y * K, rx * K, ry * K, 0),
    cap: (/** @type {any} */ p, /** @type {any} */ q, /** @type {number} */ r) => T.capsule(p.x * K, p.y * K, q.x * K, q.y * K, r * K, 0),
    poly: (/** @type {{x:number,y:number}[]} */ pts) => {
      const P = pts.map((q) => ({ x: q.x * K, y: q.y * K }));
      const x0 = Math.floor(Math.min(...P.map((q) => q.x))), x1 = Math.ceil(Math.max(...P.map((q) => q.x)));
      const y0 = Math.floor(Math.min(...P.map((q) => q.y))), y1 = Math.ceil(Math.max(...P.map((q) => q.y)));
      for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
        let inside = false;
        for (let i = 0, j = P.length - 1; i < P.length; j = i++) {
          const A = P[i], B = P[j];
          if ((A.y > y + 0.5) !== (B.y > y + 0.5) && x + 0.5 < (B.x - A.x) * (y + 0.5 - A.y) / (B.y - A.y) + A.x) inside = !inside;
        }
        if (inside) T.set(x, y, 0);
      }
    },
  });
  /**
   * 덩어리 하나를 셀 명암으로 칠한다. mode 'cyl' = 빛 쪽으로 갈수록 밝은 띠, 'ball' = 빛 쪽 한 점에서 퍼지는 둥근 반짝임.
   * dark = 뒤쪽(몸 너머)이라 전체를 어둡게. 가장자리는 그늘 쪽만 진한 선, 빛 쪽은 밝은 테.
   */
  const vol = (/** @type {(g:any)=>void} */ draw, /** @type {number[]} */ ramp, o = /** @type {{mode?:string, dark?:boolean, shine?:boolean, base?:number, axis?:{X:number,Y:number}}} */ ({})) => {
    const T = new Sprite();
    draw(G(T));
    const pts = [...T.px.keys()].map((k) => k.split(',').map(Number));
    if (!pts.length) return T;
    // axis가 있으면 팔다리처럼 긴 판: 명암 띠가 길이 방향으로 나란히(빛 쪽 옆면이 밝다)
    let lx = LX, ly = LY;
    if (o.axis) { lx = o.axis.Y; ly = -o.axis.X; if (lx * LX + ly * LY < 0) { lx = -lx; ly = -ly; } }
    let mn = 1e9, mx = -1e9, hx = 0, hy = 0, cx = 0, cy = 0;
    for (const [x, y] of pts) { const pj = x * lx + y * ly; if (pj < mn) mn = pj; if (pj > mx) { mx = pj; hx = x; hy = y; } cx += x; cy += y; }
    cx /= pts.length; cy /= pts.length;
    const sx = hx + (cx - hx) * 0.38, sy = hy + (cy - hy) * 0.38;   // 반짝임 중심(빛 쪽 끝에서 조금 안)
    let md = 1;
    for (const [x, y] of pts) md = Math.max(md, Math.hypot(x - sx, y - sy));
    const dk = o.dark ? 0.7 : 1, b0 = o.base ?? 0;
    for (const [x, y] of pts) {
      let t = o.mode === 'ball' ? 1 - Math.hypot(x - sx, y - sy) / md : (x * lx + y * ly - mn) / Math.max(1, mx - mn);
      t = Math.max(0, Math.min(1, t + b0));
      // 쇠: 그늘 → 중간 → 어두운 반사 띠 → 밝음 → 1~2칸 반짝임. 천(shine:false)은 세 단만.
      let k = o.shine === false ? (t > 0.62 ? 0.7 : t > 0.3 ? 0.5 : 0.3)
        : t > 0.9 && !o.dark ? 1 : t > 0.64 ? 0.8 : t > 0.55 ? 0.44 : t > 0.24 ? 0.56 : 0.3;
      const edge = !T.has(x + 1, y) || !T.has(x - 1, y) || !T.has(x, y + 1) || !T.has(x, y - 1);
      if (edge) k = t > 0.6 ? Math.min(k, 0.9) : 0.12;   // 빛 쪽 테는 밝게, 그늘 쪽은 진하게
      S.mark(x, y, R(ramp, k * dk));
    }
    return T;
  };
  /** 한 칸 선(금 테·이음매) */
  const line = (/** @type {any} */ p, /** @type {any} */ q, /** @type {number} */ c, e = 0) => {
    const n = Math.ceil(Math.hypot(q.x - p.x, q.y - p.y) * K * 1.4) + 1;
    for (let i = 0; i <= n; i++) { const x = (p.x + (q.x - p.x) * i / n) * K, y = (p.y + (q.y - p.y) * i / n) * K; if (e) S.set(x, y, c, 0, 0, e); else S.mark(x, y, c); }
  };
  /** 금 테: 빛 쪽 반은 밝게, 그늘 쪽은 어둡게 */
  const gold = (/** @type {any} */ p, /** @type {any} */ q, dark = false) => {
    const n = Math.ceil(Math.hypot(q.x - p.x, q.y - p.y) * K * 1.4) + 1;
    for (let i = 0; i <= n; i++) {
      const t = i / n, x = p.x + (q.x - p.x) * t, y = p.y + (q.y - p.y) * t;
      S.mark(x * K, y * K, R(GOLDK, dark ? 0.4 : (i / n < 0.5 ? 0.85 : 0.6)));
    }
  };
  const goldArc = (/** @type {number} */ x, /** @type {number} */ y, /** @type {number} */ rx, /** @type {number} */ ry, /** @type {number} */ a0, /** @type {number} */ a1, dark = false) => {
    for (let a = a0; a <= a1; a += 0.5 / (K * Math.max(rx, ry))) {
      const px = Math.cos(a) * rx, py = Math.sin(a) * ry, lit = px * LX + py * LY > 0;
      S.mark((x + px) * K, (y + py) * K, R(GOLDK, dark ? 0.4 : lit ? 0.9 : 0.55));
    }
  };
  const seam = (/** @type {any} */ p, /** @type {any} */ q, dark = false) => line(p, q, R(STEEL, dark ? 0.06 : 0.14));
  const fr = (/** @type {any} */ o, /** @type {any} */ q) => {
    const vx = q.x - o.x, vy = q.y - o.y, l = Math.hypot(vx, vy) || 1, X = vx / l, Y = vy / l;
    return { p: (/** @type {number} */ s2, /** @type {number} */ w) => ({ x: o.x + X * s2 + Y * w, y: o.y + Y * s2 - X * w }), X, Y, len: l };
  };
  const H = J.head, Ft = fr(J.shoulder, J.hip);   // 몸통: s 0(어깨)~18, w 앞(+)
  const kneeMid = lerp(J.kneeF, J.kneeB, 0.5), footMid = lerp(J.footF, J.footB, 0.5);

  // 1) 망토: 크게 펼쳐져 실루엣을 만든다. 판 여섯(주름마다 빛 받는 쪽이 번갈아), 끝은 해진 톱니
  const hem = lerp(kneeMid, footMid, 0.95);
  const CP = (/** @type {number} */ o, /** @type {number} */ t, /** @type {number} */ rag) => ({
    x: J.shoulder.x + (hem.x - J.shoulder.x) * t + bx * (1.5 + o * (3.5 + t * 14)) + sway * t * t * 3 * (0.5 + o),
    y: J.shoulder.y + 0.5 + (hem.y + 1 - rag * t * t - J.shoulder.y - 0.5) * t + by * (1.5 + o * (3.5 + t * 14)) - o * t * 3 });
  const rags = [0.4, 2.6, 0.8, 3.2, 1.0, 2.4, 0.6];
  for (let j = 0; j < 6; j++) {
    const o0 = j / 6, o1 = (j + 1) / 6, pts = [];
    for (let i = 0; i <= 10; i++) pts.push(CP(o0, i / 10, rags[j]));
    pts.push(CP((o0 + o1) / 2, 1, (rags[j] + rags[j + 1]) / 2 + (j % 2 ? -1.8 : 1.6)));
    for (let i = 10; i >= 0; i--) pts.push(CP(o1, i / 10, rags[j + 1]));
    vol((g) => g.poly(pts), CAPE, { shine: false, base: j === 5 ? 0.25 : (j % 2 ? 0.1 : -0.14) });
  }

  // 2) 다리: 넓적다리 판 → 무릎 덮개(작게, 옆 날개) → 종아리 불룩한 정강이 판 → 쇠신. 금 없음.
  const leg = (/** @type {any} */ knee, /** @type {any} */ foot, /** @type {boolean} */ dark) => {
    const F = fr(J.hip, knee), Gs = fr(knee, foot);
    vol((g) => g.cap(J.hip, knee, 2.4), STEEL, { dark: true, shine: false });   // 사슬·속옷
    vol((g) => g.poly([F.p(1.0, -3.8), F.p(1.0, 4.0), F.p(F.len - 1.8, 3.2), F.p(F.len - 0.8, 0.2), F.p(F.len - 1.8, -3.0)]), STEEL, { dark, axis: F });
    vol((g) => g.poly([Gs.p(0.6, -2.4), Gs.p(1.0, 2.8), Gs.p(Gs.len - 1.6, 2.2), Gs.p(Gs.len - 0.6, -2.0), Gs.p(Gs.len * 0.42, -3.6)]), STEEL, { dark, axis: Gs });
    const toe = Gs.p(Gs.len + 0.6, 6.4);
    vol((g) => g.poly([Gs.p(Gs.len - 2.2, -2.4), Gs.p(Gs.len - 2.2, 2.6), Gs.p(Gs.len - 0.4, 4.6), toe, Gs.p(Gs.len + 1.8, 5.4), Gs.p(Gs.len + 1.8, -2.8)]), STEEL, { dark });
    seam(Gs.p(Gs.len - 0.2, 0.6), Gs.p(Gs.len + 1.6, 0.6), dark);
    vol((g) => { g.blob(knee.x + F.Y * 0.8, knee.y - F.X * 0.8, 2.4, 2.2); g.poly([F.p(F.len - 1.6, 1.4), F.p(F.len + 0.2, 3.8), F.p(F.len + 1.8, 1.4)]); }, STEEL, { dark, base: 0.05 });
  };
  const arm = (/** @type {any} */ sh, /** @type {any} */ el, /** @type {any} */ hd, /** @type {boolean} */ dark) => {
    const U = fr(sh, el), V = fr(el, hd);
    vol((g) => g.poly([U.p(0, -2.8), U.p(0, 2.8), U.p(U.len, 2.3), U.p(U.len, -2.3)]), STEEL, { dark, axis: U });
    vol((g) => g.poly([V.p(0.6, -2.1), V.p(0.6, 2.1), V.p(V.len * 0.72, 2.8), V.p(V.len * 0.72, -2.8)]), STEEL, { dark, axis: V });
    seam(V.p(V.len * 0.72, -2.7), V.p(V.len * 0.72, 2.7), dark);
    vol((g) => { g.blob(el.x, el.y, 2.2, 2.2); g.poly([U.p(U.len - 1.4, -1.6), U.p(U.len + 1.6, -3.2), U.p(U.len + 1.0, 0.4)]); }, STEEL, { dark, base: 0.05 });
    vol((g) => g.poly([V.p(V.len * 0.72, -2.5), V.p(V.len * 0.72, 2.5), V.p(V.len + 1.4, 2.7), V.p(V.len + 2.6, 0.6), V.p(V.len + 1.8, -2.5)]), STEEL, { dark });
    seam(V.p(V.len + 0.4, -2.3), V.p(V.len + 0.4, 2.6), dark);
  };
  // 어깨받이: 둥근 공 대신 위가 둥근 판(돔) + 아래로 겹친 판 둘. 금은 돔 아래 가장자리에만.
  const pauldron = (/** @type {any} */ sh, /** @type {any} */ el, /** @type {boolean} */ dark) => {
    const A = fr(sh, el);
    for (const [k, w] of [[5.0, 4.2], [3.2, 4.8]]) {
      vol((g) => g.poly([A.p(k - 1.6, -w), A.p(k - 1.6, w), A.p(k + 0.4, w * 0.9), A.p(k + 1.0, 0), A.p(k + 0.4, -w * 0.9)]), STEEL, { dark, base: -0.05 });
    }
    const dome = [];
    for (let i = 0; i <= 12; i++) { const a = Math.PI * i / 12; dome.push(A.p(1.8 - Math.sin(a) * 5.6, -Math.cos(a) * 5.4)); }
    vol((g) => g.poly(dome), STEEL, { dark });
    for (let i = 0; i < 12; i++) { const a0 = Math.PI * i / 12, a1 = Math.PI * (i + 1) / 12; if (i < 3 || i > 8) gold(A.p(1.8 - Math.sin(a0) * 5.0, -Math.cos(a0) * 4.8), A.p(1.8 - Math.sin(a1) * 5.0, -Math.cos(a1) * 4.8), dark); }
  };

  leg(J.kneeB, J.footB, true);
  arm(J.shB, J.elbowB, J.handB, true);
  pauldron(J.shB, J.elbowB, true);

  // 3) 몸통: 사슬 허리 → 겹친 배 판 셋 → 가슴판(가운데 능선) → 목 받침 → 허리띠 → 넓적다리 가리개
  const mail = vol((g) => g.cap(Ft.p(10, 0), Ft.p(19.5, 0.4), 4.2), STEEL, { dark: true, shine: false });
  for (const k of mail.px.keys()) { const [x, y] = k.split(',').map(Number); if ((x + y) % 3 === 0) S.mark(x, y, R(STEEL, 0.4)); }
  for (let i = 2; i >= 0; i--) vol((g) => g.poly([Ft.p(10.6 + i * 2.1, -4.6 + i * 0.2), Ft.p(10.6 + i * 2.1, 4.8 - i * 0.5), Ft.p(13.0 + i * 2.1, 4.5 - i * 0.5), Ft.p(13.0 + i * 2.1, -4.4 + i * 0.2)]), STEEL, { base: -0.08, axis: Ft });
  // 가슴판: 앞으로 불룩한 각진 판(공 아님)
  vol((g) => g.poly([Ft.p(-1.6, -5.0), Ft.p(-1.2, 4.2), Ft.p(2.4, 6.6), Ft.p(6.8, 7.0), Ft.p(10.6, 5.0), Ft.p(11.4, 0), Ft.p(10.6, -5.0), Ft.p(4.0, -5.6)]), STEEL, { axis: Ft });
  line(Ft.p(0.6, 5.0), Ft.p(9.8, 4.6), R(STEEL, 0.32));   // 가운데 능선(그늘 쪽 선)
  line(Ft.p(0.6, 5.6), Ft.p(9.8, 5.3), R(STEEL, 1));      // 능선 반짝임 1칸
  const nk = Ft.p(-2.2, 0.4);
  vol((g) => g.poly([{ x: nk.x - 3.8, y: nk.y + 1.4 }, { x: nk.x - 3.0, y: nk.y - 1.6 }, { x: nk.x + 3.2, y: nk.y - 1.8 }, { x: nk.x + 4.0, y: nk.y + 1.4 }]), STEEL, {});
  // 허리띠 + 금 고리
  vol((g) => g.poly([Ft.p(12.4, -4.8), Ft.p(12.4, 5.0), Ft.p(14.0, 4.9), Ft.p(14.0, -4.7)]), LEATHER, { shine: false });
  const bk = Ft.p(13.2, 4.6);
  vol((g) => g.blob(bk.x, bk.y, 1.4, 1.4), GOLDK, { mode: 'ball' });
  const tasset = (/** @type {any} */ knee, /** @type {number} */ side, /** @type {boolean} */ dark) => {
    const F = fr(J.hip, knee);
    vol((g) => g.poly([F.p(-2.2, side * 0.4), F.p(-2.2, side * 4.8), F.p(6.0, side * 5.2), F.p(6.8, side * 0.8)]), STEEL, { dark, axis: F });
    seam(F.p(2.2, side * 0.6), F.p(2.0, side * 5.0), dark);
  };
  tasset(J.kneeB, -1, true);

  // 4) 투구: 크게(머리 비율을 키움) — 위는 둥글고 앞은 평평한 통 투구, 금 십자 테, 눈 틈(붉은 빛), 숨구멍
  const HS = 1.15, Hc = { x: H.x - ux * 1.9, y: H.y - uy * 1.9 };
  const Hf = fr(Hc, { x: Hc.x - ux, y: Hc.y - uy });   // s 아래, w 앞
  const hp = (/** @type {number} */ a, /** @type {number} */ b) => Hf.p(a * HS, b * HS);
  vol((g) => g.poly([hp(-5.4, -3.8), hp(-6.0, 0), hp(-5.4, 3.0), hp(-4.2, 4.6), hp(4.0, 4.9), hp(4.8, 2.0), hp(4.6, -3.6), hp(2.4, -4.8), hp(-3.4, -4.8)]), STEEL, {});
  gold(hp(-3.0, -4.5), hp(-3.4, 4.9));                     // 이마 테
  gold(hp(-3.0, 5.0), hp(4.0, 5.0));                       // 얼굴 가운데 세로 테
  for (const q of [-1.3, -0.8]) line(hp(q, 0.4), hp(q, 4.8), INK);   // 눈 틈
  line(hp(-1.05, 3.0), hp(-1.05, 4.7), look.eye, 150);
  for (let i = 0; i < 3; i++) for (let j = 0; j < 2; j++) line(hp(1.2 + i * 0.9, 3.0 + j * 0.9), hp(1.2 + i * 0.9, 3.0 + j * 0.9), INK);

  // 5) 앞 다리 → 앞 가리개 → 붉은 앞천 → 앞 팔 → 앞 어깨받이
  leg(J.kneeF, J.footF, false);
  tasset(J.kneeF, 1, false);
  {
    const top = Ft.p(13.8, 4.6), top2 = Ft.p(13.8, 0.8);
    const len = 17, sw = sway * 1.2 - 1.0;
    const hx = dx * 0.5, hy = dy * 0.5 + 0.5, hl = Math.hypot(hx, hy) || 1;
    const at = (/** @type {any} */ o, /** @type {number} */ t) => ({ x: o.x + hx / hl * len * t + sw * t * t, y: o.y + hy / hl * len * t });
    const pts = [];
    for (let i = 0; i <= 8; i++) pts.push(at(top, i / 8));
    pts.push({ x: at(top, 1).x - 0.8, y: at(top, 1).y + 0.8 }, { x: (at(top, 1).x + at(top2, 1).x) / 2, y: at(top, 1).y - 0.6 }, { x: at(top2, 1).x + 0.6, y: at(top2, 1).y + 1.0 });
    for (let i = 8; i >= 0; i--) pts.push(at(top2, i / 8));
    vol((g) => g.poly(pts), TABARD, { shine: false });
    for (let i = 1; i < 8; i++) line(at(lerp(top, top2, 0.55), i / 8), at(lerp(top, top2, 0.55), (i + 1) / 8), R(TABARD, 0.3));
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
