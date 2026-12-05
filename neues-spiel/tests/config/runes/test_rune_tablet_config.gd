extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 6.2, Etappe 14): Die Config der Runentafel am Wort-Katalog
# ist gültig, ihre Werte stehen wie im PRD (Gold-Truhen 5 %, sicher vom Archivar), und das Item gibt
# es als stapelbares Material.

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


func test_the_tablet_config_is_valid_with_the_values_of_the_prd() -> void:
	var tablet := _content.runes.words.tablet

	assert_not_null(tablet)
	assert_eq(tablet.validate(), [] as Array[String])
	assert_eq(tablet.gold_chest_chance, 0.05)
	assert_eq(tablet.first_victory_boss_ids, PackedStringArray(["archivist"]))
	for boss_id in tablet.first_victory_boss_ids:
		assert_not_null(_content.get_boss_encounter(boss_id), boss_id)


func test_the_tablet_is_a_stackable_item() -> void:
	var item := _content.get_item(_content.runes.words.tablet.item_id)

	assert_true(item is StackableItemDef)
	assert_eq(item.display_name, "Runentafel")
	assert_eq(item.validate(), [] as Array[String])


func test_validate_finds_broken_values() -> void:
	var tablet := RuneTabletConfig.new()
	tablet.item_id = ""
	tablet.gold_chest_chance = 1.5
	tablet.revealed_format = "{name}"

	var problems := "\n".join(tablet.validate())

	assert_string_contains(problems, "item_id")
	assert_string_contains(problems, "gold_chest_chance")
	assert_string_contains(problems, "{runes}")


func test_the_word_catalog_reports_a_missing_tablet() -> void:
	var catalog := _content.runes.words.duplicate() as RuneWordCatalog
	catalog.tablet = null

	assert_string_contains("\n".join(catalog.validate(_content.runes)), "tablet")
