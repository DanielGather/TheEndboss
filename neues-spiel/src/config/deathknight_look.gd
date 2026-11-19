class_name DeathknightLook
extends Resource
## Die Optik des Deathknight (PRD Boss2_Deathknight, Sprite von Daniel 19.11.2026): der Ritter
## Black Knight_C mit seiner Sense. Welcher Clip läuft, entscheidet `DeathknightAnimation` aus dem
## Zustand des Kampfes; er schaut immer zur Figur (im Sturm in Sturmrichtung). Alle Sheets: eine
## Zeile quadratischer Bilder, die Figur schaut nach rechts; Bildnummern sind 1-basiert, „px“ sind
## Pixel des Sheets. Die Hitbox steht in der `DeathknightConfig`. Nur Optik.

const CLIP_IDLE: StringName = &"idle"
const CLIP_WALK: StringName = &"walk"
const CLIP_HURT: StringName = &"hurt"
const CLIP_DEATH: StringName = &"death"
const CLIP_CHARGE_WINDUP: StringName = &"charge_windup"
const CLIP_CHARGE_DASH: StringName = &"charge_dash"
const CLIP_CHARGE_RECOVERY: StringName = &"charge_recovery"
const CLIP_GRIP_AIM: StringName = &"grip_aim"
const CLIP_GRIP_THROW: StringName = &"grip_throw"
const CLIP_NOVA: StringName = &"nova"

@export_group("Bild")
## Kantenlänge eines Bildes in allen Sheets (Pixel des Sheets).
@export var frame_size: int = 100
## Vergrößerung des Ritters.
@export var scale: float = 5.0
## Körpermitte im Bild; dort hängt das Bild an der Position des Bosses.
@export var anchor_px: Vector2 = Vector2(50.0, 47.0)
## Unter diesem Tempo (Einheiten pro Sekunde) steht er (Clip `idle`), darüber läuft er (`walk`).
@export var stationary_speed_threshold: float = 1.0

@export_group("Clips")
## Stehen (Idle 1–6, Schleife).
@export var idle: SpriteClipDef
## Laufen (Walk 1–8, Schleife).
@export var walk: SpriteClipDef
## Getroffen (Hurt 1–4, einmal), nur beim Stehen oder Laufen.
@export var hurt: SpriteClipDef
## Tod (Death 1–10, einmal), er bleibt auf dem letzten Bild liegen.
@export var death: SpriteClipDef
## Sturmangriff, Warnung: ausholen (Attack02, einmal).
@export var charge_windup: SpriteClipDef
## Sturmangriff, Sturm: der Stoß nach vorn (Attack02, Bild 5).
@export var charge_dash: SpriteClipDef
## Sturmangriff, Erholung: der Schwung danach (Attack02, einmal).
@export var charge_recovery: SpriteClipDef
## Todesgriff, Zielen: ausholen (Attack01, einmal).
@export var grip_aim: SpriteClipDef
## Todesgriff, Wurf der Kette (Attack01, einmal).
@export var grip_throw: SpriteClipDef
## Frostnova, Warnung: der lange Zauber (Attack03 ohne Strahl, einmal, über die 5 s gestreckt).
@export var nova: SpriteClipDef


## Alle Clips unter dem Namen ihrer Animation (für `SpriteFramesBuilder.build`).
func get_clips() -> Dictionary[StringName, SpriteClipDef]:
	var clips: Dictionary[StringName, SpriteClipDef] = {
		CLIP_IDLE: idle,
		CLIP_WALK: walk,
		CLIP_HURT: hurt,
		CLIP_DEATH: death,
		CLIP_CHARGE_WINDUP: charge_windup,
		CLIP_CHARGE_DASH: charge_dash,
		CLIP_CHARGE_RECOVERY: charge_recovery,
		CLIP_GRIP_AIM: grip_aim,
		CLIP_GRIP_THROW: grip_throw,
		CLIP_NOVA: nova,
	}
	return clips


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if frame_size <= 0:
		problems.append("frame_size muss größer als 0 sein (ist %d)." % frame_size)
	problems.append_array(ConfigChecks.find_positive_problems("scale", scale))
	problems.append_array(
		ConfigChecks.find_non_negative_problems(
			"stationary_speed_threshold", stationary_speed_threshold
		)
	)
	var clips := get_clips()
	for clip_name in clips:
		var clip := clips[clip_name]
		if clip == null:
			problems.append("%s fehlt." % clip_name)
			continue
		for problem in clip.validate(frame_size):
			problems.append("%s: %s" % [clip_name, problem])
	return problems
