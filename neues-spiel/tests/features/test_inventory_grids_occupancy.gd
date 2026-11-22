extends UiStateTestCase

# Neu (PRD Inventar 3.1 und 3.4), zu test_inventory_grids.gd: die Belegt-Zeilen unter den Rastern
# und der Knopf für die Öffnen-Art der Fenster.

const GridsScene = preload("res://src/features/inventory_grid/inventory_grids.tscn")
const HAT: String = "hat-1"
const SHOULDERS: String = "shoulders-1"


func _start_with_standard_save() -> void:
	var base := new_character_with_inventory({"ingot_copper": 9})
	var storage: Array[GridItemEntry] = []
	storage.append_array(base.storage_grid)
	storage.append(GridItemEntry.create(SHOULDERS, "iron_shoulders", 6, 0, 0))
	var active: Array[GridItemEntry] = [GridItemEntry.create(HAT, "iron_hat", 0, 0, 0)]
	start_game_with(base.with_active_grid(active).with_storage_grid(storage))


func _build_grids() -> InventoryGrids:
	return add_child_autofree(GridsScene.instantiate()) as InventoryGrids


# Belegt-Anzeige und Öffnen-Art (PRD Inventar 3.1 und 3.4). Erwartete Werte von Hand: aktives Raster
# 8 x 6 = 48 Felder, davon der Kupferhut 4; Lager 12 x 12 = 144 Felder, davon Starter-Hut 4,
# Handschuhe 4, Stiefel (L-Form) 3, Schultern 3 und der Stapel Kupferbarren 1 = 15.


func test_the_occupancy_lines_count_the_cells_of_both_grids() -> void:
	_start_with_standard_save()
	var grids := _build_grids()

	assert_eq((grids.get_node("%ActiveOccupancyLabel") as Label).text, "Belegt 4 / 48 Felder")
	assert_eq((grids.get_node("%StorageOccupancyLabel") as Label).text, "Belegt 15 / 144 Felder")


func test_the_occupancy_follows_a_move() -> void:
	_start_with_standard_save()
	var grids := _build_grids()

	GameState.move_grid_item(
		GridMove.create(
			SHOULDERS, GridLayouts.GridName.ACTIVE, GridPlacement.create(0, 2, 0, false)
		)
	)

	assert_eq((grids.get_node("%ActiveOccupancyLabel") as Label).text, "Belegt 7 / 48 Felder")
	assert_eq((grids.get_node("%StorageOccupancyLabel") as Label).text, "Belegt 12 / 144 Felder")


func test_the_open_mode_button_names_the_mode_and_switches_it() -> void:
	_start_with_standard_save()
	var grids := _build_grids()
	var button := grids.get_node("%OpenModeButton") as Button

	assert_eq(button.text, "Öffnen als: schwebende Fenster")

	button.pressed.emit()

	assert_eq(button.text, "Öffnen als: Seitenleiste rechts")
	assert_eq(
		(grids.get_node("%WindowManager") as InventoryWindowManager).get_mode(),
		WindowOpenMode.Mode.SIDEBAR
	)


func test_the_fixed_windows_have_no_close_button_and_cannot_be_dragged() -> void:
	_start_with_standard_save()
	var grids := _build_grids()

	for window_name: String in ["%ActivePanel", "%StoragePanel"]:
		var window := grids.get_node(window_name) as InventoryWindow
		assert_false(window.is_closable, window_name)
		assert_false(window.is_draggable, window_name)
		assert_false((window.get_node("%CloseButton") as Button).visible, window_name)


func test_the_captions_stand_above_the_grids() -> void:
	_start_with_standard_save()
	var grids := _build_grids()

	assert_eq((grids.get_node("%ActiveCaption") as Label).text, "Nur Ausrüstung, Schmuck, Rahmen")
	assert_eq((grids.get_node("%StorageCaption") as Label).text, "Alles hier zählt nicht für Werte")


# Umrahmte Felder (PRD_Rahmen_Umrandung 3.3, Etappe 3): Keilrahmen bei (0, 0) mit 9 Feldern in der
# Fläche; eine Fassung hat ein Feld in der Fläche, 48 Fassungen umrahmen das ganze Raster.


func test_the_active_line_names_the_framed_cells() -> void:
	var base := new_character_with_inventory({})
	var active: Array[GridItemEntry] = [
		GridItemEntry.create("frame-1", "copper_wedge_frame", 0, 0, 0),
		GridItemEntry.create(HAT, "iron_hat", 1, 1, 0),
	]
	start_game_with(base.with_active_grid(active))

	var grids := _build_grids()

	assert_eq(
		(grids.get_node("%ActiveOccupancyLabel") as Label).text,
		"Belegt 4 / 48 Felder · In Rahmen: 9 / 48"
	)


func test_a_fully_framed_grid_names_its_bonus() -> void:
	var base := new_character_with_inventory({})
	var active: Array[GridItemEntry] = []
	for row in 6:
		for column in 8:
			active.append(
				GridItemEntry.create(
					"setting-%d-%d" % [column, row], "copper_setting_frame", column - 1, row - 1, 0
				)
			)
	start_game_with(base.with_active_grid(active))

	var grids := _build_grids()

	assert_eq(
		(grids.get_node("%ActiveOccupancyLabel") as Label).text,
		"Belegt 0 / 48 Felder · Raster voll umrahmt: +10 % auf alle Werte"
	)
