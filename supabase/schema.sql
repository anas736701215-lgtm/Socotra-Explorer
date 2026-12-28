-- Socotra Explorer database schema. Run in Supabase SQL Editor.
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text,
  role text not null default 'visitor' check (role in ('visitor','operator','editor','admin')),
  created_at timestamptz not null default now()
);

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public
as $$ begin
  insert into public.profiles (id, full_name, role)
  values (new.id, coalesce(new.raw_user_meta_data->>'full_name',''), 'visitor')
  on conflict (id) do nothing;
  return new;
end; $$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
for each row execute procedure public.handle_new_user();

create table if not exists public.destinations (
  id uuid primary key default gen_random_uuid(),
  slug text unique not null,
  name_ar text not null,
  name_en text,
  category text,
  region text,
  description_ar text,
  description_en text,
  access_safety_notes text,
  latitude double precision,
  longitude double precision,
  featured boolean not null default false,
  published boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint valid_lat check (latitude is null or latitude between -90 and 90),
  constraint valid_lng check (longitude is null or longitude between -180 and 180)
);

create table if not exists public.destination_images (
  id uuid primary key default gen_random_uuid(),
  destination_id uuid not null references public.destinations(id) on delete cascade,
  storage_path text not null,
  alt_ar text,
  alt_en text,
  credit text,
  license text,
  sort_order int not null default 0,
  created_at timestamptz not null default now()
);

create table if not exists public.companies (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  website_url text,
  contact_email text,
  contact_phone text,
  verification_status text not null default 'unverified' check (verification_status in ('unverified','pending','verified','rejected')),
  notes text,
  created_at timestamptz not null default now()
);

create table if not exists public.packages (
  id uuid primary key default gen_random_uuid(),
  company_id uuid references public.companies(id) on delete set null,
  name text not null,
  duration_days int,
  currency char(3),
  price numeric(12,2),
  includes text,
  excludes text,
  source_url text,
  price_checked_at timestamptz,
  offer_valid_until date,
  status text not null default 'draft' check (status in ('draft','pending_review','published','expired','rejected')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.package_price_history (
  id uuid primary key default gen_random_uuid(),
  package_id uuid not null references public.packages(id) on delete cascade,
  currency char(3) not null,
  price numeric(12,2) not null,
  source_url text,
  checked_at timestamptz not null default now(),
  checked_by uuid references auth.users(id) on delete set null
);

create table if not exists public.bookings (
  id uuid primary key default gen_random_uuid(),
  customer_name text not null,
  email text not null,
  phone text,
  package_id uuid references public.packages(id) on delete set null,
  travelers int not null default 1 check (travelers > 0),
  preferred_date date,
  message text,
  status text not null default 'new' check (status in ('new','contacted','confirmed','cancelled','closed')),
  created_at timestamptz not null default now()
);

create table if not exists public.activities (
  id uuid primary key default gen_random_uuid(),
  name_ar text not null,
  description_ar text,
  safety_notes text,
  published boolean not null default false
);

create or replace function public.is_staff()
returns boolean language sql stable security definer set search_path = public
as $$ select exists (select 1 from public.profiles where id = auth.uid() and role in ('operator','editor','admin')); $$;
create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path = public
as $$ select exists (select 1 from public.profiles where id = auth.uid() and role = 'admin'); $$;

alter table public.profiles enable row level security;
alter table public.destinations enable row level security;
alter table public.destination_images enable row level security;
alter table public.companies enable row level security;
alter table public.packages enable row level security;
alter table public.package_price_history enable row level security;
alter table public.bookings enable row level security;
alter table public.activities enable row level security;

create policy "profiles read own or admin" on public.profiles for select using (id = auth.uid() or public.is_admin());
create policy "admin manage profiles" on public.profiles for all using (public.is_admin()) with check (public.is_admin());
create policy "public read published destinations" on public.destinations for select using (published = true or public.is_staff());
create policy "staff manage destinations" on public.destinations for all using (public.is_staff()) with check (public.is_staff());
create policy "public read images for published destinations" on public.destination_images for select using (exists(select 1 from public.destinations d where d.id=destination_id and d.published=true) or public.is_staff());
create policy "staff manage destination images" on public.destination_images for all using (public.is_staff()) with check (public.is_staff());
create policy "public read verified companies" on public.companies for select using (verification_status='verified' or public.is_staff());
create policy "staff manage companies" on public.companies for all using (public.is_staff()) with check (public.is_staff());
create policy "public read published packages" on public.packages for select using (status='published' or public.is_staff());
create policy "staff manage packages" on public.packages for all using (public.is_staff()) with check (public.is_staff());
create policy "public read price history for published packages" on public.package_price_history for select using (exists(select 1 from public.packages p where p.id=package_id and p.status='published') or public.is_staff());
create policy "staff manage price history" on public.package_price_history for all using (public.is_staff()) with check (public.is_staff());
create policy "public submit booking" on public.bookings for insert with check (true);
create policy "staff manage bookings" on public.bookings for all using (public.is_staff()) with check (public.is_staff());
create policy "public read published activities" on public.activities for select using (published=true or public.is_staff());
create policy "staff manage activities" on public.activities for all using (public.is_staff()) with check (public.is_staff());

insert into storage.buckets (id,name,public,file_size_limit,allowed_mime_types)
values ('destination-media','destination-media',true,10485760,array['image/jpeg','image/png','image/webp'])
on conflict (id) do nothing;
create policy "public view destination media" on storage.objects for select using (bucket_id='destination-media');
create policy "staff upload destination media" on storage.objects for insert with check (bucket_id='destination-media' and public.is_staff());
create policy "staff update destination media" on storage.objects for update using (bucket_id='destination-media' and public.is_staff()) with check (bucket_id='destination-media' and public.is_staff());
create policy "staff delete destination media" on storage.objects for delete using (bucket_id='destination-media' and public.is_staff());

-- Create the first admin only after creating your Auth user:
-- update public.profiles set role='admin' where id='YOUR_AUTH_USER_UUID';
create unique index if not exists companies_name_unique on public.companies (name);
