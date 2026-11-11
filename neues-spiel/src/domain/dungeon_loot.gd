class_name DungeonLoot
extends RefCounted
## Beute aus dem Dungeon (von Gegnern gedroppte Items) ablegen (dungeonLoot.ts in TheIdle). Rein,
## kein I/O - `GameState` (`collect_dungeon_loot`) besitzt Zustand und Speichern. Die Beute eines
## Laufs ist ein `Dictionary[String, int]` (Item-ID -> Menge). Sie wird als Stapel abgelegt
## (`ItemHoldings.with_material_added`): erst in passende Taschen (Erzbeutel), dann ins Lager. Was
## nicht mehr hineinpasst, verfällt und steht im Ergebnis (PRD Inventar 4.5: "Lager voll"). (Die
## Referenz zählte hier zusätzlich `accountResourceTotals`; die entfallen mit dem Idle-Spiel.)
## Gewürfelt wird nicht hier, sondern in Phase 8 (`rollEnemyDrops`).


## Der Bestand nach dem Ablegen der Beute und was nicht mehr hineinpasste. Mengen von 0 oder weniger
## werden ignoriert, die Reihenfolge der Beute entscheidet, was noch Platz findet. Eine unbekannte
## Item-ID wird mit Kontext geloggt und übersprungen (in der Referenz `console.error` in
## `adjustInventoryQuantity`). Der übergebene Bestand bleibt unverändert.
static func apply_dungeon_loot(
	holdings: ItemHoldings, loot: Dictionary[String, int], game_content: GameContent
) -> DungeonLootBooking:
	var booked_holdings := holdings
	var lost_quantities: Dictionary[String, int] = {}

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
		var insertion := booked_holdings.with_material_added(item_id, quantity, game_content)
		booked_holdings = insertion.holdings
		if insertion.leftover_count > 0:
			lost_quantities[item_id] = insertion.leftover_count

	return DungeonLootBooking.create(booked_holdings, lost_quantities)


## Ob der Lauf überhaupt etwas eingesammelt hat.
static func has_dungeon_loot(loot: Dictionary[String, int]) -> bool:
	for item_id in loot:
		if loot[item_id] > 0:
			return true
	return false
