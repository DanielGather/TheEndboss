extends GutTest

# Neu: Taschen in Taschen. Der Lederrucksack nimmt den Erzbeutel und die Schmuckschatulle einzeln
# benannt auf (`ContainerDef.accepted_item_ids`), die beiden nehmen keine Tasche; ein Kreis, eine
# Tasche in sich selbst oder eine Station als Inhalt sind Config-Fehler (`GameContent.validate`).

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"


func _nesting_content(
	accepted_by_pack: Array[String], accepted_by_box: Array[String]
) -> GameContent:
	var content := (load(GAME_CONTENT_PATH) as GameContent).duplicate() as GameContent
	var pack := (content.get_item("bag_leather_backpack") as BagItemDef).duplicate() as BagItemDef
	pack.container_def = pack.container_def.duplicate() as ContainerDef
	pack.container_def.accepted_item_ids = accepted_by_pack
	var box := (content.get_item("bag_jewelry_box") as BagItemDef).duplicate() as BagItemDef
	box.container_def = box.container_def.duplicate() as ContainerDef
	box.container_def.accepted_item_ids = accepted_by_box
	var replaced_items: Array[ItemDef] = []
	for item in content.items:
		if item.id == pack.id:
			replaced_items.append(pack)
		elif item.id == box.id:
			replaced_items.append(box)
		else:
			replaced_items.append(item)
	content.items = replaced_items
	return content


func test_the_real_backpack_names_the_ore_bag_and_the_jewelry_box() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent
	var pack := content.get_item("bag_leather_backpack") as BagItemDef

	assert_eq(pack.container_def.accepted_item_ids, ["bag_ore", "bag_jewelry_box"] as Array[String])
	assert_true(pack.container_def.accepts(content.get_item("bag_ore")))
	assert_true(pack.container_def.accepts(content.get_item("bag_jewelry_box")))
	assert_false(pack.container_def.accepts(pack), "nicht in sich selbst")
	assert_false(pack.container_def.accepts(content.get_item("station_smelter")))


func test_the_ore_bag_and_the_jewelry_box_take_no_bag() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent
	for bag_id: String in ["bag_ore", "bag_jewelry_box"]:
		var bag := content.get_item(bag_id) as BagItemDef
		for other_id: String in ["bag_ore", "bag_jewelry_box", "bag_leather_backpack"]:
			assert_false(bag.container_def.accepts(content.get_item(other_id)), "%s" % other_id)


func test_a_bag_category_in_the_filter_never_lets_a_bag_in() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent
	var def := ContainerTestContent.build_def(Vector2i(3, 3), [ItemCategory.Kind.BAG])

	assert_false(def.accepts(content.get_item("bag_ore")))


func test_a_cycle_of_bags_is_a_content_problem() -> void:
	var content := _nesting_content(["bag_jewelry_box"], ["bag_leather_backpack"])

	assert_string_contains(" ".join(content.validate()), "Kreis")


func test_a_bag_that_names_itself_is_a_content_problem() -> void:
	var content := _nesting_content(["bag_leather_backpack"], [])

	assert_string_contains(" ".join(content.validate()), "Kreis")


func test_a_bag_that_names_a_station_is_a_content_problem() -> void:
	var content := _nesting_content(["station_smelter"], [])

	assert_string_contains(" ".join(content.validate()), "keine Tasche")


func test_the_real_nesting_has_no_problems() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent

	assert_eq(content.validate(), [] as Array[String])
