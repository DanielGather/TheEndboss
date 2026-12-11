class_name CarrierMarkerLook
extends Resource
## Wie eine Art von Träger aussieht (`CarrierMarker.Kind`, Etappe B2): Farben, Größe, Form und
## Funken. Nur Optik.

## Die Form des Kerns.
enum Shape { CIRCLE, DIAMOND, SQUARE, HEXAGON }

## Farbe des Kerns.
@export var core_color: Color = Color("e8f6ff")
## Farbe des Scheins und der Funken.
@export var glow_color: Color = Color("6cc8ff")
## Halbmesser des Kerns in Einheiten.
@export var radius_px: float = 9.0
## Form des Kerns.
@export var shape: Shape = Shape.CIRCLE
## So viele zuckende Funken hat der Träger (0 = keine).
@export var spark_count: int = 0
## Dreht sich die Form (Grad je Sekunde, 0 = steht still).
@export var spin_deg_per_s: float = 0.0


func validate() -> Array[String]:
	var problems: Array[String] = []
	if radius_px <= 0.0:
		problems.append("radius_px muss größer als 0 sein.")
	if spark_count < 0:
		problems.append("spark_count darf nicht negativ sein.")
	return problems
