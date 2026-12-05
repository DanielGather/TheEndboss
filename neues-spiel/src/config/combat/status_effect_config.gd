class_name StatusEffectConfig
extends Resource
## Die Zustände der Elemente im Dungeon (PRD Elemente und Zustände 6): Jeder Treffer mit einem
## Element legt dessen Zustand auf den Gegner: Feuer den Brand, Frost Kälte (Unterkühlung bis zum
## Einfrieren), Blitz den Schock. Die Feuerball-Talente verstärken den Brand des Feuerballs
## (`BurnEffect`, `SpreadingFireEffect`), die fertigen Zahlen eines Treffers trägt `StatusParams`.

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

@export_group("Unterkühlung")
## Wie schnell Frost-Treffer die Kälte (0 bis 100) füllen: Kälte = Schaden / maximales Leben des
## Gegners × dieser Wert (größer als 0). Beispiel: 250 = 40 % seines Lebens als Frostschaden füllen
## die Kälte ganz und frieren ihn ein.
@export var chill_buildup_factor: float = 250.0
## So viel Prozent langsamer ist ein Gegner bei voller Kälte, anteilig darunter (0 bis 100).
## Mit Gegenwind gilt die stärkere Verlangsamung. Beispiel: 40 = bei Kälte 50 20 % langsamer.
@export var chill_max_slow_percent: float = 40.0
## So lange nach dem letzten Frost-Treffer bleibt die Kälte stehen, in Millisekunden (0 oder mehr).
@export var chill_decay_delay_ms: float = 1000.0
## Danach sinkt die Kälte um so viel je Sekunde (größer als 0). Beispiel: 25 = volle Kälte ist
## nach 4 s weg.
@export var chill_decay_per_s: float = 25.0
## Farbton des unterkühlten Gegners (mal das Bild, Weiß = unverändert); Rückfall, bis der Zustand
## eine eigene Optik hat.
@export var chill_tint: Color = Color(0.78, 0.97, 1.0)

@export_group("Einfrieren")
## So lange steht ein eingefrorener Gegner still und greift nicht an, in Millisekunden (größer als
## 0); ein laufender Angriff pausiert. Beispiel: 1500 = 1,5 s.
@export var freeze_duration_ms: float = 1500.0
## Elite sind nur so viel mal so lange eingefroren (größer als 0, höchstens 1). Beispiel: 0,5 = halb
## so lange.
@export var freeze_elite_duration_factor: float = 0.5
## Nach dem Auftauen nimmt der Gegner so lange keine Kälte an, in Millisekunden (0 oder mehr); so
## lässt er sich nicht dauerhaft einfrieren.
@export var freeze_immunity_ms: float = 4000.0
## Farbton des eingefrorenen Gegners (mal das Bild); Rückfall, bis der Zustand eine eigene Optik
## hat.
@export var freeze_tint: Color = Color(0.55, 0.92, 1.0)

@export_group("Schock")
## So lange bleibt ein Gegner nach dem letzten Blitz-Treffer geschockt, in Millisekunden (größer als
## 0). Beispiel: 4000 = 4 s.
@export var shock_duration_ms: float = 4000.0
## So viel Prozent mehr Schaden machen kritische Treffer (jedes Elements) auf einen geschockten
## Gegner (größer als 0). Der Treffer, der den Schock auflegt, hat noch nichts davon.
@export var shock_crit_damage_bonus_percent: float = 25.0
## Farbton des geschockten Gegners (mal das Bild); Rückfall, bis der Zustand eine eigene Optik hat.
@export var shock_tint: Color = Color(1.0, 0.95, 0.5)

@export_group("Frostleiste (Boss)")
## Wie schnell Frost-Treffer die Frostleiste eines Bosses (0 bis 100) füllen: Füllung = Schaden /
## maximales Leben des Ziels × dieser Wert (größer als 0). Bosse frieren nicht ein und werden nicht
## langsamer. Beispiel: 1200 = rund 8 % seines Lebens als Frostschaden füllen die Leiste. Ohne
## Frost-Treffer sinkt sie wie die Kälte (`chill_decay_delay_ms`, `chill_decay_per_s`).
@export var boss_buildup_factor: float = 1200.0
## So lange ist der Boss bei voller Frostleiste spröde, in Millisekunden (größer als 0).
@export var brittle_duration_ms: float = 5000.0
## So viel Prozent mehr Schaden aus allen Quellen nimmt ein spröder Boss (größer als 0). Die
## Zustandsstärke ändert diesen Wert nicht, sie füllt nur die Leiste schneller.
@export var brittle_damage_taken_percent: float = 20.0
## Nach dem Spröde-Sein bleibt die Leiste so lange leer und nimmt nichts an, in Millisekunden
## (0 oder mehr); sonst wäre der Boss mit genug Frost dauerhaft spröde.
@export var brittle_immunity_ms: float = 5000.0

@export_group("Frostleiste (Anzeige)")
## Maße und Farben der Frostleiste unter der Lebensleiste des Bosses (Füllung = Frost-Farbe). Leer =
## keine Anzeige. `offset_y` ist hier die Höhe über ihrem Ankerpunkt (am besten = `height`).
@export var frost_bar: HealthBarConfig = null
## Abstand der Frostleiste unter der Lebensleiste in Arena-Einheiten (0 oder mehr).
@export var frost_bar_gap: float = 3.0
## Füllfarbe der Leiste, solange der Boss spröde ist (sie zeigt dann die Restzeit).
@export var brittle_bar_color: Color = Color(0.93, 0.99, 1.0)
## Farbe der Eiskanten in der Füllung: schräge Facetten und die gezackte Kante, mit der die Leiste
## zufriert (PRD 6.5).
@export var frost_bar_crystal_color: Color = Color(0.95, 1.0, 0.99, 0.75)
## Abstand der schrägen Facetten in der Füllung, in Arena-Einheiten (größer als 0). Beispiel: 7.
@export var frost_bar_facet_spacing: float = 7.0
## Farbe der Risse, die über die Leiste laufen, solange der Boss spröde ist.
@export var brittle_crack_color: Color = Color(0.06, 0.16, 0.24, 0.9)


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
	problems.append_array(_find_cold_and_shock_problems())
	problems.append_array(_find_boss_frost_problems())
	return problems


## Frostleiste und Spröde im Boss-Kampf.
func _find_boss_frost_problems() -> Array[String]:
	var problems: Array[String] = []
	for positive_name: String in [
		"boss_buildup_factor", "brittle_duration_ms", "brittle_damage_taken_percent"
	]:
		problems.append_array(
			ConfigChecks.find_positive_problems(positive_name, float(get(positive_name)))
		)
	problems.append_array(
		ConfigChecks.find_positive_problems("frost_bar_facet_spacing", frost_bar_facet_spacing)
	)
	for non_negative_name: String in ["brittle_immunity_ms", "frost_bar_gap"]:
		problems.append_array(
			ConfigChecks.find_non_negative_problems(
				non_negative_name, float(get(non_negative_name))
			)
		)
	if frost_bar != null:
		problems.append_array(frost_bar.validate())
	return problems


## Unterkühlung, Einfrieren und Schock.
func _find_cold_and_shock_problems() -> Array[String]:
	var problems: Array[String] = []
	for positive_name: String in [
		"chill_buildup_factor",
		"chill_decay_per_s",
		"freeze_duration_ms",
		"freeze_elite_duration_factor",
		"shock_duration_ms",
		"shock_crit_damage_bonus_percent",
	]:
		problems.append_array(
			ConfigChecks.find_positive_problems(positive_name, float(get(positive_name)))
		)
	for non_negative_name: String in ["chill_decay_delay_ms", "freeze_immunity_ms"]:
		problems.append_array(
			ConfigChecks.find_non_negative_problems(
				non_negative_name, float(get(non_negative_name))
			)
		)
	problems.append_array(
		ConfigChecks.find_range_problems(
			"chill_max_slow_percent", chill_max_slow_percent, 0.0, 100.0
		)
	)
	if freeze_elite_duration_factor > 1.0:
		problems.append(
			(
				"freeze_elite_duration_factor darf höchstens 1 sein (ist %s)."
				% freeze_elite_duration_factor
			)
		)
	return problems
