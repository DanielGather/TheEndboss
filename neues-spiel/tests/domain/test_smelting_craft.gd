extends GutTest

# Neu geschrieben, ohne TS-Vorlage (Beschluss 20): In TheIdle schmilzt die Zeit-Engine
# (`resolveProcessing` in processing.ts); nur die Schmiede stellt sofort her. Vorbild für Aufbau und
# Tests ist smithingCraft.test.ts, die Regeln kommen aus den Rezepten: Material, Freischaltung und
# Menge (die Freischaltung im Einzelnen prüft test_recipe_unlock.gd). Diese Datei prüft
# `plan_smelting_craft`, `apply_smelting_craft` steht in
# test_smelting_craft_apply.gd.
#
# Erwartete Werte (von Hand aus recipes.config.ts, nicht aus dem Godot-Code):
#   smelt_ingot_copper:  frei,              10 raw_ore_copper -> 1 ingot_copper
#   smelt_ingot_iron:    ab Krypta Stufe 1, 10 raw_ore_iron   -> 1 ingot_iron
# Die Tests zum Platz nutzen einen kleinen Inhalt (`SmeltingFixture`: 2 Erz -> 1 Barren, ein Lager
# mit wenigen Feldern): Material liegt als Stapel im Lager, das Ergebnis braucht ein freies Feld
# oder einen Stapel, auf den es passt.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"

var _game_content: GameContent


func before_all() -> void:
	_game_content = load(GAME_CONTENT_PATH) as GameContent


func _plan(state: CraftingState, recipe_id: String, content: GameContent = null) -> Outcome:
	var used_content := _game_content if content == null else content
	return SmeltingCraft.plan_smelting_craft(state, recipe_id, used_content)


func test_it_approves_a_known_free_recipe_when_the_material_is_there() -> void:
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


func test_a_jeweler_recipe_id_is_unknown_to_the_smelter() -> void:
	# Schmiede-Rezepte gibt es seit dem Item-Umbau nicht mehr; ein Rahmen-Rezept des Juweliers
	# (20 Kupferbarren) ist das Rezept eines anderen Berufs.
	var outcome := _plan(SmeltingFixture.state({"ingot_copper": 20}), "craft_copper_bar_frame")

	assert_eq(outcome.code, ErrorCodes.SMELTING_UNKNOWN_RECIPE)


func test_it_rejects_a_recipe_whose_requirement_is_not_met() -> void:
	# smelt_ingot_iron braucht Krypta Stufe 1; betreten allein reicht nicht.
	var state := SmeltingFixture.state({"raw_ore_iron": 10}, SmeltingFixture.crypt_cleared(0))

	var outcome := _plan(state, "smelt_ingot_iron")

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.RECIPE_LOCKED)
	assert_eq(outcome.message, "Schaffe Krypta Stufe 1")


func test_it_accepts_a_recipe_at_exactly_the_required_tier() -> void:
	var state := SmeltingFixture.state({"raw_ore_iron": 10}, SmeltingFixture.crypt_cleared(1))

	var outcome := _plan(state, "smelt_ingot_iron")

	assert_true(outcome.is_ok, outcome.code)


func test_it_rejects_when_the_material_is_not_enough() -> void:
	# smelt_ingot_copper braucht 10 Kupfererz.
	var outcome := _plan(SmeltingFixture.state({"raw_ore_copper": 9}), "smelt_ingot_copper")

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.RECIPE_MISSING_MATERIALS)
	assert_eq(outcome.message, "Nicht genug Material.")


func test_it_checks_the_lock_before_the_material() -> void:
	var outcome := _plan(SmeltingFixture.state({}), "smelt_ingot_iron")

	assert_eq(outcome.code, ErrorCodes.RECIPE_LOCKED)


func test_it_rejects_a_result_that_finds_no_free_cell_so_no_material_is_lost() -> void:
	# Ein Feld im Lager, 3 Erz liegen darin: Nach dem Schmelzen bleibt 1 Erz, das Feld bleibt
	# belegt, der Barren hat keinen Platz. Die Referenz buchte das Material ab und verwarf den
	# Barren still.
	var content := SmeltingFixture.content_with_storage(Vector2i(1, 1))
	var state := SmeltingFixture.state_in({"raw_ore_copper": 3}, content)

	var outcome := _plan(state, "smelt_ingot_copper", content)

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.SMELTING_INVENTORY_FULL)
	assert_eq(state.holdings.count_of("raw_ore_copper"), 3, "geplant, nicht ausgeführt")


func test_it_accepts_a_result_that_stacks_onto_an_item_already_held_even_in_a_full_storage(
) -> void:
	# Zwei Felder, beide belegt (Erz und Barren): Der neue Barren legt sich auf den Stapel.
	var content := SmeltingFixture.content_with_storage(Vector2i(2, 1))
	var state := SmeltingFixture.state_in({"raw_ore_copper": 3, "ingot_copper": 1}, content)

	var outcome := _plan(state, "smelt_ingot_copper", content)

	assert_true(outcome.is_ok, outcome.code)


func test_it_counts_the_cell_of_a_used_up_input_as_free() -> void:
	# Ein Feld, 2 Erz: Das Schmelzen verbraucht den ganzen Stapel, sein Feld ist danach frei und
	# der neue Barren passt.
	var content := SmeltingFixture.content_with_storage(Vector2i(1, 1))

	var outcome := _plan(
		SmeltingFixture.state_in({"raw_ore_copper": 2}, content), "smelt_ingot_copper", content
	)

	assert_true(outcome.is_ok, outcome.code)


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

	assert_eq(state.holdings.count_of("raw_ore_copper"), 12)
