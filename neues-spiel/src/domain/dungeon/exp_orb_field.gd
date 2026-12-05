class_name ExpOrbField
extends RefCounted
## Alle EXP-Orbs eines Laufs (`ExpOrbController` in TheIdle ohne die Darstellung): Spawn beim Tod
## eines Gegners, Bewegung, Gutschrift beim Erreichen der Figur. Über `max_alive` schluckt ein neuer
## Orb die EXP des ältesten, damit bei sehr vielen Toden keine EXP verloren geht. Abweichung von der
## Referenz (dort ging die EXP in den zuletzt gespawnten): Auf der unendlichen Karte des Friedhofs
## lagen sonst alle Orbs weit hinten, und jede neue EXP verschwand in einem davon (NOTES.md).
## Zustand eines Laufs.

var _orbs: Array[ExpOrb] = []
var _next_id: int = 1
var _last_collected_count: int = 0


## Ein Orb mit `xp_reward` EXP am Ort des Todes; ohne EXP keiner.
func spawn(
	spawn_position: Vector2, xp_reward: int, config: ExpOrbLootConfig, rng: RandomNumberGenerator
) -> void:
	if xp_reward <= 0:
		return
	var carried_xp := 0
	if _orbs.size() >= config.max_alive:
		var oldest: ExpOrb = _orbs.pop_front()
		carried_xp = oldest.xp_reward
	var pickup := LootPickup.spawn(spawn_position, config.motion, rng)
	_orbs.append(ExpOrb.create(_next_id, pickup, xp_reward + carried_xp))
	_next_id += 1


## Ein Schritt aller Orbs; gibt die EXP der Orbs zurück, die die Figur jetzt erreicht haben.
## `pickup_radius_factor` vergrößert den Aufsammelradius (Upgrade "Magnetismus"), 1 = unverändert.
func advance(
	delta_ms: float,
	player_position: Vector2,
	config: ExpOrbLootConfig,
	pickup_radius_factor: float = 1.0
) -> int:
	var collected_xp := 0
	_last_collected_count = 0
	var remaining: Array[ExpOrb] = []
	for orb in _orbs:
		if orb.pickup.advance(
			delta_ms, player_position, config.pickup_radius_px * pickup_radius_factor, config.motion
		):
			collected_xp += orb.xp_reward
			_last_collected_count += 1
		else:
			remaining.append(orb)
	_orbs = remaining
	return collected_xp


## Der Magnet (PRD_Magnet_Pickup): Alle Orbs ziehen sofort zur Figur, auch die, die gerade
## aufpoppen; `speed_factor` beschleunigt den Zug.
func pull_all(speed_factor: float) -> void:
	for orb in _orbs:
		orb.pickup.force_magnet(speed_factor)


## Die Nachwirkung des Magneten: Alle Orbs, die gelandet sind (nicht mehr im Pop-Sprung), ziehen zur
## Figur.
func pull_landed(speed_factor: float) -> void:
	for orb in _orbs:
		if orb.pickup.state != LootPickup.State.POP:
			orb.pickup.force_magnet(speed_factor)


## Sammelgeister (Glutgeister-Talent): Alle Orbs im Umkreis `radius_px` um einen der `points`
## ziehen zur Figur, auch die, die gerade aufpoppen.
func pull_near(points: PackedVector2Array, radius_px: float) -> void:
	for orb in _orbs:
		for point in points:
			if orb.pickup.get_display_position().distance_to(point) <= radius_px:
				orb.pickup.force_magnet(1.0)
				break


## Wie viele Orbs der letzte Schritt (`advance`) eingesammelt hat (für "Funkenseelen").
func get_last_collected_count() -> int:
	return _last_collected_count


func get_orbs() -> Array[ExpOrb]:
	return _orbs
