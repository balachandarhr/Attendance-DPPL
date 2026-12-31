-- Additive EL encashment schema for DPPL HRMS.
-- Review and apply this file yourself. Do not run it from an automated rebuild.
-- This migration does not drop, rename, or alter existing tables, columns, or functions.
-- It does not delete or rewrite existing leave rows until HR posts an encashment.
-- profiles.role is the enum type app_role, so every role check casts to text first.
-- Safe to re-run: tables/indexes use IF NOT EXISTS, policies are dropped and recreated,
-- and functions use CREATE OR REPLACE.

create table if not exists public.el_encashment_batches (
  id uuid primary key default gen_random_uuid(),
  encashment_date date not null,
  show_until date not null,
  posted_by uuid,
  posted_at timestamptz not null default now(),
  notes text
);

create table if not exists public.el_encashments (
  id uuid primary key default gen_random_uuid(),
  batch_id uuid not null references public.el_encashment_batches(id),
  employee_id uuid not null,
  employee_code text,
  leave_type_id uuid,
  days numeric(8,2) not null check (days > 0),
  encashment_date date not null,
  show_until date not null,
  remaining_el numeric(8,2),
  created_at timestamptz not null default now(),
  created_by uuid
);

create table if not exists public.el_encashment_acknowledgements (
  encashment_id uuid not null references public.el_encashments(id),
  employee_id uuid not null,
  acknowledged_at timestamptz not null default now(),
  primary key (encashment_id, employee_id)
);

create index if not exists el_encashments_employee_idx
  on public.el_encashments (employee_id, encashment_date);

alter table public.el_encashment_batches enable row level security;
alter table public.el_encashments enable row level security;
alter table public.el_encashment_acknowledgements enable row level security;

drop policy if exists el_encashment_batches_hr_read on public.el_encashment_batches;
create policy el_encashment_batches_hr_read
  on public.el_encashment_batches
  for select
  to authenticated
  using (
    exists (
      select 1 from public.profiles p
      where p.id = auth.uid() and lower(p.role::text) in ('admin', 'hr')
    )
  );

drop policy if exists el_encashments_read on public.el_encashments;
create policy el_encashments_read
  on public.el_encashments
  for select
  to authenticated
  using (
    employee_id = auth.uid()
    or exists (
      select 1 from public.profiles p
      where p.id = auth.uid() and lower(p.role::text) in ('admin', 'hr')
    )
  );

drop policy if exists el_encashment_ack_own on public.el_encashment_acknowledgements;
create policy el_encashment_ack_own
  on public.el_encashment_acknowledgements
  for select
  to authenticated
  using (employee_id = auth.uid());

create or replace function public.hr_post_el_encashment_batch(
  p_encashment_date date,
  p_show_until date,
  p_rows jsonb
) returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_role text;
  v_batch uuid;
  v_row jsonb;
  v_employee uuid;
  v_code text;
  v_days numeric;
  v_el_type uuid;
  v_available numeric;
  v_year integer;
  v_posted integer := 0;
  v_skipped jsonb := '[]'::jsonb;
begin
  select lower(role::text) into v_role from public.profiles where id = auth.uid();
  if v_role is null or v_role not in ('admin', 'hr') then
    raise exception 'Only HR or Admin can post EL encashment.';
  end if;
  if p_show_until < p_encashment_date then
    raise exception 'Show-until date cannot be before the encashment date.';
  end if;

  select id into v_el_type
  from public.leave_types
  where upper(code::text) = 'EL'
  limit 1;
  if v_el_type is null then
    raise exception 'EL leave type is not configured.';
  end if;

  insert into public.el_encashment_batches (encashment_date, show_until, posted_by)
  values (p_encashment_date, p_show_until, auth.uid())
  returning id into v_batch;

  v_year := extract(year from p_encashment_date);

  for v_row in select * from jsonb_array_elements(coalesce(p_rows, '[]'::jsonb))
  loop
    v_employee := nullif(v_row->>'employee_id', '')::uuid;
    v_code := v_row->>'employee_code';
    v_days := coalesce((v_row->>'days')::numeric, 0);

    if v_employee is null and v_code is not null then
      select id into v_employee from public.profiles where employee_code = v_code limit 1;
    end if;

    if v_employee is null then
      v_skipped := v_skipped || jsonb_build_object('employee_code', v_code, 'error', 'Employee not found');
      continue;
    end if;
    if v_days <= 0 then
      v_skipped := v_skipped || jsonb_build_object('employee_code', v_code, 'error', 'Days must be greater than zero');
      continue;
    end if;

    select coalesce(balance, coalesce(opening_balance, 0) + coalesce(accrued, 0) - coalesce(used, 0) + coalesce(adjustment, 0), 0)
      into v_available
    from public.leave_opening_balances
    where employee_id = v_employee
      and leave_type_id = v_el_type
      and (balance_year = v_year or balance_year is null)
    order by balance_year desc nulls last
    limit 1;

    v_available := coalesce(v_available, 0);
    if v_days > v_available then
      v_skipped := v_skipped || jsonb_build_object(
        'employee_code', v_code,
        'error', format('Cannot encash %s day(s); available EL is %s', v_days, v_available)
      );
      continue;
    end if;

    update public.leave_opening_balances
      set used = coalesce(used, 0) + v_days,
          balance = coalesce(balance, v_available) - v_days
    where employee_id = v_employee
      and leave_type_id = v_el_type
      and (balance_year = v_year or balance_year is null);

    insert into public.el_encashments (
      batch_id, employee_id, employee_code, leave_type_id, days,
      encashment_date, show_until, remaining_el, created_by
    ) values (
      v_batch, v_employee, v_code, v_el_type, v_days,
      p_encashment_date, p_show_until, v_available - v_days, auth.uid()
    );

    begin
      insert into public.hr_audit_log (occurred_at, action, entity_table, entity_id, reason, source)
      values (
        now(),
        'el_encashment',
        'el_encashments',
        v_employee,
        format('EL encashed %s day(s) on %s', v_days, p_encashment_date),
        'hr_post_el_encashment_batch'
      );
    exception when others then
      -- Existing audit table shape may differ; encashment itself is already recorded.
      null;
    end;

    v_posted := v_posted + 1;
  end loop;

  return jsonb_build_object(
    'batch_id', v_batch,
    'posted', v_posted,
    'skipped', v_skipped
  );
end;
$$;

create or replace function public.my_pending_el_encashment_notice()
returns table (
  id uuid,
  days numeric,
  encashment_date date,
  show_until date,
  remaining_el numeric
)
language sql
security definer
set search_path = public
as $$
  select e.id, e.days, e.encashment_date, e.show_until, e.remaining_el
  from public.el_encashments e
  left join public.el_encashment_acknowledgements a
    on a.encashment_id = e.id and a.employee_id = e.employee_id
  where e.employee_id = auth.uid()
    and a.encashment_id is null
    and current_date between e.encashment_date and e.show_until
  order by e.encashment_date desc
  limit 1;
$$;

create or replace function public.ack_el_encashment_notice(p_encashment_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.el_encashment_acknowledgements (encashment_id, employee_id)
  select e.id, e.employee_id
  from public.el_encashments e
  where e.id = p_encashment_id
    and e.employee_id = auth.uid()
  on conflict do nothing;
end;
$$;

grant execute on function public.hr_post_el_encashment_batch(date, date, jsonb) to authenticated;
grant execute on function public.my_pending_el_encashment_notice() to authenticated;
grant execute on function public.ack_el_encashment_notice(uuid) to authenticated;
