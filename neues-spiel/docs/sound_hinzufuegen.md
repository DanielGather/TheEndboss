# Sound hinzufügen

Ein neuer Sound ist ein Eintrag in `src/config/audio/audio_config.tres`, ohne Code. Die Technik dahinter (Kanäle, Stimmen-Begrenzung, Lautstärkeregler) steht in `docs/PRD_Sound_System.md`.

## Einen Sound zu einem vorhandenen Ereignis eintragen

1. **Datei kopieren.** Aus `SoundEffekte/_Auswahl_Spiel_Godot/` in den passenden Ordner unter `assets/audio/`:
   `ambience/` (Loops je Bildschirm), `spells/` (Zauber, Level-up), `hits/` (Treffer), `player/` (Spieler), `monsters/` (Gegner, Bosse), `ui/` (Knöpfe, Fenster, Inventar). Kurze Effekte als `.wav`, Loops als `.ogg`. `SoundEffekte/` selbst ist aus Git und Import ausgeschlossen und bleibt nur Quelle.
2. **Loops: Import-Tab.** Datei im Godot-Editor markieren, im Reiter „Import“ `Loop` einschalten, „Neu importieren“. Bei kurzen Effekten bleibt `Loop` aus.
3. **In die Config eintragen.** `audio_config.tres` im Inspector öffnen:
   - Ereignis: unter `Ereignisse` den Eintrag des Ereignisses (zum Beispiel `UI_CONFIRM`) aufklappen und die Datei in `streams` ziehen. Mehrere Dateien sind Varianten: Es wird zufällig gewählt, nie zweimal dieselbe hintereinander.
   - Ambiente: unter `Ambiente` den Eintrag des Bildschirms (`WORKSHOP`, `JEWELER`, `DUNGEON`, `BOSS_WARLOCK`, `BOSS_DEATHKNIGHT`, `BOSS_ARCHIVIST`, `BOSS_ARCHIVIST_DARK`) aufklappen und die Datei in `stream` ziehen.
4. **Einstellen.** Pro Ereignis: `bus` (Kanal `SFX` oder `UI`), `volume_db` (Grundlautstärke, negativ = leiser), `pitch_min`/`pitch_max` (zufällige Tonhöhe, zum Beispiel 0,92 bis 1,08), `max_voices` (wie viele gleichzeitig), `min_interval_ms` (Mindestabstand zwischen zwei Starts), `priority` und `when_full` (was bei vollen Stimmen passiert), `max_length_ms` und `fade_out_ms` (zu lange Dateien abschneiden und ausblenden). Bei häufigen Ereignissen (Treffer, Tod) `max_voices` klein halten (zum Beispiel 4), sonst wird es Lärm-Brei.
5. **Lizenz eintragen.** Eine Zeile in `docs/asset-lizenzen.md`, Abschnitt „Sounds“ (Quelle und Lizenz, sonst `ungeklärt`).
6. **Prüfen.** `powershell -File tools/run_tests.ps1`: `AudioConfig.validate()` meldet doppelte Ereignisse und ungültige Werte.

`audio_config.enabled` ist der Hauptschalter: Aus = das Spiel läuft ohne jeden Ton.

## Ein neues Ereignis anlegen

1. Enum-Eintrag in `src/domain/audio/sound_event.gd` (`SoundEvent.Id`) **am Ende der Liste** ergänzen (die `.tres` speichern die Zahl).
2. Aufrufstelle im Feature: dort, wo das Ereignis ohnehin schon entschieden wird (Signal oder Ausführungsschritt), nie in der Domain: `AudioService.play(SoundEvent.Id.MEIN_EREIGNIS)`. Ohne Datei in der Config bleibt der Aufruf still.
3. Eintrag in `audio_config.tres` anlegen (neues Element in `events`, `event` wählen, `bus` setzen) und wie oben eine Datei eintragen.
4. Gehört ein Ereignis zu einem Bildschirm mit eigenem Ambiente: `AmbienceScene.Id` ergänzen und `AudioService.set_ambience(...)` beim Öffnen und Schließen aufrufen.
