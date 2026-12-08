extends DungeonInfoTestCase

# Neu: Die Seiten des Regeln-Fensters (Fähigkeiten, Upgrades, Werte, Gegner, Elite-Gegner): eine
# Karte je Fähigkeit, Gegner und Seltenheit, Farben und Tooltips der Begriffe.


func test_every_enemy_has_a_card_with_start_life_damage_speed_and_exp() -> void:
	var data := _build(1)

	var skeleton := _texts_of(data, "Skelett")
	assert_eq(skeleton[0], "Kommt von Anfang an")
	assert_true(skeleton.has("Leben: 10"), str(skeleton))
	assert_true(skeleton.has("Schaden: 15 pro Treffer, alle 0,8 s"), str(skeleton))
	assert_true(skeleton.has("Lauftempo: 240"), str(skeleton))
	assert_true(skeleton.has("EXP: 22"), str(skeleton))
	var archer := _texts_of(data, "Skelett-Schütze")
	assert_eq(archer[0], "Kommt ab Minute 0,5")
	assert_true(archer.has("Schaden: 8 pro Pfeil, alle 2,7 s"), str(archer))
	var cultist := _texts_of(data, "Kultist")
	assert_true(cultist.has("Schaden: 8 pro Treffer, Strahl alle 1,5 s"), str(cultist))
	assert_true(_any_contains(cultist, "Wirkung: Treffer durch den Strahl"), str(cultist))
	assert_false(_any_contains(skeleton, "Wirkung"), "ein Gegner ohne Effekt hat keinen")


func test_the_values_of_an_enemy_carry_colored_dots_and_upgrades_the_rarity_color() -> void:
	var data := _build(1)
	var texts := _game_content.dungeon.info_ui

	var skeleton := data.find_section("Skelett")
	assert_eq(skeleton.lines[1].swatch_color, texts.enemy_hp_color)
	var common := data.find_section("Normal")
	var rare := data.find_section("Selten")
	assert_true(common.has_heading_color)
	assert_ne(common.heading_color, rare.heading_color)
	assert_eq(rare.lines[0].swatch_color, rare.heading_color)
	var term_section := data.find_section("Begriffe")
	assert_true(term_section.lines[0].has_swatch)


func test_elite_strength_chance_and_affix_count_are_shown_as_rounded_values() -> void:
	var elites := _texts_in(_build(), InfoSection.Category.ELITES)

	assert_true(_any_contains(elites, "größer"), str(elites))
	assert_true(_any_contains(elites, "Stärke: 4-faches Leben, 1,5-facher Schaden"), str(elites))
	assert_true(_any_contains(elites, "ca. 4 %"), str(elites))
	assert_true(_any_contains(elites, "steigt mit der Zeit"))
	assert_true(elites.has("Affixe pro Elite: 1 bis 2"), str(elites))


func test_the_upgrades_have_a_section_per_rarity_on_their_own_page() -> void:
	var data := _build()
	var pages: Array[InfoSection.Category] = [InfoSection.Category.UPGRADES]
	var sections := data.get_sections(pages)

	assert_eq(sections[0].heading, "Normal")
	assert_gt(sections.size(), 1)
	var texts := _texts_in(data, InfoSection.Category.UPGRADES)
	assert_true(_any_contains(texts, "Alle Fähigkeiten verursachen 2 % erhöhten Schaden"))
	assert_true(_any_contains(texts, "Fällt dein Leben auf 0"))
	assert_true(_any_contains(texts, "Feuerwelle und Flammenmantel verschmelzen"))
	assert_false(_any_contains(texts, "Verschnaufpause"), "Ersatzkarten sind keine Auswahl")


func test_every_ability_has_its_own_section_with_description_and_what_improves_it() -> void:
	var data := _build()
	var pages: Array[InfoSection.Category] = [InfoSection.Category.ABILITIES]
	var sections := data.get_sections(pages)
	var texts := _texts_in(data, InfoSection.Category.ABILITIES)

	assert_eq(sections.size(), 8, "sieben Fähigkeiten und Blink")
	assert_eq(sections[0].heading, "Feuerball")
	assert_eq(sections[4].heading, "Feuersturm")
	assert_eq(sections[5].heading, "Glutbeben")
	assert_eq(sections[6].heading, "Weltenbrand")
	assert_eq(sections[7].heading, "Blink (Leertaste)")
	assert_true(texts.has("Verbessern mit:"), str(texts))
	assert_true(_any_contains(texts, "• Schaden: Glühende Macht"), str(texts))
	assert_true(_any_contains(texts, "• AOE-Radius: Weite Flammen"), str(texts))


func test_the_terms_have_a_tooltip_with_the_affected_abilities_and_what_raises_them() -> void:
	var section := _build().find_section("Begriffe")
	var aoe_line: InfoLine = null
	for line in section.lines:
		if line.text.begins_with("AOE-Radius:"):
			aoe_line = line

	assert_not_null(aoe_line, "Begriff AOE-Radius fehlt")
	assert_string_contains(aoe_line.tooltip, "Betrifft: Feuerwelle, Flammenmantel")
	assert_string_contains(aoe_line.tooltip, "Erhöht durch: Weite Flammen")
	for line in section.lines:
		assert_false(line.tooltip.is_empty(), line.text)


func test_every_page_has_a_section_and_the_tooltip_leaves_out_the_reference_pages() -> void:
	var data := _build()
	var reference_pages: Array[InfoSection.Category] = [
		InfoSection.Category.ABILITIES, InfoSection.Category.UPGRADES, InfoSection.Category.TERMS
	]

	# Die Seiten der Bosse (Angriffe, Phasen und Wut, alle Stufen) gehören nicht zu einem Dungeon,
	# Talente,
	# „Stärke und Stufen“, Passivbaum, Relikte, Wandlungen, Einschmelzen, Essenzen, Rahmen und „Gold
	# und Shop“ (am Ende der Aufzählung) schon.
	# Dazu seit dem PRD Stäbe/Runen/Passivbaum die Seite „Stäbe und Runen“ und seit dem PRD Elemente
	# und Zustände die Seite „Elemente und Zustände“, seit dem PRD Barriere/Schwarzglut/Verderben die
	# Seite „Schwarzglut und Verderben“, seit dem PRD Berufungen die Seite „Berufungen“, seit dem PRD
	# Zauber/Auslöser/Runenwörter (Etappe 12) die Seite „Zweitzauber und Auslöser“, seit Etappe 15
	# die Seite „Runenwörter“, seit dem PRD Damage-Meter (Etappe 8) die Seite „Schadensstatistik“,
	# seit dem PRD Item-Affixe (Etappe 11) die Seite „Ausrüstung und Affixe“, seit Item-Umbau Teil 2
	# (Etappe 7) die Seite „Schmiede“, seit Item-Umbau Teil 3 (Etappe 8) die Seite „Unikate“, seit
	# PRD Karten, Builds und Entwicklungen (A8) die Seiten „Zauber und Karten“ und „Wegmarken“.
	assert_eq(data.get_categories().size(), InfoSection.Category.ARTWORK + 22)
	assert_has(data.get_categories(), InfoSection.Category.SPELL_BUILDS)
	assert_has(data.get_categories(), InfoSection.Category.WAYPOINTS)
	assert_has(data.get_categories(), InfoSection.Category.UNIQUES)
	assert_has(data.get_categories(), InfoSection.Category.SMITHING)
	assert_has(data.get_categories(), InfoSection.Category.ITEM_AFFIXES)
	assert_has(data.get_categories(), InfoSection.Category.DAMAGE_METER)
	assert_has(data.get_categories(), InfoSection.Category.RUNE_WORDS)
	assert_has(data.get_categories(), InfoSection.Category.TRIGGERS)
	assert_has(data.get_categories(), InfoSection.Category.VOCATIONS)
	assert_has(data.get_categories(), InfoSection.Category.CORRUPTION)
	assert_has(data.get_categories(), InfoSection.Category.ELEMENTS)
	assert_has(data.get_categories(), InfoSection.Category.RUNES)
	assert_has(data.get_categories(), InfoSection.Category.SHOP)
	assert_has(data.get_categories(), InfoSection.Category.FRAMES)
	assert_has(data.get_categories(), InfoSection.Category.ESSENCES)
	assert_has(data.get_categories(), InfoSection.Category.RELICS)
	assert_has(data.get_categories(), InfoSection.Category.SALVAGE)
	assert_has(data.get_categories(), InfoSection.Category.TRANSFORMATIONS)
	assert_has(data.get_categories(), InfoSection.Category.TALENTS)
	assert_has(data.get_categories(), InfoSection.Category.LADDER)
	assert_has(data.get_categories(), InfoSection.Category.PASSIVE_TREE)
	for section in data.get_sections(DungeonInfoData.TOOLTIP_CATEGORIES):
		assert_false(reference_pages.has(section.category), section.heading)


func test_the_rules_window_leaves_out_what_only_the_encyclopedia_explains() -> void:
	var rules := _build().for_rules_window()

	assert_eq(rules.title, _build().title)
	assert_eq(rules.get_categories().size(), DungeonInfoData.RULES_CATEGORIES.size())
	for category in rules.get_categories():
		assert_has(DungeonInfoData.RULES_CATEGORIES, category)
	# Berufungen und Passivbaum stehen wie bisher der Baum nur in der Enzyklopädie (dort vor der
	# Freischaltung verdeckt; das Regeln-Fenster im Dungeon verdeckt nichts).
	assert_does_not_have(rules.get_categories(), InfoSection.Category.VOCATIONS)
	assert_does_not_have(rules.get_categories(), InfoSection.Category.PASSIVE_TREE)


func test_the_passive_tree_page_lists_all_eighteen_keystones() -> void:
	# Seit PRD Zauber, Auslöser, Runenwörter Etappe 7 mit Herdenführer.
	var keystones := _texts_of(_build(), _game_content.dungeon.info_ui.passive_keystones_heading)

	assert_eq(keystones.size(), 18)
	assert_true(_any_contains(keystones, "Herdenführer: "), str(keystones))
	assert_true(_any_contains(keystones, "Geisterhaut: "), str(keystones))
	assert_true(_any_contains(keystones, "Kaltes Blut: "), str(keystones))


# Wandlungen (PRD Fähigkeiten-Wandlung 8)


func test_the_transformation_page_has_the_rules_and_each_transformation() -> void:
	var data := _build(1)
	var texts := _game_content.dungeon.info_ui

	var rules := _texts_of(data, texts.transformation_rules_heading)
	assert_eq(rules.size(), texts.transformation_rules.size())
	var meteor := _texts_of(data, "Wandlungen: Meteorschauer")
	assert_true(meteor.has("Weltenbrecher"), str(meteor))
	var sections := data.get_sections(
		[InfoSection.Category.TRANSFORMATIONS] as Array[InfoSection.Category]
	)
	var transformation_color := _game_content.dungeon.upgrade_pool.get_color(
		UpgradeRarity.Rarity.TRANSFORMATION
	)
	for section in sections:
		assert_eq(section.heading_color, transformation_color, section.heading)


func test_transformations_do_not_appear_among_the_normal_upgrades() -> void:
	var data := _build(1)

	assert_false(_texts_in(data, InfoSection.Category.UPGRADES).has("Weltenbrecher"))
