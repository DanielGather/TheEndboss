extends UiStateTestCase

# Neu (PRD Stäbe/Runen/Passivbaum 4.1, Etappe 3): Ohne Stab mit Fertigkeits-Rune im aktiven Raster
# startet kein Boss-Kampf. Der Knopf im Detailfenster ist gesperrt, der Grund steht darüber.

const BossSelectPanelScene = preload("res://src/features/boss_arena/boss_select_panel.tscn")
const REASON: String = "Lege einen Stab mit einer Fertigkeits-Rune ins aktive Raster."


func _open_first_boss() -> BossDetailWindow:
	var panel := add_child_autofree(BossSelectPanelScene.instantiate()) as BossSelectPanel
	panel.get_tiles()[0].activated.emit()
	return panel.get_detail_window()


func test_without_a_staff_the_fight_cannot_begin_and_the_window_says_why() -> void:
	start_game_with(SaveData.create_new(game_content))

	var window := _open_first_boss()

	assert_true(window.is_open())
	assert_true(window.get_fight_button().disabled)
	assert_eq(window.get_start_block_text(), REASON)
	assert_eq(window.get_fight_button().tooltip_text, REASON)


func test_with_a_staff_and_its_skill_rune_the_fight_can_begin() -> void:
	start_game_with(SaveFixture.with_staff(SaveData.create_new(game_content), game_content))

	var window := _open_first_boss()

	assert_false(window.get_fight_button().disabled)
	assert_eq(window.get_start_block_text(), "")


func test_laying_the_staff_into_the_active_grid_frees_the_fight() -> void:
	var storage: Array[GridItemEntry] = [GridItemEntry.create("staff-1", "novice_staff", 0, 0, 0)]
	var save_data := SaveData.create_new(game_content).with_storage_grid(storage)
	var rune_sets: Dictionary[String, StaffRuneSet] = {"staff-1": StaffRuneSet.create(&"fireball")}
	start_game_with(
		save_data.with_meta_progression(
			save_data.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
		)
	)
	var window := _open_first_boss()
	assert_true(window.get_fight_button().disabled)

	GameState.move_grid_item(
		GridMove.create("staff-1", GridLayouts.GridName.ACTIVE, GridPlacement.create(0, 0, 0))
	)

	assert_false(window.get_fight_button().disabled, "das Fenster frischt sich auf")
