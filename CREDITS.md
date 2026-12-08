# 쓴 것들

- 글꼴 `assets/fonts/Galmuri11-ko.ttf`: 갈무리11(Galmuri, 이민서 quiple), SIL Open Font License 1.1 — `assets/fonts/OFL.md`. 한글 2350자·영숫자만 남긴 부분 글꼴. 없는 글자는 기기 글꼴로 넘어간다.
- 그림 `assets/sword_parts/`(날 10, 홈 5, 날밑 8, 장식 7, 손잡이 6): 직접 만듦(pixelcore 스킬로 구움). 만든 판: `tools/art/sword_kit.js` + `tools/art/px_sprite.js`(pixelcore 프로젝트의 main.js 자리), 자르기: `tools/art/slice_kit.py`.
- 그림 `assets/swordsman/`(검객 몸·동작 27프레임 × 나/적, frames.json = 손 자리·검 각도): 직접 만듦(pixelcore). 만든 판: `tools/art/swordsman.js` + `swordsman_pose.js`, 정보: `swordsman_meta.mjs`, 자르기: `slice_swordsman.py`.
- 그림 `assets/arena/`(뒤 벽 far, 싸움 면 near, 좌우가 이어짐): 직접 만듦(pixelcore). 만든 판: `tools/art/arena_bg.js`, 이어 붙이기: `slice_arena.py`.
- 그림 `assets/stage/`(졸개 mobs: 검 그림자 졸개·떠도는 검, kit: 발판·구덩이 가장자리·문 창살·동전·상점 그림): 직접 만듦(pixelcore). 만든 판: `tools/art/stage_kit.js`, 자르기: `slice_stage.py`.
- 그림 `assets/fx/`(이펙트 기본 효과 114개 → 색을 바꿔 이펙트 500개, 이름·색은 `catalog.json`): pixelfx(patch-gg/pixelfx), MIT — Copyright (c) 2026 Patch, Copyright (c) 2026 Hugo Duprez, `assets/fx/LICENSE-pixelfx.txt`. 굽기: `tools/art/fx_bake.mjs`(pixelfx 저장소 밖에서 `node --permission`으로), 묶기·한국어 이름·색 줄: `tools/art/fx_pack.py`.
