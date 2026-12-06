extends UpgradePanelTestCase

# Zu test_upgrade_panel.gd: der Knopf "Verbessern" und die Zustände ohne nächste Stufe. Der Grund,
# warum ein Verbessern nicht geht, kommt von `GameState.check_item_upgrade` (Code und Meldung der
# Domain, `plan_item_upgrade`): `ITEM_UPGRADE_MISSING_MATERIALS` ("Nicht genug Material") steht
# unter dem Knopf, bei `ITEM_UPGRADE_MAX_LEVEL` und `ITEM_UPGRADE_NOT_UPGRADABLE` gibt es keinen
# Knopf, sondern einen Text (wie in der Referenz: "Höchste Stufe erreicht." und "Nicht
# verbesserbar"). Erwartete Werte: siehe `UpgradePanelTestCase`.


func _start_with_an_item_that_has_no_steps() -> UpgradePanel:
	# Der kleine Inhalt der Config-Tests mit einem Item ohne Upgrade-Schritte.
	var content := ContentFixture.build_content()
	content.item_upgrade_config.upgrades[0].steps = [] as Array[ItemUpgradeStepDef]
	GameState.setup(content, SaveService)
	var active: Array[GridItemEntry] = [GridItemEntry.create(HAT, "gear_head", 0, 0, 0)]
	repository.load_outcome = LoadedSave.create(
		(
			SaveFixture
			. with_materials(SaveData.create_new(content), {"ingot_copper": 9}, content)
			. with_active_grid(active)
		)
	)
	GameState.start()
	var panel := build_panel()
	panel.show_selection(HAT)
	return panel


# Knopf


func test_the_button_has_the_text_of_the_reference_project() -> void:
	start_with_hat({"ingot_iron": 2})
	var panel := build_panel_with_hat_selected()

	assert_eq(upgrade_button(panel).text, "Verbessern")


func test_with_enough_material_the_button_is_on() -> void:
	start_with_hat({"ingot_iron": 2})
	var panel := build_panel_with_hat_selected()

	assert_true(is_shown(panel, "UpgradeButton"))
	assert_false(upgrade_button(panel).disabled)
	assert_false(is_shown(panel, "BlockedLabel"), "kein Grund nötig")


func test_with_too_little_material_the_button_is_off_and_says_why() -> void:
	start_with_hat({"ingot_iron": 1})
	var panel := build_panel_with_hat_selected()

	assert_true(upgrade_button(panel).disabled)
	assert_true(is_shown(panel, "BlockedLabel"))
	assert_eq(label_text(panel, "BlockedLabel"), "Nicht genug Material")


func test_the_reason_is_the_message_of_the_domain() -> void:
	# Dieselbe Entscheidung wie beim Verbessern: GameState.check_item_upgrade.
	start_with_hat({"ingot_iron": 1})
	var panel := build_panel_with_hat_selected()

	var reason := GameState.check_item_upgrade(HAT)

	assert_eq(reason.code, ErrorCodes.ITEM_UPGRADE_MISSING_MATERIALS)
	assert_eq(label_text(panel, "BlockedLabel"), reason.message)


func test_exactly_the_needed_amount_is_enough() -> void:
	start_with_hat({"ingot_iron": 2})
	var panel := build_panel_with_hat_selected()

	assert_false(upgrade_button(panel).disabled)
	assert_eq(cost_lines(panel), ["Eisenbarren 2 nötig · 2 da"] as Array[String])


# Höchste Stufe (ITEM_UPGRADE_MAX_LEVEL)


func test_on_the_highest_level_the_panel_says_so_and_has_no_button() -> void:
	start_with_hat({"ingot_iron": 99}, {HAT: 3})
	var panel := build_panel_with_hat_selected()

	assert_true(is_shown(panel, "MaxLevelLabel"))
	assert_eq(label_text(panel, "MaxLevelLabel"), "Höchste Stufe erreicht.")
	assert_false(is_shown(panel, "UpgradeButton"))
	assert_false(is_shown(panel, "BlockedLabel"))


func test_on_the_highest_level_there_is_no_next_step() -> void:
	start_with_hat({"ingot_iron": 99}, {HAT: 3})
	var panel := build_panel_with_hat_selected()

	assert_eq(label_text(panel, "LevelLabel"), "Stufe 3 / 3 · +15 % auf alle Werte")
	assert_false(is_shown(panel, "CostHeading"))
	assert_false(is_shown(panel, "Materials"))


func test_on_the_highest_level_the_current_values_are_still_shown() -> void:
	# Warlock-Helm (9 Leben) auf Stufe 3 (+15 %): 9 * 1,15 = 10,35 Leben.
	start_with_hat({"ingot_iron": 99}, {HAT: 3})
	var panel := build_panel_with_hat_selected()

	assert_true(is_shown(panel, "NextStepHeading"))
	assert_eq(label_text(panel, "NextStepHeading"), "AKTUELLE WERTE")
	assert_true(is_shown(panel, "StatList"))
	var lines := stat_lines(panel)
	assert_gt(lines.size(), 0, "die gewürfelten Werte des Stücks stehen da")
	if lines.is_empty():
		return
	assert_eq(lines[0], "+10,35 Leben")


func test_below_the_highest_level_the_max_text_is_hidden() -> void:
	start_with_hat({"ingot_iron": 99}, {HAT: 2})
	var panel := build_panel_with_hat_selected()

	assert_false(is_shown(panel, "MaxLevelLabel"))
	assert_true(is_shown(panel, "NextStepHeading"))


# Nicht verbesserbar (ITEM_UPGRADE_NOT_UPGRADABLE)


func test_an_item_without_steps_says_it_is_not_upgradable() -> void:
	var panel := _start_with_an_item_that_has_no_steps()

	assert_eq(label_text(panel, "LevelLabel"), "Nicht verbesserbar")
	assert_false(is_shown(panel, "UpgradeButton"))
	assert_false(is_shown(panel, "Materials"))
	assert_eq(label_text(panel, "NextStepHeading"), "AKTUELLE WERTE")
	assert_true(is_shown(panel, "StatList"), "die Werte des Items stehen trotzdem da")


func test_an_item_without_steps_has_no_pips() -> void:
	var panel := _start_with_an_item_that_has_no_steps()

	assert_false(is_shown(panel, "LevelPips"))


func test_an_item_without_steps_is_not_on_the_highest_level() -> void:
	var panel := _start_with_an_item_that_has_no_steps()

	assert_false(is_shown(panel, "MaxLevelLabel"), "es gibt keine Stufen, die man erreichen könnte")


# Zerstören (mit Rückfrage)


func _destroy_button(panel: UpgradePanel) -> Button:
	return panel.get_node("%DestroyButton") as Button


func test_the_destroy_button_asks_before_it_destroys() -> void:
	start_with_hat()
	var panel := build_panel_with_hat_selected()

	_destroy_button(panel).pressed.emit()

	assert_true(is_shown(panel, "ConfirmDestroy"))
	assert_false(is_shown(panel, "DestroyButton"))
	assert_true(
		label_text(panel, "ConfirmDestroyLabel").begins_with("Warlock-Helm wirklich zerstören?")
	)
	assert_true(GameState.save_data.active_grid.size() > 0, "noch nichts zerstört")


func test_cancelling_keeps_the_item() -> void:
	start_with_hat()
	var panel := build_panel_with_hat_selected()
	_destroy_button(panel).pressed.emit()

	(panel.get_node("%CancelDestroyButton") as Button).pressed.emit()

	assert_false(is_shown(panel, "ConfirmDestroy"))
	assert_true(is_shown(panel, "DestroyButton"))
	assert_eq(GameState.save_data.active_grid.size(), 1)


func test_confirming_destroys_the_item_and_its_level() -> void:
	start_with_hat({}, {HAT: 2})
	var panel := build_panel_with_hat_selected()
	_destroy_button(panel).pressed.emit()

	(panel.get_node("%ConfirmDestroyButton") as Button).pressed.emit()

	assert_eq(GameState.save_data.active_grid.size(), 0)
	assert_false(GameState.save_data.item_upgrades.has(HAT))
	assert_false(is_shown(panel, "Content"), "das Item ist weg, nichts mehr gewählt")


func test_choosing_another_item_closes_the_question() -> void:
	start_with_hat()
	var panel := build_panel_with_hat_selected()
	_destroy_button(panel).pressed.emit()

	panel.show_selection(RING)

	assert_false(is_shown(panel, "ConfirmDestroy"))
	assert_true(is_shown(panel, "DestroyButton"))
