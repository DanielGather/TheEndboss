extends BagUiTestCase

# Neu (PRD GUI-Untermenüs P7, Rahmen wie der Schmelzofen in P4): Das Fenster einer Tasche hat oben
# rechts den Enzyklopädie-Knopf (Seite Inventar), darunter, was in die Tasche passt (die
# Beschreibung der Tasche), und unter dem Raster die Belegung. Eine leere Tasche nennt den nächsten
# Schritt. Erzbeutel und Essenz-Tasche haben eine Hauptaktion rechts unten („Alles einsammeln ·
# N Stück“, „Alles zusammenführen“), gesperrt mit dem Grund im Text; beim Öffnen liegt der Fokus
# darauf, wenn sie geht. Lederrucksack und Schmuckschatulle haben keine Aktion.
# Die Fächer der Stationen nutzen denselben Inhalt: Bei ihnen bleibt das alles verborgen.
#
# Spielstand aus `BagUiTestCase`: Erzbeutel "bag-1" leer, 30 + 40 Kupfererz lose im Lager, im
# Rucksack "pack-1" ein Ring. Dazu hier die Schatulle "box-1" und die Essenz-Tasche "ess-1".

const BagWindowScene = preload("res://src/features/inventory_window/bag_window_content.tscn")
const SmelterWindowScene = preload(
	"res://src/features/inventory_window/smelter_window_content.tscn"
)
const BOX: String = "box-1"
const ESS: String = "ess-1"


func _start(essences: Array[GridItemEntry] = []) -> void:
	start_with_bags()
	var holdings := GameState.save_data.holdings
	var storage: Array[GridItemEntry] = holdings.storage_grid.duplicate()
	storage.append(GridItemEntry.create(BOX, "bag_jewelry_box", 0, 8, 0))
	storage.append(GridItemEntry.create(ESS, "bag_essence", 2, 8, 0))
	storage.append(GridItemEntry.create("smelter-1", "station_smelter", 4, 8, 0))
	start_game_with(
		GameState.save_data.with_holdings(
			holdings.with_storage_grid(storage).with_bag_entries(ESS, essences)
		)
	)


func _two_small_essences() -> Array[GridItemEntry]:
	return [GridItemEntry.create("small-a", "essence_small", 0, 0, 0, false, 2)]


func _build_window(bag_instance_id: String) -> BagWindowContent:
	var content := BagWindowScene.instantiate() as BagWindowContent
	content.setup(bag_instance_id)
	return add_child_autofree(content) as BagWindowContent


func _node(content: Control, node_name: String) -> Control:
	return content.get_node("%" + node_name) as Control


func test_the_head_row_has_the_encyclopedia_button_on_the_right() -> void:
	_start()
	var content := _build_window(PACK)

	var encyclopedia := _node(content, "EncyclopediaButton") as EncyclopediaButton
	assert_true(encyclopedia.is_visible_in_tree())
	assert_eq(encyclopedia.page, InfoSection.Category.INVENTORY)
	var head := encyclopedia.get_parent()
	assert_eq(head.get_child(head.get_child_count() - 1), encyclopedia, "ganz rechts")
	assert_eq(head.get_index(), 0, "ganz oben")


func test_the_caption_says_what_fits_into_the_bag() -> void:
	_start()

	assert_eq(
		(_node(_build_window(BAG), "Caption") as Label).text,
		"Nur Materialien. Innen viel größer als außen."
	)
	assert_eq((_node(_build_window(BOX), "Caption") as Label).text, "Nur Schmuck.")
	assert_eq((_node(_build_window(ESS), "Caption") as Label).text, "Nur Essenzen.")
	assert_string_starts_with(
		(_node(_build_window(PACK), "Caption") as Label).text, "Allzwecktasche."
	)


func test_the_occupancy_is_readable_under_the_grid() -> void:
	_start()
	var content := _build_window(PACK)

	var occupancy := _node(content, "OccupancyLabel") as Label
	assert_eq(occupancy.text, "Belegt 1 / 25 Felder")
	assert_gt(occupancy.get_index(), _node(content, "Board").get_index())


func test_an_empty_bag_names_the_next_step() -> void:
	_start()

	var box_hint := _node(_build_window(BOX), "EmptyHintLabel") as Label
	assert_true(box_hint.visible)
	assert_eq(
		box_hint.text,
		"Die Tasche ist leer – zieh passende Items hinein oder schick sie mit Shift + Klick her."
	)
	var ore_hint := _node(_build_window(BAG), "EmptyHintLabel") as Label
	assert_eq(
		ore_hint.text,
		"Die Tasche ist leer – „Alles einsammeln“ holt passende Materialien aus Lager und Taschen."
	)
	assert_false(_node(_build_window(PACK), "EmptyHintLabel").visible, "der Ring liegt drin")


func test_the_ore_pouch_has_one_main_action_on_the_right_with_the_count() -> void:
	_start()
	var content := _build_window(BAG)

	var collect := _node(content, "CollectButton") as Button
	assert_eq(collect.text, "Alles einsammeln · 70 Stück")
	assert_false(collect.disabled)
	var row := collect.get_parent()
	assert_eq(row.name, &"ButtonRow")
	assert_eq(row.get_child(row.get_child_count() - 1), collect)
	var primaries: Array[String] = []
	for button: Button in row.get_children().filter(
		func(node: Node) -> bool: return node is Button and (node as Button).visible
	):
		if button.theme_type_variation == &"PrimaryButton":
			primaries.append(button.name)
	assert_eq(primaries, ["CollectButton"] as Array[String])


func test_collecting_without_loose_material_names_the_reason() -> void:
	_start()
	var content := _build_window(BAG)
	GameState.collect_into_bag(BAG)

	var collect := _node(content, "CollectButton") as Button
	assert_true(collect.disabled)
	assert_eq(collect.text, "Nichts zum Einsammeln")
	assert_false(_node(content, "EmptyHintLabel").visible)


func test_the_essence_bag_merges_as_its_main_action() -> void:
	_start(_two_small_essences())
	var content := _build_window(ESS)

	var merge := _node(content, "MergeAllButton") as Button
	assert_true(merge.visible)
	assert_false(merge.disabled)
	assert_eq(merge.text, "Alles zusammenführen")
	assert_eq(merge.theme_type_variation, &"PrimaryButton")
	var shown := merge.get_parent().get_children().filter(
		func(node: Node) -> bool: return (node as Control).visible
	)
	assert_eq(shown.back(), merge, "ganz rechts")


func test_merging_without_a_pair_names_the_reason() -> void:
	_start()
	var content := _build_window(ESS)

	var merge := _node(content, "MergeAllButton") as Button
	assert_true(merge.disabled)
	assert_eq(merge.text, "Keine zwei gleichen Essenzen")


func test_bags_without_an_action_have_no_button_row() -> void:
	_start()

	assert_false(_node(_build_window(PACK), "ButtonRow").visible)
	assert_false(_node(_build_window(BOX), "ButtonRow").visible)


func test_the_focus_starts_on_the_main_action_when_it_works() -> void:
	_start()
	var content := _build_window(BAG)
	await wait_frames(2)

	assert_eq(content.get_viewport().gui_get_focus_owner(), _node(content, "CollectButton"))


func test_a_blocked_main_action_does_not_take_the_focus() -> void:
	_start()
	var content := _build_window(ESS)
	await wait_frames(2)

	assert_ne(content.get_viewport().gui_get_focus_owner(), _node(content, "MergeAllButton"))


func test_the_compartments_of_a_station_stay_as_they_were() -> void:
	_start()
	var station := SmelterWindowScene.instantiate() as StationWindowContent
	station.setup("smelter-1")
	add_child_autofree(station)

	for compartment: BagWindowContent in station.get_node("%CompartmentsRow").get_children():
		assert_false(_node(compartment, "HeadRow").visible)
		assert_false(_node(compartment, "EmptyHintLabel").visible)
		assert_false(_node(compartment, "ButtonRow").visible)
		assert_true(_node(compartment, "OccupancyLabel").visible)


func test_an_opened_bag_window_is_only_as_high_as_its_content() -> void:
	# Fehler 02.12.: Die umbrechende Beschreibung hatte beim ersten Messen keine Breite, brach nach
	# jedem Wort um und machte das Fenster bildschirmhoch; es schrumpfte danach nicht wieder.
	_start()
	var grids := (
		add_child_autofree(
			(
				(load("res://src/features/inventory_grid/inventory_grids.tscn") as PackedScene)
				. instantiate()
			)
		)
		as InventoryGrids
	)
	(grids.get_node("%StorageBoard") as ItemGridBoard).bag_open_requested.emit(PACK)
	await wait_frames(3)

	var window := (grids.get_node("%WindowManager") as InventoryWindowManager).get_open_window(
		StringName(PACK)
	)
	assert_lt(window.size.y, 700.0)
