extends GutTest

# Item-Umbau Teil 3, Etappe 7 (PRD Boss-Ressourcen und Unikate 5.5, Regel 12): Die Beute-Seite im
# „i“ der Boss-Auswahl nennt das Unikat des Bosses mit Effekt und Preis, die Chance (nur Stufe 4,
# 2 % je Sieg), den Pech-Ausgleich (spätestens der 40. Sieg) und den Zähler aus dem Spielstand,
# mit passender Einzahl und Mehrzahl. Texte von Hand aus unique_config (Standardwerte) und den
# Unikaten.

const BEARER: String = "unique_ember_bearer"
const HEADING: String = "Unikat: Glutträger"

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


func _texts(boss_id: String, tier: int, loot_pity: Dictionary[String, int]) -> Array[String]:
	var info := DungeonInfoData.new()
	var encounter := _content.get_boss_encounter(boss_id)
	BossLootInfoBuilder.add_sections(info, encounter, tier, _content, loot_pity)
	var texts: Array[String] = []
	var section := info.find_section(HEADING)
	if section == null:
		return texts
	for line in section.lines:
		texts.append(line.text)
	return texts


func test_the_warlock_page_names_the_ember_bearer_with_chance_and_counter() -> void:
	var bearer := (_content.get_item(BEARER) as GridEquipmentItemDef).unique

	assert_eq(
		_texts("warlock", 4, {BEARER: 12}),
		(
			[
				"Effekt: %s" % bearer.description,
				"Preis: %s" % bearer.drawback_text,
				"Fällt nur ab 3 Bedingungen: 2 % je Sieg, zusätzlich zur Auswahl.",
				"Spätestens beim 40. Sieg ohne Fund fällt es sicher.",
				"Bisher 12 Siege ohne Fund (ab 3 Bedingungen).",
			]
			as Array[String]
		)
	)


func test_one_win_without_a_find_is_singular_and_none_is_plural() -> void:
	assert_true(
		_texts("warlock", 4, {BEARER: 1}).has("Bisher 1 Sieg ohne Fund (ab 3 Bedingungen).")
	)
	assert_true(_texts("warlock", 4, {}).has("Bisher 0 Siege ohne Fund (ab 3 Bedingungen)."))


func test_a_lower_tier_says_it_does_not_drop_there() -> void:
	var texts := _texts("warlock", 2, {})

	assert_true(texts.has("Mit so wenigen Bedingungen fällt es nicht."), str(texts))
	assert_true(texts.has("Fällt nur ab 3 Bedingungen: 2 % je Sieg, zusätzlich zur Auswahl."))


func test_the_heading_is_in_the_rarity_color_and_the_price_red() -> void:
	var info := DungeonInfoData.new()
	BossLootInfoBuilder.add_sections(info, _content.get_boss_encounter("warlock"), 4, _content)
	var section := info.find_section(HEADING)

	assert_true(section.has_heading_color)
	assert_eq(section.heading_color, _content.gear_affixes.unique.rarity_color)
	assert_eq(section.lines[0].icon_ref, _content.get_item(BEARER).icon_ref)
	assert_eq(section.lines[1].tone, InfoLine.Tone.WORSE)
	# Etappe 8: rot wie der Preis im Infokasten (`DangerLabel`), nicht nur gedämpftes Orange.
	assert_eq(section.lines[1].color, _content.gear_affixes.unique.drawback_info_color)


func test_the_gloves_belong_to_the_deathknight_and_not_to_the_soul_shepherd() -> void:
	var info := DungeonInfoData.new()
	BossLootInfoBuilder.add_sections(info, _content.get_boss_encounter("deathknight"), 4, _content)
	assert_not_null(info.find_section("Unikat: Splitterhandschuhe"))

	var shepherd := DungeonInfoData.new()
	BossLootInfoBuilder.add_sections(
		shepherd, _content.get_boss_encounter("soul_shepherd"), 4, _content
	)
	for section in shepherd.sections:
		assert_false(section.heading.begins_with("Unikat"), section.heading)
