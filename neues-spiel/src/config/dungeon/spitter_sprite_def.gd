class_name SpitterSpriteDef
extends EnemySpriteDef
## Die Sprites eines Spuckers (Seuchen-Ghul, Wunsch von Daniel vom 29.11.2026; neu, ohne Vorbild in
## TheIdle): zusätzlich zu `EnemySpriteDef` das Spucken, das Bild, bei dem der Schleim das Maul
## verlässt, und die Lage des Mauls. Werte des Angriffs stehen in der `SpitterEnemyDef`.

@export_group("Spucken")
## Das Spucken, einmal (holt aus, schnellt vor, zurück).
@export var cast: SpriteClipDef
## Bild des Spuck-Clips (1-basiert, Position in `cast.frames`), bei dem der Klumpen losfliegt.
@export var release_frame: int = 5
## Das Maul im Spuckbild relativ zum Fußanker in Pixeln des Sheets (vor `scale`); x wird beim
## Blick nach links gespiegelt. Dort startet der Klumpen.
@export var mouth_offset_px: Vector2 = Vector2(28.0, -41.0)
## Der Gegner steht still, solange er spuckt.
@export var stop_movement_while_casting: bool = true


func validate() -> Array[String]:
	var problems := super.validate()
	if frame_size <= 0:
		return problems
	problems.append_array(_find_clip_problems("cast", cast))
	if cast != null and (release_frame < 1 or release_frame > cast.frames.size()):
		problems.append(
			(
				"release_frame (%d) liegt nicht im Spuck-Clip (1 bis %d)."
				% [release_frame, cast.frames.size()]
			)
		)
	return problems
