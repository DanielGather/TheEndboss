@abstract class_name EnemySpriteDef
extends Resource
## Alles, was jeder animierte Gegner des Dungeons gemeinsam hat (`AnimatedEnemySpriteBase` in
## skeleton-melee.config.ts in TheIdle, gemeinsame Basis von `AnimatedEnemySpriteDef`,
## `AnimatedRangedSpriteDef` und `AnimatedMageSpriteDef`): Bildgröße, Skalierung, Fußanker, Walk-
## und Death-Clip, Leichen, Hitbox und Schatten. Der Angriff ist je Archetyp verschieden und steht
## in `MeleeSpriteDef`, `RangedSpriteDef` und `MageSpriteDef` (Regel 4: eine Klasse je Art, keine
## optionalen Felder). Eine Instanz der Basis gibt es nie.
##
## Alle Sheets: eine Zeile quadratischer Bilder, die Figur schaut nach rechts (`docs/sprites.md`);
## Bildnummern sind 1-basiert, so wie im Sheet gezählt. Alle Längen "px" sind Pixel des Sheets (vor
## `scale`). Hit-/Hurt-Animation gibt es bewusst nicht. Das Hitbox-Debug ist zentral
## (`DungeonConfig.debug_show_hitboxes`, Action `debug_toggle`).

@export_group("Bild")
## Kantenlänge eines Bildes im Sheet in Pixeln. Referenzwert (frameSize): 100.
@export var frame_size: int = 100
## Vergrößerung der Figur (ganzzahlig lassen: Pixel-Art). Referenzwert (scale): 3.
@export var scale: float = 3.0
## Glättet das Bild beim Zeichnen (Filter "Linear") für Figuren, die keine Pixel-Art sind
## (zurzeit keine). Aus: scharfe Pixel ("Nearest") wie im ganzen Projekt.
@export var smooth_filter: bool = false

@export_group("Körper")
## Fußmitte im Bild (bei den Magiern die Schädelmitte). Beim Spiegeln dreht sich die Figur um
## diesen Punkt; die Position der Spiellogik sitzt genau hier.
@export var anchor_px: Vector2 = Vector2(50.0, 57.0)
## Abstand vom Anker zur Unterkante der Figur, nur für die Sortierung nach Tiefe (Anker-y plus
## dieser Abstand, mal `scale`). 0 = der Anker ist der Fußpunkt.
@export var foot_offset_px: float = 0.0

@export_group("Verhalten")
## Ab wie vielen Welt-Einheiten horizontalem Abstand zur Figur die Blickrichtung wechselt (gegen
## Flackern). Referenzwert (facingDeadzonePx): 4.
@export var facing_deadzone_px: float = 4.0
## Beginnt der Walk-Clip mit einem zufälligen Bild, damit die Gegner nicht im Gleichschritt laufen?
## Referenzwert (randomizeWalkStart): an.
@export var randomize_walk_start: bool = true

@export_group("Animationen")
## Bewegungs-Schleife (beim Magier: Schweben).
@export var walk: SpriteClipDef
## Tod, einmal; die Leiche bleibt auf dem letzten Bild liegen.
@export var death: SpriteClipDef

@export_group("Leiche")
## Wie lange die Leiche nach dem letzten Bild liegen bleibt in Millisekunden. Referenzwert
## (lingerMs): 600.
@export var corpse_linger_ms: int = 600
## Dauer des Ausblendens danach in Millisekunden. Referenzwert (fadeOutMs): 300.
@export var corpse_fade_out_ms: int = 300
## Leichen unter den lebenden Gegnern und der Figur zeichnen. Referenzwert (renderBelowLiving): an.
@export var corpses_below_living: bool = true
## Abstand der Zeichenreihenfolge nach unten, wenn `corpses_below_living` gilt (muss größer sein
## als jede y-Position der Welt). Referenzwert (belowLivingZIndexOffset): 1000000.
@export var below_living_z_index_offset: int = 1_000_000
## Obergrenze gleichzeitiger Leichen; darüber wird die älteste sofort entfernt (Leistung).
## Referenzwert (maxCorpses): 60.
@export var max_corpses: int = 60

@export_group("Hitbox")
## Radius des Trefferkreises in Pixeln des Sheets (wird mit `scale` multipliziert). Bewusst
## unabhängig von der Größe des Sprites und von `EnemyDef.size_px`.
@export var hitbox_radius_px: float = 8.0
## Versatz der Hitbox zum Anker in Pixeln des Sheets; negativ in y = nach oben (Körpermitte).
@export var hitbox_offset_px: Vector2 = Vector2.ZERO

@export_group("Schatten")
## Boden-Schatten unter dem Gegner. Referenzwert (shadow.enabled): aus.
@export var shadow_enabled: bool = false


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Eine Unterklasse hängt ihren Angriff an.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if frame_size <= 0:
		problems.append("frame_size muss größer als 0 sein (ist %d)." % frame_size)
		return problems

	problems.append_array(ConfigChecks.find_positive_problems("scale", scale))
	problems.append_array(
		ConfigChecks.find_non_negative_problems("facing_deadzone_px", facing_deadzone_px)
	)
	problems.append_array(ConfigChecks.find_positive_problems("hitbox_radius_px", hitbox_radius_px))
	if corpse_linger_ms < 0:
		problems.append("corpse_linger_ms muss mindestens 0 sein (ist %d)." % corpse_linger_ms)
	if corpse_fade_out_ms < 0:
		problems.append("corpse_fade_out_ms muss mindestens 0 sein (ist %d)." % corpse_fade_out_ms)
	if max_corpses < 0:
		problems.append("max_corpses muss mindestens 0 sein (ist %d)." % max_corpses)
	problems.append_array(_find_clip_problems("walk", walk))
	problems.append_array(_find_clip_problems("death", death))
	return problems


## Meldungen zu einem Clip dieser Figur (fehlt, ungültige Bilder), mit dem Namen des Clips davor.
func _find_clip_problems(clip_name: String, clip: SpriteClipDef) -> Array[String]:
	var problems: Array[String] = []
	if clip == null:
		problems.append("%s fehlt." % clip_name)
		return problems
	for clip_problem in clip.validate(frame_size):
		problems.append("%s: %s" % [clip_name, clip_problem])
	return problems
