extends SaveReaderTestCase

# Neu, ohne TS-Vorlage: Der Leser (`SaveDictReader`) prüft die Zähler und die Wertebereiche, die
# ohne Inhalt prüfbar sind. Die Codes stammen, wo die Bedeutung gleich ist, aus der Referenz
# (`save-character`): SAVE_INVALID_SKILL (ungültiges Level/XP), SAVE_INVALID_ACCOUNT_STATS (Zähler
# nicht negativ). `SAVE_INVALID_BOSS_RECORDS` und `SAVE_INVALID_BOSS_LOOT_CLAIM_COUNT` sind neu
# (die Felder gibt es dort nicht). Ein Wert, der keine Zahl ist, bleibt ein Strukturfehler
# (SAVE_INVALID_STRUCTURE).

# skills


func test_a_skill_level_below_1_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["skills"]["smelting"]["level"] = 0

	assert_rejected(read_structure(document), ErrorCodes.SAVE_INVALID_SKILL, "skills.smelting")


func test_negative_skill_xp_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["skills"]["smithing"]["xp"] = -1

	assert_rejected(read_structure(document), ErrorCodes.SAVE_INVALID_SKILL, "skills.smithing")


func test_level_1_with_0_xp_is_valid() -> void:
	var document := SaveFixture.rich_document()
	document["skills"]["smelting"] = {"level": 1, "xp": 0}

	var save_data := assert_loaded(read_structure(document))

	assert_eq(save_data.skills.smelting.level, 1)
	assert_eq(save_data.skills.smelting.xp, 0)


# account_stats


func test_account_stats_without_a_counter_are_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["account_stats"].erase("dungeon_kill_count")

	assert_rejected(
		read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "dungeon_kill_count"
	)


func test_account_stats_that_are_not_a_dictionary_are_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["account_stats"] = 5

	assert_rejected(read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "account_stats")


func test_a_negative_equipment_crafted_count_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["account_stats"]["equipment_crafted_count"] = -1

	assert_rejected(
		read_structure(document), ErrorCodes.SAVE_INVALID_ACCOUNT_STATS, "equipment_crafted_count"
	)


func test_a_negative_damage_total_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["account_stats"]["total_damage_dealt"] = -0.5

	assert_rejected(
		read_structure(document), ErrorCodes.SAVE_INVALID_ACCOUNT_STATS, "total_damage_dealt"
	)


func test_a_negative_kill_count_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["account_stats"]["dungeon_kill_count"] = -4

	assert_rejected(
		read_structure(document), ErrorCodes.SAVE_INVALID_ACCOUNT_STATS, "dungeon_kill_count"
	)


func test_a_damage_total_that_is_not_finite_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["account_stats"]["total_damage_dealt"] = INF

	assert_rejected(
		read_structure(document), ErrorCodes.SAVE_INVALID_ACCOUNT_STATS, "total_damage_dealt"
	)


func test_a_damage_total_may_be_a_fraction_or_a_whole_number() -> void:
	for damage_total: float in [0.0, 12.0, 250.75]:
		var document := SaveFixture.rich_document()
		document["account_stats"]["total_damage_dealt"] = damage_total

		var save_data := assert_loaded(read_structure(document))

		assert_eq(save_data.account_stats.total_damage_dealt, damage_total)


# boss_records


func test_boss_records_that_are_not_a_dictionary_are_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["boss_records"] = []

	assert_rejected(read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "boss_records")


func test_a_boss_record_without_wins_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["boss_records"]["warlock"].erase("wins")

	assert_rejected(
		read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "boss_records.warlock"
	)


func test_a_boss_record_with_more_wins_than_attempts_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["boss_records"]["warlock"] = {
		"attempts": 2,
		"wins": 3,
		"best_time_ms": 1000,
		"best_time_at_unix": 1,
		"best_time_build": "0.1.0",
		"highest_cleared_tier": 0,
	}

	assert_rejected(
		read_structure(document), ErrorCodes.SAVE_INVALID_BOSS_RECORDS, "boss_records.warlock"
	)


func test_a_boss_record_with_negative_numbers_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["boss_records"]["warlock"] = {
		"attempts": 3,
		"wins": -1,
		"best_time_ms": -1,
		"best_time_at_unix": 0,
		"best_time_build": "",
		"highest_cleared_tier": 0,
	}

	assert_rejected(
		read_structure(document), ErrorCodes.SAVE_INVALID_BOSS_RECORDS, "boss_records.warlock"
	)


func test_a_boss_record_with_as_many_wins_as_attempts_is_valid() -> void:
	var document := SaveFixture.rich_document()
	document["boss_records"]["warlock"] = {
		"attempts": 4,
		"wins": 4,
		"best_time_ms": 1000,
		"best_time_at_unix": 1,
		"best_time_build": "0.1.0",
		"highest_cleared_tier": 0,
	}

	var save_data := assert_loaded(read_structure(document))

	assert_eq(save_data.boss_records["warlock"].attempts, 4)
	assert_eq(save_data.boss_records["warlock"].wins, 4)


# boss_loot_claim_count


func test_a_boss_loot_claim_count_that_is_not_a_number_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["boss_loot_claim_count"] = "1"

	assert_rejected(
		read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "boss_loot_claim_count"
	)


func test_a_negative_boss_loot_claim_count_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["boss_loot_claim_count"] = -1

	assert_rejected(
		read_structure(document),
		ErrorCodes.SAVE_INVALID_BOSS_LOOT_CLAIM_COUNT,
		"boss_loot_claim_count"
	)


func test_the_first_problem_in_the_order_of_the_document_is_reported() -> void:
	var document := SaveFixture.rich_document()
	document["skills"]["smelting"]["level"] = 0
	document["boss_loot_claim_count"] = -1

	assert_rejected(read_structure(document), ErrorCodes.SAVE_INVALID_SKILL, "skills.smelting")
