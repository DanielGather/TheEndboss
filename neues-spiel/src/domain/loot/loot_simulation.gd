class_name LootSimulation
extends RefCounted
## Die Beute-Simulation fürs Balancing (PRD_Beute_Fortschrittskette 15, Dev-Werkzeug): so viele
## Kills auf einer Stufe eines Dungeons, gleichmäßig über seine Gegner verteilt, davon ein Anteil
## Elites mit Elite-Zusatz und Truhen (ohne die Grenze je Lauf, die Simulation ist kein Lauf; mit
## dem Truhen-Faktor der Relikte, `modifiers`).
## Würfelt mit denselben Regeln wie der Lauf (`EnemyDrops`, `LootRoller`, `ChestRoller`), aber ohne
## Feld und ohne Gutschrift. Rein: Zufall als Parameter.


## Die Summe je Item (ID -> Menge). `elite_share`: Anteil der Kills, die Elites sind (0 bis 1).
static func simulate(
	content: DungeonContent,
	dungeon: DungeonDef,
	tier: int,
	kill_count: int,
	elite_share: float,
	rng: RandomNumberGenerator,
	modifiers: RunModifiers = null
) -> Dictionary[String, int]:
	var chest_mult := modifiers.chest_chance_mult if modifiers != null else 1.0
	var totals: Dictionary[String, int] = {}
	var enemies: Array[EnemyDef] = []
	for entry in dungeon.enemy_pool:
		var enemy := content.get_enemy(entry.enemy_id)
		if enemy != null and not enemy is TreasureGoblinDef:
			enemies.append(enemy)
	if enemies.is_empty():
		return totals
	var boost := DropChanceBoost.for_tier(dungeon, tier)
	var pity := PityState.create(content.pity_rules)
	var elite_count := roundi(kill_count * clampf(elite_share, 0.0, 1.0))
	for kill in kill_count:
		var enemy := enemies[kill % enemies.size()]
		_add_all(totals, EnemyDrops.roll(enemy.drops, rng, 1.0, boost))
		if kill >= elite_count or dungeon.loot == null:
			continue
		if dungeon.loot.elite_bonus_table != null:
			_add_all(totals, LootRoller.roll(dungeon.loot.elite_bonus_table, tier, 1.0, pity, rng))
		if not dungeon.loot.has_chests():
			continue
		if not ChestRoller.rolls_elite_chest(content.chests, 0, rng, chest_mult):
			continue
		var chest_tier := ChestRoller.roll_elite_tier(content.chests, tier, pity, rng)
		_add_all(
			totals,
			ChestRoller.roll_contents(
				dungeon.loot.get_chest_tables(chest_tier), tier, 1.0, pity, rng
			)
		)
		var relic_id := ChestRoller.roll_relic(chest_tier, content.chests.relics, rng)
		if not relic_id.is_empty():
			totals[relic_id] = totals.get(relic_id, 0) + 1
	return totals


## Eine Tabelle für die Konsole: je Item eine Zeile mit Summe und Menge je 100 Kills.
static func describe(totals: Dictionary[String, int], kill_count: int) -> PackedStringArray:
	var lines := PackedStringArray()
	for item_id in totals:
		var per_hundred := totals[item_id] * 100.0 / maxi(kill_count, 1)
		lines.append("%-20s %8d  (%.1f je 100 Kills)" % [item_id, totals[item_id], per_hundred])
	return lines


static func _add_all(totals: Dictionary[String, int], rolled: Array[RolledItemDrop]) -> void:
	for rolled_drop in rolled:
		totals[rolled_drop.item_id] = totals.get(rolled_drop.item_id, 0) + rolled_drop.quantity
