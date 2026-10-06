class_name GhostfireBeamView
extends Node2D
## Der Laser-Strahl des Magiers als Bild (`GhostfireBeam` in ghostfireBeam.visuals.ts in TheIdle):
## Mündungsbogen und gestreckter Strahlkörper aus `Ghostfire_Beam.png`, als Ganzes um die Mündung
## gedreht. Die Phase (Vorwarnung, aktiv, Verblassen) und die Lage sagt `MageLaser`; die Ansicht
## zeichnet nur. Sie liegt in Welt-Koordinaten über den Figuren (`top_level`, eigener `z_index` in
## der Szene), damit sie dem Magier nicht folgt, wenn er beim Verblassen weiterschwebt.

@onready var _body: Sprite2D = %Body
@onready var _arc: Sprite2D = %Arc


func _ready() -> void:
	top_level = true
	visible = false


## Zeigt den Strahl zur Phase des Lasers, oder nichts. Lage, Länge und Breite kommen aus dem Laser
## und der Config (die Grafik liest nur `laser_length_px` und `laser_width_px`).
func show_laser(laser: MageLaser, enemy_def: MageEnemyDef) -> void:
	var beam_phase := laser.get_beam_phase()
	visible = beam_phase != MageLaser.BeamPhase.NONE
	if not visible:
		return

	var sprite := enemy_def.sprite
	global_position = laser.get_beam_origin()
	rotation = laser.get_angle() + deg_to_rad(sprite.beam_rotation_offset_deg)
	modulate.a = (
		sprite.beam_telegraph_alpha if beam_phase == MageLaser.BeamPhase.TELEGRAPH else 1.0
	)
	var frame_number := _frame_number_of(beam_phase, sprite)

	_arc.texture = sprite.beam_texture
	_arc.region_rect = _region_of(frame_number, sprite.beam_arc_source_rect, sprite.frame_size)
	_arc.offset = -sprite.beam_arc_pivot_px
	_arc.scale = Vector2.ONE * sprite.beam_scale
	_arc.visible = _is_arc_visible(beam_phase, sprite)

	var start_offset := sprite.beam_body_start_offset_px * sprite.beam_scale
	var body_length := maxf(0.0, enemy_def.laser_length_px - start_offset)
	var body_rect := sprite.beam_body_source_rect
	_body.texture = sprite.beam_texture
	_body.region_rect = _region_of(frame_number, body_rect, sprite.frame_size)
	_body.offset = -sprite.beam_body_pivot_px
	_body.position = Vector2(start_offset, 0.0)
	_body.visible = body_length > 0.0
	var thickness := sprite.beam_thickness_scale
	if sprite.beam_body_thickness_mode == MageSpriteDef.BodyThicknessMode.FIT_HITBOX:
		thickness = enemy_def.laser_width_px / body_rect.size.y
	_body.scale = Vector2(body_length / body_rect.size.x, thickness)


func get_arc() -> Sprite2D:
	return _arc


func get_body() -> Sprite2D:
	return _body


func _frame_number_of(beam_phase: MageLaser.BeamPhase, sprite: MageSpriteDef) -> int:
	match beam_phase:
		MageLaser.BeamPhase.TELEGRAPH:
			return sprite.beam_frame_telegraph
		MageLaser.BeamPhase.ACTIVE:
			return sprite.beam_frame_active
	return sprite.beam_frame_end


## Der Bogen: aktiv immer, in der Vorwarnung und beim Verblassen nur mit dem Schalter der Config.
func _is_arc_visible(beam_phase: MageLaser.BeamPhase, sprite: MageSpriteDef) -> bool:
	match beam_phase:
		MageLaser.BeamPhase.ACTIVE:
			return true
		MageLaser.BeamPhase.TELEGRAPH:
			return sprite.beam_telegraph_show_arc
	return sprite.beam_end_show_arc


## Der Ausschnitt `part` im Bild `frame_number` (1-basiert) des Strahl-Sheets.
func _region_of(frame_number: int, part: Rect2, frame_size: int) -> Rect2:
	return Rect2(part.position + Vector2((frame_number - 1) * frame_size, 0.0), part.size)
