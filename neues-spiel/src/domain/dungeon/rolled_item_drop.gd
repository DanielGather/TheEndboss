class_name RolledItemDrop
extends RefCounted
## Ein ausgewürfelter Drop (`RolledItemDrop` in rollEnemyDrops.ts in TheIdle): welches Item und wie
## viele. Nach `create` wird das Objekt nie verändert.

## ID des Items.
var item_id: String
## Menge, mindestens 1.
var quantity: int
## Selten (PRD_Beute_Fortschrittskette 10): aus einem Tabellen-Eintrag mit kleiner Chance oder mit
## Pech-Ausgleich (`LootRoller`). Die Drops der Gegner sind nie selten.
var is_rare: bool = false
## Ein gefundenes Stück Ausrüstung mit seinen gewürfelten Werten (PRD Item-Affixe 4.6), oder `null`
## (Material und alles andere). So ein Drop wird nie mit einem gleichen Item zusammengelegt.
var gear: GearDrop = null


static func create(
	dropped_item_id: String, dropped_quantity: int, rare: bool = false
) -> RolledItemDrop:
	assert(not dropped_item_id.is_empty(), "Ein Drop braucht ein Item.")
	assert(dropped_quantity >= 1, "Ein Drop hat mindestens die Menge 1: %d" % dropped_quantity)
	var rolled_drop := RolledItemDrop.new()
	rolled_drop.item_id = dropped_item_id
	rolled_drop.quantity = dropped_quantity
	rolled_drop.is_rare = rare
	return rolled_drop


## Ein Drop für ein gefundenes Stück Ausrüstung: Menge 1, immer selten.
static func create_gear(gear_drop: GearDrop) -> RolledItemDrop:
	var rolled_drop := create(gear_drop.item_id, 1, true)
	rolled_drop.gear = gear_drop
	return rolled_drop
