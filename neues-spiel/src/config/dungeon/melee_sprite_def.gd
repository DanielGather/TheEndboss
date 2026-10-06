class_name MeleeSpriteDef
extends EnemySpriteDef
## Die Sprites des Nahkämpfers (`AnimatedEnemySpriteDef`, kind "melee", in skeleton-melee.config.ts
## in TheIdle): zusätzlich zu `EnemySpriteDef` der Angriffs-Clip und wann im Clip der Schaden fällt.
## `SKELETON_MELEE_SPRITE_CONFIG`: `Skeleton_Attack01.png` liegt (noch) nicht im Projekt, deshalb
## `Skeleton_Attack02.png` (7 Bilder, Schlag bei Bild 4 bis 5).

@export_group("Angriff")
## Der Schlag, einmal. Referenz: Skeleton_Attack02.png, Bilder 1-7, 12 fps.
@export var attack: SpriteClipDef
## Bild des Angriffs-Clips (1-basiert, Position in `attack.frames`), bei dem der Schaden fällt.
## Referenzwert (attack.hitFrame): 4.
@export var attack_hit_frame: int = 4
## An: Der Schaden fällt erst bei `attack_hit_frame`. Aus: wie früher sofort bei Kontakt, die
## Animation läuft nur parallel. Referenzwert (attack.syncDamageToHitFrame): an.
@export var sync_damage_to_hit_frame: bool = true
## Der Gegner steht während des Schlags still. Referenzwert (attack.stopMovement): an.
@export var stop_movement_while_attacking: bool = true
## Den alten Schnitt- oder Blitz-Effekt (`MeleeEnemyDef.visual_effect`) am Spieler zusätzlich
## zeigen. Referenzwert (attack.keepLegacyHitEffect): aus.
@export var keep_legacy_hit_effect: bool = false


func validate() -> Array[String]:
	var problems := super.validate()
	if frame_size <= 0:
		return problems

	problems.append_array(_find_clip_problems("attack", attack))
	if attack != null and (attack_hit_frame < 1 or attack_hit_frame > attack.frames.size()):
		problems.append(
			(
				"attack_hit_frame (%d) liegt nicht im Angriffs-Clip (1 bis %d)."
				% [attack_hit_frame, attack.frames.size()]
			)
		)
	return problems
