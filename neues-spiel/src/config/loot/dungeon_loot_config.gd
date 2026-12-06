class_name DungeonLootConfig
extends Resource
## Die zusätzliche Beute eines Dungeons (PRD_Beute_Fortschrittskette 4.1), neben den Drops der
## Gegner (`EnemyDef.drops`). Ein Dungeon hat höchstens eine (`DungeonDef.loot`).
##
## Eine Truhe würfelt jede Tabelle ihrer Stufe (PRD 8.2): So kann sie mehrere Auswahl-Gruppen haben
## (Material, später Verbrauchsgüter und Relikte), jede als eigene Tabelle mit eigenem
## `pick_count`.

@export_group("Elites")
## Wird bei jedem Elite ZUSÄTZLICH zu seinen Drops gewürfelt (Krypta: Eisenerz ab Stufe 3). Leer =
## keine Zusatzbeute.
@export var elite_bonus_table: LootTableDef

@export_group("Schatz-Goblin")
## Der Jackpot, wenn der Schatz-Goblin erlegt wird (PRD 7.4). Leer = in diesem Dungeon erscheint
## kein Schatz-Goblin.
@export var treasure_goblin_table: LootTableDef

@export_group("Truhen")
## Inhalt einer Bronze-Truhe: alle Tabellen werden gewürfelt. Leer bei allen drei Stufen = in diesem
## Dungeon fallen keine Truhen.
@export var bronze_chest_tables: Array[LootTableDef] = []
## Inhalt einer Silber-Truhe.
@export var silver_chest_tables: Array[LootTableDef] = []
## Inhalt einer Gold-Truhe.
@export var gold_chest_tables: Array[LootTableDef] = []

@export_group("Ausrüstung")
## Die Ausrüstung, die in diesem Dungeon fällt (PRD Item-Affixe 4.5 und 4.6): Teile, Tier-Fenster
## je Stufe, Fundchancen. `null` = hier fällt keine Ausrüstung.
@export var gear: GearDropConfig


## Fallen in diesem Dungeon Truhen? Nur mit Inhalt für jede Stufe.
func has_chests() -> bool:
	return (
		not bronze_chest_tables.is_empty()
		and not silver_chest_tables.is_empty()
		and not gold_chest_tables.is_empty()
	)


## Die Tabellen einer Truhen-Stufe.
func get_chest_tables(tier: ChestTier.Tier) -> Array[LootTableDef]:
	match tier:
		ChestTier.Tier.SILVER:
			return silver_chest_tables
		ChestTier.Tier.GOLD:
			return gold_chest_tables
	return bronze_chest_tables


## Alle Tabellen mit ihrem Namen (für die Prüfung der Verweise im `GameContent`).
func get_named_tables() -> Dictionary[String, LootTableDef]:
	var named: Dictionary[String, LootTableDef] = {}
	if elite_bonus_table != null:
		named["elite_bonus_table"] = elite_bonus_table
	if treasure_goblin_table != null:
		named["treasure_goblin_table"] = treasure_goblin_table
	for group_name: String in ["bronze_chest_tables", "silver_chest_tables", "gold_chest_tables"]:
		var tables: Array[LootTableDef] = get(group_name)
		for index in tables.size():
			if tables[index] != null:
				named["%s[%d]" % [group_name, index]] = tables[index]
	return named


## Prüft sich selbst (Regel 8). Ob es die Items und Schlüssel gibt, prüft `GameContent`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if elite_bonus_table != null:
		for problem in elite_bonus_table.validate():
			problems.append("elite_bonus_table: " + problem)
	if treasure_goblin_table != null:
		for problem in treasure_goblin_table.validate():
			problems.append("treasure_goblin_table: " + problem)
	for group_name: String in ["bronze_chest_tables", "silver_chest_tables", "gold_chest_tables"]:
		var tables: Array[LootTableDef] = get(group_name)
		for index in tables.size():
			if tables[index] == null:
				problems.append("%s[%d] fehlt." % [group_name, index])
				continue
			for problem in tables[index].validate():
				problems.append("%s[%d]: %s" % [group_name, index, problem])
	if gear != null:
		for problem in gear.validate():
			problems.append("gear: " + problem)
	return problems
