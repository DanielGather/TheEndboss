extends GameStateTestCase

# Neu (PRD Zauber, Auslöser, Runenwörter 6.2, Etappe 14): Entdecken über den `GameState`. Ein Wort,
# das beim Einsetzen der Runen im Stab entsteht, wird bekannt und gemeldet
# (`rune_words_discovered`); ebenso eins, das beim Laden schon im Stab steht. Eine Runentafel lesen
# (fester Seed) verrät ein unbekanntes Wort; der erste Sieg über den Archivar legt eine Tafel ab.

const STAFF: String = "word-staff"


func _with_word_staff(save_data: SaveData, supports: Array[StringName] = []) -> SaveData:
	var addition := save_data.holdings.add_equipment_to_storage(
		"deathknight_rune_staff", STAFF, ErrorCodes.GRID_NO_SPACE, "", game_content
	)
	var rune_set := StaffRuneSet.create(&"fireball")
	for slot_index in supports.size():
		rune_set = rune_set.with_support(slot_index, SocketedRune.create(supports[slot_index], 1))
	save_data = save_data.with_holdings((addition as HoldingsAddition).holdings)
	return save_data.with_meta_progression(
		save_data.meta_progression.with_staff_runes(
			StaffRunes.create({STAFF: rune_set} as Dictionary[String, StaffRuneSet])
		)
	)


func _tablet_id() -> String:
	return game_content.runes.words.tablet.item_id


func test_socketing_the_runes_of_a_word_discovers_it_once() -> void:
	start_with(
		_with_word_staff(
			character_with_inventory(
				{"rune_multi_projectile_1": 1, "rune_rapid_fire_1": 1} as Dictionary[String, int]
			)
		)
	)
	watch_signals(game_state)

	assert_true(game_state.insert_rune(STAFF, "rune_multi_projectile_1", 0).is_ok)
	assert_signal_not_emitted(game_state, "rune_words_discovered")
	assert_true(game_state.insert_rune(STAFF, "rune_rapid_fire_1", 1).is_ok)

	assert_signal_emitted_with_parameters(
		game_state, "rune_words_discovered", [[&"barrage"] as Array[StringName]]
	)
	assert_eq(game_state.get_known_rune_word_ids(), PackedStringArray(["barrage"]))
	assert_eq(game_state.save_data.meta_progression.known_rune_word_ids.size(), 1)


func test_a_word_already_in_a_staff_is_known_after_loading() -> void:
	start_with(
		_with_word_staff(character_with_inventory({}), [&"seeking", &"pierce"] as Array[StringName])
	)

	assert_eq(game_state.get_known_rune_word_ids(), PackedStringArray(["hunter"]))


func test_reading_a_tablet_reveals_a_word_and_saves() -> void:
	start_with(character_with_inventory({_tablet_id(): 1} as Dictionary[String, int]))
	game_state.tablet_rng.seed = 41
	var reference := RandomNumberGenerator.new()
	reference.seed = 41
	var words := game_content.runes.words.words
	var expected := words[reference.randi_range(0, words.size() - 1)]
	repository.saved_documents.clear()
	watch_signals(game_state)

	var read := game_state.read_rune_tablet()

	assert_true(read.is_ok, read.message)
	assert_eq((read as RuneTabletRead).word, expected)
	assert_eq(game_state.get_known_rune_word_ids(), PackedStringArray([String(expected.id)]))
	assert_eq(game_state.save_data.holdings.count_of(_tablet_id()), 0)
	assert_signal_emitted(game_state, "rune_words_discovered")
	assert_saved_once()


func test_with_every_word_known_the_tablet_stays() -> void:
	var save_data := character_with_inventory({_tablet_id(): 1} as Dictionary[String, int])
	var known := PackedStringArray()
	for word in game_content.runes.words.words:
		known.append(String(word.id))
	save_data = save_data.with_meta_progression(
		save_data.meta_progression.with_known_rune_words(known)
	)
	start_with(save_data)
	assert_false(game_state.has_unknown_rune_words())
	var before := game_state.save_data
	repository.saved_documents.clear()
	watch_signals(game_state)

	assert_rejected_without_effect(
		game_state.read_rune_tablet(), ErrorCodes.RUNE_TABLET_NOTHING_TO_REVEAL, before
	)
	assert_eq(game_state.save_data.holdings.count_of(_tablet_id()), 1)


func test_a_real_victory_over_the_archivist_gives_a_tablet_with_a_hint() -> void:
	start_with(character_with_inventory({}))
	var archivist := game_content.get_boss_encounter("archivist")
	var tier := 1 if archivist.tiers == null else archivist.tiers.get_tier_count()
	assert_true(game_state.record_boss_result("archivist", true, 60000, 1, "0.1.8", tier).is_ok)
	repository.saved_documents.clear()

	var tablet_grant := game_state.grant_owed_rune_tablets()

	assert_eq(tablet_grant.granted_count, 1)
	assert_string_contains(tablet_grant.describe(game_content), "Runentafel")
	assert_eq(game_state.save_data.holdings.count_of(_tablet_id()), 1)
	assert_saved_once()
	assert_eq(game_state.grant_owed_rune_tablets().granted_count, 0, "nur beim ersten Sieg")


func test_tablets_known_words_and_the_archivist_marker_survive_the_file() -> void:
	var save_data := character_with_inventory({_tablet_id(): 2} as Dictionary[String, int])
	var records := save_data.boss_records.duplicate()
	records["archivist"] = BossRecord.create(1, 1, 60000, 1, "0.1.8", 1)
	save_data = save_data.with_boss_records(records)
	start_with(save_data)
	assert_eq(game_state.save_data.holdings.count_of(_tablet_id()), 3)

	var loaded := SaveData.from_dict(
		SaveFixture.through_json(game_state.save_data.to_dict()), game_content
	)

	assert_true(loaded.is_ok, loaded.message)
	var reloaded := (loaded as LoadedSave).save_data
	assert_eq(reloaded.holdings.count_of(_tablet_id()), 3)
	start_with(reloaded)
	assert_eq(game_state.save_data.holdings.count_of(_tablet_id()), 3, "kein zweites Mal")


func test_loading_after_a_victory_over_the_archivist_gives_one_tablet() -> void:
	var save_data := character_with_inventory({})
	var records := save_data.boss_records.duplicate()
	records["archivist"] = BossRecord.create(1, 1, 60000, 1, "0.1.8", 1)
	start_with(save_data.with_boss_records(records))

	assert_eq(game_state.save_data.holdings.count_of(_tablet_id()), 1)
	start_with(game_state.save_data)
	assert_eq(game_state.save_data.holdings.count_of(_tablet_id()), 1, "nur einmal")
	assert_true(game_state.has_unknown_rune_words())
