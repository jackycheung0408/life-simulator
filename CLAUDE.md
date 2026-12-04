# 小豬鎮與入口導覽頁（life-simulator）

純靜態網站，推到 main 就由 GitHub Pages 部署：https://jackycheung0408.github.io/life-simulator/（根目錄是三個遊戲的入口導覽頁 `index.html`／`hub/index.html`，小豬鎮在 `town/`，`football/` 只剩轉址頁）

> 這個遊戲和另外兩個已拆成各自的 GitHub repo（2026-11 拆分；原本同在 `jackycheung0408/life-simulator`）：
> - 小豬鎮（含入口導覽頁）：`jackycheung0408/life-simulator`，網址 `https://jackycheung0408.github.io/playground/town/`（網址不變，玩家從主畫面開 web app）
> - 足球員模擬器：`jackycheung0408/football-life`，網址 `https://jackycheung0408.github.io/football-life/`
> - 人生模擬器：`jackycheung0408/life-sim`，網址 `https://jackycheung0408.github.io/life-sim/`
> 三個遊戲共用同一個 Supabase 專案 `gerqdagicybtyilihvvm`（各 repo 的 `supabase/` 只放自己那一份 SQL，見 `docs/supabase-shared.md`）和同一個網站網域（`jackycheung0408.github.io`，所以瀏覽器的 localStorage 存檔跨 repo 仍共用；各遊戲的鍵都有前綴 `life-`／`fb-`／`town-`，不要改名）。

## ⚠️ 2026-12-04 搬家：小豬鎮程式碼現在在 playground repo
- **小豬鎮前端（`town.js`、`index.html`、`version.json` 等）的正本在 `jackycheung0408/playground` 的 `town/`，本機 `~/Documents/sim-games/playground/town/`，網址 `https://jackycheung0408.github.io/playground/town/`。改這裡，不要改本 repo 的 `town/`**（本 repo 的 `town/index.html`、`sw.js` 已改成轉址，其他舊檔只是殘留，不會被載入）。
- 本 repo 仍放：`tools/`、`supabase/`、`docs/`、這份 CLAUDE.md、`/ship-town`。工具已接好 playground：`node tools/town-bump.mjs`（改 `../playground/town`）、`node tools/town-test.mjs`（複製 playground 的 town 到暫存資料夾，連結本 repo 的 supabase／tools／hub 後跑 `test.js`）。可用環境變數 `TOWN_DIR` 指定別的資料夾。
- 推送：程式碼在 playground repo 內 commit／`git pull --rebase`／push（push 一推就部署）；文件、SQL、工具在本 repo 另外推。兩邊是不同的 repo，commit 不要混。
- **畫面測試已接好（2026-12-04）**：`tools/visual/*.mjs` 自動讀 `../playground/town`（`--head` 也是用 playground repo 的 git HEAD）；已跑 `--only in-townhall --size 390x844` 通過。v437～v439 後完整基準尚未重跑，第一次完整跑出差異要先確認是預期的版面變動再 `--update`。
- **還沒接好（用到再修，路徑要改成 `../playground/town`）：** `tools/stress/stress.mjs`、`tools/town-rules-doc.mjs`、`tools/music-preview.html`。
- 下面舊文中的 `town/` 路徑，一律讀成 `playground/town/`。

## 規則
- 全遊戲（含入口導覽頁）維持像素風：Cubic 11（11／16.5／22px）、不用圓角（`clip-path` 4px 階梯）、不用模糊陰影與漸層，詳見「像素風規則」
- 改了 `town/` 的 js／css 後一律跑 `node tools/town-bump.mjs`（連 `version.json` 一起，見「自動更新」）
- 改 CSS 後確認大括號有配對（曾因多一個 `.ctrl{` 讓後面所有樣式失效）
- 互動一律用按鈕，不要用超連結
- 要擬真，不要偏袒玩家
- 回覆用繁體中文，簡短
- **套用正式站 SQL 與跑回滾實測一律用 `tools/sql/sql.py`（見「SQL 套用工具」），Claude 不再開瀏覽器 SQL Editor（省額度）**
- 需要使用者核准的步驟（套用正式站 SQL、對正式站資料庫寫入、建立或刪除 repo、推送別的 repo）一律用 AskUserQuestion 給按鈕（「可以，執行」「先不要」），不要要他打字；按鈕要由使用者本人點
- 改了檔案分工、部署流程或規則，就順手更新這份 CLAUDE.md（使用者不想手動維護）
- Supabase 專案 gerqdagicybtyilihvvm（三個遊戲共用）；SQL 放在 `supabase/`
- **新功能、改 SQL、改經濟數值、改 10 個檔案以上：先讀對應的 `docs/` 主題檔，列計畫給使用者批准，批准後才動手**（改字、調小數值、修明顯 bug 不用）
- 每個任務要有驗收方式：改邏輯跑 `node tools/town-test.mjs`；改版面跑 `tools/visual`；改 SQL 先 `sql.py check`，要有回滾實測。沒有驗收方式就先補，再開工
- 改版收尾用 `/ship-town`（bump 版號、加更新通知、跑測試、`git pull --rebase`、推送）

## 開發流程細節（開工前讀 `docs/dev-workflow.md`）
- 自動更新（`version.json`、`town-bump.mjs`、`sw.js` 快取名）：改 `town/` 的 js／css 後一律跑 `node tools/town-bump.mjs`，不要手改 `?v=`
- SQL 套用工具（`tools/sql/sql.py`、manifest、核准規則）：套用正式站 SQL 一律用它，要 AskUserQuestion 核准
- 自動畫面測試（`tools/visual`）：改版面後必跑 `cd tools/visual && npm run visual`

## 更新通知（每次改版必做）
- **每次改版（玩家看得到的改動）都要在 `town/town.js` 的 `UPDATES` 最前面加一則**：`{id, date, title, items:[1～3 條]}`，id 不可重複，繁體中文。**要簡述（使用者有 ADHD，要一眼讀完）：標題 ≤ 10 字、每條 ≤ 18 字，只講玩家看得到、能用的差別；不寫原因、技術名詞、數值細節、更新後怎麼做；相近的改動合成一則**（11/17 起；舊條目 3～6 條不動）。`node tools/town-test.mjs` 會檢查。
- 玩家上線時彈「小鎮更新了」：已看過的 id 存在瀏覽器 localStorage（`town_ups_<角色id>`），沒有紀錄的舊玩家只彈最新一則，之後最多一次彈 3 則；選單「更新紀錄」可看全部。不需要 SQL。

## 測試與部署（重要）
- 前端路線測試：`node tools/town-test.mjs`（所有房子數量下每個設施走得到）。
- 改了 `town.js` 或 `icons.js`：跑 `node tools/town-bump.mjs`（`?v=` 加 1 並同步 `version.json`，icons 有改加 `--icons`）。
- 推上去前先 `git pull --rebase`（可能有別的 session 也在改這個資料夾）。pre-push（`.githooks/pre-push`，`git config core.hooksPath .githooks` 啟用）會跑 `node tools/town-test.mjs`。
- SQL 不會自動套用：到 Supabase SQL Editor，抓 `raw.githubusercontent.com/jackycheung0408/life-simulator/<commit>/supabase/town.sql`，用 `monaco.editor.getModels()[0].setValue(...)` 貼上，按 ⌘↵，確認「Potential issue」對話框後執行。
- 資料庫實測：在同一段 SQL 後面接一個 `do $$ ... $$` 區塊（建測試鎮、呼叫 `town_act`、把結果寫進 `zz_town_test`、最後 `delete from town_towns`），看完結果就 `drop table zz_town_test`。plpgsql 變數不要和欄位／參數同名。
- **改 SQL 要特別小心**：一個語法錯就讓正式站所有人動不了（出過一次）。有 `= any(...)` 這類寫法先用小函式包起來測。
- 畫面測試：`tools/town-mock.js` 是假資料庫。複製 `town/` 到暫存資料夾，在 `index.html` 內嵌腳本的 `add("icons.js?v=…")` 前面加 `add("mock.js?v=N")`（首頁腳本是動態載入的，見「首頁與登入畫面」），用 `python3 -m http.server` 開，網址 `?t=MOCK01`。不要在正式站建帳號或填密碼。**2026-11-17 補充：首頁內嵌腳本會先用真的 `fetch` 預取 `town_state`，所以 mock 要放在複本 `index.html` 的 `<head>` 最前面當阻塞腳本（`<script src="mock.js?v=N"></script>`），只放在 `add("icons.js")` 前面會來不及接手、顯示「找不到這個小鎮」；進去後選角色、邀請碼填 `ABC123`。**

## 省 token 建議
一個大功能一個對話；先讀這份檔再動手；改字／調數值可用較小的模型；少截圖，優先用 `node tools/town-test.mjs` 與 SQL 實測。

## 改檔習慣
- 中文 Python heredoc 容易出現編碼錯誤：先寫成 .py 檔，再用 `exec(compile(open(f,encoding="utf-8").read(),"p","exec"))` 執行
- 小改動不用開瀏覽器驗證；邏輯改動才在推上去之後檢查線上版

## 其他主題（細節搬到 `docs/`，開工前依主題讀；原文未改）
- 更新機制、SQL 工具、畫面測試 → docs/dev-workflow.md
- 小豬鎮後端／登入鎖定／留存／資安、加設施清單、路線圖、備份壓測 → docs/town-core.md
- 地圖排版、自由走動、路徑、路邊物件、點擊即互動、擴地圖與設施搬遷 → docs/map-walk.md
- 首頁、登入、密碼、鎖定、備份、帳號救援 → docs/home-login.md
- 版面、PC 版、底部列、像素風、音樂音效、按鈕效果表與分類 → docs/ui-layout.md
- 設施室內、進館、公共建設、房子家具、購買設施、莊園 → docs/facilities.md
- NPC、事件池、商品目錄、場館升級 → docs/npc-shops.md
- 監獄、砍人、前科、越獄 → docs/jail.md
- 鎮長管理權與市政廳投票 → docs/mayor-civic.md
- 好感、PK、惡趣味、人設、隨機事件、能力屬性、睡眠、揪團 → docs/social.md
- 貨幣、股市、金錢平衡、稅與基金、宏觀調控、莊園出口、全站平衡批 → docs/economy.md
- 賭場、街機 → docs/casino.md
- 交通、駕照、罰單、事故保險 → docs/traffic.md
- 等級、職階、個性、背包、成就、賽季、主線、新手引導 → docs/progression.md
- 三遊戲共用 Supabase → docs/supabase-shared.md；state 瘦身設計 → docs/town-state-slimming.md
- 商業化計畫（訂閱、免費版範圍、成功標準、不做清單）→ docs/monetization.md
