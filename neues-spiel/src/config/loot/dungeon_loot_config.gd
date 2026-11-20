class_name DungeonLootConfig
extends Resource
## Die zusätzliche Beute eines Dungeons (PRD_Beute_Fortschrittskette 4.1), neben den Drops der
## Gegner (`EnemyDef.drops`). Ein Dungeon hat höchstens eine (`DungeonDef.loot`). Truhen kommen in
## einer späteren Etappe dazu.

@export_group("Elites")
## Wird bei jedem Elite ZUSÄTZLICH zu seinen Drops gewürfelt (Krypta: Eisenerz ab Stufe 3). Leer =
## keine Zusatzbeute.
@export var elite_bonus_table: LootTableDef

@export_group("Schatz-Goblin")
## Der Jackpot, wenn der Schatz-Goblin erlegt wird (PRD 7.4). Leer = in diesem Dungeon erscheint
## kein Schatz-Goblin.
@export var treasure_goblin_table: LootTableDef


## Prüft sich selbst (Regel 8). Ob es die Items und Schlüssel gibt, prüft `GameContent`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if elite_bonus_table != null:
		for problem in elite_bonus_table.validate():
			problems.append("elite_bonus_table: " + problem)
	if treasure_goblin_table != null:
		for problem in treasure_goblin_table.validate():
			problems.append("treasure_goblin_table: " + problem)
	return problems
