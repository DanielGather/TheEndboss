# PRD – Patchnotes im Spiel

**Projekt:** TheEndboss (Godot 4.7, `neues-spiel/`)
**Art:** Kleines Feature, nur lokal.
**Stand:** 01.11.2026 · Version 1.0
**Baut auf:** `PRD_Statistik_Bestzeiten.md` (Versionsnummer, `build_info_adapter.gd`, Versions-Label in der Kopfzeile)

---

## 1. Ziel

Tester bekommen Updates still über die itch-App. Damit sie sehen, was neu ist, zeigt das Spiel nach einem Update **einmal automatisch** die Patchnotes der neuen Version. Danach sind alle Patchnotes jederzeit wieder aufrufbar. Die Notizen schreibe ich nur an einer Stelle: `CHANGELOG.md`.

## 2. Anforderungen

### A1 – Changelog-Datei
- Neue Datei `neues-spiel/CHANGELOG.md`, neueste Version oben. Format (fest):
  ```
  # Patchnotes

  ## 0.1.1 – 02.11.2026
  - Neu: Bestzeiten in der Boss-Auswahl
  - Geändert: Schild-Phasen bei 75/50/25 %
  - Behoben: Absturz beim Aufgeben im Dungeon

  ## 0.1.0 – 01.11.2026
  - Erste Testversion
  ```
- Eine Überschrift `## <Version> – <Datum>` je Version, darunter Stichpunkte mit `- `. Andere Zeilen werden ignoriert.
- **Export:** `.md`-Dateien exportiert Godot nicht von selbst. Im Preset „Windows Desktop“ `include_filter` auf `CHANGELOG.md` setzen. Abnahme prüft, dass der Text im Release-Build ankommt.
- Ersteintrag für `0.1.0` anlegen (Inhalt: „Erste Testversion“) und für die aktuelle Version die Änderungen seit 0.1.0 aus dem Git-Log in Klartext zusammenfassen (für Spieler formuliert, keine Klassennamen).

### A2 – Parser (domain)
- `src/domain/changelog.gd` (`class_name Changelog`), reine Logik ohne Dateizugriff (Regel 5): `static func parse(text: String) -> Changelog`.
- Ergebnis: geordnete Liste von `ChangelogEntry` (`version: String`, `date_text: String`, `lines: Array[String]`).
- `get_entries_newer_than(version: String) -> Array[ChangelogEntry]`: alle Einträge mit Version > übergebene, neueste zuerst.
- Versionsvergleich semantisch (`0.1.10` > `0.1.9`) in eigener kleiner Klasse `GameVersion` (`parse`, `compare`); ungültige Versionen lehnt `parse` mit `Outcome.failure` ab.
- Fehlerhafte oder leere Datei: leerer Changelog, kein Absturz.

### A3 – Zuletzt gesehene Version merken
- **Nicht im Spielstand** (kein neues Schema). Eigene kleine Datei `user://settings.cfg` (Godot `ConfigFile`), Schlüssel `last_seen_version`.
- Zugriff nur über einen Adapter `src/adapters/local_settings_repository.gd` (Regel 3), mit Basisklasse wie bei `SaveRepository`, damit Tests in ein Temp-Verzeichnis schreiben.
- Laden der Changelog-Datei (`res://CHANGELOG.md`) ebenfalls über einen Adapter.

### A4 – Automatisch nach Update anzeigen
Beim Start, nachdem der Spielstand geladen ist:
- **Erster Start überhaupt** (kein `last_seen_version`): nichts anzeigen, aktuelle Version speichern.
- **Gleiche Version:** nichts tun.
- **Neuere Version als gespeichert:** Dialog „Neu in Version X“ mit allen Einträgen zwischen gespeicherter und aktueller Version (neueste oben). Nach „OK“ aktuelle Version speichern.
- **Ältere Version als gespeichert** (Downgrade): nichts anzeigen, gespeicherte Version unverändert lassen.
- Gibt es für die aktuelle Version keinen Eintrag, kein Dialog, Version trotzdem speichern.
- Die Entscheidung (anzeigen ja/nein, welche Einträge) trifft eine `plan_*`-Funktion in der Domain, der Autoload/die Hauptszene führt aus.

### A5 – Jederzeit aufrufbar
- Klick auf das bestehende Versions-Label in der Kopfzeile öffnet denselben Dialog mit **allen** Einträgen (scrollbar).
- Dialog als wiederverwendbare Szene in `src/ui/` (z. B. `patch_notes_dialog.tscn`), Texte (Titel, Button) in einer Config-Resource (Regel 8). Anzeige mit `RichTextLabel`, Version als Überschrift, Stichpunkte als Liste.

### A6 – release.bat
Wird **nicht** von Claude Code geändert. (Prüfung, ob für die Version ein Changelog-Eintrag existiert, hat das Release-Skript bereits.)

## 3. Nicht Teil dieses PRD
Patchnotes aus dem Internet laden, Pflicht-Update, itch.io-Devlog automatisch erzeugen, Mehrsprachigkeit.

## 4. Tests (GUT)
- `Changelog.parse`: mehrere Versionen, Stichpunkte, fremde Zeilen ignoriert, leere/kaputte Datei → leer.
- `GameVersion`: `0.1.10` > `0.1.9`, Gleichheit, ungültige Eingabe abgelehnt.
- Plan-Logik A4: erster Start, gleiche Version, Update über mehrere Versionen (zeigt alle dazwischen), Downgrade, fehlender Eintrag.
- Settings-Adapter: schreiben/lesen im Temp-Verzeichnis, fehlende Datei = keine Version.

## 5. Abnahme
- `powershell -File tools/check.ps1` grün.
- Release-Export, Version auf 0.1.1 setzen, Spiel starten (gespeichert war 0.1.0): Dialog zeigt die 0.1.1-Notizen genau einmal, beim zweiten Start nicht mehr.
- Im **Release-Build** (nicht nur im Editor) erscheint der Text, `CHANGELOG.md` ist also mit exportiert.
- Klick auf das Versions-Label zeigt alle Patchnotes.
- Abweichung von TheIdle in `docs/migration/NOTES.md` vermerken.
