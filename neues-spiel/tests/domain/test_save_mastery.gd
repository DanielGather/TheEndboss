extends SaveReaderTestCase

# Neu (PRD Feuerball-Talentbaum 7): der Fortschritt der Talentbäume im Spielstand (Schema 11), die
# Migration von Version 10 und die Ablehnung kaputter Einträge.


func _save_with_mastery() -> SaveData:
	var mastery: Dictionary[StringName, AbilityMasteryProgress] = {
		&"fireball": AbilityMasteryProgress.create(&"fireball", 1250, [1, -1] as Array[int])
	}
	return SaveFixture.rich_save().with_ability_mastery(mastery)


func _document_with_entry(entry: Variant) -> Dictionary:
	var document := SaveFixture.rich_document()
	document["ability_mastery"] = {"fireball": entry}
	return document


func test_the_mastery_survives_saving_and_loading_through_json() -> void:
	var document: Variant = SaveFixture.through_json(_save_with_mastery().to_dict())

	var loaded := assert_loaded(read_document(document))

	var progress: AbilityMasteryProgress = loaded.ability_mastery[&"fireball"]
	assert_eq(progress.ability_id, &"fireball")
	assert_eq(progress.total_kills, 1250)
	assert_eq(progress.chosen_option_indices, [1, -1] as Array[int])


func test_a_new_game_has_no_mastery() -> void:
	var save_data := SaveData.create_new(SaveFixture.load_content())

	assert_eq(save_data.ability_mastery, {} as Dictionary[StringName, AbilityMasteryProgress])
	assert_eq(save_data.to_dict()["ability_mastery"], {})


func test_a_version_10_document_gets_an_empty_mastery() -> void:
	var document := SaveFixture.rich_document()
	document["schema_version"] = 10
	document.erase("ability_mastery")

	var upgraded: Dictionary = SaveMigration.upgrade(document)
	var loaded := assert_loaded(read_document(document))

	assert_eq(
		upgraded["schema_version"], SaveData.SCHEMA_VERSION, "über 11 bis zur aktuellen Version"
	)
	assert_eq(upgraded["ability_mastery"], {})
	assert_eq(SaveMigration.upgrade(upgraded), upgraded, "idempotent")
	assert_eq(loaded.ability_mastery, {} as Dictionary[StringName, AbilityMasteryProgress])


func test_a_version_23_document_gets_the_new_ranks_without_a_choice() -> void:
	var document := _document_with_entry({"total_kills": 9000, "chosen_option_index": [0, 1, 0, 2]})
	document["schema_version"] = 23

	var loaded := assert_loaded(read_document(document))

	var progress: AbilityMasteryProgress = loaded.ability_mastery[&"fireball"]
	assert_eq(progress.chosen_option_indices, [0, 1, -1, 0, -1, 2] as Array[int])
	assert_eq(progress.total_kills, 9000)


func test_the_new_rank_leaves_a_short_choice_alone() -> void:
	var document := _document_with_entry({"total_kills": 1500, "chosen_option_index": [0, 1]})
	document["schema_version"] = 23

	var loaded := assert_loaded(read_document(document))

	assert_eq(loaded.ability_mastery[&"fireball"].chosen_option_indices, [0, 1] as Array[int])


func test_negative_kills_are_rejected() -> void:
	var document := _document_with_entry({"total_kills": -1, "chosen_option_index": []})

	assert_rejected(
		read_structure(document), ErrorCodes.SAVE_INVALID_ABILITY_MASTERY, "total_kills"
	)


func test_a_choice_below_minus_one_is_rejected() -> void:
	var document := _document_with_entry({"total_kills": 5, "chosen_option_index": [0, -2]})

	assert_rejected(
		read_structure(document), ErrorCodes.SAVE_INVALID_ABILITY_MASTERY, "chosen_option_index"
	)


func test_a_broken_entry_is_a_structure_error() -> void:
	assert_rejected(
		read_structure(_document_with_entry({"total_kills": 5})),
		ErrorCodes.SAVE_INVALID_STRUCTURE,
		"chosen_option_index"
	)
	assert_rejected(
		read_structure(_document_with_entry({"total_kills": 5, "chosen_option_index": "x"})),
		ErrorCodes.SAVE_INVALID_STRUCTURE,
		"keine Liste"
	)
	assert_rejected(
		read_structure(_document_with_entry({"total_kills": 5, "chosen_option_index": [0.5]})),
		ErrorCodes.SAVE_INVALID_STRUCTURE,
		"keine ganze Zahl"
	)


func test_a_restart_keeping_the_records_keeps_the_mastery() -> void:
	var restarted := _save_with_mastery().restarted_keeping_records(SaveFixture.load_content())

	assert_eq(restarted.ability_mastery[&"fireball"].total_kills, 1250)


func test_every_other_change_keeps_the_mastery() -> void:
	var save_data := _save_with_mastery()

	var changed := save_data.with_boss_loot_claim_count(7).with_skills(save_data.skills)

	assert_same(changed.ability_mastery, save_data.ability_mastery)
