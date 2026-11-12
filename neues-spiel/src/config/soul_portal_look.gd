class_name SoulPortalLook
extends Resource
## Die Optik des Portals der Opferseele (PRD Boss3_Seelenhirte, Abschnitt 9.3): zwei gegenläufig
## drehende Ringe, die von `start_radius` auf `end_radius` wachsen, eine dunkle Scheibe in der
## Mitte, Funken, die nach innen gesogen werden, und beim Auftauchen der Seele ein kurzes
## Zusammenziehen mit Funkenstoß. Die Dauer des Portals steht in der `SacrificeSoulConfig`.

@export_group("Ringe")
## Farbe der Ringe (additiv).
@export var ring_color: Color = Color("3fe0c5")
## Breite eines Rings in Einheiten.
@export var ring_width: float = 3.0
## Radius der Ringe beim Öffnen.
@export var start_radius: float = 10.0
## Radius der Ringe am Ende des Portals.
@export var end_radius: float = 46.0
## Umdrehungen pro Sekunde (der zweite Ring dreht gegenläufig).
@export var ring_spin_hz: float = 0.5
## Anteil des Kreises, den ein Ring zeigt (0 bis 1; ein offener Bogen zeigt die Drehung).
@export var ring_arc_ratio: float = 0.75
## Punkte, aus denen ein Ring gebaut wird.
@export var circle_points: int = 32

@export_group("Scheibe")
## Farbe der dunklen Scheibe in der Mitte.
@export var disc_color: Color = Color("061317")
## Deckkraft der Scheibe (0 bis 1).
@export var disc_alpha: float = 0.6

@export_group("Sog")
## Funken, die nach innen gesogen werden (0 = keine).
@export var suction_amount: int = 16
## Lebensdauer eines Funkens in Sekunden.
@export var suction_lifetime_s: float = 0.6
## Größe eines Funkens in Einheiten.
@export var spark_size: float = 4.0

@export_group("Auftauchen")
## Wie lange sich die Ringe beim Auftauchen zusammenziehen und verblassen, in Millisekunden.
@export var emerge_ms: float = 200.0
## Funken beim Auftauchen.
@export var emerge_burst_amount: int = 12
## Tempo der Funken beim Auftauchen in Einheiten pro Sekunde.
@export var emerge_burst_speed: float = 100.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var ratios: Dictionary[String, float] = {
		"disc_alpha": disc_alpha, "ring_arc_ratio": ring_arc_ratio
	}
	for value_name in ratios:
		var value := ratios[value_name]
		if not is_finite(value) or value < 0.0 or value > 1.0:
			problems.append("%s muss zwischen 0 und 1 liegen (ist %s)." % [value_name, value])
	var positive_values: Dictionary[String, float] = {
		"ring_width": ring_width,
		"start_radius": start_radius,
		"end_radius": end_radius,
		"suction_lifetime_s": suction_lifetime_s,
		"spark_size": spark_size,
		"emerge_ms": emerge_ms,
	}
	for value_name in positive_values:
		var value := positive_values[value_name]
		if not is_finite(value) or value <= 0.0:
			problems.append("%s muss endlich und größer als 0 sein (ist %s)." % [value_name, value])
	var non_negative_values: Dictionary[String, float] = {
		"ring_spin_hz": ring_spin_hz, "emerge_burst_speed": emerge_burst_speed
	}
	for value_name in non_negative_values:
		var value := non_negative_values[value_name]
		if not is_finite(value) or value < 0.0:
			problems.append("%s muss endlich und mindestens 0 sein (ist %s)." % [value_name, value])
	if suction_amount < 0 or emerge_burst_amount < 0:
		problems.append("suction_amount und emerge_burst_amount müssen mindestens 0 sein.")
	if circle_points < 8:
		problems.append("circle_points muss mindestens 8 sein (ist %d)." % circle_points)
	return problems
