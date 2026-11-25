class_name ArchivistDebugOverlay
extends Node2D
## Das Debug-Overlay des Archivars (Action `debug_toggle`, nur im Debug-Build): der Hitbox-Kreis,
## mit dem die Domain rechnet.

var _config: ArchivistVisualConfig = null
var _hitbox: CircleHitbox = null


func setup(config: ArchivistVisualConfig) -> void:
	_config = config


func show_hitbox(hitbox: CircleHitbox) -> void:
	_hitbox = hitbox
	queue_redraw()


func _draw() -> void:
	if _hitbox == null:
		return
	draw_arc(
		_hitbox.center,
		_hitbox.radius,
		0.0,
		TAU,
		48,
		_config.debug_boss_color,
		_config.debug_line_width_px
	)
