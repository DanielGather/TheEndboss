extends SaveReaderTestCase

# Neu (Daniel, 25.11.2026): Beutestücke bleiben in der Enzyklopädie verdeckt, bis man sie hatte.

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


func _find_loot_item() -> GridEquipmentItemDef:
	return FoundItems.get_hidden_items(SaveData.create_new(_content), _content)[0]


func _with_item(item_id: String) -> SaveData:
	var entry := GridItemEntry.create("test-1", item_id, 0, 0, 0)
	return SaveData.create_new(_content).with_storage_grid([entry] as Array[GridItemEntry])


func test_boss_gear_is_hidden_at_first_and_crafted_gear_is_not() -> void:
	var hidden_ids := PackedStringArray()
	for item in FoundItems.get_hidden_items(SaveData.create_new(_content), _content):
		hidden_ids.append(item.id)

	assert_gt(hidden_ids.size(), 0)
	for recipe in _content.smithing_recipes:
		assert_false(hidden_ids.has(recipe.output_item_id), recipe.output_item_id)


## Gewöhnliche Dungeon-Ausrüstung ist kein Geheimnis (PRD Item-Affixe 4.6). Ihre Namen sind kurz
## ("Ring", "Helm"); als "nie gefunden" würden sie in jedem Text geschwärzt, auch in "Warlock-Ring".
func test_gear_that_drops_in_a_dungeon_is_never_hidden() -> void:
	var hidden_ids: Array[String] = []
	for item in FoundItems.get_hidden_items(SaveData.create_new(_content), _content):
		hidden_ids.append(item.id)

	for item_id: String in ["gear_head", "gear_chest", "gear_ring", "gear_neck"]:
		assert_does_not_have(hidden_ids, item_id)
	assert_has(hidden_ids, "warlock_ring", "Boss-Beute bleibt verborgen")


func test_an_item_in_the_storage_counts_as_found_and_stays_found() -> void:
	var item := _find_loot_item()
	var found := FoundItems.record(_with_item(item.id), _content)
	var without_item := found.with_storage_grid([] as Array[GridItemEntry])

	assert_false(FoundItems.get_hidden_items(found, _content).has(item))
	assert_false(FoundItems.get_hidden_items(without_item, _content).has(item))


func test_nothing_new_keeps_the_same_save() -> void:
	var found := FoundItems.record(_with_item(_find_loot_item().id), _content)

	assert_same(FoundItems.record(found, _content), found)


func test_found_items_survive_saving_and_every_other_change() -> void:
	var meta := MetaProgressionState.create(3).with_found_items(PackedStringArray(["ring"]))
	var document: Variant = SaveFixture.through_json(
		SaveFixture.rich_save().with_meta_progression(meta.with_kill_count(4)).to_dict()
	)

	assert_eq(
		assert_loaded(read_document(document)).meta_progression.found_item_ids,
		PackedStringArray(["ring"])
	)


func test_a_version_24_document_has_found_nothing() -> void:
	var document := SaveFixture.rich_document()
	document["schema_version"] = 24
	document["meta_progression"].erase("found_items")

	var upgraded: Dictionary = SaveMigration.upgrade(document)

	assert_eq(upgraded["meta_progression"]["found_items"], [])
	assert_eq(upgraded["schema_version"], SaveData.SCHEMA_VERSION)


func test_both_resets_clear_the_finds() -> void:
	var meta := MetaProgressionState.create(3).with_found_items(PackedStringArray(["ring"]))
	var config := MetaProgressionResetConfig.new()

	assert_eq(MetaProgressionReset.on_soft_reset(meta, config).found_item_ids.size(), 0)
	assert_eq(MetaProgressionReset.on_hard_reset(meta, config).found_item_ids.size(), 0)
