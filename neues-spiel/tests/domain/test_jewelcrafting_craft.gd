extends GutTest

# Neu, ohne TS-Vorlage (PRD Juwelier 8), nach dem Muster von test_smithing_craft.gd.
# Erwartet nach PRD Juwelier v2 (Abschnitt 4): craft_copper_wedge_frame = 20 x ingot_copper ->
# copper_wedge_frame. Ein Juwelier-Level und XP gibt es nicht mehr (Daniel, 06.12.2026); ein Rezept
# kann an einer Freischaltung hängen (`_gated_recipe`: Krypta Stufe 2).

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"
const RECIPE_ID: String = "craft_copper_wedge_frame"

var _game_content: GameContent


func before_all() -> void:
	_game_content = load(GAME_CONTENT_PATH) as GameContent


func _state(
	inventory: Dictionary[String, int],
	storage_grid: Array[GridItemEntry] = [],
	stats: AccountStats = AccountStats.create_empty(),
	dungeon_progress: Dictionary[String, DungeonProgressEntry] = {}
) -> CraftingState:
	return CraftingState.create(
		SaveFixture.holdings_with(inventory, _game_content, ItemHoldings.create([], storage_grid)),
		stats,
		{},
		{},
		{},
		{},
		dungeon_progress
	)


func _base_state() -> CraftingState:
	return _state({"ingot_copper": 20})


func _craft(state: CraftingState) -> CraftResult:
	var outcome := JewelcraftingCraft.plan_jewelcrafting_craft(state, RECIPE_ID, _game_content)
	assert_true(outcome.is_ok, "erwartet einen gültigen Plan, bekam %s" % outcome.code)
	return JewelcraftingCraft.apply_jewelcrafting_craft(
		state, outcome as JewelcraftingCraftPlan, _game_content, RandomNumberGenerator.new()
	)


## Das Lager bis zum Rand mit Ringen (eine Zelle) gefüllt, bis auf das erste Feld (dort legt sich
## der Stapel Barren ab): Es passt kein Rahmen mehr hinein, solange noch ein Barren dort liegt.
func _full_storage_grid() -> Array[GridItemEntry]:
	var storage_size := _game_content.inventory_grid_config.storage_grid_size
	var full_storage: Array[GridItemEntry] = []
	for row in storage_size.y:
		for column in storage_size.x:
			if row == 0 and column == 0:
				continue  # das erste Feld bleibt frei: Dort liegt der Stapel Barren
			full_storage.append(
				GridItemEntry.create("full-%d-%d" % [column, row], "warlock_ring", column, row, 0)
			)
	return full_storage


# plan_jewelcrafting_craft


func test_it_approves_the_wedge_frame_with_20_ingots_on_a_new_character() -> void:
	var outcome := JewelcraftingCraft.plan_jewelcrafting_craft(
		_base_state(), RECIPE_ID, _game_content
	)

	assert_true(outcome.is_ok, "erwartet einen gültigen Plan, bekam %s" % outcome.code)
	assert_same(
		(outcome as JewelcraftingCraftPlan).recipe,
		_game_content.get_jewelcrafting_recipe(RECIPE_ID)
	)


func test_it_rejects_an_unknown_recipe_id() -> void:
	var outcome := JewelcraftingCraft.plan_jewelcrafting_craft(
		_base_state(), "craft_nothing", _game_content
	)

	assert_eq(outcome.code, ErrorCodes.JEWELCRAFTING_UNKNOWN_RECIPE)
	assert_eq(outcome.message, "Unbekanntes Rezept: craft_nothing")


func test_it_rejects_a_recipe_whose_requirement_is_not_met() -> void:
	var content := ContentFixture.build_content()
	content.jewelcrafting_recipes = [_gated_recipe()]

	var outcome := JewelcraftingCraft.plan_jewelcrafting_craft(
		_state({"ingot_copper": 20}, [], AccountStats.create_empty(), _crypt_cleared(1)),
		"gated",
		content
	)

	assert_eq(outcome.code, ErrorCodes.RECIPE_LOCKED)
	assert_eq(outcome.message, "Schaffe Krypta Stufe 2")


func test_the_requirement_of_the_recipe_unlocks_it() -> void:
	var content := _game_content.duplicate() as GameContent
	content.jewelcrafting_recipes = [_gated_recipe()] as Array[JewelcraftingRecipeDef]

	var outcome := JewelcraftingCraft.plan_jewelcrafting_craft(
		_state({"ingot_copper": 20}, [], AccountStats.create_empty(), _crypt_cleared(2)),
		"gated",
		content
	)

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])


func test_it_rejects_19_ingots() -> void:
	var outcome := JewelcraftingCraft.plan_jewelcrafting_craft(
		_state({"ingot_copper": 19}), RECIPE_ID, _game_content
	)

	assert_eq(outcome.code, ErrorCodes.JEWELCRAFTING_MISSING_MATERIALS)
	assert_eq(outcome.message, "Nicht genug Material")


func test_it_rejects_a_full_storage_so_no_material_is_lost() -> void:
	var outcome := JewelcraftingCraft.plan_jewelcrafting_craft(
		_state({"ingot_copper": 21}, _full_storage_grid()), RECIPE_ID, _game_content
	)

	assert_eq(outcome.code, ErrorCodes.JEWELCRAFTING_STORAGE_FULL)
	assert_eq(outcome.message, "Das Lager ist voll")


func test_the_checks_come_in_the_order_lock_material_storage() -> void:
	var content := ContentFixture.build_content()
	content.jewelcrafting_recipes = [_gated_recipe()]

	var outcome := JewelcraftingCraft.plan_jewelcrafting_craft(
		_state({}, _full_storage_grid()), "gated", content
	)

	assert_eq(outcome.code, ErrorCodes.RECIPE_LOCKED)


# apply_jewelcrafting_craft


func test_it_consumes_20_ingots_and_keeps_unrelated_inventory() -> void:
	var state := _craft(_state({"ingot_copper": 25, "raw_ore_copper": 4})).state

	assert_eq(SmeltingFixture.quantities(state), {"ingot_copper": 5, "raw_ore_copper": 4})


func test_it_puts_the_frame_into_the_storage_grid() -> void:
	var state := _craft(_base_state()).state

	# Im Lager belegt der Rahmen nur seine Fläche (Daniel 23.11.2026); sie beginnt bei (1, 1) der
	# Form, also liegt der Rahmen bei -1, -1 und die Fläche in der Ecke oben links.
	assert_eq(
		GridFixture.describe(state.holdings.storage_grid), ["crafted-0:copper_wedge_frame@-1,-1/0"]
	)
	assert_eq(state.holdings.count_of("copper_wedge_frame"), 1)
	assert_eq(state.account_stats.equipment_crafted_count, 1)


func test_it_fires_exactly_one_crafted_event_without_xp() -> void:
	var result := _craft(_base_state())

	assert_eq(result.events.size(), 1)
	assert_eq(result.events[0].kind, GameEvent.Kind.CRAFTED)
	assert_eq(result.events[0].skill_type, Skills.SkillType.JEWELCRAFTING)
	assert_eq(result.events[0].message, "+1x copper_wedge_frame")


func test_it_keeps_the_progress_that_unlocks_recipes() -> void:
	var progress := _crypt_cleared(2)

	var crafted := _craft(_state({"ingot_copper": 20}, [], AccountStats.create_empty(), progress))

	assert_same(crafted.state.dungeon_progress, progress)


func test_it_continues_numbering_with_the_shared_crafted_counter() -> void:
	var stats := AccountStats.create(5, 0.0, 0, 0, 0, 0)

	var state := _craft(_state({"ingot_copper": 20}, [], stats)).state

	assert_eq(state.holdings.storage_grid[0].instance_id, "crafted-5")
	assert_eq(state.account_stats.equipment_crafted_count, 6)


func test_two_frames_get_two_instance_ids_and_do_not_overlap() -> void:
	var after_first := _craft(_state({"ingot_copper": 40})).state
	var after_second := _craft(after_first).state

	var instance_ids: Array[String] = []
	for grid_entry in after_second.holdings.storage_grid:
		instance_ids.append(grid_entry.instance_id)
	assert_eq(instance_ids, ["crafted-0", "crafted-1"] as Array[String])
	var layout_check := InventoryGrid.validate_grid_layout(
		after_second.holdings.storage_grid,
		_game_content.inventory_grid_config.storage_grid_size,
		_game_content.get_equipment_shapes_by_item_id()
	)
	assert_true(layout_check.is_ok, layout_check.code)


func test_it_does_not_mutate_the_state_it_was_given() -> void:
	var state := _base_state()

	_craft(state)

	assert_eq(SmeltingFixture.quantities(state), {"ingot_copper": 20})
	assert_eq(state.holdings.storage_grid.size(), 1, "nur der Stapel Barren")


func _gated_recipe() -> JewelcraftingRecipeDef:
	var gated := (
		_game_content.get_jewelcrafting_recipe(RECIPE_ID).duplicate() as JewelcraftingRecipeDef
	)
	gated.id = "gated"
	gated.unlock_requirement = DungeonUnlockRequirement.new()
	gated.unlock_requirement.dungeon_id = "crypt"
	gated.unlock_requirement.tier = 2
	gated.unlock_requirement.locked_text = "Schaffe Krypta Stufe 2"
	return gated


func _crypt_cleared(tier: int) -> Dictionary[String, DungeonProgressEntry]:
	return SmeltingFixture.crypt_cleared(tier)
