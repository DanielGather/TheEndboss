class_name TeleportRuntime
extends AffixRuntime
## Der Takt des Affixes "Teleportierend": Alle `interval_sec` wählt der Elite einen Landepunkt in
## `landing_distance_px` um die Figur, zeigt ihn `telegraph_ms` lang (Vorwarnung) und springt dann
## dorthin. Ein Magier springt nicht, solange er zielt oder feuert, kein Elite, solange er
## eingefroren oder festgehalten (Schwarzes Loch) ist (der Takt pausiert). Werte im
## `TeleportEffect`.

## Wo der Elite gerade warnt, dass er landet.
enum Phase { WAITING, TELEGRAPH }

## Die Config der Wirkung.
var effect: TeleportEffect
## Die Farbe des Affixes.
var color: Color

var _phase: Phase = Phase.WAITING
var _phase_remaining_ms: float = 0.0
var _target: Vector2 = Vector2.ZERO


static func create(teleport_effect: TeleportEffect, affix_color: Color) -> TeleportRuntime:
	var runtime := TeleportRuntime.new()
	runtime.effect = teleport_effect
	runtime.color = affix_color
	runtime._phase_remaining_ms = teleport_effect.interval_sec * 1000.0
	return runtime


## Warnt der Elite gerade vor einem Sprung?
func is_telegraphing() -> bool:
	return _phase == Phase.TELEGRAPH


## Der Landepunkt des angekündigten Sprungs (nur mit `is_telegraphing`).
func get_target() -> Vector2:
	return _target


func advance(
	enemy: DungeonEnemy,
	delta_ms: float,
	player_position: Vector2,
	world_size: Vector2,
	rng: RandomNumberGenerator,
	world_origin: Vector2 = Vector2.ZERO
) -> void:
	if enemy.is_fixed() or enemy.conditions.chill.is_frozen() or enemy.marks.is_held():
		return
	_phase_remaining_ms -= delta_ms
	if _phase_remaining_ms > 0.0:
		return
	if _phase == Phase.WAITING:
		_target = _pick_target(player_position, world_size, world_origin, rng)
		_phase = Phase.TELEGRAPH
		_phase_remaining_ms = effect.telegraph_ms
		return
	enemy.position = _target
	_phase = Phase.WAITING
	_phase_remaining_ms = effect.interval_sec * 1000.0


## Ein Punkt im festen Abstand um die Figur in zufälliger Richtung, in der Welt gehalten.
func _pick_target(
	player_position: Vector2, world_size: Vector2, origin: Vector2, rng: RandomNumberGenerator
) -> Vector2:
	var offset := Vector2.from_angle(rng.randf() * TAU) * effect.landing_distance_px
	return (player_position + offset).clamp(origin, origin + world_size)
