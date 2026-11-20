class_name ChestField
extends RefCounted
## Die Truhen im Feld eines Laufs (PRD_Beute_Fortschrittskette 8.1a, wie `ItemDropField`): Sie
## kommen nie von selbst zur Figur. Eingesammelt ist eine Truhe, sobald die Figur sie erreicht
## (`collect_radius_px`; Aufsammel-Boni wirken nur, wenn `ignores_pickup_bonuses` aus ist). Mit
## einer Lebensdauer über 0 ist sie nach Ablauf verloren. Zustand eines Laufs.

var _chests: Array[FieldChest] = []
var _next_id: int = 1


## Eine gewürfelte Truhe am Ort des Todes.
func spawn(
	spawn_position: Vector2,
	chest: RolledChest,
	motion: LootMotionConfig,
	rng: RandomNumberGenerator
) -> FieldChest:
	var field_chest := FieldChest.spawn(_next_id, spawn_position, chest, motion, rng)
	_next_id += 1
	_chests.append(field_chest)
	return field_chest


## Ein Schritt aller Truhen; `pickup_radius_factor` sind die Aufsammel-Boni der Figur.
func advance(
	delta_ms: float,
	player_position: Vector2,
	pickup_radius_factor: float,
	config: ChestPickupConfig
) -> ChestFieldStep:
	var step := ChestFieldStep.new()
	var radius := config.collect_radius_px
	if not config.ignores_pickup_bonuses:
		radius *= pickup_radius_factor
	var remaining: Array[FieldChest] = []
	for field_chest in _chests:
		field_chest.advance(delta_ms, config.motion)
		if field_chest.get_display_position().distance_to(player_position) <= radius:
			step.collected.append(field_chest)
		elif field_chest.get_remaining_s(config.lifetime_s) <= 0.0:
			step.lost.append(field_chest)
		else:
			remaining.append(field_chest)
	_chests = remaining
	return step


## Nimmt alle Truhen aus dem Feld (der Magnet mit `pulls_chests`, ein Sieg mit
## `auto_collect_on_victory`, das Laufende).
func take_all() -> Array[FieldChest]:
	var taken := _chests
	_chests = []
	return taken


func get_chests() -> Array[FieldChest]:
	return _chests
