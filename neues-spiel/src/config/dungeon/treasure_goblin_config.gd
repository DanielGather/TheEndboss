class_name TreasureGoblinConfig
extends Resource
## Der Schatz-Goblin (PRD_Beute_Fortschrittskette 7): wann er erscheint
## (`TreasureGoblinSpawnTimer`), der Goblin selbst (`TreasureGoblinDef`) und seine Beute-Spritzer.
## Den Jackpot beim Tod hat jeder Dungeon selbst (`DungeonLootConfig.treasure_goblin_table`; ohne
## Tabelle erscheint dort keiner).

@export_group("Erscheinen")
## Aus = es erscheint nie ein Schatz-Goblin.
@export var enabled: bool = true
## Ab dieser Dungeon-Stufe kann er erscheinen.
@export var min_tier: int = 1
## Die erste Prüfung so viele Sekunden nach dem Laufbeginn.
@export var first_check_s: float = 60.0
## Danach alle so viele Sekunden eine Prüfung.
@export var check_interval_s: float = 30.0
## Chance je Prüfung (0 bis 1). Beispiel: 0,05 = 5 %; 8 Prüfungen in 5 Minuten ≈ 34 % je Lauf.
@export_range(0.0, 1.0, 0.01) var spawn_chance: float = 0.05
## In den letzten so vielen Sekunden eines normalen Laufs keine Prüfung mehr.
@export var no_spawn_last_s: float = 20.0
## Höchstens so viele je Lauf (im Endlos-Modus je angefangenes `endless_window_s`).
@export var max_per_run: int = 1
## Im Endlos-Modus gilt `max_per_run` je angefangenes Fenster dieser Länge (Sekunden). Beispiel:
## 300.
@export var endless_window_s: float = 300.0
## Der erste Goblin überhaupt ist im n-ten Lauf sicher (0 = aus). Macht das System früh sichtbar.
@export var first_goblin_guaranteed_run: int = 2
## Schlüssel des Pech-Ausgleichs in `pity_rules.tres`: so viele Läufe ohne Goblin, dann sicher.
@export var pity_key: String = "schatz_goblin_spawn"

@export_group("Texte")
## Ansage oben in der Mitte, wenn er erscheint.
@export var banner_text: String = "Ein Schatz-Goblin ist aufgetaucht!"
## Text an der Stelle, an der er erlegt wird.
@export var kill_text: String = "Schatz-Goblin erlegt!"
## Text an der Stelle, an der er entkommt.
@export var escape_text: String = "Entkommen!"

@export_group("Goblin")
## Der Goblin mit Flucht, Auftritt, Stärke und Sprites.
@export var goblin: TreasureGoblinDef

@export_group("Beute")
## Ein Spritzer bei jedem Verlust von `spill_every_hp_fraction` seines Lebens. Start: 1
## Kupferbarren garantiert.
@export var spill_table: LootTableDef


## Prüft sich selbst (Regel 8). Ob es den Referenzgegner, die Items und den Schlüssel gibt, prüfen
## `DungeonContent` und `GameContent`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if min_tier < 1:
		problems.append("min_tier muss mindestens 1 sein (ist %d)." % min_tier)
	problems.append_array(ConfigChecks.find_non_negative_problems("first_check_s", first_check_s))
	problems.append_array(ConfigChecks.find_positive_problems("check_interval_s", check_interval_s))
	problems.append_array(ConfigChecks.find_range_problems("spawn_chance", spawn_chance, 0.0, 1.0))
	problems.append_array(
		ConfigChecks.find_non_negative_problems("no_spawn_last_s", no_spawn_last_s)
	)
	if max_per_run < 0:
		problems.append("max_per_run muss mindestens 0 sein (ist %d)." % max_per_run)
	problems.append_array(ConfigChecks.find_positive_problems("endless_window_s", endless_window_s))
	if first_goblin_guaranteed_run < 0:
		problems.append(
			(
				"first_goblin_guaranteed_run muss mindestens 0 sein (ist %d)."
				% first_goblin_guaranteed_run
			)
		)
	if pity_key.is_empty():
		problems.append("pity_key fehlt.")
	for text_name: String in ["banner_text", "kill_text", "escape_text"]:
		if str(get(text_name)).strip_edges().is_empty():
			problems.append("%s fehlt." % text_name)
	if goblin == null:
		problems.append("goblin fehlt.")
	else:
		for problem in goblin.validate():
			problems.append("goblin: " + problem)
	if spill_table == null:
		problems.append("spill_table fehlt.")
	else:
		for problem in spill_table.validate():
			problems.append("spill_table: " + problem)
	return problems
