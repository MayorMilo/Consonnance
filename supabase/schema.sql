-- Enable UUID extension
create extension if not exists "uuid-ossp";

-- Users
create table users (
  id uuid primary key references auth.users(id) on delete cascade,
  username text unique not null,
  display_name text not null,
  avatar_url text,
  spotify_connected boolean default false,
  apple_music_connected boolean default false,
  invite_code text unique not null,
  created_at timestamptz default now()
);
alter table users enable row level security;
create policy "Users can read all profiles" on users for select using (true);
create policy "Users can update own profile" on users for update using (auth.uid() = id);
create policy "Users can insert own profile" on users for insert with check (auth.uid() = id);

-- Tracks (denormalized cache)
create table tracks (
  id text primary key, -- Spotify/Apple Music track ID
  title text not null,
  artist text not null,
  album_title text not null,
  artwork_url text,
  platform text not null check (platform in ('spotify', 'apple_music')),
  duration_ms integer,
  updated_at timestamptz default now()
);
alter table tracks enable row level security;
create policy "Tracks are publicly readable" on tracks for select using (true);
create policy "Authenticated users can upsert tracks" on tracks for insert with check (auth.uid() is not null);
create policy "Authenticated users can update tracks" on tracks for update using (auth.uid() is not null);

-- Now Playing
create table now_playing (
  id uuid primary key default uuid_generate_v4(),
  user_id uuid not null references users(id) on delete cascade,
  track_id text not null references tracks(id),
  progress_ms integer,
  is_playing boolean default true,
  updated_at timestamptz default now(),
  unique(user_id)
);
alter table now_playing enable row level security;
create policy "Friends can read now_playing" on now_playing for select using (true); -- tighten with friendship check
create policy "Users can upsert own now_playing" on now_playing for all using (auth.uid() = user_id);

-- Top Tracks
create table top_tracks (
  id uuid primary key default uuid_generate_v4(),
  user_id uuid not null references users(id) on delete cascade,
  track_id text not null references tracks(id),
  rank integer not null,
  week_of text not null, -- e.g. "2024-W23"
  unique(user_id, rank, week_of)
);
alter table top_tracks enable row level security;
create policy "Friends can read top_tracks" on top_tracks for select using (true);
create policy "Users can upsert own top_tracks" on top_tracks for all using (auth.uid() = user_id);

-- Friendships (bidirectional — both directions inserted)
create table friendships (
  id uuid primary key default uuid_generate_v4(),
  requester_id uuid not null references users(id) on delete cascade,
  addressee_id uuid not null references users(id) on delete cascade,
  status text default 'accepted' check (status in ('accepted')),
  created_at timestamptz default now(),
  unique(requester_id, addressee_id)
);
alter table friendships enable row level security;
create policy "Users can see their friendships" on friendships for select using (
  auth.uid() = requester_id or auth.uid() = addressee_id
);
create policy "Users can add friends" on friendships for insert with check (auth.uid() = requester_id);

-- Helper RPC: get all friends of a user
create or replace function get_friends(user_id_param uuid)
returns setof users
language sql security definer as $$
  select u.* from users u
  where u.id in (
    select case
      when requester_id = user_id_param then addressee_id
      else requester_id
    end
    from friendships
    where (requester_id = user_id_param or addressee_id = user_id_param)
      and status = 'accepted'
  );
$$;
