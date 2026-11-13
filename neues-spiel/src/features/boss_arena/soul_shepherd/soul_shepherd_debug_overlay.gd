class_name SoulShepherdDebugOverlay
extends Node2D
## Das Debug-Overlay des Seelenhirten (Action `debug_toggle`, nur im Debug-Build, PRD Abschnitt 13):
## der Hitbox-Kreis, die Kreise der Grabfelder, alle Ziele des Feuerballs (Seelen, Anker, Käfig,
## Schildträger), Markierungen (Sprengradius, Wachpunkte) und Rechtecke (die Seelenflut und ihr
## überstrichener Bereich), genau die Formen, mit denen die Domain rechnet.

var _config: SoulShepherdVisualConfig = null
var _hitbox: CircleHitbox = null
var _zones: Array[HazardZone] = []
var _targets: Array[CombatTarget] = []
var _markers: Array[CircleHitbox] = []
var _boxes: Array[ObbShape] = []


func setup(config: SoulShepherdVisualConfig) -> void:
	_config = config


## Die Formen dieses Frames.
func show_shapes(
	hitbox: CircleHitbox,
	zones: Array[HazardZone],
	targets: Array[CombatTarget] = [],
	markers: Array[CircleHitbox] = [],
	boxes: Array[ObbShape] = []
) -> void:
	_hitbox = hitbox
	_zones = zones
	_targets = targets
	_markers = markers
	_boxes = boxes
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
	for box in _boxes:
		draw_polyline(_get_corners(box), _config.debug_zone_color, width)


## Die Ecken eines Rechtecks, geschlossen (die erste Ecke kommt am Ende noch einmal).
func _get_corners(box: ObbShape) -> PackedVector2Array:
	var across := Vector2(cos(box.rotation_rad), sin(box.rotation_rad)) * box.half_thickness_px
	var along := Vector2(-sin(box.rotation_rad), cos(box.rotation_rad)) * box.half_length_px
	var corner := box.center - across - along
	return PackedVector2Array(
		[
			corner,
			box.center + across - along,
			box.center + across + along,
			box.center - across + along,
			corner
		]
	)
