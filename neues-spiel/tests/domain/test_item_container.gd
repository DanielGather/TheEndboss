extends GutTest

# Neu (PRD Inventar 9 Schritt 1, 4.2, 4.3, 4.5): die Container-Logik ohne Oberfläche: Filter,
# Stapel auffüllen, neue Stapel an der ersten freien Stelle (auch gedreht), Rest bei vollem
# Container, Herausnehmen aus den kleinsten Stapeln zuerst. Erwartete Werte von Hand mit dem
# Mini-Inhalt aus `ContainerTestContent` (ore Stapel 50, bar Stapel 20, hat 2x2, shoulders 3x1).

var _content: GameContent


func before_all() -> void:
	_content = ContainerTestContent.build()


func _container(
	size: Vector2i, entries: Array[GridItemEntry] = [], categories: Array[ItemCategory.Kind] = []
) -> ItemContainer:
	return ItemContainer.create(ContainerTestContent.build_def(size, categories), entries)


func _ids() -> InstanceIdSource:
	return InstanceIdSource.create("stack", 7)


func _stack(instance_id: String, item_id: String, column: int, count: int) -> GridItemEntry:
	return GridItemEntry.create(instance_id, item_id, column, 0, 0, false, count)


func _counts(container: ItemContainer) -> Array[int]:
	var counts: Array[int] = []
	for container_entry in container.entries:
		counts.append(container_entry.count)
	return counts


# Filter


func test_a_material_container_accepts_only_materials() -> void:
	var container := _container(Vector2i(3, 3), [], [ItemCategory.Kind.MATERIAL])

	assert_true(container.accepts(_content.get_item("ore")))
	assert_false(container.accepts(_content.get_item("hat")))


func test_an_empty_filter_accepts_everything_but_bags() -> void:
	var container := _container(Vector2i(3, 3))

	assert_true(container.accepts(_content.get_item("ore")))
	assert_true(container.accepts(_content.get_item("hat")))
	assert_false(container.accepts(_content.get_item("bag")))


func test_only_the_storage_flag_lets_bags_in() -> void:
	var storage := ItemContainer.create(
		ContainerTestContent.build_def(Vector2i(3, 3), [], [], true), []
	)

	assert_true(storage.accepts(_content.get_item("bag")))


func test_an_item_id_in_the_filter_is_accepted_beside_the_categories() -> void:
	var item_ids: Array[String] = ["bar"]
	var container := ItemContainer.create(
		ContainerTestContent.build_def(Vector2i(3, 3), [ItemCategory.Kind.JEWEL], item_ids), []
	)

	assert_true(container.accepts(_content.get_item("bar")))
	assert_true(container.accepts(_content.get_item("ring")))
	assert_false(container.accepts(_content.get_item("ore")))


# Einlegen


func test_material_gets_a_new_stack_at_the_first_free_cell() -> void:
	var container := _container(Vector2i(3, 3))

	var insertion := container.insert_entry(_stack("in-1", "ore", 0, 40), _content, _ids())

	assert_eq(insertion.leftover_count, 0)
	assert_eq(insertion.container.entries.size(), 1)
	assert_eq(insertion.container.entries[0].instance_id, "in-1")
	assert_eq(insertion.container.entries[0].get_position(), Vector2i(0, 0))
	assert_eq(insertion.container.entries[0].count, 40)


func test_material_fills_existing_stacks_before_a_new_one() -> void:
	var container := _container(Vector2i(3, 3), [_stack("a", "ore", 0, 40)])

	var insertion := container.insert_entry(_stack("in-1", "ore", 0, 30), _content, _ids())

	assert_eq(_counts(insertion.container), [50, 20] as Array[int])
	assert_eq(insertion.container.entries[1].instance_id, "in-1")
	assert_eq(insertion.container.entries[1].get_position(), Vector2i(1, 0))
	assert_eq(insertion.leftover_count, 0)


func test_a_big_amount_makes_several_stacks_with_fresh_ids() -> void:
	var container := _container(Vector2i(3, 1))
	var id_source := _ids()

	var insertion := container.insert_entry(_stack("in-1", "ore", 0, 120), _content, id_source)

	assert_eq(_counts(insertion.container), [50, 50, 20] as Array[int])
	assert_eq(insertion.container.entries[0].instance_id, "in-1")
	assert_eq(insertion.container.entries[1].instance_id, "stack-7")
	assert_eq(insertion.container.entries[2].instance_id, "stack-8")
	assert_eq(id_source.next_counter, 9)


func test_what_does_not_fit_is_left_over() -> void:
	var container := _container(Vector2i(2, 1))

	var insertion := container.insert_entry(_stack("in-1", "ore", 0, 120), _content, _ids())

	assert_eq(_counts(insertion.container), [50, 50] as Array[int])
	assert_eq(insertion.leftover_count, 20)


func test_a_full_stack_in_a_full_container_leaves_everything() -> void:
	var container := _container(Vector2i(1, 1), [_stack("a", "ore", 0, 50)])

	var insertion := container.insert_entry(_stack("in-1", "ore", 0, 10), _content, _ids())

	assert_eq(_counts(insertion.container), [50] as Array[int])
	assert_eq(insertion.leftover_count, 10)


func test_different_materials_do_not_share_a_stack() -> void:
	var container := _container(Vector2i(2, 1), [_stack("a", "ore", 0, 10)])

	var insertion := container.insert_entry(_stack("in-1", "bar", 0, 5), _content, _ids())

	assert_eq(insertion.container.entries.size(), 2)
	assert_eq(insertion.container.count_of("bar"), 5)


func test_equipment_takes_the_first_free_place_turned_if_needed() -> void:
	var container := _container(Vector2i(1, 3))

	var insertion := container.insert_entry(
		GridItemEntry.create("in-1", "shoulders", 0, 0, 0), _content, _ids()
	)

	assert_eq(insertion.leftover_count, 0)
	assert_eq(insertion.container.entries[0].rotation_quarter_turns, 1)
	assert_eq(insertion.container.entries[0].get_position(), Vector2i(0, 0))


func test_equipment_that_does_not_fit_is_left_over() -> void:
	var container := _container(Vector2i(2, 2), [GridItemEntry.create("a", "hat", 0, 0, 0)])

	var insertion := container.insert_entry(
		GridItemEntry.create("in-1", "hat", 0, 0, 0), _content, _ids()
	)

	assert_eq(insertion.leftover_count, 1)
	assert_eq(insertion.container.entries.size(), 1)


func test_an_item_the_filter_rejects_is_left_over_whole() -> void:
	var container := _container(Vector2i(3, 3), [], [ItemCategory.Kind.MATERIAL])

	var insertion := container.insert_entry(
		GridItemEntry.create("in-1", "hat", 0, 0, 0), _content, _ids()
	)

	assert_eq(insertion.leftover_count, 1)
	assert_true(insertion.container.entries.is_empty())


func test_an_unknown_item_is_left_over() -> void:
	var insertion := _container(Vector2i(3, 3)).insert_entry(
		GridItemEntry.create("in-1", "no_such_item", 0, 0, 0), _content, _ids()
	)

	assert_eq(insertion.leftover_count, 1)


func test_inserting_does_not_change_the_old_container() -> void:
	var container := _container(Vector2i(3, 3), [_stack("a", "ore", 0, 40)])

	container.insert_entry(_stack("in-1", "ore", 0, 30), _content, _ids())

	assert_eq(_counts(container), [40] as Array[int])


func test_can_fit_says_whether_everything_fits() -> void:
	var container := _container(Vector2i(2, 1), [_stack("a", "ore", 0, 50)])

	assert_true(container.can_fit(_stack("in-1", "ore", 0, 50), _content))
	assert_false(container.can_fit(_stack("in-1", "ore", 0, 51), _content))
	assert_false(container.can_fit(GridItemEntry.create("in-1", "hat", 0, 0, 0), _content))
