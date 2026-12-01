-- 小豬鎮：金錢流水帳（2026-12-01）。可重複執行；只新增表、觸發器與 RPC，不改任何既有函式。
-- 1) 表 town_ledger：每次居民 money 改變記一筆（delta、新餘額 bal、呼叫堆疊 fn、request.path、交易時間 txat）；RLS 全關、不給直接權限。
-- 2) 觸發器 town_residents AFTER UPDATE OF money（when new.money <> old.money）：fn 取呼叫堆疊最內層「<-」最外層的 plpgsql 函式名；
--    town_casino 內部把 money 暫時換成籌碼再換回現金的更新（堆疊含 function town_casino( ）不記；新建／刪除角色不是 UPDATE，不記；
--    整段包 begin..exception when others then null，記帳失敗絕不讓遊戲的 UPDATE 失敗。
-- 3) town_ledger_cat(fn) 把 fn 對應成類別（work／casino／rent／trade／aid／move／other）；town_ledger_clean() 清 30 天前，pg_cron 每天跑一次（不放在觸發器裡拖慢熱路徑）。
-- 4) RPC town_ledger(rid,pin,op,num,cur)：view＝自己最近 num 筆（預設 50、最多 200，cur 為 id 游標翻頁），sum＝自己最近 num 天（預設 7、最多 30）按類別的收支合計。
--    所有居民只能看自己的，鎮長也不行；不給錢、不改資料。
-- 在 Supabase，revoke ... from public 擋不住 anon／authenticated，要連 anon、authenticated 一起收回。

create table if not exists public.town_ledger (
  id bigserial primary key,
  at timestamptz not null default clock_timestamp(),
  txat timestamptz not null default now(),
  rid bigint not null,
  tid text,
  delta bigint not null,
  bal bigint not null,
  fn text,
  path text
);
alter table public.town_ledger enable row level security;
revoke all on public.town_ledger from public, anon, authenticated;
revoke all on sequence public.town_ledger_id_seq from public, anon, authenticated;
create index if not exists town_ledger_rid_id on public.town_ledger(rid, id desc);

create or replace function public.town_ledger_cat(fn text) returns text
language sql immutable set search_path = public as $$
  select case
    when fn ~ 'town_(casino|game|cgame|bj)' then 'casino'
    when fn ~ 'town_(mv|hmv|hmove|move)' then 'move'
    when fn ~ 'town_(rent|tax|owe|tk_|ticket|traffic|bond)' then 'rent'
    when fn ~ 'town_(stock|shop|furn|fi|estate|hsite|econ_use|econ_item|econ_fun|cat_|catalog|auction|hospital|civic_use|vin)' then 'trade'
    when fn ~ 'town_(econ_sub|econ_claim|econ_tick|wk_bonus|wish|quest|season|ach|goal|story|pot|power|civic)' then 'aid'
    when fn ~ 'town_(act|fac|goods|venue|tick|job|wage|state|login|pjob|train)' then 'work'
    else 'other' end
$$;
revoke all on function public.town_ledger_cat(text) from public, anon, authenticated;

create or replace function public.town_ledger_trg() returns trigger
language plpgsql security definer set search_path = public as $$
declare v_ctx text; v_names text[]; v_n int; v_fn text;
begin
  begin
    get diagnostics v_ctx = pg_context;
    -- 賭場內部暫時換成籌碼再換回現金：不記（籌碼買賣在 town_casino_state，照記）
    if position('function town_casino(' in v_ctx) > 0 then return null; end if;
    select array_agg(m[1]) into v_names from regexp_matches(v_ctx, 'PL/pgSQL function ([a-z0-9_]+)\(', 'g') as m;
    v_n := coalesce(array_length(v_names, 1), 0);
    -- v_names[1] 是觸發器自己；[2] 是動到錢的函式；最後一個是最外層入口
    v_fn := case when v_n <= 1 then '(sql)' when v_n = 2 then v_names[2] else v_names[2] || '<-' || v_names[v_n] end;
    insert into public.town_ledger(rid, tid, delta, bal, fn, path)
      values (new.id, new.town_id, new.money::bigint - old.money::bigint, new.money::bigint, v_fn, left(current_setting('request.path', true), 80));
  exception when others then
    null; -- 記帳失敗靜默，不影響遊戲
  end;
  return null;
end $$;
revoke all on function public.town_ledger_trg() from public, anon, authenticated;

drop trigger if exists town_ledger_money on public.town_residents;
create trigger town_ledger_money after update of money on public.town_residents
  for each row when (new.money is distinct from old.money) execute function public.town_ledger_trg();

create or replace function public.town_ledger_clean() returns int
language plpgsql security definer set search_path = public as $$
declare n int;
begin
  delete from public.town_ledger where id in (select id from public.town_ledger where at < now() - interval '30 days' limit 200000);
  get diagnostics n = row_count;
  return n;
end $$;
revoke all on function public.town_ledger_clean() from public, anon, authenticated;

create extension if not exists pg_cron;
select cron.schedule('town-ledger-clean', '40 19 * * *', $$select public.town_ledger_clean()$$);

create or replace function public.town_ledger(rid bigint, pin text, op text default 'view', num int default null, cur bigint default null) returns json
language plpgsql security definer set search_path = public as $$
#variable_conflict use_variable
declare r public.town_residents; v_lim int; v_days int; v_rows json; v_cnt int;
begin
  r := public.town_auth(rid, pin);
  if r.id is null then return json_build_object('error','密碼不對'); end if;
  if op = 'view' then
    v_lim := least(greatest(coalesce(num, 50), 1), 200);
    select coalesce(json_agg(x order by x.id desc), '[]'::json), count(*) into v_rows, v_cnt from (
      select l.id, l.at, l.delta, l.bal, l.fn, public.town_ledger_cat(l.fn) as cat,
        (select left(e.msg, 80) from public.town_events e where e.town_id = r.town_id and e.actor = rid and e.at = l.txat order by e.id desc limit 1) as ev
      from public.town_ledger l where l.rid = rid and (cur is null or l.id < cur) order by l.id desc limit v_lim) x;
    return json_build_object('ok', true, 'rows', v_rows, 'more', v_cnt >= v_lim);
  elsif op = 'sum' then
    v_days := least(greatest(coalesce(num, 7), 1), 30);
    return json_build_object('ok', true, 'days', v_days,
      'inc', (select coalesce(sum(l.delta), 0) from public.town_ledger l where l.rid = rid and l.at >= now() - make_interval(days => v_days) and l.delta > 0),
      'exp', (select coalesce(-sum(l.delta), 0) from public.town_ledger l where l.rid = rid and l.at >= now() - make_interval(days => v_days) and l.delta < 0),
      'cats', (select coalesce(json_agg(c), '[]'::json) from (
        select public.town_ledger_cat(l.fn) as cat, coalesce(sum(l.delta) filter (where l.delta > 0), 0) as inc, coalesce(-sum(l.delta) filter (where l.delta < 0), 0) as exp, count(*)::int as n
        from public.town_ledger l where l.rid = rid and l.at >= now() - make_interval(days => v_days) group by 1 order by sum(abs(l.delta)) desc) c));
  end if;
  raise exception '未知動作';
end $$;
revoke all on function public.town_ledger(bigint, text, text, int, bigint) from public, anon, authenticated;
grant execute on function public.town_ledger(bigint, text, text, int, bigint) to anon, authenticated;
