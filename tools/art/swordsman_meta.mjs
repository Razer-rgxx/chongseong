// 검객 프레임 정보 → assets/swordsman/frames.json: 동작마다 시작 칸·개수, 프레임마다 손(검 쥐는 점)·검 각도.
// node tools/art/swordsman_meta.mjs <저장소 뿌리>
import { writeFileSync, mkdirSync } from 'node:fs';
import { CELL, FOOT, ANIMS, SPEC, ORDER, solve, frames } from './swordsman_pose.js';

const root = process.argv[2] || '.';
// cols: 그림판 한 줄 칸 수(slice_swordsman.py의 COLS와 같게)
const out = { cell: CELL, cols: 11, foot: [FOOT.x, FOOT.y], anims: {}, frames: [] };
let at = 0;
for (const a of ORDER) {
  out.anims[a] = { start: at, count: ANIMS[a].length, step: SPEC[a].step, loop: SPEC[a].loop };
  if (SPEC[a].strike !== undefined) out.anims[a].strike = SPEC[a].strike;
  at += ANIMS[a].length;
}
for (const f of frames()) {
  const { J, sword } = solve(f.pose);
  const fr = { anim: f.anim, i: f.i, hand: [Math.round(J.handF.x * 10) / 10, Math.round(J.handF.y * 10) / 10], sword: Math.round(sword * 10) / 10 };
  // 뒷손(쌍검의 왼손 칼·궁수의 시위 손): 자리와, 아래팔에 직각으로 앞을 보는 칼 각도
  const v = { x: J.handB.x - J.elbowB.x, y: J.handB.y - J.elbowB.y };
  fr.hand_b = [Math.round(J.handB.x * 10) / 10, Math.round(J.handB.y * 10) / 10];
  fr.sword_b = Math.round((Math.atan2(v.x, -v.y) * 180 / Math.PI - 90) * 10) / 10;
  // slen: 칼이 보이는 길이(가로베기에서 칼이 안쪽을 볼 때 짧게)
  if (f.pose.slen !== undefined && Math.abs(f.pose.slen - 1) > 0.01) fr.slen = Math.round(f.pose.slen * 100) / 100;
  out.frames.push(fr);
}
mkdirSync(`${root}/assets/swordsman`, { recursive: true });
writeFileSync(`${root}/assets/swordsman/frames.json`, JSON.stringify(out, null, 1) + '\n');
console.log('frames', out.frames.length);
