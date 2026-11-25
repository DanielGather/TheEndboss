class_name ArchivistDarknessConfig
extends Resource
## Dunkelheit und Laternen in Phase 3 (PRD Boss4_Archivar, Abschnitt 5.6).

@export_group("Dunkelheit")
## Deckkraft der Dunkelheit.
@export var darkness_alpha: float = 0.94
## Mit Lichtkreisen aus dem Shader; aus: halbdunkel ohne Löcher.
@export var use_shader: bool = true
## Deckkraft ohne Shader.
@export var fallback_alpha: float = 0.5
## Höchstzahl der Lichtkreise.
@export var max_lights: int = 16
## Lichtkreis um die Figur in Einheiten.
@export var player_light_radius: float = 140.0
## Lichtkreis um den Archivar in Einheiten.
@export var boss_light_radius: float = 90.0
## Lichtkreis um das gezeigte Zeichen über ihm in Einheiten.
@export var sign_light_radius: float = 70.0
## Deckkraft, mit der ein leuchtendes Runenfeld außerhalb des Lichts zu sehen ist.
@export var rune_hint_alpha: float = 0.15

@export_group("Laternen")
## Die Kacheln der Laternen: knapp über und knapp unter dem Runenraster von Phase 3,
## links und rechts am Rand. Brennen alle, ist die ganze Arena hell.
@export var lantern_tiles: Array[Vector2i] = [
	Vector2i(17, 5), Vector2i(20, 18), Vector2i(4, 10), Vector2i(33, 10)
]
## Lichtkreis einer brennenden Laterne in Einheiten.
@export var lantern_light_radius: float = 580.0
## Radius ihres Trefferkreises in Einheiten.
@export var lantern_hit_radius: float = 34.0
## So weit bleiben Kristalle von Laternen weg (Einheiten).
@export var crystal_clearance: float = 130.0
## Brenndauer in Sekunden.
@export var burn_s: float = 30.0
## Abklingzeit nach dem Erlöschen in Sekunden.
@export var cooldown_s: float = 4.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(
		ConfigChecks.find_range_problems("darkness_alpha", darkness_alpha, 0.0, 1.0)
	)
	problems.append_array(
		ConfigChecks.find_range_problems("fallback_alpha", fallback_alpha, 0.0, 1.0)
	)
	problems.append_array(
		ConfigChecks.find_positive_problems("player_light_radius", player_light_radius)
	)
	problems.append_array(
		ConfigChecks.find_positive_problems("boss_light_radius", boss_light_radius)
	)
	problems.append_array(
		ConfigChecks.find_positive_problems("lantern_light_radius", lantern_light_radius)
	)
	problems.append_array(ConfigChecks.find_positive_problems("burn_s", burn_s))
	problems.append_array(ConfigChecks.find_non_negative_problems("cooldown_s", cooldown_s))
	problems.append_array(
		ConfigChecks.find_positive_problems("sign_light_radius", sign_light_radius)
	)
	problems.append_array(
		ConfigChecks.find_range_problems("rune_hint_alpha", rune_hint_alpha, 0.0, 1.0)
	)
	problems.append_array(
		ConfigChecks.find_positive_problems("lantern_hit_radius", lantern_hit_radius)
	)
	problems.append_array(
		ConfigChecks.find_non_negative_problems("crystal_clearance", crystal_clearance)
	)
	if max_lights < lantern_tiles.size() + 3:
		problems.append("max_lights reicht nicht für alle Lichtkreise (ist %d)." % max_lights)
	return problems
