class_name MeleeEnemyView
extends EnemyView
## Die Ansicht des Nahkämpfers (Skelett, `skeleton_melee.tscn`): Walk oder Schlag, je nachdem, was
## sein `MeleeAttack` gerade spielt.


func _get_clip() -> SpriteClipDef:
	var melee := enemy as MeleeDungeonEnemy
	var sprite_def := melee.get_def().get_sprite() as MeleeSpriteDef
	if melee.get_melee_attack().is_striking():
		return sprite_def.attack
	return sprite_def.walk
