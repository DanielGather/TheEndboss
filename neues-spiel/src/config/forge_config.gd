class_name ForgeConfig
extends Resource
## Die Regeln der Schmiede-Station (PRD Inventar 5.3), die nicht in den Schmiede-Rezepten stehen:
## die Qualitätschancen je Zusatz. Rezepte (Barren, Level, XP) stehen in den Rezept-Configs.

@export_group("Qualität")
## Ein Eintrag je Zusatz und einer ohne `item_id` für "kein Zusatz".
@export var additives: Array[ForgeAdditiveDef] = []


## Der Eintrag für diesen Zusatz (leere ID = kein Zusatz), oder null.
func get_additive(additive_item_id: String) -> ForgeAdditiveDef:
	for additive in additives:
		if additive.item_id == additive_item_id:
			return additive
	return null


## Die Zusätze (Item-IDs), ohne den Eintrag "kein Zusatz".
func get_additive_item_ids() -> Array[String]:
	var item_ids: Array[String] = []
	for additive in additives:
		if not additive.item_id.is_empty():
			item_ids.append(additive.item_id)
	return item_ids


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Ob die Items existieren, prüft `GameContent`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var seen_ids: Array[String] = []
	for additive in additives:
		for additive_problem in additive.validate():
			problems.append('Zusatz "%s": %s' % [additive.item_id, additive_problem])
		if seen_ids.has(additive.item_id):
			problems.append('Zusatz "%s" kommt doppelt vor.' % additive.item_id)
		seen_ids.append(additive.item_id)
	if not seen_ids.has(""):
		problems.append("Es fehlt der Eintrag ohne item_id (kein Zusatz).")
	return problems
