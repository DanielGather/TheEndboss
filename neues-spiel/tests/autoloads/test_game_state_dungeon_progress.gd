extends GameStateTestCase

# Neu (PRD_Dungeon_Skalierung 13): `record_dungeon_result` bucht das Ergebnis eines Dungeon-Laufs
# auf den Fortschritt und speichert (Laufende).

var _dungeon: DungeonDef


func before_each() -> void:
	super.before_each()
	_dungeon = DungeonConfigFixture.build_dungeon("crypt")


func test_a_cleared_run_books_the_tier_and_saves() -> void:
	start_with(SaveData.create_new(game_content))

	var outcome := game_state.record_dungeon_result(_dungeon, 1, true)

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])
	assert_eq(game_state.save_data.dungeon_progress["crypt"].highest_cleared_tier, 1)
	assert_saved_once()


func test_a_lost_run_only_remembers_the_selected_tier() -> void:
	start_with(SaveData.create_new(game_content))
	game_state.record_dungeon_result(_dungeon, 1, true)

	game_state.record_dungeon_result(_dungeon, 2, false)

	assert_eq(game_state.save_data.dungeon_progress["crypt"].highest_cleared_tier, 1)
	assert_eq(game_state.save_data.dungeon_progress["crypt"].last_selected_tier, 2)


func test_the_progress_is_part_of_the_saved_document() -> void:
	start_with(SaveData.create_new(game_content))

	game_state.record_dungeon_result(_dungeon, 3, true)

	var document: Dictionary = repository.saved_documents[0]
	assert_eq(document["dungeon_progress"]["crypt"]["highest_cleared_tier"], 3)
