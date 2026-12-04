class_name RuneContentCheck
extends RefCounted
## Prüft für `GameContent.validate()` alles zu Stäben und Runen samt ihren Verweisen (PRD
## Stäbe/Runen/Passivbaum). Eine eigene Klasse, damit `game_content.gd` nicht weiter wächst.


## Die Probleme der Stab- und Runen-Configs. Leere Liste = gültig.
static func find_problems(content: GameContent) -> Array[String]:
	var problems := _find_staff_problems(content)
	problems.append_array(_find_rune_problems(content))
	if content.balancing != null:
		for figure in content.balancing.reference_characters:
			if figure != null:
				problems.append_array(_find_figure_problems(figure, content))
	return problems


## Stab und Runen einer Referenzfigur: Der Stab ist ein Stab, jede Rune gibt es auf ihrer Stufe
## (bis `RuneConfig.max_item_level`, eine überladene Rune), und es sind nicht mehr Runen als Plätze.
static func _find_figure_problems(
	figure: ReferenceCharacterDef, content: GameContent
) -> Array[String]:
	var problems: Array[String] = []
	var prefix := 'Referenzfigur "%s"' % figure.display_name
	if figure.staff_item_id.is_empty():
		if not figure.support_runes.is_empty():
			problems.append("%s: Runen ohne Stab." % prefix)
		return problems
	if content.staff_config == null or content.runes == null:
		problems.append("%s: trägt einen Stab, aber es gibt keine Stäbe und Runen." % prefix)
		return problems
	var staff := content.get_item(figure.staff_item_id) as StaffItemDef
	if staff == null:
		problems.append('%s: "%s" ist kein Stab.' % [prefix, figure.staff_item_id])
	else:
		var slot_count := StaffRules.support_slot_count_for(
			staff, figure.staff_quality as ItemQuality.Tier, content.staff_config
		)
		if figure.support_runes.size() > slot_count:
			problems.append(
				(
					"%s: %d Runen, der Stab hat %d Plätze."
					% [prefix, figure.support_runes.size(), slot_count]
				)
			)
	if (
		not String(figure.skill_rune_id).is_empty()
		and content.runes.get_skill_rune(figure.skill_rune_id) == null
	):
		problems.append('%s: Fertigkeits-Rune "%s" gibt es nicht.' % [prefix, figure.skill_rune_id])
	for rune in figure.support_runes:
		if rune == null:
			continue
		if content.runes.get_support_rune(rune.rune_id) == null:
			problems.append('%s: Rune "%s" gibt es nicht.' % [prefix, rune.rune_id])
		elif rune.level > content.runes.config.max_item_level:
			problems.append(
				'%s: Rune "%s" gibt es nicht auf Stufe %d.' % [prefix, rune.rune_id, rune.level]
			)
	return problems


## Der Katalog prüft sich selbst; die Schwarzglut ist ein Material; keine Rune heißt wie ein Item,
## Relikt oder Verbrauchsgut, und die Starter-Rune ist eine Fertigkeits-Rune.
static func _find_rune_problems(content: GameContent) -> Array[String]:
	var problems: Array[String] = []
	if content.runes == null:
		if content.staff_config != null:
			problems.append("runes fehlt (es gibt Stäbe).")
		return problems
	for catalog_problem in content.runes.validate():
		problems.append("runes: %s" % catalog_problem)
	var ember := content.runes.black_ember
	if ember != null and not content.get_item(ember.item_id) is StackableItemDef:
		problems.append('runes: black_ember.item_id "%s" ist kein Material.' % ember.item_id)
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
