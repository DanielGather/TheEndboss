class_name EliteVisualConfig
extends Resource
## Das Aussehen eines Elites (`visual` der `EliteConfig` in PRD_Dungeon_Skalierung 8.1).

@export_group("Umriss")
## Breite des Umrisses in Einheiten (mindestens 0). Beispiel: 3.
@export var outline_width_px: float = 3.0
## Leuchtet der Elite zusätzlich?
@export var glow: bool = true


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	return ConfigChecks.find_non_negative_problems("outline_width_px", outline_width_px)
