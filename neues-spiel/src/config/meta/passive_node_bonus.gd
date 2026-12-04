class_name PassiveNodeBonus
extends Resource
## Was ein Knoten des Passivbaums gibt (PRD Stäbe/Runen/Passivbaum 7.2): flache Werte, Prozent-Werte
## und/oder Effekte für Fähigkeiten. Jede Fähigkeit nimmt von den Effekten nur, was zu ihren Tags
## passt. Dazu Regeln der Figur außerhalb von Fähigkeiten (PRD Berufungen und Passivbaum 5.3).

@export_group("Anzeige")
## Name des Knotens. Leer = der Name seines ersten Werts (z. B. "Angriffsschaden").
@export var display_name: String = ""
## Was der Knoten tut, für den Spieler. Pflicht, wenn er Effekte oder Regeln hat (die Werte nennt
## die Anzeige selbst). Beispiel: "+1 % Schaden mit Geschossen".
@export_multiline var description: String = ""

@export_group("Werte")
## Flache Boni (Prozentwerte als Dezimalzahl, 0,01 = 1 %). Darf leer sein.
@export var stats: StatBlock
## Prozent-Boni auf den Endwert als Dezimalzahl, über -1 (nur Schlüsselknoten). Beispiel: -0,4
## beim Leben = 40 % weniger Leben. Darf leer sein.
@export var percent_stats: StatBlock

@export_group("Effekte")
## Effekte für Fähigkeiten, wie Talente (vor den Karten eines Laufs).
@export var effects: Array[AbilityUpgradeEffect] = []

@export_group("Regeln")
## Regeln der Figur außerhalb von Fähigkeiten, je Regel eine Unterklasse von `PassiveRuleDef` mit
## eigenen Werten (z. B. für Schlüsselknoten, die das Leben oder den erlittenen Schaden ändern).
## Darf leer sein.
@export var rules: Array[PassiveRuleDef] = []

@export_group("Spielerstärke")
## Nur für die Spielerstärke (Balancing-Leiter), nicht im Kampf: geschätzter Faktor auf den Schaden
## pro Sekunde für das, was die Rechnung der Werte nicht kennt (z. B. Schaden mit Flächen). 1 =
## nichts (größer als 0). Beispiel: 1,01.
@export var power_dps_factor: float = 1.0
## Nur für die Spielerstärke: geschätzter Faktor auf die effektiven Lebenspunkte. 1 = nichts
## (größer als 0).
@export var power_ehp_factor: float = 1.0


## Die flachen Boni (nie `null`).
func get_stats() -> StatBlock:
	return stats if stats != null else StatBlock.new()


## Die Prozent-Boni (nie `null`).
func get_percent_stats() -> StatBlock:
	return percent_stats if percent_stats != null else StatBlock.new()


## Gibt dieser Bonus gar nichts?
func is_empty() -> bool:
	if not effects.is_empty() or not rules.is_empty():
		return false
	for stat_key: Stats.StatKey in Stats.StatKey.values():
		if get_stats().get_value(stat_key) != 0.0 or get_percent_stats().get_value(stat_key) != 0.0:
			return false
	return true


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if is_empty():
		problems.append("gibt nichts (weder Werte noch Effekte).")
	for problem in get_stats().validate():
		problems.append("stats: %s" % problem)
	for problem in get_percent_stats().validate():
		problems.append("percent_stats: %s" % problem)
	# Ein Prozent-Bonus von -1 oder weniger ließe den Wert auf 0 oder darunter fallen.
	for stat_key: Stats.StatKey in Stats.StatKey.values():
		if get_percent_stats().get_value(stat_key) <= -1.0:
			problems.append("percent_stats: %s muss über -1 liegen." % Stats.get_key_name(stat_key))
	if (not effects.is_empty() or not rules.is_empty()) and description.strip_edges().is_empty():
		problems.append("description darf mit Effekten oder Regeln nicht leer sein.")
	for effect in effects:
		if effect == null:
			problems.append("effects enthält einen leeren Eintrag.")
			continue
		for problem in effect.validate():
			problems.append("effects: %s" % problem)
	for rule in rules:
		if rule == null:
			problems.append("rules enthält einen leeren Eintrag.")
			continue
		for problem in rule.validate():
			problems.append("rules: %s" % problem)
	problems.append_array(ConfigChecks.find_positive_problems("power_dps_factor", power_dps_factor))
	problems.append_array(ConfigChecks.find_positive_problems("power_ehp_factor", power_ehp_factor))
	return problems
