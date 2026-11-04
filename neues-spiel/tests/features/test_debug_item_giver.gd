extends UiStateTestCase

# Neu, ohne TS-Vorlage (Beschluss 23): Der Debug-Item-Geber gibt Rohstoffe und Barren, damit
# Schmelze und Schmiede vor dem Dungeon testbar sind (ohne Bergbau gibt es vor dem Dungeon keine
# Rohstoffquelle). Er bucht über `GameState.collect_dungeon_loot`, nicht an den Spielregeln vorbei:
# Die 16-Slot-Regel gilt, und der `SaveService` speichert. Er gehört nur in den Debug-Build (Regel
# 10: Dev-Funktionen nur mit `OS.is_debug_build()`).

const DebugItemGiverScene = preload("res://src/features/debug/debug_item_giver.tscn")


func _build_giver() -> DebugItemGiver:
	return add_child_autofree(DebugItemGiverScene.instantiate()) as DebugItemGiver


func _buttons(giver: DebugItemGiver) -> Array[Button]:
	var buttons: Array[Button] = []
	for button in giver.get_node("%ButtonGrid").get_children():
		buttons.append(button as Button)
	return buttons


func _message_text(giver: DebugItemGiver) -> String:
	return (giver.get_node("%MessageLabel") as Label).text


func test_there_is_one_button_for_each_ore_ingot_and_frame_in_the_order_of_the_content() -> void:
	var giver := _build_giver()

	var texts: Array[String] = []
	for button in _buttons(giver):
		texts.append(button.text)
	assert_eq(
		texts,
		(
			[
				"+10 Kupfererz",
				"+10 Eisenerz",
				"+10 Mithril-Erz",
				"+10 Kupferbarren",
				"+10 Eisenbarren",
				"+10 Mithril-Barren",
				"[Groß] Kupferner Keilrahmen ins Lager",
				"[Groß] Kristall ins Lager",
				"[Groß] Treppe ins Lager",
				"[Groß] Blitz ins Lager",
				"[Groß] Riegel ins Lager",
				"[Groß] Säulenrahmen ins Lager",
				"[Klein] Fassung ins Lager",
				"[Klein] Schiene ins Lager",
				"[Klein] Winkel ins Lager",
				"[Klein] Achteck ins Lager",
				"[Klein] Stiefel ins Lager",
				"[Klein] Stab ins Lager",
				"[Klein] T-Stück ins Lager",
				"[Klein] Zickzack ins Lager",
				"[Klein] Kreuz ins Lager",
				"[Klein] Doppelfassung ins Lager",
				"[Mehrfach] Dreifachfassung ins Lager",
				"[Mehrfach] Schräge Doppelfassung ins Lager",
				"[Mehrfach] Brust und Ring ins Lager",
				"Alle Rahmen prüfen",
			]
			as Array[String]
		)
	)


func test_equipment_is_not_offered() -> void:
	var giver := _build_giver()

	for button in _buttons(giver):
		assert_false(button.text.contains("Kupferhut"), button.text)


func test_a_click_books_the_items_into_the_inventory_and_saves() -> void:
	var giver := _build_giver()
	start_game_with(new_character_with_inventory({"raw_ore_copper": 3}))

	_buttons(giver)[0].pressed.emit()

	assert_eq(GameState.save_data.inventory["raw_ore_copper"], 13)
	assert_eq(repository.saved_documents.size(), 1, "gespeichert")


func test_a_click_on_an_item_that_was_not_owned_adds_a_new_slot() -> void:
	var giver := _build_giver()
	start_game_with(new_character_with_inventory({}))

	_buttons(giver)[2].pressed.emit()

	assert_eq(GameState.save_data.inventory["raw_ore_mithril"], 10)


func test_the_quantity_comes_from_the_config() -> void:
	var many_items := DebugItemGiverConfig.new()
	many_items.quantity_per_click = 25
	var giver := DebugItemGiverScene.instantiate() as DebugItemGiver
	giver.config = many_items
	add_child_autofree(giver)
	start_game_with(new_character_with_inventory({}))

	_buttons(giver)[0].pressed.emit()

	assert_eq(_buttons(giver)[0].text, "+25 Kupfererz")
	assert_eq(GameState.save_data.inventory["raw_ore_copper"], 25)


func test_after_a_click_it_says_what_was_given() -> void:
	var giver := _build_giver()
	start_game_with(new_character_with_inventory({}))

	_buttons(giver)[3].pressed.emit()

	assert_eq(_message_text(giver), "10× Kupferbarren gegeben.")


func test_without_a_game_a_click_changes_nothing_and_says_why() -> void:
	var giver := _build_giver()

	_buttons(giver)[0].pressed.emit()

	assert_eq(_message_text(giver), "Es ist kein Spielstand geladen.")
	assert_eq(repository.saved_documents.size(), 0)


func test_it_is_available_in_a_debug_build_only() -> void:
	assert_true(DebugItemGiver.is_available(true))
	assert_false(DebugItemGiver.is_available(false))


func test_this_test_run_is_a_debug_build_so_the_giver_stays() -> void:
	# GUT läuft mit dem Editor-Binary: ein Debug-Build.
	var giver := _build_giver()

	assert_true(DebugItemGiver.is_available())
	assert_false(giver.is_queued_for_deletion())


func test_the_frame_button_puts_the_frame_into_the_storage_and_saves() -> void:
	var giver := _build_giver()
	start_game_with(new_character_with_inventory({}))

	_buttons(giver)[6].pressed.emit()

	var frame_ids: Array[String] = []
	for grid_entry in GameState.save_data.storage_grid:
		if grid_entry.item_id == "copper_wedge_frame":
			frame_ids.append(grid_entry.instance_id)
	assert_eq(frame_ids, ["debug-0"] as Array[String])
	assert_eq(_message_text(giver), "Kupferner Keilrahmen ins Lager gelegt.")
	assert_eq(repository.saved_documents.size(), 1)


func test_a_second_click_gets_a_new_instance_id() -> void:
	var giver := _build_giver()
	start_game_with(new_character_with_inventory({}))

	_buttons(giver)[6].pressed.emit()
	_buttons(giver)[6].pressed.emit()

	var frame_ids: Array[String] = []
	for grid_entry in GameState.save_data.storage_grid:
		if grid_entry.item_id == "copper_wedge_frame":
			frame_ids.append(grid_entry.instance_id)
	assert_eq(frame_ids, ["debug-0", "debug-1"] as Array[String])
