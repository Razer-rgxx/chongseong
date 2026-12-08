// 검객 프레임 정보 → assets/swordsman/frames.json: 동작마다 시작 칸·개수, 프레임마다 손(검 쥐는 점)·검 각도.
// node tools/art/swordsman_meta.mjs <저장소 뿌리>
import { writeFileSync, mkdirSync } from 'node:fs';
import { CELL, FOOT, ANIMS, ORDER, solve, frames } from './swordsman_pose.js';

const root = process.argv[2] || '.';
const out = { cell: CELL, foot: [FOOT.x, FOOT.y], anims: {}, frames: [] };
let at = 0;
for (const a of ORDER) { out.anims[a] = { start: at, count: ANIMS[a].length }; at += ANIMS[a].length; }
for (const f of frames()) {
  const { J, sword } = solve(f.pose);
  out.frames.push({ anim: f.anim, i: f.i, hand: [Math.round(J.handF.x), Math.round(J.handF.y)], sword: Math.round(sword) });
}
mkdirSync(`${root}/assets/swordsman`, { recursive: true });
writeFileSync(`${root}/assets/swordsman/frames.json`, JSON.stringify(out, null, 1) + '\n');
console.log('frames', out.frames.length);
