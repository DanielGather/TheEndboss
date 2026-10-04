extends GutTest

# Neu geschrieben, ohne TS-Vorlage (Beschluss 20): In TheIdle schmilzt die Zeit-Engine
# (`resolveProcessing` in processing.ts); nur die Schmiede stellt sofort her. Vorbild für Aufbau und
# Tests ist smithingCraft.test.ts, die Regeln kommen aus recipes.config.ts: Material, Level, XP und
# Menge. Diese Datei prüft `plan_smelting_craft`, `apply_smelting_craft` steht in
# test_smelting_craft_apply.gd.
#
# Erwartete Werte (von Hand aus recipes.config.ts, nicht aus dem Godot-Code):
#   smelt_ingot_copper:  Level 1,  10 raw_ore_copper -> 1 ingot_copper
#   smelt_ingot_iron:    Level 10,  1 raw_ore_iron   -> 1 ingot_iron
# Die Tests zur 16-Slot-Regel nutzen einen kleinen Inhalt (`SmeltingFixture`: 2 Erz -> 1 Barren),
# weil es nur 6 echte Rohstoffe gibt.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"

var _game_content: GameContent


func before_all() -> void:
	_game_content = load(GAME_CONTENT_PATH) as GameContent


func _plan(state: CraftingState, recipe_id: String, content: GameContent = null) -> Outcome:
	var used_content := _game_content if content == null else content
	return SmeltingCraft.plan_smelting_craft(state, recipe_id, used_content)


func test_it_approves_a_known_recipe_when_level_and_material_are_there() -> void:
	var outcome := _plan(SmeltingFixture.state({"raw_ore_copper": 10}), "smelt_ingot_copper")

	assert_true(outcome.is_ok, "erwartet einen gültigen Plan, bekam %s" % outcome.code)
	assert_same(
		(outcome as SmeltingCraftPlan).recipe,
		_game_content.get_smelting_recipe("smelt_ingot_copper")
	)


func test_it_rejects_an_unknown_recipe_id() -> void:
	var outcome := _plan(SmeltingFixture.state({"raw_ore_copper": 10}), "smelt_does_not_exist")

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.SMELTING_UNKNOWN_RECIPE)
	assert_eq(outcome.message, "Unbekanntes Rezept: smelt_does_not_exist")


func test_a_smithing_recipe_id_is_unknown_to_the_smelter() -> void:
	var outcome := _plan(SmeltingFixture.state({"ingot_copper": 3}), "craft_iron_hat")

	assert_eq(outcome.code, ErrorCodes.SMELTING_UNKNOWN_RECIPE)


func test_it_rejects_a_recipe_above_the_characters_smelting_level() -> void:
	# smelt_ingot_iron braucht Level 10.
	var outcome := _plan(SmeltingFixture.state({"raw_ore_iron": 1}, 9), "smelt_ingot_iron")

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.RECIPE_LEVEL_TOO_LOW)
	assert_eq(outcome.message, "Benötigt Level 10.")


func test_it_accepts_a_recipe_at_exactly_the_required_level() -> void:
	var outcome := _plan(SmeltingFixture.state({"raw_ore_iron": 1}, 10), "smelt_ingot_iron")

	assert_true(outcome.is_ok, outcome.code)


func test_it_rejects_when_the_material_is_not_enough() -> void:
	# smelt_ingot_copper braucht 10 Kupfererz.
	var outcome := _plan(SmeltingFixture.state({"raw_ore_copper": 9}), "smelt_ingot_copper")

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.RECIPE_MISSING_MATERIALS)
	assert_eq(outcome.message, "Nicht genug Material.")


func test_it_checks_the_level_before_the_material() -> void:
	var outcome := _plan(SmeltingFixture.state({}, 1), "smelt_ingot_iron")

	assert_eq(outcome.code, ErrorCodes.RECIPE_LEVEL_TOO_LOW)


func test_it_rejects_a_result_that_does_not_fit_into_the_full_category_so_no_material_is_lost(
) -> void:
	# 16 verschiedene Rohstoffe liegen im Inventar, das Erz ist verbraucht, der Barren wäre der
	# 17. Slot. Die Referenz buchte das Material ab und verwarf den Barren still.
	var inventory := SmeltingFixture.inventory_with_fillers(16, 2)
	var state := SmeltingFixture.state(inventory)

	var outcome := _plan(state, "smelt_ingot_copper", SmeltingFixture.content_with_fillers(16))

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.SMELTING_INVENTORY_FULL)
	assert_eq(state.inventory["raw_ore_copper"], 2, "geplant, nicht ausgeführt")


func test_it_accepts_a_result_that_stacks_onto_an_item_already_held_even_in_a_full_category(
) -> void:
	var inventory := SmeltingFixture.inventory_with_fillers(16, 2)
	inventory["ingot_copper"] = 1

	var outcome := _plan(
		SmeltingFixture.state(inventory),
		"smelt_ingot_copper",
		SmeltingFixture.content_with_fillers(16)
	)

	assert_true(outcome.is_ok, outcome.code)


func test_it_counts_the_slot_of_a_used_up_input_as_free() -> void:
	# 15 Füller und das Erz: 16 Slots. Das Schmelzen verbraucht das ganze Erz, dessen Slot zählt
	# danach nicht mehr, der neue Barren passt.
	var outcome := _plan(
		SmeltingFixture.state(SmeltingFixture.inventory_with_fillers(15, 2)),
		"smelt_ingot_copper",
		SmeltingFixture.content_with_fillers(15)
	)

	assert_true(outcome.is_ok, outcome.code)


func test_it_does_not_count_the_slot_of_an_input_that_is_only_partly_used_up_as_free() -> void:
	# Wie davor, aber 5 Erz: nach dem Schmelzen bleiben 3 im Slot, er bleibt belegt.
	var outcome := _plan(
		SmeltingFixture.state(SmeltingFixture.inventory_with_fillers(15, 5)),
		"smelt_ingot_copper",
		SmeltingFixture.content_with_fillers(15)
	)

	assert_eq(outcome.code, ErrorCodes.SMELTING_INVENTORY_FULL)


func test_a_recipe_with_an_unknown_output_item_is_a_data_error_with_its_own_code() -> void:
	# Nach GameContent.validate() unmöglich; hier mit einem absichtlich kaputten Inhalt.
	var content := ContentFixture.build_content()
	content.smelting_recipes[0].output_item_id = "does_not_exist"

	var outcome := _plan(
		SmeltingFixture.state({"raw_ore_copper": 2}), "smelt_ingot_copper", content
	)

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.SMELTING_UNKNOWN_OUTPUT_ITEM)
	assert_ne(outcome.code, ErrorCodes.SMELTING_UNKNOWN_RECIPE, "das Rezept ist bekannt")
	assert_ne(outcome.code, ErrorCodes.SMELTING_INVENTORY_FULL, "kein Platzproblem")
	assert_push_error(
		'Rezept "smelt_ingot_copper" hat das unbekannte Ergebnis-Item "does_not_exist"'
	)


func test_planning_does_not_change_the_state() -> void:
	var state := SmeltingFixture.state({"raw_ore_copper": 12})

	_plan(state, "smelt_ingot_copper")

	assert_eq(state.inventory, {"raw_ore_copper": 12})
	assert_eq(state.skills.smelting.xp, 0)
