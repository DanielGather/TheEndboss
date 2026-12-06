extends ItemGridBoardTestCase
## `GridItemLook` füllt eine `GridItemView` mit dem, was ein Item im Raster zeigt (Werte, Qualität,
## Zeilen des Infokastens, Sockel, Marken), und gibt Werte und Verbessern-Stufe für `show_entry`
## zurück. Aus `ItemGridBoard` herausgelöst (PRD Item-Affixe, Etappe 1); was das Raster damit
## anzeigt, prüfen weiter die Tests des Rasters (`test_item_grid_board_*`).

const ViewScene = preload("res://src/features/inventory_grid/grid_item_view.tscn")
const FRAME_CONFIG_PATH: String = "res://src/config/frame_ui_config.tres"
const SALE_CONFIG_PATH: String = "res://src/config/economy/sale_ui_config.tres"
const ORE: String = "ore-1"


func test_equipment_gets_its_values_its_upgrade_level_and_a_sale_line() -> void:
	# Warlock-Helm (9 Leben, 0,04 Lebensregeneration) auf Stufe 2 (+10 %): 9 * 1,1 = 9,9 Leben und
	# 0,04 * 1,1 = 0,044 Lebensregeneration; alle anderen Werte 0.
	start_with_set_helm(2)
	var grid_entry := find_entry(GameState.save_data.active_grid, SET_HELM)
	var item := GameState.game_content.get_item(grid_entry.item_id)
	var view := ViewScene.instantiate() as GridItemView
	autofree(view)

	var shown := _look(GridLayouts.GridName.ACTIVE).apply(view, grid_entry, item)

	var expected_values: Dictionary[Stats.StatKey, float] = {
		Stats.StatKey.MAX_HP: 9.9, Stats.StatKey.HP_REGEN: 0.044
	}
	var expected := StatBlock.with_values(expected_values)
	assert_eq(shown.upgrade_level, 2)
	for stat_key: Stats.StatKey in Stats.StatKey.values():
		assert_almost_eq(
			shown.item_stats.get_value(stat_key),
			expected.get_value(stat_key),
			0.0001,
			Stats.get_key_name(stat_key)
		)
	assert_string_starts_with(view.sale_line, "Verkaufswert: ")


func test_without_a_sale_config_there_is_no_sale_line() -> void:
	start_with_standard_save()
	var grid_entry := GameState.save_data.active_grid[0]
	var item := GameState.game_content.get_item(grid_entry.item_id)
	var view := ViewScene.instantiate() as GridItemView
	autofree(view)
	var look := _look(GridLayouts.GridName.ACTIVE)
	look.sale_ui_config = null

	look.apply(view, grid_entry, item)

	assert_eq(view.sale_line, "")


func test_a_stack_gets_its_count_line_and_no_values() -> void:
	start_with_standard_save({}, {})
	var grid_entry := GridItemEntry.create(ORE, "raw_ore_copper", 0, 0, 0, false, 30)
	var item := GameState.game_content.get_item("raw_ore_copper") as StackableItemDef
	var view := ViewScene.instantiate() as GridItemView
	autofree(view)

	var shown := _look(GridLayouts.GridName.STORAGE).apply(view, grid_entry, item)

	assert_eq(shown.upgrade_level, 0)
	for stat_key: Stats.StatKey in Stats.StatKey.values():
		assert_eq(shown.item_stats.get_value(stat_key), 0.0, Stats.get_key_name(stat_key))
	assert_has(view.extra_tooltip_lines, "30 / %d im Stapel" % item.stack_max)
	assert_null(view.quality_look, "Material hat keinen Qualitäts-Look")


func _look(grid_name: GridLayouts.GridName) -> GridItemLook:
	var no_frames: Dictionary[String, GridEquipmentItemDef] = {}
	return GridItemLook.create(
		ui_config,
		load(FRAME_CONFIG_PATH) as FrameUiConfig,
		load(SALE_CONFIG_PATH) as SaleUiConfig,
		grid_name,
		FrameBonusResult.new(),
		no_frames
	)
