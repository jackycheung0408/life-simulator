> 自動更新（version.json）、SQL 套用工具、自動畫面測試：改 `town/` 前端、寫 SQL、改版面前讀（從 CLAUDE.md 整段搬出，原文未改）

> **2026-12-04 搬家**：小豬鎮前端正本在 playground repo 的 `town/`；`town-bump.mjs`、`town-test.mjs` 已改讀那裡，其他工具見 CLAUDE.md「搬家」段落的未接好清單。

## 自動更新（小豬鎮；玩家多半從主畫面開 web app，沒辦法重新整理）
- **改了 `town/` 的 js／css 後，不要手動改 `?v=`，一律跑 `node tools/town-bump.mjs`**：它把 `town/index.html` 裡 `town.js?v=N` 加 1，並把 `town/version.json` 寫成 `{"v":N}`（`--icons` 同時加 `icons.js` 的 `?v=`）。`node tools/town-test.mjs` 會檢查 `version.json` 與 `?v` 一致。
- 前端（`town.js` 的 `MYV`／`checkVer`／`updShow`）：啟動、回到前景、每 5 分鐘 `fetch("version.json?t=…",{cache:"no-store"})`，比自己載入的 `town.js?v=` 新就在畫面上方顯示「小鎮有新版本［更新］［✕］」（`#upd`）；**按了才 `location.reload()`**，走路或開 modal 時延後顯示，不會強制重整。
- `town/sw.js`：`version.json` 不快取、首頁（navigate／index.html）用 `cache:"no-store"` 問伺服器；改了 `sw.js` 要把快取名 `C` 加版號。
- `tools/town-mock.js` 的 `fetch` 只攔 `/rpc/`，其他網址（如 `version.json`）照常載入；測更新提示時把暫存資料夾的 `version.json` 改大。

## SQL 套用工具（`tools/sql/`，2026-11-18；使用者自己在終端機執行，不花 Claude 額度）
- **規則**：套用正式站 SQL、跑回滾實測、查正式站狀態，一律用 `python3 tools/sql/sql.py`。Claude 只負責寫檔、跑 `check`／離線測試，然後在回報裡列出「要貼給使用者在終端機執行的一行指令」（例：`python3 tools/sql/sql.py apply town_xxx.sql --test town_xxx_test.sql --prod`），使用者核准後自己執行並把 REPORT 貼回；Claude 沒有也不可要金鑰。瀏覽器 SQL Editor 只作備案（使用者沒設定金鑰時）。AskUserQuestion 核准規則不變。
- **2026-11-23 起：使用者在對話按 AskUserQuestion 核准按鈕後，Claude 用終端機分頁（`run_in_terminal`）執行 `python3 tools/sql/sql.py apply <檔…> --prod --yes`，`--yes` 只略過 APPLY 輸入；含 drop／delete／update 的檔仍要使用者手動輸入 DESTRUCTIVE；沒有核准按鈕就不加 `--yes`。** Claude 的 shell 沒有 `SUPABASE_ACCESS_TOKEN`，一律開終端機分頁（使用者環境）跑，再用 `read_terminal` 看結果。
- 指令：`plan`（標準順序與每檔做什麼）、`check <檔>`（離線靜態檢查：檔頭註解、`$$` 成對、if…case 括號、變數 x／y／k、grant 簽名、manifest）、`apply <檔…> [--test <實測檔>] [--prod]`（預設 dry-run；`--prod` 要在終端機輸入 `APPLY`，含 drop／delete／update 再輸入 `DESTRUCTIVE`；不接受管線；拒絕不在 manifest 或已被取代的檔；結果寫 `tools/sql/logs/`，REPORT 含 ❌／失敗／FAIL 則 exit 1）、`query "select…"`（唯讀）、`drift`（用 `pg_get_functiondef` 比對正式站與 repo 最終版本，列不一致與 overload，例如 4 與 6 參數 `town_device`）、`setup`（一次性設定金鑰）。
- `tools/sql/manifest.json` 是標準套用順序（後面蓋前面）；`kind` = base／patch／once／test，`needs` 前置，`superseded`（整檔作廢）或 `superseded_funcs`＋`superseded_by`（只有某些函式被取代：`town_authfix.sql` 的 `town_device` 被 `town_account.sql` 取代，所以 authfix 必須和 account 一起套用且 account 排後面）。**新增或改名 `supabase/*.sql` 要同步 manifest**（`node tools/town-test.mjs` 會擋）；離線測試 `python3 tools/sql/test_sql.py`（假 API 伺服器，不連正式站）。
- 後端：`SUPABASE_ACCESS_TOKEN`（Management API `POST /v1/projects/<ref>/database/query`）；備案 `DATABASE_URL`＋自行 `pip install pg8000`（未實測）。API 的 SQL 錯誤本文格式官方沒寫，工具以 `{"message":…}` 或純文字解析，第一次真的跑時若 REPORT 沒印出要回報。

## 自動畫面測試（`tools/visual/`，2026-11-17）
- **改版面（town.js／index.html 的 CSS、面板、HUD）後必跑**：`cd tools/visual && npm run visual`（首次要 `npm install && npx playwright install chromium`，約 10MB＋150MB，只裝在該資料夾；`node_modules`／`out` 已 gitignore）。pre-push 仍只跑 `node tools/town-test.mjs`（畫面測試較慢，不強制）。
- 做法：把 `town/` 複本＋`tools/town-mock.js` 注入 `<head>` 最前面，6 種尺寸（390x844、375x667、430x932、768x1024、1366x768、1920x1080）× 13 種畫面（街上、設施門口、咖啡廳裡、家裡、朋友家門口、朋友面板、打工動畫、動態／選單／更新紀錄／21 點彈窗、睡覺、入獄；情境改 mock 的 sessionStorage 後重載）。
- 檢查：橫向溢出、按鈕出視窗、手機按鈕 ≥44px、導覽列五顆等寬、訊息不壓 HUD、舞台占比、底部空白、字型 Cubic 11、字級 11／16.5／22、圓角、模糊陰影、漸層、`…` 截字、console／pageerror，並用 pixelmatch 對 `tools/visual/baseline/`（差異 >1.5% 才報）。截圖在 `out/<日期>/`。
- 旗標：`--update` 更新基準（版面改好、確認截圖沒問題後才更新並 commit）、`--only 情境`、`--size 390x844`、`--head`（用 git HEAD 的 town/ 而非工作目錄）。2026-11-23 清理後 192 情境失敗 83→0（含基準圖已更新）：被截字改短標籤（常用列 >5 字用 11px `b.sm`、說明列 ≤ 約 25 字，聊天／應徵（未達標）／看今日片只留名稱）、`#acts .ai` 16.5px；截字檢查現在列出元素與寬度。**之後每輪只用 `--only 情境 --size 尺寸` 重跑失敗項，收尾才跑一次完整。** 已知限制：沒模擬 iOS safe-area（桌面 Chromium 的 `env()` 為 0）；21 點情境找不到按鈕時略過。

