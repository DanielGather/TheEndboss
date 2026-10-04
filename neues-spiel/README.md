# TheEndboss

TheEndboss ist ein Spiel in Godot 4.7 (GDScript, reines 2D, Renderer GL Compatibility) mit Schmelze, Schmiede, Dungeon, Boss-Kampf, Charakter und Profil – kein Idle-Spiel. Hergestellt wird auf Knopfdruck, Echtzeit gibt es nur im Dungeon und im Boss-Kampf. Es entsteht als Neuimplementierung von Teilen des TypeScript-Spiels TheIdle.

Das TypeScript-Projekt unter `C:\Programmieren\Privat\TheIdle` ist die **Referenz** für Verhalten, Config-Werte, Fehlercodes und Tests. Es wird hier nur gelesen. Regeln, Ordnerstruktur und Arbeitsweise stehen in [`CLAUDE.md`](CLAUDE.md), der Fahrplan in [`docs/migration/PLAN.md`](docs/migration/PLAN.md), bewusste Abweichungen in [`docs/migration/NOTES.md`](docs/migration/NOTES.md).

**Stand:** Phase 0 bis 4 abgeschlossen (4a Handwerk und Beute, 4b Spielstand), Phase 5 (erste spielbare Scheibe) offen. Es gibt noch keine Spielszene.

## Voraussetzungen

- **Godot 4.7.2 stable**. `godot --version` muss `4.7.2.stable` melden. Liegt die Konsolen-Variante nicht im `PATH`, die Umgebungsvariable `GODOT_BIN` auf die `.exe` setzen (PowerShell: `$env:GODOT_BIN = "C:\Godot\Godot_v4.7.2-stable_win64_console.exe"`).
- **git**.
- **Python mit gdtoolkit** für `gdformat` und `gdlint`: `pip install gdtoolkit`.
- **Windows PowerShell 5.1** für die Skripte in `tools/`.

Das Godot-Projekt liegt im Ordner `neues-spiel/` (dort ist `project.godot`). Das Git-Root ist eine Ebene darüber. Alle Befehle unten im Ordner `neues-spiel/` ausführen.

## Start

```
godot --path .
```

Das funktioniert erst ab Phase 5, vorher bricht Godot mit „no main scene defined" ab. Zum Bearbeiten im Editor: `godot --editor --path .`.

## Tests und Prüfung

Alle Tests (GUT, headless):

```
powershell -File tools/run_tests.ps1
```

Der Runner importiert das Projekt, führt GUT aus und liefert auch dann einen Exit-Code ungleich 0, wenn ein Skript nicht lädt (Exit 2), weil GUT ein Skript mit Parse-Fehler sonst fälschlich als grün meldet.

Vor jedem Commit alles prüfen (`gdformat --check`, `gdlint`, Tests; bricht beim ersten Fehler ab):

```
powershell -File tools/check.ps1
```

Fehlerhaftes Format korrigiert `gdformat src tests`.
