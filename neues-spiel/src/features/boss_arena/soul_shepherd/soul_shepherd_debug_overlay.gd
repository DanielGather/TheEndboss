class_name SoulShepherdDebugOverlay
extends Node2D
## Das Debug-Overlay des Seelenhirten (Action `debug_toggle`, nur im Debug-Build, PRD Abschnitt 13):
## der Hitbox-Kreis, die Kreise der Grabfelder, alle Ziele des Feuerballs (Seelen, Anker, Käfig,
## Schildträger) und Markierungen (Sprengradius, Wachpunkte), genau die Formen, mit denen die
## Domain rechnet.

var _config: SoulShepherdVisualConfig = null
var _hitbox: CircleHitbox = null
var _zones: Array[HazardZone] = []
var _targets: Array[CombatTarget] = []
var _markers: Array[CircleHitbox] = []


func setup(config: SoulShepherdVisualConfig) -> void:
	_config = config


## Die Formen dieses Frames.
func show_shapes(
	hitbox: CircleHitbox,
	zones: Array[HazardZone],
	targets: Array[CombatTarget] = [],
	markers: Array[CircleHitbox] = []
) -> void:
	_hitbox = hitbox
	_zones = zones
	_targets = targets
	_markers = markers
	queue_redraw()


func _draw() -> void:
	if _hitbox == null:
		return
	var width := _config.debug_line_width_px
	draw_arc(_hitbox.center, _hitbox.radius, 0.0, TAU, 48, _config.debug_boss_color, width)
	for zone in _zones:
		draw_arc(zone.position, zone.radius, 0.0, TAU, 48, _config.debug_zone_color, width)
	for target in _targets:
		if target.kind == CombatTarget.Kind.BOSS:
			continue
		var circle := target.hitbox
		draw_arc(circle.center, circle.radius, 0.0, TAU, 48, _config.debug_target_color, width)
	for marker in _markers:
		draw_arc(marker.center, marker.radius, 0.0, TAU, 48, _config.debug_marker_color, width)
