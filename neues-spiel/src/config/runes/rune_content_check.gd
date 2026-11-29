class_name RuneContentCheck
extends RefCounted
## Prüft für `GameContent.validate()` alles zu Stäben und Runen samt ihren Verweisen (PRD
## Stäbe/Runen/Passivbaum). Eine eigene Klasse, damit `game_content.gd` nicht weiter wächst.


## Die Probleme der Stab- und Runen-Configs. Leere Liste = gültig.
static func find_problems(content: GameContent) -> Array[String]:
	var problems := _find_staff_problems(content)
	problems.append_array(_find_rune_problems(content))
	return problems


## Der Katalog prüft sich selbst; keine Rune heißt wie ein Item, Relikt oder Verbrauchsgut, und die
## Starter-Rune ist eine Fertigkeits-Rune.
static func _find_rune_problems(content: GameContent) -> Array[String]:
	var problems: Array[String] = []
	if content.runes == null:
		if content.staff_config != null:
			problems.append("runes fehlt (es gibt Stäbe).")
		return problems
	for catalog_problem in content.runes.validate():
		problems.append("runes: %s" % catalog_problem)
	for rune_item_id in content.runes.get_item_ids():
		var is_item := false
		for item in content.items:
			is_item = is_item or (item != null and item.id == rune_item_id)
		var is_relic := content.relics != null and content.relics.has_relic(rune_item_id)
		var is_consumable := (
			content.consumables != null and content.consumables.get_consumable(rune_item_id) != null
		)
		if is_item or is_relic or is_consumable:
			problems.append('runes: "%s" ist zugleich ein anderes Item.' % rune_item_id)
	if content.staff_config == null:
		return problems
	if content.runes.get_skill_rune(content.staff_config.starter_skill_rune_id) == null:
		problems.append(
			(
				'staff_config: starter_skill_rune_id "%s" ist keine Fertigkeits-Rune.'
				% content.staff_config.starter_skill_rune_id
			)
		)
	return problems


## Die Regeln der Stäbe, wenn es welche gibt: Die Config prüft sich selbst, und der Starter-Stab ist
## ein Stab.
static func _find_staff_problems(content: GameContent) -> Array[String]:
	var problems: Array[String] = []
	if content.staff_config == null:
		for item in content.items:
			if item is StaffItemDef:
				problems.append("staff_config fehlt (es gibt Stäbe).")
				break
		return problems
	for config_problem in content.staff_config.validate():
		problems.append("staff_config: %s" % config_problem)
	var starter_staff_id := content.staff_config.starter_staff_item_id
	if not starter_staff_id.is_empty() and not content.get_item(starter_staff_id) is StaffItemDef:
		problems.append(
			(
				'staff_config: starter_staff_item_id "%s" ist kein Stab.'
				% content.staff_config.starter_staff_item_id
			)
		)
	return problems
