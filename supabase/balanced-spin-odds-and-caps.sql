-- Apply after the paid-spin functions and the voucher-aware
-- public.create_order(jsonb,text,text) have been installed.
-- Idempotent: updates either the previous caps or the final caps.
do $migration$
declare
  v_spin_definition text;
  v_order_definition text;
  v_old text;
  v_new text;
begin
  select pg_get_functiondef('public.spin_wheel(text)'::regprocedure)
    into v_spin_definition;

  if position('if coalesce(v_enabled,false) is not true' in v_spin_definition)>0 then
    raise exception 'spin_wheel still globally blocks when online checkout is disabled; install the manual-credit-compatible function first.';
  end if;

  v_old := 'v_max_discount:=2500;';
  v_new := 'v_max_discount:=7000;';
  if position(v_old in v_spin_definition)>0 then
    v_spin_definition := replace(v_spin_definition,v_old,v_new);
  elsif position(v_new in v_spin_definition)=0 then
    v_old := 'v_max_discount:=7500;';
    if position(v_old in v_spin_definition)>0 then
      v_spin_definition := replace(v_spin_definition,v_old,v_new);
    else
      raise exception 'Lucky spin cap is neither old nor recognized final value.';
    end if;
  end if;

  v_old := 'v_max_discount:=4000;';
  v_new := 'v_max_discount:=10500;';
  if position(v_old in v_spin_definition)>0 then
    v_spin_definition := replace(v_spin_definition,v_old,v_new);
  elsif position(v_new in v_spin_definition)=0 then
    v_old := 'v_max_discount:=11000;';
    if position(v_old in v_spin_definition)>0 then
      v_spin_definition := replace(v_spin_definition,v_old,v_new);
    else
      raise exception 'Super Lucky spin cap is neither old nor recognized final value.';
    end if;
  end if;

  v_old := 'if v_roll<0.55 then v_prize:=0;elsif v_roll<0.80 then v_prize:=1;elsif v_roll<0.92 then v_prize:=2;elsif v_roll<0.98 then v_prize:=3;else v_prize:=5;end if;';
  v_new := 'if v_roll<0.35 then v_prize:=0;elsif v_roll<0.60 then v_prize:=1;elsif v_roll<0.80 then v_prize:=2;elsif v_roll<0.90 then v_prize:=3;else v_prize:=5;end if;';
  if position(v_old in v_spin_definition)>0 then
    v_spin_definition := replace(v_spin_definition,v_old,v_new);
  elsif position(v_new in v_spin_definition)=0 then
    raise exception 'Lucky odds are neither old nor recognized final values.';
  end if;

  v_old := 'if v_roll<0.50 then v_prize:=0;elsif v_roll<0.75 then v_prize:=3;elsif v_roll<0.90 then v_prize:=5;elsif v_roll<0.98 then v_prize:=8;else v_prize:=10;end if;';
  v_new := 'if v_roll<0.30 then v_prize:=0;elsif v_roll<0.55 then v_prize:=3;elsif v_roll<0.75 then v_prize:=5;elsif v_roll<0.90 then v_prize:=8;else v_prize:=10;end if;';
  if position(v_old in v_spin_definition)>0 then
    v_spin_definition := replace(v_spin_definition,v_old,v_new);
  elsif position(v_new in v_spin_definition)=0 then
    raise exception 'Super Lucky odds are neither old nor recognized final values.';
  end if;

  execute v_spin_definition;

  select pg_get_functiondef('public.create_order(jsonb,text,text)'::regprocedure)
    into v_order_definition;

  v_old := 'v_coupon_discount_cap:=case when v_coupon_type=''lucky'' then 2500 else 4000 end;';
  v_new := 'v_coupon_discount_cap:=case when v_coupon_type=''lucky'' then 7000 else 10500 end;';
  if position(v_old in v_order_definition)>0 then
    v_order_definition := replace(v_order_definition,v_old,v_new);
  elsif position(v_new in v_order_definition)=0 then
    v_old := 'v_coupon_discount_cap:=case when v_coupon_type=''lucky'' then 7500 else 11000 end;';
    if position(v_old in v_order_definition)>0 then
      v_order_definition := replace(v_order_definition,v_old,v_new);
    else
      raise exception 'create_order voucher caps are neither old nor recognized final values.';
    end if;
  end if;

  if position('pc.cost_vnd-5000' in v_order_definition)=0 then
    raise exception 'create_order does not contain the 5,000 VND gross-margin floor; migration stopped.';
  end if;

  execute v_order_definition;
end
$migration$;
