@abstract class_name SaveRepository
extends RefCounted
## Schnittstelle zum Speicherort des Spielstands (Regel 3: der Rest des Spiels kennt nur diese
## Schnittstelle, nie `FileAccess` oder `user://`). In TheIdle speichert Supabase
## (`character_saves`); hier schreibt `LocalFileSaveRepository` eine Datei. Beschluss 18: Es gibt
## keinen Supabase-Adapter, das Projekt bleibt lokal. Der `SaveService` (Phase 5) ruft das
## Repository nach jeder Spieleraktion auf, ein Test bekommt eine Fälschung dahinter.
##
## Beide Funktionen werfen nie: Ein Fehler ist ein `Outcome.failure()` mit einem `SAVE_*`-Code.
## Loggen übernimmt der Aufrufer (Regel 6).

## Wo der Spielstand liegt, als Text für die Anzeige (der Ladefehler-Dialog nennt den Pfad, damit
## der Spieler die Datei findet). Beim Datei-Adapter ist es der Pfad des Betriebssystems, nie
## `user://`: Die Oberfläche kennt weder das Dateisystem noch `user://` (Regel 3).
@abstract func get_location() -> String

## Schreibt den Spielstand. Erfolg: `Outcome.success()`. Fehlschlag: SAVE_WRITE_FAILED; der zuvor
## gespeicherte Spielstand bleibt dann unverändert.
@abstract func save_game(save_data: SaveData) -> Outcome

## Liest den Spielstand. Erfolg ist ein `LoadedSave`; gibt es noch keinen gespeicherten Spielstand,
## ist es ein neuer Charakter (`SaveData.create_new`, `is_new_character` = true). Fehlschlag:
## SAVE_READ_FAILED (nicht lesbar), SAVE_FILE_CORRUPT (kein gültiges Dokument) oder der Code von
## `SaveData.from_dict`. Eine beschädigte Datei wird nie überschrieben oder gelöscht.
@abstract func load_game(game_content: GameContent) -> Outcome

## Sichert die beschädigte Spielstand-Datei, damit ein neuer Charakter beginnen kann (Beschluss 29,
## "Neu anfangen" nach einem Ladefehler): Sie wird in `savegame.corrupt-<Zeit>.json` umbenannt, nie
## gelöscht und nie über eine frühere Sicherung geschrieben. `unix_time` ist die Zeit in Sekunden
## (UTC), sie kommt als Parameter, damit der Name testbar ist. Gibt es keine Datei, ist das ein
## Erfolg ohne Wirkung. Fehlschlag: SAVE_WRITE_FAILED; die Datei bleibt dann, wo sie war.
@abstract func set_aside_corrupt_save(unix_time: int) -> Outcome
