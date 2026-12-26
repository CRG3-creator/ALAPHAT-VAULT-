-- ALAPHAT VAULT: Supabase foundation
-- Run this in the Supabase SQL Editor after creating a project.
-- Do not put service-role keys in the website.

create extension if not exists pgcrypto;

create table if not exists public.site_admins (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

create or replace function public.is_site_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.site_admins
    where user_id = (select auth.uid())
  );
$$;

revoke all on function public.is_site_admin() from public;
grant execute on function public.is_site_admin() to anon, authenticated;

create table if not exists public.site_content (
  content_key text primary key,
  content_value jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now(),
  updated_by uuid references auth.users(id)
);

create table if not exists public.achievements (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text not null default '',
  achievement_date date,
  image_path text,
  is_published boolean not null default false,
  display_order integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.gallery_items (
  id uuid primary key default gen_random_uuid(),
  title text not null default '',
  image_path text not null,
  alt_text text not null default '',
  is_published boolean not null default false,
  display_order integer not null default 0,
  created_at timestamptz not null default now()
);

-- Anonymous, privacy-conscious aggregate visit records.
-- Only a trusted Edge Function using the service role should insert events.
-- Do not store raw IP addresses, names, emails, or fingerprint identifiers.
create table if not exists public.visitor_events (
  id uuid primary key default gen_random_uuid(),
  page_path text not null,
  referrer_host text,
  country_code text,
  device_type text check (device_type in ('mobile','tablet','desktop','unknown')),
  visited_at timestamptz not null default now()
);

create index if not exists visitor_events_visited_at_idx
  on public.visitor_events (visited_at desc);
create index if not exists achievements_published_order_idx
  on public.achievements (is_published, display_order);
create index if not exists gallery_published_order_idx
  on public.gallery_items (is_published, display_order);

alter table public.site_admins enable row level security;
alter table public.site_content enable row level security;
alter table public.achievements enable row level security;
alter table public.gallery_items enable row level security;
alter table public.visitor_events enable row level security;

drop policy if exists "Admins can view own admin membership" on public.site_admins;
create policy "Admins can view own admin membership"
  on public.site_admins for select to authenticated
  using (user_id = (select auth.uid()));

drop policy if exists "Public can read site content" on public.site_content;
create policy "Public can read site content"
  on public.site_content for select to anon, authenticated using (true);
drop policy if exists "Admins manage site content" on public.site_content;
create policy "Admins manage site content"
  on public.site_content for all to authenticated
  using (public.is_site_admin()) with check (public.is_site_admin());

drop policy if exists "Public can read published achievements" on public.achievements;
create policy "Public can read published achievements"
  on public.achievements for select to anon, authenticated using (is_published or public.is_site_admin());
drop policy if exists "Admins manage achievements" on public.achievements;
create policy "Admins manage achievements"
  on public.achievements for all to authenticated
  using (public.is_site_admin()) with check (public.is_site_admin());

drop policy if exists "Public can read published gallery" on public.gallery_items;
create policy "Public can read published gallery"
  on public.gallery_items for select to anon, authenticated using (is_published or public.is_site_admin());
drop policy if exists "Admins manage gallery" on public.gallery_items;
create policy "Admins manage gallery"
  on public.gallery_items for all to authenticated
  using (public.is_site_admin()) with check (public.is_site_admin());

drop policy if exists "Admins read visitor events" on public.visitor_events;
create policy "Admins read visitor events"
  on public.visitor_events for select to authenticated
  using (public.is_site_admin());
-- Intentionally no anon/authenticated insert, update, or delete policy.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('site-media', 'site-media', true, 5242880,
        array['image/jpeg','image/png','image/webp'])
on conflict (id) do update
set public = excluded.public,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "Public can view site media" on storage.objects;
create policy "Public can view site media"
  on storage.objects for select to anon, authenticated
  using (bucket_id = 'site-media');

drop policy if exists "Admins upload site media" on storage.objects;
create policy "Admins upload site media"
  on storage.objects for insert to authenticated
  with check (bucket_id = 'site-media' and public.is_site_admin());

drop policy if exists "Admins update site media" on storage.objects;
create policy "Admins update site media"
  on storage.objects for update to authenticated
  using (bucket_id = 'site-media' and public.is_site_admin())
  with check (bucket_id = 'site-media' and public.is_site_admin());

drop policy if exists "Admins delete site media" on storage.objects;
create policy "Admins delete site media"
  on storage.objects for delete to authenticated
  using (bucket_id = 'site-media' and public.is_site_admin());

-- Bootstrap the first administrator only after creating their Auth user:
-- insert into public.site_admins (user_id)
-- values ('PASTE_AUTH_USER_UUID_HERE');
