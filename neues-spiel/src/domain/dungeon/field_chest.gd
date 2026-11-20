class_name FieldChest
extends RefCounted
## Eine Truhe im Feld (PRD_Beute_Fortschrittskette 8.1a): Sie springt wie ein Item auf ihren
## Landepunkt und schwebt dort (`LootPickup`), zieht aber nie zur Figur. Ab der Landung zählt ihre
## Zeit (für eine Lebensdauer über 0). Zustand eines Laufs.

## Ein Aufnahmeradius, den die Figur nie erreicht: Die Truhe bleibt im Schweben und zieht nie.
const NEVER_PULLED_RADIUS: float = -1.0

var id: int
var chest: RolledChest
## Ruheposition nach dem Sprung (aus `LootPickup`).
var rest_position: Vector2
var _pickup: LootPickup
var _landed_ms: float = 0.0


static func spawn(
	chest_id: int,
	spawn_position: Vector2,
	rolled_chest: RolledChest,
	motion: LootMotionConfig,
	rng: RandomNumberGenerator
) -> FieldChest:
	var field_chest := FieldChest.new()
	field_chest.id = chest_id
	field_chest.chest = rolled_chest
	field_chest._pickup = LootPickup.spawn(spawn_position, motion, rng)
	field_chest.rest_position = field_chest._pickup.rest_position
	return field_chest


## Ein Schritt: Sprung, danach Schweben; die Zeit ab der Landung läuft.
func advance(delta_ms: float, motion: LootMotionConfig) -> void:
	if is_landed():
		_landed_ms += delta_ms
	_pickup.advance(delta_ms, Vector2.ZERO, NEVER_PULLED_RADIUS, motion)


func is_landed() -> bool:
	return _pickup.state != LootPickup.State.POP


## Wo das Bild gerade ist.
func get_display_position() -> Vector2:
	return _pickup.get_display_position()


## Wie viele Sekunden sie noch liegt (`lifetime_s` 0 = unbegrenzt: `INF`).
func get_remaining_s(lifetime_s: float) -> float:
	if lifetime_s <= 0.0:
		return INF
	return lifetime_s - _landed_ms / 1000.0
