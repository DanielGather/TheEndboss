extends SaveReaderTestCase

# Neu (PRD Zauber, Auslöser, Runenwörter 6.2, Etappe 14): Schema 34. Die bekannten Runenwörter
# stehen in `meta_progression.known_rune_words`. Ein Spielstand der Version 33 lädt ohne bekannte
# Wörter (ein Wort, das schon im Stab steht, entdeckt der `GameState` beim Laden). Beide Resets
# leeren sie wie die Funde.


func _version_33_document() -> Dictionary:
	var document := SaveFixture.rich_document()
	(document["meta_progression"] as Dictionary).erase("known_rune_words")
	document["schema_version"] = 33
	return document


func test_the_schema_is_version_34() -> void:
	assert_eq(SaveData.SCHEMA_VERSION, 34)
	assert_eq(SaveFixture.rich_document()["schema_version"], 34)


func test_a_version_33_document_starts_without_known_words() -> void:
	var old_document := _version_33_document()

	var upgraded: Dictionary = SaveMigration.upgrade(old_document)
	var loaded := assert_loaded(read_document(SaveFixture.through_json(old_document)))

	assert_eq(upgraded["schema_version"], 34)
	assert_eq(upgraded["meta_progression"]["known_rune_words"], [])
	assert_eq(loaded.meta_progression.known_rune_word_ids, PackedStringArray())
	assert_false(old_document["meta_progression"].has("known_rune_words"), "Original bleibt")


func test_known_words_survive_the_file() -> void:
	var save_data := SaveFixture.rich_save()
	save_data = save_data.with_meta_progression(
		save_data.meta_progression.with_known_rune_words(PackedStringArray(["barrage", "hunter"]))
	)

	var loaded := assert_loaded(read_document(SaveFixture.through_json(save_data.to_dict())))

	assert_eq(loaded.meta_progression.known_rune_word_ids, PackedStringArray(["barrage", "hunter"]))


func test_other_changes_keep_the_known_words() -> void:
	var meta := MetaProgressionState.create_empty().with_known_rune_words(
		PackedStringArray(["barrage"])
	)

	assert_eq(meta.with_kill_count(5).known_rune_word_ids, PackedStringArray(["barrage"]))
	assert_eq(
		meta.with_found_items(PackedStringArray(["x"])).known_rune_word_ids,
		PackedStringArray(["barrage"])
	)


func test_a_document_without_the_field_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	(document["meta_progression"] as Dictionary).erase("known_rune_words")

	assert_false(read_structure(document).is_ok)


func test_both_resets_forget_the_known_words_like_the_finds() -> void:
	var meta := MetaProgressionState.create_empty().with_known_rune_words(
		PackedStringArray(["barrage"])
	)
	var config := MetaProgressionResetConfig.new()
	config.level_survives_soft_reset = true
	config.level_survives_hard_reset = true

	assert_eq(
		MetaProgressionReset.on_soft_reset(meta, config).known_rune_word_ids, PackedStringArray()
	)
	assert_eq(
		MetaProgressionReset.on_hard_reset(meta, config).known_rune_word_ids, PackedStringArray()
	)
