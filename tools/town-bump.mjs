// 小豬鎮改版：node tools/town-bump.mjs
// 把 town/index.html 裡 town.js 的 ?v=N 加 1，並把 town/version.json 寫成同一個 N（已開著的 web app 靠它知道有新版）。
// icons.js 有改要自己加 --icons（只加 icons.js 的 ?v=）。
import fs from "fs";import {fileURLToPath} from "url";
// 2026-12-04 起程式碼在 playground repo（../playground/town）；沒有就退回本 repo 的 town/；可用 TOWN_DIR 指定
import path from "path";const here=fileURLToPath(new URL("../",import.meta.url));
const pg=path.join(here,"../playground/town"),dir=(process.env.TOWN_DIR||(fs.existsSync(pg+"/index.html")?pg:path.join(here,"town")))+"/";
let h=fs.readFileSync(dir+"index.html","utf8");
const m=h.match(/town\.js\?v=(\d+)/);if(!m){console.error("找不到 town.js?v=");process.exit(1)}
const n=+m[1]+1;
h=h.replace(/town\.js\?v=\d+/,"town.js?v="+n);
if(process.argv.includes("--icons"))h=h.replace(/icons\.js\?v=(\d+)/,(a,b)=>"icons.js?v="+(+b+1));
if(process.argv.includes("--sfx"))h=h.replace(/sfx\.js\?v=(\d+)/,(a,b)=>"sfx.js?v="+(+b+1));
if(process.argv.includes("--ld"))h=h.replace(/ld\.js\?v=(\d+)/,(a,b)=>"ld.js?v="+(+b+1));
fs.writeFileSync(dir+"index.html",h);
fs.writeFileSync(dir+"version.json",JSON.stringify({v:n})+"\n");
console.log("town.js ?v="+n+"，version.json 已同步（"+dir+"）");
