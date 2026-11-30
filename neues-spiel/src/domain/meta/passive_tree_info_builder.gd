class_name PassiveTreeInfoBuilder
extends RefCounted
## Was der Passivbaum außer Level-Regel und Schlüsselknoten erklärt (Regel 12, PRD
## Stäbe/Runen/Passivbaum 10): die Sektoren mit dem Leitwert ihrer Wegknoten, die Fassungen und
## die Begriffe mit „i“. Seite `PASSIVE_TREE` im Regeln-Fenster und in der Enzyklopädie. Texte und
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

	var sockets := InfoSection.create(config.info_sockets_heading, category)
	for socket_line in config.info_socket_lines:
		sockets.add(InfoLine.create(socket_line))
	for socket in config.sockets:
		sockets.add(InfoLine.create(config.describe_socket(socket.id)))
	sections.append(sockets)

	var terms := InfoSection.create(config.info_terms_heading, category)
	for term in config.info_terms:
		var term_text := config.info_term_line_format.format(
			{"term": term, "explanation": config.info_terms[term]}
		)
		terms.add(InfoLine.create(term_text).with_tooltip(config.info_terms[term]))
	sections.append(terms)
	return sections
