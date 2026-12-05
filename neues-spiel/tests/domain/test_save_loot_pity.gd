extends SaveReaderTestCase

# PRD_Beute_Fortschrittskette 5, 14 und 16: Die Zähler des Pech-Ausgleichs (Fehlversuche je
# Schlüssel) stehen im Spielstand unter `meta_progression.loot_pity` (Schema 16). Die Migration
# 15 → 16 legt sie leer an. Ob es die Schlüssel als Regel gibt, prüft der Spielstand nicht: Eine
# geänderte `pity_rules.tres` macht keinen Spielstand unlesbar (`PityState` lässt solche Zähler
# fallen).


func _save_with_pity(misses: Dictionary[String, int]) -> SaveData:
	var meta := MetaProgressionState.create(12, PackedStringArray(["way:start:glut:0"]), misses)
	return SaveFixture.rich_save().with_meta_progression(meta)


func _document_with_pity(loot_pity: Variant) -> Dictionary:
	var document := SaveFixture.rich_document()
	document["meta_progression"] = {
		"total_kill_count": 12,
		"passive_nodes": [],
		"loot_pity": loot_pity,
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
	return document


func test_the_counters_survive_saving_and_loading_through_json() -> void:
	var misses: Dictionary[String, int] = {"crypt_iron_elite": 41, "chest_gold": 3}
	var document: Variant = SaveFixture.through_json(_save_with_pity(misses).to_dict())

	var loaded := assert_loaded(read_document(document))

	assert_eq(loaded.meta_progression.loot_pity, misses)


func test_a_new_game_starts_without_counters() -> void:
	var save_data := SaveData.create_new(SaveFixture.load_content())

	assert_eq(save_data.meta_progression.loot_pity, {} as Dictionary[String, int])


func test_kills_and_nodes_keep_the_counters_and_the_counters_keep_them() -> void:
	var misses: Dictionary[String, int] = {"chest_gold": 7}
	var meta := MetaProgressionState.create(5, PackedStringArray(["a"]), misses)

	assert_eq(meta.with_kill_count(9).loot_pity, misses)
	assert_eq(meta.with_passive_nodes(PackedStringArray()).loot_pity, misses)
	var with_new_pity := meta.with_loot_pity({"chest_gold": 0} as Dictionary[String, int])
	assert_eq(with_new_pity.total_kill_count, 5)
	assert_eq(with_new_pity.passive_node_ids, PackedStringArray(["a"]))
	assert_eq(with_new_pity.loot_pity, {"chest_gold": 0} as Dictionary[String, int])


func test_the_state_keeps_a_copy_of_the_counters() -> void:
	var misses: Dictionary[String, int] = {"chest_gold": 7}
	var meta := MetaProgressionState.create(5, PackedStringArray(), misses)

	misses["chest_gold"] = 8

	assert_eq(meta.loot_pity["chest_gold"], 7)


func test_a_version_15_document_gets_empty_counters() -> void:
	var document := SaveFixture.rich_document()
	document["schema_version"] = 15
	document["meta_progression"] = {"total_kill_count": 70, "passive_nodes": ["way:start:glut:0"]}

	var upgraded: Dictionary = SaveMigration.upgrade(document)
	var loaded := assert_loaded(read_document(document))

	assert_eq(upgraded["schema_version"], SaveData.SCHEMA_VERSION)
	assert_eq(
		upgraded["meta_progression"],
		{
			"total_kill_count": 70,
			# Schema 27 gibt die vergebenen Knoten frei (neuer Passivbaum).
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
	assert_eq(loaded.meta_progression.loot_pity, {} as Dictionary[String, int])


func test_a_key_without_a_rule_still_loads() -> void:
	var loaded := assert_loaded(read_document(_document_with_pity({"removed_rule": 4})))

	assert_eq(loaded.meta_progression.loot_pity, {"removed_rule": 4} as Dictionary[String, int])


func test_a_negative_counter_is_rejected() -> void:
	assert_rejected(
		read_structure(_document_with_pity({"chest_gold": -1})),
		ErrorCodes.SAVE_INVALID_META_PROGRESSION,
		"loot_pity.chest_gold"
	)


func test_a_counter_that_is_not_a_whole_number_is_a_structure_error() -> void:
	assert_rejected(
		read_structure(_document_with_pity({"chest_gold": 1.5})),
		ErrorCodes.SAVE_INVALID_STRUCTURE,
		"loot_pity.chest_gold"
	)
	assert_rejected(
		read_structure(_document_with_pity([])), ErrorCodes.SAVE_INVALID_STRUCTURE, "loot_pity"
	)
