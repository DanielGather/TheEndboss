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
## `pickup_radius_factor` vergrößert den Aufsammelradius (Relikte, PRD_Sockel_Praegen 8).
func advance(
	delta_ms: float,
	player_position: Vector2,
	config: ItemDropLootConfig,
	pickup_radius_factor: float = 1.0
) -> Array[RolledItemDrop]:
	var collected: Array[RolledItemDrop] = []
	var remaining: Array[ItemPickup] = []
	var radius := config.pickup_radius_px * pickup_radius_factor
	for item in _drops:
		if item.pickup.advance(delta_ms, player_position, radius, config.motion):
			collected.append(item.drop)
		else:
			remaining.append(item)
	_drops = remaining
	return collected


## Der Magnet (PRD_Magnet_Pickup): Alle Items ziehen sofort zur Figur, auch die, die gerade
## aufpoppen; `speed_factor` beschleunigt den Zug.
func pull_all(speed_factor: float) -> void:
	for item in _drops:
		item.pickup.force_magnet(speed_factor)


## Die Nachwirkung des Magneten: Alle Items, die gelandet sind (nicht mehr im Pop-Sprung), ziehen
## zur Figur.
func pull_landed(speed_factor: float) -> void:
	for item in _drops:
		if item.pickup.state != LootPickup.State.POP:
			item.pickup.force_magnet(speed_factor)


func get_drops() -> Array[ItemPickup]:
	return _drops
