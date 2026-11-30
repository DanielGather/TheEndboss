class_name SpitterEnemyView
extends EnemyView
## Die Ansicht eines Spuckers (Seuchen-Ghul, `plague_ghoul.tscn`): Walk oder Spucken, je nachdem,
## was sein `SpitAttack` gerade spielt; im Debug zusätzlich das Maul. Klumpen und Pfützen zeigt
## `SlimeView` (sie bleiben, auch wenn der Spucker stirbt).


func _get_clip() -> SpriteClipDef:
	var spitter := enemy as SpitterDungeonEnemy
	var sprite_def := spitter.get_def().get_sprite() as SpitterSpriteDef
	if spitter.get_spit_attack().is_casting():
		return sprite_def.cast
	return sprite_def.walk


func draw_debug(canvas: CanvasItem) -> void:
	super.draw_debug(canvas)
	var mouth := (enemy as SpitterDungeonEnemy).get_mouth() - enemy.position
	canvas.draw_circle(mouth, 3.0, _dungeon_config.debug_muzzle_color)
