-- Spusť jednou v Supabase: SQL Editor -> New query -> Run.
-- Tento soubor je pro NOVOU instalaci. Pro už existující databázi použij supabase/migration-001-mode.sql.
create table if not exists public.jarov_leaderboard (
  player_id uuid not null,
  mode text not null default 'normal' check (mode in ('normal', 'winter')),
  nickname text not null check (char_length(nickname) between 2 and 16),
  score integer not null check (score between 0 and 10000),
  updated_at timestamptz not null default now(),
  primary key (player_id, mode)
);

create index if not exists jarov_leaderboard_order_idx
  on public.jarov_leaderboard (mode, score desc, updated_at asc);

alter table public.jarov_leaderboard enable row level security;
revoke all on public.jarov_leaderboard from anon, authenticated;
grant all on public.jarov_leaderboard to service_role;

create or replace function public.submit_leaderboard_score(
  p_player_id uuid,
  p_nickname text,
  p_score integer,
  p_mode text default 'normal'
) returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  saved_score integer;
  saved_nickname text;
  player_rank bigint;
begin
  if p_mode is null or p_mode not in ('normal', 'winter') then
    raise exception 'Neplatný režim';
  end if;
  if p_nickname is null or char_length(btrim(p_nickname)) < 2 or char_length(btrim(p_nickname)) > 16 then
    raise exception 'Neplatná přezdívka';
  end if;
  if p_score is null or p_score < 0 or p_score > 10000 then
    raise exception 'Neplatné skóre';
  end if;

  insert into public.jarov_leaderboard as current_row(player_id, mode, nickname, score, updated_at)
  values (p_player_id, p_mode, btrim(p_nickname), p_score, now())
  on conflict (player_id, mode) do update
    set nickname = excluded.nickname,
        score = greatest(current_row.score, excluded.score),
        updated_at = case
          when excluded.score > current_row.score then now()
          else current_row.updated_at
        end;

  select score, nickname into saved_score, saved_nickname
    from public.jarov_leaderboard where player_id = p_player_id and mode = p_mode;

  select position into player_rank from (
    select player_id, row_number() over (order by score desc, updated_at asc, nickname asc) as position
    from public.jarov_leaderboard
    where mode = p_mode
  ) ranked where player_id = p_player_id;

  return jsonb_build_object('score', saved_score, 'nickname', saved_nickname, 'rank', player_rank, 'mode', p_mode);
end;
$$;

create or replace function public.get_public_leaderboard(p_mode text default 'normal')
returns jsonb
language sql
security definer
set search_path = public
as $$
  select jsonb_build_object(
    'mode', p_mode,
    'top', coalesce((
      select jsonb_agg(jsonb_build_object('nickname', nickname, 'score', score)
                       order by score desc, updated_at asc, nickname asc)
      from (
        select nickname, score, updated_at
        from public.jarov_leaderboard
        where mode = p_mode
        order by score desc, updated_at asc, nickname asc
        limit 20
      ) top_rows
    ), '[]'::jsonb),
    'updatedAt', now()
  );
$$;

revoke all on function public.submit_leaderboard_score(uuid, text, integer, text) from public, anon, authenticated;
revoke all on function public.get_public_leaderboard(text) from public, anon, authenticated;
grant execute on function public.submit_leaderboard_score(uuid, text, integer, text) to service_role;
grant execute on function public.get_public_leaderboard(text) to service_role;
