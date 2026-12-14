-- Цех: задачі. Вставте весь цей текст у Supabase → SQL Editor → New query → Run.
create table if not exists workers (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  role text not null,
  last_seen timestamptz,
  created_at timestamptz default now()
);
create table if not exists cars (
  id uuid primary key default gen_random_uuid(),
  plate text not null,
  deadline date,
  note text default '',
  photos jsonb default '[]'::jsonb,
  created_by uuid,
  created_at timestamptz default now()
);
create table if not exists tasks (
  id uuid primary key default gen_random_uuid(),
  car_id uuid references cars(id) on delete cascade,
  kind text not null,
  title text not null,
  worker_id uuid references workers(id) on delete set null,
  status text not null default 'todo',
  updated_at timestamptz,
  updated_by uuid,
  created_at timestamptz default now()
);
create table if not exists events (
  id uuid primary key default gen_random_uuid(),
  task_id uuid, car_id uuid, worker_id uuid,
  worker_name text, status text, title text, plate text,
  created_at timestamptz default now()
);

-- Доступ для програми (перша версія: вхід лише за ім'ям)
alter table workers enable row level security;
alter table cars enable row level security;
alter table tasks enable row level security;
alter table events enable row level security;
create policy "app all" on workers for all to anon using (true) with check (true);
create policy "app all" on cars for all to anon using (true) with check (true);
create policy "app all" on tasks for all to anon using (true) with check (true);
create policy "app all" on events for all to anon using (true) with check (true);

-- Живі оновлення
alter publication supabase_realtime add table workers, cars, tasks, events;

-- Сховище фото
insert into storage.buckets (id, name, public) values ('photos','photos', true) on conflict (id) do nothing;
create policy "app photos read" on storage.objects for select to anon using (bucket_id = 'photos');
create policy "app photos upload" on storage.objects for insert to anon with check (bucket_id = 'photos');

-- Нові проєкти Supabase не відкривають таблиці програмі автоматично: даємо доступ явно
grant usage on schema public to anon;
grant select, insert, update, delete on workers, cars, tasks, events to anon;

-- Марка і модель
alter table cars add column if not exists make text default '';
alter table cars add column if not exists model text default '';
notify pgrst, 'reload schema';
