class_name VocationInfoBuilder
extends RefCounted
## Die Seite „Berufungen“ (PRD Berufungen und Passivbaum 6, Regel 12): erst die Regeln mit den
## Zahlen des Katalogs (Boss der Freischaltung, höchstens vergebbare Punkte, Preis des Wechsels), je
## Berufung ein Abschnitt in ihrer Akzentfarbe mit ihrem Satz und allen acht Knoten, jeder als
## Stamm, Ast (mit der Kernregel an seinem Ende) oder Kernregel. Texte aus dem `VocationCatalog`.
## Reine Funktion (Regel 5).


## Die Abschnitte der Seite; leer ohne Katalog.
static func build(game_content: GameContent) -> Array[InfoSection]:
	var sections: Array[InfoSection] = []
	var catalog := _get_catalog(game_content)
	if catalog == null:
		return sections
	var category := InfoSection.Category.VOCATIONS
	var rules := InfoSection.create(catalog.info_heading, category)
	var values := {
		"boss": game_content.get_boss_names().get(catalog.unlock_boss_id, catalog.unlock_boss_id),
		"max": str(catalog.max_allocatable_points),
		"cost": str(catalog.change_cost_black_ember),
	}
	for rule_line in catalog.info_rule_lines:
		rules.add(InfoLine.create(rule_line.format(values)))
	sections.append(rules)
	for vocation in catalog.vocations:
		if vocation != null:
			sections.append(_build_vocation(vocation, catalog))
	return sections


## Die Namen der Berufungen, solange sie gesperrt sind (die Enzyklopädie verdeckt sie und schließt
## ihre Abschnitte); leer, sobald sie freigeschaltet sind.
static func get_hidden_names(game_content: GameContent, is_unlocked: bool) -> Array[String]:
	var catalog := _get_catalog(game_content)
	if is_unlocked or catalog == null:
		return [] as Array[String]
	return get_names(game_content)


## Die Namen aller Berufungen.
static func get_names(game_content: GameContent) -> Array[String]:
	var names: Array[String] = []
	var catalog := _get_catalog(game_content)
	if catalog == null:
		return names
	for vocation in catalog.vocations:
		if vocation != null:
			names.append(vocation.display_name)
	return names


static func _build_vocation(vocation: VocationDef, catalog: VocationCatalog) -> InfoSection:
	var section := InfoSection.create(vocation.display_name, InfoSection.Category.VOCATIONS)
	section.with_heading_color(vocation.accent_color)
	section.add(InfoLine.create(vocation.description))
	for node_def in vocation.nodes:
		if node_def == null:
			continue
		section.add(
			InfoLine.create(_describe_node(vocation, node_def, catalog)).with_swatch(
				vocation.accent_color
			)
		)
	return section


## Stamm (führt zu beiden Kernregeln), Ast (führt zu einer) oder Kernregel.
static func _describe_node(
	vocation: VocationDef, node_def: VocationNodeDef, catalog: VocationCatalog
) -> String:
	var values := {"name": node_def.display_name, "description": node_def.get_description()}
	if node_def.is_core:
		return catalog.info_core_format.format(values)
	var cores := _find_cores_below(vocation, node_def)
	if cores.size() != 1:
		return catalog.info_stem_format.format(values)
	values["core"] = cores[0].display_name
	return catalog.info_branch_format.format(values)


## Die Kernregeln, zu denen dieser Knoten führt (höchstens so viele Schritte wie Knoten).
static func _find_cores_below(
	vocation: VocationDef, node_def: VocationNodeDef
) -> Array[VocationNodeDef]:
	var cores: Array[VocationNodeDef] = []
	var open: Array[StringName] = [node_def.id]
	for _step in vocation.nodes.size():
		if open.is_empty():
			break
		var next: Array[StringName] = []
		for child in vocation.nodes:
			if child == null or not open.has(child.parent_id):
				continue
			if child.is_core:
				cores.append(child)
			else:
				next.append(child.id)
		open = next
	return cores


static func _get_catalog(game_content: GameContent) -> VocationCatalog:
	if game_content.meta_progression == null:
		return null
	return game_content.meta_progression.vocations
