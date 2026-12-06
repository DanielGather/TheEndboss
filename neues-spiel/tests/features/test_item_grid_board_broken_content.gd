extends UiStateTestCase

# Neu, ohne TS-Vorlage: In TheIdle zeichnet `GridItem` ein Item ohne Form nicht (`return null`).
# Hier ist ein Ausrüstungs-Item ohne Form ein Config-Fehler, den `GameContent.validate()` meldet und
# der nach dem Laden eines gültigen Spielstands nicht vorkommt; das Raster darf bei einem solchen
# Eintrag trotzdem nicht abstürzen, es zeigt das Item einfach nicht.

const BoardScene = preload("res://src/features/inventory_grid/item_grid_board.tscn")


func test_an_item_without_a_shape_is_not_shown_and_does_not_fail() -> void:
	var content := ContentFixture.build_content()
	(content.get_item("gear_head") as GridEquipmentItemDef).shape = null
	GameState.setup(content, SaveService)
	var active_grid: Array[GridItemEntry] = [GridItemEntry.create("hat-1", "gear_head", 0, 0, 0)]
	var save_data := SaveData.create_new(content).with_active_grid(active_grid)
	repository.load_outcome = LoadedSave.create(save_data)
	var board := BoardScene.instantiate() as ItemGridBoard
	board.grid_name = GridLayouts.GridName.ACTIVE
	add_child_autofree(board)

	GameState.start()

	assert_eq(board.find_children("*", "GridItemView", true, false).size(), 0)
