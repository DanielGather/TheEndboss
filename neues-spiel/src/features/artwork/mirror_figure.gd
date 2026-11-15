class_name MirrorFigure
extends Node2D
## Das Abbild des Spiegelbilds als echte Kopie der Figur (PRD Schmiede-Kunstwerke 3, Runde 3; Wunsch
## von Daniel vom 15.11.2026): dieselben Clips aus der `WizardSpriteConfig`, um `figure_scale`
## kleiner und getönt. Es steht, schaut beim Mitschießen zum Zielpunkt und spielt den Zauber; sein
## Feuerball startet an seiner Stabspitze.

var _look: WizardSpriteConfig
var _figure_scale: float = 1.0
var _tint: Color = Color.WHITE
var _facing: PlayerMovement.Facing = PlayerMovement.Facing.RIGHT
var _sprite: AnimatedSprite2D


static func create(look: WizardSpriteConfig, figure_scale: float, tint: Color) -> MirrorFigure:
	var figure := MirrorFigure.new()
	figure.name = "MirrorFigure"
	figure._look = look
	figure._figure_scale = figure_scale
	figure._tint = tint
	figure._sprite = AnimatedSprite2D.new()
	figure._sprite.centered = false
	figure._sprite.sprite_frames = SpriteFramesBuilder.build(look.get_clips(), look.frame_size)
	# Wie bei der Figur hängt das Bild mit seinem Anker an der Körpermitte.
	figure._sprite.offset = -look.anchor_px
	figure._sprite.modulate = tint
	figure._sprite.animation_finished.connect(figure._on_animation_finished)
	figure.add_child(figure._sprite)
	figure.visible = false
	return figure


## Erscheint mit der Körpermitte bei `body_center` und schaut in Richtung `look_dx` (x-Anteil).
func appear(body_center: Vector2, look_dx: float) -> void:
	position = body_center
	_facing = PlayerMovement.resolve_facing_toward_aim(look_dx, _facing, 0.0)
	_play(PlayerMovement.AnimationState.IDLE)
	_refresh_scale()
	set_fade(1.0)


## Wie sichtbar das Abbild ist (1 voll, 0 weg).
func set_fade(fraction: float) -> void:
	_sprite.modulate = Color(_tint.r, _tint.g, _tint.b, _tint.a * fraction)
	visible = fraction > 0.0


## Zaubert zum Zielpunkt: schaut hin, spielt den Zauber von vorn und gibt die Stabspitze zurück.
func cast_toward(aim_point: Vector2) -> Vector2:
	_facing = PlayerMovement.resolve_facing_toward_aim(
		aim_point.x - position.x, _facing, _look.facing_deadzone_px
	)
	_play(PlayerMovement.AnimationState.CAST)
	_sprite.set_frame_and_progress(0, 0.0)
	_refresh_scale()
	return get_muzzle_position()


## Die Stabspitze des Abbilds (wie bei der Figur, nur um `figure_scale` näher an der Körpermitte).
func get_muzzle_position() -> Vector2:
	var full_size_muzzle := PlayerBody.get_muzzle_position(position, _facing, _look)
	return position + (full_size_muzzle - position) * _figure_scale


## Der Name der laufenden Animation (für Tests).
func get_animation_name() -> StringName:
	return _sprite.animation


func get_figure_scale() -> Vector2:
	return _sprite.scale


## Größe und Blickrichtung (gespiegelt nach links).
func _refresh_scale() -> void:
	_sprite.scale = Vector2(
		_look.scale * _figure_scale * PlayerMovement.get_facing_sign(_facing),
		_look.scale * _figure_scale
	)


func _play(state: PlayerMovement.AnimationState) -> void:
	_sprite.play(WizardSpriteConfig.get_clip_name(state))


## Nach dem Zauber steht das Abbild wieder.
func _on_animation_finished() -> void:
	if _sprite.animation == WizardSpriteConfig.get_clip_name(PlayerMovement.AnimationState.CAST):
		_play(PlayerMovement.AnimationState.IDLE)
