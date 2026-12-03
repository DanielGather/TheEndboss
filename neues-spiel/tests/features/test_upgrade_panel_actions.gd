extends UpgradePanelTestCase

# Zu test_upgrade_panel.gd: das Verbessern über `GameState.upgrade_item`, die Meldung je Code
# (`ITEM_UPGRADE_*`, Wortlaut der Domain, rot unter dem Knopf) und jede Verbindung des Panels zu den
# Signalen des `GameState` (PATTERNS 23: je Signal ein Test, der den Stand hinter dem Rücken des
# Panels ändert und nur das eine Signal auslöst). Der Knopf ist aus, solange `check_item_upgrade`
# ablehnt; die Meldungen unter dem Knopf kommen deshalb nur zustande, wenn sich der Stand ändert,
# ohne dass das Panel es bemerkt hat. Das stellen die Tests so nach. Erwartete Werte: siehe
# `UpgradePanelTestCase` (iron_hat: 2, 4 und 6 Kupferbarren für Stufe 1, 2 und 3).


func _press_upgrade(panel: UpgradePanel) -> void:
	upgrade_button(panel).pressed.emit()


func _feedback_text(panel: UpgradePanel) -> String:
	return label_text(panel, "FeedbackLabel")


# Verbessern


func test_pressing_the_button_raises_the_level_and_takes_the_material() -> void:
	start_with_hat({"ingot_copper": 5})
	var panel := build_panel_with_hat_selected()

	_press_upgrade(panel)

	assert_eq(GameState.save_data.item_upgrades, {HAT: 1})
	assert_eq(
		SaveFixture.material_quantities(GameState.save_data.holdings, GameState.game_content),
		{"ingot_copper": 3}
	)


func test_pressing_the_button_saves_once() -> void:
	start_with_hat({"ingot_copper": 5})
	var panel := build_panel_with_hat_selected()

	_press_upgrade(panel)

	assert_eq(repository.saved_documents.size(), 1, "genau einmal gespeichert")
	assert_eq(repository.saved_documents[0], GameState.save_data.to_dict())


func test_after_the_upgrade_the_panel_shows_the_next_step() -> void:
	start_with_hat({"ingot_copper": 5})
	var panel := build_panel_with_hat_selected()

	_press_upgrade(panel)

	assert_eq(label_text(panel, "LevelLabel"), "Stufe 1 / 3 · +5 % auf alle Werte")
	assert_eq(label_text(panel, "NextStepHeading"), "NÄCHSTE STUFE: +10 % (GESAMT +15 %)")
	assert_eq(cost_lines(panel), ["Kupferbarren 4 nötig · 3 da"] as Array[String])
	assert_true(upgrade_button(panel).disabled, "für Stufe 2 fehlt ein Barren")
	assert_eq(label_text(panel, "BlockedLabel"), "Nicht genug Material")


func test_upgrading_an_item_in_the_active_grid_changes_the_stats_at_once() -> void:
	start_with_hat({"ingot_copper": 5})
	var panel := build_panel_with_hat_selected()
	watch_signals(GameState)

	_press_upgrade(panel)

	assert_signal_emit_count(GameState, "stats_changed", 1)
	# 100 Basis + 5 * 1,05 Leben.
	assert_almost_eq(GameState.get_final_stats().max_hp.total, 105.25, 0.0001)


func test_upgrading_an_item_in_the_storage_leaves_the_stats_alone() -> void:
	start_with_hat({"ingot_copper": 5, "ingot_iron": 5})
	var panel := build_panel()
	panel.show_selection(RING)
	watch_signals(GameState)

	_press_upgrade(panel)

	assert_signal_emit_count(GameState, "item_upgrades_changed", 1)
	assert_signal_not_emitted(GameState, "stats_changed")


func test_a_successful_upgrade_shows_no_message() -> void:
	start_with_hat({"ingot_copper": 5})
	var panel := build_panel_with_hat_selected()

	_press_upgrade(panel)

	assert_false(is_shown(panel, "FeedbackLabel"))


func test_the_item_can_be_upgraded_step_by_step_to_the_highest_level() -> void:
	# 2 + 4 + 6 = 12 Kupferbarren für alle drei Stufen.
	start_with_hat({"ingot_copper": 12})
	var panel := build_panel_with_hat_selected()

	_press_upgrade(panel)
	_press_upgrade(panel)
	_press_upgrade(panel)

	assert_eq(GameState.save_data.item_upgrades, {HAT: 3})
	assert_eq(
		SaveFixture.material_quantities(GameState.save_data.holdings, GameState.game_content), {}
	)
	assert_eq(label_text(panel, "MaxLevelLabel"), "Höchste Stufe erreicht.")
	assert_false(is_shown(panel, "UpgradeButton"))


# Meldungen je Code: Der Stand hat sich geändert, ohne dass das Panel es bemerkt hat


func test_material_that_vanished_is_reported() -> void:
	start_with_hat({"ingot_copper": 2})
	var panel := build_panel_with_hat_selected()
	GameState.save_data = SaveFixture.with_only_materials(
		GameState.save_data, {}, GameState.game_content
	)
	var state_before := GameState.save_data

	_press_upgrade(panel)

	assert_eq(_feedback_text(panel), "Nicht genug Material")
	assert_same(GameState.save_data, state_before, "der Stand bleibt unverändert")
	assert_eq(repository.saved_documents.size(), 0, "nichts gespeichert")


func test_a_level_that_became_the_highest_is_reported() -> void:
	start_with_hat({"ingot_copper": 99})
	var panel := build_panel_with_hat_selected()
	var item_upgrades: Dictionary[String, int] = {HAT: 3}
	GameState.save_data = GameState.save_data.with_item_upgrades(item_upgrades)

	_press_upgrade(panel)

	assert_eq(_feedback_text(panel), "Dieses Item hat die höchste Stufe erreicht.")
	assert_eq(repository.saved_documents.size(), 0)


func test_an_item_that_left_the_grids_is_reported() -> void:
	start_with_hat({"ingot_copper": 2})
	var panel := build_panel_with_hat_selected()
	var no_items: Array[GridItemEntry] = []
	GameState.save_data = GameState.save_data.with_active_grid(no_items)

	_press_upgrade(panel)

	assert_eq(_feedback_text(panel), "Dieses Item liegt in keinem Inventar.")
	assert_eq(repository.saved_documents.size(), 0)


func test_an_item_that_lost_its_steps_is_reported() -> void:
	var content := ContentFixture.build_content()
	GameState.setup(content, SaveService)
	var active: Array[GridItemEntry] = [GridItemEntry.create(HAT, "iron_hat", 0, 0, 0)]
	repository.load_outcome = LoadedSave.create(
		(
			SaveFixture
			. with_materials(SaveData.create_new(content), {"ingot_copper": 9}, content)
			. with_active_grid(active)
		)
	)
	GameState.start()
	var panel := build_panel_with_hat_selected()
	content.item_upgrade_config.upgrades[0].steps = [] as Array[ItemUpgradeStepDef]

	_press_upgrade(panel)

	assert_eq(_feedback_text(panel), "Dieses Item lässt sich nicht verbessern.")


func test_a_refused_upgrade_is_shown_in_red() -> void:
	start_with_hat({"ingot_copper": 2})
	var panel := build_panel_with_hat_selected()
	GameState.save_data = SaveFixture.with_only_materials(
		GameState.save_data, {}, GameState.game_content
	)

	_press_upgrade(panel)

	var feedback_label := panel.get_node("%FeedbackLabel") as Label
	assert_true(feedback_label.visible)
	assert_eq(feedback_label.theme_type_variation, &"DangerLabel")


func test_the_message_goes_away_with_the_next_success() -> void:
	start_with_hat({"ingot_copper": 2})
	var panel := build_panel_with_hat_selected()
	var emptied := SaveFixture.with_only_materials(GameState.save_data, {}, GameState.game_content)
	var filled := GameState.save_data
	GameState.save_data = emptied
	_press_upgrade(panel)
	assert_true(is_shown(panel, "FeedbackLabel"))

	GameState.save_data = filled
	_press_upgrade(panel)

	assert_false(is_shown(panel, "FeedbackLabel"))


func test_choosing_another_item_takes_the_message_away() -> void:
	start_with_hat({"ingot_copper": 2})
	var panel := build_panel_with_hat_selected()
	GameState.save_data = SaveFixture.with_only_materials(
		GameState.save_data, {}, GameState.game_content
	)
	_press_upgrade(panel)

	panel.show_selection(RING)

	assert_false(is_shown(panel, "FeedbackLabel"))


func test_pressing_without_a_choice_does_nothing() -> void:
	start_with_hat({"ingot_copper": 9})
	var panel := build_panel()
	var state_before := GameState.save_data

	panel._on_upgrade_button_pressed()

	assert_same(GameState.save_data, state_before)
	assert_eq(repository.saved_documents.size(), 0)
	assert_false(is_shown(panel, "FeedbackLabel"))


# Signale des GameState (je Verbindung ein Test)


func test_the_panel_follows_inventory_changed() -> void:
	start_with_hat({"ingot_copper": 1})
	var panel := build_panel_with_hat_selected()
	GameState.save_data = SaveFixture.with_only_materials(
		GameState.save_data, {"ingot_copper": 7}, GameState.game_content
	)

	GameState.inventory_changed.emit()

	assert_eq(cost_lines(panel), ["Kupferbarren 2 nötig · 7 da"] as Array[String])
	assert_false(upgrade_button(panel).disabled)


func test_the_panel_follows_item_upgrades_changed() -> void:
	start_with_hat({"ingot_copper": 9})
	var panel := build_panel_with_hat_selected()
	var item_upgrades: Dictionary[String, int] = {HAT: 2}
	GameState.save_data = GameState.save_data.with_item_upgrades(item_upgrades)

	GameState.item_upgrades_changed.emit()

	assert_eq(label_text(panel, "LevelLabel"), "Stufe 2 / 3 · +15 % auf alle Werte")


func test_the_panel_follows_grid_changed_when_the_item_leaves() -> void:
	start_with_hat({"ingot_copper": 9})
	var panel := build_panel_with_hat_selected()
	var no_items: Array[GridItemEntry] = []
	GameState.save_data = GameState.save_data.with_active_grid(no_items)

	GameState.grid_changed.emit()

	assert_true(is_shown(panel, "NoSelectionLabel"), "nichts mehr gewählt")
	assert_false(is_shown(panel, "Content"))


func test_the_panel_follows_the_load_state() -> void:
	start_with_hat({"ingot_copper": 9})
	var panel := build_panel_with_hat_selected()
	GameState.save_data = null
	GameState.load_state = GameState.LoadState.NOT_LOADED

	GameState.load_state_changed.emit(GameState.LoadState.NOT_LOADED)

	assert_true(is_shown(panel, "NoSelectionLabel"))
