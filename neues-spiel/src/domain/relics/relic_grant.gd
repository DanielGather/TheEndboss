class_name RelicGrant
extends RefCounted
## Legt gefundene Relikte ins Lager (PRD_Sockel_Praegen 4.5 und 9): erst die wartenden, dann die
## neuen, je an den ersten freien Platz (`ItemHoldings.add_equipment_to_storage`, nur das Lager, nie
## in Taschen). Was keinen Platz findet, wartet weiter (`RelicHoldings.pending`); nichts geht
## verloren. Rein.

## Besitz und Relikte danach, dazu die abgelegten Relikt-IDs (in dieser Reihenfolge) und wie viele
## noch warten.
var holdings: ItemHoldings
var relics: RelicHoldings
var placed_relic_ids: Array[String] = []
var waiting_count: int = 0


static func grant(
	start_holdings: ItemHoldings,
	start_relics: RelicHoldings,
	found: Array[MintedRelic],
	game_content: GameContent
) -> RelicGrant:
	var result := RelicGrant.new()
	result.holdings = start_holdings
	result.relics = start_relics
	var still_waiting: Array[MintedRelic] = []
	var queue: Array[MintedRelic] = start_relics.pending.duplicate()
	queue.append_array(found)
	for minted in queue:
		var instance_id := result.relics.next_instance_id()
		var addition := result.holdings.add_equipment_to_storage(
			minted.relic_id, instance_id, ErrorCodes.GRID_NO_SPACE, "", game_content
		)
		if not addition.is_ok:
			still_waiting.append(minted)
			continue
		result.holdings = (addition as HoldingsAddition).holdings
		result.relics = result.relics.with_new_relic(instance_id, minted.rolls_t)
		result.placed_relic_ids.append(minted.relic_id)
	result.relics = result.relics.with_pending(still_waiting)
	result.waiting_count = still_waiting.size()
	return result


## Nimmt die Relikte aus der Beute eines Laufs (ID -> Anzahl; sie fehlen danach in `loot`) und
## würfelt je Stück seine Werte (`RelicRoller`). Was kein Relikt ist, bleibt in `loot`.
static func split_off(
	loot: Dictionary[String, int], catalog: RelicCatalog, rng: RandomNumberGenerator
) -> Array[MintedRelic]:
	var found: Array[MintedRelic] = []
	if catalog == null:
		return found
	for item_id: String in loot.keys():
		var relic := catalog.get_relic(item_id)
		if relic == null:
			continue
		for piece in loot[item_id]:
			found.append(MintedRelic.create(item_id, RelicRoller.roll_instance(relic, rng)))
		loot.erase(item_id)
	return found
