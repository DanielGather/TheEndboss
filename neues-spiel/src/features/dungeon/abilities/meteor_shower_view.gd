class_name MeteorShowerView
extends Node2D
## Die Meteore des Meteorschauers (`syncVisuals` in MeteorShowerController.ts in TheIdle): eine
## Warnung als Ring, der Einschlag als gefüllte Fläche, je mit Farbe, Deckkraft und Strich aus der
## Config. Nur Optik: Zustände und Treffer entscheidet `MeteorShowerAbility` (`HazardZone`).

## Farben, Deckkräfte und Strich.
@export var config: MeteorShowerConfig

var _zones: Array[HazardZone] = []


## Zeigt genau diese Meteore (die Liste ersetzt die vorige).
func show_zones(zones: Array[HazardZone]) -> void:
	if zones.is_empty() and _zones.is_empty():
		return
	_zones = zones
	queue_redraw()


func get_zone_count() -> int:
	return _zones.size()


## Die gezeigten Meteore (eine Kopie).
func get_zones() -> Array[HazardZone]:
	return _zones.duplicate()


## Die Farbe eines Meteors je Zustand (Warnung oder Einschlag).
func get_zone_color(zone: HazardZone) -> Color:
	if zone.state == HazardZone.State.WARNING:
		return Color(config.warning_color, config.warning_alpha)
	return Color(config.active_color, config.active_alpha)


func _draw() -> void:
	for zone in _zones:
		if zone.state == HazardZone.State.WARNING:
			draw_arc(
				zone.position,
				zone.radius,
				0.0,
				TAU,
				64,
				get_zone_color(zone),
				config.warning_line_width_px,
				true
			)
		else:
			draw_circle(zone.position, zone.radius, get_zone_color(zone))
