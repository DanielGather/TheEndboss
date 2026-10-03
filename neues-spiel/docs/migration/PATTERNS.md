# Muster zum Kopieren

Die Vorlagen aus Phase 1 (Golden Samples: Stats). Spätere Phasen kopieren sie, statt neue zu erfinden (Regel 11 in `CLAUDE.md`). Jeder Abschnitt nennt die Datei, an der man das Muster abliest. Wo ein Muster nicht passt, wird es hier geändert und nicht im Einzelfall umgangen.

## 1. Config-Resource

**Vorlage:** `src/config/character_config.gd`, `src/config/stat_range.gd`, `src/config/character_config.tres`

- `class_name … extends Resource`, jede Mechanik in einer eigenen Sub-Resource (`StatRange` je Charakterwert) oder `@export_group`. Jedes `@export` hat einen `##`-Kommentar (Tooltip im Inspector). Kein Spielwert im Verhaltens- oder Visuals-Code (Regel 8).
- Pflichtfelder sind typisierte Sub-Resources (`@export var max_hp: StatRange`). Fehlt eine, steht dort `null`, und `validate()` meldet es.
- `validate() -> Array[String]`: leere Liste = gültig. Eine Eltern-Resource ruft `validate()` der Kinder auf und stellt jeder Meldung den Namen voran (`"MOVE_SPEED: min_value (…) ist größer als …"`).
- **Optionale Obergrenze:** `max_value: float = INF` heißt „kein Cap" (Beschluss 2). Kein `has_max`, kein `null`.
- **Defaults fehlen in der `.tres`:** Godot schreibt keine Eigenschaft, die dem Default der Klasse entspricht (`hp_regen` ist dort eine leere Sub-Resource). Ändert jemand einen Default im Skript, ändern sich still alle Dateien, die ihn nicht überschreiben. Deshalb prüft der Config-Test (Abschnitt 6) die tatsächlichen Werte gegen Zahlen aus der Referenz.
- **`.tres` erzeugen:** im Editor, oder mit einem Einmal-Skript (`extends SceneTree`, per `godot --headless --path . -s skript.gd`): Resource bauen, `ResourceSaver.save(resource, pfad)`, danach `ResourceSaver.set_uid(pfad, ResourceUID.create_id())`. Das ergibt dieselbe Form wie der Editor, der Commit bleibt klein, wenn jemand die Datei später im Inspector speichert (Regel 7). Das Skript gehört nicht ins Repository.

## 2. Pure Domain-Funktion

**Vorlage:** `src/domain/stat_calculator.gd` (`compute_stats`, `create_base_stats`, `scale_item_stats`)

- `class_name … extends RefCounted` mit `static func`. Kein Node, kein Autoload, kein `Time`/`OS`/`FileAccess`, kein `randf()` (Regel 5).
- Alles Nötige kommt als Parameter: Eingabewerte, Configs, später `elapsed_ms` und `RandomNumberGenerator`. Die Funktion verändert keine Eingabe und gibt neue typisierte Objekte zurück.
- Guard Clauses am Anfang (`if not …: continue/return`), Kernlogik auf oberster Ebene (Regel 1). Die erklärenden Kommentare der Referenz bleiben stehen.
- Privates beginnt mit `_` (`_compute_breakdown`, `_clamp_to_range`).
- `gdlint` erlaubt höchstens 6 `return` je Funktion. Ein `match` über alle acht `StatKey` schreibt deshalb in eine Ergebnisvariable und hat am Ende genau ein `return` (`StatBlock.get_value`, `FinalStats.get_breakdown`). Unbekannter Wert: `_: assert(false, …)`, denn das ist ein Programmierfehler (Regel 6).
- **Plan/Apply** (Regel 5): `plan_*(…) -> Outcome` entscheidet und ändert nichts. `apply_*(…)` wendet einen erfolgreichen Plan auf den Zustand an. Beides bleibt pur, der Autoload führt aus und speichert. Zum Rückgabetyp siehe Abschnitt 5.

## 3. Typisierte Klasse statt Dictionary

**Vorlage:** `src/domain/stat_block.gd`, `src/domain/final_stats.gd`, `src/domain/stat_breakdown.gd`, `src/domain/active_item.gd`, `src/domain/stats.gd` (Enum `StatKey`)

- Ein Konzept pro Datei und `class_name`. Die Menge der Charakterwerte ist ein Enum (`Stats.StatKey`), nie ein String.
- Jeder Wert ist ein benanntes, typisiertes Feld (`stat_block.max_hp`). Es kann also weder fehlen noch `null` sein. Wo über alle Werte iteriert wird, gibt es `get_value(stat_key)` und `set_value(stat_key, …)` mit `match`.
- Objekte entstehen über `static func create(…)` mit Pflichtparametern. Hat der Zustand Bedingungen, lehnt `create` ungültige Eingaben ab. Eine Resource, die in einer `.tres` stehen soll, erbt von `Resource` und hat `@export`-Felder (`StatBlock`), alles andere von `RefCounted`.
- Ein Feld, das eine Instanz haben muss, bekommt sie im Initialisierer (`var max_hp: StatBreakdown = StatBreakdown.new()`), nicht `null`.
- Dictionaries gibt es in der Domain nur typisiert (`Dictionary[String, StatBlock]`, `Dictionary[Stats.StatKey, float]`) und für Nachschlagetabellen. Untypisierte Dictionaries gibt es nur an der Serialisierungsgrenze (`to_dict`/`from_dict`, ab Phase 4b), dort wird sofort in typisierte Klassen umgewandelt.
- Ein langes Dictionary-Literal steht in einer typisierten Variable vor dem Aufruf. Direkt als mehrzeiliges Argument hat `gdformat` den Aufruf zu `StatBlock . with_values(` umgebaut.

## 4. Config-Injection

**Vorlage:** `StatCalculator.compute_stats(base_stats, active_items, equipment_stats_by_item_id, character_config)`

- Die Domain liest keine Config selbst (kein `load()`, kein Autoload). Die Config-Resource oder eine daraus gebaute Nachschlagetabelle ist ein Parameter. Wer aufruft (Autoload, Szene, Test), lädt sie.
- Ab Phase 2 bündelt `GameContent` alle Configs, dann wird ein `GameContent`-Parameter daraus. Phase 1 hat noch keine Item-Klassen, deshalb kommt die Zuordnung Item-ID → flache Boni als `Dictionary[String, StatBlock]`. Vorschlag für Phase 2: `GameContent` liefert diese Zuordnung aus den Ausrüstungs-Items, die Signatur von `compute_stats` bleibt dann stabil.
- Tests laden die echte Config wie die Referenz-Tests `STAT_RANGES` importieren (`before_all` in `tests/domain/test_stat_calculator.gd`). Ein Test, der unabhängig von der Abstimmung sein soll, baut sich die Config selbst (`tests/config/test_character_config.gd`, `_build_valid_config`).

## 5. Outcome und Fehlercodes

**Vorlage:** `src/domain/outcome.gd`, `src/domain/error_codes.gd`, `tests/domain/test_outcome.gd`

- Fehler sind Rückgabewerte: `Outcome.success()` oder `Outcome.failure(ErrorCodes.X, "Nachricht")`. `is_ok` ⇔ `code` ist leer.
- **Codes** stehen nur in `ErrorCodes`, als `const NAME: String = "NAME"` (Wert = Name, UPPER_SNAKE). Codes aus der Referenz werden 1:1 übernommen. Ein neuer Code kommt in der Phase dazu, die ihn zum ersten Mal erzeugt. `tests/domain/test_error_codes.gd` prüft Form und Stabilität.
- **Plan oder Fehler:** Ein Erfolg mit Nutzdaten ist eine Unterklasse von `Outcome` (`SmithingCraftPlan extends Outcome`) mit `_init() -> void: super(true, "", "")` und einem `static func create(…)`. `plan_*()` gibt `Outcome` zurück, entweder den Plan oder `Outcome.failure(...)`. Der Aufrufer prüft `is_ok` und wandelt mit `as` um. So gibt es keinen Plan ohne Pflichtfelder und keinen Fehlschlag mit Plan. Ein Beispiel mit Test steht in `tests/domain/test_outcome.gd` (`SamplePlan`). Der erste echte Einsatz ist Phase 2 (Berechtigung).
- **Loggen** übernimmt der Aufrufer (Autoload, Szene), nie die Domain: `push_error("CODE: Kontext")` mit IDs, ohne Secrets und ohne ganze Save-Dateien. `assert` ist nur für Programmierfehler da, nie für Spieler- oder Datenfehler.

## 6. Test-Aufbau

**Vorlage:** `tests/domain/test_stat_calculator.gd` (Domain), `tests/config/test_character_config.gd` und `tests/config/resource_scan.gd` (Config)

- Datei `tests/<ordner>/test_<modul>.gd` spiegelt `src/<ordner>/<modul>.gd`, `extends GutTest`. Die ersten Zeilen nennen Quelle und Zahl der portierten Tests (`# Portiert aus computeStats.test.ts (TheIdle)`).
- Ein `it("…")` der Referenz wird zu `test_<satz_aus_dem_it>()` (Englisch, snake_case). Die Reihenfolge bleibt wie in der Referenz, Zusätze (neue Tests für Godot-Eigenheiten) stehen in einem eigenen Block darunter.
- Aufbau Arrange / Act / Assert mit Leerzeilen. Hilfsfunktionen beginnen mit `_` und stehen über den Tests.
- `toBe` → `assert_eq`, `toBeCloseTo` → `assert_almost_eq` mit Toleranz, `toEqual` auf einem Record → ein `assert_eq` je Feld. Erwartete Zahlen werden aus der Config oder der Referenz nachgerechnet, nicht aus dem eigenen Godot-Code abgeleitet (Regel 11).
- **Config-Test (Regel 8):** je Resource-Klasse `ResourceScan.load_all_of_class("res://src/config", MeineConfig)`, `assert_gt(…size(), 0)`, dann `validate()` je Datei, plus ein Test, der die Werte gegen Zahlen aus der Referenz prüft (siehe Abschnitt 1, fehlende Defaults). Sub-Resources ohne eigene Datei deckt die Eltern-Resource über `validate()` ab, die Kinder haben eigene Unit-Tests mit gebauten Instanzen (`tests/config/test_stat_range.gd`).
- **Rot sehen:** Fehlt die Klasse noch, bricht `tools/run_tests.ps1` mit Exit-Code 2 ab, weil das Test-Skript nicht lädt. Das gilt als rot. Fehlt nur die Datei oder der Wert, schlagen die Asserts fehl (Exit 1). Ein Test, der sofort grün ist, bekommt eine Gegenprobe: Wert verändern, rot sehen, zurücksetzen.
- Vor `tools/check.ps1` einmal `gdformat src tests` laufen lassen: Das Skript prüft nur (`--check`) und formatiert nichts.

## 7. Zahlen aus der Referenz übernehmen

**Vorlage:** `src/domain/stats.gd` (`format_stat_value`)

- `Math.round(x)` rundet .5 immer nach oben, `roundi` bei negativen Werten von null weg. 1:1 ist `floori(x + 0.5)` (`-12.5` wird `-12`).
- `str(110.0)` ergibt in Godot `"110.0"`, in JavaScript `"110"`. Zahlen für die Anzeige werden aus Ganzzahlen gebaut (Hundertstel als `int`, Vor- und Nachkommastellen per `%d`) und die Nullen am Ende weggelassen.
- `int / int` ist in GDScript eine Ganzzahldivision und erzeugt die Warnung `INTEGER_DIVISION`. Gewollte Ganzzahl-Division läuft über `floori(a / b_als_float)`. XP, Mengen und Stufen sind `int`; die Integer-Centi-Mathe der Referenz gehörte zu Gathering und Herstellen mit Zeit und entfällt (kein Idle-Spiel).
- `Number.EPSILON` heißt hier `Stats.FLOAT_EPSILON` (2,220446049250313e-16), damit Rundungen wie 1,005 → 1,01 identisch bleiben.
