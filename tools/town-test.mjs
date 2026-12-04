// 小豬鎮前端測試（程式碼在 playground/town，測試要的 supabase／tools／hub 在本 repo）
// 用法：node tools/town-test.mjs　（可用 TOWN_DIR 指定要測的 town 資料夾）
// 做法：暫存資料夾放「town 的複本」＋本 repo 其他資料夾的連結，再跑複本裡的 test.js。
import fs from "fs";import os from "os";import path from "path";import {spawnSync} from "child_process";import {fileURLToPath} from "url";
const here=fileURLToPath(new URL("../",import.meta.url)),pg=path.join(here,"../playground/town");
const src=process.env.TOWN_DIR||(fs.existsSync(pg+"/test.js")?pg:path.join(here,"town"));
const tmp=fs.mkdtempSync(path.join(os.tmpdir(),"town-test-"));
let code=1;
try{
  fs.cpSync(src,path.join(tmp,"town"),{recursive:true});
  for(const f of fs.readdirSync(here)){if(f=="town"||f==".git"||f=="node_modules")continue;try{fs.symlinkSync(path.join(here,f),path.join(tmp,f))}catch(e){}}
  console.log("測試對象："+src);
  code=spawnSync("node",[path.join(tmp,"town/test.js")],{stdio:"inherit"}).status??1;
}finally{fs.rmSync(tmp,{recursive:true,force:true})}
process.exit(code);
