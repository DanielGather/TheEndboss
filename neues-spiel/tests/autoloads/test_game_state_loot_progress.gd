extends GameStateTestCase

# PRD_Beute_Fortschrittskette 5 und 6 im Spielzustand: Die Zähler des Pech-Ausgleichs werden nach
# einem Lauf gespeichert, und das erste Eisenerz meldet einmal je Spielstand den Hinweis aus der
# `LootFeedbackConfig` (echter Inhalt: Eisenerz, Text des PRD).

const IRON: String = "raw_ore_iron"


func _hint_text() -> String:
	return game_content.loot_feedback.first_iron_hint_text


func test_the_pity_counters_are_saved() -> void:
	start_with(SaveData.create_new(game_content))

	var outcome := game_state.record_loot_pity({"crypt_iron_elite": 12} as Dictionary[String, int])

	assert_true(outcome.is_ok)
	assert_eq(
		game_state.get_meta_progression().loot_pity,
		{"crypt_iron_elite": 12} as Dictionary[String, int]
	)
	assert_eq(repository.saved_documents.size(), 1, "gespeichert")


func test_the_first_iron_ore_gives_the_hint_once() -> void:
	start_with(SaveData.create_new(game_content))

	var first := game_state.note_first_iron({IRON: 2, "ingot_copper": 5} as Dictionary[String, int])
	var second := game_state.note_first_iron({IRON: 1} as Dictionary[String, int])

	assert_eq(first, _hint_text())
	assert_eq(second, "", "nur beim ersten Mal")
	assert_true(game_state.get_meta_progression().first_iron_found)
	assert_eq(repository.saved_documents.size(), 1, "einmal gespeichert")


func test_loot_without_iron_gives_no_hint_and_saves_nothing() -> void:
	start_with(SaveData.create_new(game_content))

	var hint := game_state.note_first_iron({"ingot_copper": 5} as Dictionary[String, int])

	assert_eq(hint, "")
	assert_false(game_state.get_meta_progression().first_iron_found)
	assert_eq(repository.saved_documents.size(), 0)


func test_without_a_game_there_is_no_hint() -> void:
	assert_eq(game_state.note_first_iron({IRON: 1} as Dictionary[String, int]), "")
	assert_false(game_state.record_loot_pity({} as Dictionary[String, int]).is_ok)
