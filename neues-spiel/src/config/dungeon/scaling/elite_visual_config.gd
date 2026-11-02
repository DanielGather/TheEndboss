class_name EliteVisualConfig
extends Resource
## Das Aussehen eines Elites (`visual` der `EliteConfig` in PRD_Dungeon_Skalierung 8.1).

@export_group("Umriss")
## Breite des Umrisses in Einheiten (mindestens 0). Beispiel: 3.
@export var outline_width_px: float = 3.0
## Leuchtet der Elite zusätzlich?
@export var glow: bool = true
## Wie viel breiter der Leuchtring ist als der Umriss (größer als 0). Beispiel: 3.
@export var glow_width_factor: float = 3.0
## Deckkraft des Leuchtrings, von 0 bis 1. Beispiel: 0.25.
@export_range(0.0, 1.0, 0.01) var glow_alpha: float = 0.25
## Abstand des Rings zur Hitbox in Einheiten (mindestens 0). Beispiel: 4.
@export var ring_gap_px: float = 4.0
## Wie viele Segmente der Ring hat (mindestens 8). Beispiel: 32.
@export var arc_points: int = 32

@export_group("Affix-Punkte")
## Radius eines Farbpunktes je Affix über dem Gegner, in Einheiten (größer als 0). Beispiel: 4.
@export var dot_radius_px: float = 4.0
## Abstand zweier Punkte in Einheiten (größer als 0). Beispiel: 12.
@export var dot_spacing_px: float = 12.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(
		ConfigChecks.find_non_negative_problems("outline_width_px", outline_width_px)
	)
	problems.append_array(
		ConfigChecks.find_positive_problems("glow_width_factor", glow_width_factor)
	)
	problems.append_array(ConfigChecks.find_non_negative_problems("ring_gap_px", ring_gap_px))
	problems.append_array(ConfigChecks.find_positive_problems("dot_radius_px", dot_radius_px))
	problems.append_array(ConfigChecks.find_positive_problems("dot_spacing_px", dot_spacing_px))
	problems.append_array(ConfigChecks.find_range_problems("glow_alpha", glow_alpha, 0.0, 1.0))
	if arc_points < 8:
		problems.append("arc_points muss mindestens 8 sein (ist %d)." % arc_points)
	return problems
