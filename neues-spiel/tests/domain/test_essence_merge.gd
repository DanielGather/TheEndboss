extends GutTest

# Neu, ohne TS-Vorlage (PRD Essenzen 3): `EssenceMerge`. Inhalt ist der echte `game_content.tres`:
# Essenz-Tasche innen 4 x 3, Stapel bis 50, Kette klein -> mittel -> groß -> prächtig -> überragend
# -> glorreich.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"
const BAG: String = "bag-e"

var _content: GameContent


func before_all() -> void:
	_content = load(GAME_CONTENT_PATH) as GameContent


func _stack(instance_id: String, item_id: String, column: int, count: int) -> GridItemEntry:
	return GridItemEntry.create(instance_id, item_id, column, 0, 0, false, count)


## Lager: die Essenz-Tasche bei 0,0 (dazu `storage_extra`), in ihr `bag_entries`.
func _holdings(
	bag_entries: Array[GridItemEntry], storage_extra: Array[GridItemEntry] = []
) -> ItemHoldings:
	var storage: Array[GridItemEntry] = [GridItemEntry.create(BAG, "bag_essence", 0, 0, 0)]
	storage.append_array(storage_extra)
	var contents: Dictionary[String, BagContents] = {}
	if not bag_entries.is_empty():
		contents[BAG] = BagContents.create(BAG, bag_entries)
	return ItemHoldings.create([], storage, contents)


func _count_in(holdings: ItemHoldings, container_id: String, item_id: String) -> int:
	var total := 0
	for grid_entry in holdings.get_container_entries(container_id):
		if grid_entry.item_id == item_id:
			total += grid_entry.count
	return total


func test_two_small_stacks_become_medium_ones_and_the_odd_rest_stays() -> void:
	var holdings := _holdings(
		[_stack("a", "essence_small", 0, 3), _stack("b", "essence_small", 1, 2)]
	)

	var plan := EssenceMerge.plan_merge(holdings, "a", "b", _content)

	assert_true(plan.is_ok, plan.message)
	var after := (plan as EssenceMergePlan).holdings_after
	assert_eq(_count_in(after, BAG, "essence_medium"), 2)
	assert_eq(_count_in(after, BAG, "essence_small"), 1)
	assert_eq((plan as EssenceMergePlan).created_counts, {"essence_medium": 2})
	assert_eq(after.find_entry("b").count, 1, "der Rest bleibt am Ziel liegen")
	assert_null(after.find_entry("a"))


func test_an_even_total_leaves_nothing_of_the_small_tier() -> void:
	var holdings := _holdings(
		[_stack("a", "essence_large", 0, 1), _stack("b", "essence_large", 1, 1)]
	)

	var plan := EssenceMerge.plan_merge(holdings, "a", "b", _content)

	var after := (plan as EssenceMergePlan).holdings_after
	assert_eq(_count_in(after, BAG, "essence_large"), 0)
	assert_eq(_count_in(after, BAG, "essence_splendid"), 1)


func test_the_input_is_not_changed() -> void:
	var holdings := _holdings(
		[_stack("a", "essence_small", 0, 1), _stack("b", "essence_small", 1, 1)]
	)

	EssenceMerge.plan_merge(holdings, "a", "b", _content)

	assert_eq(_count_in(holdings, BAG, "essence_small"), 2)


func test_different_essences_cannot_be_merged() -> void:
	var holdings := _holdings(
		[_stack("a", "essence_small", 0, 2), _stack("b", "essence_medium", 1, 2)]
	)

	var plan := EssenceMerge.plan_merge(holdings, "a", "b", _content)

	assert_eq(plan.code, ErrorCodes.ESSENCE_MERGE_NOT_POSSIBLE)


func test_glorious_essences_do_not_merge_further() -> void:
	var holdings := _holdings(
		[_stack("a", "essence_glorious", 0, 1), _stack("b", "essence_glorious", 1, 1)]
	)

	var plan := EssenceMerge.plan_merge(holdings, "a", "b", _content)

	assert_eq(plan.code, ErrorCodes.ESSENCE_MERGE_TOP_TIER)


func test_essences_outside_the_essence_bag_are_not_merged() -> void:
	var storage_stacks: Array[GridItemEntry] = [
		GridItemEntry.create("a", "essence_small", 4, 0, 0, false, 2),
		GridItemEntry.create("b", "essence_small", 5, 0, 0, false, 2),
	]
	var holdings := _holdings([], storage_stacks)

	var plan := EssenceMerge.plan_merge(holdings, "a", "b", _content)

	assert_eq(plan.code, ErrorCodes.ESSENCE_MERGE_NOT_POSSIBLE)


func test_a_stack_on_itself_is_no_merge() -> void:
	var holdings := _holdings([_stack("a", "essence_small", 0, 4)])

	assert_eq(
		EssenceMerge.plan_merge(holdings, "a", "a", _content).code,
		ErrorCodes.ESSENCE_MERGE_NOT_POSSIBLE
	)


func test_the_result_goes_to_the_storage_when_the_bag_is_full() -> void:
	# 12 Felder: zwei kleine Stapel und zehn volle andere, danach ist kein Feld frei.
	var bag_entries: Array[GridItemEntry] = [
		_stack("a", "essence_small", 0, 1), _stack("b", "essence_small", 1, 1)
	]
	for cell_index in range(2, 12):
		bag_entries.append(
			GridItemEntry.create(
				"full-%d" % cell_index,
				"essence_large",
				cell_index % 4,
				int(cell_index / 4.0),
				0,
				false,
				50
			)
		)
	var holdings := _holdings(bag_entries)

	var plan := EssenceMerge.plan_merge(holdings, "a", "b", _content)

	assert_true(plan.is_ok, plan.message)
	var after := (plan as EssenceMergePlan).holdings_after
	# Die beiden Felder der kleinen sind frei geworden: die mittlere passt doch in die Tasche.
	assert_eq(_count_in(after, BAG, "essence_medium"), 1)


func test_without_any_space_nothing_happens() -> void:
	# Drei kleine in einem Stapel (der Rest bleibt liegen, kein Feld wird frei), die anderen elf Felder
	# voll glorreicher, das Lager voll Erz: Die mittlere findet keinen Platz.
	var bag_entries: Array[GridItemEntry] = [_stack("a", "essence_small", 0, 3)]
	for cell_index in range(1, 12):
		bag_entries.append(
			GridItemEntry.create(
				"full-%d" % cell_index,
				"essence_glorious",
				cell_index % 4,
				int(cell_index / 4.0),
				0,
				false,
				50
			)
		)
	var holdings := _holdings(bag_entries)
	var size := _content.inventory_grid_config.storage_grid_size
	var storage_items: Array[GridItemEntry] = holdings.storage_grid.duplicate()
	for row in size.y:
		for column in size.x:
			if column < 2 and row == 0:
				continue
			storage_items.append(
				GridItemEntry.create(
					"ore-%d-%d" % [column, row], "raw_ore_copper", column, row, 0, false, 50
				)
			)
	holdings = holdings.with_storage_grid(storage_items)

	var plan := EssenceMerge.plan_merge_all(holdings, BAG, _content)

	assert_eq(plan.code, ErrorCodes.ESSENCE_MERGE_NO_SPACE)


func test_merge_all_goes_from_small_to_large_and_counts_new_ones() -> void:
	# 4 kleine -> 2 mittlere; mit 1 mittleren sind es 3 -> 1 große + 1 mittlere;
	# mit 1 großen -> 1 prächtige.
	var holdings := _holdings(
		[
			_stack("s", "essence_small", 0, 4),
			_stack("m", "essence_medium", 1, 1),
			_stack("l", "essence_large", 2, 1),
		]
	)

	var plan := EssenceMerge.plan_merge_all(holdings, BAG, _content)

	assert_true(plan.is_ok, plan.message)
	var after := (plan as EssenceMergePlan).holdings_after
	assert_eq(_count_in(after, BAG, "essence_small"), 0)
	assert_eq(_count_in(after, BAG, "essence_medium"), 1)
	assert_eq(_count_in(after, BAG, "essence_large"), 0)
	assert_eq(_count_in(after, BAG, "essence_splendid"), 1)
	assert_eq(
		(plan as EssenceMergePlan).created_counts,
		{"essence_medium": 2, "essence_large": 1, "essence_splendid": 1}
	)


func test_merge_all_leaves_glorious_ones_alone() -> void:
	var holdings := _holdings([_stack("g", "essence_glorious", 0, 4)])

	assert_eq(
		EssenceMerge.plan_merge_all(holdings, BAG, _content).code, ErrorCodes.ESSENCE_MERGE_NOTHING
	)


func test_merge_all_without_pairs_says_so() -> void:
	var holdings := _holdings(
		[_stack("s", "essence_small", 0, 1), _stack("m", "essence_medium", 1, 1)]
	)

	assert_eq(
		EssenceMerge.plan_merge_all(holdings, BAG, _content).code, ErrorCodes.ESSENCE_MERGE_NOTHING
	)


func test_merge_all_needs_the_essence_bag() -> void:
	var holdings := _holdings([])

	var plan := EssenceMerge.plan_merge_all(holdings, ContainerIds.STORAGE, _content)

	assert_eq(plan.code, ErrorCodes.ESSENCE_MERGE_NOT_POSSIBLE)


func test_thirty_two_small_ones_become_one_glorious() -> void:
	var holdings := _holdings([_stack("s", "essence_small", 0, 32)])

	var plan := EssenceMerge.plan_merge_all(holdings, BAG, _content)

	var after := (plan as EssenceMergePlan).holdings_after
	assert_eq(_count_in(after, BAG, "essence_glorious"), 1)
	assert_eq(after.get_bag_entries(BAG).size(), 1, "sonst nichts")
