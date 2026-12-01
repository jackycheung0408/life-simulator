-- 鎮旗回滾實測：結果在 REPORT（最後 raise exception → 全部回滾）。接在 town_flag.sql 之後貼上。
do $$
declare v_t text := 'ZZFLG'; v_a bigint; v_b bigint; v_j json; v_l jsonb; v_rep text := '';
begin
  insert into public.town_towns(id,name,invite,fund,layout) values (v_t,'測試鎮','ZZFL1',0,'{"cafe":[40,2],"h":{"5":3}}'::jsonb) on conflict do nothing;
  insert into public.town_residents(town_id,name,mayor,money,slot,x,y,place,pin_hash,items) values (v_t,'甲',true,500,0,3,80,'street',extensions.crypt('x', extensions.gen_salt('bf')),'{}'::jsonb) returning id into v_a;
  insert into public.town_residents(town_id,name,money,slot,x,y,place,pin_hash,items) values (v_t,'乙',500,1,10,10,'street',extensions.crypt('x', extensions.gen_salt('bf')),'{}'::jsonb) returning id into v_b;
  v_j := public.town_flag(v_a,'x',7);
  select layout into v_l from public.town_towns where id = v_t;
  v_rep := v_rep || ' 鎮長設7 flag=' || (v_l->>'flag') || '(應7) 保留cafe=' || (v_l->'cafe')::text || ' h=' || (v_l->'h')::text;
  begin perform public.town_flag(v_b,'x',3); v_rep := v_rep || ' 居民改=成功(錯)'; exception when others then v_rep := v_rep || ' 居民改=擋「' || sqlerrm || '」'; end;
  begin perform public.town_flag(v_a,'x',17); v_rep := v_rep || ' 17=成功(錯)'; exception when others then v_rep := v_rep || ' 17=擋'; end;
  begin perform public.town_flag(v_a,'x',-1); v_rep := v_rep || ' -1=成功(錯)'; exception when others then v_rep := v_rep || ' -1=擋'; end;
  v_j := public.town_flag(v_a,'x',0);
  select layout into v_l from public.town_towns where id = v_t;
  v_rep := v_rep || ' 清除後 flag=' || coalesce(v_l->>'flag','無') || '(應無) cafe仍在=' || (v_l ? 'cafe');
  update public.town_towns set layout = null where id = v_t;
  v_j := public.town_flag(v_a,'x',16);
  select layout into v_l from public.town_towns where id = v_t;
  v_rep := v_rep || ' layout原為null設16=' || (v_l->>'flag') || '(應16)';
  begin perform public.town_flag(v_a,'bad',3); v_rep := v_rep || ' 錯密碼=' || 'x'; exception when others then v_rep := v_rep || ' 錯密碼=擋'; end;
  raise exception 'REPORT:%', v_rep;
end $$;
