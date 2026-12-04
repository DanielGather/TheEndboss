class_name MasteryNodeDef
extends Resource
## Eine wählbare Option eines Rangs im Talentbaum (PRD Feuerball-Talentbaum 4.2). Die Wirkung nutzt
## die vorhandenen Level-up-Effekte (`AbilityUpgradeEffect`), kein zweites Effektsystem; sie gilt
## für die Fähigkeit des Baums, vor den Upgrades des Laufs.

## Die Form des Knotens: rund = ein Wert wird besser, eckig = die Fähigkeit verhält sich neu.
enum Shape { ROUND, SQUARE }

@export_group("Anzeige")
## Eindeutige ID im ganzen Baum, im Spielstand nur über den Index der Option gespeichert. Beispiel:
## &"fireball_glutkraft".
@export var id: StringName = &""
## Name im Talente-Screen. Beispiel: "Glutkraft".
@export var display_name: String = ""
## Beschreibung im Tooltip des Knotens. Beispiel: "+10 % Schaden des Feuerballs."
@export_multiline var description: String = ""
## Symbol im Knoten (ein Emoji oder Zeichen, wie bei den Fähigkeiten). Beispiel: "🔥".
@export var icon: String = ""
## Bild im Knoten des Talentbaums; leer = das Zeichen aus `icon`.
@export var icon_texture: Texture2D
## Form des Knotens im Talentbaum (siehe `Shape`).
@export var shape: Shape = Shape.ROUND

@export_group("Voraussetzung")
## Nur wählbar, wenn einer dieser Knoten gewählt ist (alle aus dem Rang davor); leer = keine
## Voraussetzung. Zugleich die Pfeile im Talentbaum. Beispiel: [&"fireball_glutkraft"].
@export var required_node_ids: Array[StringName] = []

@export_group("Wirkung")
## Was die Option bewirkt, sobald sie gewählt ist (mindestens ein Effekt). Beispiel:
## `DamageBonusEffect` mit 10 %.
@export var effects: Array[AbilityUpgradeEffect] = []

@export_group("Spielerstärke (Balancing)")
## Nur für die Spielerstärke (Power, PRD Balancing-Leiter 5.1), nicht im Kampf: geschätzter Faktor
## auf den Schaden pro Sekunde für Sonderwirkungen, die die Rechnung der Werte nicht kennt (Brand,
## Splitter, Pfützen, Durchschlagen …). Schaden, Tempo und Abklingzeit der Effekte rechnet die Power
## selbst, die gehören nicht hierher. 1 = nichts (größer als 0). Beispiel: 1,15 = geschätzt 15 %
## mehr Schaden.
@export var power_dps_factor: float = 1.0
## Nur für die Spielerstärke: geschätzter Faktor auf die effektiven Lebenspunkte (z. B. Rückstoß
## hält Gegner fern). 1 = nichts (größer als 0). Beispiel: 1,1.
@export var power_ehp_factor: float = 1.0


## Das Element, das die Fähigkeit für diesen Knoten haben muss (der erste Effekt, der eins
## verlangt); `NONE` = wirkt bei jedem.
func get_required_element() -> Element.Kind:
	for effect in effects:
		if effect != null and effect.get_required_element() != Element.Kind.NONE:
			return effect.get_required_element()
	return Element.Kind.NONE


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("power_dps_factor", power_dps_factor))
	problems.append_array(ConfigChecks.find_positive_problems("power_ehp_factor", power_ehp_factor))
	if id.is_empty():
		problems.append("id fehlt.")
	if display_name.is_empty():
		problems.append("display_name fehlt.")
	if description.is_empty():
		problems.append("description fehlt.")
	if icon.is_empty():
		problems.append("icon fehlt.")
	for effect_index in effects.size():
		var effect := effects[effect_index]
		if effect == null:
			problems.append("effects[%d] fehlt." % effect_index)
			continue
		for effect_problem in effect.validate():
			problems.append("effects[%d]: %s" % [effect_index, effect_problem])
	return problems
