-- Run once in the Supabase SQL editor.
-- Only the Vercel server's service_role key may execute these RPC functions.

create table if not exists public.devices (
  id text primary key check (id ~ '^[a-f0-9]{24}$'),
  credits integer not null default 2 check (credits >= 0),
  created_at timestamptz not null default now()
);

create table if not exists public.codes (
  code text primary key check (code ~ '^[A-Z0-9]{6,20}$'),
  credits integer not null check (credits > 0),
  redeemed_by text references public.devices(id),
  redeemed_at timestamptz
);

alter table public.devices enable row level security;
alter table public.codes enable row level security;

create or replace function public.get_credits(d text)
returns integer
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare remaining integer;
begin
  insert into public.devices(id) values (d) on conflict (id) do nothing;
  select credits into remaining from public.devices where id = d;
  return remaining;
end;
$$;

create or replace function public.consume_credit(d text)
returns integer
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare remaining integer;
begin
  insert into public.devices(id) values (d) on conflict (id) do nothing;
  update public.devices
     set credits = credits - 1
   where id = d and credits > 0
   returning credits into remaining;
  return coalesce(remaining, -1);
end;
$$;

create or replace function public.add_credits(d text, n integer)
returns integer
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare remaining integer;
begin
  if n is null or n < 1 or n > 10000 then
    raise exception 'invalid_credit_amount';
  end if;
  insert into public.devices(id) values (d) on conflict (id) do nothing;
  update public.devices set credits = credits + n where id = d returning credits into remaining;
  return remaining;
end;
$$;

create or replace function public.redeem_code(d text, c text)
returns integer
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare amount integer; remaining integer;
begin
  insert into public.devices(id) values (d) on conflict (id) do nothing;
  -- Atomic update: a code can only be redeemed once, even for simultaneous requests.
  update public.codes
     set redeemed_by = d, redeemed_at = now()
   where code = upper(trim(c)) and redeemed_by is null
   returning credits into amount;
  if amount is null then return -1; end if;
  update public.devices set credits = credits + amount where id = d returning credits into remaining;
  return remaining;
end;
$$;

revoke all on function public.get_credits(text) from public, anon, authenticated;
revoke all on function public.consume_credit(text) from public, anon, authenticated;
revoke all on function public.add_credits(text, integer) from public, anon, authenticated;
revoke all on function public.redeem_code(text, text) from public, anon, authenticated;
grant execute on function public.get_credits(text) to service_role;
grant execute on function public.consume_credit(text) to service_role;
grant execute on function public.add_credits(text, integer) to service_role;
grant execute on function public.redeem_code(text, text) to service_role;

-- Generate 20 one-time activation codes, each worth 50 explanations.
-- Run this separately when you are ready to issue codes:
-- insert into public.codes(code, credits)
-- select upper(substr(md5(random()::text || clock_timestamp()::text), 1, 10)), 50
-- from generate_series(1, 20)
-- returning code, credits;
