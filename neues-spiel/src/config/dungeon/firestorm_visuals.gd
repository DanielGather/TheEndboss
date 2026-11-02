class_name FirestormVisuals
extends Resource
## Das Aussehen des Feuersturms (`FeuersturmVisuals` in PRD Fähigkeiten-Upgrades 9): Bodenring,
## kreisende Flammen, Glut in einer Spirale nach innen und die Effekte beim Puls. Fehlt die Textur
## des Rings, zeichnet die Ansicht einen Ring aus Bögen (so ist der Feuersturm ohne Grafik
## testbar). Niedrige Deckkraft und eine Tiefe unter den Strahlen halten ihn lesbar.

@export_group("Bodenring")
## Textur des Rings (additiv gezeichnet). Leer = ein gezeichneter Ring aus Bögen.
@export var ring_texture: Texture2D = null
## Drehung des Rings in Grad pro Sekunde. Beispiel: 45.
@export var ring_rotation_deg_per_sec: float = 45.0
## Deckkraft des Rings, von 0 bis 1. Beispiel: 0,55.
@export_range(0.0, 1.0, 0.01) var ring_alpha: float = 0.55
## Wie stark die Helligkeit des Rings pulsiert, von 0 bis 1. Beispiel: 0,15.
@export_range(0.0, 1.0, 0.01) var ring_brightness_pulse: float = 0.15
## Farbe des Rings und des Wirbels.
@export var ring_color: Color = Color("ff7a2a")
## Dicke des gezeichneten Rings in Einheiten (größer als 0). Beispiel: 8.
@export var ring_thickness_px: float = 8.0

@export_group("Flammen")
## Anzahl der kreisenden Flammen (mindestens 0). Beispiel: 4.
@export var flame_count: int = 4
## Umlauf der Flammen in Grad pro Sekunde. Beispiel: 180.
@export var flame_orbit_deg_per_sec: float = 180.0
## Größe einer Flamme in Einheiten (größer als 0). Beispiel: 18.
@export var flame_size_px: float = 18.0
## Farbe der Flammen.
@export var flame_color: Color = Color("ffb23a")

@export_group("Glut")
## Anzahl der Glutpunkte (mindestens 0). Beispiel: 60.
@export var ember_amount: int = 60
## Farbe am Rand der Fläche (Gelb).
@export var ember_start_color: Color = Color("ffd25a")
## Farbe in der Mitte, kurz vor dem Verglühen (Dunkelrot).
@export var ember_end_color: Color = Color("8a1a10")
## Umlauf der Glut in Umdrehungen pro Sekunde. Beispiel: 0,4.
@export var ember_orbit_velocity: float = 0.4
## Wie lange ein Glutpunkt von außen nach innen braucht, in Sekunden (größer als 0). Beispiel: 1,6.
@export var ember_lifetime_sec: float = 1.6
## Größe eines Glutpunkts in Einheiten (größer als 0). Beispiel: 3.
@export var ember_size_px: float = 3.0

@export_group("Puls")
## Stärke des Bildschirmwackelns beim Puls in Pixeln (mindestens 0). Beispiel: 2,5.
@export var pulse_screen_shake_px: float = 2.5
## Dauer des Wackelns in Millisekunden (mindestens 0). Beispiel: 150.
@export var pulse_screen_shake_ms: float = 150.0
## Deckkraft des hellen Lichtkreises beim Puls, von 0 bis 1. Beispiel: 0,35.
@export_range(0.0, 1.0, 0.01) var pulse_flash_alpha: float = 0.35

@export_group("Tiefe")
## Zeichenreihenfolge (`z_index`), negativ = unter Gegnern, Projektilen und Strahlen. Beispiel: -1.
@export var z_index: int = -1


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for property_name: String in [
		"ring_thickness_px", "flame_size_px", "ember_lifetime_sec", "ember_size_px"
	]:
		problems.append_array(
			ConfigChecks.find_positive_problems(property_name, get(property_name))
		)
	for property_name: String in ["ring_alpha", "ring_brightness_pulse", "pulse_flash_alpha"]:
		problems.append_array(
			ConfigChecks.find_range_problems(property_name, get(property_name), 0.0, 1.0)
		)
	for property_name: String in ["pulse_screen_shake_px", "pulse_screen_shake_ms"]:
		problems.append_array(
			ConfigChecks.find_non_negative_problems(property_name, get(property_name))
		)
	for count_name: String in ["flame_count", "ember_amount"]:
		if int(get(count_name)) < 0:
			problems.append(
				"%s darf nicht negativ sein (ist %d)." % [count_name, int(get(count_name))]
			)
	return problems
