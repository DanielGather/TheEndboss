class_name RangedEnemyView
extends EnemyView
## Die Ansicht des Schützen (Skelett-Schütze, `skeleton_archer.tscn`): Walk oder Schuss, je
## nachdem, was sein `RangedAttack` gerade spielt; im Debug zusätzlich die Mündung. Die Pfeile
## zeigt `DungeonEnemies` (sie fliegen weiter, auch wenn der Schütze stirbt).


func _get_clip() -> SpriteClipDef:
	var ranged := enemy as RangedDungeonEnemy
	var sprite_def := ranged.get_def().get_sprite() as RangedSpriteDef
	if ranged.get_ranged_attack().is_shooting():
		return sprite_def.attack
	return sprite_def.walk


func draw_debug(canvas: CanvasItem) -> void:
	super.draw_debug(canvas)
	var muzzle := (enemy as RangedDungeonEnemy).get_muzzle() - enemy.position
	canvas.draw_circle(muzzle, 3.0, _dungeon_config.debug_muzzle_color)
