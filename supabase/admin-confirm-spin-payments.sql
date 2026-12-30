-- Cho phép admin xác nhận tiền mặt/chuyển khoản và cộng lượt quay ngay.
alter table public.store_manual_spin_grants
  drop constraint if exists store_manual_spin_grants_payment_method_check;
alter table public.store_manual_spin_grants
  add constraint store_manual_spin_grants_payment_method_check
  check (payment_method in ('cash_in_person','bank_transfer'));

create or replace function public.admin_grant_spin_credits_by_confirmed_payment(
  p_user_id uuid,
  p_wheel_type text,
  p_quantity integer,
  p_amount_paid_vnd integer,
  p_payment_method text,
  p_note text,
  p_action_key uuid
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $function$
declare
  v_admin uuid := auth.uid();
  v_expected integer;
  v_grant_id uuid;
  v_existing public.store_manual_spin_grants%rowtype;
  v_lucky integer;
  v_super integer;
  v_user_name text;
begin
  if v_admin is null or not public.is_admin() then
    raise exception 'Chỉ quản trị viên đang hoạt động mới được xác nhận thanh toán và cộng lượt.';
  end if;
  if p_user_id is null or p_action_key is null then
    raise exception 'Thiếu tài khoản khách hoặc mã giao dịch.';
  end if;
  if p_wheel_type not in ('lucky','super_lucky') then
    raise exception 'Loại vòng quay không hợp lệ.';
  end if;
  if p_payment_method not in ('cash_in_person','bank_transfer') then
    raise exception 'Phương thức thanh toán không hợp lệ.';
  end if;
  if p_quantity is null or p_quantity < 1 or p_quantity > 20 then
    raise exception 'Mỗi lần chỉ được ghi nhận từ 1 đến 20 lượt.';
  end if;

  v_expected := p_quantity * case when p_wheel_type='lucky' then 5000 else 8000 end;
  if p_amount_paid_vnd is distinct from v_expected then
    raise exception 'Số tiền xác nhận phải đúng %đ theo số lượt đã chọn.', v_expected;
  end if;
  if p_note is null or length(trim(p_note)) < 3 or length(trim(p_note)) > 300 then
    raise exception 'Ghi chú cần từ 3 đến 300 ký tự.';
  end if;

  select coalesce(nullif(full_name,''),nullif(username,''),'Thành viên')
    into v_user_name
  from public.profiles
  where id=p_user_id and role='member' and is_suspended=false;
  if not found then
    raise exception 'Không tìm thấy tài khoản thành viên hoặc tài khoản đang bị khóa.';
  end if;

  insert into public.store_manual_spin_grants(
    idempotency_key,user_id,granted_by,wheel_type,spin_count,
    amount_paid_vnd,payment_method,note
  ) values (
    p_action_key,p_user_id,v_admin,p_wheel_type,p_quantity,
    p_amount_paid_vnd,p_payment_method,trim(p_note)
  )
  on conflict(idempotency_key) do nothing
  returning id into v_grant_id;

  if v_grant_id is null then
    select * into v_existing
    from public.store_manual_spin_grants
    where idempotency_key=p_action_key;

    if v_existing.user_id is distinct from p_user_id
       or v_existing.wheel_type is distinct from p_wheel_type
       or v_existing.spin_count is distinct from p_quantity
       or v_existing.amount_paid_vnd is distinct from p_amount_paid_vnd
       or v_existing.payment_method is distinct from p_payment_method
       or v_existing.note is distinct from trim(p_note)
       or v_existing.granted_by is distinct from v_admin then
      raise exception 'Mã ghi nhận đã được dùng cho một thao tác khác. Hãy tải lại trang.';
    end if;

    select lucky_credits,super_credits into v_lucky,v_super
    from public.store_spin_credits where user_id=p_user_id;

    return jsonb_build_object(
      'already_recorded',true,'grant_id',v_existing.id,'user_id',p_user_id,
      'user_name',v_user_name,'wheel_type',p_wheel_type,'quantity',p_quantity,
      'amount_paid_vnd',p_amount_paid_vnd,'payment_method',p_payment_method,
      'lucky_credits',coalesce(v_lucky,0),'super_credits',coalesce(v_super,0),
      'created_at',v_existing.created_at
    );
  end if;

  if p_wheel_type='lucky' then
    insert into public.store_spin_credits(user_id,lucky_credits,super_credits,updated_at)
    values(p_user_id,p_quantity,0,now())
    on conflict(user_id) do update
      set lucky_credits=public.store_spin_credits.lucky_credits+excluded.lucky_credits,
          updated_at=now()
    returning lucky_credits,super_credits into v_lucky,v_super;
  else
    insert into public.store_spin_credits(user_id,lucky_credits,super_credits,updated_at)
    values(p_user_id,0,p_quantity,now())
    on conflict(user_id) do update
      set super_credits=public.store_spin_credits.super_credits+excluded.super_credits,
          updated_at=now()
    returning lucky_credits,super_credits into v_lucky,v_super;
  end if;

  return jsonb_build_object(
    'already_recorded',false,'grant_id',v_grant_id,'user_id',p_user_id,
    'user_name',v_user_name,'wheel_type',p_wheel_type,'quantity',p_quantity,
    'amount_paid_vnd',p_amount_paid_vnd,'payment_method',p_payment_method,
    'lucky_credits',coalesce(v_lucky,0),'super_credits',coalesce(v_super,0),
    'created_at',now()
  );
end;
$function$;

revoke all on function public.admin_grant_spin_credits_by_confirmed_payment(uuid,text,integer,integer,text,text,uuid) from public, anon;
grant execute on function public.admin_grant_spin_credits_by_confirmed_payment(uuid,text,integer,integer,text,text,uuid) to authenticated;
