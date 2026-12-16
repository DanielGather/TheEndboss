extends GutTest

# Item-Umbau Teil 3, Etappe 8 (PRD Boss-Ressourcen und Unikate 7, Regel 12): die Seite „Unikate“ im
# Regeln-Fenster und in der Enzyklopädie. Erwartete Werte aus den Configs nachgerechnet:
# - `unique_ember_bearer.tres`: Schultern, Warlock, Stufe 4, Chance 0,02 (2 %), Selbstbrand 0,015
#   (1,5 %), Akzent Glutrot (1, 0,27, 0,05). `unique_splinter_gloves.tres`: Hände, Deathknight.
# - `pity_rules.tres`: beide `guarantee_after = 39`, also ist der 40. Sieg ohne Fund sicher.
# - Tier-Fenster auf Boss-Stufe 4: Warlock T4–T3, Deathknight T2–T1 (PRD 5.1); Mindest-Qualität
#   der Boss-Beute auf Stufe 4: Gut (`loot_quality = 1`).
# - Pools: Schultern Leben oder Lebensregeneration, Hände Angriffsschaden oder Kritische
#   Trefferchance. `SocketConfig`: Schultern mit Sockeln (beim Fund 0–2, Schmiede bis 4), Hände
#   ohne.
# - `SalvageConfig.unique_essence_item_id` = Glorreiche Essenz.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"

var content: GameContent


func before_all() -> void:
	content = load(GAME_CONTENT_PATH) as GameContent


func _section(heading: String) -> InfoSection:
	for section in UniqueInfoBuilder.build(content):
		if section.heading == heading:
			return section
	return null


func _texts(heading: String) -> Array[String]:
	var texts: Array[String] = []
	var section := _section(heading)
	if section == null:
		return texts
	for line in section.lines:
		texts.append(line.text)
	return texts


func test_every_section_is_on_the_page_of_the_uniques() -> void:
	var headings: Array[String] = []
	for section in UniqueInfoBuilder.build(content):
		assert_eq(section.category, InfoSection.Category.UNIQUES, section.heading)
		assert_false(section.lines.is_empty(), section.heading)
		headings.append(section.heading)

	assert_eq(
		headings,
		(
			[
				"Regeln für alle Unikate",
				"Fund",
				"Glutträger",
				"Splitterhandschuhe",
				"Selbstbrand",
				"Begriffe der Unikate",
			]
			as Array[String]
		)
	)


func test_the_rules_name_every_rule_for_all_uniques() -> void:
	var rules := _section("Regeln für alle Unikate")
	var text := " ".join(_texts("Regeln für alle Unikate"))

	assert_eq(rules.heading_color, Color(1.0, 0.53, 0.2), "Farbe der Seltenheit")
	for part: String in [
		"Grundwert",
		"festen Effekt und einen festen Preis",
		"wirkt nur auf den Grundwert",
		"Sockel würfelt ein Unikat beim Fund",
		"„Sockel hinzufügen“ und „Qualität neu würfeln“",
		"Verderben und die Schritte mit Boss-Ressourcen sind gesperrt",
		"Dasselbe Unikat zweimal wirkt nur einmal",
		"der Preis steht rot",
		"Vor einem Lauf oder Boss-Kampf",
		"Verkaufen und Einschmelzen fragen mit eigener Warnung nach",
		"„Alles einschmelzen“ lässt Unikate liegen",
		"Einschmelzen gibt eine Glorreiche Essenz.",
	]:
		assert_string_contains(text, part)


func test_the_find_explains_counter_and_full_storage() -> void:
	var text := " ".join(_texts("Fund"))

	assert_string_contains(text, "zusätzlich zur Beute-Auswahl")
	assert_string_contains(text, "beginnt nach einem Fund von vorn")
	assert_string_contains(text, "Ist dein Lager beim Fund voll, wartet das Stück")


func test_the_ember_bearer_has_source_base_effect_price_chance_and_guarantee() -> void:
	var section := _section("Glutträger")

	assert_eq(section.heading_color, Color(1, 0.27, 0.05), "Akzentfarbe des Unikats")
	assert_eq(
		_texts("Glutträger"),
		(
			[
				"Schulterplatten · Quelle: Warlock, ab 3 Bedingungen",
				"Grundwert: Leben oder Lebensregeneration, T4 bis T3",
				"Qualität beim Fund: mindestens Gut",
				"Sockel: beim Fund bis 2 gewürfelt, in der Schmiede bis 4",
				"Effekt: +40 % Radius und +25 % Schaden für Flächen und Auren.",
				(
					"Preis: Du brennst: Du verlierst jede Sekunde 1,5 % deines maximalen Lebens (nie"
					+ " tödlich)."
				),
				"Chance: 2 % je Sieg ab 3 Bedingungen",
				"Garantie: spätestens beim 40. Sieg ohne Fund (es zählen Siege ab 3 Bedingungen)",
			]
			as Array[String]
		)
	)


func test_the_price_is_red_like_the_danger_label() -> void:
	var price := _section("Splitterhandschuhe").lines[5]

	assert_true(price.text.begins_with("Preis: "), price.text)
	assert_eq(price.tone, InfoLine.Tone.WORSE)
	assert_true(price.has_color)
	assert_eq(price.color, Color(0.94, 0.38, 0.43))


func test_the_splinter_gloves_come_from_the_deathknight_without_sockets() -> void:
	var texts := _texts("Splitterhandschuhe")

	assert_eq(texts[0], "Handschuhe · Quelle: Deathknight, ab 3 Bedingungen")
	assert_eq(texts[1], "Grundwert: Angriffsschaden oder Kritische Trefferchance, T2 bis T1")
	assert_has(texts, "Sockel: keine")
	assert_has(
		texts, "Garantie: spätestens beim 40. Sieg ohne Fund (es zählen Siege ab 3 Bedingungen)"
	)


func test_the_guarantee_follows_the_pity_rule() -> void:
	var changed := content.duplicate() as GameContent
	changed.dungeon = content.dungeon.duplicate() as DungeonContent
	changed.dungeon.pity_rules = content.dungeon.pity_rules.duplicate(true) as PityRulesConfig
	changed.dungeon.pity_rules.find_rule("unique_ember_bearer").guarantee_after = 59

	var texts: Array[String] = []
	for section in UniqueInfoBuilder.build(changed):
		if section.heading == "Glutträger":
			for line in section.lines:
				texts.append(line.text)

	assert_has(
		texts, "Garantie: spätestens beim 60. Sieg ohne Fund (es zählen Siege ab 3 Bedingungen)"
	)


func test_the_self_burn_names_its_share_and_every_rule() -> void:
	var texts := _texts("Selbstbrand")
	var text := " ".join(texts)

	assert_eq(
		texts[0],
		(
			"Glutträger lässt dich brennen: Im Dungeon und im Boss-Kampf verlierst du jede Sekunde"
			+ " 1,5 % deines maximalen Lebens."
		)
	)
	for part: String in [
		"kein Treffer",
		"an der Barriere vorbei",
		"unterbricht das Aufladen der Barriere nicht",
		"Er tötet nie: Bei 1 Leben hört er auf.",
		"Lebensregeneration und Lebensraub wirken normal dagegen.",
		"Mit dem Schlüsselknoten Geisterhaut zahlt die Barriere",
	]:
		assert_string_contains(text, part)


func test_the_terms_have_an_i_tooltip() -> void:
	var terms := _section("Begriffe der Unikate")

	assert_eq(terms.lines.size(), 2)
	assert_true(terms.lines[0].text.begins_with("Unikat: "), terms.lines[0].text)
	assert_true(terms.lines[1].text.begins_with("Selbstbrand: "), terms.lines[1].text)
	for line in terms.lines:
		assert_false(line.tooltip.is_empty(), line.text)
		assert_true(line.has_swatch, line.text)


func test_without_texts_there_is_no_page() -> void:
	var changed := content.duplicate() as GameContent
	changed.dungeon = content.dungeon.duplicate() as DungeonContent
	changed.dungeon.info_ui = content.dungeon.info_ui.duplicate() as DungeonInfoUiConfig
	changed.dungeon.info_ui.unique_info = null

	assert_eq(UniqueInfoBuilder.build(changed).size(), 0)


func test_the_page_stands_in_the_rules_window_and_the_crafting_chapter() -> void:
	var encyclopedia := load("res://src/config/encyclopedia/encyclopedia_config.tres")
	var chapter := (encyclopedia as EncyclopediaConfig).find_chapter(InfoSection.Category.UNIQUES)

	assert_not_null(chapter)
	if chapter != null:
		assert_eq(chapter.title, "Handwerk")
	assert_eq(DungeonInfoUiConfig.new().category_labels[InfoSection.Category.UNIQUES], "Unikate")
	assert_has(DungeonInfoData.RULES_CATEGORIES, InfoSection.Category.UNIQUES)
