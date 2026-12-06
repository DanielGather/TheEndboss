extends GameStateTestCase

# Neu, ohne TS-Vorlage: `GameState.check_grid_move` und `GameState.check_item_upgrade` fragen, ob
# ein Verschieben bzw. Verbessern jetzt gelingen würde, ohne es auszuführen. In TheIdle ruft
# `InventoryGrids.tsx` dafür `planGridMove` und `UpgradePanel.tsx` `planItemUpgrade` mit dem Zustand
# des Stores selbst auf; hier liest die Oberfläche nur den `GameState` (Beschluss 35, PATTERNS 23)
# und bekommt dasselbe Ergebnis wie `move_grid_item` und `upgrade_item`: Erfolg oder den Fehlschlag
# mit Code und Meldung der Domain. Die Fragen ändern nichts, melden kein Signal und speichern
# nicht; das Raster stellt sie bei jeder Mausbewegung über dem Raster (Vorschau grün oder rot).
#
# Erwartete Werte (aus der Config, von Hand): gear_head 2 x 2 Zellen, gear_shoulders 3 x 1 Zellen,
# aktives Raster 4 x 6 (Spalten 0 bis 3, Zeilen 0 bis 5), Lager 12 x 12; die Starter-Items liegen im
# Lager bei Spalte 0, Zeile 0. gear_head hat drei Upgrade-Schritte (+5/+10/+15 % zu 2/4/6
# Kupferbarren).

const SHOULDERS: String = "shoulders-1"

# Verschieben


func _character_with_shoulders_in_the_storage() -> SaveData:
	var base := character_with_inventory({})
	var storage: Array[GridItemEntry] = []
	storage.append_array(base.storage_grid)
	storage.append(GridItemEntry.create(SHOULDERS, "gear_shoulders", 6, 0, 0))
	return base.with_storage_grid(storage)


func _move_to_active(instance_id: String, column: int, row: int, quarter_turns: int) -> GridMove:
	return GridMove.create(
		instance_id, GridLayouts.GridName.ACTIVE, GridPlacement.create(column, row, quarter_turns)
	)


func test_a_valid_move_is_ok() -> void:
	start_with(character_with_hat_in_the_storage())

	var outcome := game_state.check_grid_move(_move_to_active(HAT, 2, 2, 0))

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])


func test_an_occupied_target_names_the_code_and_the_message_of_the_move() -> void:
	# Der Hut liegt im aktiven Raster bei 0,0 (Zellen 0..1, 0..1); das Starter-Item soll bei 1,1 hin.
	start_with(character_with_hat_in_the_active_grid())

	var outcome := game_state.check_grid_move(_move_to_active("starter-0-gear_head", 1, 1, 0))

	assert_eq(outcome.code, ErrorCodes.GRID_OVERLAP)
	assert_eq(outcome.message, "Das Item überlappt ein anderes Item.")


func test_a_target_beyond_the_edge_names_the_code_and_the_message_of_the_move() -> void:
	# Der Hut ist 2 breit: Ab Spalte 7 ragt er über die Spalten 0 bis 7 hinaus.
	start_with(character_with_hat_in_the_storage())

	var outcome := game_state.check_grid_move(_move_to_active(HAT, 7, 0, 0))

	assert_eq(outcome.code, ErrorCodes.GRID_OUT_OF_BOUNDS)
	assert_eq(outcome.message, "Das Item ragt über den Rand des Rasters hinaus.")


func test_a_negative_position_is_out_of_bounds() -> void:
	# Die Geometrie darf Positionen außerhalb liefern (`pointer_to_grid_position`); die Domain
	# lehnt sie ab.
	start_with(character_with_hat_in_the_storage())

	var outcome := game_state.check_grid_move(_move_to_active(HAT, -1, -1, 0))

	assert_eq(outcome.code, ErrorCodes.GRID_OUT_OF_BOUNDS)


func test_an_unknown_instance_is_named() -> void:
	start_with(character_with_hat_in_the_storage())

	var outcome := game_state.check_grid_move(_move_to_active("no-such-instance", 0, 0, 0))

	assert_eq(outcome.code, ErrorCodes.GRID_ITEM_NOT_FOUND)


func test_the_rotation_of_the_move_counts() -> void:
	# Die Schultern sind 3 x 1: Bei Spalte 6 ragen sie (Spalten 6 bis 8) über den Rand, einmal
	# gedreht (1 x 3) liegen sie in Spalte 6, Zeilen 0 bis 2.
	start_with(_character_with_shoulders_in_the_storage())

	var upright := game_state.check_grid_move(_move_to_active(SHOULDERS, 6, 0, 0))
	var turned := game_state.check_grid_move(_move_to_active(SHOULDERS, 6, 0, 1))

	assert_eq(upright.code, ErrorCodes.GRID_OUT_OF_BOUNDS)
	assert_true(turned.is_ok, "%s: %s" % [turned.code, turned.message])


func test_an_item_may_stay_where_it_is_with_another_rotation() -> void:
	# Das Item ignoriert beim Prüfen seine eigene alte Lage (sonst ließe es sich nicht drehen).
	start_with(character_with_hat_in_the_active_grid())

	var outcome := game_state.check_grid_move(_move_to_active(HAT, 0, 0, 1))

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])


func test_without_a_game_the_grid_check_says_so() -> void:
	var outcome := game_state.check_grid_move(_move_to_active(HAT, 0, 0, 0))

	assert_eq(outcome.code, ErrorCodes.GAME_STATE_NOT_LOADED)


func test_the_grid_check_changes_nothing_and_saves_nothing() -> void:
	start_with(character_with_hat_in_the_storage())
	var state_before := game_state.save_data

	var outcome := game_state.check_grid_move(_move_to_active(HAT, 2, 2, 0))

	assert_true(outcome.is_ok)
	assert_same(game_state.save_data, state_before, "der Zustand bleibt dasselbe Objekt")
	assert_not_saved()
	for signal_name: String in ["stats_changed", "grid_changed", "inventory_changed"]:
		assert_signal_not_emitted(game_state, signal_name)


func test_the_grid_check_agrees_with_the_move() -> void:
	# Was die Frage ablehnt, lehnt das Verschieben mit demselben Code ab; was sie erlaubt, gelingt.
	start_with(character_with_hat_in_the_storage())
	var refused_move := _move_to_active(HAT, 3, 0, 0)
	var refused_check := game_state.check_grid_move(refused_move)
	var refused_result := game_state.move_grid_item(refused_move)
	assert_eq(refused_result.code, refused_check.code)

	var allowed_move := _move_to_active(HAT, 2, 2, 0)
	var allowed_check := game_state.check_grid_move(allowed_move)
	var allowed_result := game_state.move_grid_item(allowed_move)
	assert_true(allowed_check.is_ok)
	assert_true(allowed_result.is_ok)


# Verbessern


func test_an_upgrade_with_material_is_ok() -> void:
	start_with(character_with_set_helm_in_the_active_grid({"ingot_iron": 2}))

	var outcome := game_state.check_item_upgrade(SET_HELM)

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])


func test_an_item_in_the_storage_can_be_upgraded_too() -> void:
	start_with(character_with_set_helm_in_the_storage({"ingot_iron": 2}))

	assert_true(game_state.check_item_upgrade(SET_HELM).is_ok)


func test_missing_material_names_the_code_and_the_message_of_the_upgrade() -> void:
	start_with(character_with_set_helm_in_the_active_grid({"ingot_iron": 1}))

	var outcome := game_state.check_item_upgrade(SET_HELM)

	assert_eq(outcome.code, ErrorCodes.ITEM_UPGRADE_MISSING_MATERIALS)
	assert_eq(outcome.message, "Nicht genug Material")


func test_an_unknown_instance_is_named_by_the_upgrade_check() -> void:
	start_with(character_with_set_helm_in_the_active_grid({"ingot_iron": 2}))

	var outcome := game_state.check_item_upgrade("no-such-instance")

	assert_eq(outcome.code, ErrorCodes.ITEM_UPGRADE_UNKNOWN_INSTANCE)
	assert_eq(outcome.message, "Dieses Item liegt in keinem Inventar.")


func test_the_highest_level_is_named() -> void:
	var item_upgrades: Dictionary[String, int] = {SET_HELM: 3}
	start_with(
		character_with_set_helm_in_the_active_grid({"ingot_iron": 100}).with_item_upgrades(
			item_upgrades
		)
	)

	var outcome := game_state.check_item_upgrade(SET_HELM)

	assert_eq(outcome.code, ErrorCodes.ITEM_UPGRADE_MAX_LEVEL)
	assert_eq(outcome.message, "Dieses Item hat die höchste Stufe erreicht.")


func test_an_item_without_steps_is_not_upgradable() -> void:
	var content := ContentFixture.build_content()
	content.item_upgrade_config.upgrades[0].steps = [] as Array[ItemUpgradeStepDef]
	game_state.setup(content, save_service)
	var active_grid: Array[GridItemEntry] = [GridItemEntry.create(HAT, "gear_head", 0, 0, 0)]
	repository.load_outcome = LoadedSave.create(
		(
			SaveFixture
			. with_materials(SaveData.create_new(content), {"ingot_copper": 9}, content)
			. with_active_grid(active_grid)
		)
	)
	game_state.load_game()

	var outcome := game_state.check_item_upgrade(HAT)

	assert_eq(outcome.code, ErrorCodes.ITEM_UPGRADE_NOT_UPGRADABLE)
	assert_eq(outcome.message, "Dieses Item lässt sich nicht verbessern.")


func test_without_a_game_the_upgrade_check_says_so() -> void:
	var outcome := game_state.check_item_upgrade(HAT)

	assert_eq(outcome.code, ErrorCodes.GAME_STATE_NOT_LOADED)


func test_the_upgrade_check_changes_nothing_and_saves_nothing() -> void:
	start_with(character_with_set_helm_in_the_active_grid({"ingot_iron": 2}))
	var state_before := game_state.save_data

	var outcome := game_state.check_item_upgrade(SET_HELM)

	assert_true(outcome.is_ok)
	assert_same(game_state.save_data, state_before, "der Zustand bleibt dasselbe Objekt")
	assert_not_saved()
	for signal_name: String in ["stats_changed", "item_upgrades_changed", "inventory_changed"]:
		assert_signal_not_emitted(game_state, signal_name)


func test_the_upgrade_check_agrees_with_the_upgrade() -> void:
	start_with(character_with_set_helm_in_the_active_grid({"ingot_iron": 1}))
	var refused_check := game_state.check_item_upgrade(SET_HELM)
	var refused_result := game_state.upgrade_item(SET_HELM)
	assert_eq(refused_result.code, refused_check.code)

	start_with(character_with_set_helm_in_the_active_grid({"ingot_iron": 2}))
	var allowed_check := game_state.check_item_upgrade(SET_HELM)
	var allowed_result := game_state.upgrade_item(SET_HELM)
	assert_true(allowed_check.is_ok)
	assert_true(allowed_result.is_ok)
