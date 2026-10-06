class_name ExpOrb
extends RefCounted
## Ein EXP-Orb am Boden: wie er sich bewegt (`LootPickup`) und wie viel EXP er gibt (über der
## Obergrenze sammelt er die EXP neuer Orbs mit ein). Zustand eines Laufs.

## Nummer im Lauf (die Szene ordnet Orb und Bild damit zu).
var id: int
var pickup: LootPickup
var xp_reward: int


static func create(orb_id: int, orb_pickup: LootPickup, reward: int) -> ExpOrb:
	var orb := ExpOrb.new()
	orb.id = orb_id
	orb.pickup = orb_pickup
	orb.xp_reward = reward
	return orb
