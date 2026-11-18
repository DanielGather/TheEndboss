class_name PassiveClusterDef
extends Resource
## Eine Gruppe des Passivbaums (Wunsch von Daniel vom 15.11.2026): ein Pfad aus kleinen Knoten vom
## Start her, ein Ring kleiner Knoten um einen großen Knoten und optional ein Schlüsselknoten
## weiter außen. Die kleinen Knoten geben wenig auf einen Wert (z. B. +0,1 Angriffsschaden), der
## große mehrere Werte, der Schlüsselknoten ein Zusatz-Feature für den Feuerball. Die Lage steht in
## Polarkoordinaten um den Start; `PassiveTree` baut daraus Knoten und Verbindungen.

@export_group("Anzeige")
## Stabile Kennung in snake_case; die Knoten im Spielstand heißen danach. Nicht umbenennen.
@export var id: StringName = &""
## Farbe des Kerns des großen Knotens und des Schlüsselknotens.
@export var color: Color = Color(0.3, 0.55, 1.0, 1.0)

@export_group("Lage")
## Richtung vom Start aus in Grad (0 = rechts, 90 = unten).
@export var angle_deg: float = 0.0
## Abstand der Mitte des großen Knotens vom Start in Einheiten (größer als 0). Beispiel: 420.
@export var distance: float = 420.0
## Kleine Knoten auf dem Pfad vom Start zur Gruppe (mindestens 0). Beispiel: 2.
@export var path_node_count: int = 2

@export_group("Kleine Knoten")
## Kleine Knoten im Ring um den großen Knoten (mindestens 1). Beispiel: 5.
@export var ring_node_count: int = 5
## Der Wert, den die kleinen Knoten (Pfad und Ring) erhöhen.
@export var small_stat: Stats.StatKey = Stats.StatKey.ATTACK_DAMAGE
## So viel gibt ein kleiner Knoten (Prozentwerte als Dezimalzahl, 0,01 = 1 %). Beispiel: 0,1.
@export var small_value: float = 0.1

@export_group("Großer Knoten")
## Name des großen Knotens.
@export var notable_name: String = ""
## Seine flachen Boni (Prozentwerte als Dezimalzahl).
@export var notable_stats: StatBlock

@export_group("Schlüsselknoten")
## Name des Schlüsselknotens; leer = die Gruppe hat keinen.
@export var keystone_name: String = ""
## Was er tut, für den Spieler.
@export_multiline var keystone_description: String = ""
## Seine flachen Boni (dürfen leer sein).
@export var keystone_stats: StatBlock
## Seine Prozent-Boni auf den Endwert als Dezimalzahl, über -1 (dürfen leer sein). Beispiel:
## -0,4 beim Leben = 40 % weniger Leben (Glaskanone).
@export var keystone_percent_stats: StatBlock
## Seine Zusatz-Features: Effekte für den Feuerball im Dungeon, wie Talente (vor den Upgrades eines
## Laufs).
@export var keystone_effects: Array[AbilityUpgradeEffect] = []
## Nur für die Spielerstärke (Power, Balancing-Leiter), nicht im Kampf: geschätzter Faktor auf den
## Schaden pro Sekunde für Features, die die Rechnung der Werte nicht kennt (Explosion,
## Durchschlagen, Krit nach dem Blink …), wie bei den Talenten. Schaden und Abklingzeit der Effekte
## rechnet die Power selbst, die gehören nicht hierher. 1 = nichts (größer als 0). Beispiel: 1,1.
@export var keystone_power_dps_factor: float = 1.0
## Nur für die Spielerstärke: geschätzter Faktor auf die effektiven Lebenspunkte. 1 = nichts
## (größer als 0). Beispiel: 1,05.
@export var keystone_power_ehp_factor: float = 1.0


func has_keystone() -> bool:
	return not keystone_name.strip_edges().is_empty()


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var snake_case := RegEx.create_from_string("^[a-z][a-z0-9_]*$")
	if snake_case.search(String(id)) == null:
		problems.append('id muss snake_case sein (ist "%s").' % id)
	problems.append_array(ConfigChecks.find_positive_problems("distance", distance))
	if path_node_count < 0:
		problems.append("path_node_count darf nicht negativ sein (ist %d)." % path_node_count)
	if ring_node_count < 1:
		problems.append("ring_node_count muss mindestens 1 sein (ist %d)." % ring_node_count)
	if not is_finite(small_value) or small_value == 0.0:
		problems.append("small_value muss eine Zahl ungleich 0 sein (ist %s)." % small_value)
	if notable_name.strip_edges().is_empty():
		problems.append("notable_name darf nicht leer sein.")
	if notable_stats == null:
		problems.append("notable_stats fehlt.")
	else:
		for problem in notable_stats.validate():
			problems.append("notable_stats: %s" % problem)
	if has_keystone():
		if keystone_description.strip_edges().is_empty():
			problems.append("keystone_description darf nicht leer sein.")
		problems.append_array(_find_percent_problems())
		problems.append_array(
			ConfigChecks.find_positive_problems(
				"keystone_power_dps_factor", keystone_power_dps_factor
			)
		)
		problems.append_array(
			ConfigChecks.find_positive_problems(
				"keystone_power_ehp_factor", keystone_power_ehp_factor
			)
		)
		for effect in keystone_effects:
			if effect == null:
				problems.append("keystone_effects enthält einen leeren Eintrag.")
				continue
			for problem in effect.validate():
				problems.append("keystone_effects: %s" % problem)
	return problems


## Ein Prozent-Bonus von -1 oder weniger ließe den Wert auf 0 oder darunter fallen.
func _find_percent_problems() -> Array[String]:
	var problems: Array[String] = []
	if keystone_percent_stats == null:
		return problems
	for problem in keystone_percent_stats.validate():
		problems.append("keystone_percent_stats: %s" % problem)
	for stat_key: Stats.StatKey in Stats.StatKey.values():
		if keystone_percent_stats.get_value(stat_key) <= -1.0:
			problems.append(
				"keystone_percent_stats: %s muss über -1 liegen." % Stats.get_key_name(stat_key)
			)
	return problems
