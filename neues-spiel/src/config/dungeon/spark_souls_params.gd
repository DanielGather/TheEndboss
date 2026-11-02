class_name SparkSoulsParams
extends Resource
## Die gemeinsamen Werte von "Funkenseelen" (`FunkenseelenParams` in PRD Fähigkeiten-Upgrades 7.1):
## Jeder eingesammelte EXP-Orb schießt Funken auf den nächsten Gegner. Wie viele Funken und ob sie
## durchschlagen, steht je Stufe im `SparkSoulsEffect`; alles andere hier.

@export_group("Schaden")
## Schaden eines Funkens als Anteil des effektiven Schadens der Start-Fähigkeit (größer als 0).
## Beispiel: 0,4 = 40 %. Krit wirkt; Lebensraub nicht (Koeffizient 0, `AbilityTraits`).
@export var damage_ratio: float = 0.4

@export_group("Lebensraub")
## Wie stark Funken Lebensraub auslösen, von 0 bis 1. Beispiel: 0 = gar nicht.
@export_range(0.0, 1.0, 0.05) var lifesteal_coefficient: float = 0.0

@export_group("Flug")
## Fluggeschwindigkeit in Einheiten pro Sekunde (größer als 0). Beispiel: 600.
@export var speed_px: float = 600.0
## Größte Entfernung, in der ein Funke ein Ziel sucht und in der er fliegt, in Einheiten (größer
## als 0). Beispiel: 500.
@export var range_px: float = 500.0
## Trefferradius eines Funkens in Einheiten (größer als 0); zum Radius des Gegners addiert.
## Beispiel: 6.
@export var hit_radius_px: float = 6.0
## Höchstzahl gleichzeitig fliegender Funken (mindestens 1), Schutz vor sehr vielen Orbs.
## Beispiel: 40.
@export var max_active_sparks: int = 40

@export_group("Optik")
## Farbe der Funken und des Schweifs.
@export var spark_color: Color = Color("ffd25a")
## Radius des gezeichneten Funkens in Einheiten (größer als 0). Beispiel: 5.
@export var draw_radius_px: float = 5.0
## Länge des Schweifs in gemerkten Positionen (mindestens 1). Beispiel: 8.
@export var trail_length: int = 8
## Dauer des hellen Blitzes an der Figur beim Einsammeln in Millisekunden (mindestens 0).
## Beispiel: 120.
@export var flash_duration_ms: float = 120.0
## Radius des Blitzes in Einheiten (größer als 0). Beispiel: 30.
@export var flash_radius_px: float = 30.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for property_name: String in [
		"damage_ratio", "speed_px", "range_px", "hit_radius_px", "draw_radius_px", "flash_radius_px"
	]:
		problems.append_array(
			ConfigChecks.find_positive_problems(property_name, get(property_name))
		)
	problems.append_array(
		ConfigChecks.find_non_negative_problems("flash_duration_ms", flash_duration_ms)
	)
	for count_name: String in ["max_active_sparks", "trail_length"]:
		if int(get(count_name)) < 1:
			problems.append(
				"%s muss mindestens 1 sein (ist %d)." % [count_name, int(get(count_name))]
			)
	return problems
