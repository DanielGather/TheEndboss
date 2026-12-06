extends BagUiTestCase

# Neu (PRD GUI-Untermenüs P4, gemeinsamer Stationsrahmen): Oben rechts der
# Enzyklopädie-Knopf (die Berufszeile mit Level und XP ist am 06.12.2026 entfallen); ein leerer
# Ofen sagt, was zu tun ist; unten links die Nebenaktionen,
# rechts "1 Barren" und als einzige Hauptaktion "Alles schmelzen · N Barren". Gesperrte Knöpfe
# nennen ihren Grund, und beim Öffnen liegt der Fokus auf dem sinnvollen nächsten Knopf.
#
# Erwartete Werte aus den Configs: 10 Erz ergeben 1 Barren, die Ausgabe fasst 6 × 20 Barren.

const GridsScene = preload("res://src/features/inventory_grid/inventory_grids.tscn")
const STATION: String = "smelter-1"
const INPUT: String = "smelter-1/input"
const OUTPUT: String = "smelter-1/output"


func _start(input: Array = [], output: Array = []) -> void:
	var base := new_character_with_inventory({})
	var storage: Array[GridItemEntry] = []
	storage.append_array(base.storage_grid)
	storage.append(GridItemEntry.create(STATION, "station_smelter", 6, 2, 0))
	var holdings := base.holdings.with_storage_grid(storage)
	holdings = holdings.with_container_entries(INPUT, _stacks("in", input))
	holdings = holdings.with_container_entries(OUTPUT, _stacks("out", output))
	start_game_with(base.with_holdings(holdings))


func _stacks(prefix: String, stacks: Array) -> Array[GridItemEntry]:
	var entries: Array[GridItemEntry] = []
	for stack_index in stacks.size():
		entries.append(
			GridItemEntry.create(
				"%s-%d" % [prefix, stack_index],
				stacks[stack_index][0],
				stack_index % 3,
				stack_index / 3,
				0,
				false,
				stacks[stack_index][1]
			)
		)
	return entries


func _open() -> SmelterWindowContent:
	var grids := add_child_autofree(GridsScene.instantiate()) as InventoryGrids
	(grids.get_node("%StorageBoard") as ItemGridBoard).bag_open_requested.emit(STATION)
	var manager := grids.get_node("%WindowManager") as InventoryWindowManager
	var window := manager.get_open_window(StringName(STATION))
	return window.get_content().get_child(0) as SmelterWindowContent


func _button(content: SmelterWindowContent, button_name: String) -> Button:
	return content.get_node("%" + button_name) as Button


func _full_output() -> Array:
	var output: Array = []
	for stack_index in 6:
		output.append(["ingot_copper", 20])
	return output


func test_the_head_row_has_only_the_encyclopedia_on_the_right_and_no_skill_line() -> void:
	_start()
	var content := _open()

	var encyclopedia := content.get_node("%EncyclopediaButton") as EncyclopediaButton
	var head := encyclopedia.get_parent()
	assert_null(content.get_node_or_null("%SkillLine"), "kein Level, kein XP-Balken")
	assert_eq(content.find_children("*", "ProgressBar", true, false).size(), 0)
	assert_eq(head.get_child_count(), 1)
	assert_eq((head as BoxContainer).alignment, BoxContainer.ALIGNMENT_END, "ganz rechts")
	assert_eq(head.get_index(), 0, "die Zeile bleibt die oberste")
	assert_eq(encyclopedia.page, InfoSection.Category.SMELTING)


func test_an_empty_furnace_says_what_to_do_next() -> void:
	_start()
	var content := _open()

	assert_eq(
		(content.get_node("%InfoLabel") as Label).text,
		"Der Ofen ist leer – „Alles Erz einfüllen“ holt dein Erz aus Lager und Taschen."
	)


func test_smelt_all_is_the_only_main_action_and_names_the_ingots() -> void:
	_start([["raw_ore_copper", 30]])
	var content := _open()

	assert_eq(_button(content, "SmeltAllButton").text, "Alles schmelzen · 3 Barren")
	assert_false(_button(content, "SmeltAllButton").disabled)
	var row := _button(content, "SmeltAllButton").get_parent()
	assert_eq(row.get_child(row.get_child_count() - 1), _button(content, "SmeltAllButton"))
	var primaries: Array[String] = []
	for button: Button in row.get_children().filter(
		func(node: Node) -> bool: return node is Button
	):
		if button.theme_type_variation == &"PrimaryButton":
			primaries.append(button.name)
	assert_eq(primaries, ["SmeltAllButton"] as Array[String])


func test_locked_iron_names_its_reason_and_is_smelted_once_the_crypt_is_cleared() -> void:
	# Eisen schmelzen braucht Krypta Stufe 1 (Daniel, 06.12.2026); das offene Fenster folgt dem
	# Fortschritt, ohne dass sich im Ofen etwas ändert.
	_start([["raw_ore_iron", 20]])
	var content := _open()
	assert_true(_button(content, "SmeltAllButton").disabled)
	assert_eq(_button(content, "SmeltAllButton").text, "Schaffe Krypta Stufe 1")
	assert_eq(_button(content, "SmeltOneButton").tooltip_text, "Schaffe Krypta Stufe 1")

	GameState.record_dungeon_result(game_content.dungeon.get_dungeon("crypt"), 1, true)

	assert_false(_button(content, "SmeltAllButton").disabled)
	assert_eq(_button(content, "SmeltAllButton").text, "Alles schmelzen · 2 Barren")
	_button(content, "SmeltAllButton").pressed.emit()
	assert_eq(SmelterFixture.count_in(GameState.save_data.holdings, OUTPUT, "ingot_iron"), 2)


func test_disabled_buttons_name_their_reason() -> void:
	_start()
	var content := _open()

	assert_true(_button(content, "SmeltAllButton").disabled)
	assert_eq(_button(content, "SmeltAllButton").text, "Nicht genug Erz im Ofen")
	assert_eq(_button(content, "SmeltOneButton").tooltip_text, "Nicht genug Erz im Ofen")
	assert_eq(_button(content, "EmptyButton").tooltip_text, "Die Ausgabe ist leer")


func test_a_full_output_stands_in_the_main_button() -> void:
	_start([["raw_ore_copper", 30]], _full_output())
	var content := _open()

	assert_true(_button(content, "SmeltAllButton").disabled)
	assert_eq(_button(content, "SmeltAllButton").text, "Ausgabe voll – erst leeren")
	assert_eq(_button(content, "EmptyButton").tooltip_text, "")


func test_the_focus_starts_on_the_main_action_when_it_works() -> void:
	_start([["raw_ore_copper", 30]])
	var content := _open()
	await wait_frames(2)

	assert_eq(content.get_viewport().gui_get_focus_owner(), _button(content, "SmeltAllButton"))


func test_the_focus_starts_on_filling_when_the_furnace_is_empty() -> void:
	_start()
	var content := _open()
	await wait_frames(2)

	assert_eq(content.get_viewport().gui_get_focus_owner(), _button(content, "FillButton"))
