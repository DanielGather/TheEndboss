extends GutTest

# Portiert aus smithingCraft.test.ts (TheIdle), 13 Tests: "planSmithingCraft" (5) und
# "applySmithingCraft" (8), in der Reihenfolge der Referenz. Zusätze ohne TS-Vorlage stehen
# darunter.
#
# Unterschiede zur Referenz:
# - Die Rezepte kommen aus `GameContent` statt aus einem Parameter mit Default; der Test mit dem
#   gesperrten Rezept baut sich dafür einen kleinen Inhalt (`ContentFixture`), die übrigen Tests
#   nutzen die echte `game_content.tres`.
# - Ereignisse sind `GameEvent` (CRAFTED statt "processed").
# - Das "unbeteiligte Inventar" ist ein Kupfererz statt eines Baumstamms (Holz entfällt).
# - Das Lager ist 12 x 12 groß (Referenz: 4 x 3 in der Test-Hilfe, jetzt aus der Config gelesen).
# Erwartete Werte aus der Config: craft_iron_hat = Level 1, +30 XP, 3x ingot_copper -> iron_hat;
# smithing.tres: xp_per_level[0] = 60 (30 vorhandene + 30 XP heben Level 1 auf 2).

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"

var _game_content: GameContent


func before_all() -> void:
	_game_content = load(GAME_CONTENT_PATH) as GameContent


func _holdings(materials: Dictionary[String, int]) -> ItemHoldings:
	return SaveFixture.holdings_with(materials, _game_content)


func _state(materials: Dictionary[String, int]) -> CraftingState:
	return CraftingState.create(
		SkillSet.create_initial(), _holdings(materials), AccountStats.create_empty()
	)


func _base_state() -> CraftingState:
	return _state({"ingot_copper": 3})


func _craft(state: CraftingState, recipe_id: String = "craft_iron_hat") -> CraftResult:
	var outcome := SmithingCraft.plan_smithing_craft(state, recipe_id, _game_content)
	assert_true(outcome.is_ok, "erwartet einen gültigen Plan, bekam %s" % outcome.code)
	return SmithingCraft.apply_smithing_craft(state, outcome as SmithingCraftPlan, _game_content)


## Das Lager komplett mit 2 x 2-Helmen füllen (Größe aus der Config), bis auf den Block oben links:
## Dort bleiben nur drei Felder (hinter dem ersten Feld, das ein Stapel Barren belegen kann), also
## kein Platz für einen Helm.
func _full_storage_grid() -> Array[GridItemEntry]:
	var storage_size := _game_content.inventory_grid_config.storage_grid_size
	var full_storage: Array[GridItemEntry] = []
	for row in range(0, storage_size.y, 2):
		for column in range(0, storage_size.x, 2):
			if row == 0 and column == 0:
				continue
			full_storage.append(
				GridItemEntry.create("full-%d-%d" % [row, column], "iron_hat", column, row, 0)
			)
	return full_storage


## 4 Barren (3 braucht das Rezept) im ersten Feld eines sonst vollen Lagers: Nach dem Schmieden
## bleibt ein Barren liegen, das Feld bleibt belegt, der Helm hat keinen Platz.
func _with_storage(storage_grid: Array[GridItemEntry]) -> CraftingState:
	return CraftingState.create(
		SkillSet.create_initial(),
		SaveFixture.holdings_with(
			{"ingot_copper": 4}, _game_content, ItemHoldings.create([], storage_grid)
		),
		AccountStats.create_empty()
	)


func _with_smithing(progress: SkillProgress) -> CraftingState:
	var skills := SkillSet.create_initial().with_progress(Skills.SkillType.SMITHING, progress)
	return CraftingState.create(skills, _holdings({"ingot_copper": 3}), AccountStats.create_empty())


func _with_stats(stats: AccountStats) -> CraftingState:
	return CraftingState.create(SkillSet.create_initial(), _holdings({"ingot_copper": 3}), stats)


# planSmithingCraft


func test_it_approves_a_known_recipe_when_level_material_and_storage_space_are_there() -> void:
	var outcome := SmithingCraft.plan_smithing_craft(_base_state(), "craft_iron_hat", _game_content)

	assert_true(outcome.is_ok, "erwartet einen gültigen Plan, bekam %s" % outcome.code)
	assert_same(
		(outcome as SmithingCraftPlan).recipe, _game_content.get_smithing_recipe("craft_iron_hat")
	)


func test_it_rejects_an_unknown_recipe_id() -> void:
	var outcome := SmithingCraft.plan_smithing_craft(
		_base_state(), "craft_does_not_exist", _game_content
	)

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.SMITHING_UNKNOWN_RECIPE)
	assert_eq(outcome.message, "Unbekanntes Rezept: craft_does_not_exist")


func test_it_rejects_a_recipe_above_the_characters_smithing_level() -> void:
	var content := ContentFixture.build_content()
	content.smithing_recipes[0].required_level = 5

	var outcome := SmithingCraft.plan_smithing_craft(_base_state(), "craft_iron_hat", content)

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.SMITHING_LEVEL_TOO_LOW)
	assert_eq(outcome.message, "Benötigt Schmiede-Level 5")


func test_it_rejects_when_the_material_is_not_enough() -> void:
	var outcome := SmithingCraft.plan_smithing_craft(
		_state({"ingot_copper": 2}), "craft_iron_hat", _game_content
	)

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.SMITHING_MISSING_MATERIALS)
	assert_eq(outcome.message, "Nicht genug Material")


func test_it_rejects_when_the_storage_grid_has_no_space_left_so_no_material_is_lost() -> void:
	var outcome := SmithingCraft.plan_smithing_craft(
		_with_storage(_full_storage_grid()), "craft_iron_hat", _game_content
	)

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.SMITHING_STORAGE_FULL)
	assert_eq(outcome.message, "Das Lager ist voll")


# applySmithingCraft


func test_it_puts_the_crafted_item_into_the_storage_grid_where_the_used_up_stack_was() -> void:
	var state := _craft(_base_state()).state

	assert_eq(GridFixture.describe(state.holdings.storage_grid), ["crafted-0:iron_hat@0,0/0"])
	assert_eq(state.holdings.count_of("iron_hat"), 1)
	assert_eq(state.account_stats.equipment_crafted_count, 1)


func test_it_consumes_the_recipes_material_and_keeps_unrelated_inventory() -> void:
	var state := _craft(_state({"ingot_copper": 7, "raw_ore_copper": 4})).state

	assert_eq(SmeltingFixture.quantities(state), {"ingot_copper": 4, "raw_ore_copper": 4})


func test_it_grants_the_recipes_xp_to_smithing_only_and_fires_a_crafted_event() -> void:
	var result := _craft(_base_state())

	assert_eq(result.state.skills.smithing.level, 1)
	assert_eq(result.state.skills.smithing.xp, 30)
	assert_eq(result.state.skills.smelting.level, 1)
	assert_eq(result.state.skills.smelting.xp, 0)
	assert_eq(result.events.size(), 1)
	assert_eq(result.events[0].kind, GameEvent.Kind.CRAFTED)
	assert_eq(result.events[0].skill_type, Skills.SkillType.SMITHING)
	assert_eq(result.events[0].message, "+1x iron_hat (+30 XP)")


func test_it_fires_a_level_up_event_when_the_xp_crosses_the_next_smithing_level() -> void:
	var result := _craft(_with_smithing(SkillProgress.create(1, 30)))

	assert_eq(result.state.skills.smithing.level, 2)
	assert_eq(result.state.skills.smithing.xp, 60)
	assert_eq(result.events.size(), 2)
	assert_eq(result.events[1].kind, GameEvent.Kind.LEVEL_UP)
	assert_eq(result.events[1].skill_type, Skills.SkillType.SMITHING)
	assert_eq(result.events[1].message, "smithing ist jetzt Level 2!")


func test_it_keeps_the_combat_counters_when_it_updates_the_equipment_counter() -> void:
	var state := _craft(_with_stats(AccountStats.create(1, 480.0, 17, 0, 0, 0))).state

	assert_eq(state.account_stats.equipment_crafted_count, 2)
	assert_eq(state.account_stats.total_damage_dealt, 480.0)
	assert_eq(state.account_stats.dungeon_kill_count, 17)


func test_it_continues_numbering_after_already_crafted_items() -> void:
	var state := _craft(_with_stats(AccountStats.create(5, 0.0, 0, 0, 0, 0))).state

	assert_eq(state.holdings.storage_grid[0].instance_id, "crafted-5")


func test_it_gives_every_crafted_item_a_unique_instance_id_and_a_non_overlapping_spot() -> void:
	var after_first := _craft(_state({"ingot_copper": 6})).state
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

	assert_eq(SmeltingFixture.quantities(state), {"ingot_copper": 3})
	assert_eq(state.holdings.storage_grid.size(), 1, "nur der Stapel Barren")
	assert_eq(state.skills.smithing.level, 1)
	assert_eq(state.skills.smithing.xp, 0)
	assert_eq(state.account_stats.equipment_crafted_count, 0)


# Zusätze: Fälle ohne TS-Vorlage


func test_planning_does_not_change_the_state() -> void:
	var state := _base_state()

	SmithingCraft.plan_smithing_craft(state, "craft_iron_hat", _game_content)

	assert_eq(SmeltingFixture.quantities(state), {"ingot_copper": 3})
	assert_eq(state.holdings.storage_grid.size(), 1, "nur der Stapel Barren")
	assert_eq(state.account_stats.equipment_crafted_count, 0)


func test_the_level_is_checked_before_the_material_and_the_material_before_the_space() -> void:
	var content := ContentFixture.build_content()
	content.smithing_recipes[0].required_level = 5
	var no_material_and_full_storage := CraftingState.create(
		SkillSet.create_initial(),
		ItemHoldings.create([], _full_storage_grid()),
		AccountStats.create_empty()
	)

	var level_first := SmithingCraft.plan_smithing_craft(
		no_material_and_full_storage, "craft_iron_hat", content
	)
	var material_second := SmithingCraft.plan_smithing_craft(
		no_material_and_full_storage, "craft_iron_hat", _game_content
	)

	assert_eq(level_first.code, ErrorCodes.SMITHING_LEVEL_TOO_LOW)
	assert_eq(material_second.code, ErrorCodes.SMITHING_MISSING_MATERIALS)


func test_a_recipe_whose_item_has_no_shape_is_reported_as_a_data_error_not_as_a_full_storage(
) -> void:
	# Nach GameContent.validate() unmöglich; hier mit einem absichtlich kaputten Inhalt.
	var content := ContentFixture.build_content()
	(content.items[2] as GridEquipmentItemDef).shape = null

	var outcome := SmithingCraft.plan_smithing_craft(_base_state(), "craft_iron_hat", content)

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.GRID_UNKNOWN_ITEM)
	assert_push_error('Item "iron_hat" (Instanz "crafted-0")')


func test_the_instance_id_prefix_is_crafted() -> void:
	assert_eq(SmithingCraft.INSTANCE_ID_PREFIX, "crafted-")


func test_the_plan_names_the_holdings_with_the_new_item_in_the_storage() -> void:
	var outcome := SmithingCraft.plan_smithing_craft(_base_state(), "craft_iron_hat", _game_content)

	var plan := outcome as SmithingCraftPlan
	assert_eq(GridFixture.describe(plan.holdings_after.storage_grid), ["crafted-0:iron_hat@0,0/0"])


func test_a_craft_that_reaches_the_xp_threshold_exactly_levels_up() -> void:
	# smithing.tres: 60 + 120 = 180 XP bis Level 3. 150 vorhandene + 30 XP ergeben genau 180.
	var result := _craft(_with_smithing(SkillProgress.create(2, 150)))

	assert_eq(result.state.skills.smithing.level, 3)
	assert_eq(result.events[1].message, "smithing ist jetzt Level 3!")
