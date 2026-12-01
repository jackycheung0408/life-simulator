-- 小豬鎮：鎮旗外觀（商業化計畫第 2 個月；純外觀，不影響任何數值）。可重複執行；不動既有函式。
-- 內容：town_towns.layout.flag = 1～16（缺值或 0 = 沒有鎮旗）；town_state 本來就回傳 layout，所以所有居民與登入畫面都看得到。
-- RPC town_flag(rid, pin, f)：只有鎮長能改；f 必須 0～16，只改 layout.flag，其他鍵（座標、h）原樣保留。
-- 贊助頁的「我想升級成 12 人」意願登記沿用 town_track（kind=click、key=sup-up12），不需要新表。

create or replace function public.town_flag(rid bigint, pin text, f int) returns json
language plpgsql security definer set search_path = public as $$
declare r public.town_residents;
begin
  r := public.town_auth(rid, pin);
  if r.id is null then return json_build_object('error','密碼不對'); end if;
  if not r.mayor then raise exception '只有鎮長可以換鎮旗'; end if;
  if f is null or f < 0 or f > 16 then raise exception '沒有這面鎮旗'; end if;
  update public.town_towns set layout = case when f = 0 then coalesce(layout,'{}'::jsonb) - 'flag'
    else coalesce(layout,'{}'::jsonb) || jsonb_build_object('flag', f) end where id = r.town_id;
  return json_build_object('ok',true,'flag',f);
end $$;
revoke all on function public.town_flag(bigint,text,int) from public;
grant execute on function public.town_flag(bigint,text,int) to anon, authenticated;
