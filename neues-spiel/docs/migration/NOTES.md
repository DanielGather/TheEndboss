# Bewusste Abweichungen vom Referenzprojekt

Hier steht, wo das Godot-Projekt bewusst anders ist als das TypeScript-Referenzprojekt (`C:\Programmieren\Privat\TheIdle`), und warum. Regel 11 in `CLAUDE.md`: Verhalten, Config-Werte, Fehlercodes und Kommentare werden 1:1 übernommen, alles andere gehört hierher.

Eintragsform:

```
## <Thema> (Phase N)
**Referenz:** was das Referenzprojekt tut
**Hier:** was das Godot-Projekt stattdessen tut
**Warum:** Begründung
```

## Abweichungen im Spielcode

Noch keine. Die in `PLAN.md` als „Vorschlag" markierten Entscheidungen (Tabelle „Offene Entscheidungen") landen hier, sobald sie getroffen sind.

## Werkzeug und Projekteinstellungen (Phase 0)

Das sind keine Abweichungen im Spielverhalten, aber Festlegungen und Eigenheiten, die man später sonst suchen würde.

- **gdformat schreibt unter Windows CRLF.** Formatiert `gdformat` eine Datei um, steht danach CRLF im Arbeitsverzeichnis, obwohl `.editorconfig` LF verlangt. Im Repository landet trotzdem LF, weil `.gitattributes` `* text=auto eol=lf` setzt. Git meldet dabei einmalig „CRLF will be replaced by LF". Die Meldung ist harmlos. Eine Datei, die `gdformat` nicht ändert, bleibt unverändert.
- **gdtoolkit 4.5.0 versteht die Godot-4.7-Syntax, die wir bisher nutzen.** Geprüft am Smoke-Test: `Dictionary[String, int]` wird von `gdformat` und `gdlint` geparst. Sollte ein späteres Skript eine Syntax enthalten, die sie nicht lesen, wird es nicht verbogen, sondern hier eingetragen (Regel in `CLAUDE.md`).
- **GUT ist auf 9.6.1 gepinnt.** Beim Testlauf meldet GUT, dass 9.7.1 verfügbar ist. Ein Update ist eine eigene Änderung (Regel 7), nicht Teil des Grundgerüsts.
- **`.gitignore`:** Zusätzlich zu `.godot/` und `/android/` sind `*.translation` und `export_credentials.cfg` ausgeschlossen. `export_presets.cfg` bleibt bewusst versioniert, weil Phase 10 ein Windows-Export-Preset braucht und die Datei keine Zugangsdaten enthält (die stehen in `export_credentials.cfg`).
- **Renderer `gl_compatibility`** für das reine 2D-Spiel (größte Hardware-Reichweite). In Phase 9 neu bewerten.
- **Aus der alten `project.godot` nicht übernommen:** die 3D-Physik-Einstellung (Jolt) und der D3D12-Treiber. Beides ist für ein reines 2D-Spiel mit `gl_compatibility` ohne Wirkung. Das Icon (`icon.svg`) bleibt.
- **`godot --path .` startet noch nicht.** Es gibt bis Phase 5 keine Hauptszene, Godot beendet sich mit „no main scene defined". Geprüft wird bis dahin mit `--import` und `tools/check.ps1`.
- **Altbestand `scenes/` und `scripts/`:** `scenes/main.tscn` und `scripts/player.gd` stammen aus dem Vorgänger-Projekt „Neues Spiel" (ein Quadrat mit Pfeiltasten-Steuerung) und gehören nicht zur Zielstruktur. Sie sind nicht eingecheckt und nicht in `project.godot` eingebunden.

## Spielname (Phase 0)

**Referenz:** Das Spiel heißt TheIdle.
**Hier:** Das Spiel heißt TheEndboss (`config/name` in `project.godot`, bestimmt den Fenstertitel). Das Referenzprojekt behält seinen Namen, alle Verweise darauf bleiben unverändert.
**Warum:** Neuer Spielname. Der `user://`-Pfad ändert sich entsprechend (`%APPDATA%\Godot\app_userdata\TheEndboss`); Spielstände unter dem alten Namen gibt es noch nicht.
