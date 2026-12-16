extends DungeonInfoTestCase
## Die Seite „Ausrüstung und Affixe“ im Regeln-Fenster und in der Enzyklopädie (PRD Item-Affixe 8,
## Etappe 11; Regel 12). Erwartete Werte aus den Configs nachgerechnet: `gear_affix_config.tres`
## (Leben T6 6–15 … T1 36–45, Krit-Chance 0,8–2 % … 4,8–6 %, `base_value_factor` 1,5,
## Fenster-Gewicht 0,5), `crypt_gear.tres` (immer T6–T4: 4 : 2 : 1, 3 : 2 : 1, 1 : 1 : 1,
## 1 : 2 : 2), `quality_config.tres` (Gut 25 % und +5 %, Normal der Rest 60 %),
## `socket_config.tres` (50/40/10 % auf Kopf, Schultern, Hals, Ring).

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"

var content: GameContent


func before_all() -> void:
	content = load(GAME_CONTENT_PATH) as GameContent


## Die Zeilen der Seite; die Zeichen, die einen Bereich beim Umbruch zusammenhalten (geschütztes
## Leerzeichen, Wortverbinder), als normales Leerzeichen bzw. ohne.
func _texts() -> Array[String]:
	var texts: Array[String] = []
	for section in GearInfoBuilder.build(content):
		for line in section.lines:
			texts.append(line.text.replace("\u00a0", " ").replace("\u2060", ""))
	return texts


func _find_line(text: String) -> InfoLine:
	for section in GearInfoBuilder.build(content):
		for line in section.lines:
			if line.text == text:
				return line
	return null


func _find_line_starting(prefix: String) -> String:
	for text in _texts():
		if text.begins_with(prefix):
			return text
	return ""


func test_every_section_is_on_the_page_item_affixes() -> void:
	var sections := GearInfoBuilder.build(content)

	assert_gt(sections.size(), 4)
	for section in sections:
		assert_eq(section.category, InfoSection.Category.ITEM_AFFIXES, section.heading)
		assert_false(section.lines.is_empty(), section.heading)


func test_the_page_explains_how_a_piece_is_built() -> void:
	var texts := _texts()

	assert_has(
		texts,
		"Der Grundwert ist immer ein Charakterwert und 1,5-mal so groß wie derselbe Wert als Affix."
	)
	assert_has(
		texts,
		(
			"Jedes Stück Rüstung und Schmuck hat einen Grundwert und 2 Affixe. Hergestellt wird es"
			+ " nicht: Rüstung, Schmuck und Stäbe fallen im Dungeon und bei Bossen."
		)
	)


func test_the_example_shows_the_effective_value_with_tier_range_and_quality() -> void:
	# Leben T2 (30–39), Wurf 0,7: 36,3 auf ganze Zahlen 36; Meisterwerk +20 %: 43,2.
	assert_has(_texts(), "Beispiel: Leben +43,2 (T2, 30–39 · +20 % Qualität)")


func test_the_tiers_overlap_and_t1_is_the_best() -> void:
	var texts := _texts()

	assert_has(texts, "Es gibt 6 Tiers: T1 ist das beste, T6 das schlechteste.")
	assert_true(
		_find_line_starting("Die Bereiche benachbarter Tiers überschneiden sich").length() > 0
	)


func test_each_affix_has_one_line_with_its_six_ranges_from_t6_to_t1() -> void:
	var texts := _texts()

	assert_has(texts, "Leben: T6 6–15 · T5 12–21 · T4 18–27 · T3 24–33 · T2 30–39 · T1 36–45")
	assert_has(
		texts,
		(
			"Kritische Trefferchance (%): T6 0,8–2 · T5 1,6–2,8 · T4 2,4–3,6 · T3 3,2–4,4"
			+ " · T2 4–5,2 · T1 4,8–6"
		)
	)
	assert_has(texts, "Frostschaden (%): T6 2–5 · T5 4–7 · T4 6–9 · T3 8–11 · T2 10–13 · T1 12–15")


func test_count_affixes_have_no_tier() -> void:
	var texts := _texts()

	assert_has(texts, "+1 Geschoss: ohne Tier, fester Wert")
	assert_has(texts, "+1 Durchschlag: ohne Tier, fester Wert")


func test_each_item_type_names_its_base_values_and_affixes() -> void:
	var helm := _find_line_starting("Helm: ")
	var gloves := _find_line_starting("Handschuhe: ")

	assert_string_starts_with(helm, "Helm: Grundwert Leben oder Barriere · Affixe ")
	assert_string_contains(helm, "Wirkungsbereich")
	assert_string_starts_with(
		_find_line_starting("Brustpanzer: "),
		"Brustpanzer: Grundwert Leben, Barriere oder Lebensregeneration · Affixe "
	)
	assert_string_contains(gloves, "Durchschlag (selten)")
	assert_string_contains(gloves, "Zusätzliches Geschoss (selten)")
	assert_false(gloves.contains("Kritische Trefferchance (selten)"), "nur seltene sind markiert")
	for piece_name: String in [
		"Brustpanzer", "Schulterplatten", "Beinschienen", "Stiefel", "Amulett", "Ring"
	]:
		assert_true(_find_line_starting(piece_name + ": Grundwert ").length() > 0, piece_name)


func _lines_of(heading: String) -> Array[String]:
	for section in GearInfoBuilder.build(content):
		if section.heading == heading:
			var texts: Array[String] = []
			for line in section.lines:
				texts.append(line.text)
			return texts
	return []


func test_the_tier_windows_of_dungeons_and_bosses_reuse_the_dungeon_wording() -> void:
	assert_eq(
		_lines_of("Krypta: Tiers je Stufe"),
		[
			"Stufe 1–2: T6 57 % · T5 29 % · T4 14 %",
			"Stufe 3–5: T6 50 % · T5 33 % · T4 17 %",
			"Stufe 6–9: T6 33 % · T5 33 % · T4 33 %",
			"ab Stufe 10: T6 20 % · T5 40 % · T4 40 %",
		]
	)
	var graveyard := _lines_of("Friedhof: Tiers je Stufe")
	assert_eq(graveyard[0], "Stufe 1–2: T4 53 % · T3 27 % · T2 13 % · T1 7 %")
	assert_eq(
		graveyard[graveyard.size() - 1],
		(
			"Stückzahl-Affixe: Durchschlag ab Stufe 1, Kettensprung ab Stufe 1, Zusätzliches"
			+ " Geschoss ab Stufe 6"
		)
	)


func test_the_windows_of_a_boss_name_conditions_instead_of_tiers() -> void:
	assert_eq(
		_lines_of("Warlock: Tiers nach Bedingungen"),
		(
			[
				"bis 1 Bedingung: T5 67 % · T4 33 %",
				"ab 2 Bedingungen: T4 67 % · T3 33 %",
				(
					"Stückzahl-Affixe: Durchschlag auch ohne Bedingung, Kettensprung auch ohne"
					+ " Bedingung"
				),
			]
			as Array[String]
		)
	)
	assert_false(_lines_of("Deathknight: Tiers nach Bedingungen").is_empty())


func test_the_sources_explain_that_every_value_rolls_its_own_tier() -> void:
	var texts := _texts()

	assert_has(
		texts,
		(
			"Jede Dungeon-Stufe hat ein Fenster aus ein bis vier Tiers, bei einem Boss bestimmt es"
			+ " die Zahl der Bedingungen."
		)
	)
	assert_has(
		texts,
		(
			"Jeder Wert eines Stücks würfelt sein Tier darin für sich, mit den Chancen der Zeile;"
			+ " höhere Stufen und mehr Bedingungen machen bessere Tiers wahrscheinlicher."
		)
	)


func test_quality_and_sockets_at_find_with_chances_from_the_config() -> void:
	var texts := _texts()

	assert_has(texts, "Normal: 60 %")
	assert_has(texts, "Gut: 25 % · alle Werte +5 %")
	assert_has(texts, "Kunstwerk: 1 % · alle Werte +30 % und ein Kunstwerk-Effekt")
	assert_eq(
		_find_line("Gut: 25 % · alle Werte +5 %").color,
		content.quality_config.get_tier_def(ItemQuality.Tier.GOOD).color,
		"in der Farbe der Qualität"
	)
	assert_has(
		texts,
		(
			"Sockel beim Fund (Helm, Schulterplatten, Amulett, Ring): kein Sockel 50 %"
			+ " · 1 Sockel 40 % · 2 Sockel 10 %"
		)
	)
	assert_true(_find_line_starting("Die Qualität erhöht alle Werte").contains("Stab"))


func test_the_terms_have_an_i_tooltip() -> void:
	var terms: Dictionary[String, InfoLine] = {}
	for section in GearInfoBuilder.build(content):
		for line in section.lines:
			if not line.tooltip.is_empty():
				terms[line.text.get_slice(":", 0)] = line

	for term: String in ["Grundwert", "Affix", "Tier", "Wurf", "Qualität"]:
		assert_true(terms.has(term), term)
	assert_string_contains(terms["Tier"].tooltip, "Betrifft:")


func test_without_texts_there_is_no_page() -> void:
	var stripped := ContentFixture.build_content()
	stripped.dungeon.info_ui = stripped.dungeon.info_ui.duplicate() as DungeonInfoUiConfig
	stripped.dungeon.info_ui.gear_info = null

	assert_eq(GearInfoBuilder.build(stripped).size(), 0)


func test_the_page_is_in_the_rules_window_and_in_the_encyclopedia() -> void:
	var category := InfoSection.Category.ITEM_AFFIXES
	var encyclopedia := (
		load("res://src/config/encyclopedia/encyclopedia_config.tres") as EncyclopediaConfig
	)

	assert_eq(DungeonInfoUiConfig.new().category_labels[category], "Ausrüstung und Affixe")
	assert_has(DungeonInfoData.RULES_CATEGORIES, category)
	assert_not_null(encyclopedia.find_chapter(category))
	assert_null(encyclopedia.find_chapter(InfoSection.Category.ITEM_UPGRADES), "Verbessern ist weg")


func test_the_dungeon_info_carries_the_page() -> void:
	var data := _build(1)

	assert_has(data.for_rules_window().get_categories(), InfoSection.Category.ITEM_AFFIXES)
