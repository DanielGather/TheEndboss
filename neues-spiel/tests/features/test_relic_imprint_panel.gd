extends UiStateTestCase

# PRD_Sockel_Praegen 6, Etappe 4: Das Fenster „Prägen“ listet Items mit Sockeln und Relikte im Lager
# (ein 1×2-Relikt passt nicht auf einen Helm, mit Grund), prägt mit Kosten (ohne XP), leert nach
# Rückfrage, und die Zerstören-Rückfrage eines Items warnt vor seinen Relikten. Das Item ist ein
# Warlock-Helm mit `SaveFixture.hat_values` (1 Sockel); sein Name unterscheidet ihn vom Starter-Helm
# im Lager ("Helm", ebenfalls 1 Sockel).

const PanelScene = preload("res://src/features/relic_imprint/relic_imprint_panel.tscn")
const DetailPanelScene = preload("res://src/features/inventory_grid/item_detail_panel.tscn")
const HAT: String = "hat-1"


func _start() -> void:
	var base := new_character_with_inventory({"ingot_copper": 40})
	var storage := base.storage_grid.duplicate()
	storage.append(GridItemEntry.create(HAT, "warlock_helm", 0, 9, 0))
	start_game_with(
		SaveFixture.with_affixes(base.with_storage_grid(storage), HAT, SaveFixture.hat_values())
	)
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

	assert_has(panel.get_item_texts(), "Warlock-Helm  ◇")
	assert_has(panel.get_relic_texts(), "Glutsplitter · Wurf 70 %")
	assert_has(panel.get_relic_texts(), "Seherauge (braucht 2 freie Sockel)")


func test_imprinting_costs_ingots_and_fills_the_socket() -> void:
	_start()
	var panel := _panel()
	panel.select_item(HAT)
	panel.select_relic("relic-0")

	assert_eq(panel.get_imprint_button().text, "Prägen (5 Kupferbarren)")
	panel.get_imprint_button().pressed.emit()

	assert_eq(GameState.get_relics().get_sockets(HAT)[0].relic_id, "glutsplitter")
	assert_eq(GameState.save_data.holdings.get_quantities()["ingot_copper"], 35)
	assert_has(panel.get_item_texts(), "Warlock-Helm  ◆")
	assert_has(panel.get_item_texts(), "Helm  ◇", "der Starter-Helm bleibt leer")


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
	var upgrade_panel := add_child_autofree(DetailPanelScene.instantiate()) as ItemDetailPanel
	upgrade_panel.show_selection(HAT)

	(upgrade_panel.get_node("%DestroyButton") as Button).pressed.emit()

	assert_string_contains(
		(upgrade_panel.get_node("%ConfirmDestroyLabel") as Label).text,
		"Trägt 1 Relikt, das mit zerstört wird."
	)
	(upgrade_panel.get_node("%ConfirmDestroyButton") as Button).pressed.emit()
	assert_false(GameState.get_relics().item_sockets.has(HAT), "die Sockel gehen mit")


# Wunsch von Daniel, 05.12.2026: Die Hinweise passen grammatisch zur Zahl.
func test_salvaging_an_item_warns_about_its_one_relic() -> void:
	_start()
	GameState.imprint_relic(HAT, "relic-0")
	var upgrade_panel := add_child_autofree(DetailPanelScene.instantiate()) as ItemDetailPanel
	upgrade_panel.show_selection(HAT)

	(upgrade_panel.get_node("%SalvageButton") as Button).pressed.emit()

	assert_string_contains(
		(upgrade_panel.get_node("%ConfirmSalvageLabel") as Label).text,
		"Trägt 1 Relikt, das verloren geht."
	)


func test_a_small_relic_needs_one_free_socket() -> void:
	_start()
	GameState.imprint_relic(HAT, "relic-0")
	GameState.add_debug_relic("glutsplitter", 0.5)
	var panel := _panel()

	panel.select_item(HAT)

	assert_has(panel.get_relic_texts(), "Glutsplitter · Wurf 50 % (braucht 1 freien Sockel)")


# Neu (PRD Stäbe/Runen/Passivbaum 7.7, Etappe 6): Die vergebenen Fassungen des Passivbaums stehen
# unter den Items und nehmen ein 1×1-Relikt.


func _start_with_socket(is_allocated: bool) -> void:
	_start()
	if not is_allocated:
		return
	var tree := PassiveTree.build(game_content.passive_tree)
	var nodes := tree.path_to(PackedStringArray(), "socket:fokus_sammler")
	var meta := GameState.save_data.meta_progression.with_kill_count(1000000)
	start_game_with(GameState.save_data.with_meta_progression(meta.with_passive_nodes(nodes)))


func test_an_allocated_tree_socket_is_listed_and_takes_a_small_relic() -> void:
	_start_with_socket(true)
	var panel := _panel()

	assert_has(panel.get_item_texts(), "Fassung: Fokus – Sammler  ◇")
	panel.select_item("tree:fokus_sammler")
	panel.select_relic("relic-0")
	assert_false(panel.get_imprint_button().disabled)
	panel.get_imprint_button().pressed.emit()

	assert_eq(GameState.get_relics().get_sockets("tree:fokus_sammler")[0].relic_id, "glutsplitter")
	assert_has(panel.get_item_texts(), "Fassung: Fokus – Sammler  ◆")


func test_a_large_relic_says_that_it_does_not_fit_a_tree_socket() -> void:
	_start_with_socket(true)
	var panel := _panel()

	panel.select_item("tree:fokus_sammler")

	assert_has(panel.get_relic_texts(), "Seherauge (passt nicht in eine Fassung)")


func test_a_tree_socket_that_is_not_allocated_is_not_listed() -> void:
	_start_with_socket(false)
	var panel := _panel()

	for item_text in panel.get_item_texts():
		assert_false(item_text.begins_with("Fassung"), item_text)
