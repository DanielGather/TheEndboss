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
	# Seit PRD Kettenblitz/Pulsschlag 6 (Etappe 9) 21 / 70 / 35 % statt 15 / 50 / 25 %, seit dem
	# Shop-Umbau (07.12.) 23 / 78 / 39 %.
	assert_string_contains(text, "Silber-Truhe: 23 %")
	assert_string_contains(text, "Gold-Truhe: 78 %")
	assert_string_contains(text, "Boss-Sieg: 39 %")
	# Seit PRD Zauber, Auslöser, Runenwörter Etappe 8 aus den Waren der ShopConfig gebaut.
	assert_string_contains(text, "Durchbohren, Schnelle Geschosse, Schwere Glut.")
	assert_string_contains(text, "ab Boss-Stufe 3 auf Stufe 2")
	assert_string_contains(text, "3 gleiche Runen")
	assert_string_contains(text, "Das kostet 1 × Kupferbarren.")
	# PRD Zauber, Auslöser, Runenwörter 4.7 (Etappe 3): eine Fertigkeits-Rune aus einem Dungeon.
	assert_string_contains(
		text, "Glutgeister: sicher beim ersten Abschluss von Friedhof auf Stufe 5."
	)
	assert_false(text.contains("{"), "kein offener Platzhalter")


func test_every_staff_has_a_section_with_slots_and_trait() -> void:
	var sections := RuneInfoBuilder.build(_content)

	assert_eq(
		_texts(_find(sections, "Lehrlingsstab")),
		(
			[
				"Runenplätze: 1 Fertigkeits-Rune, 1 Unterstützungs-Rune",
				"Angriffsschaden des Stabs: 100 %",
				"Keine Eigenschaft.",
			]
			as Array[String]
		)
	)
	var bone_scepter := _find(sections, "Knochenzepter")
	assert_eq(bone_scepter.lines[0].text, "Runenplätze: 1 Fertigkeits-Rune, 2 Unterstützungs-Runen")
	assert_eq(bone_scepter.lines[1].text, "Angriffsschaden des Stabs: 150 %")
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
				(
					"Stufe 4 (über Verderben und Zuschläge): +75 % Schaden · Preis: +30 % "
					+ "Abklingzeit"
				),
				(
					"Stufe 5 (über Verderben und Zuschläge): +90 % Schaden · Preis: +35 % "
					+ "Abklingzeit"
				),
				(
					"Stufe 6 (über Verderben und Zuschläge): +105 % Schaden · Preis: +40 % "
					+ "Abklingzeit"
				),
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
	# Flächen und den Tausch-Runen) und seit Etappe 10 die zwei Fertigkeits-Runen aus Boss-Siegen,
	# seit PRD Zauber, Auslöser, Runenwörter 4.1 drei (Frostlanze).
	# Seit Etappe 2 der Glutstrahl und die Kanal-Runen Bündelung und Streulicht, seit Etappe 3 die
	# Glutgeister (aus dem Friedhof) und die Begleiter-Runen Rudel und Opferglut.
	# Seit Etappe 4 Kettenzündung, Sog und Zeitzünder (die Runenmine hat keine Quelle, sie liegt beim
	# Händler offen).
	# Seit Etappe 11 Widerhall, Todesfunke, Überladung und die fünf Auslöser-Runen.
	# Seit dem Shop-Umbau (07.12.) auch die Runenmine (aus dem Friedhof, Stufe 8).
	assert_eq(hidden.size(), 45)
	assert_true(hidden.has("Glutgeister"))
	assert_true(hidden.has("Kettenblitz"))
	assert_true(hidden.has("Frostlanze"))
	assert_true(hidden.has("Pulsschlag"))
	assert_false(hidden.has("Feuerball"), "liegt jedem Spielstand bei")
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
	assert_eq(hidden.size(), 43)


# PRD Kettenblitz/Pulsschlag 8, Etappe 10: Eine Fertigkeits-Rune zählt als gefunden, sobald sie
# einmal im Besitz lag oder in einem Stab steckt; sonst ist sie in der Enzyklopädie verdeckt.
func test_a_skill_rune_once_owned_or_socketed_is_no_longer_hidden() -> void:
	var with_rune := SaveFixture.with_materials(
		SaveData.create_new(_content), {RuneItemDef.skill_item_id(&"chain_lightning"): 1}, _content
	)
	var recorded := FoundItems.record(with_rune, _content)
	var gone_again := recorded.with_holdings(ItemHoldings.create([], []))
	var no_supports: Dictionary[int, SocketedRune] = {}
	var rune_sets: Dictionary[String, StaffRuneSet] = {
		"s": StaffRuneSet.create(&"pulse", no_supports)
	}
	var socketed := gone_again.with_meta_progression(
		gone_again.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
	)

	var hidden := FoundItems.get_hidden_rune_names(socketed, _content)

	assert_false(hidden.has("Kettenblitz"), "einmal im Lager gehabt")
	assert_false(hidden.has("Pulsschlag"), "steckt in einem Stab")


# PRD Kettenblitz/Pulsschlag 8, Etappe 10: Jede Fertigkeits-Rune hat einen eigenen Abschnitt unter
# ihrem Namen (die Enzyklopädie kann ihn verdecken) mit Verhalten im Dungeon und im Boss-Kampf,
# Tags und passenden Runen. Zahlen aus den Configs: Kettenblitz 3 Sprünge im Umkreis 200, 75 % je
# Sprung, 30 % je erneutem Einschlag, Abklingzeit 900 ms; Pulsschlag Radius 150, Rand 50 %.
func test_every_skill_rune_has_its_own_section_with_numbers_from_the_configs() -> void:
	var sections := RuneInfoBuilder.build(_content)

	# Seit Etappe 4 passen Sog und Zeitzünder zum Feuerball; die Runenmine nimmt die Flächen-Runen,
	# Kettenzündung und die Runen für alle; seit Etappe 11 Widerhall, Todesfunke und Überladung.
	var expected_fitting := {"Feuerball": 20, "Kettenblitz": 14, "Pulsschlag": 17, "Runenmine": 18}
	for skill_name: String in expected_fitting:
		var section := _find(sections, skill_name)
		assert_not_null(section, skill_name)
		var text := "\n".join(_texts(section))
		assert_string_contains(text, "Im Dungeon: ")
		assert_string_contains(text, "Im Boss-Kampf: ")
		assert_string_contains(text, "Tags: ")
		assert_string_contains(
			text, "Passende Unterstützungs-Runen (%d): " % expected_fitting[skill_name]
		)
		assert_false(text.contains("{"), "kein offener Platzhalter: " + skill_name)
	var mine := "\n".join(_texts(_find(sections, "Runenmine")))
	assert_string_contains(mine, "Alle 1,6 s legst du eine Mine")
	assert_string_contains(mine, "höchstens 6 zugleich")
	assert_string_contains(mine, "250 % deines Angriffsschadens an jedem Gegner im Umkreis 110")
	assert_string_contains(mine, "höchstens 350 weit")
	assert_string_contains(mine, "von selbst nach 4 s")
	var chain := "\n".join(_texts(_find(sections, "Kettenblitz")))
	assert_string_contains(chain, "springt zu 3 weiteren Gegnern im Umkreis von 200")
	assert_string_contains(chain, "jeder Sprung macht 75 % des vorigen")
	assert_string_contains(chain, "mit 30 % des ersten Treffers")
	assert_string_contains(chain, "Abklingzeit 0,9 s")
	assert_string_contains(chain, "heilt Warlock und Deathknight deshalb nie")
	assert_string_contains(chain, "Tags: Blitz, Kette")
	assert_string_contains(chain, "Verzweigung")
	assert_false(chain.contains("Durchbohren"), "braucht Projektil")
	var pulse := "\n".join(_texts(_find(sections, "Pulsschlag")))
	assert_string_contains(pulse, "Radius 150")
	assert_string_contains(pulse, "bis auf 50 % davon")
	assert_string_contains(pulse, "Lebensquell")


# PRD Kettenblitz/Pulsschlag 4.4 und 8, Etappe 10: Die Tabelle „Was wirkt mit welchem Zauber“ steht
# als eigener Abschnitt auf der Seite der Runen.
func test_what_works_with_which_spell_is_its_own_section() -> void:
	var fit := _find(RuneInfoBuilder.build(_content), "Was wirkt mit welchem Zauber")

	assert_not_null(fit)
	var text := "\n".join(_texts(fit))
	assert_string_contains(text, "Brennglas")
	assert_string_contains(text, "Scharfschütze")
	assert_string_contains(text, "Zwillingsfeuer, Glutkern und Spiegelbild")
	assert_string_contains(text, "Zwillingsdocht und Spiegelscherbe")
