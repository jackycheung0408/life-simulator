-- 小豬鎮：town_ledger 回滾實測。整段最後 rollback，結果在錯誤訊息 REPORT。要在 town_ledger.sql 之後。
-- 驗：改 money 記一筆（delta／bal／fn）、delta=0 不記、town_act 真實呼叫 fn 含 town_act、賭場下注暫時換錢不留垃圾、籌碼買賣會記、
--     view 只回自己的（鎮長也看不到別人）、sum 合計等於實際變化、觸發器壞掉也不讓 UPDATE 失敗、新建／刪除角色不記、清舊資料、view／sum 不改錢、100 次更新的延遲。
do $$
declare t text := 'ZZLDG'; a bigint; b bigint; c bigint; rep text := ''; n0 int; n1 int; x record; j json; j2 json; jb json; v_m bigint; v_sum bigint;
  v_t0 timestamptz; v_t1 timestamptz; v_ms_on numeric; v_ms_off numeric; i int; v_bal0 bigint; v_inc bigint; v_exp bigint; v_cat bigint;
begin
  insert into public.town_towns(id,name,invite) values (t,'測試鎮','ZZLDG1') on conflict do nothing;
  n0 := (select count(*) from public.town_ledger);
  insert into public.town_residents(town_id,name,money,slot,x,y,place,pin_hash,items) values (t,'甲',100000,0,10,10,'casino',extensions.crypt('x', extensions.gen_salt('bf', 4)),'{"fi":"casino"}'::jsonb) returning id into a;
  insert into public.town_residents(town_id,name,money,slot,x,y,place,mayor,pin_hash,items) values (t,'乙',5000,1,10,10,'street',true,extensions.crypt('x', extensions.gen_salt('bf', 4)),'{}'::jsonb) returning id into b;
  insert into public.town_residents(town_id,name,money,slot,x,y,place,pin_hash,items) values (t,'丙',20000,2,10,10,'cafe',extensions.crypt('x', extensions.gen_salt('bf', 4)),'{"fi":"cafe"}'::jsonb) returning id into c;
  rep := rep || '新建 3 角色後帳本新增=' || ((select count(*) from public.town_ledger) - n0) || '（應 0）' || E'\n';

  -- 1) 直接改 money：記一筆
  update public.town_residents set money = money + 50 where id = a;
  select * into x from public.town_ledger where rid = a order by id desc limit 1;
  rep := rep || '改 money +50：delta=' || x.delta || ' bal=' || x.bal || ' fn=' || coalesce(x.fn, 'null') || ' tid=' || x.tid || '（應 50／100050／(sql)／' || t || '）' || case when x.delta = 50 and x.bal = 100050 and x.tid = t then ' OK' else ' BAD' end || E'\n';
  -- 2) delta=0 不記
  n1 := (select count(*) from public.town_ledger where rid = a);
  update public.town_residents set money = money where id = a;
  update public.town_residents set name = '甲' where id = a;
  rep := rep || 'money 不變／改別欄：新增=' || ((select count(*) from public.town_ledger where rid = a) - n1) || '（應 0）' || E'\n';
  -- 3) 真實 town_act
  update public.town_residents set energy=20, fun=60, hunger=90, hygiene=90, bladder=90, seen_at=now(), updated_at=now() where id = c;
  n1 := (select count(*) from public.town_ledger where rid = c);
  perform public.town_act(c,'x','coffee');
  select * into x from public.town_ledger where rid = c order by id desc limit 1;
  rep := rep || 'town_act coffee：新增=' || ((select count(*) from public.town_ledger where rid = c) - n1) || ' delta=' || coalesce(x.delta::text, 'null') || ' fn=' || coalesce(x.fn, 'null') || ' cat=' || public.town_ledger_cat(x.fn) || case when x.fn like '%town_act%' and x.delta < 0 then ' OK' else ' BAD' end || E'\n';
  -- 4) 賭場：買籌碼會記
  n1 := (select count(*) from public.town_ledger where rid = a);
  perform public.town_casino_state(a,'x','buy',5000);
  select * into x from public.town_ledger where rid = a order by id desc limit 1;
  rep := rep || '買籌碼 5000：新增=' || ((select count(*) from public.town_ledger where rid = a) - n1) || ' delta=' || x.delta || ' fn=' || x.fn || ' cat=' || public.town_ledger_cat(x.fn) || case when x.delta = -5000 and x.fn = 'town_casino_state' then ' OK' else ' BAD' end || E'\n';
  -- 5) 賭場下注：暫時換錢不留垃圾，現金不變
  select money into v_m from public.town_residents where id = a;
  n1 := (select count(*) from public.town_ledger where rid = a);
  perform public.town_casino(a,'x','slots',100,null);
  rep := rep || '老虎機下注：帳本新增=' || ((select count(*) from public.town_ledger where rid = a) - n1) || '（應 0） 現金前後=' || v_m || '→' || (select money from public.town_residents where id = a) || case when (select count(*) from public.town_ledger where rid = a) = n1 and v_m = (select money from public.town_residents where id = a) then ' OK' else ' BAD' end || E'\n';
  -- 6) 賭場：換回現金會記（扣 0.5% 手續費進位：1000 → +995）
  n1 := (select count(*) from public.town_ledger where rid = a);
  perform public.town_casino_state(a,'x','sell',1000);
  select * into x from public.town_ledger where rid = a order by id desc limit 1;
  rep := rep || '籌碼換回 1000：新增=' || ((select count(*) from public.town_ledger where rid = a) - n1) || ' delta=' || x.delta || ' fn=' || x.fn || case when x.delta = 995 and x.fn = 'town_casino_state' then ' OK' else ' BAD' end || E'\n';
  -- 7) view 只回自己的；鎮長（乙）也看不到別人
  update public.town_residents set money = money - 7 where id = b;
  j := public.town_ledger(a,'x','view');
  jb := public.town_ledger(b,'x','view');
  rep := rep || 'view 甲=' || json_array_length(j->'rows') || ' 筆 乙(鎮長)=' || json_array_length(jb->'rows') || ' 筆；乙看到甲的=' ||
    (select count(*) from json_array_elements(jb->'rows') e where (e->>'id')::bigint in (select id from public.town_ledger where rid = a)) || '（應 0）' ||
    '；甲看到乙的=' || (select count(*) from json_array_elements(j->'rows') e where (e->>'id')::bigint in (select id from public.town_ledger where rid = b)) || '（應 0）' || E'\n';
  rep := rep || 'view 第一筆 keys=' || (select string_agg(k, ',') from json_object_keys((j->'rows'->0)) k) || E'\n';
  begin perform public.town_ledger(a,'bad','view'); rep := rep || 'view 錯密碼沒擋 BAD' || E'\n'; exception when others then rep := rep || 'view 錯密碼：' || sqlerrm || ' OK' || E'\n'; end;
  j2 := public.town_ledger(a,'x','view',2);
  rep := rep || 'view num=2：' || json_array_length(j2->'rows') || ' 筆 more=' || (j2->>'more') || '；翻頁 cur=' || (j2->'rows'->1->>'id') || '：下一頁第一筆 id=' || ((public.town_ledger(a,'x','view',2,(j2->'rows'->1->>'id')::bigint))->'rows'->0->>'id') || '（應 < ' || (j2->'rows'->1->>'id') || '）' || E'\n';
  begin perform public.town_ledger(a,'x','xx'); rep := rep || '未知 op 沒擋 BAD' || E'\n'; exception when others then rep := rep || '未知 op：' || sqlerrm || ' OK' || E'\n'; end;
  -- 8) sum 合計等於實際變化
  j := public.town_ledger(a,'x','sum',7);
  v_inc := (j->>'inc')::bigint; v_exp := (j->>'exp')::bigint;
  select coalesce(sum((e->>'inc')::bigint - (e->>'exp')::bigint), 0) into v_cat from json_array_elements(j->'cats') e;
  select coalesce(sum(delta), 0) into v_sum from public.town_ledger where rid = a;
  rep := rep || 'sum：inc=' || v_inc || ' exp=' || v_exp || ' 淨=' || (v_inc - v_exp) || ' 分類淨合=' || v_cat || ' 帳本總和=' || v_sum || ' 實際現金變化=' || ((select money from public.town_residents where id = a) - 100000) ||
    case when v_inc - v_exp = v_cat and v_cat = v_sum and v_sum = (select money from public.town_residents where id = a) - 100000 then ' OK' else ' BAD' end || E'\n';
  rep := rep || 'sum cats=' || (j->'cats')::text || E'\n';
  rep := rep || '最後一筆餘額=現金：' || case when (select bal from public.town_ledger where rid = a order by id desc limit 1) = (select money from public.town_residents where id = a) then 'OK' else 'BAD' end || E'\n';
  -- 9) view／sum 不改錢
  select money into v_m from public.town_residents where id = a; perform public.town_ledger(a,'x','view'); perform public.town_ledger(a,'x','sum',30);
  rep := rep || 'view／sum 後現金不變：' || case when v_m = (select money from public.town_residents where id = a) then 'OK' else 'BAD' end || E'\n';
  -- 10) 觸發器出錯也不讓 UPDATE 失敗：把表改名，記帳會丟 relation does not exist
  alter table public.town_ledger rename to town_ledger_x;
  begin update public.town_residents set money = money + 1 where id = a; rep := rep || '帳本壞掉時 UPDATE：成功、現金=' || (select money from public.town_residents where id = a) || ' OK' || E'\n';
  exception when others then rep := rep || '帳本壞掉時 UPDATE 失敗：' || sqlerrm || ' BAD' || E'\n'; end;
  alter table public.town_ledger_x rename to town_ledger;
  -- 11) 刪除角色不記
  n1 := (select count(*) from public.town_ledger where rid = c);
  delete from public.town_residents where id = c;
  rep := rep || '刪除角色後帳本新增=' || ((select count(*) from public.town_ledger where rid = c) - n1) || '（應 0）' || E'\n';
  -- 12) 清舊資料
  insert into public.town_ledger(at, txat, rid, tid, delta, bal, fn) values (now() - interval '40 days', now() - interval '40 days', a, t, 1, 1, 'old');
  insert into public.town_ledger(at, txat, rid, tid, delta, bal, fn) values (now() - interval '29 days', now() - interval '29 days', a, t, 1, 1, 'recent');
  n1 := public.town_ledger_clean();
  rep := rep || '清舊：刪=' || n1 || ' old 剩=' || (select count(*) from public.town_ledger where fn = 'old') || ' recent 剩=' || (select count(*) from public.town_ledger where fn = 'recent') || '（應 old 0、recent 1）' || E'\n';
  -- 13) 性能：100 次連續 money 更新（經過函式，堆疊有函式名），有／無觸發器
  create or replace function pg_temp.zz_bump(p bigint) returns void language plpgsql as $f$ begin update public.town_residents set money = money + 1 where id = p; end $f$;
  create or replace function pg_temp.zz_bump2(p bigint) returns void language plpgsql as $f$ begin perform pg_temp.zz_bump(p); end $f$;
  v_t0 := clock_timestamp(); for i in 1..100 loop perform pg_temp.zz_bump2(a); end loop; v_t1 := clock_timestamp();
  v_ms_on := extract(epoch from v_t1 - v_t0) * 1000;
  rep := rep || '100 次更新後帳本新增 fn=' || (select string_agg(distinct fn, ',') from (select fn from public.town_ledger where rid = a order by id desc limit 100) q) || E'\n';
  alter table public.town_residents disable trigger town_ledger_money;
  v_t0 := clock_timestamp(); for i in 1..100 loop perform pg_temp.zz_bump2(a); end loop; v_t1 := clock_timestamp();
  v_ms_off := extract(epoch from v_t1 - v_t0) * 1000;
  alter table public.town_residents enable trigger town_ledger_money;
  rep := rep || '性能：100 次更新 有觸發器=' || round(v_ms_on, 2) || 'ms 無=' || round(v_ms_off, 2) || 'ms → 每次多 ' || round((v_ms_on - v_ms_off) / 100, 3) || 'ms' || case when (v_ms_on - v_ms_off) / 100 < 1 then ' OK(<1ms)' else ' SLOW' end || E'\n';
  raise exception 'REPORT%', E'\n' || rep;
end $$;
