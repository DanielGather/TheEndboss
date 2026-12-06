class_name GearAffixPoolDef
extends Resource
## Was ein Stück einer Item-Art tragen kann (PRD Item-Affixe 4.2 und 4.3): die möglichen
## Grundwerte und die möglichen Affixe, je mit Gewicht. Ein Stück bekommt einen Grundwert und zwei
## verschiedene Affixe, keiner gleich dem Grundwert.

@export_group("Item-Art")
## Für welche Item-Art der Pool gilt. Pflicht; Stäbe und Rahmen haben keinen.
@export
var equipment_slot: GridEquipmentItemDef.EquipmentSlot = GridEquipmentItemDef.EquipmentSlot.UNSET

@export_group("Grundwert")
## Die möglichen Grundwerte, immer Charakterwerte. Mindestens einer.
@export var base_values: Array[GearAffixPoolEntry] = []

@export_group("Affixe")
## Die möglichen Affixe. Mindestens zwei.
@export var affixes: Array[GearAffixPoolEntry] = []


## Prüft sich selbst (Regel 8). Ob es die Affixe gibt und die Grundwerte Charakterwerte sind, prüft
## die `GearAffixConfig`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if not GearAffixConfig.GEAR_SLOTS.has(equipment_slot):
		problems.append("equipment_slot muss eine Rüstungs- oder Schmuck-Art sein.")
	if base_values.is_empty():
		problems.append("base_values darf nicht leer sein.")
	if affixes.size() < GearAffixConfig.AFFIXES_PER_PIECE:
		problems.append(
			(
				"affixes braucht mindestens %d Einträge (hat %d)."
				% [GearAffixConfig.AFFIXES_PER_PIECE, affixes.size()]
			)
		)
	problems.append_array(_find_entry_problems("base_values", base_values))
	problems.append_array(_find_entry_problems("affixes", affixes))
	return problems


func _find_entry_problems(list_name: String, entries: Array[GearAffixPoolEntry]) -> Array[String]:
	var problems: Array[String] = []
	var seen_ids: Array[StringName] = []
	for entry_index in entries.size():
		var entry := entries[entry_index]
		if entry == null:
			problems.append("%s[%d] fehlt." % [list_name, entry_index])
			continue
		for problem in entry.validate():
			problems.append("%s[%d]: %s" % [list_name, entry_index, problem])
		if seen_ids.has(entry.affix_id):
			problems.append('%s: "%s" kommt mehrfach vor.' % [list_name, entry.affix_id])
		seen_ids.append(entry.affix_id)
	return problems
