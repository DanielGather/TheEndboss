class_name FirestormConfig
extends Resource
## Die Fähigkeit "Feuersturm", die Verschmelzung von Feuermantel und Feuerwelle auf Stufe 5
## (`FeuersturmParams` in PRD Fähigkeiten-Upgrades 9): ein Wirbel um die Figur, der dauernd Schaden
## macht und die Gegner darin anfälliger macht, und ein Puls, der sich ausdehnt, Schaden macht und
## die Gegner beim Zurückziehen zur Figur saugt. **Schaden (Regel 9):** Beide sind Anteile des
## Schadens der Vorgänger auf Stufe 5 (`cloak_option_id`, `wave_option_id`), also mit den
## Charakterwerten und deren Stufen-Boni gerechnet, nie feste Zahlen.

@export_group("Vorgänger")
## ID der Option des Flammenmantels, dessen Schaden auf Stufe 5 der Wirbel als Maß nimmt.
@export var cloak_option_id: String = "flame_cloak"
## ID der Option der Feuerwelle, deren Schaden auf Stufe 5 der Puls als Maß nimmt.
@export var wave_option_id: String = "fire_wave"

@export_group("Wirbel (Dauerschaden)")
## Radius in Einheiten, vor Flächen-Upgrades (größer als 0). Beispiel: 140.
@export var radius_px: float = 140.0
## Schaden pro Tick als Anteil des Mantel-Schadens auf Stufe 5 (größer als 0). Beispiel: 1,5.
@export var tick_damage_ratio: float = 1.5
## Zeit zwischen zwei Ticks in Sekunden, vor Abklingzeit-Upgrades (größer als 0). Beispiel: 0,4.
@export var tick_interval_sec: float = 0.4
## Gegner im Wirbel nehmen so viel Prozent mehr Schaden von allem (mindestens 0). Beispiel: 15.
@export var vulnerability_percent: float = 15.0

@export_group("Puls (Welle)")
## Zeit zwischen zwei Pulsen in Sekunden, vor Abklingzeit-Upgrades (größer als 0). Beispiel: 4.
@export var pulse_interval_sec: float = 4.0
## Ausdehnung beim Puls als Faktor auf den Radius (mindestens 1). Beispiel: 2,5.
@export var pulse_scale: float = 2.5
## Dauer des Ausdehnens in Sekunden (größer als 0). Beispiel: 0,3.
@export var pulse_out_sec: float = 0.3
## Dauer des Zurückziehens in Sekunden (größer als 0). Beispiel: 0,5.
@export var pulse_back_sec: float = 0.5
## Pulsschaden als Anteil des Wellen-Schadens auf Stufe 5 (größer als 0). Beispiel: 1,5.
@export var pulse_damage_ratio: float = 1.5
## Beim Zurückziehen werden Gegner so viele Einheiten zur Figur gezogen (mindestens 0).
## Beispiel: 30.
@export var pull_px: float = 30.0
## Lebensraub-Koeffizient des Pulses von 0 bis 1 (der des Wirbels steht in `traits`). Beispiel: 0,3.
@export_range(0.0, 1.0, 0.05) var pulse_lifesteal_coefficient: float = 0.3

@export_group("Upgrades")
## Tags (Aura, Fläche, Feuer) und Lebensraub-Koeffizient des Wirbels.
@export var traits: AbilityTraits = AbilityTraits.new()

@export_group("Optik")
## Das Aussehen: Ring, Flammen, Glut, Puls-Effekte.
@export var visuals: FirestormVisuals = FirestormVisuals.new()


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for property_name: String in [
		"radius_px",
		"tick_damage_ratio",
		"tick_interval_sec",
		"pulse_interval_sec",
		"pulse_out_sec",
		"pulse_back_sec",
		"pulse_damage_ratio",
	]:
		problems.append_array(
			ConfigChecks.find_positive_problems(property_name, get(property_name))
		)
	for property_name: String in ["vulnerability_percent", "pull_px"]:
		problems.append_array(
			ConfigChecks.find_non_negative_problems(property_name, get(property_name))
		)
	if not is_finite(pulse_scale) or pulse_scale < 1.0:
		problems.append("pulse_scale muss mindestens 1 sein (ist %s)." % pulse_scale)
	problems.append_array(
		ConfigChecks.find_range_problems(
			"pulse_lifesteal_coefficient", pulse_lifesteal_coefficient, 0.0, 1.0
		)
	)
	if cloak_option_id.is_empty():
		problems.append("cloak_option_id fehlt.")
	if wave_option_id.is_empty():
		problems.append("wave_option_id fehlt.")
	if traits == null:
		problems.append("traits fehlt.")
	else:
		for traits_problem in traits.validate():
			problems.append("traits: %s" % traits_problem)
	if visuals == null:
		problems.append("visuals fehlt.")
	else:
		for visuals_problem in visuals.validate():
			problems.append("visuals: %s" % visuals_problem)
	return problems
