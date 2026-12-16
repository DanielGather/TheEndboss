extends GutTest

# Neu, ohne TS-Vorlage (Regel 12, PRD Gold 4): die Seite „Gold und Shop“ aus der echten Config.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"


func _lines(section: InfoSection) -> Array[String]:
	var texts: Array[String] = []
	for line in section.lines:
		texts.append(line.text)
	return texts


func test_the_page_names_values_offers_and_space() -> void:
	var sections := ShopInfoBuilder.build(load(GAME_CONTENT_PATH) as GameContent)

	assert_eq(sections.size(), 4)
	for section in sections:
		assert_eq(section.category, InfoSection.Category.SHOP)
	assert_has(_lines(sections[1]), "Je Kupferbarren im Rezept: 2 Gold")
	assert_has(_lines(sections[1]), "Kunstwerk: × 8")
	assert_has(_lines(sections[2]), "1× Erzbeutel: 400 Gold (höchstens 2 im Besitz)")
	var space_lines := _lines(sections[3])
	assert_string_contains(space_lines[0], "13 × 16 für 3.000 Gold / 15 × 20 für 50.000 Gold")
	assert_string_contains(space_lines[1], "200 / 600 / 1.800")
	assert_has(space_lines, "Schmuckschatulle: 50 % des Preises")
	assert_string_contains(space_lines[-1], "(ab 3 Bedingungen)")


func test_without_a_shop_there_is_no_page() -> void:
	assert_eq(ShopInfoBuilder.build(ContentFixture.build_content()).size(), 0)


func test_the_rules_window_has_a_page_for_it() -> void:
	assert_eq(DungeonInfoUiConfig.new().category_labels[InfoSection.Category.SHOP], "Gold und Shop")
