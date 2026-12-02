---
description: 小豬鎮改版收尾：bump 版號、加更新通知、跑測試、同步、推送
---

小豬鎮改版收尾，依序做，每步簡短回報（繁體中文）：

1. `git status` 與 `git diff --stat`，確認這次改了什麼。
2. 若改了 `town/` 的 js／css：跑 `node tools/town-bump.mjs`（改了 `icons.js` 加 `--icons`；改了 `sw.js` 要把快取名 `C` 加版號）。不要手改 `?v=`。
3. 若玩家看得到改動：在 `town/town.js` 的 `UPDATES` 最前面加一則（id 不重複、標題 ≤ 10 字、每條 ≤ 18 字、1～3 條、只講玩家看得到的差別）。
4. 跑 `node town/test.js`，失敗就停下回報，不要硬推。
5. 若改了版面：只用 `cd tools/visual && npm run visual -- --only 情境 --size 尺寸` 重跑相關項；收尾才跑一次完整。
6. 若有新增或改名 `supabase/*.sql`：確認 `tools/sql/manifest.json` 已同步。SQL 不在這裡套用，需使用者核准。
7. commit（繁體中文訊息，列出版號）。
8. `git pull --rebase`，再 `git push`。如果在非 main 分支，先問要不要推。
9. 最後一行回報：版號、測試結果、推送結果。

$ARGUMENTS
