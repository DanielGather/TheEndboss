class_name SpellCarriersLook
extends Resource
## Wie die Träger der Entwicklungen aussehen (PRD Karten, Builds und Entwicklungen 9.4): die
## Glutkugeln des Feuerkranzes und die Blitzkugeln. Nur Optik; wo sie sind, entscheiden
## `FireballCarriers` und `ChainCarriers`.

@export_group("Glutkugeln")
## Farbe des Kerns einer Glutkugel.
@export var orb_core_color: Color = Color("fff1c2")
## Farbe des Scheins um eine Glutkugel.
@export var orb_glow_color: Color = Color("ff7a1a")
## Halbmesser des Kerns in Einheiten.
@export var orb_radius_px: float = 7.0

@export_group("Blitzkugeln")
## Farbe des Kerns einer Blitzkugel.
@export var ball_core_color: Color = Color("f2fbff")
## Farbe des Scheins und der Funken um eine Blitzkugel.
@export var ball_glow_color: Color = Color("5ac8ff")
## Halbmesser des Kerns in Einheiten.
@export var ball_radius_px: float = 10.0
## So viele zuckende Funken hat eine Blitzkugel.
@export var ball_spark_count: int = 4

@export_group("Weitere Träger")
## Je Art (`CarrierMarker.Kind`, in dieser Reihenfolge) ein Look: Eisspiegel, gesammelte Lanze,
## Pulsstein, Glutturm, Glutsäule, Geisterhort, Runenträger. Fehlt einer, wird die Art nicht
## gezeichnet.
@export var markers: Array[CarrierMarkerLook] = []
## Kältestau: so weit über der Figur stehen die gesammelten Lanzen, in Einheiten.
@export var stored_lance_distance_px: float = 38.0
## Kältestau: so viele Grad stehen zwei gesammelte Lanzen auseinander.
@export var stored_lance_spread_deg: float = 18.0

@export_group("Schein")
## Der Schein reicht so viele Kern-Halbmesser weit.
@export var glow_scale: float = 2.6
## So viele Lagen hat der Schein (mehr = weicher).
@export var glow_layers: int = 5
## So oft je Sekunde pulsiert der Schein.
@export var pulse_per_s: float = 1.6
## So weit pulsiert der Schein (Anteil seiner Größe).
@export var pulse_amount: float = 0.15


func validate() -> Array[String]:
	var problems: Array[String] = []
	if orb_radius_px <= 0.0 or ball_radius_px <= 0.0:
		problems.append("orb_radius_px und ball_radius_px müssen größer als 0 sein.")
	if glow_scale < 1.0 or glow_layers < 1:
		problems.append("glow_scale braucht mindestens 1, glow_layers mindestens 1.")
	if ball_spark_count < 0 or pulse_per_s < 0.0 or pulse_amount < 0.0:
		problems.append("ball_spark_count, pulse_per_s und pulse_amount dürfen nicht negativ sein.")
	if not markers.is_empty() and markers.size() != CarrierMarker.Kind.size():
		problems.append(
			"markers braucht je Art von Träger einen Look (%d)." % CarrierMarker.Kind.size()
		)
	for marker in markers:
		if marker == null:
			problems.append("markers enthält eine Lücke.")
			continue
		problems.append_array(marker.validate())
	return problems


## Der Look einer Art von Träger, `null` ohne.
func get_marker_look(kind: CarrierMarker.Kind) -> CarrierMarkerLook:
	return markers[kind] if kind < markers.size() else null
