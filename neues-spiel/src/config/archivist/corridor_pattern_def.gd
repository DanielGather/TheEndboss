class_name CorridorPatternDef
extends Resource
## Ein Geschossmuster des Flucht-Korridors (PRD Boss4_Archivar, Abschnitt 5.8).

## Die Art des Musters.
enum Kind {
	## Eine Reihe fliegender Seiten über die ganze Höhe mit einer Lücke.
	SIDE_STORM,
	## Eine drehende Spirale aus dem Buch.
	RUNE_SPIRAL,
	## Bücher fallen aus dem oberen Regal.
	BOOK_AVALANCHE,
}

@export_group("Muster")
## Die Art des Musters.
@export var kind: Kind = Kind.SIDE_STORM
## Dauer des Musters in Sekunden.
@export var duration_s: float = 8.0

@export_group("Geschosse")
## Tempo der Seiten und Runen in Einheiten pro Sekunde.
@export var shot_speed: float = 260.0
## Radius ihres Trefferkreises in Einheiten.
@export var hit_radius: float = 14.0

@export_group("Seitensturm")
## Abstand zweier Reihen in Sekunden.
@export var row_interval_s: float = 1.6
## Höhe der Lücke in Kacheln.
@export var gap_tiles: int = 2
## So viele Kacheln wandert die Lücke höchstens je Reihe.
@export var max_gap_shift_tiles: int = 3

@export_group("Runenspirale")
## Geschosse einer Spirale.
@export var spiral_projectiles: int = 12
## Dauer einer Spirale in Sekunden.
@export var spiral_s: float = 2.0
## Winkel, den eine Spirale überstreicht (Grad).
@export var spiral_spread_deg: float = 70.0

@export_group("Bücherlawine")
## So lange vorher zeigt sich der Schatten (Sekunden).
@export var shadow_s: float = 0.8
## Abstand zweier Bücher in Sekunden.
@export var book_interval_s: float = 0.4
## Radius ihres Trefferkreises in Einheiten.
@export var book_radius: float = 44.0


## Abstand zweier Würfe in Sekunden.
func get_interval_s() -> float:
	match kind:
		Kind.RUNE_SPIRAL:
			return spiral_s / spiral_projectiles
		Kind.BOOK_AVALANCHE:
			return book_interval_s
	return row_interval_s


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("duration_s", duration_s))
	problems.append_array(ConfigChecks.find_positive_problems("row_interval_s", row_interval_s))
	problems.append_array(ConfigChecks.find_positive_problems("spiral_s", spiral_s))
	problems.append_array(ConfigChecks.find_positive_problems("shadow_s", shadow_s))
	problems.append_array(ConfigChecks.find_positive_problems("shot_speed", shot_speed))
	problems.append_array(ConfigChecks.find_positive_problems("hit_radius", hit_radius))
	problems.append_array(ConfigChecks.find_positive_problems("book_interval_s", book_interval_s))
	problems.append_array(ConfigChecks.find_positive_problems("book_radius", book_radius))
	problems.append_array(
		ConfigChecks.find_range_problems("spiral_spread_deg", spiral_spread_deg, 0.0, 180.0)
	)
	if gap_tiles < 1 or max_gap_shift_tiles < 0 or spiral_projectiles < 1:
		problems.append("gap_tiles, max_gap_shift_tiles und spiral_projectiles sind zu klein.")
	return problems
