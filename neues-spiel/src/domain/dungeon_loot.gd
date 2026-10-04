class_name DungeonLoot
extends RefCounted
## Beute aus dem Dungeon (von Gegnern gedroppte Items) ins Inventar buchen (dungeonLoot.ts in
## TheIdle). Rein, kein I/O - `GameState` (Phase 5, `collect_dungeon_loot`) besitzt Zustand und
## Speichern. Die Beute eines Laufs ist ein `Dictionary[String, int]` (Item-ID -> Menge). Gebucht
## wird über die 16-Slot-Regel (`InventoryStock`): Ist die Kategorie voll, verfällt die Beute eines
## neuen Items. (Die Referenz zählte hier zusätzlich `accountResourceTotals`; die entfallen mit
## dem Idle-Spiel.) Gewürfelt wird nicht hier, sondern in Phase 8 (`rollEnemyDrops`).


## Das Inventar nach dem Buchen der Beute. Mengen von 0 oder weniger werden ignoriert, die
## Reihenfolge der Beute entscheidet, welches neue Item noch einen Slot bekommt. Eine unbekannte
## Item-ID wird mit Kontext geloggt und übersprungen (in der Referenz `console.error` in
## `adjustInventoryQuantity`). Das übergebene Inventar bleibt unverändert.
static func apply_dungeon_loot(
	inventory: Dictionary[String, int], loot: Dictionary[String, int], game_content: GameContent
) -> Dictionary[String, int]:
	var booked_inventory: Dictionary[String, int] = inventory.duplicate()

	for item_id in loot:
		var quantity := loot[item_id]
		if quantity <= 0:
			continue
		if game_content.get_item(item_id) == null:
			push_error(
				(
					'Dungeon-Beute: unbekannte Item-ID "%s" (Menge %d) wird übersprungen.'
					% [item_id, quantity]
				)
			)
			continue
		InventoryStock.adjust_quantity(booked_inventory, item_id, quantity, game_content)

	return booked_inventory


## Ob der Lauf überhaupt etwas eingesammelt hat.
static func has_dungeon_loot(loot: Dictionary[String, int]) -> bool:
	for item_id in loot:
		if loot[item_id] > 0:
			return true
	return false
