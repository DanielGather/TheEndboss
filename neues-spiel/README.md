# TheEndboss

TheEndboss ist ein Spiel in Godot 4.7 (GDScript, reines 2D, Renderer GL Compatibility) mit Schmelze, Schmiede, Dungeon, Boss-Kampf, Charakter und Profil – kein Idle-Spiel. Hergestellt wird auf Knopfdruck, Echtzeit gibt es nur im Dungeon und im Boss-Kampf. Es entsteht als Neuimplementierung von Teilen des TypeScript-Spiels TheIdle.

Das TypeScript-Projekt unter `C:\Programmieren\Privat\TheIdle` ist die **Referenz** für Verhalten, Config-Werte, Fehlercodes und Tests. Es wird hier nur gelesen. Regeln, Ordnerstruktur und Arbeitsweise stehen in [`CLAUDE.md`](CLAUDE.md), der Fahrplan in [`docs/migration/PLAN.md`](docs/migration/PLAN.md), bewusste Abweichungen in [`docs/migration/NOTES.md`](docs/migration/NOTES.md).

**Stand:** Phase 0 bis 5, 6a, 6b, 7a, 7b, 7c und 7d abgeschlossen (4a Handwerk und Beute, 4b Spielstand, 5a Zustand und Speichern mit den Autoloads `SaveService` und `GameState`, 5b Oberfläche der ersten Scheibe, 6a Schmiede, Charakter-Screen mit Werteübersicht und Profil, 6b Ausrüstungsraster mit Drag & Drop, Tooltip und Verbessern-Fenster, 7a Grundlage der Boss-Arena: Spielfigur, Arena im ganzen Fenster, 7b Angriffe der Spielfigur: Feuerball mit Dauerfeuer, Blink, Leben, Übungsziel im Debug-Build, 7c Boss Warlock: Wandern, Wut, Kontaktschaden, Lebensleisten (seine Angriffe sind später durch Arkankugel, Feuerwand und Strahlenkreuz ersetzt), 7d Kampfablauf: Tod der Figur, Ergebnis-Bildschirm mit Wiederholen und Zurück, Beute-Auswahl, Boss-Zähler im Profil). Spielbar sind Schmelze und Schmiede, der Charakter-Screen zeigt die Werte und beide Raster (Items ziehen, mit R drehen, per Rechtsklick wählen und verbessern), das Profil die Account-Stats und „Fortschritt zurücksetzen“. Der Knopf „Boss“ öffnet die Boss-Arena im ganzen Fenster: Die Spielfigur läuft mit WASD oder den Pfeiltasten (Tempo aus den Charakterwerten), Esc führt zurück, im Debug-Build zeigt H Hitbox, Körpermitte und Mündungspunkt. Linksklick (gehalten = Dauerfeuer) wirft Feuerbälle zur Maus, die Leertaste blinkt in die gehaltene Richtung. In der Arena steht der Warlock (Kontakt, Arkankugel, Feuerwand und Strahlenkreuz verletzen die Figur, der Feuerball trifft ihn); der Kampf endet mit dem Sieg (Boss 0 Leben) oder der Niederlage (Figur 0 Leben, `death`-Clip), danach erscheint der Ergebnis-Bildschirm mit der Beute-Auswahl nach einem Sieg, „Wiederholen“ und „Zurück“. Das Ergebnis (Schaden, Versuch, Sieg) wird erst am Ende gebucht und gespeichert. Die Hauptszene hat Navigation, Loot-Fenster, gibt das Gesamtlevel in der Kopfzeile an und hat im Debug-Build einen Item-Geber für Erze und Barren. Der Dungeon zeigt „Kommt später.“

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

Startet die Hauptszene (`src/features/main/main.tscn`) im Vollbild; F11 oder Alt+Enter schalten zwischen Vollbild und Fenster um. Der Spielstand liegt in `savegame.json` unter `%APPDATA%\Godot\app_userdata\TheEndboss\`. Zum Bearbeiten im Editor: `godot --editor --path .`.

**Boss-Arena (ab 7a, Angriffe ab 7b, Warlock ab 7c):** Der Knopf „Boss“ öffnet die Arena im ganzen Fenster. Bewegen mit WASD oder den Pfeiltasten, Esc führt zurück. **Linksklick** wirft Feuerbälle zur Maus (gehalten = Dauerfeuer, das Fadenkreuz ersetzt den Mauszeiger), die **Leertaste** blinkt 250 Einheiten in die gehaltene Richtung (kurz unverwundbar). Schaden, Krit, Abklingzeit (beide Fähigkeiten), Leben, Regeneration, Lebensraub und Tempo kommen aus den Charakterwerten, also aus der Ausrüstung im aktiven Raster. H zeigt im Debug-Build (Start über `godot`, nicht im exportierten Spiel) Hitbox, Körpermitte, Mündungspunkt und die Trefferkreise der Feuerbälle. In der Arena steht der **Warlock** (100 Leben, Lebensleiste über ihm): Er wandert und bremst vor dem Zauber und greift mit drei Angriffen an: die **Arkankugel** (alle 2 s eine lila-blaue Kugel auf deine Position, 15 Schaden, von Anfang an), ab 75 % Leben die **Feuerwand** (eine Wand fährt von links oder rechts über die ganze Arena, 40 Schaden, ausweichen nur mit Blink) und das **Strahlenkreuz** (er teleportiert in die Mitte, vier Strahlen drehen sich 6 s um ihn, 20 Schaden); bei 30 % Leben wird er wütend (alle Angriffe frei, Abklingzeiten ×0,6, schnellerer Zauber, er selbst 2,5-mal so schnell). Während Feuerwand und Strahlenkreuz schießt er keine Kugeln (in der Wut dürfen sich Wand und Kreuz überschneiden), danach gibt es 3 s Pause zum Schießen. Im Debug-Build lösen die Tasten 7 (Kugel), 8 (Wand), 9 (Strahlenkreuz) und 0 (Wut) oder kleine Knöpfe unten rechts die Angriffe sofort aus; im Pausenmenü erklärt „Boss-Regeln“ alles; Berührung kostet 10 Leben und macht 1 s unverwundbar, seine Angriffe verletzen auch dann. Jeder Feuerball, der die Arena verlässt, heilt ihn um 2 %; bei 0 Leben spielt er seinen Tod. **Kampfablauf (7d):** Bei 0 Leben des Boss ist der Kampf gewonnen, bei 0 Leben der Figur verloren (die Figur spielt ihren Tod); danach ist die Eingabe gesperrt, und nach 1,2 s erscheint der Ergebnis-Bildschirm. Nach einem Sieg wählt man eines von zwei Beuteteilen, das ins Lager kommt (bei vollem Lager bleibt die Auswahl mit einer Meldung offen; wer den Bildschirm verlässt, verliert sie). „Wiederholen“ beginnt einen frischen Kampf, „Zurück“ (und Esc) führt zur Hauptszene. Schaden, Versuch und Sieg werden erst beim Ergebnis gebucht und gespeichert (das Profil zeigt Boss-Versuche und -Siege): Ein Absturz oder Esc mitten im Kampf verliert nur diesen Kampf. Unten am Bildschirm steht der Hinweis „Linksklick = Feuerball, Leertaste = Blink“ (die Tasten aus der InputMap). Über der Figur steht ihre Lebensleiste, `H` zeigt im Debug-Build auch alle Hitboxen des Warlock. Ohne Boss (Release-Test ohne `boss_scene`) steht im Debug-Build ein **Übungsziel** (roter Kreis) in der Arena, mit einer Anzeige oben links: Leben des Ziels, Treffer und Krit, letzter und gesamter Schaden, Abklingzeiten, Leben der Spielfigur. Die Tasten sind Actions der InputMap in `project.godot` (`move_*`, `blink`, `fire`, `debug_toggle`). Die Bilder liegen in `assets/charakter/wizard/` und `assets/boss/`, Maße und Bildzuordnung in `docs/sprites.md`.

## Bild einer Szene (Layout prüfen)

```
godot --path . -s res://tools/screenshot.gd -- res://src/features/main/main.tscn main.png 1280x720 rich
```

Ohne `--headless` (ein Fenster öffnet sich kurz). Argumente nach `--`: Szene, Zieldatei (nur im Temp-Ordner, ein Name ohne Ordner landet in `%TEMP%/theendboss_screenshots/`), optional `BreitexHöhe` (Standard 1920x1080), der Spielstand-Zustand `new`, `rich` oder `damaged` und das Wort `start` (ruft `GameState.start()` auf, für einzelne Panels; die Hauptszene startet das Spiel selbst). Das Skript verdrahtet den Autoloads eine eigene Spielstand-Datei im Temp-Ordner; der echte Spielstand wird nie berührt.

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

Fehlerhaftes Format korrigiert `powershell -File tools/format.ps1` (ruft `gdformat src tests` auf und stellt danach LF-Zeilenenden her; `gdformat` allein schreibt unter Windows CRLF).
