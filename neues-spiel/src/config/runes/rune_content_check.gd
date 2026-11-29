class_name RuneContentCheck
extends RefCounted
## Prüft für `GameContent.validate()` alles zu Stäben und Runen samt ihren Verweisen (PRD
## Stäbe/Runen/Passivbaum). Eine eigene Klasse, damit `game_content.gd` nicht weiter wächst.


## Die Probleme der Stab- und Runen-Configs. Leere Liste = gültig.
static func find_problems(content: GameContent) -> Array[String]:
	return _find_staff_problems(content)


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
	if not content.get_item(content.staff_config.starter_staff_item_id) is StaffItemDef:
		problems.append(
			(
				'staff_config: starter_staff_item_id "%s" ist kein Stab.'
				% content.staff_config.starter_staff_item_id
			)
		)
	return problems
