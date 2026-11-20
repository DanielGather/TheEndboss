class_name ActiveRelic
extends RefCounted
## Ein geprägtes Relikt an einem Item im aktiven Raster, wie es in einen Dungeon-Lauf geht
## (PRD_Sockel_Praegen 4.4 und 7): ob es wirkt oder warum nicht. Nach `create` ändert nur
## `RelicEffectSet.build` den Zustand.

## Warum es wirkt oder nicht.
enum Status {
	## Wirkt.
	ACTIVE,
	## Ein gleiches Relikt mit besserem Wurf wirkt schon.
	DUPLICATE,
	## Passt nicht mehr auf das Item (weniger Sockel nach einer Config-Änderung).
	NO_ROOM,
}

var relic: RelicDef
var rolls_t: PackedFloat32Array
## Das Item, das es trägt.
var item_instance_id: String
var status: Status = Status.ACTIVE


static func create(
	new_relic: RelicDef, new_rolls_t: PackedFloat32Array, new_item_instance_id: String, fits: bool
) -> ActiveRelic:
	var active := ActiveRelic.new()
	active.relic = new_relic
	active.rolls_t = new_rolls_t.duplicate()
	active.item_instance_id = new_item_instance_id
	active.status = Status.ACTIVE if fits else Status.NO_ROOM
	return active


func is_active() -> bool:
	return status == Status.ACTIVE


## Die Wurf-Qualität (0 bis 1).
func get_quality() -> float:
	return relic.roll_quality(rolls_t)


## Wartet es auf eine Fähigkeit, die im Lauf noch nicht aktiv ist?
func is_waiting(active_abilities: Array[DungeonAbility.Id]) -> bool:
	return relic.requires_ability and not active_abilities.has(relic.required_ability)
