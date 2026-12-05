class_name TriggerFxLook
extends Resource
## Die Optik der Auslöser (PRD Zauber, Auslöser, Runenwörter 5.5, Etappe 12), gezeichnet von
## `TriggerFxView` im Dungeon und im Boss-Kampf: Ein ausgelöster Zauber ist zu erkennen, weil
## ein kurzer Lichtfaden vom Auslöser (Krit-Treffer, Leiche, Blink-Startpunkt, Figur) zur
## Stabspitze läuft und sie aufleuchten lässt, in der Akzentfarbe des gebundenen Zaubers.
## Widerhall (Echo-Ringe am Ziel), Todesfunke (Nova bis zu ihrem Umkreis) und Überladung
## (Entladung an der Stabspitze) haben eigene Effekte in der Akzentfarbe ihrer Rune. Nur
## Darstellung, keine Spielwerte (Regel 8).

@export_group("Lichtfaden")
## So lange läuft die Spitze des Fadens vom Auslöser bis zur Stabspitze, in Millisekunden.
@export var thread_travel_ms: float = 150.0
## So lange steht der Faden danach noch und zieht sich zur Stabspitze zurück, in Millisekunden.
@export var thread_linger_ms: float = 170.0
## Breite des Scheins um den Faden in Pixeln.
@export var thread_glow_width_px: float = 10.0
## Breite des hellen Kerns in Pixeln.
@export var thread_core_width_px: float = 2.5
## Deckkraft des Scheins (0 bis 1).
@export var thread_glow_alpha: float = 0.4
## Wie weit der Kern zum Weiß hin aufgehellt ist (0 = Akzentfarbe, 1 = weiß).
@export var thread_core_whiten: float = 0.55
## So weit biegt sich der Faden zur Seite, in Pixeln (0 = gerade).
@export var thread_arc_px: float = 22.0
## Radius des hellen Kopfs an der Spitze des Fadens in Pixeln.
@export var thread_head_radius_px: float = 11.0

@export_group("Aufleuchten am Stab")
## Radius des Aufleuchtens an der Stabspitze in Pixeln.
@export var flare_radius_px: float = 30.0
## So lange leuchtet die Stabspitze nach, in Millisekunden.
@export var flare_ms: float = 240.0
## Deckkraft des Aufleuchtens am Anfang (0 bis 1).
@export var flare_alpha: float = 0.85
## So viele Funken stieben beim Aufleuchten.
@export var flare_spark_count: int = 6
## Anfangstempo dieser Funken in Pixeln je Sekunde.
@export var flare_spark_speed_px_s: float = 140.0

@export_group("Widerhall")
## Größter Radius der Echo-Ringe am getroffenen Ziel in Pixeln.
@export var echo_radius_px: float = 32.0
## So lange läuft ein Echo-Ring, in Millisekunden.
@export var echo_ms: float = 300.0
## So viel später als der erste startet der zweite Ring, in Millisekunden.
@export var echo_delay_ms: float = 90.0
## Strichbreite der Echo-Ringe in Pixeln.
@export var echo_width_px: float = 3.0

@export_group("Todesfunke")
## So lange breitet sich die Nova bis zu ihrem Umkreis aus, in Millisekunden.
@export var nova_ms: float = 320.0
## Strichbreite des Nova-Rings in Pixeln.
@export var nova_ring_width_px: float = 5.0
## Deckkraft des Scheins in der Nova (0 bis 1).
@export var nova_fill_alpha: float = 0.25
## So viele Funken fliegen aus der Mitte.
@export var nova_spark_count: int = 12
## Anfangstempo dieser Funken in Pixeln je Sekunde.
@export var nova_spark_speed_px_s: float = 300.0

@export_group("Überladung")
## Radius der Entladung an der Stabspitze in Pixeln.
@export var overcharge_radius_px: float = 44.0
## So lange läuft die Entladung, in Millisekunden.
@export var overcharge_ms: float = 300.0
## So viele gezackte Blitze springen aus der Stabspitze.
@export var overcharge_bolt_count: int = 6

@export_group("Funken")
## Lebensdauer eines Funkens in Millisekunden.
@export var spark_life_ms: float = 380.0
## Strichbreite eines Funkens in Pixeln.
@export var spark_width_px: float = 2.0
## Höchstzahl der Funken zugleich (Leistung).
@export var max_sparks: int = 120

@export_group("Licht")
## Stärke des kurzen Lichts bei Aufleuchten, Nova und Entladung (0 = keins).
@export var light_energy: float = 0.8
## So lange brennt das Licht, in Millisekunden.
@export var light_ms: float = 150.0

@export_group("Blitzen verringern")
## Faktor auf Licht und helle Flächen bei „Blitzen verringern“ (0 bis 1).
@export var reduced_flash_factor: float = 0.35

@export_group("Tiefe")
## Tiefe im Boss-Kampf (über den Zielen, wie die Optik der Zauber).
@export var arena_z_index: int = 10

@export_group("Grenzen")
## Höchstzahl der Effekte zugleich; ein weiterer fällt weg (Leistung).
@export var max_effects: int = 24


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for positive: String in [
		"thread_travel_ms",
		"thread_core_width_px",
		"flare_ms",
		"echo_ms",
		"nova_ms",
		"overcharge_ms",
	]:
		var number := float(get(positive))
		if not (number > 0.0 and is_finite(number)):
			problems.append("%s muss größer als 0 sein (ist %s)." % [positive, number])
	for share: String in [
		"thread_glow_alpha",
		"thread_core_whiten",
		"flare_alpha",
		"nova_fill_alpha",
		"reduced_flash_factor"
	]:
		var value := float(get(share))
		if not (value >= 0.0 and value <= 1.0):
			problems.append("%s muss zwischen 0 und 1 liegen (ist %s)." % [share, value])
	for not_negative: String in [
		"thread_linger_ms",
		"thread_glow_width_px",
		"thread_arc_px",
		"echo_delay_ms",
		"light_energy",
		"light_ms",
		"spark_life_ms"
	]:
		if float(get(not_negative)) < 0.0:
			problems.append("%s darf nicht negativ sein." % not_negative)
	if max_effects < 1:
		problems.append("max_effects muss mindestens 1 sein.")
	if max_sparks < 0 or flare_spark_count < 0 or nova_spark_count < 0:
		problems.append("max_sparks und die Zahl der Funken dürfen nicht negativ sein.")
	return problems
