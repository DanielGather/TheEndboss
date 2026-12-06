extends GutTest

const ERROR_CODES_SCRIPT_PATH: String = "res://src/domain/error_codes.gd"


func _all_codes() -> Dictionary:
	var error_codes_script := load(ERROR_CODES_SCRIPT_PATH) as GDScript
	return error_codes_script.get_script_constant_map()


func test_every_code_equals_its_constant_name() -> void:
	var codes := _all_codes()

	assert_gt(codes.size(), 0, "ErrorCodes enthält keine Codes")
	for constant_name: String in codes:
		assert_eq(
			codes[constant_name],
			constant_name,
			"Code %s weicht von seinem Namen ab" % constant_name
		)


func test_every_code_is_upper_snake_case() -> void:
	var upper_snake_pattern := RegEx.create_from_string("^[A-Z][A-Z0-9]*(_[A-Z0-9]+)*$")

	for constant_name: String in _all_codes():
		assert_not_null(
			upper_snake_pattern.search(constant_name), "%s ist nicht UPPER_SNAKE" % constant_name
		)


func test_recipe_codes_match_the_reference_project() -> void:
	# Neu statt RECIPE_LEVEL_TOO_LOW: Die Stationen haben kein Level mehr (Daniel, 06.12.2026).
	assert_eq(ErrorCodes.RECIPE_LOCKED, "RECIPE_LOCKED")
	assert_eq(ErrorCodes.RECIPE_MISSING_MATERIALS, "RECIPE_MISSING_MATERIALS")


func test_grid_codes_match_the_reference_project() -> void:
	assert_eq(ErrorCodes.GRID_OUT_OF_BOUNDS, "GRID_OUT_OF_BOUNDS")
	assert_eq(ErrorCodes.GRID_OVERLAP, "GRID_OVERLAP")
	assert_eq(ErrorCodes.GRID_NO_SPACE, "GRID_NO_SPACE")
	assert_eq(ErrorCodes.GRID_UNKNOWN_ITEM, "GRID_UNKNOWN_ITEM")
	assert_eq(ErrorCodes.GRID_DUPLICATE_INSTANCE, "GRID_DUPLICATE_INSTANCE")
	assert_eq(ErrorCodes.GRID_ITEM_NOT_FOUND, "GRID_ITEM_NOT_FOUND")


func test_smithing_codes_match_the_reference_project() -> void:
	assert_eq(ErrorCodes.SMITHING_UNKNOWN_RECIPE, "SMITHING_UNKNOWN_RECIPE")
	assert_eq(ErrorCodes.SMITHING_MISSING_MATERIALS, "SMITHING_MISSING_MATERIALS")
	assert_eq(ErrorCodes.SMITHING_STORAGE_FULL, "SMITHING_STORAGE_FULL")


func test_boss_loot_codes_match_the_reference_project() -> void:
	assert_eq(ErrorCodes.BOSS_LOOT_UNKNOWN_BOSS, "BOSS_LOOT_UNKNOWN_BOSS")
	assert_eq(ErrorCodes.BOSS_LOOT_ITEM_NOT_DROPPABLE, "BOSS_LOOT_ITEM_NOT_DROPPABLE")
	assert_eq(ErrorCodes.BOSS_LOOT_NO_STORAGE_SPACE, "BOSS_LOOT_NO_STORAGE_SPACE")


func test_the_boss_result_code_is_new() -> void:
	# In TheIdle schreibt der Server das Ergebnis (`reportBossEncounterResult`); hier bucht es
	# `GameState.record_boss_result` und lehnt einen unbekannten Boss ab.
	assert_eq(ErrorCodes.BOSS_RESULT_UNKNOWN_BOSS, "BOSS_RESULT_UNKNOWN_BOSS")
	# Neu (PRD Balancing-Leiter 7.1): eine Stufe, die der Boss nicht hat.
	assert_eq(ErrorCodes.BOSS_RESULT_INVALID_TIER, "BOSS_RESULT_INVALID_TIER")


func test_smelting_codes_are_new_and_few() -> void:
	# Freischaltung und Material nutzen RECIPE_LOCKED / RECIPE_MISSING_MATERIALS (Eligibility).
	assert_eq(ErrorCodes.SMELTING_UNKNOWN_RECIPE, "SMELTING_UNKNOWN_RECIPE")
	assert_eq(ErrorCodes.SMELTING_UNKNOWN_OUTPUT_ITEM, "SMELTING_UNKNOWN_OUTPUT_ITEM")
	assert_eq(ErrorCodes.SMELTING_INVENTORY_FULL, "SMELTING_INVENTORY_FULL")
	var smelting_codes: Array[String] = []
	for constant_name: String in _all_codes():
		if constant_name.begins_with("SMELTING_"):
			smelting_codes.append(constant_name)
	assert_eq(smelting_codes.size(), 3, "weitere SMELTING_*-Codes: %s" % [smelting_codes])


func test_save_codes_for_the_structure_match_the_reference_or_are_new() -> void:
	# Aus der Referenz (save-character, characterSave.ts), gleiche Bedeutung:
	assert_eq(ErrorCodes.UNKNOWN_SAVE_SCHEMA_VERSION, "UNKNOWN_SAVE_SCHEMA_VERSION")
	assert_eq(ErrorCodes.SAVE_INVALID_SKILL, "SAVE_INVALID_SKILL")
	assert_eq(ErrorCodes.SAVE_INVALID_ACCOUNT_STATS, "SAVE_INVALID_ACCOUNT_STATS")
	# Neu in 4b (die Referenz prüft die Form des Dokuments nicht, sie hat Typen):
	assert_eq(ErrorCodes.SAVE_INVALID_STRUCTURE, "SAVE_INVALID_STRUCTURE")
	assert_eq(ErrorCodes.SAVE_INVALID_BOSS_RECORDS, "SAVE_INVALID_BOSS_RECORDS")
	assert_eq(ErrorCodes.SAVE_INVALID_BOSS_LOOT_CLAIM_COUNT, "SAVE_INVALID_BOSS_LOOT_CLAIM_COUNT")


func test_save_codes_for_the_content_match_the_reference_or_are_new() -> void:
	# Aus der Referenz (save-character, findItemUpgradesPatchViolation), gleiche Bedeutung:
	assert_eq(ErrorCodes.SAVE_UNKNOWN_ITEM, "SAVE_UNKNOWN_ITEM")
	assert_eq(ErrorCodes.SAVE_INVALID_ITEM_UPGRADES, "SAVE_INVALID_ITEM_UPGRADES")
	assert_eq(ErrorCodes.SAVE_ITEM_UPGRADES_UNKNOWN_INSTANCE, "SAVE_ITEM_UPGRADES_UNKNOWN_INSTANCE")
	assert_eq(ErrorCodes.SAVE_ITEM_UPGRADE_LEVEL_TOO_HIGH, "SAVE_ITEM_UPGRADE_LEVEL_TOO_HIGH")
	# Neu in 4b:
	assert_eq(ErrorCodes.SAVE_CONTAINER_REJECTS_ITEM, "SAVE_CONTAINER_REJECTS_ITEM")
	assert_eq(ErrorCodes.SAVE_INVALID_STACK_COUNT, "SAVE_INVALID_STACK_COUNT")
	assert_eq(ErrorCodes.SAVE_BAG_CONTENTS_UNKNOWN_BAG, "SAVE_BAG_CONTENTS_UNKNOWN_BAG")
	assert_eq(ErrorCodes.SAVE_INSTANCE_ID_NOT_ISSUED, "SAVE_INSTANCE_ID_NOT_ISSUED")


func test_save_file_codes_are_new() -> void:
	# Die Referenz speichert über Supabase; hier gibt es eine Datei (LocalFileSaveRepository).
	assert_eq(ErrorCodes.SAVE_FILE_CORRUPT, "SAVE_FILE_CORRUPT")
	assert_eq(ErrorCodes.SAVE_READ_FAILED, "SAVE_READ_FAILED")
	assert_eq(ErrorCodes.SAVE_WRITE_FAILED, "SAVE_WRITE_FAILED")
	assert_eq(ErrorCodes.SAVE_NO_LOAD_FAILURE, "SAVE_NO_LOAD_FAILURE")


func test_game_state_code_replaces_the_no_character_codes_of_the_reference() -> void:
	assert_eq(ErrorCodes.GAME_STATE_NOT_LOADED, "GAME_STATE_NOT_LOADED")


func test_item_upgrade_codes_match_the_reference_project() -> void:
	assert_eq(ErrorCodes.ITEM_UPGRADE_UNKNOWN_INSTANCE, "ITEM_UPGRADE_UNKNOWN_INSTANCE")
	assert_eq(ErrorCodes.ITEM_UPGRADE_NOT_UPGRADABLE, "ITEM_UPGRADE_NOT_UPGRADABLE")
	assert_eq(ErrorCodes.ITEM_UPGRADE_MAX_LEVEL, "ITEM_UPGRADE_MAX_LEVEL")
	assert_eq(ErrorCodes.ITEM_UPGRADE_MISSING_MATERIALS, "ITEM_UPGRADE_MISSING_MATERIALS")


func test_the_destroy_code_is_its_name() -> void:
	assert_eq(ErrorCodes.ITEM_DESTROY_UNKNOWN_INSTANCE, "ITEM_DESTROY_UNKNOWN_INSTANCE")
