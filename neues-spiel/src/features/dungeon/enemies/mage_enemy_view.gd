class_name MageEnemyView
extends EnemyView
## Die Ansicht des Magiers "Ghostfire" (Kultist, `ghostfire.tscn`): Schweben oder einer der drei
## Cast-Abschnitte, je nachdem, was sein `MageLaser` gerade spielt, dazu der Strahl
## (`GhostfireBeamView`). Im Debug zusätzlich die Mündung und die Schadenszone des Strahls
## (`drawLaserDebugZone`): blass in der Vorwarnung, kräftig, solange er trifft.

var _was_charging: bool = false

@onready var _beam: GhostfireBeamView = %Beam


func sync() -> void:
	super.sync()
	var mage := enemy as MageDungeonEnemy
	_beam.show_laser(mage.get_laser(), mage.get_def() as MageEnemyDef)
	var is_charging := mage.get_laser().get_beam_phase() == MageLaser.BeamPhase.TELEGRAPH
	if is_charging and not _was_charging:
		AudioService.play(SoundEvent.Id.MAGE_BEAM_CHARGE)
	_was_charging = is_charging


func get_beam() -> GhostfireBeamView:
	return _beam


func _get_clip() -> SpriteClipDef:
	var mage := enemy as MageDungeonEnemy
	var sprite_def := mage.get_def().get_sprite() as MageSpriteDef
	match mage.get_laser().get_cast_stage():
		MageLaser.CastStage.WINDUP:
			return sprite_def.cast_windup
		MageLaser.CastStage.ACTIVE:
			return sprite_def.cast_active
		MageLaser.CastStage.RECOIL:
			return sprite_def.cast_recoil
	return sprite_def.walk


func draw_debug(canvas: CanvasItem) -> void:
	super.draw_debug(canvas)
	var laser := (enemy as MageDungeonEnemy).get_laser()
	if not laser.is_channeling():
		return
	canvas.draw_circle(
		laser.get_beam_origin() - enemy.position, 3.0, _dungeon_config.debug_muzzle_color
	)
	var shape := laser.get_laser_shape(enemy.position)
	var along := Vector2.from_angle(shape.rotation_rad) * shape.half_thickness_px
	var across := Vector2.from_angle(shape.rotation_rad + PI / 2.0) * shape.half_length_px
	var center := shape.center - enemy.position
	var corners := PackedVector2Array(
		[
			center - along + across,
			center + along + across,
			center + along - across,
			center - along - across,
		]
	)
	var is_active := laser.get_phase() == MageLaser.Phase.ACTIVE
	var fill := _dungeon_config.debug_laser_zone_color
	fill.a = (
		_dungeon_config.debug_laser_zone_active_alpha
		if is_active
		else _dungeon_config.debug_laser_zone_telegraph_alpha
	)
	canvas.draw_colored_polygon(corners, fill)
	var outline := corners.duplicate()
	outline.append(corners[0])
	canvas.draw_polyline(outline, _dungeon_config.debug_laser_zone_color, 1.0)
