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
	var entries := FrameTypeTexts.build_type_entries(config)
	for index in entries.size():
		var type_line := InfoLine.create("%s: %s" % [entries[index][0], entries[index][1]])
		types.add(type_line.with_swatch(config.types[index].accent_color))
	sections.append(types)
	return sections
