create extension if not exists pgcrypto;

create table public.sports (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  slug text not null unique,
  created_at timestamptz not null default timezone('utc', now())
);

create table public.tricks (
  id uuid primary key default gen_random_uuid(),
  sport_id uuid not null references public.sports(id) on delete cascade,
  name text not null,
  slug text not null unique,
  category text not null,
  difficulty int not null check (difficulty between 1 and 3),
  description text not null,
  created_at timestamptz not null default timezone('utc', now())
);

create table public.trick_prereqs (
  trick_id uuid not null references public.tricks(id) on delete cascade,
  prereq_id uuid not null references public.tricks(id) on delete cascade,
  created_at timestamptz not null default timezone('utc', now()),
  primary key (trick_id, prereq_id),
  check (trick_id <> prereq_id)
);

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  username text not null unique,
  avatar_url text,
  created_at timestamptz not null default timezone('utc', now())
);

create table public.trick_attempts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  trick_id uuid not null references public.tricks(id) on delete cascade,
  video_url text not null,
  landed boolean not null default false,
  notes text,
  created_at timestamptz not null default timezone('utc', now())
);

create table public.user_trick_unlocks (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  trick_id uuid not null references public.tricks(id) on delete cascade,
  unlocked_at timestamptz not null default timezone('utc', now()),
  attempt_id uuid references public.trick_attempts(id) on delete set null,
  unique (user_id, trick_id)
);

create table public.follows (
  follower_id uuid not null references public.profiles(id) on delete cascade,
  following_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default timezone('utc', now()),
  primary key (follower_id, following_id)
);

create table public.comments (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  attempt_id uuid not null references public.trick_attempts(id) on delete cascade,
  body text not null,
  created_at timestamptz not null default timezone('utc', now())
);

create table public.likes (
  user_id uuid not null references public.profiles(id) on delete cascade,
  attempt_id uuid not null references public.trick_attempts(id) on delete cascade,
  created_at timestamptz not null default timezone('utc', now()),
  primary key (user_id, attempt_id)
);

insert into storage.buckets (id, name, public)
values ('attempt-videos', 'attempt-videos', false)
on conflict (id) do update
set name = excluded.name,
    public = excluded.public;

create function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, username)
  values (
    new.id,
    new.raw_user_meta_data ->> 'username'
  );

  return new;
end;
$$;

create trigger on_auth_user_created
after insert on auth.users
for each row execute procedure public.handle_new_user();

alter table public.sports enable row level security;
alter table public.tricks enable row level security;
alter table public.trick_prereqs enable row level security;
alter table public.profiles enable row level security;
alter table public.trick_attempts enable row level security;
alter table public.user_trick_unlocks enable row level security;
alter table public.follows enable row level security;
alter table public.comments enable row level security;
alter table public.likes enable row level security;

create policy "sports are readable by everyone"
on public.sports
for select
using (true);

create policy "tricks are readable by everyone"
on public.tricks
for select
using (true);

create policy "trick prereqs are readable by everyone"
on public.trick_prereqs
for select
using (true);

create policy "profiles are readable by everyone"
on public.profiles
for select
using (true);

create policy "profile owners can update themselves"
on public.profiles
for update
using (auth.uid() = id)
with check (auth.uid() = id);

create policy "attempts are readable by everyone"
on public.trick_attempts
for select
using (true);

create policy "attempt owners can insert"
on public.trick_attempts
for insert
to authenticated
with check (auth.uid() = user_id);

create policy "attempt owners can update"
on public.trick_attempts
for update
to authenticated
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

create policy "attempt owners can delete"
on public.trick_attempts
for delete
to authenticated
using (auth.uid() = user_id);

create policy "unlocks are readable by everyone"
on public.user_trick_unlocks
for select
using (true);

create policy "unlock owners can insert"
on public.user_trick_unlocks
for insert
to authenticated
with check (auth.uid() = user_id);

create policy "follows are readable by everyone"
on public.follows
for select
using (true);

create policy "users can follow from their own profile"
on public.follows
for insert
to authenticated
with check (auth.uid() = follower_id);

create policy "users can unfollow from their own profile"
on public.follows
for delete
to authenticated
using (auth.uid() = follower_id);

create policy "comments are readable by everyone"
on public.comments
for select
using (true);

create policy "comment owners can insert"
on public.comments
for insert
to authenticated
with check (auth.uid() = user_id);

create policy "comment owners can update"
on public.comments
for update
to authenticated
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

create policy "comment owners can delete"
on public.comments
for delete
to authenticated
using (auth.uid() = user_id);

create policy "likes are readable by everyone"
on public.likes
for select
using (true);

create policy "users can like from their own profile"
on public.likes
for insert
to authenticated
with check (auth.uid() = user_id);

create policy "users can unlike from their own profile"
on public.likes
for delete
to authenticated
using (auth.uid() = user_id);
