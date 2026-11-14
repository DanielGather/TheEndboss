class_name BossLoot
extends RefCounted
## Die reine Entscheidung "welche Items werden nach dem Sieg zur Auswahl angeboten" (bossLoot.ts in
## TheIdle). Hier steht keine Zahl, nur Logik; Items, Stats und Dropchancen stehen in den
## `BossLootTable`-Configs (`GameContent.boss_loot_tables`). Die Zufallsquelle kommt von außen
## (Regel 5): der `RandomNumberGenerator` ist ein Parameter, Tests geben einen festen Seed vor.


## Ein Index aus `drops`, gezogen nach Gewicht (`drop_chance`). `roll` ist eine Zufallszahl in
## [0, 1] wie `RandomNumberGenerator.randf()` (die Referenz hat `Math.random()` in [0, 1)).
static func pick_weighted_index(drops: Array[BossLootDrop], roll: float) -> int:
	var total_chance := 0.0
	for drop in drops:
		total_chance += drop.drop_chance

	var remaining_chance := roll * total_chance
	for drop_index in drops.size():
		remaining_chance -= drops[drop_index].drop_chance
		if remaining_chance < 0.0:
			return drop_index
	return drops.size() - 1  # nur bei Rundungsfehlern am oberen Rand erreichbar


## Zieht die Items, die nach dem Sieg zur Auswahl stehen: `offered_item_count` verschiedene Items,
## gewichtet nach `drop_chance` (ohne Zurücklegen - dasselbe Item wird nie doppelt angeboten). Items
## mit `drop_chance` 0 fallen nie. Gibt es weniger mögliche Items als gewünscht, werden alle
## angeboten. Jedes gezogene Item verbraucht genau einen Wurf (`randf()`). Gibt die Item-IDs in
## Ziehungsreihenfolge zurück; die Tabelle bleibt unverändert. `extra_items` sind Karten mehr als
## die Tabelle sagt (Boss-Stufe, PRD Balancing-Leiter 7.3).
static func roll_boss_loot_offer(
	loot_table: BossLootTable, rng: RandomNumberGenerator, extra_items: int = 0
) -> Array[String]:
	var remaining_drops := loot_table.get_droppable_drops()
	var offered_item_ids: Array[String] = []
	var wanted_count := loot_table.offered_item_count + extra_items

	while offered_item_ids.size() < wanted_count and not remaining_drops.is_empty():
		var picked_index := pick_weighted_index(remaining_drops, rng.randf())
		offered_item_ids.append(remaining_drops[picked_index].item_id)
		remaining_drops.remove_at(picked_index)
	return offered_item_ids
