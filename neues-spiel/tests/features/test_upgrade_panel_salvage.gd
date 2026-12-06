extends UpgradePanelTestCase

# Neu, ohne TS-Vorlage (PRD Einschmelzen 3.5, Etappe 3): "Einschmelzen" im Verbessern-Fenster, vor
# "Zerstören", mit Rückfrage und Vorschau. Erwartet aus der echten Config: Der Kupferhut (iron_hat)
# hat seit dem Item-Umbau kein Rezept mehr und gibt nur 1 Kleine Essenz, keine Barren und keine XP.


func before_each() -> void:
	super.before_each()
	AudioTestHelper.install_probe([SoundEvent.Id.UI_ITEM_DESTROYED])


func after_each() -> void:
	AudioTestHelper.restore()
	super.after_each()


func _button(panel: UpgradePanel, unique_name: String) -> Button:
	return panel.get_node("%" + unique_name) as Button


func test_the_salvage_button_stands_before_destroy() -> void:
	start_with_hat()
	var panel := build_panel_with_hat_selected()

	var salvage_button := _button(panel, "SalvageButton")
	assert_true(salvage_button.visible)
	assert_eq(salvage_button.text, "Einschmelzen")
	assert_lt(salvage_button.get_index(), _button(panel, "DestroyButton").get_index())


func test_the_question_shows_what_comes_back() -> void:
	start_with_hat()
	var panel := build_panel_with_hat_selected()

	_button(panel, "SalvageButton").pressed.emit()

	assert_true(is_shown(panel, "ConfirmSalvage"))
	assert_false(_button(panel, "SalvageButton").visible)
	var question := label_text(panel, "ConfirmSalvageLabel")
	assert_string_contains(question, "einschmelzen? Du bekommst:")
	assert_string_contains(question, "1× Kleine Essenz")
	assert_false(question.contains("Kupferbarren"), "ohne Rezept keine Barren")
	assert_false(question.contains("-XP"), "ohne Rezept keine Berufs-XP")
	assert_false(question.contains("Upgrade-Stufen"))


func test_an_upgraded_item_warns_that_the_upgrade_is_lost() -> void:
	start_with_hat({}, {HAT: 1} as Dictionary[String, int])
	var panel := build_panel_with_hat_selected()

	_button(panel, "SalvageButton").pressed.emit()

	assert_string_contains(
		label_text(panel, "ConfirmSalvageLabel"), "Upgrade-Stufen werden nicht erstattet."
	)


func test_confirming_salvages_the_item_and_says_what_came_back() -> void:
	start_with_hat()
	var panel := build_panel_with_hat_selected()
	_button(panel, "SalvageButton").pressed.emit()

	_button(panel, "ConfirmSalvageButton").pressed.emit()

	assert_false(GameState.save_data.holdings.has_instance(HAT))
	assert_eq(GameState.save_data.holdings.count_of("essence_small"), 1)
	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.UI_ITEM_DESTROYED), 1)
	assert_true(is_shown(panel, "SalvageDoneLabel"))
	assert_eq(GameState.save_data.holdings.count_of("ingot_copper"), 0)
	assert_eq(label_text(panel, "SalvageDoneLabel"), "Eingeschmolzen: 1× Kleine Essenz")


func test_cancelling_keeps_the_item() -> void:
	start_with_hat()
	var panel := build_panel_with_hat_selected()
	_button(panel, "SalvageButton").pressed.emit()

	_button(panel, "CancelSalvageButton").pressed.emit()

	assert_true(GameState.save_data.holdings.has_instance(HAT))
	assert_false(is_shown(panel, "ConfirmSalvage"))
	assert_true(_button(panel, "SalvageButton").visible)


func test_selecting_another_item_hides_the_question_and_the_message() -> void:
	start_with_hat()
	var panel := build_panel_with_hat_selected()
	_button(panel, "SalvageButton").pressed.emit()

	panel.show_selection(RING)

	assert_false(is_shown(panel, "ConfirmSalvage"))
	assert_false(is_shown(panel, "SalvageDoneLabel"))
