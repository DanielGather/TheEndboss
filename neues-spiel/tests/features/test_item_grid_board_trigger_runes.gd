extends ItemGridBoardTestCase

# Neu (PRD Zauber, Auslöser, Runenwörter 5.3, Etappe 9): Ein Stapel Auslöser-Runen liegt im Lager
# wie andere Runen; das Raster zeigt ihn mit Anzahl, ohne Fehler.

const TRIGGER_ITEM: String = "rune_trigger_crit_2"


func test_a_trigger_rune_stack_shows_up_in_the_storage() -> void:
	start_game_with(
		SaveFixture.with_materials(
			SaveData.create_new(game_content), {TRIGGER_ITEM: 2}, game_content
		)
	)
	var stack_id := ""
	for entry in GameState.save_data.holdings.get_all_entries():
		if entry.item_id == TRIGGER_ITEM:
			stack_id = entry.instance_id

	var view := view_of(build_board(GridLayouts.GridName.STORAGE), stack_id)

	assert_ne(stack_id, "")
	assert_not_null(view)
	assert_eq(view.get_item().id, TRIGGER_ITEM)
