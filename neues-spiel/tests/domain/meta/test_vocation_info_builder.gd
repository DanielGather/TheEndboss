extends GutTest

# Neu (PRD Berufungen und Passivbaum 6, Etappe 9, Regel 12): die Seite „Berufungen“ (gebaut mit
# den Seiten des Regeln-Fensters, gezeigt in der Enzyklopädie). Erst die Regeln mit den Zahlen des
# Katalogs (frei mit dem Deathknight, höchstens 6 Punkte, Wechsel 3 Schwarzglut), dann je Berufung
# ein Abschnitt in ihrer Akzentfarbe mit allen acht Knoten: Pyromant Zündfunke → Heiße Hand
# (Stamm), dann Trockenes Holz → Glutnest → Scheiterhaufen und Brandbeschleuniger → Funkenflug →
# Feuertod. Dazu die vier Begriffe mit „i“.

var _content: GameContent
var _sections: Array[InfoSection]


func before_all() -> void:
	_content = SaveFixture.load_content()
	_sections = VocationInfoBuilder.build(_content)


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


func test_the_page_has_the_rules_and_one_section_per_vocation() -> void:
	var headings: Array[String] = []
	for section in _sections:
		assert_eq(section.category, InfoSection.Category.VOCATIONS, section.heading)
		headings.append(section.heading)

	# Seit PRD Zauber2 Etappe 6 sechs Berufungen.
	assert_eq(
		headings,
		(
			[
				"Regeln der Berufung",
				"Pyromant",
				"Sturmrufer",
				"Blutmagier",
				"Frostweber",
				"Runenmeister",
				"Seelenrufer",
			]
			as Array[String]
		)
	)
	var labels := _content.dungeon.info_ui
	assert_eq(labels.get_category_label(InfoSection.Category.VOCATIONS), "Berufungen")


func test_the_rules_carry_boss_points_and_price_of_the_catalog() -> void:
	var rules := " ".join(_texts(_find("Regeln der Berufung")))

	assert_string_contains(rules, "ersten Sieg über den Boss Deathknight")
	assert_string_contains(rules, "Vergeben lassen sich höchstens 6.")
	assert_string_contains(rules, "ein Wechsel kostet 3 Schwarzglut")
	assert_string_contains(rules, "Nur eine der beiden Kernregeln")


func test_changed_numbers_change_the_rules() -> void:
	var content := SaveFixture.load_content()
	var catalog := content.meta_progression.vocations.duplicate() as VocationCatalog
	catalog.max_allocatable_points = 8
	catalog.change_cost_black_ember = 5
	content.meta_progression = content.meta_progression.duplicate() as MetaProgressionConfig
	content.meta_progression.vocations = catalog

	var rules := " ".join(_texts(VocationInfoBuilder.build(content)[0]))

	assert_string_contains(rules, "höchstens 8.")
	assert_string_contains(rules, "kostet 5 Schwarzglut")


func test_each_vocation_lists_its_eight_nodes_as_stem_branch_or_core_rule() -> void:
	var pyromant := _find("Pyromant")
	var texts := _texts(pyromant)

	assert_eq(texts.size(), 9, "Satz und acht Knoten")
	assert_eq(texts[0], _content.meta_progression.vocations.find_vocation(&"pyromant").description)
	assert_eq(texts[1], "Stamm · Zündfunke: +10 % Zustandsstärke")
	assert_eq(texts[2], "Stamm · Heiße Hand: +8 % Feuerschaden")
	assert_eq(texts[3], "Ast zu Scheiterhaufen · Trockenes Holz: Brand hält 1 s länger")
	assert_eq(
		texts[6], "Ast zu Feuertod · Brandbeschleuniger: +10 % Schaden gegen brennende Gegner"
	)
	assert_string_starts_with(texts[5], "Kernregel · Scheiterhaufen: Brand stapelt ohne Obergrenze")
	assert_string_starts_with(texts[8], "Kernregel · Feuertod: Brennende Gegner explodieren")


func test_every_vocation_has_two_core_rules_and_its_accent_color() -> void:
	for vocation in _content.meta_progression.vocations.vocations:
		var section := _find(vocation.display_name)
		var core_count := 0
		for line_index in range(1, section.lines.size()):
			var line := section.lines[line_index]
			core_count += 1 if line.text.begins_with("Kernregel · ") else 0
			assert_eq(line.swatch_color, vocation.accent_color, line.text)
		assert_eq(core_count, 2, vocation.display_name)
		assert_true(section.has_heading_color)
		assert_eq(section.heading_color, vocation.accent_color)


func test_the_names_are_hidden_only_while_the_vocations_are_locked() -> void:
	assert_eq(
		VocationInfoBuilder.get_hidden_names(_content, false),
		(
			["Pyromant", "Sturmrufer", "Blutmagier", "Frostweber", "Runenmeister", "Seelenrufer"]
			as Array[String]
		)
	)
	assert_eq(VocationInfoBuilder.get_hidden_names(_content, true), [] as Array[String])


func test_the_catalog_rejects_info_templates_without_their_placeholders() -> void:
	var catalog := _content.meta_progression.vocations.duplicate() as VocationCatalog
	catalog.info_branch_format = "{name}: {description}"
	catalog.info_heading = " "

	var problems := catalog.validate()

	assert_has(problems, 'info_branch_format braucht den Platzhalter "{core}".')
	assert_has(problems, "info_heading fehlt.")


func test_the_four_new_terms_have_an_i_with_what_they_affect() -> void:
	var list_ui := (
		load("res://src/config/dungeon/ability_list_ui_config.tres") as AbilityListUiConfig
	)
	var found: Array[String] = []
	for term in list_ui.terms:
		if term.term in ["Berufung", "Kernregel", "Meisterschaft", "Sektor-Schwelle"]:
			found.append(term.term)
			assert_false(term.explanation.is_empty(), term.term)
			assert_false(term.affected_abilities.is_empty(), term.term)
			assert_false(term.boosted_by.is_empty(), term.term)
			for vocation_name in VocationInfoBuilder.get_names(_content):
				assert_false(term.explanation.contains(vocation_name), "kein Name vor dem Sieg")

	assert_eq(found, ["Berufung", "Kernregel", "Meisterschaft", "Sektor-Schwelle"] as Array[String])
