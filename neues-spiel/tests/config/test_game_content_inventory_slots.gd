extends GutTest

# Neu, ohne TS-Vorlage (Beschluss 26): In TheIdle verfällt Beute (Dungeon) und ein Schmelz-Ergebnis,
# wenn die Kategorie des Mengen-Inventars schon 16 verschiedene Items hält (`INVENTORY_SLOT_CAP`).
# Hier macht `GameContent.validate()` den Fall unmöglich: Es darf je Kategorie nicht mehr
# verschiedene Stackable-Items geben, als der Deckel erlaubt. Dann passt jedes Item, das es gibt,
# immer ins Inventar. Ausrüstung zählt nicht, sie liegt nur in den Rastern.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"


## `ContentFixture.build_content()` (2 Rohstoffe) mit so vielen Füllern, dass es `stackable_count`
## Rohstoffe gibt.
func _content_with_stackables(stackable_count: int) -> GameContent:
	var content := ContentFixture.build_content()
	for filler_index in stackable_count - 2:
		content.items.append(ContentFixture.build_stackable("filler_%d" % filler_index))
	return content


func _slot_problems(content: GameContent) -> Array[String]:
	var slot_problems: Array[String] = []
	for problem in content.validate():
		if problem.contains("INVENTORY_SLOT_CAP"):
			slot_problems.append(problem)
	return slot_problems


func test_content_with_exactly_the_slot_cap_of_stackable_items_is_valid() -> void:
	var content := _content_with_stackables(InventoryCategory.INVENTORY_SLOT_CAP)

	assert_eq(content.validate(), [] as Array[String])


func test_content_with_more_stackable_items_than_the_slot_cap_is_rejected() -> void:
	var content := _content_with_stackables(InventoryCategory.INVENTORY_SLOT_CAP + 1)

	var problems := content.validate()

	assert_eq(problems.size(), 1, "Probleme: %s" % [problems])
	if problems.is_empty():
		return
	assert_string_contains(problems[0], "LOOT")
	assert_string_contains(problems[0], "17")
	assert_string_contains(problems[0], "INVENTORY_SLOT_CAP")
	assert_string_contains(problems[0], "16")


func test_equipment_does_not_count_against_the_slot_cap() -> void:
	# 16 Rohstoffe plus 5 Ausrüstungen: nur die Rohstoffe liegen im Mengen-Inventar.
	var content := _content_with_stackables(InventoryCategory.INVENTORY_SLOT_CAP)
	for equipment_index in 5:
		content.items.append(ContentFixture.build_equipment("extra_hat_%d" % equipment_index))

	assert_eq(_slot_problems(content), [] as Array[String])


func test_the_real_content_stays_within_the_slot_cap() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent
	assert_not_null(content)
	if content == null:
		return

	var stackable_count := 0
	for content_item in content.items:
		if content_item is StackableItemDef:
			stackable_count += 1
	assert_gt(stackable_count, 0)
	assert_lte(stackable_count, InventoryCategory.INVENTORY_SLOT_CAP)
	assert_eq(_slot_problems(content), [] as Array[String])


func test_with_valid_content_every_stackable_item_fits_even_when_all_others_are_held() -> void:
	# Das ist der Grund für die Regel: Die Beute verfällt nie, weil es nicht mehr Items gibt als Slots.
	var content := _content_with_stackables(InventoryCategory.INVENTORY_SLOT_CAP)
	assert_eq(content.validate(), [] as Array[String])

	for new_item in content.items:
		if not new_item is StackableItemDef:
			continue
		var inventory: Dictionary[String, int] = {}
		for other_item in content.items:
			if other_item is StackableItemDef and other_item != new_item:
				inventory[other_item.id] = 1

		var booked := InventoryStock.adjust_quantity(inventory, new_item.id, 5, content)

		assert_true(booked, "%s passt nicht mehr" % new_item.id)
