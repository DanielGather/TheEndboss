extends GutTest

# Neu (PRD Stäbe/Runen/Passivbaum 10, Etappe 4): die Seite „Stäbe und Runen“ für Regeln-Fenster und
# Enzyklopädie (`RuneInfoBuilder`) und das Verdecken noch nicht gefundener Runen (`FoundItems`).

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


func _find(sections: Array[InfoSection], heading: String) -> InfoSection:
	for section in sections:
		if section.heading == heading:
			return section
	return null


func _texts(section: InfoSection) -> Array[String]:
	var texts: Array[String] = []
	for line in section.lines:
		texts.append(line.text)
	return texts


func test_every_section_belongs_to_the_runes_page() -> void:
	var sections := RuneInfoBuilder.build(_content)

	assert_gt(sections.size(), 10)
	for section in sections:
		assert_eq(section.category, InfoSection.Category.RUNES, section.heading)
		assert_false(section.lines.is_empty(), section.heading)


func test_the_rules_come_from_the_configs() -> void:
	var rules := _find(RuneInfoBuilder.build(_content), "Stäbe und Runen")

	var text := "\n".join(_texts(rules))
	assert_string_contains(text, "bis zu 4 Unterstützungs-Runen")
	assert_string_contains(text, "Runen gibt es in 3 Stufen")
	# PRD 5.6: Der Hinweis nennt beide Bosse, die sich an Fehlschüssen heilen.
	assert_string_contains(text, "Warlock und Deathknight heilen sich an jedem Geschoss")
	assert_false(text.contains("{"), "kein offener Platzhalter")


func test_the_sources_come_from_the_configs() -> void:
	var sources := _find(RuneInfoBuilder.build(_content), "Woher Runen kommen")

	var text := "\n".join(_texts(sources))
	# Seit PRD Kettenblitz/Pulsschlag 6 (Etappe 9) 21 / 70 / 35 % statt 15 / 50 / 25 %.
	assert_string_contains(text, "Silber-Truhe: 21 %")
	assert_string_contains(text, "Gold-Truhe: 70 %")
	assert_string_contains(text, "Boss-Sieg: 35 %")
	assert_string_contains(text, "Verzweigung, Ausdehnung und Blutmagie")
	assert_string_contains(text, "ab Boss-Stufe 3 auf Stufe 2")
	assert_string_contains(text, "3 gleiche Runen")
	assert_string_contains(text, "1 × Kupferbarren und gibt 10 Juwelier-EP")
	assert_false(text.contains("{"), "kein offener Platzhalter")


func test_every_staff_has_a_section_with_slots_and_trait() -> void:
	var sections := RuneInfoBuilder.build(_content)

	assert_eq(
		_texts(_find(sections, "Lehrlingsstab")),
		(
			[
				"Runenplätze: 1 Fertigkeits-Rune, 1 Unterstützungs-Runen",
				"Angriffsschaden des Stabs: 1",
				"Keine Eigenschaft.",
			]
			as Array[String]
		)
	)
	var bone_scepter := _find(sections, "Knochenzepter")
	assert_eq(bone_scepter.lines[0].text, "Runenplätze: 1 Fertigkeits-Rune, 2 Unterstützungs-Runen")
	assert_eq(bone_scepter.lines[1].text, "Angriffsschaden des Stabs: 1,5")
	assert_string_starts_with(bone_scepter.lines[2].text, "Blutpakt: ")
	for staff_name: String in [
		"Kupferstab des Lehrmeisters",
		"Eisenstab der Resonanz",
		"Eisenstab der Salve",
		"Stab des Hexers"
	]:
		assert_not_null(_find(sections, staff_name), staff_name)


func test_every_support_rune_has_a_section_with_all_levels_and_prices() -> void:
	var sections := RuneInfoBuilder.build(_content)

	for rune in _content.runes.support_runes:
		assert_not_null(_find(sections, rune.display_name), rune.display_name)
	assert_eq(
		_texts(_find(sections, "Schwere Glut")),
		(
			[
				"Jeder Treffer macht deutlich mehr Schaden. Dafür lädt die Fertigkeit länger.",
				"Unterstützungs-Rune · passt zu jeder Fertigkeit",
				"Stufe 1: +30 % Schaden · Preis: +15 % Abklingzeit",
				"Stufe 2: +45 % Schaden · Preis: +20 % Abklingzeit",
				"Stufe 3: +60 % Schaden · Preis: +25 % Abklingzeit",
			]
			as Array[String]
		)
	)


func test_the_terms_explain_themselves_in_their_tooltip() -> void:
	var terms := _find(RuneInfoBuilder.build(_content), "Begriffe")

	assert_eq(terms.lines.size(), 7, "seit dem 30.11.2026 mit „Schaden pro Treffer“")
	for line in terms.lines:
		assert_false(line.tooltip.is_empty(), line.text)
	assert_string_starts_with(terms.lines[2].text, "Runenplatz: ")


func test_the_page_is_part_of_rules_window_and_encyclopedia() -> void:
	var encyclopedia := (
		load("res://src/config/encyclopedia/encyclopedia_config.tres") as EncyclopediaConfig
	)
	var chapter_titles: Array[String] = []
	for chapter in encyclopedia.chapters:
		if chapter.categories.has(InfoSection.Category.RUNES):
			chapter_titles.append(chapter.title)

	assert_true(DungeonInfoData.RULES_CATEGORIES.has(InfoSection.Category.RUNES))
	assert_eq(chapter_titles, ["Stäbe und Runen"] as Array[String])
	assert_eq(
		_content.dungeon.info_ui.get_category_label(InfoSection.Category.RUNES), "Stäbe und Runen"
	)


func test_runes_the_player_never_had_are_hidden() -> void:
	var fresh := SaveData.create_new(_content)

	var hidden := FoundItems.get_hidden_rune_names(fresh, _content)

	# 24 Unterstützungs-Runen (seit PRD Kettenblitz/Pulsschlag 6 mit den Runen für Kette, Geschosse,
	# Flächen und den Tausch-Runen).
	assert_eq(hidden.size(), 24)
	assert_true(FoundItems.get_hidden_names(fresh, _content).has("Strudel"))
	assert_true(FoundItems.get_hidden_names(fresh, _content).has("Durchbohren"))
	assert_true(FoundItems.get_hidden_names(fresh, _content).has("Zielsuche"))
	assert_true(FoundItems.get_hidden_names(fresh, _content).has("Frostwechsel"))


func test_a_rune_in_the_storage_or_in_a_staff_counts_as_found_for_good() -> void:
	var with_rune := SaveFixture.with_materials(
		SaveData.create_new(_content), {"rune_pierce_2": 1}, _content
	)
	var recorded := FoundItems.record(with_rune, _content)
	var gone_again := recorded.with_holdings(ItemHoldings.create([], []))
	var supports: Dictionary[int, SocketedRune] = {0: SocketedRune.create(&"burst", 1)}
	var rune_sets: Dictionary[String, StaffRuneSet] = {
		"s": StaffRuneSet.create(&"fireball", supports)
	}
	var socketed := gone_again.with_meta_progression(
		gone_again.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
	)

	var hidden := FoundItems.get_hidden_rune_names(socketed, _content)

	assert_false(hidden.has("Durchbohren"), "einmal im Lager gehabt")
	assert_false(hidden.has("Glutbersten"), "steckt in einem Stab")
	assert_true(hidden.has("Feuerring"))
	assert_eq(hidden.size(), 22)
