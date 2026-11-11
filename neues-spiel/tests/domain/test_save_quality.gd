extends SaveReaderTestCase

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität 6, Etappe 2): Qualität, Kunstwerk-Effekt und
# Mitleids-Zähler im Spielstand. Schema-Version 6, Migration von Version 5 (alles Normal), das Lesen
# der drei neuen Felder und das Zurückschreiben. Die Prüfung gegen den Inhalt steht in
# test_save_quality_content.gd.

const TIER := ItemQuality.Tier


## Ein Spielstand mit einem Kunstwerk-Ring (debug-0, Zwillingsfeuer), einer guten Handschuh-Instanz
## (crafted-1) und 7 Herstellungen ohne Meisterwerk beim Juwelier.
func _quality_save() -> SaveData:
	var base_save := SaveFixture.rich_save()
	var storage: Array[GridItemEntry] = base_save.storage_grid.duplicate()
	storage.append(SaveFixture.entry("debug-0", "copper_ring", 8, 0))
	var qualities: Dictionary[String, int] = {"debug-0": TIER.ARTWORK, "crafted-1": TIER.GOOD}
	var effects: Dictionary[String, String] = {"debug-0": "twin_fire"}
	var pity: Dictionary[Skills.SkillType, int] = {Skills.SkillType.JEWELCRAFTING: 7}
	return base_save.with_storage_grid(storage).with_quality_data(qualities, effects, pity)


func _version_5_document() -> Dictionary:
	var document := SaveFixture.rich_document()
	document.erase("item_qualities")
	document.erase("item_artwork_effects")
	document.erase("quality_pity")
	document["schema_version"] = 5
	return document


func test_the_schema_version_is_at_least_6() -> void:
	assert_gte(SaveData.SCHEMA_VERSION, 6)


func test_a_new_character_has_no_quality_data() -> void:
	var save_data := SaveData.create_new(SaveFixture.load_content())

	assert_eq(save_data.item_qualities, {})
	assert_eq(save_data.item_artwork_effects, {})
	assert_eq(save_data.quality_pity, {})


func test_the_document_has_the_three_new_fields() -> void:
	var document := _quality_save().to_dict()

	assert_eq(document["item_qualities"], {"debug-0": 4, "crafted-1": 1})
	assert_eq(document["item_artwork_effects"], {"debug-0": "twin_fire"})
	assert_eq(document["quality_pity"], {"jewelcrafting": 7})
	assert_eq(document["schema_version"], SaveData.SCHEMA_VERSION)


func test_the_quality_data_survives_the_json_round_trip() -> void:
	var original := _quality_save()

	var reloaded := assert_loaded(read_document(SaveFixture.through_json(original.to_dict())))

	assert_eq(reloaded.item_qualities, original.item_qualities)
	assert_eq(reloaded.item_artwork_effects, original.item_artwork_effects)
	assert_eq(reloaded.quality_pity, original.quality_pity)
	assert_eq(reloaded.to_dict(), original.to_dict())


func test_every_with_function_keeps_the_quality_data() -> void:
	var original := _quality_save()
	var changed_saves: Array[SaveData] = [
		original.with_skills(original.skills),
		original.with_holdings(original.holdings),
		original.with_active_grid(original.active_grid),
		original.with_storage_grid(original.storage_grid),
		original.with_account_stats(original.account_stats),
		original.with_item_upgrades(original.item_upgrades),
		original.with_boss_records(original.boss_records),
		original.with_dungeon_progress(original.dungeon_progress),
		original.with_boss_loot_claim_count(original.boss_loot_claim_count),
	]

	for changed_save in changed_saves:
		assert_eq(changed_save.item_qualities, original.item_qualities)
		assert_eq(changed_save.item_artwork_effects, original.item_artwork_effects)
		assert_eq(changed_save.quality_pity, original.quality_pity)


func test_removing_an_instance_removes_its_quality_and_effect() -> void:
	var original := _quality_save()

	var without_ring := original.without_quality_of("debug-0")

	assert_eq(without_ring.item_qualities, {"crafted-1": TIER.GOOD})
	assert_eq(without_ring.item_artwork_effects, {})
	assert_eq(without_ring.quality_pity, original.quality_pity, "Mitleid gehört dem Beruf")
	assert_eq(original.item_qualities.size(), 2, "das Original bleibt unverändert")


func test_removing_an_instance_without_quality_changes_nothing() -> void:
	var original := _quality_save()

	var same_content := original.without_quality_of("unbekannt")

	assert_eq(same_content.to_dict(), original.to_dict())


# Migration von Version 5


func test_a_version_5_document_gets_empty_quality_fields() -> void:
	var upgraded: Dictionary = SaveMigration.upgrade(_version_5_document())

	assert_eq(upgraded["schema_version"], SaveData.SCHEMA_VERSION)
	assert_eq(upgraded["item_qualities"], {})
	assert_eq(upgraded["item_artwork_effects"], {})
	assert_eq(upgraded["quality_pity"], {})


func test_the_migration_to_version_6_is_idempotent() -> void:
	var once: Dictionary = SaveMigration.upgrade(_version_5_document())

	var twice: Dictionary = SaveMigration.upgrade(once)

	assert_eq(twice, once)


func test_the_migration_keeps_existing_quality_fields() -> void:
	var document := _version_5_document()
	document["item_qualities"] = {"crafted-1": 1}

	var upgraded: Dictionary = SaveMigration.upgrade(document)

	assert_eq(upgraded["item_qualities"], {"crafted-1": 1}, "nichts überschreiben")


func test_a_version_5_save_loads_without_an_error_and_everything_is_normal() -> void:
	var save_data := assert_loaded(read_document(SaveFixture.through_json(_version_5_document())))

	assert_eq(save_data.item_qualities, {})
	assert_eq(save_data.item_artwork_effects, {})
	assert_eq(save_data.quality_pity, {})
	assert_eq(save_data.skills.get_progress(Skills.SkillType.SMELTING).level, 3)
	assert_eq(save_data.item_upgrades["crafted-0"], 2)


func test_a_version_1_save_climbs_to_version_6() -> void:
	var text := FileAccess.get_file_as_string("res://tests/domain/fixtures/savegame_v1.json")

	var save_data := assert_loaded(read_document(JSON.parse_string(text)))

	assert_eq(save_data.item_qualities, {})


# Lesen der Felder


func test_a_version_6_document_without_a_quality_field_is_rejected() -> void:
	for missing_key: String in ["item_qualities", "item_artwork_effects", "quality_pity"]:
		var document := SaveFixture.rich_document()
		document.erase(missing_key)

		assert_rejected(read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, missing_key)


func test_a_quality_that_is_not_a_whole_number_is_rejected() -> void:
	var document := _quality_save().to_dict()
	document["item_qualities"] = {"crafted-1": "gut"}

	assert_rejected(read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "item_qualities")


func test_an_effect_id_that_is_not_text_is_rejected() -> void:
	var document := _quality_save().to_dict()
	document["item_artwork_effects"] = {"debug-0": 5}

	assert_rejected(
		read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "item_artwork_effects"
	)


func test_a_negative_pity_counter_is_rejected() -> void:
	var document := _quality_save().to_dict()
	document["quality_pity"] = {"jewelcrafting": -1}

	assert_rejected(read_structure(document), ErrorCodes.SAVE_INVALID_QUALITY_PITY, "jewelcrafting")


func test_a_pity_counter_for_an_unknown_skill_is_rejected() -> void:
	var document := _quality_save().to_dict()
	document["quality_pity"] = {"alchemy": 3}

	assert_rejected(read_structure(document), ErrorCodes.SAVE_INVALID_QUALITY_PITY, "alchemy")
