// @ts-check
// 검객 자세(그림 엔진 없이 계산만): 동작마다 프레임의 관절 각도 → 관절 자리, 손(검 쥐는 점), 검 각도.
// swordsman.js(그림판)와 swordsman_meta.mjs(프레임 JSON 쓰기)가 같이 쓴다.
// 좌표: 칸 안, 오른쪽을 본다, 아래가 +y. 발이 땅(y = 0)에 닿는다. 각도는 도: 팔다리는 "아래"에서 앞(+x)으로 돈 각,
// 몸통은 "위"에서 앞으로 기운 각, 검은 "위"에서 시계 방향(앞으로) 돈 각.

export const CELL = 96;
export const FOOT = { x: 44, y: 88 };   // 칸 안에서 땅에 닿는 발 아래 가운데
export const LEN = { thigh: 14, shin: 14, torso: 20, neck: 3, upper: 11, fore: 10 };

/** @typedef {{torso:number, head?:number, tF:number, sF:number, tB:number, sB:number, uF:number, fF:number, uB:number, fB:number, sword:number, rot?:number, air?:number, bob?:number}} Pose */

const rad = (/** @type {number} */ d) => d * Math.PI / 180;
/** 아래에서 앞으로 a도 돈 방향으로 len */
const down = (/** @type {{x:number,y:number}} */ p, /** @type {number} */ a, /** @type {number} */ len) => ({ x: p.x + Math.sin(rad(a)) * len, y: p.y + Math.cos(rad(a)) * len });

/** 자세 → 관절(칸 좌표). 땅에 선 자세는 낮은 발이 땅에, 공중(air)은 엉덩이 높이를 정해 둔다. */
export function solve(/** @type {Pose} */ p) {
  const hip = { x: 0, y: 0 };
  const shoulder = { x: hip.x + Math.sin(rad(p.torso)) * LEN.torso, y: hip.y - Math.cos(rad(p.torso)) * LEN.torso };
  const neck = { x: shoulder.x + Math.sin(rad(p.torso + (p.head ?? 0))) * LEN.neck, y: shoulder.y - Math.cos(rad(p.torso + (p.head ?? 0))) * LEN.neck };
  const head = { x: neck.x + Math.sin(rad(p.torso + (p.head ?? 0))) * 6, y: neck.y - Math.cos(rad(p.torso + (p.head ?? 0))) * 6 };
  const kneeF = down(hip, p.tF, LEN.thigh), footF = down(kneeF, p.sF, LEN.shin);
  const kneeB = down(hip, p.tB, LEN.thigh), footB = down(kneeB, p.sB, LEN.shin);
  const shF = { x: shoulder.x + 1, y: shoulder.y + 2 }, shB = { x: shoulder.x - 1, y: shoulder.y + 2 };
  const elbowF = down(shF, p.uF, LEN.upper), handF = down(elbowF, p.fF, LEN.fore);
  const elbowB = down(shB, p.uB, LEN.upper), handB = down(elbowB, p.fB, LEN.fore);
  /** @type {Record<string, {x:number,y:number}>} */
  const J = { hip, shoulder, neck, head, kneeF, footF, kneeB, footB, shF, shB, elbowF, handF, elbowB, handB };
  let sword = p.sword;
  // 구르기·쓰러짐: 몸 가운데를 축으로 통째로 돈다
  if (p.rot) {
    const c = { x: (hip.x + shoulder.x) / 2, y: (hip.y + shoulder.y) / 2 };
    const r = rad(p.rot), cs = Math.cos(r), sn = Math.sin(r);
    for (const k of Object.keys(J)) { const q = J[k]; const dx = q.x - c.x, dy = q.y - c.y; J[k] = { x: c.x + dx * cs - dy * sn, y: c.y + dx * sn + dy * cs }; }
    sword += p.rot;
  }
  // 땅 맞추기: 가장 낮은 점(발·몸 둘레)이 y = 0
  let ground = -1e9;
  for (const k of Object.keys(J)) {
    const pad = k === 'head' ? 6 : k.startsWith('foot') ? 1.5 : (k === 'hip' || k === 'shoulder') ? 5 : 2;
    ground = Math.max(ground, J[k].y + pad);
  }
  const bob = (p.bob ?? 0) - (p.air ?? 0);   // 공중 자세는 발이 땅에서 air만큼 뜬다
  for (const k of Object.keys(J)) J[k] = { x: J[k].x + FOOT.x, y: J[k].y - ground + FOOT.y + bob };
  return { J, sword };
}

/** 동작 이름, 프레임 자세들. 순서가 곧 그림판의 칸 순서. */
export const ANIMS = (() => {
  /** @type {Record<string, Pose[]>} */
  const A = {};
  const idle = { torso: 6, tF: 12, sF: 2, tB: -12, sB: -6, uF: 18, fF: 75, uB: -8, fB: 12, sword: 55 };
  A.idle = [idle, { ...idle, bob: 1, uF: 20, fF: 77, sword: 57 }];
  A.walk = [];
  for (let k = 0; k < 6; k++) {
    const ph = k / 6 * Math.PI * 2;
    const tF = 26 * Math.sin(ph), tB = -tF;
    const bendF = 34 * Math.max(0, Math.cos(ph)), bendB = 34 * Math.max(0, -Math.cos(ph));
    A.walk.push({ torso: 9, tF, sF: tF - bendF, tB, sB: tB - bendB, uF: 22 + 6 * Math.sin(ph + Math.PI), fF: 78, uB: -14 * Math.sin(ph), fB: 6 - 14 * Math.sin(ph), sword: 58 + 3 * Math.sin(ph), bob: Math.round(Math.abs(Math.cos(ph)) * -1) });
  }
  A.jump = [
    { torso: 10, tF: 55, sF: -10, tB: 15, sB: -45, uF: 120, fF: 150, uB: -40, fB: -10, sword: 25, air: 6 },
    { torso: 4, tF: 16, sF: 4, tB: -18, sB: -10, uF: 45, fF: 85, uB: -25, fB: 0, sword: 60, air: 4 },
  ];
  A.roll = [];
  for (let k = 0; k < 6; k++) A.roll.push({ torso: 70, head: 25, tF: 100, sF: -40, tB: 85, sB: -55, uF: 70, fF: 130, uB: 50, fB: 110, sword: 100, rot: k * 60 });
  A.slash = [
    { torso: -12, head: 6, tF: 22, sF: 8, tB: -26, sB: -14, uF: 165, fF: 200, uB: -30, fB: -10, sword: -35 },
    { torso: 16, tF: 30, sF: 8, tB: -30, sB: -18, uF: 95, fF: 92, uB: -40, fB: -20, sword: 90 },
    { torso: 28, head: -6, tF: 40, sF: 12, tB: -38, sB: -30, uF: 55, fF: 35, uB: -45, fB: -25, sword: 150 },
    { torso: 12, tF: 20, sF: 5, tB: -20, sB: -10, uF: 25, fF: 70, uB: -15, fB: 5, sword: 75 },
  ];
  A.windup = [
    { torso: -6, head: 4, tF: 16, sF: 4, tB: -18, sB: -8, uF: 172, fF: 178, uB: 150, fB: 175, sword: 0 },
    { torso: -7, head: 4, tF: 17, sF: 5, tB: -18, sB: -8, uF: 174, fF: 179, uB: 152, fB: 176, sword: 2, bob: 1 },
  ];
  A.cast = [
    { torso: 22, tF: 38, sF: 10, tB: -34, sB: -24, uF: 88, fF: 88, uB: 70, fB: 80, sword: 92 },
  ];
  A.hurt = [
    { torso: -18, head: -15, tF: 6, sF: 0, tB: -10, sB: -4, uF: -25, fF: 15, uB: -40, fB: -20, sword: 125 },
  ];
  A.stun = [
    { torso: 26, head: 30, tF: 32, sF: -12, tB: 22, sB: -24, uF: 6, fF: 8, uB: 2, fB: 4, sword: 172 },
    { torso: 28, head: 34, tF: 33, sF: -13, tB: 23, sB: -25, uF: 8, fF: 10, uB: 3, fB: 5, sword: 174, bob: 1 },
  ];
  A.dead = [
    { torso: 0, head: -10, tF: 8, sF: 2, tB: -6, sB: -2, uF: 40, fF: 60, uB: -60, fB: -40, sword: 110, rot: -90 },
  ];
  return A;
})();

export const ORDER = ['idle', 'walk', 'jump', 'roll', 'slash', 'windup', 'cast', 'hurt', 'stun', 'dead'];

/** 칸 순서대로 [{anim, i, pose}] */
export function frames() {
  /** @type {{anim:string,i:number,pose:Pose}[]} */
  const out = [];
  for (const a of ORDER) ANIMS[a].forEach((pose, i) => out.push({ anim: a, i, pose }));
  return out;
}
