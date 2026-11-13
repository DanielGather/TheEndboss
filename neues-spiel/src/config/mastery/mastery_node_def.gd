class_name MasteryNodeDef
extends Resource
## Eine wählbare Option eines Rangs im Talentbaum (PRD Feuerball-Talentbaum 4.2). Die Wirkung nutzt
## die vorhandenen Level-up-Effekte (`AbilityUpgradeEffect`), kein zweites Effektsystem; sie gilt
## für die Fähigkeit des Baums, vor den Upgrades des Laufs.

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

@export_group("Wirkung")
## Was die Option bewirkt, sobald sie gewählt ist (mindestens ein Effekt). Beispiel:
## `DamageBonusEffect` mit 10 %.
@export var effects: Array[AbilityUpgradeEffect] = []


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if id.is_empty():
		problems.append("id fehlt.")
	if display_name.is_empty():
		problems.append("display_name fehlt.")
	if description.is_empty():
		problems.append("description fehlt.")
	if icon.is_empty():
		problems.append("icon fehlt.")
	if effects.is_empty():
		problems.append("effects fehlt (mindestens ein Effekt).")
	for effect_index in effects.size():
		var effect := effects[effect_index]
		if effect == null:
			problems.append("effects[%d] fehlt." % effect_index)
			continue
		for effect_problem in effect.validate():
			problems.append("effects[%d]: %s" % [effect_index, effect_problem])
	return problems
