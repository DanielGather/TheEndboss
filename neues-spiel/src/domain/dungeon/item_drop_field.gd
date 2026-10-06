class_name ItemDropField
extends RefCounted
## Alle gedroppten Items eines Laufs (`ItemDropController` in TheIdle ohne die Darstellung):
## dieselbe Bewegung wie die EXP-Orbs mit eigenen Werten; WAS fällt, entscheidet `EnemyDrops`.
## Eingesammelt ist ein Item erst, wenn es die Figur erreicht hat. Zustand eines Laufs.

var _drops: Array[ItemPickup] = []
var _next_id: int = 1


## Ein ausgewürfelter Drop am Ort des Todes.
func spawn(
	spawn_position: Vector2,
	rolled_drop: RolledItemDrop,
	config: ItemDropLootConfig,
	rng: RandomNumberGenerator
) -> void:
	var pickup := LootPickup.spawn(spawn_position, config.motion, rng)
	_drops.append(ItemPickup.create(_next_id, pickup, rolled_drop))
	_next_id += 1


## Ein Schritt aller Items; gibt die zurück, die die Figur jetzt erreicht hat.
func advance(
	delta_ms: float, player_position: Vector2, config: ItemDropLootConfig
) -> Array[RolledItemDrop]:
	var collected: Array[RolledItemDrop] = []
	var remaining: Array[ItemPickup] = []
	for item in _drops:
		if item.pickup.advance(delta_ms, player_position, config.pickup_radius_px, config.motion):
			collected.append(item.drop)
		else:
			remaining.append(item)
	_drops = remaining
	return collected


func get_drops() -> Array[ItemPickup]:
	return _drops
