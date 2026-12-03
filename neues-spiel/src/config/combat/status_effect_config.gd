class_name StatusEffectConfig
extends Resource
## Die Zustände der Elemente im Dungeon (PRD Elemente und Zustände 6): Jeder Treffer mit einem
## Element legt dessen Zustand auf den Gegner. Bisher steht hier der Brand (Feuer); Unterkühlung,
## Einfrieren und Schock folgen mit eigenen Gruppen. Die Feuerball-Talente verstärken den Brand des
## Feuerballs (`BurnEffect`, `SpreadingFireEffect`), die fertigen Zahlen eines Treffers trägt
## `StatusParams`.

@export_group("Brand")
## Wie lange ein Gegner nach dem letzten Feuer-Treffer brennt, in Millisekunden (größer als 0).
## Beispiel: 3000 = 3 s.
@export var burn_duration_ms: float = 3000.0
## Abstand der Schadenstakte in Millisekunden (größer als 0); je Takt der passende Anteil. Beispiel:
## 500 = zwei Takte pro Sekunde.
@export var burn_tick_ms: float = 500.0
## Schaden je Sekunde in Prozent des entzündenden Treffers, ohne Talent (größer als 0, höchstens
## 100). Beispiel: 5 = 5 % des Treffers pro Sekunde.
@export var burn_base_damage_per_s_percent: float = 5.0
## Wie stark der Brandschaden Lebensraub auslöst, 0 bis 1 (1 = voll). PRD-Startwert: 0,1.
@export var burn_lifesteal_coefficient: float = 0.1
## Farbton des brennenden Gegners (mal das Bild, Weiß = unverändert); Rückfall, bis der Zustand
## eine eigene Optik hat.
@export var burn_tint: Color = Color(1.0, 0.55, 0.3)


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("burn_duration_ms", burn_duration_ms))
	problems.append_array(ConfigChecks.find_positive_problems("burn_tick_ms", burn_tick_ms))
	problems.append_array(
		ConfigChecks.find_positive_problems(
			"burn_base_damage_per_s_percent", burn_base_damage_per_s_percent
		)
	)
	if burn_base_damage_per_s_percent > 100.0:
		problems.append(
			(
				"burn_base_damage_per_s_percent darf höchstens 100 sein (ist %s)."
				% burn_base_damage_per_s_percent
			)
		)
	problems.append_array(
		ConfigChecks.find_range_problems(
			"burn_lifesteal_coefficient", burn_lifesteal_coefficient, 0.0, 1.0
		)
	)
	return problems
