extends GutTest

# Neu (PRD Stäbe/Runen/Passivbaum 10, Etappe 6, Regel 12): Was der neue Baum Neues hat, steht im
# Regeln-Fenster auf der Seite des Passivbaums (und damit in der Enzyklopädie): die Sektoren mit
# dem Leitwert ihrer Wegknoten, die Fassungen und die Begriffe mit „i“.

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
	assert_eq(_sections.size(), 3)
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
