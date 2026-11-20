class_name TreasureGoblinSpriteDef
extends EnemySpriteDef
## Die Sprites des Schatz-Goblins (PRD_Beute_Fortschrittskette 12): `walk` (Flucht), `death` und
## dazu `idle` für das Spotten beim Erscheinen. Er greift nie an und hat deshalb keinen
## Angriffs-Clip.

@export_group("Spotten")
## Der Clip beim Erscheinen (`taunt_s`), z. B. 6 Bilder mit 8 fps als Schleife.
@export var idle: SpriteClipDef


func validate() -> Array[String]:
	var problems := super.validate()
	if frame_size <= 0:
		return problems
	problems.append_array(_find_clip_problems("idle", idle))
	return problems
