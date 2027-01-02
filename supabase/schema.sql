-- Nexo Bank — schema inicial para Supabase (Postgres)
-- Execute no SQL Editor do Supabase. Valores monetários em centavos (bigint).
-- Regras: automação desligada (decisão da central), teto pré-aprovado R$ 1.500,
-- parcelas 1x-12x, Pix somente na chave CPF do próprio cliente.

create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  role text not null default 'client' check (role in ('client','manager')),
  name text not null,
  email text not null unique,
  cpf text unique check (cpf is null or cpf ~ '^[0-9]{11}$'),
  phone text,
  birth_date date,
  income_cents bigint not null default 0 check (income_cents >= 0),
  address text,
  agency text not null default '1050',
  account text unique,
  balance_cents bigint not null default 0,
  preapproved_cents bigint not null default 0
    check (preapproved_cents between 0 and 150000),
  status text not null default 'pending'
    check (status in ('pending','approved','rejected','blocked')),
  created_at timestamptz not null default now()
);

create table if not exists public.loan_proposals (
  id uuid primary key default gen_random_uuid(),
  client_id uuid not null references public.profiles (id) on delete cascade,
  amount_cents bigint not null check (amount_cents between 5000 and 150000),
  installments int not null check (installments between 1 and 12),
  monthly_rate numeric(8,6) not null,
  installment_cents bigint not null check (installment_cents > 0),
  total_cents bigint not null check (total_cents > 0),
  kind text not null check (kind in ('direct','proposal')),
  description text,
  status text not null default 'pending'
    check (status in ('pending','approved','released','rejected','concluded')),
  decision_note text,
  decided_by uuid references public.profiles (id),
  decided_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.transactions (
  id uuid primary key default gen_random_uuid(),
  client_id uuid not null references public.profiles (id) on delete cascade,
  type text not null check (type in ('credit','debit')),
  amount_cents bigint not null check (amount_cents > 0),
  reason text not null,
  created_at timestamptz not null default now()
);

create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  client_id uuid not null references public.profiles (id) on delete cascade,
  title text not null,
  body text not null,
  read_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.withdrawal_requests (
  id uuid primary key default gen_random_uuid(),
  client_id uuid not null references public.profiles (id) on delete cascade,
  amount_cents bigint not null check (amount_cents > 0),
  pix_cpf_key text not null check (pix_cpf_key ~ '^[0-9]{11}$'),
  status text not null default 'pending'
    check (status in ('pending','paid','rejected')),
  created_at timestamptz not null default now()
);

create table if not exists public.audit_log (
  id uuid primary key default gen_random_uuid(),
  actor_id uuid references public.profiles (id),
  action text not null,
  created_at timestamptz not null default now()
);

-- Segurança por linha (RLS)
alter table public.profiles enable row level security;
alter table public.loan_proposals enable row level security;
alter table public.transactions enable row level security;
alter table public.notifications enable row level security;
alter table public.withdrawal_requests enable row level security;
alter table public.audit_log enable row level security;

create or replace function public.is_manager()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'manager' and status = 'approved'
  );
$$;

-- Cliente vê e cria só os próprios dados; central (manager) vê e decide tudo.
create policy "profiles self or manager" on public.profiles
  for select using (id = auth.uid() or public.is_manager());
create policy "profiles insert self" on public.profiles
  for insert with check (id = auth.uid() and role = 'client');
create policy "profiles update manager" on public.profiles
  for update using (public.is_manager());

create policy "proposals self or manager" on public.loan_proposals
  for select using (client_id = auth.uid() or public.is_manager());
create policy "proposals insert self" on public.loan_proposals
  for insert with check (client_id = auth.uid() and status = 'pending');
create policy "proposals decide manager" on public.loan_proposals
  for update using (public.is_manager());

create policy "transactions self or manager" on public.transactions
  for select using (client_id = auth.uid() or public.is_manager());
create policy "transactions write manager" on public.transactions
  for insert with check (public.is_manager());

create policy "notifications self or manager" on public.notifications
  for select using (client_id = auth.uid() or public.is_manager());
create policy "notifications write manager" on public.notifications
  for insert with check (public.is_manager());
create policy "notifications read self" on public.notifications
  for update using (client_id = auth.uid());

create policy "withdrawals self or manager" on public.withdrawal_requests
  for select using (client_id = auth.uid() or public.is_manager());
create policy "withdrawals insert self pix cpf" on public.withdrawal_requests
  for insert with check (
    client_id = auth.uid()
    and pix_cpf_key = (select cpf from public.profiles where id = auth.uid())
  );
create policy "withdrawals insert manager pix cpf" on public.withdrawal_requests
  for insert with check (
    public.is_manager()
    and pix_cpf_key = (select cpf from public.profiles where id = client_id)
  );
create policy "withdrawals decide manager" on public.withdrawal_requests
  for update using (public.is_manager());

create policy "audit manager only" on public.audit_log
  for select using (public.is_manager());
create policy "audit insert manager" on public.audit_log
  for insert with check (public.is_manager());

-- Migração do fluxo de desembolso (rodar uma vez no SQL Editor se o banco já existe):
-- alter table public.loan_proposals drop constraint if exists loan_proposals_status_check;
-- alter table public.loan_proposals add constraint loan_proposals_status_check
--   check (status in ('pending','approved','released','rejected','concluded'));
-- create policy "withdrawals insert manager pix cpf" on public.withdrawal_requests
--   for insert with check (public.is_manager()
--     and pix_cpf_key = (select cpf from public.profiles where id = client_id));
--
-- Central no Supabase: crie o usuário da central em Authentication > Users
-- (e-mail da central + senha forte) e depois promova o profile dele, trocando
-- o e-mail abaixo. Sem isso, a RLS recusa as escritas da central e o app
-- segue no fallback local.
-- insert into public.profiles (id, role, name, email, status)
-- select id, 'manager', 'Central Nexo Bank', email, 'approved'
-- from auth.users where email = 'EMAIL-DA-CENTRAL'
-- on conflict (id) do update set role = 'manager', status = 'approved';
