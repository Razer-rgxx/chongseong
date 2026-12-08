// pixelfx(patch-gg/pixelfx, MIT) 효과를 스프라이트 시트로 굽는다. pixelfx 저장소는 따로 받아 둔다(이 저장소에 넣지 않음).
//   node --permission --allow-fs-read="<pixelfx>/*" --allow-fs-read="<이 폴더>/*" --allow-fs-write="<출력>/*" \
//        tools/art/fx_bake.mjs <pixelfx 뿌리> <출력 폴더> $(python3 tools/art/fx_pack.py --ids)
// 작업.json: [{ "key": "파일 이름", "id": "fire/torch", "palette": ["#..", ...] | null, "seed": 3 }]
import { join } from "node:path";
import { writeFileSync, mkdirSync, readFileSync } from "node:fs";
import { pathToFileURL } from "node:url";

const [root, out, ...rest] = process.argv.slice(2);
const lib = await import(pathToFileURL(join(root, "tools/lib/fxlib.mjs")).href);
let jobs;
if (rest.length === 1 && rest[0].endsWith(".json")) jobs = JSON.parse(readFileSync(rest[0], "utf8"));
else jobs = rest.map((id) => ({ key: id.replace("/", "__"), id }));
mkdirSync(out, { recursive: true });
const index = [];
for (const j of jobs) {
  try {
    const fx = await lib.loadEffect(j.id);
    const options = {};
    if (j.palette) options.palette = j.palette;
    // 용량: 초당 15칸, 한 효과 최대 36칸(긴 효과는 칸 수를 줄인다)
    const fps = Math.max(6, Math.min(j.fps ?? 15, Math.floor(36 / Math.max(0.1, fx.meta.duration))));
    const r = lib.renderFrames(fx, { bg: "none", fps, options, ...(j.seed !== undefined ? { seed: j.seed } : {}) });
    const s = lib.spriteSheet(fx, r, j.key);
    writeFileSync(join(out, j.key + ".png"), s.png);
    const m = fx.meta;
    index.push({ key: j.key, id: j.id, fps: r.fps, frames: r.n, w: r.w, h: r.h, cols: s.json.meta.pixelfx.columns,
      pivot: m.origin, loop: !!m.loop, duration: m.duration, name: m.name, tags: m.tags, desc: m.desc, bytes: s.png.length });
    process.stdout.write(".");
  } catch (e) {
    console.error(`\n${j.id}: ${e.message}`);
  }
}
writeFileSync(join(out, "_index.json"), JSON.stringify(index));
console.log(`\n${index.length}/${jobs.length} baked`);
