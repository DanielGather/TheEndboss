class_name DungeonMagnet
extends RefCounted
## Ein Magnet am Boden (PRD_Magnet_Pickup): wie er sich bewegt (`LootPickup`, wie ein Item) und wie
## lange er schon liegt (für `MagnetPickupConfig.lifetime_s`). Zustand eines Laufs.

## Nummer im Lauf (die Szene ordnet Magnet und Bild damit zu).
var id: int
var pickup: LootPickup
## Wie lange er schon im Feld ist, in Millisekunden.
var age_ms: float = 0.0


static func create(magnet_id: int, magnet_pickup: LootPickup) -> DungeonMagnet:
	var magnet := DungeonMagnet.new()
	magnet.id = magnet_id
	magnet.pickup = magnet_pickup
	return magnet
