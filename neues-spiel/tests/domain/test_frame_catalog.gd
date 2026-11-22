extends GutTest

# Neu, ohne TS-Vorlage (PRD Rahmenkatalog 7): Die 18 neuen Rahmen aus den `.tres`-Dateien gegen die
# Tabelle des PRD (`FrameCatalogFixture`): Namen, Gruppe, Zahl der Rahmen- und Bonusfelder, Kosten,
# XP und Level; dazu je Rahmen die Beispiel-Füllung (volle Belegung) und ohne ein Item (nicht voll).
# Seit PRD_Rahmen_Umrandung haben die Rahmen hier den Typ Krit (zwei Werte, je +15 %, voll +10 %
# dazu). Kosten, XP und Level der Rahmen stehen seit PRD Juwelier v2 in test_frame_recipes.gd; der
# Keilrahmen gehört zur Gruppe Groß und kostet 20.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"
const CLOSE_ENOUGH: float = 0.00001
const CRIT: Dictionary[String, String] = {"frame": "krit"}
## Groß genug, dass keine Füllung das ganze Raster umrahmt.
const WIDE_GRID: Vector2i = Vector2i(20, 20)

var _content: GameContent


func before_all() -> void:
	_content = load(GAME_CONTENT_PATH) as GameContent


func _frame_item(frame_id: String) -> GridEquipmentItemDef:
	return _content.get_item(frame_id) as GridEquipmentItemDef


func _build_entries(frame_id: String, left_out_index: int = -1) -> Array[GridItemEntry]:
	var entries: Array[GridItemEntry] = [GridItemEntry.create("frame", frame_id, 0, 0, 0)]
	var placements: Array = FrameCatalogFixture.fillings()[frame_id]
	for placement_index in placements.size():
		if placement_index == left_out_index:
			continue
		var placement: Array = placements[placement_index]
		entries.append(
			GridItemEntry.create(
				"item-%d" % placement_index,
				placement[0],
				placement[1],
				placement[2],
				placement[3],
				placement[4]
			)
		)
	return entries


func _compute(entries: Array[GridItemEntry]) -> FrameBonusResult:
	var shapes: Dictionary[String, ItemShape] = FrameCatalogFixture.item_shapes()
	var frame_by_item_id: Dictionary[String, FrameDef] = {}
	for frame_row: Array in FrameCatalogFixture.catalog():
		var frame_item := _frame_item(frame_row[0])
		shapes[frame_item.id] = frame_item.shape
		frame_by_item_id[frame_item.id] = frame_item.frame
	return FrameBonusCalc.compute(
		entries, shapes, frame_by_item_id, CRIT, _content.frame_types, WIDE_GRID
	)


func _crit_bonus(result: FrameBonusResult, instance_id: String) -> float:
	var bonus := result.get_stat_bonus(instance_id)
	return bonus.get_value(Stats.StatKey.CRIT_CHANCE) if bonus != null else 0.0


func test_the_catalog_has_18_new_frames_and_the_wedge_in_the_content() -> void:
	assert_eq(FrameCatalogFixture.catalog().size(), 18)
	assert_eq(_content.get_frames_by_item_id().size(), 19)
	for frame_row: Array in FrameCatalogFixture.catalog():
		assert_not_null(_frame_item(frame_row[0]), frame_row[0])


func test_every_frame_has_the_name_group_and_cells_of_the_prd() -> void:
	for frame_row: Array in FrameCatalogFixture.catalog():
		var frame_item := _frame_item(frame_row[0])
		assert_eq(frame_item.display_name, frame_row[1], frame_row[0])
		assert_eq(frame_item.frame.catalog_group, frame_row[2], frame_row[0])
		assert_eq(frame_item.frame.sort_order, frame_row[3], frame_row[0])
		assert_eq(
			frame_item.shape.get_cells().size(), frame_row[4], "%s: Rahmenfelder" % frame_row[0]
		)
		assert_eq(
			frame_item.shape.get_bonus_cells().size(),
			frame_row[5],
			"%s: Bonusfelder" % frame_row[0]
		)


func test_every_frame_item_validates_without_a_problem() -> void:
	for frame_row: Array in FrameCatalogFixture.catalog():
		assert_eq(_frame_item(frame_row[0]).validate(), [] as Array[String], frame_row[0])


func test_every_frame_is_an_equipment_frame_that_gives_no_stats() -> void:
	for frame_row: Array in FrameCatalogFixture.catalog():
		var frame_item := _frame_item(frame_row[0])
		assert_eq(frame_item.equipment_slot, GridEquipmentItemDef.EquipmentSlot.FRAME, frame_row[0])
		assert_eq(frame_item.stats.max_hp, 0.0, frame_row[0])
		assert_eq(frame_item.icon_ref, "equip-frame", frame_row[0])


func test_every_frame_has_its_own_frame_def_with_the_start_bonuses() -> void:
	var seen_defs: Array[FrameDef] = []
	for frame_row: Array in FrameCatalogFixture.catalog():
		var frame_def := _frame_item(frame_row[0]).frame
		assert_false(seen_defs.has(frame_def), "%s teilt seine FrameDef" % frame_row[0])
		seen_defs.append(frame_def)


## Kosten und XP je Gruppe (PRD Juwelier v2, Abschnitt 4; Level je Rahmen: test_frame_recipes.gd):
## Klein 10 Barren / 25 XP, Mehrfach 15 / 35, Groß (mit Keilrahmen) 20 / 60.
func test_every_frame_costs_and_gives_by_its_group() -> void:
	var cost_and_xp_by_group: Dictionary[FrameDef.CatalogGroup, Array] = {
		FrameDef.CatalogGroup.SMALL: [10, 25],
		FrameDef.CatalogGroup.MULTI: [15, 35],
		FrameDef.CatalogGroup.LARGE: [20, 60],
	}
	for frame_row: Array in FrameCatalogFixture.catalog():
		var recipe := _content.get_jewelcrafting_recipe("craft_%s" % frame_row[0])
		assert_not_null(recipe, frame_row[0])
		assert_eq(recipe.output_item_id, frame_row[0])
		assert_eq(recipe.inputs.size(), 1, frame_row[0])
		assert_eq(recipe.inputs[0].item_id, "ingot_copper", frame_row[0])
		assert_eq(recipe.inputs[0].quantity, cost_and_xp_by_group[frame_row[2]][0], frame_row[0])
		assert_eq(recipe.xp_reward, cost_and_xp_by_group[frame_row[2]][1], frame_row[0])


func test_the_wedge_frame_costs_20_ingots_like_the_large_frames_and_belongs_to_that_group() -> void:
	var recipe := _content.get_jewelcrafting_recipe("craft_copper_wedge_frame")
	var wedge := _frame_item("copper_wedge_frame")

	assert_eq(recipe.inputs[0].quantity, 20)
	assert_eq(wedge.frame.catalog_group, FrameDef.CatalogGroup.LARGE)
	assert_eq(wedge.frame.sort_order, 0)


func test_the_content_with_all_frames_is_valid() -> void:
	assert_eq(_content.validate(), [] as Array[String])


func test_every_frame_has_an_upgrade_entry_without_steps() -> void:
	for frame_row: Array in FrameCatalogFixture.catalog():
		var upgrade_def := _content.item_upgrade_config.get_upgrade_def(frame_row[0])
		assert_not_null(upgrade_def, frame_row[0])
		assert_true(upgrade_def.steps.is_empty(), frame_row[0])


func test_every_example_filling_fills_its_frame_completely() -> void:
	for frame_row: Array in FrameCatalogFixture.catalog():
		var frame_id: String = frame_row[0]
		var result := _compute(_build_entries(frame_id))

		var status := result.frame_statuses["frame"]
		assert_eq(status.filled_count, frame_row[5], "%s: belegt" % frame_id)
		assert_eq(status.total_count, frame_row[5], "%s: Bonusfelder" % frame_id)
		assert_true(status.is_complete, "%s: voll" % frame_id)


func test_in_a_full_frame_every_item_gets_the_type_and_the_full_area() -> void:
	for frame_row: Array in FrameCatalogFixture.catalog():
		var frame_id: String = frame_row[0]
		var result := _compute(_build_entries(frame_id))

		var placements: Array = FrameCatalogFixture.fillings()[frame_id]
		for placement_index in placements.size():
			assert_almost_eq(
				_crit_bonus(result, "item-%d" % placement_index),
				0.25,
				CLOSE_ENOUGH,
				"%s, Item %d" % [frame_id, placement_index]
			)


func test_with_one_item_less_the_frame_is_not_full_and_gives_only_the_type() -> void:
	for frame_row: Array in FrameCatalogFixture.catalog():
		var frame_id: String = frame_row[0]
		var result := _compute(_build_entries(frame_id, 0))

		assert_false(result.frame_statuses["frame"].is_complete, "%s: nicht voll" % frame_id)
		var placements: Array = FrameCatalogFixture.fillings()[frame_id]
		for placement_index: int in range(1, placements.size()):
			assert_almost_eq(
				_crit_bonus(result, "item-%d" % placement_index),
				0.15,
				CLOSE_ENOUGH,
				"%s, Item %d" % [frame_id, placement_index]
			)


func test_the_double_setting_is_full_only_with_both_settings_filled() -> void:
	var frame_id := "copper_double_setting_frame"

	var one_setting := _compute(_build_entries(frame_id, 1))
	var both_settings := _compute(_build_entries(frame_id))

	assert_eq(one_setting.frame_statuses["frame"].filled_count, 1)
	assert_false(one_setting.frame_statuses["frame"].is_complete)
	assert_true(both_settings.frame_statuses["frame"].is_complete)


func test_the_bonus_cells_of_the_multi_frames_do_not_need_to_touch() -> void:
	for frame_id: String in ["copper_double_setting_frame", "copper_triple_setting_frame"]:
		var bonus_cells := _frame_item(frame_id).shape.get_bonus_cells()
		for bonus_cell in bonus_cells:
			for step: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
				assert_false(bonus_cells.has(bonus_cell + step), frame_id)


func test_every_frame_fits_the_active_grid_in_some_orientation() -> void:
	var grid_size := _content.inventory_grid_config.active_grid_size
	for frame_row: Array in FrameCatalogFixture.catalog():
		assert_true(
			FrameCatalogCheck.fits_in_any_orientation(_frame_item(frame_row[0]).shape, grid_size),
			frame_row[0]
		)
