class_name PowerConfig
extends Resource
## Die Formel der Spielerstärke (`PowerConfig` in PRD_Dungeon_Skalierung 11.1). Power =
## `DPS hoch dps_weight` mal `EHP hoch ehp_weight`, auf den Standard-Charakter normiert
## (`PlayerPower`). Es gibt eine globale Instanz (`DungeonContent.power`).

@export_group("Gewichte")
## Gewicht des Schadens pro Sekunde (DPS) in der Formel (größer als 0). Beispiel: 0.5; mit 0.5 für
## beide Gewichte ist Power das geometrische Mittel aus DPS und EHP.
@export var dps_weight: float = 0.5
## Gewicht der effektiven Lebenspunkte (EHP) in der Formel (größer als 0). Beispiel: 0.5.
@export var ehp_weight: float = 0.5

@export_group("EHP")
## Wie viele Sekunden Regeneration ins EHP einfließen (mindestens 0). Beispiel: 30 = Lebens-
## regeneration von 30 Sekunden zählt zu den Lebenspunkten.
@export var regen_window_sec: float = 30.0
## Wie stark Lebensraub das EHP erhöht (mindestens 0): EHP mal `1 + lifesteal x Gewicht`.
## Beispiel: 3 = 10 % Lebensraub erhöhen das EHP um 30 %.
@export var lifesteal_weight: float = 3.0

@export_group("Anzeige")
## Wird die Power so normiert, dass der Standard-Charakter ohne Ausrüstung genau `normalized_value`
## hat? Aus = der Rohwert.
@export var normalize_to_default_character: bool = true
## Die Power des Standard-Charakters ohne Ausrüstung (größer als 0). Beispiel: 100.
@export var normalized_value: float = 100.0
## Auf ein Vielfaches davon wird die angezeigte Power gerundet (größer als 0). Beispiel: 1 = ganze
## Zahlen.
@export var display_rounding: float = 1.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for property_name: String in [
		"dps_weight", "ehp_weight", "normalized_value", "display_rounding"
	]:
		var value: float = get(property_name)
		problems.append_array(ConfigChecks.find_positive_problems(property_name, value))
	for property_name: String in ["regen_window_sec", "lifesteal_weight"]:
		var value: float = get(property_name)
		problems.append_array(ConfigChecks.find_non_negative_problems(property_name, value))
	return problems
