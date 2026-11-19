class_name MagnetPulseRing
extends Node2D
## Der Ring, der sich beim Aufheben eines Magneten von der Figur aus über den Bildschirm ausbreitet
## (PRD_Magnet_Pickup 3): Er wächst in `pulse_ring_duration_ms` gleichmäßig auf
## `pulse_ring_max_radius_px` und verblasst dabei auf Deckkraft 0. Die Zeit gibt `DungeonMagnets`
## mit dem Schritt des Laufs.

## Darstellungsdetail, kein Spielwert: so viele Segmente hat der Kreis (bei 1800 Einheiten Radius
## noch rund).
const SEGMENTS: int = 128

var _config: MagnetPickupConfig = null
var _elapsed_ms: float = 0.0


func setup(config: MagnetPickupConfig) -> void:
	_config = config
	queue_redraw()


## Lässt Zeit vergehen; gibt zurück, ob der Ring fertig ist.
func advance(delta_ms: float) -> bool:
	_elapsed_ms += delta_ms
	queue_redraw()
	return get_progress() >= 1.0


## Wie weit der Ring ist, 0 bis 1.
func get_progress() -> float:
	return clampf(_elapsed_ms / _config.pulse_ring_duration_ms, 0.0, 1.0)


func get_radius() -> float:
	return _config.pulse_ring_max_radius_px * get_progress()


func get_color() -> Color:
	var color := _config.pulse_ring_color
	color.a *= 1.0 - get_progress()
	return color


func _draw() -> void:
	if get_radius() <= 0.0:
		return
	draw_arc(
		Vector2.ZERO, get_radius(), 0.0, TAU, SEGMENTS, get_color(), _config.pulse_ring_width_px
	)
