extends BagUiTestCase

# Neu: Die Wirkung der Schmiede-Zusätze steht im Text (Infokasten des Items, Tooltip der Zusatz-
# Knöpfe, Zeile im Schmiede-Fenster). Erwartete Werte von Hand aus der Tabelle des PRD (5.3):
#   ohne Zusatz   75 / 20 /  5 /  0   /  0   %
#   Knochenstaub  45 / 35 / 15 /  4,5 /  0,5 %
#   Geisteressenz 20 / 35 / 30 / 13   /  2   %

const GridsScene = preload("res://src/features/inventory_grid/inventory_grids.tscn")
const FORGE_UI_PATH: String = "res://src/config/forge_ui_config.tres"

var _forge_ui: ForgeUiConfig


func before_all() -> void:
	super.before_all()
	_forge_ui = load(FORGE_UI_PATH) as ForgeUiConfig


func test_bone_dust_lists_every_change_against_the_base_chances() -> void:
	var lines := ForgeAdditiveText.build_lines(game_content, _forge_ui, "bone_dust")

	assert_eq(
		lines,
		(
			[
				"Normal: 75 % → 45 % (−30 %)",
				"Gut: 20 % → 35 % (+15 %)",
				"Erlesen: 5 % → 15 % (+10 %)",
				"Meisterwerk: 0 % → 4,5 % (+4,5 %)",
				"Kunstwerk: 0 % → 0,5 % (+0,5 %)",
			]
			as Array[String]
		)
	)


func test_spirit_essence_has_different_lines_than_bone_dust() -> void:
	var lines := ForgeAdditiveText.build_lines(game_content, _forge_ui, "spirit_essence")

	assert_eq(
		lines,
		(
			[
				"Normal: 75 % → 20 % (−55 %)",
				"Gut: 20 % → 35 % (+15 %)",
				"Erlesen: 5 % → 30 % (+25 %)",
				"Meisterwerk: 0 % → 13 % (+13 %)",
				"Kunstwerk: 0 % → 2 % (+2 %)",
			]
			as Array[String]
		)
	)


func test_no_additive_and_unknown_items_have_no_lines() -> void:
	assert_eq(ForgeAdditiveText.build_lines(game_content, _forge_ui, "").size(), 0)
	assert_eq(ForgeAdditiveText.build_lines(game_content, _forge_ui, "ingot_copper").size(), 0)


func test_percent_uses_the_german_comma_and_the_sign_on_request() -> void:
	assert_eq(ForgeAdditiveText.format_percent(0.045), "4,5 %")
	assert_eq(ForgeAdditiveText.format_percent(0.2), "20 %")
	assert_eq(ForgeAdditiveText.format_percent(0.15, true), "+15 %")
	assert_eq(ForgeAdditiveText.format_percent(-0.3, true), "−30 %")


func test_the_tooltip_of_an_additive_in_the_grid_shows_its_effect() -> void:
	start_with_bags()
	var holdings := GameState.save_data.holdings
	var storage: Array[GridItemEntry] = []
	storage.append_array(holdings.storage_grid)
	storage.append(GridItemEntry.create("dust-1", "bone_dust", 0, 8, 0, false, 3))
	GameState.save_data = GameState.save_data.with_holdings(holdings.with_storage_grid(storage))
	var board := build_board(GridLayouts.GridName.STORAGE)

	var dust_view := view_of(board, "dust-1")

	assert_has(dust_view.extra_tooltip_lines, "Erlesen: 5 % → 15 % (+10 %)")
	assert_has(dust_view.extra_tooltip_lines, "3 / 20 im Stapel")


func test_the_forge_window_explains_the_chosen_additive_and_the_buttons_have_tooltips() -> void:
	var base := new_character_with_inventory({})
	var storage: Array[GridItemEntry] = []
	storage.append_array(base.storage_grid)
	storage.append(GridItemEntry.create("forge-1", "station_forge", 6, 2, 0))
	var additive_entries: Array[GridItemEntry] = [
		GridItemEntry.create("add-0", "bone_dust", 0, 0, 0, false, 2),
		GridItemEntry.create("add-1", "spirit_essence", 1, 0, 0, false, 2),
	]
	var holdings := base.holdings.with_storage_grid(storage).with_container_entries(
		"forge-1/additive", additive_entries
	)
	start_game_with(base.with_holdings(holdings))
	var grids := add_child_autofree(GridsScene.instantiate()) as InventoryGrids
	(grids.get_node("%StorageBoard") as ItemGridBoard).bag_open_requested.emit("forge-1")
	var window := (grids.get_node("%WindowManager") as InventoryWindowManager).get_open_window(
		&"forge-1"
	)
	var content := window.get_content().get_child(0) as ForgeWindowContent
	var effect_label := content.get_node("%AdditiveEffectLabel") as Label
	assert_eq(effect_label.text, "Ohne Zusatz gelten die Grundchancen.")

	var tooltips: Array[String] = []
	for additive_child in (content.get_node("%AdditiveRow") as HBoxContainer).get_children():
		if additive_child is Button and (additive_child as Button).text.begins_with("Knochenstaub"):
			(additive_child as Button).pressed.emit()
		if additive_child is Button and not (additive_child as Button).tooltip_text.is_empty():
			tooltips.append((additive_child as Button).tooltip_text)

	assert_string_contains(effect_label.text, "Wirkung von Knochenstaub:")
	assert_string_contains(effect_label.text, "Gut: 20 % → 35 % (+15 %)")
	assert_eq(tooltips.size(), 2)
	assert_ne(tooltips[0], tooltips[1])
