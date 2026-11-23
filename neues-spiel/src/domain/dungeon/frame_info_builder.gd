class_name FrameInfoBuilder
extends RefCounted
## Die Seite „Rahmen“ im Regeln-Fenster (Regel 12, Daniel 23.11.2026): die Regeln (Umrandung,
## Fläche, Typ, volle Fläche, voll umrahmtes Raster) und alle Typen mit Würfel-Chance und Wirkung.
## Texte aus der `FrameTypeConfig` (`FrameTypeTexts`).


static func build(game_content: GameContent) -> Array[InfoSection]:
	var sections: Array[InfoSection] = []
	var config := game_content.frame_types
	if config == null:
		return sections
	var rules := InfoSection.create(config.info_heading, InfoSection.Category.FRAMES)
	for rule_line in FrameTypeTexts.build_rules(config):
		rules.add(InfoLine.create(rule_line))
	sections.append(rules)

	var types := InfoSection.create(config.info_types_heading, InfoSection.Category.FRAMES)
	types.add(InfoLine.create(config.info_types_hint))
	for entry in FrameTypeTexts.build_type_entries(config):
		types.add(InfoLine.create("%s: %s" % [entry[0], entry[1]]))
	sections.append(types)
	return sections
