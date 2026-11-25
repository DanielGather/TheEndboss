class_name ArchivistCollapseVisualConfig
extends Resource
## Die Optik der zerbrechenden Arena (PRD Boss4_Archivar, Abschnitte 5.5 und 8.2).

@export_group("Bruch")
## Eine Zeile Kacheln: erst die Risse, dann der Fall.
@export var sheet: Texture2D
## Kantenlänge einer Kachel in Pixeln.
@export var frame_size: int = 16
## Anzahl der Bilder mit Rissen.
@export var crack_frames: int = 4
## Dauer des Falls in Millisekunden.
@export var fall_ms: float = 400.0

@export_group("Warnung")
## Rand einer reißenden Platte.
@export var warning_color: Color = Color(1.0, 0.75, 0.3, 0.8)
## Breite des Rands.
@export var warning_width: float = 4.0

@export_group("Schlag")
## Kamerawackeln in Pixeln.
@export var shake_px: float = 8.0
## Dauer des Wackelns in Millisekunden.
@export var shake_ms: float = 300.0
## Anzahl der Staubteilchen.
@export var dust_count: int = 24
## Dauer des Staubs in Millisekunden.
@export var dust_ms: float = 600.0
## So weit fliegt der Staub.
@export var dust_distance: float = 110.0
## Größe eines Teilchens.
@export var dust_size: float = 6.0
## Farbe des Staubs.
@export var dust_color: Color = Color(0.6, 0.52, 0.48, 0.8)
## Herkunft des Staubs von der Mitte des Archivars aus.
@export var dust_offset: Vector2 = Vector2(0.0, 40.0)


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if sheet == null:
		problems.append("sheet fehlt.")
	elif crack_frames < 1 or sheet.get_width() <= crack_frames * frame_size:
		problems.append("crack_frames passt nicht zum Sheet.")
	for property_name: String in [
		"fall_ms", "warning_width", "dust_ms", "dust_distance", "dust_size"
	]:
		var amount: float = get(property_name)
		problems.append_array(ConfigChecks.find_positive_problems(property_name, amount))
	problems.append_array(ConfigChecks.find_non_negative_problems("shake_px", shake_px))
	problems.append_array(ConfigChecks.find_non_negative_problems("shake_ms", shake_ms))
	if dust_count < 0:
		problems.append("dust_count muss mindestens 0 sein (ist %d)." % dust_count)
	return problems
