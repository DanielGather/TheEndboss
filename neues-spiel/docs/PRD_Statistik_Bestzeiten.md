# PRD – Statistik & Bestzeiten (Vorbereitung Rangliste)

**Projekt:** TheEndboss (Godot 4.7, `neues-spiel/`)
**Art:** Kleines Feature, nur lokal. Kein Server, keine Rangliste-UI, kein Steam.
**Stand:** 01.11.2026 · Version 1.0

---

## 1. Ziel

Später soll es eine Online-Rangliste geben (Steam). Dafür muss das Spiel **ab sofort** die nötigen Daten im Spielstand mitschreiben, weil sie sich nicht rückwirkend erzeugen lassen. Die ersten Tester (itch.io) sollen schon mitzählen.

Die Zeitmessung ist bereits richtig gebaut (Spielschleife mit `FrameDelta.cap_ms`, Pause hält den Baum an, Debug-Werkzeuge nur mit `OS.is_debug_build()`). Daran wird nichts geändert. Es fehlen nur die Daten.

## 2. Anforderungen

### A1 – Boss-Bestzeit
- `BossRecord` bekommt zusätzlich: `best_time_ms` (int, `-1` = noch kein Sieg), `best_time_at_unix` (int, Zeitpunkt des Sieges), `best_time_build` (String, Spielversion).
- Gemessen wird die **reine Kampfdauer** in Millisekunden: von `BossEncounter.start()` bis zur Entscheidung (`report_victory`). Nur die gedeckelten Deltas aus `run_frame_with_aim` während `Phase.RUNNING` zählen. Nachlauf, Ergebnisbildschirm und Pause zählen nicht.
- Die Kampfdauer zählt die Domain (z. B. `BossEncounter.advance_fight_time(delta_ms)` oder ein Feld dort), nicht die Szene (Regel 5).
- Bei einem Sieg: Ist die Zeit kleiner als `best_time_ms` (oder gibt es noch keine), werden alle drei Felder ersetzt. Niederlagen ändern die Bestzeit nie.
- `GameState.record_boss_result` bekommt die Kampfdauer als Parameter. Zeitpunkt und Build gibt der Aufrufer mit (keine `Time`/`ProjectSettings`-Aufrufe in `domain/`).
- Invariante in `BossRecord.create`: `best_time_ms == -1` genau dann, wenn `wins == 0`; sonst `best_time_ms > 0`.

### A2 – Dungeon-Bestwerte
- In `AccountStats`: `dungeon_best_survival_ms` (längste Laufzeit eines Dungeon-Laufs, `0` = noch keiner) und `dungeon_best_kills` (meiste Kills in einem Lauf).
- Gebucht am Laufende zusammen mit `record_combat_totals` aus dem `DungeonRun`-Ergebnis (`elapsed_seconds`, Kills). Nur Erhöhungen werden übernommen.

### A3 – Gesamtspielzeit
- In `AccountStats`: `play_time_ms` (int). Zählt **nur aktive Spielzeit in Boss-Arena und Dungeon** (dieselben gedeckelten Deltas, nicht in Pause, nicht im Menü).
- Wird nicht pro Frame gespeichert. Die Szene sammelt die Zeit und bucht sie am Ende eines Kampfes/Laufs (auch bei Aufgeben/Abbruch) über `GameState`.
- Zweck: Der Server kann später prüfen, ob eine Bestzeit zur Spielzeit passt.

### A4 – Spielversion
- `application/config/version` in `project.godot` auf `0.1.0` setzen.
- Ein Adapter (z. B. `src/adapters/build_info_adapter.gd`) liest die Version an einer Stelle aus (`ProjectSettings`, Regel 3).
- Die Version im Hauptmenü oder Profil klein anzeigen (z. B. „v0.1.0“), damit Tester sie bei Fehlermeldungen nennen können.

### A5 – Spielstand-Migration (wichtig)
- `SaveData.SCHEMA_VERSION` geht von 1 auf 2.
- `SaveDictReader` prüft die Version exakt und verlangt genau die bekannten Felder. Ohne Migration würde jeder bestehende Spielstand beim Laden als beschädigt beiseitegelegt. Das darf nicht passieren.
- Neuer Schritt vor dem Lesen: Ein Dokument mit `schema_version == 1` wird auf Version 2 gehoben. Neue Felder bekommen die Leerwerte (`best_time_ms = -1`, `best_time_at_unix = 0`, `best_time_build = ""`, Dungeon-Bestwerte `0`, `play_time_ms = 0`). Danach normaler Ablauf.
- Die Migration liegt in `domain/` als eigene Klasse (z. B. `SaveMigration`), damit spätere Versionen dort eine Stufe dazubekommen (1→2, 2→3, …).
- Nach dem ersten Speichern steht die Datei auf Version 2.

### A6 – Anzeige
- Boss-Auswahl (`boss_select_panel`): je Boss zusätzlich die Bestzeit, falls vorhanden (Format wie im Dungeon, `ElapsedTimeFormat`). Formattext in `boss_select_ui_config`.
- Profil (`account_stats_panel`): Gesamtspielzeit und Dungeon-Bestwerte.

## 3. Nicht Teil dieses PRD
Rangliste, Server/Supabase, Steam-Anbindung, Verschlüsselung des Spielstands, Spieler-ID, Plausibilitätsprüfungen.

## 4. Tests (GUT)
- `BossRecord`: erste Bestzeit nach Sieg; schnellere ersetzt, langsamere nicht; Niederlage ändert nichts; Invariante wird abgelehnt, wenn verletzt.
- Kampfdauer zählt nur in `RUNNING`, nicht im Nachlauf.
- `AccountStats`: Dungeon-Bestwerte nur nach oben, Spielzeit addiert.
- Migration: Ein echtes Version-1-Dokument (als Fixture in `tests/`) lädt fehlerfrei als Version 2 mit Leerwerten; `to_dict` schreibt Version 2; Round-Trip v2 → Dict → v2 ist gleich.
- `SaveDictReader`: unbekannte Version (z. B. 3) weiter mit `UNKNOWN_SAVE_SCHEMA_VERSION` abgelehnt.

## 5. Abnahme
- `powershell -File tools/check.ps1` grün.
- Mein bestehender Spielstand (`%APPDATA%\Godot\app_userdata\TheEndboss\savegame.json`) lädt nach dem Update mit allen Items; es entsteht **keine** `savegame.corrupt-*.json`.
- Nach einem Bosssieg steht die Bestzeit in der Boss-Auswahl und in der Speicherdatei.
- Export (Release) zeigt die Versionsnummer.
- Abweichungen von TheIdle in `docs/migration/NOTES.md` vermerken (TheIdle hat diese Felder nicht).
