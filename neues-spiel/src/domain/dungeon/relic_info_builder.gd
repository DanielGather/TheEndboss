class_name RelicInfoBuilder
extends RefCounted
## Die Seite „Relikte“ im Regeln-Fenster des Dungeons (Regel 12, PRD_Sockel_Praegen 7.1): die
## Grundregeln (Herkunft, Sockel, Prägen, nur im Dungeon, gleiche nur einmal) und alle Relikte des
## Katalogs mit Stufe, Sockeln und Wertebereich, gruppiert nach Art (PRD_Relikte_Katalog 10). Texte
## aus der `RelicVisualConfig`, Zahlen aus
## `SocketConfig` und `RelicImprintConfig`.


static func build(game_content: GameContent) -> Array[InfoSection]:
	var sections: Array[InfoSection] = []
	var catalog := game_content.relics
	if catalog == null or catalog.relics.is_empty():
		return sections
	var visual := catalog.visual
	var imprint := game_content.relic_imprint
	var rules := InfoSection.create(visual.info_rules_heading, InfoSection.Category.RELICS)
	var placeholders := {
		"sockets": _socket_rule(game_content),
		"cost": imprint.format_cost(imprint.get_imprint_cost(RelicDef.Tier.RARE), game_content),
		"major_cost":
		imprint.format_cost(imprint.get_imprint_cost(RelicDef.Tier.LEGENDARY), game_content),
	}
	for rule_line in visual.info_rules_lines:
		rules.add(InfoLine.create(rule_line.format(placeholders)))
	sections.append(rules)
	for category: RelicDef.Category in RelicDef.Category.values():
		var group := InfoSection.create(
			visual.info_category_format.format({"category": visual.get_category_name(category)}),
			InfoSection.Category.RELICS
		)
		for relic in catalog.relics:
			if relic.category == category:
				group.add(InfoLine.create(_describe(relic, visual)))
		if not group.lines.is_empty():
			sections.append(group)
	return sections


## „1, ab Meisterwerk 2, Rahmen keine“ aus der `SocketConfig`.
static func _socket_rule(game_content: GameContent) -> String:
	var socket_config := game_content.socket_config
	var values := {
		"normal": str(socket_config.get_for_quality(ItemQuality.Tier.NORMAL)),
		"masterwork": str(socket_config.get_for_quality(ItemQuality.Tier.MASTERWORK)),
	}
	return game_content.relic_imprint.socket_rule_format.format(values)


static func _describe(relic: RelicDef, visual: RelicVisualConfig) -> String:
	var values := {
		"name": relic.display_name,
		"tier": visual.get_tier_name(relic.tier),
		"sockets": visual.socket_cost_format.format({"count": str(relic.socket_cost())}),
		"description": relic.describe_ranges(),
	}
	return visual.info_relic_format.format(values)
