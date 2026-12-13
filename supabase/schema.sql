-- ════════════════════════════════════════════════════════════════════════
-- SunPlus · esquema de la base de datos en Supabase
--
-- Cómo usarlo: Supabase → SQL Editor → New query → pega TODO este archivo
-- → Run. Se puede volver a ejecutar sin romper nada (usa "if not exists" y
-- "create or replace").
--
-- Tablas:
--   profiles           nombre visible de cada usuario (se crea al registrarse)
--   watch_history      historial de películas y tráileres por usuario
--   reviews            reseñas (1–5 estrellas + comentario), públicas
--   orders             compras: boletos y/o dulcería (pago simulado)
--   seat_reservations  asientos vendidos por función (evita vender dos veces)
--
-- Funciones (RPC) que llama la app:
--   taken_seats(showtime_id)  asientos ocupados de una función
--   place_order(...)          crea la orden y aparta los asientos
-- ════════════════════════════════════════════════════════════════════════


-- ─── Perfiles ───────────────────────────────────────────────────────────

create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text not null default '',
  created_at timestamptz not null default now()
);

alter table public.profiles enable row level security;

drop policy if exists "profiles: leer el propio" on public.profiles;
create policy "profiles: leer el propio" on public.profiles
  for select to authenticated using (id = (select auth.uid()));

drop policy if exists "profiles: editar el propio" on public.profiles;
create policy "profiles: editar el propio" on public.profiles
  for update to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

grant select, update on public.profiles to authenticated;

-- Crea el perfil al registrarse. La app manda el nombre en
-- signUp(data: {'display_name': ...}); si no viene, usa lo antes de la @.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name)
  values (
    new.id,
    coalesce(nullif(trim(new.raw_user_meta_data ->> 'display_name'), ''), split_part(new.email, '@', 1))
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Usuarios que se registraron antes de ejecutar este script.
insert into public.profiles (id, display_name)
select id, coalesce(nullif(trim(raw_user_meta_data ->> 'display_name'), ''), split_part(email, '@', 1))
from auth.users
on conflict (id) do nothing;


-- ─── Historial ──────────────────────────────────────────────────────────
-- Misma clave que HistoryEntry.id en la app: (película, tipo) por usuario.

create table if not exists public.watch_history (
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  movie_id integer not null,
  kind text not null check (kind in ('movie', 'trailer')),
  title text not null default '',
  poster_url text,
  backdrop_url text,
  position_seconds integer not null default 0 check (position_seconds >= 0),
  duration_seconds integer not null default 0 check (duration_seconds >= 0),
  watched_at timestamptz not null default now(),
  primary key (user_id, movie_id, kind)
);

create index if not exists watch_history_recent_idx on public.watch_history (user_id, watched_at desc);

alter table public.watch_history enable row level security;

drop policy if exists "watch_history: solo el propio" on public.watch_history;
create policy "watch_history: solo el propio" on public.watch_history
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

grant select, insert, update, delete on public.watch_history to authenticated;


-- ─── Reseñas ────────────────────────────────────────────────────────────
-- Cualquiera puede leerlas (también invitados); solo el autor las edita.

create table if not exists public.reviews (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  movie_id integer not null,
  movie_title text not null default '',
  poster_url text,
  rating smallint not null check (rating between 1 and 5),
  comment text not null default '' check (char_length(comment) <= 1000),
  author_name text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, movie_id)
);

create index if not exists reviews_movie_idx on public.reviews (movie_id, created_at desc);

alter table public.reviews enable row level security;

drop policy if exists "reviews: lectura pública" on public.reviews;
create policy "reviews: lectura pública" on public.reviews
  for select to anon, authenticated using (true);

drop policy if exists "reviews: crear las propias" on public.reviews;
create policy "reviews: crear las propias" on public.reviews
  for insert to authenticated with check (user_id = (select auth.uid()));

drop policy if exists "reviews: editar las propias" on public.reviews;
create policy "reviews: editar las propias" on public.reviews
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

drop policy if exists "reviews: borrar las propias" on public.reviews;
create policy "reviews: borrar las propias" on public.reviews
  for delete to authenticated using (user_id = (select auth.uid()));

grant select on public.reviews to anon, authenticated;
grant insert, update, delete on public.reviews to authenticated;

-- El nombre del autor sale del perfil (no se puede falsificar desde la app)
-- y updated_at se actualiza solo.
create or replace function public.reviews_before_write()
returns trigger
language plpgsql
security definer set search_path = ''
as $$
begin
  select p.display_name into new.author_name from public.profiles p where p.id = new.user_id;
  new.author_name := coalesce(nullif(new.author_name, ''), 'Usuario de SunPlus');
  if tg_op = 'UPDATE' then
    new.created_at := old.created_at;
    new.updated_at := now();
  end if;
  return new;
end;
$$;

drop trigger if exists reviews_before_write on public.reviews;
create trigger reviews_before_write
  before insert or update on public.reviews
  for each row execute function public.reviews_before_write();


-- ─── Compras (boletos y dulcería) ───────────────────────────────────────
-- Las funciones de cine las genera la app (mismo horario en todos los
-- dispositivos); aquí solo se guarda lo vendido. El pago es simulado.

create table if not exists public.orders (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  user_id uuid not null references auth.users (id) on delete cascade,
  movie_id integer,
  movie_title text,
  poster_url text,
  showtime_id text,
  starts_at timestamptz,
  format text,
  language text,
  hall text,
  seats text[] not null default '{}',
  ticket_unit_price integer not null default 0,
  snacks jsonb not null default '[]',
  service_fee integer not null default 0,
  total integer not null default 0,
  created_at timestamptz not null default now()
);

create index if not exists orders_user_idx on public.orders (user_id, created_at desc);

alter table public.orders enable row level security;

drop policy if exists "orders: leer las propias" on public.orders;
create policy "orders: leer las propias" on public.orders
  for select to authenticated using (user_id = (select auth.uid()));

grant select on public.orders to authenticated;
-- Sin políticas de insert: las órdenes solo se crean con place_order().

create table if not exists public.seat_reservations (
  showtime_id text not null,
  seat text not null,
  order_id uuid not null references public.orders (id) on delete cascade,
  primary key (showtime_id, seat)
);

-- RLS sin políticas = nadie la lee ni escribe directo; solo las funciones.
alter table public.seat_reservations enable row level security;


-- Asientos ocupados de una función. Devuelve solo los códigos ("F7"), sin
-- datos de quién los compró.
create or replace function public.taken_seats(p_showtime_id text)
returns text[]
language sql
stable
security definer set search_path = ''
as $$
  select coalesce(array_agg(seat order by seat), '{}')
  from public.seat_reservations
  where showtime_id = p_showtime_id;
$$;

revoke all on function public.taken_seats(text) from public;
grant execute on function public.taken_seats(text) to anon, authenticated;


-- Crea la orden y aparta los asientos en una sola transacción. Si algún
-- asiento ya estaba vendido, no se guarda nada y la app recibe SEATS_TAKEN.
create or replace function public.place_order(
  p_movie_id integer default null,
  p_movie_title text default null,
  p_poster_url text default null,
  p_showtime_id text default null,
  p_starts_at timestamptz default null,
  p_format text default null,
  p_language text default null,
  p_hall text default null,
  p_seats text[] default '{}',
  p_ticket_unit_price integer default 0,
  p_snacks jsonb default '[]',
  p_service_fee integer default 0,
  p_total integer default 0
)
returns public.orders
language plpgsql
security definer set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
  v_seats text[] := coalesce(p_seats, '{}');
  v_snacks jsonb := coalesce(p_snacks, '[]');
  v_code text;
  v_order public.orders;
begin
  if v_user is null then
    raise exception 'NOT_AUTHENTICATED';
  end if;
  if cardinality(v_seats) = 0 and jsonb_array_length(v_snacks) = 0 then
    raise exception 'EMPTY_ORDER';
  end if;
  if cardinality(v_seats) > 0 and p_showtime_id is null then
    raise exception 'MISSING_SHOWTIME';
  end if;
  if cardinality(v_seats) > 8 then
    raise exception 'TOO_MANY_SEATS';
  end if;

  -- Código corto y legible, sin 0/O/1/I para no confundirlos.
  loop
    v_code := 'SP-' || (
      select string_agg(substr('23456789ABCDEFGHJKLMNPQRSTUVWXYZ', 1 + floor(random() * 32)::int, 1), '')
      from generate_series(1, 6)
    );
    exit when not exists (select 1 from public.orders where code = v_code);
  end loop;

  insert into public.orders (
    code, user_id, movie_id, movie_title, poster_url, showtime_id, starts_at, format, language, hall,
    seats, ticket_unit_price, snacks, service_fee, total
  ) values (
    v_code, v_user, p_movie_id, p_movie_title, p_poster_url, p_showtime_id, p_starts_at, p_format, p_language,
    p_hall, v_seats, p_ticket_unit_price, v_snacks, p_service_fee, p_total
  )
  returning * into v_order;

  if cardinality(v_seats) > 0 then
    begin
      insert into public.seat_reservations (showtime_id, seat, order_id)
      select p_showtime_id, s, v_order.id from unnest(v_seats) as s;
    exception when unique_violation then
      raise exception 'SEATS_TAKEN';
    end;
  end if;

  return v_order;
end;
$$;

revoke all on function public.place_order(
  integer, text, text, text, timestamptz, text, text, text, text[], integer, jsonb, integer, integer
) from public, anon;
grant execute on function public.place_order(
  integer, text, text, text, timestamptz, text, text, text, text[], integer, jsonb, integer, integer
) to authenticated;
