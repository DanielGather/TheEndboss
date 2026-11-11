extends GutTest

# Neu (PRD Inventar 4.5), zu test_item_container.gd: Herausnehmen aus den kleinsten Stapeln zuerst,
# Abfragen und Entfernen einer Instanz. Erwartete Werte von Hand mit dem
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


# Herausnehmen


func test_take_empties_the_smallest_stacks_first() -> void:
	var container := _container(
		Vector2i(3, 1),
		[_stack("a", "ore", 0, 10), _stack("b", "ore", 1, 50), _stack("c", "ore", 2, 30)]
	)

	var taken := container.take("ore", 45)

	assert_eq(taken.taken_count, 45)
	assert_eq(taken.container.entries.size(), 1)
	assert_eq(taken.container.entries[0].instance_id, "b")
	assert_eq(taken.container.entries[0].count, 45)


func test_take_gives_only_what_is_there() -> void:
	var container := _container(Vector2i(3, 1), [_stack("a", "ore", 0, 10)])

	var taken := container.take("ore", 99)

	assert_eq(taken.taken_count, 10)
	assert_true(taken.container.entries.is_empty())


func test_take_leaves_other_items_alone() -> void:
	var container := _container(
		Vector2i(3, 1), [_stack("a", "ore", 0, 10), _stack("b", "bar", 1, 5)]
	)

	var taken := container.take("ore", 10)

	assert_eq(taken.container.count_of("bar"), 5)
	assert_eq(taken.container.count_of("ore"), 0)


func test_taking_does_not_change_the_old_container() -> void:
	var container := _container(Vector2i(3, 1), [_stack("a", "ore", 0, 10)])

	container.take("ore", 4)

	assert_eq(container.count_of("ore"), 10)


# Abfragen


func test_count_of_adds_all_stacks() -> void:
	var container := _container(
		Vector2i(3, 1), [_stack("a", "ore", 0, 10), _stack("b", "ore", 1, 7)]
	)

	assert_eq(container.count_of("ore"), 17)
	assert_eq(container.count_of("bar"), 0)


func test_occupied_cells_count_the_shapes() -> void:
	var container := _container(
		Vector2i(5, 5), [_stack("a", "ore", 0, 10), GridItemEntry.create("h", "hat", 0, 1, 0)]
	)

	assert_eq(container.count_occupied_cells(_content), 5)


func test_without_entry_removes_that_instance_only() -> void:
	var container := _container(
		Vector2i(3, 1), [_stack("a", "ore", 0, 10), _stack("b", "ore", 1, 7)]
	)

	var smaller := container.without_entry("a")

	assert_eq(smaller.entries.size(), 1)
	assert_eq(smaller.entries[0].instance_id, "b")
	assert_eq(container.entries.size(), 2)
	assert_not_null(smaller.find_entry("b"))
	assert_null(smaller.find_entry("a"))
