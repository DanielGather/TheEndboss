extends SaveReaderTestCase

# Neu (PRD Account-Meilensteine 4.4, 7; Passivbaum seit 15.11.2026): Gesamt-Kills (Charakter-Level)
# und vergebene Knoten des Passivbaums im Spielstand und die Ablehnung kaputter Einträge.


func _save_with_meta() -> SaveData:
	var meta := MetaProgressionState.create(
		4321, PackedStringArray(["way:start:glut:0", "way:start:glut:1"])
	)
	return SaveFixture.rich_save().with_meta_progression(meta)


func _document_with(meta: Variant) -> Dictionary:
	var document := SaveFixture.rich_document()
	document["meta_progression"] = meta
	return document


func test_kills_and_nodes_survive_saving_and_loading_through_json() -> void:
	var document: Variant = SaveFixture.through_json(_save_with_meta().to_dict())

	var loaded := assert_loaded(read_document(document))

	assert_eq(loaded.meta_progression.total_kill_count, 4321)
	assert_eq(
		loaded.meta_progression.passive_node_ids,
		PackedStringArray(["way:start:glut:0", "way:start:glut:1"])
	)


func test_the_block_holds_kills_nodes_and_loot_pity() -> void:
	var meta: Dictionary = _save_with_meta().to_dict()["meta_progression"]

	assert_eq(
		meta,
		{
			"total_kill_count": 4321,
			"passive_nodes": ["way:start:glut:0", "way:start:glut:1"],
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
			"gear": GearAffixStore.create_empty().to_dict(),
		}
	)


func test_a_new_game_starts_without_kills_and_nodes() -> void:
	var save_data := SaveData.create_new(SaveFixture.load_content())

	assert_eq(save_data.meta_progression.total_kill_count, 0)
	assert_eq(save_data.meta_progression.passive_node_ids, PackedStringArray())


func test_kills_keep_the_nodes() -> void:
	var meta := MetaProgressionState.create(5, PackedStringArray(["a"]))

	assert_eq(meta.with_kill_count(9).passive_node_ids, PackedStringArray(["a"]))
	assert_eq(meta.with_passive_nodes(PackedStringArray()).total_kill_count, 5)


func test_negative_kills_are_rejected() -> void:
	var document := _document_with(
		{
			"total_kill_count": -1,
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
			"gear": GearAffixStore.create_empty().to_dict(),
		}
	)

	assert_rejected(
		read_structure(document), ErrorCodes.SAVE_INVALID_META_PROGRESSION, "total_kill_count"
	)


func test_a_passive_node_that_is_not_a_text_is_rejected() -> void:
	assert_rejected(
		read_structure(
			_document_with(
				{
					"total_kill_count": 5,
					"passive_nodes": [3],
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
					"gear": GearAffixStore.create_empty().to_dict(),
				}
			)
		),
		ErrorCodes.SAVE_INVALID_META_PROGRESSION,
		"passive_nodes"
	)


func test_a_broken_block_is_a_structure_error() -> void:
	assert_rejected(
		read_structure(_document_with({"total_kill_count": 5})),
		ErrorCodes.SAVE_INVALID_STRUCTURE,
		"passive_nodes"
	)
	assert_rejected(
		read_structure(_document_with([])), ErrorCodes.SAVE_INVALID_STRUCTURE, "meta_progression"
	)
