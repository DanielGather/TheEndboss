class_name GearGrant
extends RefCounted
## Legt gefundene Ausrüstung ins Lager (PRD Item-Affixe 4.6): erst die wartenden Stücke, dann die
## neuen, je an den ersten freien Platz, mit Qualität, Kunstwerk-Effekt und gewürfelten Werten. Was
## keinen Platz findet, wartet weiter (`GearAffixStore.pending`); nichts geht verloren. Nach dem
## Muster von `RelicGrant`. Rein.

## Der Spielstand danach.
var save_data: SaveData
## Die abgelegten Stücke, in dieser Reihenfolge.
var placed: Array[GearDrop] = []
## Wie viele Stücke noch auf Platz warten.
var waiting_count: int = 0


static func grant(start: SaveData, found: Array[GearDrop], content: GameContent) -> GearGrant:
	var result := GearGrant.new()
	var holdings := start.holdings
	var gear := start.meta_progression.gear
	var qualities: Dictionary[String, int] = start.item_qualities.duplicate()
	var effects: Dictionary[String, String] = start.item_artwork_effects.duplicate()
	var still_waiting: Array[GearDrop] = []
	var queue: Array[GearDrop] = gear.pending.duplicate()
	queue.append_array(found)
	for drop in queue:
		# Ein Item, das es nicht mehr gibt, kann nie abgelegt werden; es wartet nicht ewig.
		if not content.get_item(drop.item_id) is GridEquipmentItemDef:
			continue
		var instance_id := gear.next_instance_id()
		var addition := holdings.add_equipment_to_storage(
			drop.item_id, instance_id, ErrorCodes.GRID_NO_SPACE, "", content
		)
		if not addition.is_ok:
			still_waiting.append(drop)
			continue
		holdings = (addition as HoldingsAddition).holdings
		gear = gear.with_new_piece(instance_id, drop.affixes)
		if drop.quality != ItemQuality.Tier.NORMAL:
			qualities[instance_id] = drop.quality
		if not drop.artwork_effect_id.is_empty():
			effects[instance_id] = drop.artwork_effect_id
		result.placed.append(drop)
	var new_starters := 0
	for drop in found:
		new_starters += 1 if drop.is_starter else 0
	gear = gear.with_pending(still_waiting).with_starter_granted(
		gear.starter_granted + new_starters
	)
	result.waiting_count = still_waiting.size()
	result.save_data = (
		start
		. with_holdings(holdings)
		. with_quality_data(qualities, effects, start.quality_pity)
		. with_meta_progression(start.meta_progression.with_gear(gear))
	)
	return result
