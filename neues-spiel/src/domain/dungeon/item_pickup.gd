class_name ItemPickup
extends RefCounted
## Ein gedropptes Item am Boden: wie es sich bewegt (`LootPickup`) und was es ist (Item und Menge,
## ausgewürfelt von `EnemyDrops`). Zustand eines Laufs.

## Nummer im Lauf (die Szene ordnet Item und Bild damit zu).
var id: int
var pickup: LootPickup
var drop: RolledItemDrop


static func create(
	pickup_id: int, item_pickup: LootPickup, rolled_drop: RolledItemDrop
) -> ItemPickup:
	var item := ItemPickup.new()
	item.id = pickup_id
	item.pickup = item_pickup
	item.drop = rolled_drop
	return item
