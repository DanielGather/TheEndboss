class_name ArchivistSealsConfig
extends Resource
## Siegel brechen (PRD Boss4_Archivar, Abschnitt 5.7). Das Zeitlimit steht in der Timeline.

@export_group("Siegel")
## Die Kacheln der Siegel.
@export
var tiles: Array[Vector2i] = [Vector2i(6, 4), Vector2i(31, 4), Vector2i(6, 16), Vector2i(31, 16)]
## Radius des Trefferkreises in Einheiten.
@export var hit_radius: float = 36.0
## Treffer, bis ein Siegel bricht.
@export var hits: int = 8
## Leuchtzeit je Siegel beim Zeigen der Reihenfolge (Sekunden).
@export var order_step_s: float = 0.5
## Anteil des maximalen Lebens, den der Rückschlag kostet.
@export var backlash_hp_share: float = 0.3


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("hit_radius", hit_radius))
	problems.append_array(
		ConfigChecks.find_range_problems("backlash_hp_share", backlash_hp_share, 0.0, 1.0)
	)
	problems.append_array(ConfigChecks.find_positive_problems("order_step_s", order_step_s))
	if hits < 1:
		problems.append("hits muss mindestens 1 sein (ist %d)." % hits)
	if tiles.is_empty():
		problems.append("tiles ist leer.")
	return problems
