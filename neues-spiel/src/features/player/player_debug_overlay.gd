class_name PlayerDebugOverlay
extends Node2D
## Das Debug-Overlay der Spielfigur (`drawDebugOverlay` in WizardSprite.ts in TheIdle): der
## Hitbox-Kreis, ein Punkt auf der Körpermitte und ein Punkt auf dem Mündungspunkt. Es ist ein Kind
## der Figur, alle Koordinaten sind relativ zur Körpermitte (der Ursprung der Figur). Farben und
## Größen kommen aus der `WizardSpriteConfig`; zu sehen ist es nur, wenn die Arena es einschaltet
## (Action `debug_toggle`, nur im Debug-Build). Es rechnet nichts, es zeichnet, was ihm die Figur
## sagt.

## Wie fein der Kreis gezeichnet wird (Zahl der Streckenstücke; reine Zeichen-Auflösung).
const ARC_POINT_COUNT: int = 48

## Mittelpunkt des Hitbox-Kreises, relativ zur Körpermitte.
var hitbox_center: Vector2 = Vector2.ZERO
## Radius des Hitbox-Kreises.
var hitbox_radius: float = 0.0
## Der Mündungspunkt, relativ zur Körpermitte (schon mit der Blickrichtung gespiegelt).
var muzzle_position: Vector2 = Vector2.ZERO

var _config: WizardSpriteConfig = null


func _ready() -> void:
	# Über allem, was in der Arena gezeichnet wird (die Referenz setzt dafür einen hohen zIndex).
	z_as_relative = false
	z_index = RenderingServer.CANVAS_ITEM_Z_MAX


## Die Config, aus der Farben und Größen kommen.
func setup(config: WizardSpriteConfig) -> void:
	_config = config
	queue_redraw()


## Setzt, was gezeichnet wird.
func update_markers(center: Vector2, radius: float, muzzle: Vector2) -> void:
	hitbox_center = center
	hitbox_radius = radius
	muzzle_position = muzzle
	queue_redraw()


func _draw() -> void:
	if _config == null:
		return
	draw_arc(
		hitbox_center,
		hitbox_radius,
		0.0,
		TAU,
		ARC_POINT_COUNT,
		_config.debug_hitbox_color,
		_config.debug_line_width_px,
		true
	)
	draw_circle(Vector2.ZERO, _config.debug_marker_radius_px, _config.debug_anchor_color)
	draw_circle(muzzle_position, _config.debug_marker_radius_px, _config.debug_muzzle_color)
