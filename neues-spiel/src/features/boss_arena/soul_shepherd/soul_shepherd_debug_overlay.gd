class_name SoulShepherdDebugOverlay
extends Node2D
## Das Debug-Overlay des Seelenhirten (Action `debug_toggle`, nur im Debug-Build): der Hitbox-Kreis
## und die Kreise der Grabfelder, genau die Formen, mit denen die Domain rechnet.

var _config: SoulShepherdVisualConfig = null
var _hitbox: CircleHitbox = null
var _zones: Array[HazardZone] = []


func setup(config: SoulShepherdVisualConfig) -> void:
	_config = config


## Die Formen dieses Frames.
func show_shapes(hitbox: CircleHitbox, zones: Array[HazardZone]) -> void:
	_hitbox = hitbox
	_zones = zones
	queue_redraw()


func _draw() -> void:
	if _hitbox == null:
		return
	var width := _config.debug_line_width_px
	draw_arc(_hitbox.center, _hitbox.radius, 0.0, TAU, 48, _config.debug_boss_color, width)
	for zone in _zones:
		draw_arc(zone.position, zone.radius, 0.0, TAU, 48, _config.debug_zone_color, width)
