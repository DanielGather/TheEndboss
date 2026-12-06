extends SaveReaderTestCase

# Neu, ohne TS-Vorlage (Beschluss 7): In TheIdle prüft nur der Server (`save-character`) die Form
# eines Patches; `migrateCharacterSaveData` vertraut dem Dokument. Hier liest `SaveDictReader` ein
# untypisiertes Dokument (aus der Datei) und wandelt es sofort in typisierte Klassen um. Er prüft
# Typen, Pflichtfelder (kein fehlendes, kein unbekanntes Feld), ganze Zahlen und Wertebereiche, die
# ohne Inhalt prüfbar sind. Was `GameContent` braucht (Items, Level-Obergrenze, Upgrades,
# Instanz-IDs), prüft `SaveContentCheck` (test_save_data_content.gd, test_save_data_grids.gd).
#
# Diese Datei: das Dokument als Ganzes, die Version und die Skills. Raster und Zähler:
# test_save_dict_reader_grids.gd und test_save_dict_reader_values.gd.


func test_a_valid_document_is_read_into_typed_classes() -> void:
	var save_data := assert_loaded(read_structure(SaveFixture.rich_document()))

	assert_eq(save_data.skills.smelting.level, 3)
	assert_eq(save_data.skills.smelting.xp, 150)
	assert_eq(save_data.skills.smithing.level, 2)
	assert_eq(save_data.skills.smithing.xp, 70)
	assert_eq(save_data.holdings.count_of("raw_ore_copper"), 12)
	assert_eq(save_data.holdings.count_of("ingot_copper"), 4)
	assert_eq(save_data.holdings.next_stack_number, 2)
	assert_eq(GridFixture.describe(save_data.active_grid), ["crafted-0:iron_hat@0,0/0"])
	assert_eq(save_data.storage_grid.size(), 5)
	assert_eq(save_data.account_stats.equipment_crafted_count, 2)
	assert_eq(save_data.account_stats.total_damage_dealt, 480.5)
	assert_eq(save_data.account_stats.dungeon_kill_count, 17)
	assert_eq(save_data.item_upgrades, {"crafted-0": 2, "boss-loot-0": 1})
	assert_eq(save_data.boss_records["warlock"].attempts, 5)
	assert_eq(save_data.boss_records["warlock"].wins, 2)
	assert_eq(save_data.boss_loot_claim_count, 1)


func test_numbers_from_a_json_file_are_floats_and_whole_ones_are_read_as_integers() -> void:
	var document: Variant = SaveFixture.through_json(SaveFixture.rich_document())
	# Beweis, dass der Test etwas prüft: Nach dem JSON sind die Zahlen wirklich Fließkommazahlen.
	assert_eq(typeof(document["skills"]["smelting"]["level"]), TYPE_FLOAT)

	var save_data := assert_loaded(read_structure(document))

	assert_eq(typeof(save_data.skills.smelting.level), TYPE_INT)
	assert_eq(save_data.skills.smelting.level, 3)
	assert_eq(save_data.holdings.count_of("raw_ore_copper"), 12)
	assert_eq(save_data.storage_grid[2].column, 4)
	assert_eq(save_data.boss_loot_claim_count, 1)


func test_a_document_that_is_not_a_dictionary_is_rejected() -> void:
	for not_a_document: Variant in [[], "text", 3, null]:
		var outcome := read_structure(not_a_document)

		assert_rejected(outcome, ErrorCodes.SAVE_INVALID_STRUCTURE, "kein Objekt")


func test_a_document_without_a_schema_version_is_an_unknown_schema_version() -> void:
	var document := SaveFixture.rich_document()
	document.erase("schema_version")

	assert_rejected(
		read_structure(document), ErrorCodes.UNKNOWN_SAVE_SCHEMA_VERSION, "schema_version"
	)


func test_a_schema_version_other_than_the_current_one_is_rejected() -> void:
	# `SaveMigration` hebt nur Versionen ab `OLDEST_UPGRADABLE_VERSION` an (06.12.2026); der Leser
	# selbst nimmt nur die aktuelle.
	var too_old := SaveMigration.OLDEST_UPGRADABLE_VERSION - 1
	for wrong_version: Variant in [
		0, 1, too_old, SaveData.SCHEMA_VERSION + 1, 99, 100, "23", 1.5, null
	]:
		var document := SaveFixture.rich_document()
		document["schema_version"] = wrong_version

		var outcome := read_structure(document)

		assert_rejected(outcome, ErrorCodes.UNKNOWN_SAVE_SCHEMA_VERSION, "Schema")


func test_the_schema_version_is_checked_before_the_rest_of_the_document() -> void:
	# Ein Dokument einer anderen Version hat eine andere Form: Die Version ist der Grund.
	var future_document := {"schema_version": 99, "something_new": []}

	assert_rejected(read_structure(future_document), ErrorCodes.UNKNOWN_SAVE_SCHEMA_VERSION, "99")


func test_a_missing_top_level_field_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document.erase("bag_contents")

	assert_rejected(read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "bag_contents")


func test_an_unknown_top_level_field_is_rejected() -> void:
	# Ein Feld der alten Schemas (z. B. talents) würde beim nächsten Speichern still verschwinden.
	var document := SaveFixture.rich_document()
	document["talents"] = {}

	assert_rejected(read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "talents")


func test_a_missing_skill_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["skills"].erase("smithing")

	assert_rejected(read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "smithing")


func test_a_skill_of_the_old_schema_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["skills"]["woodcutting"] = {"level": 1, "xp": 0}

	assert_rejected(read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "woodcutting")


func test_skills_that_are_not_a_dictionary_are_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["skills"] = [1, 2]

	assert_rejected(read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "skills")


func test_a_skill_field_that_is_not_a_number_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["skills"]["smelting"]["level"] = "3"

	assert_rejected(
		read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "skills.smelting.level"
	)


func test_a_skill_field_that_is_not_a_whole_number_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["skills"]["smithing"]["xp"] = 70.5

	assert_rejected(
		read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "skills.smithing.xp"
	)


func test_a_skill_with_an_extra_field_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["skills"]["smelting"]["talent_points"] = 1

	assert_rejected(read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "talent_points")


func test_a_whole_number_too_large_to_be_exact_is_rejected() -> void:
	# Ab 2 hoch 53 stellt ein Fließkommawert (JSON) nicht mehr jede ganze Zahl genau dar.
	var document := SaveFixture.rich_document()
	document["skills"]["smelting"]["xp"] = 1.0e300

	assert_rejected(
		read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "skills.smelting.xp"
	)


func test_the_largest_exact_whole_number_is_accepted() -> void:
	var document := SaveFixture.rich_document()
	document["skills"]["smelting"]["xp"] = 9007199254740992.0

	var save_data := assert_loaded(read_structure(document))

	assert_eq(save_data.skills.smelting.xp, 9007199254740992)
