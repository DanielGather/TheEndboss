extends GutTest

# Neu (PRD Stäbe/Runen/Passivbaum 10, Etappe 6, Regel 12): Was der neue Baum Neues hat, steht im
# Regeln-Fenster auf der Seite des Passivbaums (und damit in der Enzyklopädie): die Sektoren mit
# dem Leitwert ihrer Wegknoten, die Fassungen und die Begriffe mit „i“.
# Erweitert (PRD Berufungen und Passivbaum 6, Etappe 9): die Sektor-Schwellen (Zerstörung +3/6/10 %
# Angriffsschaden, Beständigkeit +5/10/15 % Leben, Gewandtheit +2/4/6 Abklingzeitverringerung ab
# 10/20/30 Punkten) und je Thema die drei Meisterschaften mit den großen Knoten, die es öffnen.

var _content: GameContent
var _sections: Array[InfoSection]


func before_all() -> void:
	_content = SaveFixture.load_content()
	_sections = PassiveTreeInfoBuilder.build(_content.passive_tree, "{value} {stat}")


func _find(heading: String) -> InfoSection:
	for section in _sections:
		if section.heading == heading:
			return section
	return null


func _texts(section: InfoSection) -> Array[String]:
	var texts: Array[String] = []
	for line in section.lines:
		texts.append(line.text)
	return texts


func test_every_section_belongs_to_the_page_of_the_passive_tree() -> void:
	# Sektoren, Sektor-Schwellen, Fassungen, Regeln der Meisterschaften, acht Themen, Begriffe.
	assert_eq(_sections.size(), 13)
	for section in _sections:
		assert_eq(section.category, InfoSection.Category.PASSIVE_TREE, section.heading)
		assert_false(section.lines.is_empty(), section.heading)


func test_the_sectors_name_the_bonus_of_their_way_nodes() -> void:
	assert_eq(
		_texts(_find("Sektoren und Wegknoten")),
		(
			[
				"Zwischen den Clustern liegen Wegknoten. Jeder gibt den Leitwert seines Sektors.",
				"Zerstörung: Wegknoten geben +0,01 Angriffsschaden",
				"Gewandtheit: Wegknoten geben +0,33 Bewegungstempo",
				"Beständigkeit: Wegknoten geben +0,25 Leben",
			]
			as Array[String]
		)
	)


func test_the_sockets_explain_themselves_and_list_where_they_are() -> void:
	var texts := _texts(_find("Fassungen"))

	assert_string_contains(" ".join(texts), "1×1-Relikt")
	assert_has(texts, "Fassung: Wucht – Zielwasser")
	assert_has(texts, "Fassung: Fokus – Sammler")
	assert_eq(
		texts.size(),
		_content.passive_tree.info_socket_lines.size() + _content.passive_tree.sockets.size()
	)


func test_the_terms_have_their_explanation_as_a_tooltip() -> void:
	var terms := _find("Begriffe des Baums")

	var names: Array[String] = []
	for line in terms.lines:
		assert_false(line.tooltip.is_empty(), line.text)
		names.append(line.text.get_slice(":", 0))
	assert_has(names, "Schlüsselknoten")
	assert_has(names, "Fassung")


func test_the_zone_thresholds_name_every_step_of_the_three_main_sectors() -> void:
	var section := _find("Sektor-Schwellen")
	var texts := _texts(section)

	assert_eq(texts.size(), _content.passive_tree.info_threshold_lines.size() + 3)
	var zone_lines := texts.slice(_content.passive_tree.info_threshold_lines.size())
	assert_string_starts_with(zone_lines[0], "Zerstörung: ab 10 Punkten +3")
	assert_string_contains(zone_lines[0], "ab 30 Punkten +10")
	assert_string_starts_with(zone_lines[1], "Gewandtheit: ab 10 Punkten +2")
	assert_string_starts_with(zone_lines[2], "Beständigkeit: ab 10 Punkten +5")
	assert_string_contains(zone_lines[2], "ab 20 Punkten +10")
	assert_string_contains(" ".join(texts), "Mischzone zählt für beide Seiten halb")
	assert_true(section.lines[-1].has_swatch)


func test_every_theme_lists_its_notables_and_three_specializations() -> void:
	var config := _content.passive_tree
	assert_not_null(_find("Meisterschaften"))
	for theme in config.specialization_themes:
		var section := _find("Meisterschaft: %s" % theme.display_name)
		assert_not_null(section, theme.display_name)
		assert_eq(section.heading_color, theme.accent_color)
		var texts := _texts(section)
		assert_eq(texts.size(), 4, theme.display_name)
		assert_string_starts_with(texts[0], "Geöffnet von: ")
		for cluster in config.clusters:
			if cluster.specialization_theme == theme.id:
				assert_string_contains(texts[0], cluster.notable_name)
		for option_index in theme.options.size():
			var option := theme.options[option_index]
			assert_string_starts_with(
				texts[option_index + 1], "%s: %s" % [option.display_name, option.get_description()]
			)
			assert_eq(texts[option_index + 1].ends_with(" Nur im Dungeon."), option.dungeon_only)


func test_the_attack_theme_names_wuchtwurf_and_the_life_theme_marks_second_wind() -> void:
	var attack := _texts(_find("Meisterschaft: Angriff"))
	var life := _texts(_find("Meisterschaft: Leben"))

	assert_has(attack, "Wuchtwurf: Jeder fünfte Wurf deines Start-Zaubers macht 50 % mehr Schaden.")
	assert_string_contains(attack[0], "Glutkern")
	assert_has(
		life, "Zweiter Atem: Jedes Level-up im Lauf heilt 20 % deines Lebens. Nur im Dungeon."
	)


func test_the_seventeen_keystones_and_the_large_socket_are_on_the_page() -> void:
	var sockets := " ".join(_texts(_find("Fassungen")))

	assert_eq(_content.passive_tree.keystones.size(), 17)
	assert_string_contains(sockets, "Große Fassung: ")
	assert_string_contains(sockets, "1×2-Relikt")
