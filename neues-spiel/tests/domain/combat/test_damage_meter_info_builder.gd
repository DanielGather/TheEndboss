extends DungeonInfoTestCase

# Neu (PRD Damage-Meter A9, Etappe 8; Regel 12): Die Seite „Schadensstatistik“ im Regeln-Fenster
# und in der Enzyklopädie erklärt, was das Meter zählt (DPS seit Erhalt mit Anlaufzeit, effektiver
# Schaden mit Gegner-Schilden, Overkill, warum die Summe kleiner ist als die Schadenszahlen, Taste
# T). Die vier Begriffe stehen mit „i“-Tooltip darunter. Alle Texte kommen aus der
# `DamageMeterInfoConfig` (über `DungeonInfoUiConfig.damage_meter_info`), nicht aus dem Builder.

const ENCYCLOPEDIA_PATH: String = "res://src/config/encyclopedia/encyclopedia_config.tres"
const PAGE: InfoSection.Category = InfoSection.Category.DAMAGE_METER


func _page_sections(data: DungeonInfoData) -> Array[InfoSection]:
	return data.get_sections([PAGE] as Array[InfoSection.Category])


func _page_text(data: DungeonInfoData) -> String:
	var texts := PackedStringArray()
	for section in _page_sections(data):
		texts.append(section.heading)
		for line in section.lines:
			texts.append(line.text)
	return "\n".join(texts)


func test_the_page_has_its_label_and_stands_in_the_rules_window_and_a_chapter() -> void:
	var texts := _game_content.dungeon.info_ui

	assert_eq(texts.get_category_label(PAGE), "Schadensstatistik")
	assert_has(DungeonInfoData.RULES_CATEGORIES, PAGE)
	assert_has(_build().for_rules_window().get_categories(), PAGE)
	var chapter := (load(ENCYCLOPEDIA_PATH) as EncyclopediaConfig).find_chapter(PAGE)
	assert_not_null(chapter, "die Seite steht in einem Kapitel der Enzyklopädie")


func test_the_page_explains_what_the_meter_counts() -> void:
	var text := _page_text(_build())

	for part: String in [
		"DPS seit Erhalt",
		"Mindestzeit",
		"Leben",
		"Schild",
		"Overkill",
		"kleiner",
		"Schadenszahlen",
		"Taste T",
		"Schaden anzeigen",
	]:
		assert_string_contains(text, part)


func test_the_four_terms_have_an_info_tooltip() -> void:
	var terms: InfoSection = null
	for section in _page_sections(_build()):
		if section.heading == _game_content.dungeon.info_ui.damage_meter_info.terms_heading:
			terms = section
	assert_not_null(terms)
	if terms == null:
		return

	var names := PackedStringArray()
	for line in terms.lines:
		assert_false(line.tooltip.is_empty(), line.text)
		names.append(line.text.get_slice(":", 0))
	assert_eq(
		names, PackedStringArray(["DPS seit Erhalt", "Effektiver Schaden", "Overkill", "Absorb"])
	)


func test_the_texts_come_from_the_config() -> void:
	var info := _game_content.dungeon.info_ui.damage_meter_info.duplicate() as DamageMeterInfoConfig
	info.intro_heading = "Anders"
	info.intro_lines = ["Eine Zeile."] as Array[String]
	var texts := _game_content.dungeon.info_ui.duplicate() as DungeonInfoUiConfig
	texts.damage_meter_info = info
	_game_content.dungeon.info_ui = texts

	var sections := _page_sections(_build())

	assert_eq(sections[0].heading, "Anders")
	assert_eq(sections[0].lines.size(), 1)
	assert_eq(sections[0].lines[0].text, "Eine Zeile.")
