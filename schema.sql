-- Run this once in Supabase > SQL Editor (new project)

create extension if not exists pgcrypto;

create table if not exists boards (
  code text primary key check (code ~ '^[A-Z0-9]{5}$'),
  name text not null check (char_length(name) between 1 and 80),
  created_at timestamptz not null default now()
);

create table if not exists responses (
  id uuid primary key default gen_random_uuid(),
  board_code text not null references boards(code) on delete cascade,
  question_id text not null,
  body text not null check (char_length(body) between 1 and 300),
  tag text,                       -- Start/Stop/Continue or Learn/Try/Lead
  is_anonymous boolean not null default false,
  author_name text,               -- NULL when anonymous (nothing identifying is stored)
  created_at timestamptz not null default now(),
  constraint anon_has_no_name check (
    (is_anonymous and author_name is null) or
    (not is_anonymous and author_name is not null and char_length(author_name) between 1 and 60)
  )
);
create index if not exists responses_board_idx on responses(board_code, question_id);

create table if not exists reactions (
  id uuid primary key default gen_random_uuid(),
  board_code text not null references boards(code) on delete cascade,
  response_id uuid not null references responses(id) on delete cascade,
  kind text not null check (kind in ('clap','heart','star','metoo')),
  voter_id uuid not null default auth.uid(),   -- Supabase anonymous-auth user; only on reactions, never on posts
  created_at timestamptz not null default now(),
  unique (response_id, voter_id)               -- one reaction per person per answer, enforced by the database
);
create index if not exists reactions_board_idx on reactions(board_code);
alter table reactions replica identity full;   -- so live DELETE (un-react) events reach every screen

-- Row level security: anyone can read; posts and boards are insert-only.
-- Reactions need a (silent) anonymous sign-in and can only be added/removed by their own voter.
-- IMPORTANT: Supabase Dashboard > Authentication > Sign In / Providers > enable "Allow anonymous sign-ins".
alter table boards enable row level security;
alter table responses enable row level security;
alter table reactions enable row level security;

create policy "read boards" on boards for select using (true);
create policy "create boards" on boards for insert with check (true);
create policy "read responses" on responses for select using (true);
create policy "add responses" on responses for insert with check (true);
create policy "read reactions" on reactions for select using (true);
create policy "add reactions" on reactions for insert to authenticated with check (voter_id = auth.uid());
create policy "remove own reactions" on reactions for delete to authenticated using (voter_id = auth.uid());

-- Realtime (live walls + presenter mode)
alter publication supabase_realtime add table responses;
alter publication supabase_realtime add table reactions;
