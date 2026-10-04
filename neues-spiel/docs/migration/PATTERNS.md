# Muster zum Kopieren

Die Vorlagen aus Phase 1 (Golden Samples: Stats), Phase 2 (Domain-Basis: Resource-Hierarchie, `GameContent`), Phase 3 (Raster, Item-Upgrade: Pläne mit Nutzdaten, Config-Baum), Phase 4a (Herstellen, Würfel), Phase 4b (Dictionary-Grenze, Spielstand), Phase 5a (Autoloads), Phase 5b (Oberfläche) und Phase 6a (Screens). Spätere Phasen kopieren sie, statt neue zu erfinden (Regel 11 in `CLAUDE.md`). Jeder Abschnitt nennt die Datei, an der man das Muster abliest. Wo ein Muster nicht passt, wird es hier geändert und nicht im Einzelfall umgangen.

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
- `GameContent` (Phase 2) bündelt alle Configs. Domain-Funktionen, die Inhalte brauchen, bekommen ein `GameContent` als Parameter (`InventoryStock.adjust_quantity(inventory, item_id, delta, game_content)`), nie einen Autoload. `StatCalculator.compute_stats` behält seine Signatur: `GameContent.get_equipment_stats_by_item_id()` liefert die Zuordnung Item-ID → flache Boni.
- Tests laden die echte Config wie die Referenz-Tests `STAT_RANGES` importieren (`before_all` in `tests/domain/test_stat_calculator.gd`). Ein Test, der unabhängig von der Abstimmung sein soll, baut sich die Config selbst (`tests/config/test_character_config.gd`, `_build_valid_config`).

## 5. Outcome und Fehlercodes

**Vorlage:** `src/domain/outcome.gd`, `src/domain/error_codes.gd`, `tests/domain/test_outcome.gd`

- Fehler sind Rückgabewerte: `Outcome.success()` oder `Outcome.failure(ErrorCodes.X, "Nachricht")`. `is_ok` ⇔ `code` ist leer.
- **Codes** stehen nur in `ErrorCodes`, als `const NAME: String = "NAME"` (Wert = Name, UPPER_SNAKE). Codes aus der Referenz werden 1:1 übernommen. Ein neuer Code kommt in der Phase dazu, die ihn zum ersten Mal erzeugt. `tests/domain/test_error_codes.gd` prüft Form und Stabilität.
- **Plan oder Fehler:** Ein Erfolg mit Nutzdaten ist eine Unterklasse von `Outcome` (`SmithingCraftPlan extends Outcome`) mit `_init() -> void: super(true, "", "")` und einem `static func create(…)`. `plan_*()` gibt `Outcome` zurück, entweder den Plan oder `Outcome.failure(...)`. Der Aufrufer prüft `is_ok` und wandelt mit `as` um. So gibt es keinen Plan ohne Pflichtfelder und keinen Fehlschlag mit Plan. Ein Beispiel mit Test steht in `tests/domain/test_outcome.gd` (`SamplePlan`). Ohne Nutzdaten genügt `Outcome` selbst (`Eligibility.get_recipe_blocker`). Echte Pläne mit Pflichtfeldern: `ItemUpgradePlan` (`ItemUpgrade.plan_item_upgrade`, danach `apply_item_upgrade`), `GridMovePlan` und `GridAddition` (siehe Abschnitt 11 und 12). Das Herstellen (`SmithingCraftPlan`, `SmeltingCraftPlan`) und `BossLootClaimPlan` folgen demselben Muster, siehe Abschnitt 14.
- **Loggen** übernimmt der Aufrufer (Autoload, Szene), nie die Domain (enge Ausnahme für Zustände, die nach `GameContent.validate()` unmöglich sind, siehe Abschnitt 14): `push_error("CODE: Kontext")` mit IDs, ohne Secrets und ohne ganze Save-Dateien. `assert` ist nur für Programmierfehler da, nie für Spieler- oder Datenfehler.

## 6. Test-Aufbau

**Vorlage:** `tests/domain/test_stat_calculator.gd` (Domain), `tests/config/test_character_config.gd` und `tests/config/resource_scan.gd` (Config)

- Datei `tests/<ordner>/test_<modul>.gd` spiegelt `src/<ordner>/<modul>.gd`, `extends GutTest`. Die ersten Zeilen nennen Quelle und Zahl der portierten Tests (`# Portiert aus computeStats.test.ts (TheIdle)`).
- Ein `it("…")` der Referenz wird zu `test_<satz_aus_dem_it>()` (Englisch, snake_case). Die Reihenfolge bleibt wie in der Referenz, Zusätze (neue Tests für Godot-Eigenheiten) stehen in einem eigenen Block darunter.
- Aufbau Arrange / Act / Assert mit Leerzeilen. Hilfsfunktionen beginnen mit `_` und stehen über den Tests.
- `toBe` → `assert_eq`, `toBeCloseTo` → `assert_almost_eq` mit Toleranz, `toEqual` auf einem Record → ein `assert_eq` je Feld. Erwartete Zahlen werden aus der Config oder der Referenz nachgerechnet, nicht aus dem eigenen Godot-Code abgeleitet (Regel 11).
- **Config-Test (Regel 8):** je Resource-Klasse `ResourceScan.load_all_of_class("res://src/config", MeineConfig)`, `assert_gt(…size(), 0)`, dann `validate()` je Datei, plus ein Test, der die Werte gegen Zahlen aus der Referenz prüft (siehe Abschnitt 1, fehlende Defaults). Sub-Resources ohne eigene Datei deckt die Eltern-Resource über `validate()` ab, die Kinder haben eigene Unit-Tests mit gebauten Instanzen (`tests/config/test_stat_range.gd`).
- **Rot sehen:** Fehlt die Klasse noch, bricht `tools/run_tests.ps1` mit Exit-Code 2 ab, weil das Test-Skript nicht lädt. Das gilt als rot. Fehlt nur die Datei oder der Wert, schlagen die Asserts fehl (Exit 1). Ein Test, der sofort grün ist, bekommt eine Gegenprobe: Wert verändern, rot sehen, zurücksetzen.
- Vor `tools/check.ps1` einmal `tools/format.ps1` laufen lassen: `check.ps1` prüft nur (`--check`) und formatiert nichts. `format.ps1` ruft `gdformat src tests` auf und stellt danach LF-Zeilenenden her (`gdformat` allein schreibt unter Windows CRLF).

## 7. Zahlen aus der Referenz übernehmen

**Vorlage:** `src/domain/stats.gd` (`format_stat_value`)

- `Math.round(x)` rundet .5 immer nach oben, `roundi` bei negativen Werten von null weg. 1:1 ist `floori(x + 0.5)` (`-12.5` wird `-12`).
- `str(110.0)` ergibt in Godot `"110.0"`, in JavaScript `"110"`. Zahlen für die Anzeige werden aus Ganzzahlen gebaut (Hundertstel als `int`, Vor- und Nachkommastellen per `%d`) und die Nullen am Ende weggelassen.
- `int / int` ist in GDScript eine Ganzzahldivision und erzeugt die Warnung `INTEGER_DIVISION`. Gewollte Ganzzahl-Division läuft über `floori(a / b_als_float)`. XP, Mengen und Stufen sind `int`; die Integer-Centi-Mathe der Referenz gehörte zu Gathering und Herstellen mit Zeit und entfällt (kein Idle-Spiel).
- `Number.EPSILON` heißt hier `Stats.FLOAT_EPSILON` (2,220446049250313e-16), damit Rundungen wie 1,005 → 1,01 identisch bleiben.

## 8. Resource-Hierarchie: abstrakte Basis, eine Klasse je Art

**Vorlage:** `src/config/item_def.gd` mit `stackable_item_def.gd` und `grid_equipment_item_def.gd`; `src/config/recipe_def.gd` mit `smelting_recipe_def.gd` und `smithing_recipe_def.gd`

- Wo die Referenz eine Union mit Typ-String und optionalen Feldern hat, gibt es hier eine **abstrakte Basis** (`@abstract class_name ItemDef extends Resource`) und je Art eine Klasse mit ihren Pflichtfeldern. Ein Rohstoff hat weder Slot noch Form noch Stats, weil seine Klasse die Felder gar nicht kennt. Ein Test sichert das ab (`"equipment_slot" in stackable` ist falsch).
- Was in der Referenz ein `switch` über den Typ-String war, ist eine **virtuelle Methode** der Basis (`@abstract func get_skill_type()`, `describe_output_problem(output_item)`). Der Skill eines Rezepts ergibt sich aus der Klasse; ein Schmelz-Rezept mit falschem Skill ist nicht darstellbar.
- **Pflichtfelder in `.tres`:** Ein Enum, das vergessen werden könnte, bekommt `UNSET` als ersten Wert (`GridEquipmentItemDef.EquipmentSlot`). Eine Sub-Resource steht ohne Angabe auf `null` (`shape`, `stats`). `validate()` meldet beides, bevor etwas im Spiel damit arbeitet.
- `validate()` einer Unterklasse ruft `super.validate()` auf und hängt Eigenes an. Meldungen von Kindern bekommen ein Präfix (`inputs[1]: quantity muss …`).
- **Was das einzelne Objekt nicht wissen kann, prüft `GameContent.validate()`:** doppelte IDs, Verweise auf andere Items, Ausgabe-Art, Level gegen den Skill. Dazu fragt es die Rezept-Klasse (`describe_output_problem`), statt selbst Typen zu vergleichen.
- Listen, die in `GameContent` stehen (`items`, `smelting_recipes`, …), müssen jede neue `.tres` aufnehmen; `test_game_content.gd` prüft, dass keine vergessen wird.
- Zellen und Positionen im Raster sind `Vector2i` (x = Spalte, y = Zeile), kein eigener `GridCell`.

## 9. Tests mit `GameContent`

**Vorlage:** `tests/domain/test_inventory_stock.gd` (echter Inhalt), `tests/config/test_game_content_references.gd` mit `tests/config/content_fixture.gd` (kaputte Varianten)

- Domain-Tests laden die **echte** `game_content.tres` in `before_all` und nutzen echte IDs (`ingot_copper`), wie die Referenz-Tests die echten Configs importieren.
- Eine geladene `.tres` wird **nie verändert**: Godot cached sie, die Änderung wirkte auf alle späteren Tests. Für Ablehnungsfälle baut `ContentFixture.build_content()` einen kleinen, gültigen Inhalt, den der Test gezielt kaputt macht.
- Ein Ablehnungsfall, den ein einzelnes Item oder Rezept prüft, steht im Test dieser Klasse (`test_item_defs.gd`); einer, der Liste oder Skill-Config braucht, im Verweis-Test (`test_game_content_references.gd`). Die Kopfzeile jeder Testdatei sagt, welche Referenz-Tests wo gelandet sind.
- Ein Test, der erst mit späterem Inhalt möglich ist, nutzt `pending("Grund")`: er zählt als „Risky/Pending", der Lauf bleibt grün, und der Grund steht im Test.

## 10. Stolperfallen aus Phase 2

- **`for`-Schleifen brauchen einen Typ** (`untyped_declaration` ist Fehler): `for item_id: String in [...]`, `for grid: Array[GridItemEntry] in [a, b]`. Über typisierte Arrays (`items`, `problems`) genügt `for item in items`.
- **Typisierte Arrays verlieren ihren Typ** in einem Array-Literal oder mit `as Array[Array]`. Eine Funktion, die `Array[int]` erwartet, bekommt sie so nicht (`SCRIPT ERROR: … does not have the same element type`); erst `var steps: Array[int] = [...]`, dann übergeben.
- **`gdlint`:** höchstens 20 öffentliche Methoden je Skript (eine Testdatei mit mehr Tests wird geteilt), Zeilenlänge 100 auch in Kommentaren.
- **`gdformat` kennt `@abstract`** (gdtoolkit 4.5.0) und schreibt `@abstract class_name Foo` in eine Zeile.
- **Umlaute:** Windows PowerShell 5.1 liest und schreibt Textdateien ohne `-Encoding` als ANSI und zerstört UTF-8. Skripte und Docs nur mit dem Edit/Write-Werkzeug oder mit Python (`encoding="utf-8"`) ändern, nie mit `Get-Content | Set-Content`.
- **Default-Werte fehlen in der `.tres`** (siehe Abschnitt 1) gilt auch hier: `output_quantity = 1` und `required_level = 1` stehen nicht in den Rezept-Dateien. Die Config-Tests prüfen deshalb die Werte gegen die Referenz.

## 11. Raster-Logik: Lookup-Tabelle, Plan mit Nutzdaten, unveränderliche Layouts

**Vorlage:** `src/domain/inventory_grid.gd` mit `grid_layouts.gd`, `grid_move.gd`, `grid_move_plan.gd`, `grid_addition.gd`

- **Funktion als Parameter wird zur Nachschlagetabelle.** Die Referenz übergibt `shapeOf: (itemId) => ItemShape | null`. Hier ist es ein `Dictionary[String, ItemShape]` (Item-ID → Form), gebaut von `GameContent.get_equipment_shapes_by_item_id()` (wie `get_equipment_stats_by_item_id` in Abschnitt 4). Kein Eintrag oder eine ungültige Form heißt "keine Form" (`GRID_UNKNOWN_ITEM`). Ein Callable wäre untypisiert.
- **Zwei Ebenen.** Funktionen auf einem einzelnen Raster (`check_placement`, `find_first_fit`, `validate_grid_layout`, `add_item_to_grid`) bekommen Größe und Formtabelle als Parameter, damit Tests mit erfundenen Formen (`GridFixture`) arbeiten. Funktionen auf ganzen Layouts (`plan_grid_move`, `repair_grid_layouts`, `build_starter_storage_grid`) bekommen den `GameContent` (Abschnitt 9) und holen Formen und Größen selbst.
- **Namen als Enum** (`GridLayouts.GridName.ACTIVE`/`STORAGE`) statt der Texte "active"/"storage". `InventoryGridConfig.get_grid_size(grid_name)` liefert die Größe dazu. Größen sind `Vector2i` (x = Spalten, y = Zeilen), wie die Zellen.
- **Erfolg mit Nutzdaten = Outcome-Unterklasse** (Abschnitt 5): `GridMovePlan` (neues Layout), `GridAddition` (neues Raster). Wo die Referenz bei zwei Gründen dasselbe `null` liefert (`addItemToGrid`: kein Platz oder keine Form), liefert das Outcome zwei Codes. `null` bleibt für "keine Stelle gefunden" (`find_first_fit`, `GridPlacement`) und "nirgends untergekommen" (`_relocate`).
- **Wertobjekte werden nie verändert.** `GridItemEntry`, `GridPlacement` und `GridLayouts` haben nach `create` keine Schreiber; eine Funktion baut neue Objekte und neue Listen. Die Listen werden nicht kopiert, wenn sie unverändert bleiben (`GridLayouts.with_grid` übernimmt das andere Raster), deshalb darf nie jemand ein `GridItemEntry` oder eine übergebene Liste in place ändern. Eine Funktion, die nichts zu tun hat, gibt dasselbe Objekt zurück (`repair_grid_layouts`, Test mit `assert_same`).
- **Gleiche Entscheidung, billigere Rechnung.** `find_first_fit` ruft nicht für jede Stelle `check_placement` auf (das würde die Form jedes Items jedes Mal neu lesen), sondern sammelt die belegten Zellen einmal in einem `Dictionary[Vector2i, bool]` und prüft nur die Zellen des neuen Items. Das Ergebnis ist dasselbe; `ItemShape.get_cells()` parst die Zeilen bei jedem Aufruf.
- **Zwei Ergebnisse aus einer Hilfsfunktion:** eine private innere Klasse (`_FitSplit` mit `kept` und `displaced`) statt zwei Rückgabewerten. Ein einzelner Ausgabe-Parameter (`_collect_occupied_cells(…, occupied_cells)` gibt `bool` zurück und füllt das Dictionary) ist für kleine private Helfer in Ordnung.

## 12. Config-Baum mit Verweisen und Teilzustand

**Vorlage:** `src/config/item_upgrade_config.gd` → `item_upgrade_def.gd` → `item_upgrade_step_def.gd`, `src/domain/item_upgrade.gd`, `item_upgrade_state.gd`, `item_upgrade_plan.gd`, `tests/domain/item_upgrade_fixture.gd`

- **Config-Baum:** Eine Config-Resource (`ItemUpgradeConfig`) hält Einträge (`ItemUpgradeDef`), jeder hält Schritte (`ItemUpgradeStepDef`). Jede Ebene prüft sich selbst und hängt ihr Präfix an (`Upgrade "iron_hat": Schritt 2: cost[0]: quantity muss …`). Was Nachbarn braucht, prüft `GameContent.validate()`: Eintrag gehört zu einer Ausrüstung, Kosten-Item existiert, jede Ausrüstung hat einen Eintrag (`steps` leer = nicht verbesserbar, fehlender Eintrag = Fehler). Ein Wert, den ein Typ gar nicht darstellen kann (Menge 1,5 bei `int`), braucht keinen Test.
- **Pflichtfeld ohne Sonderwert:** `bonus_percent = 0.0`, `cost = []` und `item_id = ""` sind die Ausgangswerte einer neuen Resource und zugleich ungültig; `validate()` lehnt sie ab (wie `UNSET` in Abschnitt 8).
- **Nur die Config, die gebraucht wird:** `ItemUpgrade.plan_item_upgrade(state, instance_id, upgrade_config)` bekommt die `ItemUpgradeConfig`, nicht den `GameContent`. Ein Test baut sich eine eigene Config (`ItemUpgradeFixture.build_upgrade_config()`), und Balancing-Änderungen brechen ihn nicht (Abschnitt 4, letzter Punkt). Funktionen, die Items nachschlagen müssen (Abschnitt 11), bekommen den `GameContent`.
- **`Pick<…>` wird eine Zustandsklasse:** `ItemUpgradeState` hat genau die vier Felder, die Verbessern liest und schreibt (Inventar, beide Raster, Stufen). `apply_item_upgrade` gibt einen neuen Zustand zurück, kopiert nur, was sich ändert (Inventar, Stufen) und teilt die unveränderten Raster. In Phase 4a entstand daneben `CraftingState` (Abschnitt 14, Skills, Inventar, Lager, Account-Stats); in 4b fasst `SaveData` alles zusammen, eine Klasse für "den ganzen Spielstand" gibt es bis dahin nicht.
- **Test-Fixtures für Domain-Tests liegen neben den Tests** (`tests/domain/grid_fixture.gd`, `item_upgrade_fixture.gd`) und tragen `class_name`, damit mehrere Testdateien sie teilen. Eine Testdatei mit mehr als 20 öffentlichen Methoden wird geteilt (siehe Abschnitt 10); `before_each` und `before_all` zählen mit.

## 13. Stolperfallen aus Phase 3

- **Referenz-Tests können eine falsche Implementierung durchlassen.** Die drei Drehtests von `rotateShape` bestehen auch, wenn x und y vertauscht (gespiegelt) statt gedreht wird. Deshalb nach dem Grünwerden **eine Mutation probieren**: eine Stelle der Implementierung absichtlich verändern (Vorzeichen, `>=` zu `>`, Prüfung auskommentieren), `tools/run_tests.ps1` muss rot werden, dann zurücksetzen. Hält ein Test die Mutation nicht auf, fehlt ein Test (in Phase 3: Drehrichtung, Fallback ins Lager mit Position, "passt nirgends").
- **Mutationen per Regex.** Seit `tools/format.ps1` sind alle Skripte LF (Beschluss 32); ein mehrzeiliges Textmuster passt also. Wer die Datei danach zurückschreibt, nimmt `[Text.UTF8Encoding]::new($false)` (kein BOM, siehe Abschnitt 20).
- **Typisierte Literale gehen direkt als Argument:** `takes({"a": 1}, ["x"])` mit Parametern `Dictionary[String, int]` und `Array[String]` ist in Godot 4.7 gültig (im Gegensatz zu `as Array[Array]`, Abschnitt 10). Auch `const X: Dictionary[String, Array]` und `Array[int]`-Konstanten gehen. Nur `for x in [...]` braucht einen Typ (`for x: int in [1, 2]`).
- **Neue `class_name`-Klassen für ein Einmal-Skript** (Abschnitt 1, `.tres` erzeugen) müssen vorher mit `godot --headless --path . --import` registriert sein, sonst kennt das Skript sie nicht.
- **`GameContent` wächst mit jeder Config um ein Feld.** `game_content.tres` bekommt eine Zeile `[ext_resource …]` und eine Zeile `feld = ExtResource(…)`; der Test `test_the_real_content_bundles_all_configs` und `test_missing_configs_are_reported` (Anzahl der Probleme) wachsen mit.

## 14. Herstellen: Zustandsklasse, Plan mit vorgerechnetem Ergebnis, Ereignisse

**Vorlage:** `src/domain/smithing_craft.gd` (Ergebnis ins Raster), `smelting_craft.gd` (Ergebnis ins Mengen-Inventar), `crafting_state.gd`, `craft_result.gd`, `game_event.gd`, `skill_set.gd`, `account_stats.gd`

- **Zustandsklasse = die Felder, die die Aktion liest und schreibt** (statt `Pick<…>`): `CraftingState` hat Skills, Inventar, Lager und Account-Stats. `apply_*` gibt ein `CraftResult` (neuer Zustand + `Array[GameEvent]`) zurück und verändert den Eingang nie; Teile, die sich nicht ändern, teilt der neue Zustand mit dem alten (`storage_grid` und `account_stats` beim Schmelzen, `assert_same` im Test). Dictionaries, die sich ändern, werden vorher mit `duplicate()` kopiert.
- **Der Plan trägt das vorgerechnete Ergebnis** (`SmithingCraftPlan.storage_grid_with_item`, `SmeltingCraftPlan.inventory_after`). Eine Entscheidung, die das Ergebnis betrifft (passt es?), fällt deshalb im Plan, und `apply` kann nichts mehr ablehnen oder verwerfen. Gibt es mehrere Gründe abzulehnen, gilt die Reihenfolge der Referenz (Rezept, Level, Material, Platz); ein Test hält die Reihenfolge fest.
- **Codes:** Hat die Referenz keinen eigenen Code, die vorhandenen wiederverwenden (`Eligibility.get_recipe_blocker`: `RECIPE_*`); neue Codes nur, wo sonst eine Information fehlt (`SMELTING_INVENTORY_FULL`). Ein Code aus dem Raster (`GRID_NO_SPACE`) wird vom Aufrufer übersetzt: `InventoryGrid.add_item_with_full_failure(…, full_code, full_message)`. `GRID_UNKNOWN_ITEM` loggt die Hilfsfunktion mit Item- und Instanz-ID. Die Domain loggt sonst nie; Ausnahme sind Zustände, die nach `GameContent.validate()` unmöglich sind und sonst als falscher Fehler erschienen (`SMELTING_UNKNOWN_OUTPUT_ITEM` bei unbekanntem Ergebnis-Item).
- **Wertobjekte** (`AccountStats`, `SkillProgress`, `SkillSet`, `CombatRunTotals`): `create` prüft mit `assert` (Programmierfehler), eine Änderung ist ein neues Objekt (`with_progress`, `add_crafted_equipment`, `add_combat_run_totals`). Ein Feld je Skill mit `match` in `get_progress`/`with_progress` statt `Dictionary[SkillType, …]`: Ein Skill kann nicht fehlen, ein neuer Skill bricht an jeder Stelle mit `assert(false, …)`.
- **Ereignistexte** stehen in `GameEvent.crafted` und `GameEvent.level_up`, nicht in den Herstell-Funktionen. Der Skill-Name in „smithing ist jetzt Level 2!" ist `Skills.get_key_name(…).to_lower()`.
- **Testaufbau:** Domain-Tests laden die echte `game_content.tres` (Werte von Hand aus der Referenz gerechnet, im Testkopf notiert). Was die echten Inhalte nicht hergeben (16 Rohstoffe, Menge 3, gesperrtes Rezept, Item ohne Form), baut ein kleiner Inhalt aus `ContentFixture` bzw. `SmeltingFixture`. Eine Schleife über alle echten Rezepte mit einer Tabelle `[Rezept, Level, Zutat, Menge, Ergebnis, XP]` nagelt die Config-Werte fest.

## 15. Würfel: RandomNumberGenerator, Seeds und reine Kerne

**Vorlage:** `src/domain/boss_loot.gd` (`roll_boss_loot_offer`, `pick_weighted_index`), `tests/domain/test_boss_loot.gd`, `tests/domain/boss_loot_fixture.gd`

- Eine würfelnde Funktion bekommt `rng: RandomNumberGenerator` als Parameter und nutzt `rng.randf()`; ein Zug verbraucht genau einen Wurf. Ein Test mit einem zweiten Generator desselben Seeds (`twin`) sichert das (`test_an_offer_uses_one_roll_per_picked_item`): Ändert sich die Zahl der Würfe, ändern sich die Ergebnisse aller Seeds in den anderen Tests.
- **Die Abbildung „Wurf → Ergebnis" ist eine eigene reine Funktion** (`pick_weighted_index(drops, roll)`). Grenzfälle („0,10 liegt schon im nächsten Bereich") lassen sich einem Generator nicht vorgeben, an der reinen Funktion schon. `randf()` liefert Werte in [0, 1] (nicht [0, 1) wie `Math.random()`): Der obere Rand braucht den Rückfall auf das letzte Element, ein Test deckt ihn ab.
- **Zugfolgen mit festem Seed:** Mit einem Einmal-Skript Seeds suchen, deren erste Würfe in die gewünschten Bereiche fallen (`rng.seed = n; r1 = rng.randf(); r2 = rng.randf()`), Seed und Würfe im Testkopf notieren und das erwartete Ergebnis von Hand aus den Gewichten rechnen, nicht aus dem Godot-Code.
- Eigenschaften über viele Züge (nie doppelt, immer die Anzahl, nie Chance 0, Verhältnis der Gewichte im Toleranzband der Referenz) laufen mit einem Seed durch eine Schleife; das ist deterministisch und trotzdem aussagekräftig.

## 16. Stolperfallen aus Phase 4a

- **`push_error` in getestetem Code lässt den Test scheitern**, bis er den Fehler mit `assert_push_error("Teil des Texts")` bestätigt (GUT 9.7.1, je Fehler eine Bestätigung, Groß-/Kleinschreibung egal). So prüft man den Datenfehler-Pfad der Domain (`GRID_UNKNOWN_ITEM`, unbekannte Beute-ID).
- **`godot` steht nur in PowerShell im PATH** (`C:\Godot\godot.cmd`), nicht in Git Bash. Einmal-Skripte starten mit `cmd /c "godot --headless --path . -s <absoluter Pfad>"` aus PowerShell; das Skript darf außerhalb des Projekts liegen (Scratchpad) und braucht vorher `godot --headless --path . --import`, wenn es neue `class_name`-Klassen nutzt.
- **Referenzdaten nicht abtippen:** Node (v22) importiert die TS-Datei direkt (`node --experimental-strip-types skript.mjs`, `import … from "file:///C:/…"`) und gibt JSON aus. Ein Generator macht daraus das Godot-Einmal-Skript für neue `.tres`, den Text für bestehende `.tres` und die Erwartungstabelle des Tests (Phase 4a: zehn Warlock-Items, ihre Upgrade-Einträge und Dropchancen).
- **Eine große bestehende `.tres` nicht neu speichern** (`item_upgrade_config.tres`, `game_content.tres`): Godot würde die Sub-Resource-IDs neu vergeben, und der Diff wird riesig. Stattdessen Text einfügen: neue `[sub_resource]`-Blöcke mit eigenen IDs vor `[resource]`, `[ext_resource]`-Zeilen, die Listenzeile verlängern; das Zeilenende der Datei erhalten.
- **Testdatei mit mehr als 20 öffentlichen Funktionen** (`before_all` zählt mit) teilen und die gemeinsamen Hilfen in eine Fixture mit `class_name` legen (`SmeltingFixture`, `BossLootFixture`).
- **`for`-Variablen brauchen auch in Tests einen Typ** (`for warlock_item: GridEquipmentItemDef in …values()`); sonst meldet der Runner einen Ladefehler (Exit 2), obwohl alle Tests grün sind.
- **Ein Bash-`cd` in das Referenzprojekt verschiebt das Arbeitsverzeichnis** der anderen Werkzeuge. Dort mit absoluten Pfaden lesen oder danach zurückwechseln.
- **Äquivalente Mutanten:** `InventoryStock.adjust_quantity` lehnt Menge 0 und unbekannte IDs selbst ab. Fällt ein Guard davor weg (`quantity <= 0`, das `continue` nach dem Logging), bleibt jeder Test grün, weil sich das Verhalten nicht ändert. Das ist kein Testloch; der Test für das Logging selbst (`assert_push_error`) fängt den Mutanten ohne `push_error`.

## 17. Dictionary-Grenze: Schreiben, Lesen, Prüfen, Speichern

**Vorlage:** `src/domain/save_data.gd` (`to_dict`, `from_dict`), `save_dict_reader.gd`, `save_content_check.gd`, `src/adapters/save_repository.gd` mit `local_file_save_repository.gd`, Tests `tests/domain/save_fixture.gd`, `save_reader_test_case.gd`, `tests/adapters/save_file_test_case.gd`

- **Schreiben:** `to_dict` gibt ein untypisiertes Dictionary zurück, auch aus typisierten Maps (`_int_map_to_dictionary`): An der Grenze zur Datei gibt es keine Typen, und ein typisiertes Dictionary nähme in einem Ablehnungs-Test den falschen Wert (4.5 statt 4) gar nicht erst an. Die Feldnamen stehen einmal als `KEY_*`-Konstanten, beide Richtungen nutzen sie.
- **Lesen in drei Schritten, erste Ablehnung gewinnt:** (1) `SaveDictReader`: Version, Form (genau die Felder, keine unbekannten), ganze Zahlen, Wertebereiche ohne Inhalt; (2) `SaveContentCheck`: alles, was `GameContent` braucht, als Liste von `Callable`s (`[_check_skills, _check_inventory, …]`, jede gibt ein `Outcome`); (3) Reparatur. `from_dict` verändert das Dokument nie (ein Test vergleicht es mit einer tiefen Kopie).
- **Der Leser merkt sich den ersten Fehler** (`_failure`) und liest mit Ersatzwerten weiter, damit die `create`-Funktionen mit `assert` nie einen ungültigen Wert sehen. Hilfen: `_require(bedingung, code, text)`, `_read_int`, `_has_exactly_keys`. Zahlen aus JSON sind `float`: `_is_whole_number` akzeptiert 3.0, lehnt 1.5 und alles ab 2 hoch 53 ab.
- **Codes:** die der Referenz, wo die Bedeutung gleich ist (`save-character`); neu nur, was dort ein Typ ausdrückt (`SAVE_INVALID_STRUCTURE`). Ein Wert, der keine Zahl ist, ist ein Strukturfehler, eine Zahl außerhalb des Bereichs bekommt den Code des Feldes.
- **Tests:** Ein gültiges Dokument (`SaveFixture.rich_document()`), genau ein Teil wird kaputtgemacht, `assert_rejected(outcome, code, text)` prüft Code und Meldung. Die Fixture hat selbst einen Test (`test_the_rich_save_is_valid_for_the_real_content`), sonst prüften alle Ablehnungs-Tests etwas anderes als gedacht. Gemeinsame Hilfen stehen in einer Basisklasse mit `class_name` (`SaveReaderTestCase extends GutTest`); die Testdateien erben davon.
- **Repository:** Abstrakte Basis (`@abstract class_name SaveRepository`) mit `save_game`/`load_game`, beide geben ein `Outcome` und werfen nie. Der Datei-Adapter bekommt den Pfad als Parameter (`_init(save_path = DEFAULT_SAVE_PATH)`); seine Tests schreiben in `OS.get_temp_dir()/theendboss_save_test_…` und löschen es in `after_each` (`SaveFileTestCase`). „Fehlt die Datei?" fragt man mit `FileAccess.open` und `FileAccess.get_open_error() == ERR_FILE_NOT_FOUND`, nicht mit `file_exists` (ein Ordner an der Stelle wäre sonst „fehlt").

## 18. Stolperfallen aus Phase 4b

- **`JSON.parse_string` liefert alle Zahlen als `float`.** Der Leser wandelt ganze Zahlen zurück. `JSON.stringify(daten, einrückung, sort_keys, full_precision)` schreibt ohne `full_precision = true` nur etwa 15 Stellen (0.1 + 0.2 wird 0.3, 1/3 wird 0.333333333333333) und verliert beim Laden Stellen.
- **`DirAccess.rename_absolute` ersetzt die Zieldatei;** unter Windows entfernt Godot sie zuerst und verschiebt dann. Atomar im strengen Sinn ist das nur auf Linux und macOS.
- **Typisierte Dictionaries ändern den Wert beim Schreiben** (`Dictionary[String, int]["a"] = 4.5` gibt 4 oder einen Fehler). Wer einen kaputten Wert in ein Test-Dokument schreiben will, braucht ein untypisiertes Dictionary.
- **Mutationen per `sed` greifen nicht, wenn `gdformat` die Zeile umbrochen hat** oder das Muster Anführungszeichen mit Backslash enthält. Nach jeder Mutation `diff -q` gegen das Original (oder `grep` des geänderten Musters) prüfen, sonst gilt eine „überlebte" Mutation fälschlich als Testloch. Wirklich nicht testbar: ein Schreibfehler mitten im Schreiben (voller Datenträger).
- **Die Grenze von 20 öffentlichen Funktionen gilt je Datei:** Die Tests einer Datei zählen mit `before_all`, `before_each` und `after_each`; Hilfen und Hooks in einer Basisklasse zählen für die Unterklasse nicht (so wurde aus einer Testdatei mit 25 Funktionen eine Basisklasse und zwei Dateien).
- **Shell-Heredocs mit sehr langem Testinhalt** brachen zweimal wegen eines Anführungszeichens im Inhalt ab. Lange Dateien mit dem Write-Werkzeug schreiben, kurze Textersetzungen mit einem `.mjs`-Skript (Zeilenende der Datei erhalten).
- **Integerdivision in Tests meldet die Warnung `INTEGER_DIVISION`** (z. B. `hat_index / 2`): `floori(hat_index / 2.0)` oder `int(länge / 2.0)`.
- **Ein Test, der Ordner im Temp-Verzeichnis anlegt, muss sie auch wieder löschen** (zuerst Unterordner, dann Dateien, dann der Ordner selbst); sonst sammeln sich Reste. Nach dem Lauf prüfen: keine `theendboss_save_test_*` im Temp-Verzeichnis, keine `savegame.json` unter `%APPDATA%\Godot\app_userdata\TheEndboss`.

## 19. Autoload ohne `class_name`, Tests mit eigener Instanz

**Vorlage:** `src/autoloads/save_service.gd`, `src/autoloads/game_state.gd`, `tests/autoloads/game_state_test_case.gd`, `save_service_test_case.gd`, `tests/adapters/fake_save_repository.gd`

- **Kein `class_name` im Autoload-Skript:** Er würde den Autoload-Namen verdecken (`GameState` wäre dann die Klasse, nicht der Singleton). Tests laden das Skript (`const GameStateScript = preload("res://src/autoloads/game_state.gd")`) und typisieren damit (`var game_state: GameStateScript`).
- **Tests nehmen eine eigene Instanz:** `autofree(GameStateScript.new())`, nie im Szenenbaum, `_notification(NOTIFICATION_WM_CLOSE_REQUEST)` direkt aufgerufen. Abhängigkeiten kommen über `setup(...)` herein (`GameState.setup(content, save_service)`, `SaveService.setup(repository)`); `_ready()` ist nur die Zusammenstellung der Produktion (Inhalt laden, Debug-Prüfung). So berührt kein Testlauf den echten Spielstand. Der echte Autoload ist ein Singleton und behält seinen Zustand zwischen Tests: Wer ihn braucht (Smoke-Test in 5b), ruft `setup` selbst auf.
- **Der Autoload lädt nichts von selbst:** Das Laden des Spielstands ist `start()`, aufgerufen von der Hauptszene. Ein Registrierungstest (`test_autoload_registration.gd`) prüft, dass die Autoloads in `project.godot` stehen, der Inhalt geladen und gültig ist und der Spielstand unberührt bleibt.
- **Reihenfolge in `project.godot`:** Ein Skript, das den Autoload-Namen benutzt (`SaveService` in `GameState._ready`), lädt nur, wenn der Autoload eingetragen ist (sonst `Identifier "SaveService" not declared`). Der Eintrag kommt im selben oder in einem früheren Commit; eine `project.godot` nach dem Lauf mit `git diff` prüfen, ob Godot sie umgeschrieben hat.
- **Fälschung statt Datei:** `FakeSaveRepository` hat `save_outcome`, `load_outcome`, `set_aside_outcome` zum Vorgeben und `saved_documents`, `set_aside_times`, `load_count` zum Prüfen. Ein Integrationstest je Weg nimmt dazu das echte `LocalFileSaveRepository` im Temp-Verzeichnis (`SaveFileTestCase`).
- **Basisklasse der Tests** (`GameStateTestCase`): `start_with(save_data)` lädt über die Fälschung, leert die Schreibvorgänge und beginnt erst dann, die Signale zu beobachten, damit ein Test nur sieht, was seine Aktion auslöst. `assert_saved_once()` (genau ein Schreiben, und es ist der Stand des Spiels), `assert_rejected_without_effect(outcome, code, state_before)` (Code, kein Signal, kein Schreiben, derselbe Stand).
- **Aktion = Guard, plan, apply, Stand ersetzen, Signale, speichern.** `GameState` baut den kleinen Zustand der Domain (`CraftingState`, `ItemUpgradeState`, `BossLootClaimState`) aus der `SaveData`, führt `plan_*` aus, gibt bei einem Fehlschlag das `Outcome` unverändert zurück und übernimmt sonst das Ergebnis von `apply_*` mit `SaveData.with_*`. Welche Signale kommen, folgt aus dem Vergleich der Teile alt gegen neu; Voraussetzung ist, dass kein Wertobjekt je verändert wird.
- **`push_error` im geprüften Code lässt den Test scheitern,** bis er es mit `assert_push_error("Text")` bestätigt (jeder Fehler einmal). Den Wortlaut prüft man mit `get_errors()` und `contains_text`; danach `handled = true`.

## 20. Stolperfallen aus Phase 5a

- **Zeilenenden: überall LF** (seit Beschluss 32; `git ls-files --eol` zeigt nur `w/lf` und `w/none`). `gdformat` schreibt unter Windows CRLF, deshalb formatiert man mit `tools/format.ps1`, nie mit `gdformat` allein. Ein Skript, das Text ersetzt, schreibt mit `[IO.File]::WriteAllText(pfad, text, (New-Object Text.UTF8Encoding($false)))` zurück: `Set-Content` in Windows PowerShell 5.1 schreibt ein BOM, an dem `gdlint` scheitert. Wer eine `.tres` oder `.tscn` von Hand ändert, behält LF (sie sind nicht Teil von `format.ps1`).
- **Mutationsproben als Skript:** Für jede Mutation das Original ersetzen, `powershell -File tools/run_tests.ps1` laufen lassen (Exit ≠ 0 heißt: erkannt), im `finally` das Original zurückschreiben und am Ende mit `diff -q` gegen eine Kopie prüfen. Ein Muster, das nicht passt, ist ein Fehler des Skripts und kein überlebender Mutant.
- **Äquivalente Mutanten gibt es auch hier:** Dass `SaveService.load_game` nach einem Fehler `_current_save_data` auf `null` setzt, ändert nichts, solange der Service blockiert ist (`request_save` kehrt dann zuerst zurück). Das ist doppelte Sicherheit und kein Testloch.
- **`godot --headless --path .` ohne Hauptszene hängt:** Es meldet „Can't run project: no main scene defined" und beendet sich nicht (auch ohne Autoloads). Als Startprobe taugt der GUT-Lauf (`-s addons/gut/gut_cmdln.gd`), der alle Autoloads lädt; für einen Einzelversuch einen Prozess mit Zeitlimit starten.
- **Vor dem Beenden eines Godot-Prozesses die Befehlszeile prüfen** (`Get-CimInstance Win32_Process`): Der Editor des Entwicklers kann auf demselben Projekt laufen und darf nicht beendet werden. Ein hängender Lauf besteht aus zwei Prozessen (Konsolen-Starter und Godot), beide gehören zusammen.
- **`Remove-Item -Recurse` auf einer Variablen wird vom Werkzeug blockiert.** Ein Temp-Ordner geht mit `cmd /c rd /s /q "<voller Pfad>"`.
- **Die gdlint-Reihenfolge ist Signale, Enums, Konstanten, exportierte Variablen, öffentliche, private** (`class-definitions-order`); ein Autoload mit Enum und Signalen muss die Signale vor das Enum setzen.

## 21. Oberfläche: Bausteine, Panels, Szenen und Tests

**Vorlage:** `src/ui/recipe_list.gd` (Baustein), `src/features/smelting/smelting_panel.gd` (Panel), `src/features/main/main.gd` (Hauptszene), `tests/ui/test_recipe_list.gd`, `tests/features/test_smelting_panel.gd`, `tests/features/ui_state_test_case.gd`

- **Baustein oder Panel.** Ein **Baustein** (`src/ui/`, z. B. `RecipeList`, `SkillBadge`) kennt den `GameState` nicht: Er zeigt, was ihm eine `show_*`-Funktion übergibt (`show_recipes(recipes, game_content, skill_level, owned_quantities, selected_recipe_id)`), und meldet Klicks per Signal (`recipe_selected(recipe_id)`). Ein **Panel** (`src/features/…`) ist das einzige, das den `GameState` liest und seine Aktionen aufruft. Aktionen geben ein `Outcome` zurück; ein Fehlschlag wird als Meldung gezeigt (`outcome.message`), nie verschluckt.
- **Panel = `refresh()`** (Beschluss 35): liest `GameState` (mit `has_game()` als Guard: „noch nicht geladen“), füllt die Bausteine, läuft einmal in `_ready()` und bei jedem Signal (`load_state_changed`, `skill_changed`, `inventory_changed`, …). Es hält keinen Spielzustand, nur Zustand der Oberfläche (gewähltes Rezept, letzte Meldung). Signale des Autoloads verbindet man in `_ready()`; ein freigegebenes Panel trennt sich selbst.
- **Aussehen im Theme, Zahlen in Configs.** Eine Szene setzt nur den Namen einer Theme-Variante (`theme_type_variation = &"DimLabel"`); Farben, Rahmen, Abstände und Schriftgrößen stehen in `src/ui/theme.tres`. Ein Zahlenwert der Darstellung, der aus der Referenz kommt (Symbolgrößen, Listenbreite, Abblendung), ist eine Config-Resource (`RecipeUiConfig`, `ItemIconConfig`) mit Config-Test (Regel 8). Eine neue Variante kommt als Text in die `[resource]`-Sektion von `theme.tres` (alphabetisch, ohne das Theme neu zu speichern); `tests/ui/test_theme.gd` findet jede Variante, die eine Szene nennt und das Theme nicht kennt.
- **Container statt Positionen.** `MarginContainer`, `HBox`/`VBox`, `GridContainer`, `PanelContainer`; Größen nur als Mindestgröße (`custom_minimum_size`) oder Größen-Flags, nie als Position. Liegt ein Knopf unter Inhalt (`RecipeListEntry`: `MarginContainer` mit dem Knopf `%Frame` als erstem Kind und dem Inhalt darüber), bekommt der Inhalt `mouse_filter = IGNORE`, sonst fängt er den Klick.
- **Eine Szene setzt Kinder in eine andere Szene** (`TitledPanel`): Die einbindende Szene hängt ihre Knoten als Kinder der Instanz ein, das Panel verschiebt sie in `_ready()` in seinen Inhaltsbereich (`child.reparent(content)`). Die Besitzer bleiben erhalten, `%Name`-Verweise der einbindenden Szene gelten danach weiter.
- **Wer vor dem Einhängen aufgerufen wird,** speichert den Wert und wendet ihn in `_ready()` an (`PlaceholderPanel.show_feature`: `@onready`-Variablen sind vor `_ready()` null); die Hauptszene muss sonst erst `add_child` aufrufen.
- **Tests der Bausteine** sind einfache `GutTest`-Dateien ohne `GameState`: die Szene laden (`const XScene = preload(...)`), mit `add_child_autofree` einhängen, die `show_*`-Funktion aufrufen, Knoten über `get_node("%Name")` prüfen, Klicks mit `button.pressed.emit()` nachstellen, `watch_signals` und `assert_signal_emitted_with_parameters` für Signale. **Tests der Panels** erben von `UiStateTestCase`: Er richtet den echten Autoload `GameState` mit einer `FakeSaveRepository` ein (`SaveService.setup(repository)`, `GameState.setup(content, SaveService)`) und stellt ihn nach dem Test wieder auf „kein Repository, kein Spiel“ (`SaveService.setup(null)`), so berührt nie ein Test den echten Spielstand. `start_game_with(save_data)` lädt wie die Hauptszene (`GameState.start()`).
- **Unique-Namen (`%Name`) gelten je Besitzer-Szene.** Aus einem Test erreicht man einen Knoten einer eingebundenen Szene über die Kette: `panel.get_node("%Detail").get_node("%CraftButton")`.
- **Szenen schreiben:** Der Text einer `.tscn` ist von Hand gut zu schreiben (Kopf `[gd_scene format=3]`, `[ext_resource …]`, Knoten mit `parent=`, `unique_name_in_owner = true`, `theme_type_variation = &"Name"`); ein Einmal-Skript (`extends SceneTree`, `load(pfad)`, `ResourceSaver.save`, `ResourceSaver.set_uid` wenn noch keine uid) bringt die Datei danach in die Form, die der Editor schreibt. Neue `.tres` (Config, Registry) entstehen wie in Abschnitt 1 mit einem Einmal-Skript.
- **Layout prüft man mit `tools/screenshot.gd`** (siehe `NOTES.md`): je Szene ein Bild bei 1920x1080 und 1280x720, nach jeder Änderung am Theme oder an Spaltenbreiten. Texte, die bei 1280x720 unter rund 12 px fallen, sind zu klein; abgeschnittene Wörter (`Kupferbarre|n`) zeigen eine zu schmale Spalte.

## 22. Stolperfallen aus Phase 5b

- **`godot` aus der Git Bash hängt** (auch mit `cmd.exe /c`): Einmal-Skripte und Startproben nur aus PowerShell starten (`cmd /c "godot --headless --path . -s <Skript>"`). Ein Skript mit Parse-Fehler beendet sich dabei nicht; die Schleifenvariable braucht einen Typ (`for name: String in …`).
- **Ein `@export`-Verweis auf einen Knoten in der einbindenden Szene wird nicht aufgelöst,** wenn er auf ein Kind einer eingebundenen Szene zeigt (`RecipeLayout.detail = NodePath("Detail")` blieb `null`). Der Besitzer der Szene setzt ihn in `_ready()` im Code.
- **`Button.set_pressed_no_signal(true)` schaltet die `ButtonGroup` nicht um:** Zwei Knöpfe der Gruppe können dann gedrückt aussehen. Ein Klick des Spielers ist in Ordnung (`toggled` und `pressed`); wer in einem Skript wählt, setzt `button_pressed = true`.
- **Eine Szene, die als Container-Wurzel allein gerendert wird,** bekommt nur ihre Mindestgröße: ein Panel in `tools/screenshot.gd` sieht ohne den umgebenden Container zu schmal aus (Texte brechen Buchstabe für Buchstabe).
- **`Label` mit `autowrap_mode` und fast keiner Breite** bricht jeden Buchstaben um; der Elterncontainer muss Breite geben (Mindestbreite der Spalte).
- **`ProgressBar.value` begrenzt selbst** auf `min_value` bis `max_value`: Das `clampf` davor ist durch keinen Test zu fassen (äquivalenter Mutant), steht aber als Port der Referenz.
- **`gdlint`-Reihenfolge:** `@export var` vor `var` und vor `@onready var` (`class-definitions-order`).
- **Zeilenlänge 100 gilt auch für Kommentare.** Ein Skript, das lange Kommentarzeilen am letzten Leerzeichen umbricht, hinterlässt Einzelwörter; danach den Absatz neu füllen (oder die Zeile gleich kürzer schreiben).
- **Backslashes in Python-Skripten über das Bash-Werkzeug** werden einmal entschärft: `\\n` kommt als `\n` (Zeilenumbruch) an. Für ein Backslash im Muster `chr(92)` nehmen.
- **`remove_child` vor `queue_free`,** wenn danach gezählt wird (`get_child_count`): `queue_free` entfernt den Knoten erst am Ende des Bilds.
- **Die Autoloads sind in einem `-s`-Skript im Baum, ihr `_ready()` läuft aber erst mit dem ersten Bild** (`await process_frame`, bevor man `GameState` benutzt).
- **Mutationsproben für Oberflächen** wirken wie in Abschnitt 13: Vergleichszeichen, vertauschte Zweige, ausgelassene Zeilen. Gefunden hat sie in 5b ein fehlendes Test-Szenario (Registry mit fehlendem Eintrag). Eine Mutation, die das echte Repository verdrahten würde, nicht ausführen (sie schriebe den echten Spielstand).

## 23. Screens: Texte in der Config, Fragen an den GameState, Zustand der Oberfläche

**Vorlage:** `src/features/smithing/smithing_panel.gd` mit `smithing_recipe_detail.gd` und `src/config/smithing_ui_config.gd`, `src/features/character/stat_list.gd` mit `stat_row.gd`, `src/features/profile/reset_progress_button.gd`

- **Texte einer Funktion als Config-Resource** (`SmithingUiConfig`): Die Szene hat `@export var ui_config` und setzt die Texte in `_ready()` (Überschriften in Großbuchstaben mit `to_upper()`); Vorlagen mit Platzhaltern (`"Schmiede-Level %d"`, `"%s hergestellt, +%d XP."`) prüft `validate()` auf die Platzhalter in der richtigen Reihenfolge, denn ein falscher Platzhalter bricht erst beim Einsetzen. Die Meldungen der Domain (`Outcome.message`) stehen nicht in der Config: Ein Text, zwei Orte, wäre eine Quelle für Abweichungen.
- **Ein Panel fragt, es rechnet nicht.** Braucht ein Panel eine Entscheidung der Domain (`plan_smithing_craft`: darf das Rezept jetzt hergestellt werden?), bekommt der `GameState` eine lesende Frage (`check_smithing_recipe`), die dieselbe `plan_*`-Funktion mit dem Zustand des Spiels ruft und das `Outcome` zurückgibt. Das Panel baut keinen Domain-Zustand (`CraftingState`) aus `save_data` nach. Test der Frage: dieselbe Antwort wie die Aktion (`test_the_check_agrees_with_the_craft`), nichts geändert, kein Signal, nichts gespeichert.
- **Der Detail-Baustein bekommt den Grund als `Outcome`** (`show_recipe(…, blocker)`) und zeigt `blocker.message` unter dem Knopf; der Code steuert nur das Aussehen (rotes Level bei `SMITHING_LEVEL_TOO_LOW`). Ein Test je Fehlercode mit der Meldung der Domain; die Reihenfolge der Gründe (Level vor Material vor Lager) hält ein eigener Test fest.
- **Anzeigereihenfolge mit stabiler Sortierung:** `Array.sort_custom` ist nicht stabil. Eine Liste nach Level, in der gleiche Level die Reihenfolge der Config behalten, ist ein Insertion-Sort (`SmithingPanel.sort_recipes_by_level`), getestet mit gemischten Leveln.
- **Zweistufige Bestätigung** (`ResetProgressButton`): ein Enum `Step { IDLE, CONFIRMING }` als Zustand der Oberfläche, `refresh()` blendet je Stufe die Knöpfe ein und aus, die Aktion (`GameState.reset_progress`) läuft erst im zweiten Schritt. Tests: erster Klick ändert nichts und speichert nichts, Abbrechen ebenso, Bestätigen setzt zurück und speichert genau einmal.
- **Baustein oder Panel, auch für Zeilen:** `StatRow` (zeigt `show_stat(definition, breakdown)`, kennt den `GameState` nicht), `StatList` (liest `get_final_stats()`). Ein Klick-Knopf unter dem Inhalt (`Frame`, `toggle_mode`, Inhalt mit `mouse_filter = IGNORE`) ist das Muster der Listeneinträge; `set_pressed_no_signal` hält die Knopfstellung gleich dem eigenen Zustand (ein Test löst `pressed.emit()` aus, das den Knopf nicht umschaltet).
- **Jede Signal-Verbindung eines Panels braucht einen eigenen Test.** Eine Aktion meldet meist mehrere Signale (Herstellen: `inventory_changed`, `grid_changed`, `skill_changed`, `account_stats_changed`); löscht jemand eine Verbindung, bleibt jeder Aktions-Test grün. Der Test ändert deshalb den Stand hinter dem Rücken des Panels (`GameState.save_data = …`) und löst nur das eine Signal aus; ein Gegenstück mit dem Signal eines anderen Skills zeigt, dass es nicht zu viel auffrischt.
- **Teilung von Testdateien:** gemeinsame Hilfen in eine Basisklasse mit `class_name` (`SmithingPanelTestCase`, `SmithingDetailTestCase`, `MainTestCase`, `MainRealFileTestCase`), die Tests nach Thema auf mehrere Dateien (Anzeige, Meldungen, Herstellen). Hilfen der Basisklasse zählen für die 20 öffentlichen Funktionen der Unterklasse nicht (Abschnitt 18, Stolperfallen aus 4b).
- **Abläufe des Spielers mit der echten Datei** (`test_main_screens_with_real_file.gd`): Knöpfe über ihren Text finden (`find_button`), Aktionen mit `pressed.emit()`, „Schließen“ als `first_main.free()` und ein neuer `start_game()`; am Ende prüfen, welche Dateien im Temp-Verzeichnis liegen (keine Sicherung).

## 24. Stolperfallen aus Phase 6a

- **`find_child("Name", true, false)` liefert den ersten Knoten dieses Namens im ganzen Baum.** `StatList` hieß auch der `ItemStatList`-Knoten im Schmiede-Detail, davor im Baum; der Test bekam den falschen. Nach der Klasse suchen: `find_children("*", "StatList", true, false)[0]`.
- **`Resource.duplicate(true)` teilt externe Sub-Resources** (`feature_flags.tres` in `game_content.tres`): `content.feature_flags.dungeon = false` veränderte die gecachte Datei für alle späteren Tests (sichtbar erst, als eine Testdatei vor den anderen lief). Ein Test, der eine Config abwandelt, dupliziert flach (`duplicate()`) und setzt ein eigenes Objekt in das Feld; geladene `.tres` werden nie verändert (Abschnitt 9).
- **`gdformat` zieht eine eingeklammerte Zeichenkette wieder auf eine Zeile**, auch wenn sie über 100 Zeichen lang wird (`gdlint` meldet dann `max-line-length`). Ein langer Standardtext in einem `@export` braucht `:=` statt `: String =` (acht Zeichen weniger) oder wird kürzer.
- **Aus `Array[T]`-Wörterbüchern** (`boss_records.values()`) iteriert man mit Typ: `for boss_record: BossRecord in …values()`.
- **Szenen mit dem Shell-Heredoc zu schreiben bricht ab** (Abschnitt 18); `Write` und danach das Einmal-Skript `resave.gd` (`load`, `ResourceSaver.save`, `set_uid`), das die uid vergibt.
- **Layout mit Auswahl und Zustand ansehen:** `tools/screenshot.gd` nimmt auch eine Szene außerhalb des Projekts. Eine kleine Hilfsszene im Scratchpad (Umgebungsvariablen `SHOT_PANEL`, `SHOT_RECIPE`, `SHOT_EQUIP`, …) hängt das Panel ein, klickt ein Rezept an, legt Ausrüstung ins aktive Raster oder öffnet die Frage; so sieht man Zustände, die der Zustand `rich` allein nicht erreicht.
- **Ein neues Theme-Aussehen, das ein bestehendes wiederholt**, kopiert die Zeilen der Variante unter neuem Namen in die `[resource]`-Sektion (`StatRowButton` = `RecipeEntryButton`, gleiche `SubResource`-Verweise) und bleibt alphabetisch.
