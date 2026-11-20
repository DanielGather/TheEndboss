extends UiStateTestCase

# PRD_Sockel_Praegen 6, Etappe 4: Das Fenster „Prägen“ listet Items mit Sockeln und Relikte im Lager
# (ein 1×2-Relikt passt nicht auf einen Hut, mit Grund), prägt mit Kosten und XP, leert nach
# Rückfrage, und die Zerstören-Rückfrage eines Items warnt vor seinen Relikten.

const PanelScene = preload("res://src/features/relic_imprint/relic_imprint_panel.tscn")
const UpgradePanelScene = preload("res://src/features/inventory_grid/upgrade_panel.tscn")
const HAT: String = "hat-1"


func _start() -> void:
	var base := new_character_with_inventory({"ingot_copper": 40})
	var storage := base.storage_grid.duplicate()
	storage.append(GridItemEntry.create(HAT, "iron_hat", 0, 9, 0))
	start_game_with(base.with_storage_grid(storage))
	GameState.add_debug_relic("glutsplitter", 0.7)
	GameState.add_debug_relic("seherauge", 1.0)


func _button_with_text(root: Node, text: String) -> Button:
	for child in root.find_children("*", "Button", true, false):
		if (child as Button).text == text:
			return child as Button
	return null


func _panel() -> RelicImprintPanel:
	return add_child_autofree(PanelScene.instantiate()) as RelicImprintPanel


func test_the_lists_show_items_with_sockets_and_relics_with_their_roll() -> void:
	_start()
	var panel := _panel()

	panel.select_item(HAT)

	assert_has(panel.get_item_texts(), "Kupferhut  ◇")
	assert_has(panel.get_relic_texts(), "Glutsplitter · Wurf 70 %")
	assert_has(panel.get_relic_texts(), "Seherauge (braucht 2 freie Sockel)")


func test_imprinting_costs_ingots_and_fills_the_socket() -> void:
	_start()
	var panel := _panel()
	panel.select_item(HAT)
	panel.select_relic("relic-0")

	assert_eq(panel.get_imprint_button().text, "Prägen (5 Kupferbarren, +15 XP)")
	panel.get_imprint_button().pressed.emit()

	assert_eq(GameState.get_relics().get_sockets(HAT)[0].relic_id, "glutsplitter")
	assert_eq(GameState.save_data.holdings.get_quantities()["ingot_copper"], 35)
	assert_has(panel.get_item_texts(), "Kupferhut  ◆")


func test_clearing_asks_first() -> void:
	_start()
	GameState.imprint_relic(HAT, "relic-0")
	var panel := _panel()
	panel.select_item(HAT)
	var clear_button := _button_with_text(panel, "Leeren")

	clear_button.pressed.emit()

	assert_eq(GameState.get_relics().get_sockets(HAT).size(), 1, "erst nachfragen")
	assert_string_contains(
		(panel.get_node("%ConfirmLabel") as Label).text,
		"Glutsplitter (Wurf 70 %) wird dabei zerstört"
	)
	(panel.get_node("%ConfirmButton") as Button).pressed.emit()
	assert_eq(GameState.get_relics().get_sockets(HAT).size(), 0)


func test_destroying_an_item_warns_about_its_relics() -> void:
	_start()
	GameState.imprint_relic(HAT, "relic-0")
	var upgrade_panel := add_child_autofree(UpgradePanelScene.instantiate()) as UpgradePanel
	upgrade_panel.show_selection(HAT)

	(upgrade_panel.get_node("%DestroyButton") as Button).pressed.emit()

	assert_string_contains(
		(upgrade_panel.get_node("%ConfirmDestroyLabel") as Label).text, "Trägt 1 Relikt(e)"
	)
	(upgrade_panel.get_node("%ConfirmDestroyButton") as Button).pressed.emit()
	assert_false(GameState.get_relics().item_sockets.has(HAT), "die Sockel gehen mit")
