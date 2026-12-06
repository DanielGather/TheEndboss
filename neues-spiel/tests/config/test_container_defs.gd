extends GutTest

# Neu (PRD Inventar 7.1, 4.1): `ContainerDef` (Größe und Filter), `BagItemDef` (Tasche mit
# Innenraster), `ItemCategory` (Kategorie je Art des Items) und die Stapelgrößen der Materialien
# (PRD 4.5: Erz 50, Barren 20). Es gibt noch keine `.tres` mit Taschen (kommen mit der Integration
# in den Spielstand), deshalb prüft der Config-Test (Regel 8) hier die Selbstprüfung an Objekten im
# Speicher und die echten Materialien.

const ITEMS_DIRECTORY: String = "res://src/config/items"


func _bag() -> BagItemDef:
	var bag := BagItemDef.new()
	bag.id = "bag"
	bag.display_name = "Beutel"
	bag.icon_ref = "bag"
	bag.shape = ItemShape.from_rows(PackedStringArray(["XX", "XX"]))
	bag.container_def = ContainerTestContent.build_def(Vector2i(5, 4))
	return bag


func test_a_valid_container_def_has_no_problems() -> void:
	assert_eq(ContainerTestContent.build_def(Vector2i(5, 4)).validate(), [] as Array[String])


func test_a_container_needs_a_positive_size() -> void:
	for bad_size: Vector2i in [Vector2i(0, 4), Vector2i(4, 0), Vector2i(-1, 3)]:
		var problems := ContainerTestContent.build_def(bad_size).validate()

		assert_eq(problems.size(), 1, str(bad_size))
		assert_string_contains(problems[0], "size")


func test_an_empty_item_id_in_the_filter_is_rejected() -> void:
	var item_ids: Array[String] = [""]

	var problems := ContainerTestContent.build_def(Vector2i(2, 2), [], item_ids).validate()

	assert_string_contains(" ".join(problems), "accepted_item_ids")


func test_a_valid_bag_has_no_problems() -> void:
	assert_eq(_bag().validate(), [] as Array[String])


func test_a_bag_needs_shape_and_inner_container() -> void:
	var bag := _bag()
	bag.shape = null
	bag.container_def = null

	var problems := " ".join(bag.validate())

	assert_string_contains(problems, "shape fehlt")
	assert_string_contains(problems, "container_def fehlt")


func test_a_bag_may_not_hold_bags() -> void:
	var bag := _bag()
	bag.container_def = ContainerTestContent.build_def(Vector2i(3, 3), [], [], true)

	assert_string_contains(" ".join(bag.validate()), "Verschachtelung")


func test_a_bag_may_not_have_bonus_cells() -> void:
	var bag := _bag()
	bag.shape = ItemShape.from_rows(PackedStringArray([".XXX.", "XOOOX", ".XXX."]))

	assert_string_contains(" ".join(bag.validate()), "Bonusfelder")


func test_the_category_follows_the_kind_of_the_item() -> void:
	var content := ContainerTestContent.build()

	assert_eq(ItemCategory.of(content.get_item("ore")), ItemCategory.Kind.MATERIAL)
	assert_eq(ItemCategory.of(content.get_item("hat")), ItemCategory.Kind.GEAR)
	assert_eq(ItemCategory.of(content.get_item("ring")), ItemCategory.Kind.JEWEL)
	assert_eq(ItemCategory.of(content.get_item("bag")), ItemCategory.Kind.BAG)


func test_a_frame_is_its_own_category() -> void:
	var frame := GridEquipmentItemDef.new()
	frame.equipment_slot = GridEquipmentItemDef.EquipmentSlot.FRAME

	assert_eq(ItemCategory.of(frame), ItemCategory.Kind.FRAME)


func test_only_bags_and_stations_are_container_kinds() -> void:
	for kind: ItemCategory.Kind in ItemCategory.Kind.values():
		var expected := kind == ItemCategory.Kind.BAG or kind == ItemCategory.Kind.STATION

		assert_eq(ItemCategory.is_container_kind(kind), expected)


func test_the_materials_have_the_stack_sizes_of_the_prd() -> void:
	# PRD Inventar 4.5: Erze 50, Barren 20.
	var expected_stack_sizes: Dictionary[String, int] = {
		"raw_ore_copper": 50,
		"raw_ore_iron": 50,
		"raw_ore_mithril": 50,
		"ingot_copper": 20,
		"ingot_iron": 20,
		"ingot_mithril": 20,
	}
	var content := SaveFixture.load_content()
	for item_id in expected_stack_sizes:
		var item := content.get_item(item_id) as StackableItemDef

		assert_eq(item.stack_max, expected_stack_sizes[item_id], item_id)


func test_a_stack_size_below_one_is_rejected() -> void:
	var stackable := StackableItemDef.new()
	stackable.id = "x"
	stackable.display_name = "X"
	stackable.icon_ref = "x"
	stackable.stack_max = 0

	assert_string_contains(" ".join(stackable.validate()), "stack_max")


func test_a_stack_takes_one_cell() -> void:
	assert_eq(StackableItemDef.new().get_shape().get_cells(), [Vector2i(0, 0)] as Array[Vector2i])


func test_every_container_item_shape_is_known_to_the_content() -> void:
	var shapes := ContainerTestContent.build().get_item_shapes_by_item_id()

	assert_eq(shapes["ore"].get_cells().size(), 1)
	assert_eq(shapes["hat"].get_cells().size(), 4)
	assert_eq(shapes["bag"].get_cells().size(), 4)


func test_the_real_content_gives_a_shape_to_materials_and_equipment() -> void:
	var shapes := SaveFixture.load_content().get_item_shapes_by_item_id()

	assert_true(shapes.has("raw_ore_copper"))
	assert_true(shapes.has("gear_head"))
