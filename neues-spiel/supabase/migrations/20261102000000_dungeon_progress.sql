-- Fortschritt je Dungeon (PRD_Dungeon_Skalierung 13.3). Vorbereitet, noch nicht aktiv: Das Spiel
-- speichert den Fortschritt lokal im Spielstand (SaveData.dungeon_progress); diese Datei wird nicht
-- ausgeführt, bis ein Supabase-Adapter (SupabaseDungeonProgressRepository) wirklich angebunden wird.
--
-- Anti-Cheat (später, wichtig für Ranglisten): highest_cleared_tier wird clientseitig geschrieben
-- und ist manipulierbar. Sobald Ranglisten kommen, laufen Freischaltungen über eine Edge Function
-- mit Plausibilitätsprüfung.

create table public.dungeon_progress (
  user_id              uuid not null references auth.users(id) on delete cascade,
  dungeon_id           text not null,
  highest_cleared_tier int  not null default 0,
  last_selected_tier   int  not null default 1,
  updated_at           timestamptz not null default now(),
  primary key (user_id, dungeon_id)
);

alter table public.dungeon_progress enable row level security;

create policy "own dungeon progress" on public.dungeon_progress
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
