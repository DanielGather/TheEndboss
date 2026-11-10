extends ItemGridBoardTestCase

# Neu, ohne TS-Vorlage (PRD Sound-System 4): Ein gültiges Ablegen im Raster löst `UI_ITEM_PLACED`
# aus, ein abgelehntes `UI_DENY` (die Entscheidung trifft die Domain, siehe
# test_item_grid_board_drop.gd).


func before_each() -> void:
	super.before_each()
	AudioTestHelper.install_probe([SoundEvent.Id.UI_ITEM_PLACED, SoundEvent.Id.UI_DENY])


func after_each() -> void:
	AudioTestHelper.restore()


func test_a_valid_drop_plays_item_placed() -> void:
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	board._drop_data(starter_hat_pointer_at(2, 2), drag_data_of(STARTER_HAT))

	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.UI_ITEM_PLACED), 1)
	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.UI_DENY), 0)


func test_a_refused_drop_plays_deny() -> void:
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	board._drop_data(starter_hat_pointer_at(1, 1), drag_data_of(STARTER_HAT))

	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.UI_DENY), 1)
	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.UI_ITEM_PLACED), 0)
