extends SaveReaderTestCase

# PRD_Beute_Fortschrittskette 6 und 14: Der Merker „erstes Eisenerz gefunden“ steht im Spielstand
# unter `meta_progression.first_iron_found` (Schema 17), damit der Hinweis nur einmal kommt. Die
# Migration 16 → 17 setzt ihn auf „nicht gefunden“.


func test_the_flag_survives_saving_and_loading_through_json() -> void:
	var meta := MetaProgressionState.create(3).with_first_iron_found()
	var document: Variant = SaveFixture.through_json(
		SaveFixture.rich_save().with_meta_progression(meta).to_dict()
	)

	var loaded := assert_loaded(read_document(document))

	assert_true(loaded.meta_progression.first_iron_found)


func test_a_new_game_has_not_found_iron() -> void:
	var save_data := SaveData.create_new(SaveFixture.load_content())

	assert_false(save_data.meta_progression.first_iron_found)


func test_every_change_keeps_the_flag() -> void:
	var meta := MetaProgressionState.create(5, PackedStringArray(["a"])).with_first_iron_found()

	assert_true(meta.with_kill_count(9).first_iron_found)
	assert_true(meta.with_passive_nodes(PackedStringArray()).first_iron_found)
	assert_true(meta.with_loot_pity({"chest_gold": 1} as Dictionary[String, int]).first_iron_found)
	assert_eq(meta.total_kill_count, 5, "das Setzen behält die Kills")
	assert_eq(meta.passive_node_ids, PackedStringArray(["a"]), "und die Knoten")


func test_a_version_16_document_has_not_found_iron() -> void:
	var document := SaveFixture.rich_document()
	document["schema_version"] = 16
	document["meta_progression"] = {"total_kill_count": 7, "passive_nodes": [], "loot_pity": {}}

	var upgraded: Dictionary = SaveMigration.upgrade(document)
	var loaded := assert_loaded(read_document(document))

	assert_eq(upgraded["schema_version"], SaveData.SCHEMA_VERSION)
	assert_eq(
		upgraded["meta_progression"],
		{
			"total_kill_count": 7,
			"passive_nodes": [],
			"loot_pity": {},
			"first_iron_found": false,
			"consumables": {},
			"first_consumable_found": false,
			"relics": RelicHoldings.create_empty().to_dict(),
			"frame_types": {},
			"item_refinements": {},
			"economy": EconomyState.create_empty().to_dict(),
			"found_items": [],
			"staff_runes": {},
			"corrupted_runes": CorruptedRunes.create_empty().to_dict(),
			"vocation": VocationState.create_empty().to_dict(),
			"passive_specializations": {},
			"known_rune_words": [],
		}
	)
	assert_eq(SaveMigration.upgrade(upgraded), upgraded, "idempotent")
	assert_false(loaded.meta_progression.first_iron_found)


func test_a_flag_that_is_not_true_or_false_is_a_structure_error() -> void:
	var document := SaveFixture.rich_document()
	document["meta_progression"]["first_iron_found"] = 1

	assert_rejected(read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "first_iron_found")
