extends SaveReaderTestCase

# Neu, ohne Vorbild in TheIdle (PRD Gold 5, Etappe 2): Gold und Ausbauten stehen im Spielstand bei
# der Meta-Progression (Schema 23). Ein Dokument der Version 22 beginnt ohne Gold; beide Resets
# leeren sie mit dem Inventar.


func _save_with_gold() -> SaveData:
	var save_data := SaveFixture.rich_save()
	var levels: Dictionary[String, int] = {"starter-bag-0-bag_ore": 2}
	return save_data.with_meta_progression(
		save_data.meta_progression.with_economy(EconomyState.create(1234, levels, 3))
	)


func test_gold_and_upgrades_survive_saving_and_loading_through_json() -> void:
	var document: Variant = SaveFixture.through_json(_save_with_gold().to_dict())

	var economy := assert_loaded(read_document(document)).meta_progression.economy

	assert_eq(economy.gold_amount, 1234)
	assert_eq(economy.bag_upgrades, {"starter-bag-0-bag_ore": 2} as Dictionary[String, int])
	assert_eq(economy.storage_upgrade_level, 3)


func test_a_version_22_document_starts_without_gold() -> void:
	var document := SaveFixture.rich_document()
	document["schema_version"] = 22
	(document["meta_progression"] as Dictionary).erase("economy")

	var upgraded: Dictionary = SaveMigration.upgrade(document.duplicate(true))
	var loaded := assert_loaded(read_document(document))

	assert_eq(loaded.meta_progression.economy.gold_amount, 0)
	assert_eq(loaded.meta_progression.economy.bag_upgrades.size(), 0)
	assert_eq(loaded.meta_progression.economy.storage_upgrade_level, 0)
	assert_eq(int(upgraded["schema_version"]), SaveData.SCHEMA_VERSION)
	assert_eq(SaveMigration.upgrade(upgraded.duplicate(true)), upgraded, "idempotent")


func test_the_migration_keeps_gold_that_is_already_there() -> void:
	var document := _save_with_gold().to_dict()
	document["schema_version"] = 22

	var loaded := assert_loaded(read_document(document))

	assert_eq(loaded.meta_progression.economy.gold_amount, 1234)


func test_broken_gold_is_rejected() -> void:
	for broken: Variant in [-1, 1.5, "10", null]:
		var document := _save_with_gold().to_dict()
		document["meta_progression"]["economy"]["gold_amount"] = broken

		assert_rejected(
			read_document(document), ErrorCodes.SAVE_INVALID_META_PROGRESSION, "economy"
		)


func test_other_changes_keep_the_gold() -> void:
	var state := _save_with_gold().meta_progression

	assert_eq(state.with_kill_count(5).economy.gold_amount, 1234)
	assert_eq(state.with_consumables({}).economy.storage_upgrade_level, 3)
	assert_eq(state.economy.with_gold(7).bag_upgrades.size(), 1)


func test_both_resets_empty_the_gold() -> void:
	var config := MetaProgressionResetConfig.new()
	config.level_survives_soft_reset = true
	config.level_survives_hard_reset = true
	var state := _save_with_gold().meta_progression

	for reset_state: MetaProgressionState in [
		MetaProgressionReset.on_soft_reset(state, config),
		MetaProgressionReset.on_hard_reset(state, config),
	]:
		assert_eq(reset_state.economy.gold_amount, 0)
		assert_eq(reset_state.economy.bag_upgrades.size(), 0)
		assert_eq(reset_state.economy.storage_upgrade_level, 0)
