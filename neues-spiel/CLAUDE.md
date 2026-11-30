# Coding Rules

Diese Regeln gelten für den gesamten Code in diesem Projekt (Godot 4.7, GDScript). Halte dich beim Schreiben und Ändern von Code an sie.

TheEndboss ist die Godot-Neuimplementierung des TypeScript-Spiels TheIdle (Referenz: `C:\Programmieren\Privat\TheIdle`). TheIdle ist die **Referenz** für Verhalten, Config-Werte, Fehlercodes und Tests – dort wird nichts geändert.

## Grundlagen

- Godot 4.7.2, GDScript, **statische Typisierung überall**: Variablen, Parameter, Rückgabewerte, `Array[T]`, `Dictionary[K, V]`. `untyped_declaration` steht in `project.godot` auf *Error*.
- Bezeichner Englisch, Kommentare und UI-Texte Deutsch. Dateien `snake_case.gd`, `class_name` in PascalCase, Konstanten und Enum-Werte `UPPER_SNAKE`, Signale in Vergangenheitsform (`level_changed`). Einrückung mit Tabs, Skripte UTF-8 ohne BOM.
- Formatieren: `powershell -File tools/format.ps1`, nicht `gdformat` direkt. Unter Windows schreibt `gdformat` CRLF, das Skript stellt danach LF ohne BOM her (das Repository ist überall LF).
- Vor jedem Commit: `powershell -File tools/check.ps1` (gdformat, gdlint, Tests). Nur Tests: `powershell -File tools/run_tests.ps1` (Befehl für Tests und Fehlerprüfung nach jeder Etappe). Der Runner importiert das Projekt (`godot --headless --path . --import`, meldet Parse-Fehler der Skripte), führt GUT headless aus und liefert auch dann Exit-Code ≠ 0, wenn ein Skript nicht lädt – GUT meldet ein Skript mit Parse-Error sonst fälschlich als grün.
- Godot-Binary: `godot` im PATH, alternativ Umgebungsvariable `GODOT_BIN`. Parst gdformat/gdlint eine neue Godot-Syntax nicht, wird das Skript nicht verbogen, sondern in `docs/migration/NOTES.md` vermerkt.
- Eingecheckt werden `.uid`- und `.import`-Dateien, nicht `.godot/`.

## Einrichtung auf einem neuen Rechner

Die Projekt-Skills liegen in `.claude/skills/` (`ui-ux-pro-max`, `godot-ui-containers`, `godot-ui-theming`) und laden sich beim Öffnen des Projekts von selbst. Installiert werden müssen nur die Werkzeuge:

- Godot 4.7.2 (`winget install GodotEngine.GodotEngine`), im PATH als `godot` oder über `GODOT_BIN`.
- Python 3 und `pip install gdtoolkit` (liefert `gdformat` und `gdlint`).
- Beim ersten Mal das Projekt importieren: `godot --headless --path . --import`, danach `powershell -File tools/check.ps1`.
- Zwei Dateien liegen im Google Drive des Nutzers und gehören nicht ins Repository: seine globale `CLAUDE.md` und sein Memory-Verzeichnis (`memory/`). Fehlen sie auf dem Rechner, sage dem Nutzer zu Beginn, wohin er sie legen soll:
  - Globale `CLAUDE.md` nach `%USERPROFILE%\.claude\CLAUDE.md` (bei vorhandener Datei zusammenführen, nicht überschreiben).
  - Der Inhalt von `memory/` (`MEMORY.md` und die Einzeldateien) nach `%USERPROFILE%\.claude\projects\<Wurzel des Git-Repositories, `:` und `\` durch `-` ersetzt>\memory\`, z. B. `C--Programmieren-Privat-TheEndboss` für den Klon in `C:\Programmieren\Privat\TheEndboss`. Liegt der Klon woanders, heißt der Ordner entsprechend anders.
- Das Referenzprojekt `C:\Programmieren\Privat\TheIdle` wird nur zum Nachschlagen gebraucht; es ist nicht Teil dieses Repositories.

## Ordnerstruktur

    src/domain/      reine Spielregeln, kein Node (Stats, Leveling, Raster, Handwerk, Beute, Save-Daten)
    src/config/      Resource-Klassen + .tres: jeder Spielwert editierbar (Regel 8)
    src/adapters/    alles Externe: Savefile, Steam, DisplayServer, später Supabase (Regel 3)
    src/autoloads/   wenige Singletons (GameState, SaveService, Settings)
    src/features/    Szenen + Skripte je Feature (woodcutting, dungeon, boss_arena, …)
    src/ui/          wiederverwendbare UI-Bausteine, Theme
    assets/          Sprites, Tilesets, Icons
    tests/           spiegelt src/ (domain, config, adapters, features, ui)
    tools/           run_tests.ps1, check.ps1, format.ps1, screenshot.gd
    docs/migration/  PLAN.md (Fahrplan + Haken), PATTERNS.md (Vorlagen), NOTES.md (Abweichungen)

Abhängigkeitsrichtung: `features` → `domain`/`config`; `adapters` → `domain`. `domain` importiert nie aus `features`, `adapters` oder `autoloads`.

## 1. Happy Path sichtbar halten

Keine tief verschachtelten if/else-Blöcke. Vorbedingungen (Existenz, Berechtigung, Gültigkeit) stehen am Funktionsanfang als Guard Clauses mit frühem `return`. Die Kernlogik steht auf oberster Ebene.

## 2. Nach Bedeutung benennen

Keine generischen Namen wie `data`, `result`, `item`, `value`, wenn es einen fachlichen Namen gibt (`pending_order` statt `data`, `process_order()` statt `handle()`). Wichtige Konzepte sollen sofort erkennbar sein.

## 3. Externe Systeme hinter einer Grenze kapseln

Dateisystem (`user://`), `DisplayServer`/`OS`, Steam, später Supabase/HTTP kommen nur in `adapters/` vor. Dort werden Antworten an einer Stelle in projektinterne Typen umgewandelt; der Rest kennt nur die Schnittstelle (z. B. `SaveRepository` als abstrakte Basisklasse). Eingaben nur über InputMap-Actions, nie feste Tasten im Verhaltenscode.

## 4. Ungültige Zustände unmöglich machen

GDScript kennt weder Sum-Types noch Pflichtfelder. Ersatz:
- Enums statt String-IDs, wo die Menge feststeht.
- Pro Zustand eine eigene Klasse mit Pflichtfeldern, erzeugt über `static func create(...)`, die ungültige Eingaben ablehnt (z. B. `PaidOrder` mit garantierter `order_id`/`payment_id`).
- Kein untypisiertes `Dictionary` in der Domain. Dictionaries nur an der Serialisierungsgrenze (`from_dict`/`to_dict`), dort sofort in typisierte Klassen umwandeln.
- Config-Resources prüfen sich selbst (`validate() -> Array[String]`).
- `null` nur, wo es fachlich „nichts" bedeutet (z. B. keine aktive Aktion).

## 5. Entscheidung von Aktion trennen

Skripte in `domain/` erweitern nur `RefCounted`/`Resource`. Sie nutzen keine Nodes, Autoloads, `Time`, `OS`, `FileAccess` und kein `randf()`. Zeit (`elapsed_ms`), `RandomNumberGenerator` und die Configs (gebündelt in einem `GameContent`-Objekt) kommen als Parameter. Muster: `plan_*()` entscheidet (Plan oder `Outcome.failure`), `apply_*()` wendet an; Autoload oder Szene führt aus und speichert. Das gilt besonders für Berechtigungen, Preise, Validierung, Retry-Logik und Benachrichtigungen.

## 6. Fehler nutzbar machen

GDScript hat keine Exceptions, deshalb sind Fehler Rückgabewerte:

```gdscript
class_name Outcome extends RefCounted

var is_ok: bool
## Stabiler, maschinenlesbarer Code in UPPER_SNAKE, z. B. "SMITHING_MISSING_MATERIALS". Leer bei Erfolg.
var code: String
## Menschenlesbare Nachricht.
var message: String

static func success() -> Outcome: ...
static func failure(error_code: String, error_message: String) -> Outcome: ...
```

Codes stehen zentral in `error_codes.gd`; Codes aus dem Referenzprojekt werden 1:1 übernommen. Loggen mit `push_error("CODE: Kontext")` inklusive IDs, nie Passwörter, Tokens, Secrets oder ganze Save-Dateien. `assert` nur für Programmierfehler, nie für Spieler- oder Datenfehler.

## 7. Änderungen fokussiert halten

Ein Commit hat einen Zweck. Keine Mischung aus Feature, Refactoring und UI. Szenenumbau (`.tscn`/`.tres`) und Logikänderung kommen in getrennte Commits, weil der Editor gern umformatiert. Assets werden erst kopiert, wenn eine Phase sie braucht.

## 8. Jeder Spielwert einzeln konfigurierbar, sauber getrennt

Alle Zahlen-, Farb- und Zeitwerte neuer Zauber, Bosse, Berufe usw. stehen in einer Config-Resource (`src/config/`, Skript + `.tres`), nie im Verhaltens- oder Visuals-Code. Jede Mechanik hat eine eigene `@export_group`/Sub-Resource (`movement`, `shape`, `enrage`). Jedes `@export` bekommt einen `##`-Kommentar (erscheint als Tooltip im Inspector). Szenen referenzieren die Config (`@export var config: FireballConfig`) und enthalten keine eigenen Spielwerte. Bewusst unabhängige Werte (Hitbox-Radius vs. sichtbare Größe) bleiben getrennte Felder. Zu jeder Resource-Klasse gibt es einen Test, der alle zugehörigen `.tres` lädt und `validate()` aufruft.

```gdscript
class_name FireballConfig extends Resource

@export_group("Projectile")
## Fluggeschwindigkeit in Einheiten pro Sekunde.
@export var projectile_speed: float = 700.0
## Basis-Abklingzeit in Sekunden, vor cooldown_reduction.
@export var base_cooldown_s: float = 0.5

@export_group("Explosion")
@export var explosion_duration_ms: int = 180
@export var explosion_radius: float = 26.0
```

## 9. Charakterwerte fließen immer in Fähigkeiten ein

Jede spielerseitige Fähigkeit liest ihre Zahlen aus den Endwerten (`GameState.get_final_stats()`): Schaden aus `attack_damage`, Krit aus `crit_chance`/`crit_damage`, Heilung aus `lifesteal`/`hp_regen`, Tempo aus `move_speed`, Abklingzeit aus `cooldown_reduction`. Kein paralleler Wert in der Fähigkeits-Config; sie darf nur Unabhängiges definieren (Projektilgeschwindigkeit, Reichweite, Basis-Cooldown vor der Reduktion). Die UI hört auf das Signal `stats_changed`, statt Werte zu cachen. Neue Charakterwerte, die noch keine Fähigkeit nutzt, sind ein Bug.

**Warum:** Sonst wirken Änderungen an Ausrüstung/Basiswerten nicht überall. Im Referenzprojekt hatte beim Feuerball 100 % Krit-Chance keinen Effekt, weil der Schaden fest in der Config stand.

## 10. Godot-Idiome

- „Call down, signal up": Eltern rufen Kinder direkt, Kinder melden per typisiertem Signal (`signal level_changed(skill: SkillType, new_level: int)`). `GameState` ersetzt den Zustand-Store und emittiert Änderungen; die UI verbindet sich in `_ready()`.
- Keine Pfade wie `get_node("../..")`: `@export`-Referenzen oder `%UniqueName`; `@onready` mit Typ.
- Eingaben nur über InputMap-Actions (in `project.godot`). Dev-Funktionen (Hitbox-Debug) nur mit `OS.is_debug_build()`.
- Der Spielstand ändert sich nur durch Spieleraktionen (Herstellen, Raster, Upgrade) und durch das Ergebnis eines Dungeon-Laufs oder Boss-Kampfs. Es gibt keinen Idle-Fortschritt, keinen Offline-Fortschritt und keinen Tick im `GameState`. `delta` gibt es nur in den Echtzeit-Läufen (Dungeon, Boss); sie deckeln es auf `max_frame_delta_ms` aus der Config und melden am Ende ein Ergebnis.
- Pausieren über `get_tree().paused`; Overlays bekommen `PROCESS_MODE_WHEN_PAUSED`.
- UI aus Containern (VBox/HBox/Grid/Margin) und einem zentralen Theme (`src/ui/theme.tres`), keine festen Pixelpositionen. Eine Szene hat einen Zweck; Komposition statt tiefer Vererbung.
- Treffererkennung bleibt reine Kreis-Mathematik in `domain/` (testbar, 1:1 aus dem Referenzprojekt portierbar); keine Godot-Physik, solange es keinen konkreten Grund gibt.
- Spielstand = JSON in `user://`, atomar geschrieben (erst `.tmp`, dann umbenennen), mit `schema_version` im Dokument. Resources (`.tres`) sind nur für Configs; ein Spielstand wird nie per `ResourceLoader` geladen.

## 11. Portierung aus TheIdle

- Pro Schritt ein Modul/Commit. Erst die `*.test.ts` als GUT-Tests portieren (rot sehen), dann implementieren (grün). Die TS-Tests sind die Spezifikation. Erwartete Werte aus der Config nachrechnen, nicht aus dem eigenen Godot-Code ableiten.
- Verhalten, Config-Werte, Fehlercodes und die erklärenden Kommentare 1:1 übernehmen. Bewusste Abweichungen kommen in `docs/migration/NOTES.md`.
- Nicht portieren: Save-Migrationen V1–V4, Legacy-Item-IDs, Auth/Supabase, das Effects-Framework (durch Engine-Mittel ersetzt), Holzfäller/Bergbau/Sägewerk, Gathering, Talente, Tick-Engine.
- Neue Muster zuerst in `docs/migration/PATTERNS.md` nachschlagen und kopieren, nicht neu erfinden.
- Nach jedem Modul: `tools/check.ps1` grün, Commit, Haken in `docs/migration/PLAN.md`. Am Ende einer Phase Bericht (fertig / bewusst anders / offene Fragen) und Stopp – nicht in die nächste Phase laufen.

## 12. Neue Inhalte im Regeln-Fenster erklären

Jede neue Fähigkeit, jeder Zauber, Gegner, Boss, Elite-Affix, jedes Upgrade und jeder Wert, den der Spieler sehen kann, bekommt einen Eintrag im Regeln-Fenster (Esc, „Dungeon-Regeln“), damit er ihn nachlesen kann. Der `DungeonInfoBuilder` baut die Abschnitte aus den Configs, jeder `InfoSection` gehört zu einer Seite (`InfoSection.Category`, Beschriftung in `DungeonInfoUiConfig.category_labels`). Eine neue Art von Inhalt bekommt eine neue Seite; ein neuer Begriff kommt als `StatTermDef` mit „i“-Tooltip dazu. Beschreibungen stehen in den Configs, nie im Builder-Code.

Dieselben Inhalte gehören in die **Enzyklopädie**: Jede Seite (`InfoSection.Category`) steht in einem
Kapitel der `EncyclopediaConfig`; was nur dort steht, baut der `EncyclopediaInfoBuilder`. Was der
Spieler noch nicht freigeschaltet oder gefunden hat, erscheint dort als „???“ (`InfoMask`,
`FoundItems`). Ein neues Fenster bekommt einen `EncyclopediaButton` zu seiner Seite.

## 13. Power-Budget ist eine Grenze, keine Verhandlungssache

`gear_max_share`, `talents_max_share`, `passive_tree_max_share` und
`staff_runes_max_share` in `src/config/balancing/balancing_ladder.tres`
werden **niemals geändert, um einen roten `PowerBudget`-Test grün zu
bekommen.** Schlägt der Test fehl, wird die Power-Quelle gedrosselt (z. B.
Werte eines Knotens, einer Rune oder einer Stabeigenschaft senken, Kurve
abflachen, Obergrenze einziehen) – nicht die Grenze angehoben.

Eine Änderung dieser vier Werte ist nur zulässig, wenn Daniel das
ausdrücklich so entschieden hat. Stand seit dem 29.11.2026: Ausrüstung
55 %, Talente 18 %, Passivbaum 12 %, Stab und Runen 15 % (vorher, seit dem
14.11.2026: 60/20/15 % ohne die vierte Quelle). Claude Code darf diese Zahlen nie eigenständig ändern, auch
nicht „nur ein bisschen“, auch nicht als Zwischenschritt. Bei einem roten
Budget-Test: Ursache in der neuen Power-Quelle beheben, nicht die
`.tres` anfassen. Ist unklar, wie stark eine neue Quelle sein darf, fragt
Claude Code nach, statt zu schätzen.

Jede neue Referenzfigur in `balancing_ladder.tres` muss eine **realistische**
Spielzeit abbilden (siehe `PRD_Balancing_Leiter_Haertung.md`), nicht nur
„viel Ausrüstung“. Für zeitbasierte oder kill-basierte Quellen (Level,
Passivbaum, zukünftige ähnliche Systeme) heißt das: so viele Punkte, wie
ein Spieler nach einer plausiblen Zahl Minuten/Läufen tatsächlich hat.

## 14. Neue Inhalte bekommen eine Akzentfarbe

Jeder neue Boss, Dungeon, jede Fähigkeit, Station und jeder andere Inhalt mit eigener Kachel,
eigenem Fenster oder eigener Seite bekommt eine **eigene Akzentfarbe** in seiner Config
(`@export var accent_color: Color` mit `##`-Kommentar, Regel 8). Die Oberfläche nutzt sie für
Kachel-Schein, Fensterkopf, Auswahl-Marker und Hervorhebungen; Text in der Akzentfarbe nur, wenn er
mindestens 4,5 : 1 Kontrast zum Hintergrund hat. Die Farbe passt zum Bild des Inhalts und
unterscheidet sich deutlich von der seiner Nachbarn (Warlock Violett, Deathknight Eisblau,
Seelenhirte Geistergrün; Wunsch von Daniel, 21.11.2026).

---

**Leitgedanke:** Mach die *nächste* Änderung leichter. Code ist nicht schwierig wegen der ersten Version, sondern weil die nächsten 50 Änderungen schwerer werden, als sie sein müssten.
