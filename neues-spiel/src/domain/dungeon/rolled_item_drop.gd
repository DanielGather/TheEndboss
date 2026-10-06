class_name RolledItemDrop
extends RefCounted
## Ein ausgewürfelter Drop (`RolledItemDrop` in rollEnemyDrops.ts in TheIdle): welches Item und wie
## viele. Nach `create` wird das Objekt nie verändert.

## ID des Items.
var item_id: String
## Menge, mindestens 1.
var quantity: int


static func create(dropped_item_id: String, dropped_quantity: int) -> RolledItemDrop:
	assert(not dropped_item_id.is_empty(), "Ein Drop braucht ein Item.")
	assert(dropped_quantity >= 1, "Ein Drop hat mindestens die Menge 1: %d" % dropped_quantity)
	var rolled_drop := RolledItemDrop.new()
	rolled_drop.item_id = dropped_item_id
	rolled_drop.quantity = dropped_quantity
	return rolled_drop
