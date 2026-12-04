class_name PassiveTreeInfoBuilder
extends RefCounted
## Was der Passivbaum außer Level-Regel und Schlüsselknoten erklärt (Regel 12, PRD
## Stäbe/Runen/Passivbaum 10): die Sektoren mit dem Leitwert ihrer Wegknoten, die Sektor-Schwellen,
## die Fassungen, die Meisterschaften je Thema (PRD Berufungen und Passivbaum 6) und die Begriffe
## mit „i“. Seite `PASSIVE_TREE` im Regeln-Fenster und in der Enzyklopädie. Texte und
## Zahlen aus der `PassiveTreeConfig`.


## `bonus_line_format` mit den Platzhaltern `{value}` und `{stat}` (wie im Infokasten des Baums).
static func build(config: PassiveTreeConfig, bonus_line_format: String) -> Array[InfoSection]:
	var sections: Array[InfoSection] = []
	if config == null:
		return sections
	var category := InfoSection.Category.PASSIVE_TREE
	var zones := InfoSection.create(config.info_zones_heading, category)
	zones.add(InfoLine.create(config.info_zones_intro_text))
	for zone_def in config.zones:
		if zone_def == null or zone_def.way_bonus == null:
			continue
		var bonus_lines := PassiveBonusText.build_lines(
			zone_def.way_bonus.get_stats(),
			zone_def.way_bonus.get_percent_stats(),
			bonus_line_format
		)
		var zone_text := config.info_zone_line_format.format(
			{"zone": zone_def.display_name, "bonus": ", ".join(bonus_lines).replace(".", ",")}
		)
		zones.add(InfoLine.create(zone_text).with_swatch(zone_def.color))
	sections.append(zones)
	sections.append(_build_thresholds(config, bonus_line_format))

	var sockets := InfoSection.create(config.info_sockets_heading, category)
	for socket_line in config.info_socket_lines:
		sockets.add(InfoLine.create(socket_line))
	for socket in config.sockets:
		sockets.add(InfoLine.create(config.describe_socket(socket.id)))
	sections.append(sockets)
	sections.append_array(_build_specializations(config))

	var terms := InfoSection.create(config.info_terms_heading, category)
	for term in config.info_terms:
		var term_text := config.info_term_line_format.format(
			{"term": term, "explanation": config.info_terms[term]}
		)
		terms.add(InfoLine.create(term_text).with_tooltip(config.info_terms[term]))
	sections.append(terms)
	return sections


## Je Hauptsektor eine Zeile mit allen Schwellen in aufsteigender Reihenfolge.
static func _build_thresholds(config: PassiveTreeConfig, bonus_line_format: String) -> InfoSection:
	var section := InfoSection.create(
		config.info_thresholds_heading, InfoSection.Category.PASSIVE_TREE
	)
	for threshold_line in config.info_threshold_lines:
		section.add(InfoLine.create(threshold_line))
	for zone_def in config.zones:
		if zone_def == null or not PassiveZoneThresholdDef.is_main_zone(zone_def.zone):
			continue
		var thresholds: Array[PassiveZoneThresholdDef] = []
		for threshold in config.zone_thresholds:
			if threshold != null and threshold.zone == zone_def.zone and threshold.bonus != null:
				thresholds.append(threshold)
		if thresholds.is_empty():
			continue
		thresholds.sort_custom(
			func(first: PassiveZoneThresholdDef, second: PassiveZoneThresholdDef) -> bool:
				return first.min_points < second.min_points
		)
		var steps := PackedStringArray()
		for threshold in thresholds:
			var bonus_lines := PassiveBonusText.build_lines(
				threshold.bonus.get_stats(), threshold.bonus.get_percent_stats(), bonus_line_format
			)
			steps.append(
				config.info_threshold_step_format.format(
					{"min": str(threshold.min_points), "bonus": ", ".join(bonus_lines)}
				)
			)
		var zone_text := config.info_threshold_zone_format.format(
			{"zone": zone_def.display_name, "steps": config.info_threshold_separator.join(steps)}
		)
		section.add(InfoLine.create(zone_text.replace(".", ",")).with_swatch(zone_def.color))
	return section


## Die Regeln der Meisterschaften, dann je Thema ein Abschnitt in seiner Akzentfarbe: welche großen
## Knoten es öffnen und seine drei Meisterschaften.
static func _build_specializations(config: PassiveTreeConfig) -> Array[InfoSection]:
	var category := InfoSection.Category.PASSIVE_TREE
	var rules := InfoSection.create(config.info_specializations_heading, category)
	for rule_line in config.info_specialization_lines:
		rules.add(InfoLine.create(rule_line))
	var sections: Array[InfoSection] = [rules]
	for theme in config.specialization_themes:
		if theme == null:
			continue
		var section := InfoSection.create(
			config.info_specialization_theme_format.format({"theme": theme.display_name}), category
		)
		section.with_heading_color(theme.accent_color)
		var notables := PackedStringArray()
		for cluster in config.clusters:
			if cluster != null and cluster.specialization_theme == theme.id:
				notables.append(cluster.notable_name)
		section.add(
			InfoLine.create(
				config.info_specialization_notables_format.format({"notables": ", ".join(notables)})
			)
		)
		for option in theme.options:
			if option == null:
				continue
			var option_text := (
				config
				. info_specialization_option_format
				. format(
					{
						"name": option.display_name,
						"description": option.get_description(),
						"dungeon_only":
						config.info_dungeon_only_suffix if option.dungeon_only else "",
					}
				)
			)
			section.add(InfoLine.create(option_text).with_swatch(theme.accent_color))
		sections.append(section)
	return sections
