-- HaiTacStore7S: free daily and weekly prize wheels with account-bound coupons.
-- Apply after supabase/schema.sql. Product cost values stay in the private product_costs table.

begin;

create table if not exists public.store_spin_rewards (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  wheel_type text not null check (wheel_type in ('lucky','super_lucky')),
  prize_pct smallint not null check (prize_pct in (0,1,2,3,5,8,10)),
  coupon_code text unique,
  created_at timestamptz not null default now(),
  expires_at timestamptz,
  redeemed_at timestamptz,
  order_id uuid references public.orders(id),
  check (
    (prize_pct=0 and coupon_code is null and expires_at is null)
    or
    (prize_pct>0 and coupon_code is not null and expires_at is not null)
  )
);

create index if not exists store_spin_rewards_user_created_idx
  on public.store_spin_rewards(user_id,wheel_type,created_at desc);
create index if not exists store_spin_rewards_user_coupon_idx
  on public.store_spin_rewards(user_id,expires_at)
  where redeemed_at is null and prize_pct>0;

alter table public.store_spin_rewards enable row level security;
revoke all on table public.store_spin_rewards from public,anon,authenticated;
grant all on table public.store_spin_rewards to service_role;

drop function if exists public.create_order(jsonb,text);
drop function if exists public.create_order(jsonb,text,text);

CREATE OR REPLACE FUNCTION public.spin_wheel(p_wheel_type text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_now timestamptz := now();
  v_start timestamptz;
  v_last timestamptz;
  v_next timestamptz;
  v_roll numeric;
  v_prize smallint;
  v_code text;
  v_expires timestamptz;
  v_spin_id uuid;
begin
  if auth.uid() is null then
    raise exception 'Bạn cần đăng nhập để quay miễn phí.';
  end if;
  if p_wheel_type is null or p_wheel_type not in ('lucky','super_lucky') then
    raise exception 'Loại vòng quay không hợp lệ.';
  end if;

  perform 1 from public.profiles
  where id=auth.uid() and is_suspended=false
  for update;
  if not found then raise exception 'Tài khoản không hợp lệ hoặc đang bị khóa.'; end if;

  if p_wheel_type='lucky' then
    v_start := date_trunc('day',v_now at time zone 'Asia/Bangkok') at time zone 'Asia/Bangkok';
    select max(created_at) into v_last
    from public.store_spin_rewards
    where user_id=auth.uid() and wheel_type='lucky' and created_at>=v_start;
    if v_last is not null then
      v_next := v_start+interval '1 day';
      raise exception 'Bạn đã quay vòng May Mắn hôm nay. Có thể quay lại sau %.',
        to_char(v_next at time zone 'Asia/Bangkok','HH24:MI');
    end if;
    v_roll := random();
    if v_roll<0.25 then v_prize:=0;
    elsif v_roll<0.60 then v_prize:=1;
    elsif v_roll<0.82 then v_prize:=2;
    elsif v_roll<0.95 then v_prize:=3;
    else v_prize:=5;
    end if;
    if v_prize>0 then v_expires:=v_now+interval '7 days'; end if;
  else
    select max(created_at) into v_last
    from public.store_spin_rewards
    where user_id=auth.uid() and wheel_type='super_lucky'
      and created_at>v_now-interval '7 days';
    if v_last is not null then
      v_next:=v_last+interval '7 days';
      raise exception 'Vòng Siêu May Mắn đã được sử dụng. Có thể quay lại sau % ngày.',
        greatest(1,ceil(extract(epoch from (v_next-v_now))/86400.0)::integer);
    end if;
    v_roll:=random();
    if v_roll<0.20 then v_prize:=0;
    elsif v_roll<0.55 then v_prize:=3;
    elsif v_roll<0.80 then v_prize:=5;
    elsif v_roll<0.95 then v_prize:=8;
    else v_prize:=10;
    end if;
    if v_prize>0 then v_expires:=v_now+interval '14 days'; end if;
  end if;

  if v_prize>0 then
    v_code:='HT-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,8));
  end if;
  insert into public.store_spin_rewards(user_id,wheel_type,prize_pct,coupon_code,expires_at)
  values(auth.uid(),p_wheel_type,v_prize,v_code,v_expires)
  returning id into v_spin_id;

  return jsonb_build_object(
    'spin_id',v_spin_id,'wheel_type',p_wheel_type,'prize_pct',v_prize,
    'coupon_code',v_code,'expires_at',v_expires,
    'message',case when v_prize=0 then 'Chưa trúng voucher lần này. Chúc bạn may mắn ở lượt quay tiếp theo!'
                   else 'Chúc mừng! Bạn nhận được voucher giảm '||v_prize||'%.' end
  );
end;
$function$
;
revoke all on function public.spin_wheel(text) from public,anon;
grant execute on function public.spin_wheel(text) to authenticated;

CREATE OR REPLACE FUNCTION public.get_my_spin_status()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_uid uuid := auth.uid();
  v_start timestamptz;
  v_last_lucky timestamptz;
  v_last_super timestamptz;
  v_next_lucky timestamptz;
  v_next_super timestamptz;
  v_rewards jsonb;
begin
  if v_uid is null then
    raise exception 'Bạn cần đăng nhập để xem lượt quay.';
  end if;
  if not exists(select 1 from public.profiles where id=v_uid and is_suspended=false) then
    raise exception 'Tài khoản không hợp lệ hoặc đang bị khóa.';
  end if;

  v_start := date_trunc('day',now() at time zone 'Asia/Bangkok') at time zone 'Asia/Bangkok';
  select max(created_at) into v_last_lucky
  from public.store_spin_rewards
  where user_id=v_uid and wheel_type='lucky' and created_at>=v_start;
  select max(created_at) into v_last_super
  from public.store_spin_rewards
  where user_id=v_uid and wheel_type='super_lucky' and created_at>now()-interval '7 days';

  if v_last_lucky is not null then v_next_lucky:=v_start+interval '1 day'; end if;
  if v_last_super is not null then v_next_super:=v_last_super+interval '7 days'; end if;

  select coalesce(jsonb_agg(jsonb_build_object(
    'coupon_code',coupon_code,
    'prize_pct',prize_pct,
    'wheel_type',wheel_type,
    'expires_at',expires_at
  ) order by created_at desc),'[]'::jsonb)
  into v_rewards
  from public.store_spin_rewards
  where user_id=v_uid and prize_pct>0
    and redeemed_at is null and expires_at>now();

  return jsonb_build_object(
    'lucky_available',v_last_lucky is null,
    'lucky_next_at',v_next_lucky,
    'super_available',v_last_super is null,
    'super_next_at',v_next_super,
    'rewards',v_rewards
  );
end;
$function$
;
revoke all on function public.get_my_spin_status() from public,anon;
grant execute on function public.get_my_spin_status() to authenticated;

CREATE OR REPLACE FUNCTION public.create_order(p_items jsonb, p_customer_note text DEFAULT ''::text, p_coupon_code text DEFAULT ''::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_order_id uuid;
  v_total bigint;
  v_subtotal bigint;
  v_discount bigint := 0;
  v_eligible_count integer := 0;
  v_count integer;
  v_discount_rate numeric := 0;
  v_coupon_id uuid;
  v_coupon_pct integer;
  v_coupon_clean text := upper(trim(coalesce(p_coupon_code,'')));
  v_promo_note text;
begin
  if auth.uid() is null then raise exception 'Bạn cần đăng nhập để gửi đơn.'; end if;
  if not exists(select 1 from public.profiles where id=auth.uid() and is_suspended=false) then
    raise exception 'Tài khoản đang bị khóa.';
  end if;
  if p_items is null or jsonb_typeof(p_items) <> 'array' then
    raise exception 'Danh sách sản phẩm không hợp lệ.';
  end if;
  if jsonb_array_length(p_items)=0 then raise exception 'Giỏ hàng đang trống.'; end if;

  select count(*) into v_count
  from jsonb_to_recordset(p_items) as x(product_id bigint, quantity integer);
  if v_count=0 or v_count>50 then raise exception 'Số dòng sản phẩm không hợp lệ.'; end if;
  if exists(
    select 1 from jsonb_to_recordset(p_items) as x(product_id bigint, quantity integer)
    where x.product_id is null or x.quantity is null or x.quantity<1 or x.quantity>50
  ) then raise exception 'Số lượng sản phẩm không hợp lệ.'; end if;
  if exists(
    select 1
    from (select x.product_id from jsonb_to_recordset(p_items) as x(product_id bigint, quantity integer) group by x.product_id) q
    left join public.products p on p.id=q.product_id
    where p.id is null or p.active is not true
  ) then raise exception 'Có sản phẩm không còn kinh doanh. Vui lòng tải lại bảng giá.'; end if;

  if exists(
    select 1
    from (
      select product_id
      from jsonb_to_recordset(p_items) as x(product_id bigint, quantity integer)
      group by product_id
    ) x
    join public.products p on p.id=x.product_id
    join public.product_costs pc on pc.product_id=p.id
    where p.price_vnd < pc.cost_vnd
  ) then
    raise exception 'Có sản phẩm đang có giá bán thấp hơn giá vốn đã lưu. Shop cần cập nhật giá trước khi nhận đơn.';
  end if;

  select sum(p.price_vnd*x.quantity)::bigint
  into v_subtotal
  from (
    select product_id,sum(quantity)::integer quantity
    from jsonb_to_recordset(p_items) as x(product_id bigint, quantity integer)
    group by product_id
  ) x join public.products p on p.id=x.product_id;

  if v_coupon_clean<>'' then
    select id,prize_pct
    into v_coupon_id,v_coupon_pct
    from public.store_spin_rewards
    where coupon_code=v_coupon_clean
      and user_id=auth.uid()
      and prize_pct>0
      and redeemed_at is null
      and expires_at>now()
    for update;
    if not found then
      raise exception 'Mã voucher không hợp lệ, đã dùng, hết hạn hoặc thuộc tài khoản khác.';
    end if;

    select coalesce(sum(x.quantity),0)::integer
    into v_eligible_count
    from (
      select product_id,sum(quantity)::integer quantity
      from jsonb_to_recordset(p_items) as x(product_id bigint, quantity integer)
      group by product_id
    ) x
    join public.products p on p.id=x.product_id
    join public.product_costs pc on pc.product_id=p.id
    where p.category='Trái' and p.price_vnd>pc.cost_vnd+5000;

    if v_eligible_count=0 then
      raise exception 'Voucher vòng quay chỉ áp dụng cho trái có giá vốn đã xác nhận.';
    end if;

    select coalesce(sum(round(
      p.price_vnd*x.quantity *
      least(v_coupon_pct::numeric/100,
            greatest(0,(p.price_vnd-pc.cost_vnd-5000)::numeric/p.price_vnd))
    )),0)::bigint
    into v_discount
    from (
      select product_id,sum(quantity)::integer quantity
      from jsonb_to_recordset(p_items) as x(product_id bigint, quantity integer)
      group by product_id
    ) x
    join public.products p on p.id=x.product_id
    join public.product_costs pc on pc.product_id=p.id
    where p.category='Trái' and p.price_vnd>pc.cost_vnd+5000;

    v_promo_note := 'Đã sử dụng voucher vòng quay giảm tối đa '||v_coupon_pct||'% (không cộng dồn khuyến mãi khác)';
  else
    select coalesce(sum(case
      when p.category='Trái' and p.promo_discount_cap>0
       and pc.cost_vnd is not null and p.price_vnd>pc.cost_vnd+5000
      then x.quantity else 0 end),0)::integer
    into v_eligible_count
    from (
      select product_id,sum(quantity)::integer quantity
      from jsonb_to_recordset(p_items) as x(product_id bigint, quantity integer)
      group by product_id
    ) x
    join public.products p on p.id=x.product_id
    left join public.product_costs pc on pc.product_id=p.id;

    v_discount_rate := case when v_eligible_count>=2 then 0.08
                             when v_eligible_count=1 then 0.05 else 0 end;

    select coalesce(sum(round(
      p.price_vnd*x.quantity *
      least(
        v_discount_rate,
        p.promo_discount_cap::numeric/100,
        greatest(0,(p.price_vnd-pc.cost_vnd-5000)::numeric/p.price_vnd)
      )
    )),0)::bigint
    into v_discount
    from (
      select product_id,sum(quantity)::integer quantity
      from jsonb_to_recordset(p_items) as x(product_id bigint, quantity integer)
      group by product_id
    ) x
    join public.products p on p.id=x.product_id
    join public.product_costs pc on pc.product_id=p.id
    where p.category='Trái' and p.promo_discount_cap>0
      and p.price_vnd>pc.cost_vnd+5000;

    v_promo_note := case
      when v_eligible_count>=2 then 'Ưu đãi thường 2+ trái đủ điều kiện: tối đa 8%'
      when v_eligible_count=1 then 'Ưu đãi thường 1 trái đủ điều kiện: tối đa 5%'
      else 'Đơn này không có trái đủ điều kiện nhận giảm giá'
    end;
  end if;

  v_total := v_subtotal-v_discount;

  insert into public.orders(user_id,total_vnd,customer_note)
  values(
    auth.uid(),
    v_total,
    left(concat_ws(chr(10),
      coalesce(left(p_customer_note,600),''),
      v_promo_note||' | Tạm tính: '||v_subtotal||'đ | Giảm: '||v_discount||'đ | Thành tiền: '||v_total||'đ'
    ),1000)
  )
  returning id into v_order_id;

  insert into public.order_items(order_id,product_id,product_name,unit_price_vnd,quantity)
  select v_order_id,p.id,p.name,p.price_vnd,x.quantity
  from (
    select product_id,sum(quantity)::integer quantity
    from jsonb_to_recordset(p_items) as x(product_id bigint, quantity integer)
    group by product_id
  ) x join public.products p on p.id=x.product_id;

  if v_coupon_id is not null then
    update public.store_spin_rewards
    set redeemed_at=now(),order_id=v_order_id
    where id=v_coupon_id and redeemed_at is null;
    if not found then raise exception 'Voucher vừa được sử dụng ở giao dịch khác.'; end if;
  end if;

  return jsonb_build_object(
    'order_id',v_order_id,
    'subtotal',v_subtotal,
    'discount',v_discount,
    'total',v_total,
    'coupon_used',case when v_coupon_id is not null then v_coupon_clean else null end,
    'coupon_pct',v_coupon_pct
  );
end;
$function$
;
revoke all on function public.create_order(jsonb,text,text) from public,anon;
grant execute on function public.create_order(jsonb,text,text) to authenticated;

commit;
