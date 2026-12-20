-- =============================================================================
-- Koryana (كوريانا) — Saudi Korean Cars Marketplace
-- Architecture: Flutter Mobile + Flutter Web Admin + Supabase Cloud
-- Database: PostgreSQL 15+ with strict Row Level Security (RLS), Realtime & Storage
-- Market: Kingdom of Saudi Arabia (SA) | Default Currency: SAR (ريال سعودي)
-- =============================================================================

create extension if not exists pgcrypto;

-- -----------------------------------------------------------------------------
-- 1. USER ROLES & PROFILES (Protected against user_metadata self-escalation)
-- -----------------------------------------------------------------------------

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null default '',
  email text not null default '',
  phone_number text not null default '',
  avatar_url text,
  google_subject_id text,
  auth_provider text not null default 'email',
  preferred_language text not null default 'ar' check (preferred_language in ('ar', 'en')),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  last_login_at timestamptz default now()
);

create index if not exists idx_profiles_email on public.profiles (lower(email));
create index if not exists idx_profiles_created_at on public.profiles (created_at desc);

create table if not exists public.user_roles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  role text not null default 'customer' check (role in ('customer', 'staff', 'admin')),
  updated_at timestamptz not null default now(),
  updated_by uuid references auth.users(id) on delete set null
);

create index if not exists idx_user_roles_role on public.user_roles (role);

-- Security-definer role lookup helpers (use empty search_path per Supabase security rules)
create or replace function public.current_user_role()
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    (select ur.role from public.user_roles ur where ur.user_id = (select auth.uid())),
    'customer'
  );
$$;

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.user_roles ur
    where ur.user_id = (select auth.uid())
      and ur.role = 'admin'
  );
$$;

create or replace function public.is_staff_or_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.user_roles ur
    where ur.user_id = (select auth.uid())
      and ur.role in ('staff', 'admin')
  );
$$;

-- -----------------------------------------------------------------------------
-- 2. APP SETTINGS (Non-secret Saudi Market & Import Calculator Rules)
--    NOTE: API keys & Firebase Service Account JSON are NEVER stored here;
--          they live strictly in Supabase Edge Function Secrets.
-- -----------------------------------------------------------------------------

create table if not exists public.app_settings (
  key text primary key,
  value text not null default '',
  description text not null default '',
  updated_at timestamptz not null default now(),
  updated_by uuid references auth.users(id) on delete set null
);

-- -----------------------------------------------------------------------------
-- 3. ENCAR VEHICLE CURATIONS & VIEW TELEMETRY
-- -----------------------------------------------------------------------------

create table if not exists public.car_curations (
  id uuid primary key default gen_random_uuid(),
  external_car_id text not null,
  provider text not null default 'EncarApi',
  is_featured boolean not null default false,
  is_suggested boolean not null default false,
  is_hidden boolean not null default false,
  display_order integer not null default 0,
  custom_note text,
  view_count integer not null default 0,
  cached_title text,
  cached_brand text,
  cached_year integer,
  cached_price_krw bigint,
  cached_thumbnail_url text,
  updated_at timestamptz not null default now(),
  unique (provider, external_car_id)
);

create index if not exists idx_car_curations_featured on public.car_curations (is_featured, display_order) where is_featured = true;
create index if not exists idx_car_curations_views on public.car_curations (view_count desc);

create table if not exists public.car_view_events (
  id uuid primary key default gen_random_uuid(),
  external_car_id text not null,
  provider text not null default 'EncarApi',
  user_id uuid references auth.users(id) on delete set null,
  title text,
  brand text,
  year integer,
  price_krw bigint,
  thumbnail_url text,
  viewed_at timestamptz not null default now()
);

create index if not exists idx_car_view_events_car on public.car_view_events (provider, external_car_id);
create index if not exists idx_car_view_events_user on public.car_view_events (user_id);

-- -----------------------------------------------------------------------------
-- 4. LOCAL SAUDI SHOWROOM (Clearly badged & separated from ENCAR Korea inventory)
-- -----------------------------------------------------------------------------

create table if not exists public.showroom_cars (
  id uuid primary key default gen_random_uuid(),
  title_ar text not null,
  title_en text not null default '',
  brand text not null,
  model text not null,
  trim text,
  year integer not null check (year >= 1980 and year <= 2100),
  condition text not null default 'used' check (condition in ('used', 'new', 'zero_km')),
  availability text not null default 'available' check (availability in ('available', 'reserved', 'sold')),
  price_sar numeric(14, 2) not null check (price_sar >= 0),
  mileage_km integer not null default 0 check (mileage_km >= 0),
  fuel_type text not null default 'Gasoline',
  transmission text not null default 'Automatic',
  engine_cc integer,
  exterior_color text,
  interior_color text,
  body_type text,
  city_ar text not null default 'الرياض',
  city_en text not null default 'Riyadh',
  vin text,
  description_ar text,
  description_en text,
  photos jsonb not null default '[]'::jsonb,
  options jsonb not null default '[]'::jsonb,
  is_featured boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_showroom_cars_availability on public.showroom_cars (availability, is_featured desc, created_at desc);

-- -----------------------------------------------------------------------------
-- 5. FAVORITES, SEARCH HISTORY & SAVED SEARCHES (Smart Alerts)
-- -----------------------------------------------------------------------------

create table if not exists public.favorites (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  external_car_id text not null,
  provider text not null default 'EncarApi',
  title text not null default '',
  brand text not null default '',
  model text not null default '',
  year integer,
  price_krw bigint,
  price_sar numeric(14, 2),
  thumbnail_url text,
  mileage_km integer,
  fuel_type text,
  transmission text,
  body_type text,
  engine_cc integer,
  created_at timestamptz not null default now(),
  unique (user_id, provider, external_car_id)
);

create index if not exists idx_favorites_user_id on public.favorites (user_id, created_at desc);
create index if not exists idx_favorites_external_car on public.favorites (external_car_id);

create table if not exists public.search_history (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  query_text text not null default '',
  filters jsonb not null default '{}'::jsonb,
  result_count integer not null default 0,
  created_at timestamptz not null default now()
);

create index if not exists idx_search_history_user_id on public.search_history (user_id, created_at desc);

create table if not exists public.saved_searches (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  manufacturer text,
  model text,
  year_from integer,
  year_to integer,
  min_price_sar numeric(14, 2),
  max_price_sar numeric(14, 2),
  max_mileage_km integer,
  fuel_type text,
  transmission text,
  exterior_color text,
  interior_color text,
  notify_push boolean not null default true,
  alerted_car_ids jsonb not null default '[]'::jsonb,
  last_matched_at timestamptz,
  created_at timestamptz not null default now()
);

create index if not exists idx_saved_searches_user_id on public.saved_searches (user_id, created_at desc);
create index if not exists idx_saved_searches_notify on public.saved_searches (notify_push) where notify_push = true;

-- -----------------------------------------------------------------------------
-- 6. PURCHASE & IMPORT ORDERS + 10-STAGE SAUDI TRACKING TIMELINE
-- -----------------------------------------------------------------------------

create table if not exists public.car_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  external_car_id text not null,
  provider text not null default 'EncarApi' check (provider in ('EncarApi', 'LocalShowroom')),
  car_title text not null,
  brand text not null default '',
  model text not null default '',
  year integer,
  price_krw bigint,
  price_sar numeric(14, 2),
  estimated_landed_sar numeric(14, 2),
  listing_url text,
  thumbnail_url text,
  customer_note text,
  customer_phone text,
  delivery_city text not null default 'الرياض',
  status text not null default 'new' check (
    status in (
      'new',
      'in_review',
      'vehicle_confirmed',
      'quoted',
      'customer_approved',
      'purchase_confirmed',
      'shipped_from_korea',
      'customs_clearance',
      'arrived_in_saudi',
      'delivered',
      'cancelled'
    )
  ),
  admin_note text,
  quoted_price_sar numeric(14, 2),
  assigned_staff_id uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_car_requests_user_id on public.car_requests (user_id, created_at desc);
create index if not exists idx_car_requests_status on public.car_requests (status, created_at desc);
create index if not exists idx_car_requests_assigned_staff on public.car_requests (assigned_staff_id);

create table if not exists public.order_tracking_events (
  id uuid primary key default gen_random_uuid(),
  car_request_id uuid not null references public.car_requests(id) on delete cascade,
  stage text not null check (
    stage in (
      'new',
      'in_review',
      'vehicle_confirmed',
      'quoted',
      'customer_approved',
      'purchase_confirmed',
      'shipped_from_korea',
      'customs_clearance',
      'arrived_in_saudi',
      'delivered',
      'cancelled'
    )
  ),
  note text not null default '',
  document_title text,
  document_url text,
  updated_by_id uuid references auth.users(id) on delete set null,
  updated_by_name text not null default '',
  created_at timestamptz not null default now()
);

create index if not exists idx_order_tracking_request on public.order_tracking_events (car_request_id, created_at asc);

-- -----------------------------------------------------------------------------
-- 7. INTERNAL REALTIME CHAT (Supabase Realtime replacing SignalR)
-- -----------------------------------------------------------------------------

create table if not exists public.chat_conversations (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references auth.users(id) on delete cascade,
  car_request_id uuid references public.car_requests(id) on delete set null,
  external_car_id text,
  car_title text,
  assigned_staff_id uuid references auth.users(id) on delete set null,
  last_message_preview text,
  last_message_at timestamptz not null default now(),
  unread_by_customer_count integer not null default 0,
  unread_by_staff_count integer not null default 0,
  is_closed boolean not null default false,
  created_at timestamptz not null default now()
);

create index if not exists idx_chat_conversations_customer on public.chat_conversations (customer_id, last_message_at desc);
create index if not exists idx_chat_conversations_request on public.chat_conversations (car_request_id);
create index if not exists idx_chat_conversations_staff on public.chat_conversations (assigned_staff_id);
create index if not exists idx_chat_conversations_last_msg on public.chat_conversations (last_message_at desc);

create table if not exists public.chat_messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.chat_conversations(id) on delete cascade,
  sender_id uuid not null references auth.users(id) on delete cascade,
  sender_role text not null default 'customer' check (sender_role in ('customer', 'staff', 'admin')),
  message_type text not null default 'text' check (message_type in ('text', 'image')),
  content text not null default '',
  image_url text,
  is_read boolean not null default false,
  read_at timestamptz,
  created_at timestamptz not null default now()
);

create index if not exists idx_chat_messages_conversation on public.chat_messages (conversation_id, created_at asc);
create index if not exists idx_chat_messages_sender on public.chat_messages (sender_id);

-- -----------------------------------------------------------------------------
-- 8. PUSH NOTIFICATIONS (FCM Tokens, Preferences & Inbox)
-- -----------------------------------------------------------------------------

create table if not exists public.user_device_tokens (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  token text not null unique,
  platform text not null default 'android' check (platform in ('android', 'ios', 'web')),
  device_name text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_user_device_tokens_user on public.user_device_tokens (user_id);

create table if not exists public.notification_preferences (
  user_id uuid primary key references auth.users(id) on delete cascade,
  new_cars boolean not null default true,
  price_drop boolean not null default true,
  favorites boolean not null default true,
  orders boolean not null default true,
  chat boolean not null default true,
  promotions boolean not null default false, -- Strictly opt-in per privacy requirements
  updated_at timestamptz not null default now()
);

create table if not exists public.user_notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  category text not null check (category in ('NewCars', 'PriceDrop', 'Favorites', 'Orders', 'Chat', 'Promotions')),
  title_ar text not null,
  title_en text not null,
  body_ar text not null,
  body_en text not null,
  target_type text, -- car | order | chat | showroom | promo
  target_id text,
  is_read boolean not null default false,
  read_at timestamptz,
  fcm_delivered boolean not null default false,
  created_at timestamptz not null default now()
);

create index if not exists idx_user_notifications_user on public.user_notifications (user_id, created_at desc);

-- -----------------------------------------------------------------------------
-- 9. SERVER-SIDE CACHE, API QUOTA TELEMETRY & AUDIT LOGS
-- -----------------------------------------------------------------------------

create table if not exists public.api_cache_entries (
  cache_key text primary key,
  provider text not null default 'EncarApi',
  response_json jsonb not null,
  created_at timestamptz not null default now(),
  expires_at timestamptz not null,
  hit_count integer not null default 0
);

create index if not exists idx_api_cache_expires on public.api_cache_entries (expires_at);

create table if not exists public.provider_quota_logs (
  id uuid primary key default gen_random_uuid(),
  provider text not null default 'EncarApi',
  endpoint text not null,
  http_status integer not null,
  rate_limit_limit integer,
  rate_limit_remaining integer,
  rate_limit_reset text,
  duration_ms integer not null default 0,
  error_message text,
  created_at timestamptz not null default now()
);

create index if not exists idx_provider_quota_logs_created on public.provider_quota_logs (provider, created_at desc);

create table if not exists public.audit_logs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete set null,
  action text not null,
  entity_type text not null,
  entity_id text,
  details text,
  created_at timestamptz not null default now()
);

create index if not exists idx_audit_logs_created on public.audit_logs (created_at desc);
create index if not exists idx_audit_logs_user on public.audit_logs (user_id);

-- -----------------------------------------------------------------------------
-- 10. TRIGGERS & FUNCTIONS (User Signup, Order Creation, Chat Counters)
-- -----------------------------------------------------------------------------

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_provider text;
  v_name text;
  v_avatar text;
  v_google_sub text;
  v_role text := 'customer';
begin
  v_provider := coalesce(new.raw_app_meta_data->>'provider', 'email');
  v_name := coalesce(
    nullif(trim(new.raw_user_meta_data->>'full_name'), ''),
    nullif(trim(new.raw_user_meta_data->>'name'), ''),
    split_part(coalesce(new.email, 'user'), '@', 1)
  );
  v_avatar := coalesce(
    nullif(trim(new.raw_user_meta_data->>'avatar_url'), ''),
    nullif(trim(new.raw_user_meta_data->>'picture'), '')
  );
  if v_provider = 'google' then
    v_google_sub := coalesce(new.raw_user_meta_data->>'sub', new.raw_user_meta_data->>'provider_id');
  end if;

  -- Verified Google login for the registered project owner automatically receives admin role if no admin exists yet
  if v_provider = 'google'
     and lower(coalesce(new.email, '')) = 'dhiaa1221@gmail.com'
     and not exists (select 1 from public.user_roles where role = 'admin') then
    v_role := 'admin';
  end if;

  insert into public.profiles (
    id, full_name, email, phone_number, avatar_url, google_subject_id, auth_provider, preferred_language, last_login_at
  )
  values (
    new.id,
    v_name,
    coalesce(new.email, ''),
    coalesce(new.raw_user_meta_data->>'phone_number', ''),
    v_avatar,
    v_google_sub,
    v_provider,
    coalesce(nullif(new.raw_user_meta_data->>'preferred_language', ''), 'ar'),
    now()
  )
  on conflict (id) do update set
    email = excluded.email,
    avatar_url = coalesce(excluded.avatar_url, public.profiles.avatar_url),
    google_subject_id = coalesce(excluded.google_subject_id, public.profiles.google_subject_id),
    last_login_at = now();

  insert into public.user_roles (user_id, role)
  values (new.id, v_role)
  on conflict (user_id) do nothing;

  insert into public.notification_preferences (user_id)
  values (new.id)
  on conflict (user_id) do nothing;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Automatically record initial Stage 1 ('new') event & open linked chat conversation when an order is placed
create or replace function public.handle_new_car_request()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_customer_name text;
begin
  select coalesce(nullif(full_name, ''), 'العميل')
    into v_customer_name
    from public.profiles
   where id = new.user_id;

  insert into public.order_tracking_events (
    car_request_id, stage, note, updated_by_id, updated_by_name
  ) values (
    new.id,
    new.status,
    coalesce(nullif(new.customer_note, ''), 'تم إنشاء طلب استيراد جديد في منصة كوريانا'),
    new.user_id,
    coalesce(v_customer_name, 'العميل')
  );

  insert into public.chat_conversations (
    customer_id,
    car_request_id,
    external_car_id,
    car_title,
    last_message_preview,
    last_message_at,
    unread_by_staff_count
  ) values (
    new.user_id,
    new.id,
    new.external_car_id,
    new.car_title,
    'طلب استيراد: ' || new.car_title,
    now(),
    1
  );

  return new;
end;
$$;

drop trigger if exists trg_after_car_request_insert on public.car_requests;
create trigger trg_after_car_request_insert
  after insert on public.car_requests
  for each row execute function public.handle_new_car_request();

-- Keep chat_conversations preview & unread counters synchronized atomically
create or replace function public.handle_new_chat_message()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.chat_conversations
     set last_message_preview = case
           when new.message_type = 'image' and coalesce(trim(new.content), '') = '' then '📷 صورة مرفقة'
           else left(new.content, 140)
         end,
         last_message_at = new.created_at,
         unread_by_staff_count = case
           when new.sender_role = 'customer' then unread_by_staff_count + 1
           else unread_by_staff_count
         end,
         unread_by_customer_count = case
           when new.sender_role in ('staff', 'admin') then unread_by_customer_count + 1
           else unread_by_customer_count
         end
   where id = new.conversation_id;

  return new;
end;
$$;

drop trigger if exists trg_after_chat_message_insert on public.chat_messages;
create trigger trg_after_chat_message_insert
  after insert on public.chat_messages
  for each row execute function public.handle_new_chat_message();

-- Safe RPC for customer quote approval (transitions exclusively from 'quoted' -> 'customer_approved')
create or replace function public.approve_order_quote(p_request_id uuid, p_note text default '')
returns public.car_requests
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
  v_req public.car_requests;
  v_name text;
begin
  if v_uid is null then
    raise exception 'Authentication required';
  end if;

  select * into v_req
    from public.car_requests
   where id = p_request_id
     and user_id = v_uid
   for update;

  if not found then
    raise exception 'Order not found';
  end if;

  if v_req.status <> 'quoted' then
    raise exception 'Order must be in quoted stage before approval';
  end if;

  update public.car_requests
     set status = 'customer_approved',
         updated_at = now()
   where id = p_request_id
   returning * into v_req;

  select coalesce(nullif(full_name, ''), 'العميل') into v_name from public.profiles where id = v_uid;

  insert into public.order_tracking_events (
    car_request_id, stage, note, updated_by_id, updated_by_name
  ) values (
    p_request_id,
    'customer_approved',
    coalesce(nullif(trim(p_note), ''), 'وافق العميل على عرض السعر المعتمد'),
    v_uid,
    coalesce(v_name, 'العميل')
  );

  return v_req;
end;
$$;

-- Safe RPC to mark chat messages in a conversation as read for the caller
create or replace function public.mark_conversation_read(p_conversation_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
  v_is_staff boolean := public.is_staff_or_admin();
begin
  if v_uid is null then
    return;
  end if;

  if v_is_staff then
    update public.chat_messages
       set is_read = true, read_at = now()
     where conversation_id = p_conversation_id
       and sender_role = 'customer'
       and is_read = false;

    update public.chat_conversations
       set unread_by_staff_count = 0
     where id = p_conversation_id;
  else
    update public.chat_messages
       set is_read = true, read_at = now()
     where conversation_id = p_conversation_id
       and sender_role in ('staff', 'admin')
       and is_read = false
       and exists (
         select 1 from public.chat_conversations c
          where c.id = p_conversation_id and c.customer_id = v_uid
       );

    update public.chat_conversations
       set unread_by_customer_count = 0
     where id = p_conversation_id
       and customer_id = v_uid;
  end if;
end;
$$;

-- -----------------------------------------------------------------------------
-- 11. ENABLE ROW LEVEL SECURITY (RLS) ON EVERY TABLE IN PUBLIC
-- -----------------------------------------------------------------------------

alter table public.profiles enable row level security;
alter table public.user_roles enable row level security;
alter table public.app_settings enable row level security;
alter table public.car_curations enable row level security;
alter table public.car_view_events enable row level security;
alter table public.showroom_cars enable row level security;
alter table public.favorites enable row level security;
alter table public.search_history enable row level security;
alter table public.saved_searches enable row level security;
alter table public.car_requests enable row level security;
alter table public.order_tracking_events enable row level security;
alter table public.chat_conversations enable row level security;
alter table public.chat_messages enable row level security;
alter table public.user_device_tokens enable row level security;
alter table public.notification_preferences enable row level security;
alter table public.user_notifications enable row level security;
alter table public.api_cache_entries enable row level security;
alter table public.provider_quota_logs enable row level security;
alter table public.audit_logs enable row level security;

-- PROFILES policies
create policy "profiles_select_own_or_staff" on public.profiles
  for select to authenticated
  using ((select auth.uid()) = id or public.is_staff_or_admin());

create policy "profiles_update_own_or_admin" on public.profiles
  for update to authenticated
  using ((select auth.uid()) = id or public.is_admin())
  with check ((select auth.uid()) = id or public.is_admin());

-- USER_ROLES policies (Customers can read their own role; ONLY Admin can insert/update/delete roles)
create policy "user_roles_select_own_or_staff" on public.user_roles
  for select to authenticated
  using ((select auth.uid()) = user_id or public.is_staff_or_admin());

create policy "user_roles_admin_manage" on public.user_roles
  for all to authenticated
  using (public.is_admin())
  with check (public.is_admin());

-- APP_SETTINGS policies (Publicly readable Saudi market rules; writable strictly by Admin)
create policy "app_settings_public_read" on public.app_settings
  for select to anon, authenticated
  using (true);

create policy "app_settings_admin_write" on public.app_settings
  for all to authenticated
  using (public.is_admin())
  with check (public.is_admin());

-- CAR_CURATIONS & CAR_VIEW_EVENTS policies
create policy "car_curations_public_read" on public.car_curations
  for select to anon, authenticated
  using (true);

create policy "car_curations_staff_write" on public.car_curations
  for all to authenticated
  using (public.is_staff_or_admin())
  with check (public.is_staff_or_admin());

create policy "car_view_events_staff_read" on public.car_view_events
  for select to authenticated
  using (public.is_staff_or_admin());

-- SHOWROOM_CARS policies (Publicly viewable; managed by Staff/Admin)
create policy "showroom_cars_public_read" on public.showroom_cars
  for select to anon, authenticated
  using (true);

create policy "showroom_cars_staff_write" on public.showroom_cars
  for all to authenticated
  using (public.is_staff_or_admin())
  with check (public.is_staff_or_admin());

-- FAVORITES policies (Users manage own; Staff/Admin can read for Favorites Analytics)
create policy "favorites_select_own_or_staff" on public.favorites
  for select to authenticated
  using ((select auth.uid()) = user_id or public.is_staff_or_admin());

create policy "favorites_insert_own" on public.favorites
  for insert to authenticated
  with check ((select auth.uid()) = user_id);

create policy "favorites_update_own" on public.favorites
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "favorites_delete_own" on public.favorites
  for delete to authenticated
  using ((select auth.uid()) = user_id);

-- SEARCH_HISTORY policies
create policy "search_history_own" on public.search_history
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

-- SAVED_SEARCHES policies (Users manage own; Staff/Admin can read for demand analytics)
create policy "saved_searches_select_own_or_staff" on public.saved_searches
  for select to authenticated
  using ((select auth.uid()) = user_id or public.is_staff_or_admin());

create policy "saved_searches_insert_own" on public.saved_searches
  for insert to authenticated
  with check ((select auth.uid()) = user_id);

create policy "saved_searches_update_own" on public.saved_searches
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "saved_searches_delete_own" on public.saved_searches
  for delete to authenticated
  using ((select auth.uid()) = user_id);

-- CAR_REQUESTS & ORDER_TRACKING_EVENTS policies
create policy "car_requests_select_own_or_staff" on public.car_requests
  for select to authenticated
  using ((select auth.uid()) = user_id or public.is_staff_or_admin());

create policy "car_requests_insert_own" on public.car_requests
  for insert to authenticated
  with check ((select auth.uid()) = user_id and status = 'new');

create policy "car_requests_staff_update" on public.car_requests
  for update to authenticated
  using (public.is_staff_or_admin())
  with check (public.is_staff_or_admin());

create policy "order_tracking_select_own_or_staff" on public.order_tracking_events
  for select to authenticated
  using (
    public.is_staff_or_admin()
    or exists (
      select 1 from public.car_requests r
       where r.id = car_request_id
         and r.user_id = (select auth.uid())
    )
  );

create policy "order_tracking_staff_insert" on public.order_tracking_events
  for insert to authenticated
  with check (public.is_staff_or_admin());

-- CHAT_CONVERSATIONS & CHAT_MESSAGES policies
create policy "chat_conversations_select_participant_or_staff" on public.chat_conversations
  for select to authenticated
  using ((select auth.uid()) = customer_id or public.is_staff_or_admin());

create policy "chat_conversations_insert_customer_or_staff" on public.chat_conversations
  for insert to authenticated
  with check ((select auth.uid()) = customer_id or public.is_staff_or_admin());

create policy "chat_conversations_update_staff" on public.chat_conversations
  for update to authenticated
  using (public.is_staff_or_admin())
  with check (public.is_staff_or_admin());

create policy "chat_messages_select_participant_or_staff" on public.chat_messages
  for select to authenticated
  using (
    public.is_staff_or_admin()
    or exists (
      select 1 from public.chat_conversations c
       where c.id = conversation_id
         and c.customer_id = (select auth.uid())
    )
  );

create policy "chat_messages_insert_participant_or_staff" on public.chat_messages
  for insert to authenticated
  with check (
    (select auth.uid()) = sender_id
    and (
      (public.is_staff_or_admin() and sender_role in ('staff', 'admin'))
      or (
        sender_role = 'customer'
        and exists (
          select 1 from public.chat_conversations c
           where c.id = conversation_id
             and c.customer_id = (select auth.uid())
        )
      )
    )
  );

-- USER_DEVICE_TOKENS, NOTIFICATION_PREFERENCES & USER_NOTIFICATIONS policies
create policy "device_tokens_own" on public.user_device_tokens
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "notification_preferences_own_or_admin_read" on public.notification_preferences
  for select to authenticated
  using ((select auth.uid()) = user_id or public.is_admin());

create policy "notification_preferences_own_write" on public.notification_preferences
  for insert to authenticated
  with check ((select auth.uid()) = user_id);

create policy "notification_preferences_own_update" on public.notification_preferences
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "user_notifications_select_own_or_admin" on public.user_notifications
  for select to authenticated
  using ((select auth.uid()) = user_id or public.is_admin());

create policy "user_notifications_update_own" on public.user_notifications
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

-- INTERNAL TELEMETRY & AUDIT LOGS policies (Admin/Staff read-only; Edge Functions write via service_role)
create policy "provider_quota_logs_staff_read" on public.provider_quota_logs
  for select to authenticated
  using (public.is_staff_or_admin());

create policy "audit_logs_admin_all" on public.audit_logs
  for all to authenticated
  using (public.is_admin())
  with check (public.is_admin());

-- Note: api_cache_entries intentionally has NO anon/authenticated policies; only service_role Edge Functions access it.

-- -----------------------------------------------------------------------------
-- 12. GRANTS FOR SUPABASE DATA API
-- -----------------------------------------------------------------------------

grant usage on schema public to anon, authenticated;

grant select on public.app_settings, public.showroom_cars, public.car_curations to anon, authenticated;

grant select, insert, update, delete on
  public.profiles,
  public.user_roles,
  public.app_settings,
  public.car_curations,
  public.car_view_events,
  public.showroom_cars,
  public.favorites,
  public.search_history,
  public.saved_searches,
  public.car_requests,
  public.order_tracking_events,
  public.chat_conversations,
  public.chat_messages,
  public.user_device_tokens,
  public.notification_preferences,
  public.user_notifications,
  public.provider_quota_logs,
  public.audit_logs
to authenticated;

revoke all on public.api_cache_entries from anon, authenticated;

grant execute on function public.current_user_role() to authenticated;
grant execute on function public.is_admin() to authenticated;
grant execute on function public.is_staff_or_admin() to authenticated;
grant execute on function public.approve_order_quote(uuid, text) to authenticated;
grant execute on function public.mark_conversation_read(uuid) to authenticated;

-- -----------------------------------------------------------------------------
-- 13. SUPABASE STORAGE BUCKETS & RLS POLICIES
-- -----------------------------------------------------------------------------

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('showroom-photos', 'showroom-photos', true, 5242880, array['image/jpeg', 'image/png', 'image/webp']),
  ('chat-attachments', 'chat-attachments', true, 5242880, array['image/jpeg', 'image/png', 'image/webp']),
  ('order-documents', 'order-documents', true, 10485760, array['image/jpeg', 'image/png', 'image/webp', 'application/pdf'])
on conflict (id) do update set
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

-- Showroom photos: anyone can view; staff/admin can insert/update/delete
create policy "showroom_photos_public_select" on storage.objects
  for select to anon, authenticated
  using (bucket_id = 'showroom-photos');

create policy "showroom_photos_staff_insert" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'showroom-photos' and public.is_staff_or_admin());

create policy "showroom_photos_staff_update" on storage.objects
  for update to authenticated
  using (bucket_id = 'showroom-photos' and public.is_staff_or_admin())
  with check (bucket_id = 'showroom-photos' and public.is_staff_or_admin());

create policy "showroom_photos_staff_delete" on storage.objects
  for delete to authenticated
  using (bucket_id = 'showroom-photos' and public.is_staff_or_admin());

-- Chat attachments: authenticated users upload into their own folder (<uid>/filename) or staff/admin
create policy "chat_attachments_select" on storage.objects
  for select to authenticated
  using (bucket_id = 'chat-attachments');

create policy "chat_attachments_insert" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'chat-attachments'
    and (
      (storage.foldername(name))[1] = (select auth.uid())::text
      or public.is_staff_or_admin()
    )
  );

create policy "chat_attachments_update" on storage.objects
  for update to authenticated
  using (
    bucket_id = 'chat-attachments'
    and (
      (storage.foldername(name))[1] = (select auth.uid())::text
      or public.is_staff_or_admin()
    )
  );

-- Order documents: staff/admin upload inspection/shipping/customs PDFs; authenticated users view
create policy "order_documents_select" on storage.objects
  for select to authenticated
  using (bucket_id = 'order-documents');

create policy "order_documents_staff_insert" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'order-documents' and public.is_staff_or_admin());

create policy "order_documents_staff_update" on storage.objects
  for update to authenticated
  using (bucket_id = 'order-documents' and public.is_staff_or_admin());

-- -----------------------------------------------------------------------------
-- 14. SUPABASE REALTIME PUBLICATIONS
-- -----------------------------------------------------------------------------

do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    begin
      alter publication supabase_realtime add table public.chat_conversations;
    exception when duplicate_object then null; end;
    begin
      alter publication supabase_realtime add table public.chat_messages;
    exception when duplicate_object then null; end;
    begin
      alter publication supabase_realtime add table public.car_requests;
    exception when duplicate_object then null; end;
    begin
      alter publication supabase_realtime add table public.order_tracking_events;
    exception when duplicate_object then null; end;
    begin
      alter publication supabase_realtime add table public.user_notifications;
    exception when duplicate_object then null; end;
  end if;
end $$;

-- -----------------------------------------------------------------------------
-- 15. DEFAULT SAUDI MARKET & IMPORT CALCULATOR CONFIGURATION SEED
-- -----------------------------------------------------------------------------

insert into public.app_settings (key, value, description)
values
  ('company_name_ar', 'كوريانا', 'الاسم التجاري للمنصة بالعربية'),
  ('company_name_en', 'Koryana', 'Brand name in English'),
  ('target_country_code', 'SA', 'رمز الدولة المستهدفة (قابل للتعديل مستقبلاً)'),
  ('target_country_name_ar', 'المملكة العربية السعودية', 'اسم الدولة المستهدفة بالعربية'),
  ('target_country_name_en', 'Kingdom of Saudi Arabia', 'Target country name in English'),
  ('default_currency', 'SAR', 'العملة الافتراضية (ريال سعودي)'),
  ('default_language', 'ar', 'اللغة الافتراضية للتطبيق'),
  ('whatsapp_number', '966500000000', 'رقم واتساب المبيعات والاستيراد في السعودية'),
  ('krw_to_sar_rate', '0.002790', 'سعر صرف الوون الكوري مقابل الريال السعودي (KRW -> SAR)'),
  ('krw_to_usd_rate', '0.000744', 'سعر صرف الوون الكوري مقابل الدولار الأمريكي'),
  ('krw_to_eur_rate', '0.000695', 'سعر صرف الوون الكوري مقابل اليورو (لحدود فلاتر المصدر)'),
  ('exchange_rate_updated_at', '2026-12-19T12:00:00Z', 'تاريخ آخر تحديث موثق لسعر الصرف'),
  ('exchange_rate_source', 'open.er-api.com (Mid-market KRW/SAR)', 'مصدر سعر الصرف'),
  ('import_shipping_sedan_sar', '4500', 'رسوم الشحن البحري التقديرية للسيدان من كوريا إلى السعودية (ر.س)'),
  ('import_shipping_suv_sar', '5200', 'رسوم الشحن البحري التقديرية للدفع الرباعي والعائلية إلى السعودية (ر.س)'),
  ('import_customs_duty_percent', '5.0', 'نسبة الرسوم الجمركية التقديرية على قيمة السيارة والشحن (%)'),
  ('import_vat_percent', '15.0', 'نسبة ضريبة القيمة المضافة في المملكة العربية السعودية (%)'),
  ('import_clearance_fee_sar', '1800', 'رسوم التخليص الجمركي والميناء التقديرية (ر.س)'),
  ('import_additional_fees_sar', '1200', 'رسوم المطابقة والمواصفات SASO والفحص والمناولة التقديرية (ر.س)'),
  ('import_service_margin_enabled', 'true', 'تفعيل عمولة خدمة الاستيراد والفحص في الحاسبة'),
  ('import_service_fee_fixed_sar', '1500', 'عمولة الخدمة الثابتة بالريال السعودي (ر.س)'),
  ('import_service_fee_percent', '0', 'نسبة عمولة الخدمة الإضافية (%)'),
  ('encar_api_base_url', 'https://api.encar-api.com/api', 'رابط مزود بيانات السيارات الكورية الرسمي'),
  ('cache_search_minutes', '10', 'مدة التخزين المؤقت لنتائج البحث بالدقائق (بحد أقصى 10 دقائق حسب شروط المزود)'),
  ('cache_detail_minutes', '10', 'مدة التخزين المؤقت لتفاصيل السيارة بالدقائق'),
  ('cache_count_minutes', '10', 'مدة التخزين المؤقت لإحصائية العدد الكلي بالدقائق'),
  ('notifications_enabled', 'true', 'تفعيل إشعارات الدفع الفورية FCM'),
  ('privacy_policy_ar', 'تلتزم منصة كوريانا بحماية خصوصية عملائها في المملكة العربية السعودية. نحفظ فقط البيانات الأساسية اللازمة لإدارة حسابك وطلبات استيراد السيارات والمفضلة والمحادثات، ولا نطلب أي صلاحيات غير ضرورية من حساب Google، ولا نشارك بياناتك مع أي طرف ثالث.', 'سياسة الخصوصية بالعربية'),
  ('privacy_policy_en', 'Koryana protects customer privacy in the Kingdom of Saudi Arabia. We store only essential account, favorite, chat, and vehicle import order data, request no unnecessary Google permissions, and never sell personal data to third parties.', 'Privacy Policy in English'),
  ('terms_ar', 'تُعرض بيانات السيارات الكورية مباشرة من السوق الكوري عبر مزود البيانات المعتمد، وتُحتسب الأسعار بالريال السعودي وفق سعر الصرف المعلن وتقديرات الجمارك وضريبة القيمة المضافة والشحن إلى موانئ المملكة العربية السعودية. التقديرات استرشادية وتُعتمد رسمياً بعرض السعر الصادر من إدارة كوريانا.', 'شروط الاستخدام بالعربية'),
  ('terms_en', 'Korean vehicle listings are sourced live from the Korean market and converted to Saudi Riyals (SAR) using the published exchange rate and indicative Saudi customs, VAT, and shipping rules. Calculator figures are estimates until confirmed by an official Koryana quote.', 'Terms of Service in English')
on conflict (key) do nothing;
