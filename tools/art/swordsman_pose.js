// @ts-check
// 검객 자세(그림 엔진 없이 계산만): 동작마다 프레임의 관절 각도 → 관절 자리, 손(검 쥐는 점), 검 각도.
// swordsman.js(그림판)와 swordsman_meta.mjs(프레임 JSON 쓰기)가 같이 쓴다.
// 좌표: 칸 안, 오른쪽을 본다, 아래가 +y. 발이 땅(y = 0)에 닿는다. 각도는 도: 팔다리는 "아래"에서 앞(+x)으로 돈 각,
// 몸통은 "위"에서 앞으로 기운 각, 검은 "위"에서 시계 방향(앞으로) 돈 각.

export const CELL = 96;
export const FOOT = { x: 44, y: 88 };   // 칸 안에서 땅에 닿는 발 아래 가운데
// 비율: 다리 31(허벅지 16·정강이 15)로 길게, 몸통 18, 팔 23(손이 허벅지 중간께), 머리는 작게(목에서 5.5 위가 머리 가운데) — 6등신 남짓.
export const LEN = { thigh: 16, shin: 15, torso: 18, neck: 2.5, upper: 12, fore: 11, head: 5.5 };

/** @typedef {{torso:number, head?:number, tF:number, sF:number, tB:number, sB:number, uF:number, fF:number, uB:number, fB:number, sword:number, rot?:number, air?:number, bob?:number}} Pose */

const rad = (/** @type {number} */ d) => d * Math.PI / 180;
/** 아래에서 앞으로 a도 돈 방향으로 len */
const down = (/** @type {{x:number,y:number}} */ p, /** @type {number} */ a, /** @type {number} */ len) => ({ x: p.x + Math.sin(rad(a)) * len, y: p.y + Math.cos(rad(a)) * len });

/** 자세 → 관절(칸 좌표). 땅에 선 자세는 낮은 발이 땅에, 공중(air)은 엉덩이 높이를 정해 둔다. */
export function solve(/** @type {Pose} */ p) {
  const hip = { x: 0, y: 0 };
  const shoulder = { x: hip.x + Math.sin(rad(p.torso)) * LEN.torso, y: hip.y - Math.cos(rad(p.torso)) * LEN.torso };
  const neck = { x: shoulder.x + Math.sin(rad(p.torso + (p.head ?? 0))) * LEN.neck, y: shoulder.y - Math.cos(rad(p.torso + (p.head ?? 0))) * LEN.neck };
  const head = { x: neck.x + Math.sin(rad(p.torso + (p.head ?? 0))) * LEN.head, y: neck.y - Math.cos(rad(p.torso + (p.head ?? 0))) * LEN.head };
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
  const dx = p.dx ?? 0;                        // 내디딤: 몸 전체를 칸 안에서 앞으로
  for (const k of Object.keys(J)) J[k] = { x: J[k].x + FOOT.x + dx, y: J[k].y - ground + FOOT.y + bob };
  return { J, sword };
}

/** 두 자세 사이(t 0~1). 없는 값은 0(slen은 1). */
function mix(/** @type {any} */ a, /** @type {any} */ b, /** @type {number} */ t) {
  /** @type {any} */
  const o = {};
  for (const k of new Set([...Object.keys(a), ...Object.keys(b)])) {
    const d = k === 'slen' ? 1 : 0;   // 칼 보이는 길이는 없으면 1
    o[k] = (a[k] ?? d) + ((b[k] ?? d) - (a[k] ?? d)) * t;
  }
  return o;
}
const smooth = (/** @type {number} */ t) => t * t * (3 - 2 * t);
const outQuad = (/** @type {number} */ t) => 1 - (1 - t) * (1 - t);

/** 열쇠 자세 [틱, 자세, 들어오는 곡선?] 를 step 틱마다 한 칸으로 풀어 사이 칸을 만든다. */
function track(/** @type {[number, any, ((t:number)=>number)?][]} */ keys, /** @type {number} */ step, /** @type {number} */ count) {
  const out = [];
  for (let i = 0; i < count; i++) {
    const tk = i * step;
    let j = 0;
    while (j < keys.length - 2 && tk >= keys[j + 1][0]) j++;
    const [t0, p0] = keys[j], [t1, p1, ez] = keys[j + 1];
    const u = Math.max(0, Math.min(1, (tk - t0) / Math.max(1e-6, t1 - t0)));
    out.push(mix(p0, p1, (ez ?? smooth)(u)));
  }
  return out;
}

/** 동작 이름 → {자세들, 칸마다 틱(step), 되풀이(loop)}. 순서가 곧 그림판의 칸 순서.
 * 열쇠 자세 사이를 곡선으로 이어 칸을 촘촘히 만든다(움직임이 부드럽게). sway = 망토·머리칼이 뒤로 끌리는 정도. */
export const SPEC = (() => {
  /** @type {Record<string, {poses:any[], step:number, loop:boolean, strike?:number}>} */
  const A = {};
  // 서기: 숨 쉬듯 천천히 오르내림(8칸, 64틱 한 바퀴)
  const idle = { torso: 6, tF: 12, sF: 2, tB: -12, sB: -6, uF: 18, fF: 75, uB: -8, fB: 12, sword: 55 };
  A.idle = { step: 8, loop: true, poses: [] };
  for (let k = 0; k < 8; k++) {
    const w = (1 - Math.cos(k / 8 * Math.PI * 2)) / 2;
    A.idle.poses.push({ ...idle, torso: 6 + w * 1.5, bob: w * 1.2, uF: 18 + w * 3, fF: 75 + w * 3, uB: -8 - w * 2, sword: 55 + w * 3, sway: Math.sin(k / 8 * Math.PI * 2) * 0.8 });
  }
  // 걷기: 12칸(36틱 한 바퀴)
  A.walk = { step: 3, loop: true, poses: [] };
  for (let k = 0; k < 12; k++) {
    const ph = k / 12 * Math.PI * 2;
    const tF = 26 * Math.sin(ph), tB = -tF;
    const bendF = 34 * Math.max(0, Math.cos(ph)), bendB = 34 * Math.max(0, -Math.cos(ph));
    A.walk.poses.push({ torso: 9, tF, sF: tF - bendF, tB, sB: tB - bendB, uF: 22 + 6 * Math.sin(ph + Math.PI), fF: 78, uB: -14 * Math.sin(ph), fB: 6 - 14 * Math.sin(ph),
      sword: 58 + 3 * Math.sin(ph), bob: -Math.abs(Math.cos(ph)) * 1.2, sway: -1.5 + Math.sin(ph * 2) * 0.8 });
  }
  // 뛰기: 오름 2칸, 내림 2칸(속도로 고름)
  const up = { torso: 10, tF: 55, sF: -10, tB: 15, sB: -45, uF: 120, fF: 150, uB: -40, fB: -10, sword: 25, air: 6, sway: 2 };
  const down = { torso: 4, tF: 16, sF: 4, tB: -18, sB: -10, uF: 45, fF: 85, uB: -25, fB: 0, sword: 60, air: 4, sway: -2.5 };
  A.jump = { step: 1, loop: false, poses: [up, mix(up, down, 0.35), mix(up, down, 0.7), down] };
  // 구르기: 12칸(24틱)
  A.roll = { step: 2, loop: false, poses: [] };
  for (let k = 0; k < 12; k++) {
    const u = k / 12;
    A.roll.poses.push({ torso: 70, head: 25, tF: 100, sF: -40, tB: 85, sB: -55, uF: 70, fF: 130, uB: 50, fB: 110, sword: 100, rot: smooth(u) * 360 * (11 / 12) + 15, sway: 2 });
  }
  // 베기 20틱: 끌어올림(예비) → 앞으로(6틱, 맞기 시작) → 아래로 → 따라 흐름 → 제자리
  // 크게: 몸을 뒤로 젖혀 칼을 등 뒤까지 끌어올리고 → 앞발을 깊게 내디디며 몸째 내려치고 → 칼이 땅 가까이까지 따라 흐른 채 잠깐 버틴다.
  const k0 = { torso: -18, head: 8, tF: 16, sF: 4, tB: -30, sB: -16, uF: 172, fF: 212, uB: -45, fB: -25, sword: -55, sway: 3, bob: 0.5, dx: -2 };
  const k1 = { torso: 20, tF: 46, sF: 14, tB: -42, sB: -26, uF: 98, fF: 92, uB: -60, fB: -35, sword: 92, sway: -2.5, bob: 2.5, dx: -2.7 };
  const k2 = { torso: 38, head: -8, tF: 56, sF: 20, tB: -48, sB: -38, uF: 48, fF: 28, uB: -70, fB: -45, sword: 168, sway: -4.5, bob: 4, dx: 4 };
  const k3 = { ...k2, torso: 32, head: -4, uF: 42, fF: 24, sword: 174, sway: -3.5, bob: 3.5 };
  A.slash = { step: 2, loop: false, strike: 3, poses: track([[0, mix({ ...idle, sway: 0 }, k0, 0.6)], [4, k0, outQuad], [6, k1, (t) => t], [9, k2, (t) => t], [13, k3], [20, { ...idle, sway: 0 }, smooth]], 2, 10) };
  // 가로베기 18틱(콤보 2타): 칼을 몸 뒤로 눕혔다가(칼이 안쪽을 보아 짧게 보임) 앞으로 크게 휘둘러 펼친 뒤 몸 앞을 감싸며 돈다.
  // slen = 칼이 보이는 길이(1 = 다 보임). 옆에서 본 가로 휘두름을 칼 길이로 낸다.
  const g0 = { torso: -16, head: 6, tF: 28, sF: 6, tB: -30, sB: -14, uF: -50, fF: 10, uB: 35, fB: 70, sword: 104, slen: 0.25, sway: 2.5, bob: 1.5, dx: -2 };
  const g1 = { torso: 10, tF: 38, sF: 10, tB: -36, sB: -18, uF: 55, fF: 75, uB: -30, fB: 0, sword: 96, slen: 0.75, sway: 0, bob: 2, dx: 1 };
  const g2 = { torso: 26, head: -6, tF: 46, sF: 14, tB: -42, sB: -28, uF: 94, fF: 94, uB: -60, fB: -35, sword: 92, slen: 1, sway: -3.5, bob: 2.5, dx: 4 };
  const g3 = { torso: 22, tF: 40, sF: 12, tB: -38, sB: -24, uF: 60, fF: 125, uB: -50, fB: -25, sword: 76, slen: 0.4, sway: -3, bob: 2, dx: 4 };
  A.slash_side = { step: 2, loop: false, strike: 4, poses: track([[0, mix(idle, g0, 0.6)], [3, g0, outQuad], [6, g1, (t) => t], [8, g2, (t) => t], [12, g3, outQuad], [18, { ...idle, sway: 0 }]], 2, 9) };
  // 찌르기 26틱(콤보 끝): 칼을 허리로 당겨 몸을 낮췄다가 크게 내디디며 곧게 찌르고, 잠깐 버틴 뒤 돌아온다.
  const p0 = { torso: -10, head: 6, tF: 22, sF: 4, tB: -34, sB: -12, uF: -10, fF: 92, uB: 20, fB: 60, sword: 90, sway: 2.5, bob: 3, dx: -4 };
  const p1 = { torso: 40, head: -12, tF: 70, sF: 28, tB: -52, sB: -30, uF: 88, fF: 90, uB: -80, fB: -60, sword: 90, sway: -4.5, bob: 2, dx: 6 };
  const p2 = { ...p1, torso: 36, uF: 86, fF: 88, sword: 92, sway: -3.5 };
  A.slash_thrust = { step: 2, loop: false, strike: 4, poses: track([[0, mix(idle, p0, 0.5)], [5, p0, outQuad], [8, p1, (t) => 1 - (1 - t) ** 3], [13, p2], [20, mix(p2, idle, 0.6), outQuad], [26, { ...idle, sway: 0 }]], 2, 13) };
  // 공중 베기 16틱: 다리를 접고 머리 위에서 앞아래로 크게 돌려 벤다.
  const a0 = { torso: -20, head: 8, tF: 70, sF: -30, tB: 40, sB: -55, uF: 172, fF: 210, uB: -40, fB: -10, sword: -55, air: 7, sway: 3 };
  const a1 = { torso: 14, tF: 85, sF: -45, tB: 55, sB: -70, uF: 110, fF: 100, uB: -55, fB: -25, sword: 72, air: 7, sway: 0, rot: 12 };
  const a2 = { torso: 34, head: -8, tF: 85, sF: -45, tB: 55, sB: -70, uF: 40, fF: 20, uB: -65, fB: -40, sword: 158, air: 7, sway: -3.5, rot: 22 };
  const a3 = { torso: 24, tF: 60, sF: -25, tB: 35, sB: -50, uF: 22, fF: 15, uB: -45, fB: -20, sword: 176, air: 5, sway: -2, rot: 8 };
  A.slash_air = { step: 2, loop: false, strike: 3, poses: track([[0, mix(up, a0, 0.6)], [3, a0, outQuad], [6, a1, (t) => t], [9, a2, (t) => t], [12, a3, outQuad], [16, mix(a3, down, 0.6)]], 2, 8) };
  // 회전 베기 24틱(단련으로 여는 4타): 칼을 등 뒤로 젖혔다가 몸을 돌려 앞을 가로로 베고, 그대로 한 바퀴 돌아 등 뒤까지 벤다.
  // 칼이 화면 쪽을 지날 때는 짧게(slen) 보인다. 각도는 360을 넘겨 계속 앞으로 돈다.
  const r0 = { torso: -6, head: 4, tF: 30, sF: 8, tB: -32, sB: -16, uF: -50, fF: -20, uB: 40, fB: 70, sword: 268, slen: 1, sway: 2, bob: 2 };
  const r1 = { torso: 4, tF: 32, sF: 8, tB: -32, sB: -18, uF: 15, fF: 45, uB: 10, fB: 40, sword: 360, slen: 0.25, sway: 0.5, bob: 1.5 };
  const r2 = { torso: 22, head: -6, tF: 38, sF: 10, tB: -36, sB: -26, uF: 90, fF: 92, uB: -40, fB: -20, sword: 452, slen: 1, sway: -3, bob: 1 };
  const r3 = { torso: 4, tF: 32, sF: 8, tB: -32, sB: -18, uF: 20, fF: 50, uB: -10, fB: 20, sword: 540, slen: 0.25, sway: -1, bob: 1.5 };
  const r4 = { torso: -10, head: 6, tF: 28, sF: 8, tB: -30, sB: -16, uF: -75, fF: -55, uB: 30, fB: 55, sword: 630, slen: 1, sway: 2.5, bob: 1.5 };
  A.slash_spin = { step: 2, loop: false, strike: 3, poses: track([[0, mix(p2, r0, 0.5)], [4, r0, outQuad], [8, r1, (t) => t], [11, r2, (t) => t], [14, r3, (t) => t], [18, r4, outQuad], [24, { ...idle, sway: 0, sword: 775 }]], 2, 12) };
  // 활 당기기(졸개 궁수, 4칸): 앞팔을 곧게 뻗고 뒷손으로 시위를 턱까지 끈다. sword = 활 각도(0 = 위로 선 활).
  const b0 = { torso: 2, tF: 22, sF: 6, tB: -24, sB: -10, uF: 80, fF: 86, uB: 55, fB: 82, sword: 6, sway: 0.5 };
  const b1 = { torso: -4, head: 3, tF: 24, sF: 6, tB: -26, sB: -12, uF: 88, fF: 90, uB: -95, fB: 78, sword: 0, sway: 1 };
  A.aim = { step: 11, loop: false, poses: [b0, mix(b0, b1, 0.45), mix(b0, b1, 0.85), { ...b1, bob: 0.6 }] };
  // 쏨(4칸): 시위를 놓고 뒷손이 뒤로 튄다
  const b2 = { ...b1, torso: 4, uB: -125, fB: -95, sway: -1.5 };
  A.shoot = { step: 4, loop: false, poses: [b2, mix(b2, b1, 0.3), mix(b2, idle, 0.5), mix(b2, idle, 0.85)] };
  // 기술 준비: 칼을 머리 위로 들고 떨림(4칸)
  const w0 = { torso: -6, head: 4, tF: 16, sF: 4, tB: -18, sB: -8, uF: 172, fF: 178, uB: 150, fB: 175, sword: 0, sway: 1 };
  A.windup = { step: 5, loop: true, poses: [w0, { ...w0, torso: -7, uF: 174, fF: 179, sword: 2, bob: 0.6, sway: 1.6 }, { ...w0, torso: -7.5, uF: 175, sword: 3, bob: 1, sway: 1.2 }, { ...w0, torso: -6.5, uF: 173, sword: 1, bob: 0.4, sway: 0.7 }] };
  // 기술: 내려 뻗음(3칸)
  const c1 = { torso: 22, tF: 38, sF: 10, tB: -34, sB: -24, uF: 88, fF: 88, uB: 70, fB: 80, sword: 92, sway: -3 };
  A.cast = { step: 3, loop: false, poses: [mix(w0, c1, 0.55), c1, mix(c1, { ...idle, sway: -1 }, 0.25)] };
  // 맞음: 뒤로 젖혀졌다 돌아옴(3칸)
  const h1 = { torso: -18, head: -15, tF: 6, sF: 0, tB: -10, sB: -4, uF: -25, fF: 15, uB: -40, fB: -20, sword: 125, sway: 3 };
  A.hurt = { step: 4, loop: false, poses: [h1, mix(h1, idle, 0.4), mix(h1, idle, 0.75)] };
  // 기절: 고개 숙이고 휘청(6칸)
  const s0 = { torso: 26, head: 30, tF: 32, sF: -12, tB: 22, sB: -24, uF: 6, fF: 8, uB: 2, fB: 4, sword: 172 };
  A.stun = { step: 8, loop: true, poses: [] };
  for (let k = 0; k < 6; k++) {
    const ph = k / 6 * Math.PI * 2;
    A.stun.poses.push({ ...s0, torso: 26 + Math.sin(ph) * 3, head: 30 + Math.sin(ph + 0.8) * 5, bob: (1 - Math.cos(ph)) * 0.6, sword: 172 + Math.sin(ph) * 2, sway: Math.sin(ph) * 1.2 });
  }
  // 쓰러짐: 무너지듯 넘어감(4칸)
  const d1 = { torso: 0, head: -10, tF: 8, sF: 2, tB: -6, sB: -2, uF: 40, fF: 60, uB: -60, fB: -40, sword: 110, rot: -90, sway: 2 };
  A.dead = { step: 4, loop: false, poses: [mix(h1, d1, 0.3), mix(h1, d1, 0.6), mix(h1, d1, 0.88), d1] };
  return A;
})();

export const ANIMS = Object.fromEntries(Object.entries(SPEC).map(([k, v]) => [k, v.poses]));

export const ORDER = ['idle', 'walk', 'jump', 'roll', 'slash', 'windup', 'cast', 'hurt', 'stun', 'dead', 'slash_side', 'slash_thrust', 'slash_air', 'slash_spin', 'aim', 'shoot'];

/** 칸 순서대로 [{anim, i, pose}] */
export function frames() {
  /** @type {{anim:string,i:number,pose:Pose}[]} */
  const out = [];
  for (const a of ORDER) ANIMS[a].forEach((pose, i) => out.push({ anim: a, i, pose }));
  return out;
}
