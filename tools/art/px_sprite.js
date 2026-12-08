// @ts-check
// pixelcore 그림판에서 같이 쓰는 작은 그림 도구: 칸마다 색·면 방향(normal)·빛남을 적고, 한 번에 굽는다.
// 밝고 어두움은 그리지 않는다(엔진의 해가 계산한다). 바깥 한 칸은 먹선(빛을 받지 않는 색).
import { Z } from './engine/pixelcore.js';

export class Sprite {
  constructor() { /** @type {Map<string, {c:number,nx:number,ny:number,e:number,unlit:boolean}>} */ this.px = new Map(); }
  /** @param {number} x @param {number} y @param {number} c @param {number} [nx] @param {number} [ny] @param {number} [e] */
  set(x, y, c, nx = 0, ny = 0, e = 0) { this.px.set(`${Math.round(x)},${Math.round(y)}`, { c, nx, ny, e, unlit: false }); }
  /** 빛을 받지 않는 칸(표시색: 빛남·구멍). 굽은 뒤에도 색이 그대로 남는다. */
  mark(/** @type {number} */ x, /** @type {number} */ y, /** @type {number} */ c) { this.px.set(`${Math.round(x)},${Math.round(y)}`, { c, nx: 0, ny: 0, e: 0, unlit: true }); }
  has(/** @type {number} */ x, /** @type {number} */ y) { return this.px.has(`${Math.round(x)},${Math.round(y)}`); }
  del(/** @type {number} */ x, /** @type {number} */ y) { this.px.delete(`${Math.round(x)},${Math.round(y)}`); }
  /** 둥근 덩어리: 가장자리일수록 바깥을 본다 */
  blob(/** @type {number} */ cx, /** @type {number} */ cy, /** @type {number} */ rx, /** @type {number} */ ry, /** @type {number} */ c, k = 0.85) {
    for (let y = Math.floor(cy - ry); y <= Math.ceil(cy + ry); y++) for (let x = Math.floor(cx - rx); x <= Math.ceil(cx + rx); x++) {
      const dx = (x - cx) / rx, dy = (y - cy) / ry, d = dx * dx + dy * dy;
      if (d <= 1) this.set(x, y, c, dx * k, dy * k);
    }
  }
  /** 두께 있는 선(둥근 단면): a→b, 반지름 r */
  capsule(/** @type {number} */ ax, /** @type {number} */ ay, /** @type {number} */ bx, /** @type {number} */ by, /** @type {number} */ r, /** @type {number} */ c, k = 0.8) {
    const minx = Math.floor(Math.min(ax, bx) - r - 1), maxx = Math.ceil(Math.max(ax, bx) + r + 1);
    const miny = Math.floor(Math.min(ay, by) - r - 1), maxy = Math.ceil(Math.max(ay, by) + r + 1);
    const vx = bx - ax, vy = by - ay, vv = vx * vx + vy * vy || 1;
    for (let y = miny; y <= maxy; y++) for (let x = minx; x <= maxx; x++) {
      let t = ((x - ax) * vx + (y - ay) * vy) / vv; t = Math.max(0, Math.min(1, t));
      const px = ax + vx * t, py = ay + vy * t, dx = x - px, dy = y - py, d = Math.hypot(dx, dy);
      if (d <= r + 0.25) this.set(x, y, c, r > 0 ? (dx / (r + 0.5)) * k : 0, r > 0 ? (dy / (r + 0.5)) * k : 0);
    }
  }
  /** 다른 그림을 (ox, oy)만큼 옮겨 덮는다 */
  over(/** @type {Sprite} */ o, ox = 0, oy = 0) { for (const [k, p] of o.px) { const [x, y] = k.split(',').map(Number); this.px.set(`${x + ox},${y + oy}`, p); } }
  /** 좌우 뒤집은 새 그림 */
  flipped() { const s = new Sprite(); for (const [k, p] of this.px) { const [x, y] = k.split(',').map(Number); s.px.set(`${-x},${y}`, { ...p, nx: -p.nx }); } return s; }
  /** 굽기: 바깥 한 칸 먹선(4방향). ink 0이면 먹선 없음. */
  commit(/** @type {any} */ P, /** @type {number} */ ox, /** @type {number} */ oy, /** @type {number} */ ink, z = Z.ACTOR) {
    for (const [k, p] of this.px) {
      const [x, y] = k.split(',').map(Number);
      P.brush({ z, occ: 0, nx: p.nx, ny: p.ny, emis: p.e, mat: p.unlit ? { unlit: true } : null }).put(ox + x, oy + y, p.c);
    }
    if (!ink) return;
    const ring = new Set();
    for (const k of this.px.keys()) {
      const [x, y] = k.split(',').map(Number);
      for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) if (!this.has(x + dx, y + dy)) ring.add(`${x + dx},${y + dy}`);
    }
    for (const k of ring) {
      const [x, y] = k.split(',').map(Number);
      P.brush({ z: z + 0.002, occ: 0, nx: 0, ny: 0, emis: 0, mat: { unlit: true } }).put(ox + x, oy + y, ink);
    }
  }
}

/** 씨앗 있는 난수(같은 씨앗 → 같은 그림) */
export function rng(/** @type {number} */ seed) {
  let s = seed >>> 0 || 1;
  return () => { s ^= s << 13; s >>>= 0; s ^= s >>> 17; s ^= s << 5; s >>>= 0; return s / 4294967296; };
}
