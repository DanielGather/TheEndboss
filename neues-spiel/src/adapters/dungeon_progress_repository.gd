@abstract class_name DungeonProgressRepository
extends RefCounted
## Schnittstelle zu einem entfernten Speicher für den Dungeon-Fortschritt (Regel 3,
## PRD_Dungeon_Skalierung 13.3): Heute liegt der Fortschritt im lokalen Spielstand
## (`SaveData.dungeon_progress`); diese Schnittstelle ist der Anschluss für Supabase (Tabelle
## `dungeon_progress`, `supabase/migrations/`). Der Rest des Spiels kennt nur sie. Beide Funktionen
## werfen nie: Ein Fehler ist ein `Outcome.failure()` mit Code.

## Liest den Fortschritt des Spielers. Erfolg ist ein `LoadedDungeonProgress`.
@abstract func load_progress() -> Outcome

## Schreibt den Fortschritt eines Dungeons. Erfolg: `Outcome.success()`.
@abstract func save_entry(dungeon_id: String, entry: DungeonProgressEntry) -> Outcome
