extends BagUiTestCase

# Neu: Die Wirkung der Schmiede-Zusätze steht im Text (Infokasten des Items, Tooltip der Zusatz-
# Knöpfe, Zeile im Schmiede-Fenster). Erwartete Werte von Hand aus der Tabelle des PRD (5.3):
#   ohne Zusatz   75 / 20 /  5 /  0   /  0   %
#   Knochen       30 / 35 / 25 / 10 /  0 %
#   Geisteressenz 19 / 35 / 30 / 15 /  1 %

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
				"Normal: 75 % → 30 % (−45 %)",
				"Gut: 20 % → 35 % (+15 %)",
				"Erlesen: 5 % → 25 % (+20 %)",
				"Meisterwerk: 0 % → 10 % (+10 %)",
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
				"Normal: 75 % → 19 % (−56 %)",
				"Gut: 20 % → 35 % (+15 %)",
				"Erlesen: 5 % → 30 % (+25 %)",
				"Meisterwerk: 0 % → 15 % (+15 %)",
				"Kunstwerk: 0 % → 1 % (+1 %)",
			]
			as Array[String]
		)
	)


# Neu (Daniel 23.11.): Auch im Infokasten einer Essenz stehen Veredelung und Extra-Sockel, nicht nur
# im Pop-up der Schmiede. Glorreich laut PRD: 3 Werte +20 % sicher, +2 Sockel 25 %, +1 Sockel 75 %.
func test_glorious_essence_ends_with_refinement_and_socket_lines() -> void:
	var lines := ForgeAdditiveText.build_lines(game_content, _forge_ui, "essence_glorious")

	assert_eq(
		lines.slice(lines.size() - 3),
		(
			[
				"Veredelung: 3 Wert(e) +20 %",
				"Extra-Sockel +2: Chance 25 %",
				"Extra-Sockel +1: Chance 75 %",
			]
			as Array[String]
		)
	)


func test_small_essence_has_no_refinement_or_socket_line() -> void:
	for line in ForgeAdditiveText.build_lines(game_content, _forge_ui, "essence_small"):
		assert_false(line.begins_with("Veredelung") or line.begins_with("Extra-Sockel"), line)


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

	assert_has(dust_view.extra_tooltip_lines, "Erlesen: 5 % → 25 % (+20 %)")
	assert_has(dust_view.extra_tooltip_lines, "3 / 20 im Stapel")


func test_the_forge_window_explains_the_chosen_additive_and_the_buttons_have_tooltips() -> void:
	var base := new_character_with_inventory({})
	var storage: Array[GridItemEntry] = []
	storage.append_array(base.storage_grid)
	storage.append(GridItemEntry.create("forge-1", "station_forge", 6, 2, 0))
	storage.append(GridItemEntry.create("add-0", "bone_dust", 0, 8, 0, false, 2))
	storage.append(GridItemEntry.create("add-1", "spirit_essence", 1, 8, 0, false, 2))
	var holdings := base.holdings.with_storage_grid(storage)
	start_game_with(base.with_holdings(holdings))
	var grids := add_child_autofree(GridsScene.instantiate()) as InventoryGrids
	(grids.get_node("%StorageBoard") as ItemGridBoard).bag_open_requested.emit("forge-1")
	var window := (grids.get_node("%WindowManager") as InventoryWindowManager).get_open_window(
		&"forge-1"
	)
	var content := window.get_content().get_child(0) as ForgeWindowContent
	var effect_label := content.get_node("%AdditiveEffectLabel") as Label
	assert_eq(effect_label.text, "Ohne Zusatz gelten die Grundchancen.")

	(content.get_node("%AdditiveSlotButton") as Button).pressed.emit()
	var effect_texts: Array[String] = []
	var bone_button: Button = null
	for found in content.get_additive_popup().find_children("*", "", true, false):
		if found is Button and (found as Button).text.begins_with("Knochen"):
			bone_button = found as Button
		if found is Label and not (found as Label).text.is_empty():
			effect_texts.append((found as Label).text)
	# PRD Essenzen 4: Das Pop-up zeigt je Zusatz seine Wirkung (Keiner, Knochen, Geisteressenz).
	assert_eq(effect_texts.size(), 3)
	assert_ne(effect_texts[1], effect_texts[2])
	bone_button.pressed.emit()

	assert_string_contains(effect_label.text, "Wirkung von Knochen:")
	assert_string_contains(effect_label.text, "Gut: 20 % → 35 % (+15 %)")
